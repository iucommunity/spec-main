const {HttpsError} = require("firebase-functions/https");
const {UserNotAuthenticated} = require("./errors");

/**
 * Middleware to verify user authentication and email verification.
 *
 * IMPORTANT: App Check enforcement is handled automatically by Firebase Cloud Functions v2
 * when you set enforceAppCheck: true in the onCall options.
 * See: https://firebase.google.com/docs/app-check/cloud-functions
 *
 * This middleware ONLY checks:
 * 1. User is authenticated (req.auth exists)
 * 2. User's email is verified (email_verified claim)
 *
 * DO NOT manually extract App Check tokens from headers - Firebase SDK handles this.
 *
 * @param {Function} handler - The request handler function
 * @return {Function} Wrapped handler that verifies authentication + email
 */
function withAuth(handler) {
  return async (req) => {
    // Check user is authenticated
    if (!req.auth) {
      console.error("❌ Auth check failed: No auth token");
      throw new UserNotAuthenticated();
    }

    // Check email is verified (custom requirement)
    if (!req.auth.token.email_verified) {
      console.error(`❌ Auth check failed: Email not verified for ${req.auth.uid}`);
      throw new HttpsError("unauthenticated", "Email Not Verified");
    }

    console.log(`✅ Auth check passed for user: ${req.auth.uid}`);
    return handler(req);
  };
}

module.exports = {
  withAuth,
};
