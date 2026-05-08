const {onCall, HttpsError} = require("firebase-functions/https");
const {withAuth} = require("./common/middleware");
const {db, admin} = require("./common/firebase");
const {handleCreateEvent} = require("./services/event");
const {
  VenueNotFound,
  EventNotFound,
  PermissionDenied,
  InvalidArgumentError,
  UserNotAuthenticated,
} = require("./common/errors");
const z = require("zod");
const {Timestamp} = require("firebase-admin/firestore");
const {logger} = require("firebase-functions");

const createEvent = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (request) => {
      // Blockchain layer removed — no platform-wallet/encryption secrets
      // needed any more. Event creation is now a pure Firestore write.
      return handleCreateEvent({
        userId: request.auth.uid,
        eventData: request.data,
      });
    }),
);

const updateVenueOfEvent = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (request) => {
      const {eventId, venueId, isCustom} = request.data;

      const [eventDoc, venueDoc] = await db.getAll(
          db.collection("events").doc(eventId),
          db.collection(isCustom ? "custom_venues" : "venues").doc(venueId),
      );
      if (!venueDoc.exists) throw new VenueNotFound();
      if (!eventDoc.exists) throw new EventNotFound();
      const eventData = eventDoc.data();
      if (
        eventData.user_id != request.auth.uid ||
      eventData.status != "editable"
      ) {
        throw new PermissionDenied();
      }
      // Block edits within 2 days of event start — unless no venue is set yet
      const hasVenue = eventData.venue_id && eventData.venue_id.length > 0;
      if (hasVenue && eventData.start && eventData.start.toMillis() - Date.now() < TWO_DAYS_MS) {
        throw new HttpsError("failed-precondition", "Cannot update venue within 2 days of the event start.");
      }
      await db.collection("events").doc(eventId).update({
        venue_id: venueId,
        venue_title: venueDoc.data().title,
        is_custom_venue: isCustom,
        latitude: venueDoc.data().latitude,
        longitude: venueDoc.data().longitude,
        full_address: venueDoc.data().full_address,
      });
    }),
);
const inviteGuest = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (request) => {
      const {eventId, contacts} = request.data;

      if (!Array.isArray(contacts) || contacts.length === 0) {
        throw new HttpsError("invalid-argument", "Contacts array required");
      }

      const eventRef = db.collection("events").doc(eventId);
      const eventSnap = await eventRef.get();

      if (!eventSnap.exists) throw new EventNotFound();

      const eventData = eventSnap.data();

      if (eventData.visibility === "public") {
        throw new HttpsError("invalid-argument", "Not Private Event");
      }

      if (eventData.user_id !== request.auth.uid) {
        throw new PermissionDenied();
      }

      /**
   * Contact payload schema
   */
      const schema = z.object({
        id: z.string().nonempty(),
        first_name: z.string().nonempty(),
        last_name: z.string().nonempty(),
        avatar_url: z.string().optional(),
      }).strict();

      // 1️⃣ Validate payload first (cheap, sync)
      for (const contact of contacts) {
        try {
          schema.parse(contact);
        } catch (e) {
          logger.error(e);
          throw new InvalidArgumentError();
        }
      }

      // 2️⃣ Bulk verify contacts belong to user
      const contactRefs = contacts.map((c) =>
        db
            .collection("users")
            .doc(request.auth.uid)
            .collection("contacts")
            .doc(c.id),
      );

      const contactSnaps = await db.getAll(...contactRefs);

      const invalidIndex = contactSnaps.findIndex((snap) => !snap.exists);
      if (invalidIndex !== -1) {
        throw new PermissionDenied("One or more contacts are invalid");
      }

      // 3️⃣ Batch create invitations
      const batch = admin.firestore().batch();

      for (const contact of contacts) {
        const inviteRef = eventRef
            .collection("invitations")
            .doc(contact.id);

        batch.create(inviteRef, {
          contact_id: contact.id,
          first_name: contact.first_name,
          last_name: contact.last_name,
          avatar_url: contact.avatar_url ?? "",
          attending_status: "Pending",
          invited_by: request.auth.uid,
          event: {
            id: eventId,
            name: eventData.name,
            description: eventData.description ?? "",
            venue_id: eventData.venue_id ?? "",
            venue_title: eventData.venue_title ?? "",
            start: eventData.start,
            end: eventData.end,
            status: eventData.status,
            image_url: eventData.image_urls?.[0] ?? "",
            is_online: eventData.is_online ?? false,
          },
          created_at: admin.firestore.FieldValue.serverTimestamp(),
        });
        batch.create(db.collection("users").doc(contact.id).collection("notifications").doc(), {
          created_at: admin.firestore.FieldValue.serverTimestamp(),
          message: `You have been invited to '${eventData.name}'`,
          read: false,
          type: "invitation_created",
          data: {
            event_id: eventId,
            event_name: eventData.name,
            invited_by: eventData.user_id,
          },
        });
      }

      await batch.commit();

      return {
        success: true,
        invited: contacts.length,
      };
    }),
);

const TWO_DAYS_MS = 2 * 24 * 60 * 60 * 1000;

const updateDateTime = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (request) => {
      if (!request.auth) throw new UserNotAuthenticated();
      const {eventId, start, end} = request.data;
      const eventDoc = await db.collection("events").doc(eventId).get();
      if (!eventDoc.exists) throw new EventNotFound();
      const eventData = eventDoc.data();
      if (
        eventData.user_id != request.auth.uid ||
      eventData.status != "editable"
      ) {
        throw new PermissionDenied();
      }
      // Public events used to go through the on-chain `updateTimeDirect`
      // path; with the blockchain layer removed, both private and public
      // events update through this same Firestore-only function.
      // Block changes within 2 days of event start
      if (eventData.start && eventData.start.toMillis() - Date.now() < TWO_DAYS_MS) {
        throw new HttpsError("failed-precondition", "Cannot change the date within 2 days of the event start.");
      }

      await db
          .collection("events")
          .doc(eventId)
          .update({
            start: Timestamp.fromMillis(start * 1000),
            end: Timestamp.fromMillis(end * 1000),
          });
    }),
);

const cancelPrivateEvent = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (request) => {
      const {eventId} = request.data;
      const eventDoc = await db.collection("events").doc(eventId).get();
      if (!eventDoc.exists) {
        throw new EventNotFound();
      }
      const event = eventDoc.data();
      if (event.user_id != request.auth.uid || event.status != "editable") {
        throw new PermissionDenied();
      }
      // Use object-form update — positional `update("field", value)` is a
      // legacy quirk that varies between Admin SDK versions.
      await eventDoc.ref.update({status: "cancelled"});
    }),
);
const getEventAttendees = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (request) => {
      const {eventId} = request.data;
      if (!eventId) throw new HttpsError("invalid-argument", "eventId required");

      // Query all tickets for this event across all users
      const ticketDocs = await db
          .collectionGroup("tickets")
          .where("event.id", "==", eventId)
          .get();

      // Deduplicate by user (ticket path: users/{userId}/tickets/{ticketId})
      const userIds = new Set();
      for (const doc of ticketDocs.docs) {
        const userId = doc.ref.parent.parent.id;
        userIds.add(userId);
      }

      // Fetch user profiles
      const attendees = [];
      for (const userId of userIds) {
        const userDoc = await db.collection("users").doc(userId).get();
        if (userDoc.exists) {
          const data = userDoc.data();
          attendees.push({
            id: userId,
            first_name: data.first_name || "",
            last_name: data.last_name || "",
            avatar_url: data.avatar_url || "",
          });
        }
      }

      return {attendees};
    }),
);

module.exports = {
  createEvent,
  inviteGuest,
  updateVenueOfEvent,
  updateDateTime,
  cancelPrivateEvent,
  getEventAttendees,
};
