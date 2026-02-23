const admin = require("firebase-admin");
const {defineSecret} = require("firebase-functions/params");

if (!admin.apps.length) {
  admin.initializeApp();
}
const db = admin.firestore();
const STRIPE_SECRET_KEY = defineSecret("STRIPE_SECRET_KEY");
const PLATFORM_WALLET_PRIVATE_KEY = defineSecret("PLATFORM_WALLET_PRIVATE_KEY");
const WALLET_ENCRYPTION_KEY = defineSecret("WALLET_ENCRYPTION_KEY");
module.exports = {
  admin,
  db,
  STRIPE_SECRET_KEY,
  PLATFORM_WALLET_PRIVATE_KEY,
  WALLET_ENCRYPTION_KEY,
};
