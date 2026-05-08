// index.js
const {setGlobalOptions} = require("firebase-functions/v2");

// Set global defaults (matching your existing settings)
setGlobalOptions({
  maxInstances: 10,
  region: "us-central1", // Matches the screenshot of your existing functions
});

// Use this cleaner export style.
// Blockchain modules removed: ./src/transaction, ./src/siwe, and
// ./src/services/wallet are no longer exported as Cloud Functions
// (they were USDC-meta-tx, Sign-In With Ethereum, and virtual-wallet
// provisioning respectively).
module.exports = {
  ...require("./src/schedules"),
  ...require("./src/webhooks"),
  ...require("./src/triggers"),
  ...require("./src/contact"),
  ...require("./src/event"),
  ...require("./src/venue"),
  ...require("./src/ticketing"),
  ...require("./src/account"),
  ...require("./src/profile"),
  ...require("./src/video_feed"),
  ...require("./src/vendor"),
  ...require("./src/online_events"),
};
