const {HttpsError} = require("firebase-functions/https");
const {UserNotAuthenticated} = require("./errors");

/**
 * Middleware to verify user authentication
 * Enforces that requests have valid auth tokens and verified emails
 * @param {Function} handler - The request handler function
 * @return {Function} Wrapped handler that verifies authentication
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

/**
 * Middleware to verify App Check tokens
 * Enforces that all requests have valid App Check tokens
 * @param {Function} handler - The request handler function
 * @return {Function} Wrapped handler that verifies App Check tokens
 */
function withAppCheck(handler) {
  return async (req) => {
    const appCheckToken = req.header("X-Firebase-AppCheck");

    if (!appCheckToken) {
      throw new HttpsError(
          "failed-precondition",
          "App Check token is missing"
      );
    }

    try {
      // Verify the App Check token
      const {admin} = require("./firebase");
      const decodedToken = await admin.appCheck().verifyIdToken(appCheckToken);

      // Token is valid, attach it to req for reference if needed
      req.appCheckToken = decodedToken;

      return handler(req);
    } catch (error) {
      console.error("App Check verification failed:", error.message);
      throw new HttpsError(
          "failed-precondition",
          "Invalid App Check token"
      );
    }
  };
}

/**
 * Middleware to combine both Auth and App Check
 * Use this for functions that require both authentication and app check
 * @param {Function} handler - The request handler function
 * @return {Function} Wrapped handler that verifies both Auth and App Check
 */
function withAuthAndAppCheck(handler) {
  return withAppCheck(withAuth(handler));
}

module.exports = {
  withAuth,
  withAppCheck,
  withAuthAndAppCheck,
};
