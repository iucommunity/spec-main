const {onCall, HttpsError} = require("firebase-functions/v2/https");
const {db, admin, STRIPE_SECRET_KEY} = require("./common/firebase");
const {sendEmail} = require("./common/utils");
const {UserNotFound} = require("./common/errors");
const {Stripe} = require("stripe");
const {withAuth, withAppCheck, withAuthAndAppCheck} = require("./common/middleware");

const sendVerificationEmail = onCall(
    withAppCheck(async (req) => {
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
          "Your SpectraVen Verification Code",
          `<div style="font-family: Arial, sans-serif; max-width: 480px; margin: 0 auto; padding: 32px; background: #0A0E21; color: #F0F2FF; border-radius: 16px;">
        <h1 style="color: #4A7DFF; font-size: 24px; margin-bottom: 8px;">Welcome to SpectraVen!</h1>
        <p style="font-size: 16px; line-height: 1.6; color: #F0F2FF;">We're excited to have you on board. To complete your sign-up, please enter the verification code below in the app:</p>
        <div style="text-align: center; margin: 24px 0;">
          <span style="display: inline-block; font-size: 32px; font-weight: bold; letter-spacing: 8px; color: #4A7DFF; background: #131A35; padding: 16px 32px; border-radius: 12px; border: 1px solid #2A3A7A;">${vcode}</span>
        </div>
        <p style="font-size: 14px; color: #8B98C4;">This code will expire shortly, so please use it as soon as possible. If you did not request this code, you can safely ignore this email.</p>
        <hr style="border: none; border-top: 1px solid #1A2340; margin: 24px 0;" />
        <p style="font-size: 14px; color: #8B98C4;">Thank you for joining us,<br/><strong style="color: #4A7DFF;">The SpectraVen Team</strong></p>
      </div>`,
      );
    }),
);
const verifyCode = onCall(
    withAppCheck(async (request) => {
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
    }),
);
const updatePassword = onCall(
    withAppCheck(async (request) => {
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
    }),
);

const getLoginLink = onCall(
    {
      secrets: [STRIPE_SECRET_KEY],
    },
    withAuthAndAppCheck(async (request) => {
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
    withAuthAndAppCheck(async (request) => {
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
