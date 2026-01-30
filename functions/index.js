/**
 * Import function triggers from their respective submodules:
 *
 * const {onCall} = require("firebase-functions/v2/https");
 * const {onDocumentWritten} = require("firebase-functions/v2/firestore");
 *
 * See a full list of supported triggers at https://firebase.google.com/docs/functions
 */

const {setGlobalOptions} = require("firebase-functions");

setGlobalOptions({maxInstances: 10});

module.exports = {
  ...require("./src/schedules"),
  ...require("./src/webhooks"),
  ...require("./src/triggers"),
  ...require("./src/contact"),
  ...require("./src/event"),
  ...require("./src/transaction"),
  ...require("./src/venue"),
  ...require("./src/ticketing"),
  ...require("./src/account"),
  ...require("./src/profile"),
  ...require("./src/video_feed"),
  ...require("./src/siwe"),
};
