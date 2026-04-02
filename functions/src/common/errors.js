const {HttpsError} = require("firebase-functions/v2/https");

class UserNotAuthenticated extends HttpsError {
  constructor() {
    super("unauthenticated", "User not authenticated");
  }
}
class WalletNotConnected extends HttpsError {
  constructor() {
    super("not-found", "Wallet not connected");
  }
}
class UserNotFound extends HttpsError {
  constructor() {
    super("not-found", "User not found");
  }
}
class EventNotFound extends HttpsError {
  constructor() {
    super("not-found", "Event not found");
  }
}
class NotPublicEvent extends HttpsError {
  constructor() {
    super("permission-denied", "Event is not public");
  }
}
class PermissionDenied extends HttpsError {
  constructor(message) {
    super("permission-denied", message || "Permission denied");
  }
}
class VenueNotFound extends HttpsError {
  constructor() {
    super("not-found", "Venue not found");
  }
}
class InvalidArgumentError extends HttpsError {
  constructor() {
    super("invalid-argument", "Invalid arguments");
  }
}
class PhoneNotFound extends HttpsError {
  constructor() {
    super("not-found", "Phone not found");
  }
}

module.exports = {
  UserNotAuthenticated,
  WalletNotConnected,
  UserNotFound,
  EventNotFound,
  NotPublicEvent,
  PermissionDenied,
  VenueNotFound,
  InvalidArgumentError,
  PhoneNotFound,
};
