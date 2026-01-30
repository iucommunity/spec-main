const functions = require("firebase-functions/v1");
const {
  onDocumentCreated,
  onDocumentUpdated,
  onDocumentDeleted,
  onDocumentWritten,
} = require("firebase-functions/firestore");
const {admin, db, STRIPE_SECRET_KEY} = require("./common/firebase");
const {FieldValue, Filter} = require("firebase-admin/firestore");
const {cancelPublicEvent} = require("./services/event");
const {Pinecone} = require("@pinecone-database/pinecone");
const onUserSignup = functions.auth.user().onCreate(async (user) => {
  await admin.firestore().collection("users").doc(user.uid).set({
    email: user.email,
    avatar_url: "",
    created_at: admin.firestore.FieldValue.serverTimestamp(),
  });
  await admin.firestore().collection("realtime_data").doc(user.uid).set({"notification_count": 0, "unread_count": 0});
});

const onUserUpdate = onDocumentUpdated("users/{userId}", async (event) => {
  const userId = event.params.userId;
  const before = event.data.before.data();
  const after = event.data.after.data();
  if (
    before.first_name != after.first_name ||
    before.last_name != after.last_name ||
    before.avatar_url != after.avatar_url
  ) {
    const batch = db.batch();
    const [videoDocs, commentDocs, contactDocs, chatroomDocs, contactRequestDocs] =
      await Promise.all([
        db.collection("videos").where("user.id", "==", userId).get(),
        db.collectionGroup("comments").where("user.id", "==", userId).get(),
        db.collectionGroup("contacts").where("user.id", "==", userId).get(),
        db
            .collection("chatrooms")
            .where("users", "array-contains", userId)
            .get(),
        db.collection("contact_requests")
            .where(Filter.or(Filter("to_id", "==", userId), Filter("from_id", "==", userId)))
            .get(),
      ]);
    videoDocs.forEach((doc) =>
      batch.update(doc.ref, {
        user: {
          id: userId,
          avatar_url: after.avatar_url,
          first_name: after.first_name,
          last_name: after.last_name,
        },
      }),
    );
    commentDocs.forEach((doc) =>
      batch.update(doc.ref, {
        user: {
          id: userId,
          avatar_url: after.avatar_url,
          first_name: after.first_name,
          last_name: after.last_name,
        },
      }),
    );
    contactDocs.forEach((doc) =>
      batch.update(doc.ref, {
        user: {
          id: userId,
          avatar_url: after.avatar_url,
          first_name: after.first_name,
          last_name: after.last_name,
        },
      }),
    );
    chatroomDocs.forEach((doc) =>
      batch.update(doc.ref, {
        [`${userId}.avatar_url`]: after.avatar_url,
        [`${userId}.first_name`]: after.first_name,
        [`${userId}.last_name`]: after.last_name,
      }),
    );
    contactRequestDocs.forEach((doc) => {
      if (doc.data().from_id == userId) {
        batch.update(doc.ref, {
          from_avatar_url: after.avatar_url,
          from_first_name: after.first_name,
          from_last_name: after.last_name,
        });
      } else {
        batch.update(doc.ref, {
          to_avatar_url: after.avatar_url,
          to_first_name: after.first_name,
          to_last_name: after.last_name,
        });
      }
    },
    );

    await batch.commit();
  }
});
const onEventReviewed = onDocumentCreated(
    "events/{eventId}/reviews/{reviewId}",
    async (event) => {
      await db.runTransaction(async (transaction) => {
        const eventDoc = await transaction.get(
            db.collection("events").doc(event.params.eventId),
        );
        const reviewCount = eventDoc.data().review_count ?? 0;
        const rating = eventDoc.data().rating ?? 0;
        transaction.update(eventDoc.ref, {
          review_count: FieldValue.increment(1),
          rating:
          (rating * reviewCount + event.data.data().rating) / (reviewCount + 1),
        });
      });
    },
);
const onTicketCreated = onDocumentCreated(
    "users/{userId}/tickets/{ticketId}",
    async (e) => {
      const event = await db
          .collection("events")
          .doc(e.data.data().event.id)
          .get();
      await db
          .collection("users")
          .doc(event.data().user_id)
          .collection("notifications")
          .add({
            created_at: FieldValue.serverTimestamp(),
            read: false,
            message: `${e.data.data().quantity} tickets has been purchased for ${e.data.data().event.name
            }`,
          });
    },
);
const onEventUpdate = onDocumentUpdated(
    {
      document: "events/{eventId}",
      secrets: [STRIPE_SECRET_KEY],
    },
    async (e) => {
      const eventId = e.params.eventId;
      const before = e.data.before.data();
      const after = e.data.after.data();
      if (
        after.venue_id != before.venue_id ||
      after.start != before.start ||
      after.end != before.end ||
      after.name != before.name ||
      after.status != before.status
      ) {
        const batch = db.batch();
        let docs;
        if (after.visibility == "private") {
          docs = await db
              .collection("events")
              .doc(eventId)
              .collection("invitations")
              .get();
        } else {
          if (after.status != before.status && after.status == "cancelled") {
            await cancelPublicEvent(STRIPE_SECRET_KEY.value(), e.data.after);
          }
          docs = await db
              .collectionGroup("tickets")
              .where("event.id", "==", eventId)
              .get();
        }
        docs.forEach((doc) => {
          batch.update(doc.ref, {
            event: {
              id: eventId,
              name: after.name,
              venue_id: after.venue_id ?? "",
              venue_title: after.venue_title ?? "",
              start: after.start,
              image_url: after.image_urls[0],
              end: after.end,
              status: after.status,
            },
          });
        });
        if (after.status == "finished" && after.visibility == "private") {
          const invitationCount = (
            await db
                .collection("events")
                .doc(e.params.eventId)
                .collection("invitations")
                .where("attending_status", "==", "Attending")
                .count()
                .get()
          ).data().count;
          batch.update(db.collection("events").doc(e.params.eventId), {
            total_attendees: invitationCount,
          });
        } else if (after.status == "cancelled" && after.visibility == "private") {
          const message = `${after.name} has been canceled.`;
          docs.forEach((doc) => {
            batch.set(
                db
                    .collection("users")
                    .doc(doc.data().user_id)
                    .collection("notifications")
                    .doc(),
                {
                  created_at: admin.firestore.FieldValue.serverTimestamp(),
                  message: message,
                  read: false,
                },
            );
          });
        }
        await batch.commit();
      }
    },
);

const onVideoDelete = onDocumentDeleted("videos/{videoId}", async (e) => {
  const feeds = await db
      .collectionGroup("feeds")
      .where("id", "==", e.params.videoId)
      .get();
  const batch = db.batch();
  for (const feed of feeds.docs) {
    batch.delete(feed.ref);
  }
  await batch.commit();
});

const onCollectionWrite = (
    collectionName,
    {
      fieldsToCheck = [
        "title",
        "description",
        "price",
        "city",
        "state",
        "country",
      ],
      transformData = (data) => data, // identity by default
    } = {},
) =>
  onDocumentWritten(`${collectionName}/{item_id}`, async (event) => {
    const pinecone = new Pinecone({apiKey: process.env.PINECONE_API_KEY});
    const index = pinecone.index(collectionName).namespace("data");
    const beforeSnap = event.data.before;
    const afterSnap = event.data.after;

    if (!beforeSnap.exists && afterSnap.exists) {
      const afterData = transformData(afterSnap.data());
      if (!afterData.description) return;
      await index.upsertRecords([{id: event.params.item_id, ...afterData}]);
    } else if (beforeSnap.exists && !afterSnap.exists) {
      await index.deleteOne(event.params.item_id);
    } else if (beforeSnap.exists && afterSnap.exists) {
      const afterData = transformData(afterSnap.data());
      const beforeData = transformData(beforeSnap.data());

      if (!afterData.description) {
        await index.deleteOne(event.params.item_id);
        return;
      }

      const metadata = {};
      let changed = false;

      for (const field of fieldsToCheck) {
        if (afterData[field] !== beforeData[field]) {
          metadata[field] = afterData[field];
          changed = true;
        }
      }

      if (!changed) return;

      if (metadata.description) {
        await index.upsertRecords([{id: event.params.item_id, ...afterData}]);
      } else {
        await index.update({id: event.params.item_id, metadata});
      }
    }
  });
const onVenueWrite = onCollectionWrite("venues", {
  fieldsToCheck: [
    "title",
    "description",
    "city",
    "state",
    "country",
    "price_per_event",
    "price_per_person",
  ],
  transformData: (data) => ({
    title: data.title,
    description: data.description,
    city: data.city,
    state: data.state,
    country: data.country,
    price_per_event: data.price_per_event,
    price_per_person: data.price_per_person,
  }),
});
const onDecorationsWrite = onCollectionWrite("decorations", {
  fieldsToCheck: [
    "title",
    "description",
    "price",
    "city",
    "state",
    "country",
  ],
  transformData: (data) => ({
    title: data.title,
    description: data.description,
    city: data.city,
    state: data.state,
    country: data.country,
    price_per_event: data.price_per_event,
    price_per_person: data.price_per_person,
  }),
});
const onCateringsWrite = onCollectionWrite("caterings", {
  fieldsToCheck: [
    "title",
    "description",
    "price",
    "city",
    "state",
    "country",
  ],
  transformData: (data) => ({
    title: data.title,
    description: data.description,
    city: data.city,
    state: data.state,
    country: data.country,
    price_per_event: data.price_per_event,
    price_per_person: data.price_per_person,
  }),
});
const onNotificationCreated = onDocumentCreated(
    "users/{userId}/notifications/{notificationId}",
    async (event) => {
      await db
          .collection("realtime_data")
          .doc(event.params.userId)
          .update({notification_count: admin.firestore.FieldValue.increment(1)});
    },
);
module.exports = {
  onUserSignup,
  onUserUpdate,
  onEventUpdate,
  onEventReviewed,
  onTicketCreated,
  onVideoDelete,
  onVenueWrite,
  onDecorationsWrite,
  onCateringsWrite,
  onNotificationCreated,
};
