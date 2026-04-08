const {onCall, HttpsError} = require("firebase-functions/https");
const {withAuth} = require("./common/middleware");
const {db} = require("./common/firebase");
const {UserNotFound} = require("./common/errors");
const {generateNonce, SiweMessage} = require("siwe");

const getNonce = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (req) => {
      const userDoc = await db.collection("users").doc(req.auth.uid).get();
      if (!userDoc.exists) throw new UserNotFound();
      let nonce = userDoc.data().nonce;
      if (!nonce) {
        nonce = generateNonce();
        await userDoc.ref.set({nonce: nonce}, {merge: true});
      }
      return nonce;
    }),
);
const getSession = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (req) => {
      const userDoc = await db.collection("users").doc(req.auth.uid).get();
      if (!userDoc.exists) throw new UserNotFound();
      return {
        wallet_address: userDoc.data().wallet_address,
        chain_id: process.env.CHAIN_ID,
      };
    }),
);
const verify = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (req) => {
      const userDoc = await db.collection("users").doc(req.auth.uid).get();
      if (!userDoc.exists) throw new UserNotFound();
      const userData = userDoc.data();
      const nonce = userData.nonce;
      const {message, signature} = req.data;
      const siweMessage = new SiweMessage(message);
      await siweMessage.verify({signature, nonce: nonce});
      const userDocs = await db
          .collection("users")
          .where("wallet_address", "==", siweMessage.address)
          .get();
      if (userDocs.empty || userDocs.docs[0].id == req.auth.uid) {
        const dataToPush = {
          wallet_address: siweMessage.address,
          nonce: generateNonce(),
        };
        await userDoc.ref.update(dataToPush);
      } else {
        throw new HttpsError("already-exists", "Wallet is used by another user.");
      }
    }),
);
module.exports = {
  getNonce,
  getSession,
  verify,
};
