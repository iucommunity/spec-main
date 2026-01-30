const {onCall, HttpsError} = require("firebase-functions/v2/https");
const {db, admin, STRIPE_SECRET_KEY} = require("./common/firebase");
const {sendEmail} = require("./common/utils");
const {UserNotFound} = require("./common/errors");
const {Stripe} = require("stripe");
const {withAuth} = require("./common/middleware");

const sendVerificationEmail = onCall(async (req) => {
  console.log(req.data);
  const users = await db
      .collection("users")
      .where("email", "==", req.data.email)
      .get();
  console.log(users);
  if (users.empty) throw new UserNotFound();
  const vcode = Math.floor(Math.random() * 9999)
      .toString()
      .padStart(4, "0");
  await users.docs[0].ref.update({verification_code: vcode});
  await sendEmail(
      req.data.email,
      "SpectraVen Verification Code",
      `<h1>Hello.</h1>Here's your verification code:</p><br><b>${vcode}</b><br><p>Thank you,</p><p>The SpectraVen Team</p>`,
  );
});
const verifyCode = onCall(async (request) => {
  const {vcode, email} = request.data;
  const user = await admin.auth().getUserByEmail(email);
  const userDoc = await db.collection("users").doc(user.uid).get();
  if (!userDoc.exists) throw new UserNotFound();
  const userData = userDoc.data();
  if (!userData.verification_code || userData.verification_code !== vcode) {
    return false;
  }
  await admin.auth().updateUser(user.uid, {emailVerified: true});
  return true;
});
const updatePassword = onCall(async (request) => {
  const {password, vcode, email} = request.data;
  const users = await admin
      .firestore()
      .collection("users")
      .where("email", "==", email)
      .get();
  if (users.empty) throw new UserNotFound();
  const userData = users.docs[0].data();
  if (!userData.verification_code || userData.verification_code !== vcode) {
    throw new HttpsError("invalid-argument", "Wrong verification code");
  }
  await admin.auth().updateUser(users.docs[0].id, {password: password});
});

const getLoginLink = onCall(
    {
      secrets: [STRIPE_SECRET_KEY],
    },
    withAuth(async (request) => {
      const userDoc = await admin
          .firestore()
          .collection("users")
          .doc(request.auth.uid)
          .get();
      if (!userDoc.exists) throw new UserNotFound();
      const stripe = new Stripe(STRIPE_SECRET_KEY.value(), {
        apiVersion: "2024-06-20",
      });
      const loginLink = await stripe.accounts.createLoginLink(
          userDoc.data().stripe_account_id,
      );
      return loginLink.url;
    }),
);
const getOnboardingLink = onCall(
    {
      secrets: [STRIPE_SECRET_KEY],
    },
    withAuth(async (request) => {
      const userDoc = await admin
          .firestore()
          .collection("users")
          .doc(request.auth.uid)
          .get();
      if (!userDoc.exists) throw new HttpsError("not-found", "User not found");
      const userData = userDoc.data();
      let account_id;
      const stripe = new Stripe(STRIPE_SECRET_KEY.value(), {
        apiVersion: "2024-06-20",
      });
      if (userData.onboarding_finished) throw new HttpsError("already-exists");
      if (!userData.stripe_account_id) {
        const account = await stripe.accounts.create({
          type: "express",
          country: userData.country ?? "US",
          email: userData.email,
          business_type: "individual",
        });
        account_id = account.id;
        await userDoc.ref.set(
            {
              stripe_account_id: account.id,
              default_currency: account.default_currency,
            },
            {merge: true},
        );
      } else account_id = userData.stripe_account_id;
      const accountLink = await stripe.accountLinks.create({
        account: account_id,
        refresh_url: "https://spectraven.com/refresh",
        return_url: "https://spectraven.com/return",
        type: "account_onboarding",
      });
      return accountLink.url;
    }),
);
module.exports = {
  sendVerificationEmail,
  verifyCode,
  updatePassword,
  getLoginLink,
  getOnboardingLink,
};
