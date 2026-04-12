// index.js
const {setGlobalOptions} = require("firebase-functions/v2");

// Set global defaults (matching your existing settings)
setGlobalOptions({
  maxInstances: 10,
  region: "us-central1", // Matches the screenshot of your existing functions
});

// Use this cleaner export style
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
  ...require("./src/services/wallet"),
  ...require("./src/vendor"),
  ...require("./src/online_events"),
};
