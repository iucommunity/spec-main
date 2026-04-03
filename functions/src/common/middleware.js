const {HttpsError} = require("firebase-functions/https");
const {UserNotAuthenticated} = require("./errors");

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
