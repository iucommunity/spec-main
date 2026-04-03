const {HttpsError} = require("firebase-functions/https");
const {UserNotAuthenticated} = require("./errors");

/**
 * Middleware to verify user authentication and email verification.
 *
 * App Check enforcement is handled automatically by Firebase Cloud Functions v2
 * when you set enforceAppCheck: true in the onCall options.
 *
 * This middleware only checks:
 * 1. User is authenticated
 * 2. User's email is verified
 *
 * @param {Function} handler - The request handler function to wrap
 * @return {Function} Wrapped handler that verifies authentication and email
 */
function withAuth(handler) {
  return async (req) => {
    if (!req.auth) {
      throw new UserNotAuthenticated();
    }

    if (!req.auth.token.email_verified) {
      throw new HttpsError("unauthenticated", "Email Not Verified");
    }

    return handler(req);
  };
}

module.exports = {
  withAuth,
};
