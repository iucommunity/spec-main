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
const {Stripe} = require("stripe");
const {logger} = require("firebase-functions");

// Helper function to send FCM push notification
async function sendFCMNotification(userId, notificationTitle, notificationBody, dataPayload) {
  try {
    const userDoc = await db.collection("users").doc(userId).get();
    if (!userDoc.exists) {
      logger.warn(`User ${userId} not found for FCM notification`);
      return;
    }

    const userData = userDoc.data();
    const fcmTokens = userData.fcm_tokens || [];

    if (fcmTokens.length === 0) {
      logger.info(`No FCM tokens for user ${userId}`);
      return;
    }

    // FCM data payload values MUST be strings
    const stringData = {};
    for (const [key, value] of Object.entries(dataPayload || {})) {
      stringData[key] = String(value);
    }

    const message = {
      notification: {
        title: notificationTitle,
        body: notificationBody,
      },
      data: stringData,
      android: {
        priority: "high",
        ttl: 3600,  // 1 hour TTL
      },
      apns: {
        headers: {
          "apns-priority": "10",
        },
      },
    };

    const response = await admin.messaging().sendMulticast({
      ...message,
      tokens: fcmTokens,
    });

    logger.info(`FCM sent to ${userId}: ${response.successCount} sent, ${response.failureCount} failed`);
    logger.info(`Data payload: ${JSON.stringify(stringData)}`);

    if (response.failureCount > 0) {
      response.responses.forEach((resp, idx) => {
        if (!resp.success) {
          logger.warn(`Failed to send FCM to token ${fcmTokens[idx]}: ${resp.error}`);
        }
      });
    }
  } catch (err) {
    logger.error(`Failed to send FCM notification to ${userId}:`, err);
  }
}

const onUserSignup = functions.auth.user().onCreate(async (user) => {
  await admin.firestore().collection("users").doc(user.uid).set({
    email: user.email,
    avatar_url: "",
    fcm_tokens: [],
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

    // Collect all write operations as {ref, data} pairs
    const userPayload = {
      user: {
        id: userId,
        avatar_url: after.avatar_url,
        first_name: after.first_name,
        last_name: after.last_name,
      },
    };
    const writes = [];
    videoDocs.forEach((doc) => writes.push({ref: doc.ref, data: userPayload}));
    commentDocs.forEach((doc) => writes.push({ref: doc.ref, data: userPayload}));
    contactDocs.forEach((doc) => writes.push({ref: doc.ref, data: userPayload}));
    chatroomDocs.forEach((doc) =>
      writes.push({
        ref: doc.ref,
        data: {
          [`${userId}.avatar_url`]: after.avatar_url,
          [`${userId}.first_name`]: after.first_name,
          [`${userId}.last_name`]: after.last_name,
        },
      }),
    );
    contactRequestDocs.forEach((doc) => {
      if (doc.data().from_id == userId) {
        writes.push({
          ref: doc.ref,
          data: {
            from_avatar_url: after.avatar_url,
            from_first_name: after.first_name,
            from_last_name: after.last_name,
          },
        });
      } else {
        writes.push({
          ref: doc.ref,
          data: {
            to_avatar_url: after.avatar_url,
            to_first_name: after.first_name,
            to_last_name: after.last_name,
          },
        });
      }
    });

    // Commit in chunks of 450 to stay under Firestore's 500-write limit
    const CHUNK_SIZE = 450;
    for (let i = 0; i < writes.length; i += CHUNK_SIZE) {
      const chunk = writes.slice(i, i + CHUNK_SIZE);
      const batch = db.batch();
      for (const op of chunk) {
        batch.update(op.ref, op.data);
      }
      await batch.commit();
    }
  }
});
const onEventReviewed = onDocumentCreated(
    "events/{eventId}/reviews/{reviewId}",
    async (event) => {
      const eventId = event.params.eventId;
      const newRating = event.data.data().rating;

      // Update event rating AND get organizerId in a single transaction
      let organizerId;
      await db.runTransaction(async (transaction) => {
        const eventDoc = await transaction.get(
            db.collection("events").doc(eventId),
        );
        const eventData = eventDoc.data();
        organizerId = eventData.user_id;
        const reviewAmount = eventData.review_amount ?? 0;
        const avgRating = eventData.average_rating ?? 0;
        transaction.update(eventDoc.ref, {
          review_amount: FieldValue.increment(1),
          average_rating:
            (avgRating * reviewAmount + newRating) / (reviewAmount + 1),
        });
      });

      // Update the organizer's profile rating (no extra event read needed)
      if (organizerId) {
        const userRef = db.collection("users").doc(organizerId);
        await db.runTransaction(async (transaction) => {
          const userDoc = await transaction.get(userRef);
          const userReviewAmount = userDoc.data().review_amount ?? 0;
          const userAvgRating = userDoc.data().average_rating ?? 0;
          transaction.update(userRef, {
            review_amount: FieldValue.increment(1),
            average_rating:
              (userAvgRating * userReviewAmount + newRating) / (userReviewAmount + 1),
          });
        });
      }
    },
);

const createServiceReviewTrigger = (collectionName) =>
  onDocumentCreated(
      `${collectionName}/{listingId}/reviews/{reviewId}`,
      async (event) => {
        await db.runTransaction(async (transaction) => {
          const listingDoc = await transaction.get(
              db.collection(collectionName).doc(event.params.listingId),
          );
          const reviewAmount = listingDoc.data().review_amount ?? 0;
          const avgRating = listingDoc.data().average_rating ?? 0;
          const newRating = event.data.data().rating;
          transaction.update(listingDoc.ref, {
            review_amount: FieldValue.increment(1),
            average_rating: (avgRating * reviewAmount + newRating) / (reviewAmount + 1),
          });
        });
      },
  );
const onVenueReviewed = createServiceReviewTrigger("venues");
const onCateringReviewed = createServiceReviewTrigger("caterings");
const onDecorationReviewed = createServiceReviewTrigger("decorations");
const onTicketCreated = onDocumentCreated(
    "users/{userId}/tickets/{ticketId}",
    async (e) => {
      const ticketData = e.data.data();
      const buyerId = e.params.userId;
      const eventRef = db.collection("events").doc(ticketData.event.id);
      const eventDoc = await eventRef.get();
      const eventData = eventDoc.data();

      // Check if this user already has other tickets for this event
      const existingTickets = await db
          .collection("users")
          .doc(buyerId)
          .collection("tickets")
          .where("event.id", "==", ticketData.event.id)
          .count()
          .get();
      const isNewAttendee = existingTickets.data().count === 1;

      // Fetch buyer info for attendee data
      const buyerDoc = await db.collection("users").doc(buyerId).get();
      const buyerData = buyerDoc.exists ? buyerDoc.data() : {};

      // Only increment attendee count for new unique attendees
      const currentAttendees = eventData.recent_attendees || [];
      const currentAttendeeIds = eventData.attendee_ids || [];
      const eventUpdates = {};
      if (isNewAttendee) {
        eventUpdates.attendee_count = FieldValue.increment(1);
        if (!currentAttendees.some((a) => a.id === buyerId)) {
          eventUpdates.recent_attendees = FieldValue.arrayUnion({
            id: buyerId,
            avatar_url: buyerData.avatar_url || "",
            first_name: buyerData.first_name || "",
          });
        }
        // Add to attendee_ids if not already present
        if (!currentAttendeeIds.includes(buyerId)) {
          eventUpdates.attendee_ids = FieldValue.arrayUnion(buyerId);
        }
      }
      if (Object.keys(eventUpdates).length > 0) {
        await eventRef.update(eventUpdates);
      }

      // Deterministic ID using transaction_hash ensures exactly ONE notification
      // per purchase, even when both webhooks create separate ticket docs.
      // Using transaction_hash (not eventId+buyerId) so repeat purchases
      // by the same user each get their own notification.
      const notifDocId = `ticket_purchase_${ticketData.transaction_hash}`;
      await db
          .collection("users")
          .doc(eventData.user_id)
          .collection("notifications")
          .doc(notifDocId)
          .set({
            created_at: FieldValue.serverTimestamp(),
            read: false,
            type: "ticket_purchase",
            message: `${ticketData.quantity} tickets has been purchased for '${ticketData.event.name}'`,
            data: {
              buyer_id: buyerId,
              buyer_first_name: buyerData.first_name || "",
              buyer_last_name: buyerData.last_name || "",
              buyer_avatar_url: buyerData.avatar_url || "",
              event_id: ticketData.event.id,
              event_name: ticketData.event.name,
              quantity: ticketData.quantity,
              ticket_id: ticketData.ticket_id,
              price: ticketData.price,
              is_fiat: ticketData.is_fiat ?? true,
            },
          });

      // Send FCM push notification
      await sendFCMNotification(
          eventData.user_id,
          "New Ticket Purchase",
          `${ticketData.quantity} tickets purchased for '${ticketData.event.name}'`,
          {
            type: "ticket_purchase",
            event_id: ticketData.event.id,
            event_name: ticketData.event.name,
            buyer_id: buyerId,
          },
      );
    },
);
const onTicketDeleted = onDocumentDeleted(
    "users/{userId}/tickets/{ticketId}",
    async (e) => {
      const data = e.data.data();
      const userId = e.params.userId;
      if (data && data.event && data.event.id) {
        // Check if user has any remaining tickets for this event
        const remainingTickets = await db
            .collection("users")
            .doc(userId)
            .collection("tickets")
            .where("event.id", "==", data.event.id)
            .count()
            .get();
        const noTicketsLeft = remainingTickets.data().count === 0;

        if (noTicketsLeft) {
          const eventRef = db.collection("events").doc(data.event.id);
          const eventDoc = await eventRef.get();
          const eventData = eventDoc.data();
          const currentAttendees = eventData.recent_attendees || [];
          const currentAttendeeIds = eventData.attendee_ids || [];

          const updates = {
            attendee_count: FieldValue.increment(-1),
          };

          // Remove user from recent_attendees if present
          const attendeeEntry = currentAttendees.find((a) => a.id === userId);
          if (attendeeEntry) {
            updates.recent_attendees = FieldValue.arrayRemove(attendeeEntry);
          }

          // Remove user from attendee_ids if present
          if (currentAttendeeIds.includes(userId)) {
            updates.attendee_ids = FieldValue.arrayRemove(userId);
          }

          await eventRef.update(updates);
        }
      }
    },
);
// Helper: compare Firestore Timestamps by value (not reference)
const tsEqual = (a, b) => {
  if (!a && !b) return true;
  if (!a || !b) return false;
  return a.seconds === b.seconds && a.nanoseconds === b.nanoseconds;
};

const onEventUpdate = onDocumentUpdated(
    {
      document: "events/{eventId}",
      secrets: [STRIPE_SECRET_KEY],
    },
    async (e) => {
      const eventId = e.params.eventId;
      const before = e.data.before.data();
      const after = e.data.after.data();

      const startChanged = !tsEqual(after.start, before.start);
      const endChanged = !tsEqual(after.end, before.end);
      const datesChanged = startChanged || endChanged;

      if (
        after.venue_id != before.venue_id ||
      datesChanged ||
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
          // Notify users in same state when public event gets a venue
          if (before.venue_id != after.venue_id && after.venue_id) {
            try {
              // Get venue data to fetch state
              const venueCollection = after.is_custom_venue ? "custom_venues" : "venues";
              const venueDoc = await db.collection(venueCollection).doc(after.venue_id).get();

              if (venueDoc.exists) {
                const venueData = venueDoc.data();
                const userState = venueData.state || "";

                if (userState) {
                  const usersQuery = await db
                      .collection("users")
                      .where("state", "==", userState)
                      .limit(500)
                      .get();

                  const notificationBatch = db.batch();
                  const determinisiticId = `new_public_event_${eventId}`;
                  const fcmTokens = [];

                  usersQuery.forEach((userDoc) => {
                    // Don't notify the event organizer
                    if (userDoc.id !== after.user_id) {
                      const notifRef = db
                          .collection("users")
                          .doc(userDoc.id)
                          .collection("notifications")
                          .doc(determinisiticId);
                      notificationBatch.set(notifRef, {
                        created_at: FieldValue.serverTimestamp(),
                        read: false,
                        type: "new_public_event",
                        message: `A new event '${after.name}' is happening in your area!`,
                        data: {
                          event_id: eventId,
                          event_name: after.name,
                          venue_title: after.venue_title || "",
                        },
                      });

                      // Collect FCM tokens for push notifications
                      const userData = userDoc.data();
                      if (userData.fcm_tokens && Array.isArray(userData.fcm_tokens)) {
                        fcmTokens.push(...userData.fcm_tokens);
                      }
                    }
                  });

                  if (usersQuery.size > 0) {
                    await notificationBatch.commit();

                    // Send FCM push notifications
                    if (fcmTokens.length > 0) {
                      try {
                        const message = {
                          notification: {
                            title: "New Event in Your Area",
                            body: `A new event '${after.name}' is happening in your area!`,
                          },
                          data: {
                            type: "new_public_event",
                            event_id: eventId,
                            event_name: after.name,
                            venue_title: after.venue_title || "",
                          },
                        };

                        // Send to all tokens (FCM handles duplicates and invalid tokens)
                        const response = await admin.messaging().sendMulticast({
                          ...message,
                          tokens: fcmTokens,
                        });

                        logger.info(`FCM notification sent successfully. ${response.successCount} sent, ${response.failureCount} failed.`);

                        // Log any individual failures
                        if (response.failureCount > 0) {
                          response.responses.forEach((resp, idx) => {
                            if (!resp.success) {
                              logger.warn(`Failed to send FCM to token ${fcmTokens[idx]}: ${resp.error}`);
                            }
                          });
                        }
                      } catch (err) {
                        logger.error("Failed to send FCM push notifications:", err);
                      }
                    }
                  }
                }
              }
            } catch (err) {
              logger.error("Failed to notify users about new public event:", err);
            }
          }

          if (after.status != before.status && after.status == "cancelled") {
            await cancelPublicEvent(STRIPE_SECRET_KEY.value(), e.data.after);

            // ✅ FIX #26: Only notify organizer if it's an AUTO-CANCELLATION (not manual deletion)
            // Manual deletion by organizer → they know about it, don't notify
            // Auto-cancellation → notify organizer about the reason
            if (after.cancel_reason) {
              const organizerNotifId = `event_cancelled_organizer_${eventId}`;
              let organizerMessage;

              if (after.cancel_reason === "low_attendance") {
                organizerMessage = `Your event '${after.name}' was automatically cancelled because attendance (${after.min_attendance_percent ?? 50}% required) was not met after the event ended.`;
              } else {
                organizerMessage = `Your event '${after.name}' has been automatically cancelled. Reason: ${after.cancel_reason}`;
              }

              // ✅ FIX #26: Only mention refunds if event actually has tickets
              const hasTickets = after.pay_type && after.pay_type !== "Free";
              if (hasTickets) {
                organizerMessage += " All ticket holders have been refunded.";
              }

              await db
                  .collection("users")
                  .doc(after.user_id)
                  .collection("notifications")
                  .doc(organizerNotifId)
                  .set({
                    created_at: FieldValue.serverTimestamp(),
                    read: false,
                    type: "event_cancelled",
                    message: organizerMessage,
                    data: {
                      event_id: eventId,
                      event_name: after.name,
                      cancel_reason: after.cancel_reason || null,
                    },
                  });

              // Send FCM push notification to organizer (only for auto-cancellation)
              await sendFCMNotification(
                  after.user_id,
                  "Event Automatically Cancelled",
                  organizerMessage,
                  {
                    type: "event_cancelled",
                    event_id: eventId,
                    event_name: after.name,
                    cancel_reason: after.cancel_reason || "",
                  },
              );
            }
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

        // Collect FCM recipients for later
        const fcmUsers = [];

        // Sync event dates to related bookings & notify stakeholders
        if (datesChanged) {
          const bookingDocs = await db
              .collection("bookings")
              .where("event_id", "==", eventId)
              .get();
          bookingDocs.forEach((doc) => {
            const updates = {};
            if (after.start) updates.event_date = after.start;
            if (after.end) updates.event_end_date = after.end;
            batch.update(doc.ref, updates);
          });

          // Format date info for notifications (needed for both online and offline)
          const formatTs = (ts) => ts ? new Date(ts.seconds * 1000).toLocaleString("en-US", {
            month: "short", day: "numeric", year: "numeric",
            hour: "numeric", minute: "2-digit",
          }) : "N/A";
          const newStart = formatTs(after.start);
          const newEnd = formatTs(after.end);
          const ts = Date.now();

          // Skip attendee notifications for online events (they have different lifecycle)
          if (!after.is_online) {
            // Notify ticket buyers or invited attendees — reuse already-fetched docs
            const notifiedIds = new Set();
            if (after.visibility === "private") {
              docs.forEach((doc) => {
                const guestId = doc.data().contact_id || doc.data().user_id;
                if (guestId && guestId !== after.user_id) notifiedIds.add(guestId);
              });
            } else {
              docs.forEach((doc) => {
                const buyerId = doc.ref.parent.parent.id;
                if (buyerId && buyerId !== after.user_id) notifiedIds.add(buyerId);
              });
            }

            for (const userId of notifiedIds) {
              const notifRef = db.collection("users").doc(userId)
                  .collection("notifications").doc(`event_date_changed_${eventId}_${ts}`);
              batch.set(notifRef, {
                created_at: FieldValue.serverTimestamp(),
                read: false,
                type: "event_date_changed",
                message: `'${after.name}' has new dates: ${newStart} – ${newEnd}`,
                data: {
                  event_id: eventId,
                  event_name: after.name,
                  new_start: after.start,
                  new_end: after.end,
                },
              });
              fcmUsers.push({userId, type: "attendee"});
            }
          }

          // Notify vendors of booked services about date change (for all event types)
          const notifiedVendors = new Set();
          bookingDocs.forEach((doc) => {
            const vendorId = doc.data().vendor_id;
            if (vendorId && !notifiedVendors.has(vendorId)) {
              notifiedVendors.add(vendorId);
              const notifRef = db.collection("users").doc(vendorId)
                  .collection("notifications").doc(`event_date_changed_vendor_${eventId}_${ts}`);
              batch.set(notifRef, {
                created_at: FieldValue.serverTimestamp(),
                read: false,
                type: "event_date_changed",
                message: `'${after.name}' (service: '${doc.data().listing_title}') has new dates: ${newStart} – ${newEnd}`,
                data: {
                  event_id: eventId,
                  event_name: after.name,
                  listing_id: doc.data().listing_id,
                  listing_title: doc.data().listing_title,
                  booking_id: doc.id,
                  new_start: after.start,
                  new_end: after.end,
                },
              });
              fcmUsers.push({userId: vendorId, type: "vendor"});
            }
          });
        }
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
          // ✅ FIX #27: Distinguish between FREE and PAID private events
          let message = `${after.name} has been canceled.`;
          if (after.pay_type && after.pay_type !== "Free") {
            message += ` You will be refunded for your ticket.`;
          }

          docs.forEach((doc) => {
            // inviteGuest uses contact_id, handleCreateEvent uses user_id
            const guestId = doc.data().contact_id || doc.data().user_id;
            if (!guestId) return;
            const notifId = `event_cancelled_${eventId}_${guestId}`;
            batch.set(
                db
                    .collection("users")
                    .doc(guestId)
                    .collection("notifications")
                    .doc(notifId),
                {
                  created_at: admin.firestore.FieldValue.serverTimestamp(),
                  message: message,
                  read: false,
                  type: "event_cancelled",
                  data: {
                    event_id: eventId,
                    event_name: after.name,
                  },
                },
            );
            fcmUsers.push({userId: guestId, type: "guest"});
          });
        }
        await batch.commit();

        // Send FCM notifications after batch commit
        for (const fcmUser of fcmUsers) {
          await sendFCMNotification(
              fcmUser.userId,
              "Event Date Changed",
              `'${after.name}' has new dates`,
              {
                type: "event_date_changed",
                event_id: eventId,
                event_name: after.name,
              },
          );
        }

        // Process booking payouts when event finishes
        if (after.status == "finished" && before.status != "finished") {
          try {
            const completedBookings = await db
                .collection("bookings")
                .where("event_id", "==", eventId)
                .where("status", "==", "completed")
                .where("payout_status", "==", "pending")
                .get();

            if (completedBookings.empty) return;

            const stripe = new Stripe(STRIPE_SECRET_KEY.value(), {
              apiVersion: "2024-06-20",
            });

            for (const bookingDoc of completedBookings.docs) {
              const booking = bookingDoc.data();
              try {
                // Get vendor's Stripe connected account
                const vendorDoc = await db.collection("users").doc(booking.vendor_id).get();
                const stripeAccountId = vendorDoc.data().stripe_account_id;
                if (!stripeAccountId) {
                  logger.error(`Vendor ${booking.vendor_id} has no Stripe account`);
                  continue;
                }

                // Transfer vendor payout to their connected account
                const transferParams = {
                  amount: Math.round(booking.vendor_payout * 100),
                  currency: "usd",
                  destination: stripeAccountId,
                  metadata: {
                    booking_id: bookingDoc.id,
                    event_id: eventId,
                  },
                };
                // Link to original charge so funds come from the booking payment
                if (booking.charge_id) {
                  transferParams.source_transaction = booking.charge_id;
                }
                await stripe.transfers.create(transferParams);

                // Update booking payout status
                await bookingDoc.ref.update({
                  payout_status: "transferred",
                  updated_at: FieldValue.serverTimestamp(),
                });

                // Notify vendor about payout
                const payoutNotifId = `booking_payout_${bookingDoc.id}`;
                await db
                    .collection("users")
                    .doc(booking.vendor_id)
                    .collection("notifications")
                    .doc(payoutNotifId)
                    .set({
                      created_at: FieldValue.serverTimestamp(),
                      read: false,
                      type: "booking_payout",
                      message: `Payment of $${booking.vendor_payout.toFixed(2)} for your service '${booking.listing_title}' has been released from escrow and transferred to your Stripe account. The event '${after.name}' has ended successfully.`,
                      data: {
                        booking_id: bookingDoc.id,
                        event_id: eventId,
                        event_name: after.name,
                        listing_id: booking.listing_id,
                        listing_title: booking.listing_title,
                        amount: booking.vendor_payout,
                      },
                    });

                // Send FCM push notification to vendor
                await sendFCMNotification(
                    booking.vendor_id,
                    "Payout Processed",
                    `Payment of $${booking.vendor_payout.toFixed(2)} transferred for '${booking.listing_title}'`,
                    {
                      type: "booking_payout",
                      booking_id: bookingDoc.id,
                      event_id: eventId,
                      event_name: after.name,
                    },
                );
              } catch (err) {
                logger.error(`Failed to process payout for booking ${bookingDoc.id}:`, err);
              }
            }
          } catch (err) {
            logger.error("Failed to process booking payouts:", err);
          }

          // Send review notifications to attendees/ticket buyers
          try {
            const reviewBatch = db.batch();
            const reviewFcmUsers = []; // Collect for FCM after batch commit
            const uniqueBuyerIds = new Set();

            if (after.visibility === "private") {
              const attendingDocs = await db
                  .collection("events").doc(eventId)
                  .collection("invitations")
                  .where("attending_status", "==", "Attending")
                  .get();
              attendingDocs.forEach((doc) => {
                const guestId = doc.data().contact_id || doc.data().user_id;
                if (guestId && guestId !== after.user_id) uniqueBuyerIds.add(guestId);
              });
            } else {
              const ticketDocs = await db
                  .collectionGroup("tickets")
                  .where("event.id", "==", eventId)
                  .get();
              ticketDocs.forEach((doc) => {
                const buyerId = doc.ref.parent.parent.id;
                if (buyerId && buyerId !== after.user_id) uniqueBuyerIds.add(buyerId);
              });
            }

            for (const buyerId of uniqueBuyerIds) {
              reviewBatch.set(
                  db.collection("users").doc(buyerId)
                      .collection("notifications").doc(`event_review_${eventId}_${buyerId}`),
                  {
                    created_at: FieldValue.serverTimestamp(),
                    read: false,
                    type: "event_review",
                    message: `How was '${after.name}'? Leave a review!`,
                    data: {
                      event_id: eventId,
                      event_name: after.name,
                      organizer_id: after.user_id,
                    },
                  },
              );
              reviewFcmUsers.push({userId: buyerId, type: "event_review"});
            }

            // Send service review notifications to event organizer for booked services
            const eventBookings = await db
                .collection("bookings")
                .where("event_id", "==", eventId)
                .where("status", "==", "completed")
                .get();

            for (const bookingDoc of eventBookings.docs) {
              const booking = bookingDoc.data();
              reviewBatch.set(
                  db.collection("users").doc(after.user_id)
                      .collection("notifications").doc(`service_review_${bookingDoc.id}`),
                  {
                    created_at: FieldValue.serverTimestamp(),
                    read: false,
                    type: "service_review",
                    message: `Rate your experience with '${booking.listing_title}'`,
                    data: {
                      booking_id: bookingDoc.id,
                      listing_id: booking.listing_id,
                      listing_type: booking.listing_type,
                      listing_title: booking.listing_title,
                      vendor_id: booking.vendor_id,
                      event_id: eventId,
                      event_name: after.name,
                    },
                  },
              );
            }
            reviewFcmUsers.push({userId: after.user_id, type: "service_review"});

            await reviewBatch.commit();

            // Send FCM notifications after batch commit
            for (const fcmUser of reviewFcmUsers) {
              if (fcmUser.type === "event_review") {
                await sendFCMNotification(
                    fcmUser.userId,
                    "Event Review",
                    `How was '${after.name}'? Leave a review!`,
                    {
                      type: "event_review",
                      event_id: eventId,
                      event_name: after.name,
                    },
                );
              } else if (fcmUser.type === "service_review") {
                await sendFCMNotification(
                    fcmUser.userId,
                    "Service Review",
                    "Rate your recent service experience",
                    {
                      type: "service_review",
                      event_id: eventId,
                      event_name: after.name,
                    },
                );
              }
            }
          } catch (err) {
            logger.error("Failed to send review notifications:", err);
          }
        }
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
const onBookingCreated = onDocumentCreated(
    "bookings/{bookingId}",
    async (event) => {
      const booking = event.data.data();
      const vendorId = booking.vendor_id;
      const customerId = booking.customer_id;

      // Fetch customer name
      const customerDoc = await db.collection("users").doc(customerId).get();
      const customerData = customerDoc.exists ? customerDoc.data() : {};
      const customerName = `${customerData.first_name || ""} ${customerData.last_name || ""}`.trim() || "Someone";

      const notifId = `booking_request_${event.params.bookingId}`;
      await db
          .collection("users")
          .doc(vendorId)
          .collection("notifications")
          .doc(notifId)
          .set({
            created_at: FieldValue.serverTimestamp(),
            read: false,
            type: "booking_request",
            message: `'${customerName}' requested to book '${booking.listing_title}'`,
            data: {
              booking_id: event.params.bookingId,
              customer_id: customerId,
              customer_name: customerName,
              listing_id: booking.listing_id,
              listing_title: booking.listing_title,
              price: booking.price,
              organizer_id: customerId,
            },
          });

      // Send FCM push notification
      await sendFCMNotification(
          vendorId,
          "Booking Request",
          `'${customerName}' requested to book '${booking.listing_title}'`,
          {
            type: "booking_request",
            booking_id: event.params.bookingId,
            customer_id: customerId,
            listing_title: booking.listing_title,
          },
      );
    },
);

const onBookingUpdated = onDocumentUpdated(
    "bookings/{bookingId}",
    async (event) => {
      const before = event.data.before.data();
      const after = event.data.after.data();

      if (before.status === after.status) return;

      const customerId = after.customer_id;
      const notifId = `booking_update_${event.params.bookingId}_${after.status}`;

      if (after.status === "completed") {
        // Notify vendor that payment was completed
        const vendorId = after.vendor_id;
        const vendorNotifId = `booking_completed_${event.params.bookingId}`;

        // Fetch customer name for the notification
        const customerDoc = await db.collection("users").doc(customerId).get();
        const customerData = customerDoc.exists ? customerDoc.data() : {};
        const customerName = `${customerData.first_name || ""} ${customerData.last_name || ""}`.trim() || "Someone";

        await db
            .collection("users")
            .doc(vendorId)
            .collection("notifications")
            .doc(vendorNotifId)
            .set({
              created_at: FieldValue.serverTimestamp(),
              read: false,
              type: "booking_completed",
              message: `'${customerName}' has completed payment for '${after.listing_title}'`,
              data: {
                booking_id: event.params.bookingId,
                listing_id: after.listing_id,
                listing_title: after.listing_title,
                status: after.status,
                vendor_payout: after.vendor_payout,
                organizer_id: customerId,
              },
            });

        // Send FCM push notification
        await sendFCMNotification(
            vendorId,
            "Booking Completed",
            `'${customerName}' completed payment for '${after.listing_title}'`,
            {
              type: "booking_completed",
              booking_id: event.params.bookingId,
              listing_title: after.listing_title,
              vendor_payout: after.vendor_payout,
            },
        );
        return;
      }

      let message;
      if (after.status === "confirmed") {
        message = `Your booking for ${after.listing_title} has been confirmed!`;
      } else if (after.status === "cancelled") {
        message = `Your booking for ${after.listing_title} has been declined.`;
      } else {
        return;
      }

      await db
          .collection("users")
          .doc(customerId)
          .collection("notifications")
          .doc(notifId)
          .set({
            created_at: FieldValue.serverTimestamp(),
            read: false,
            type: after.status === "confirmed" ? "booking_confirmed" : "booking_declined",
            message,
            data: {
              booking_id: event.params.bookingId,
              listing_id: after.listing_id,
              listing_title: after.listing_title,
              status: after.status,
              vendor_id: after.vendor_id,
            },
          });
    },
);

const onNotificationCreated = onDocumentCreated(
    "users/{userId}/notifications/{notificationId}",
    async (event) => {
      const userId = event.params.userId;
      // Increment counter instead of re-counting all unread notifications
      await db
          .collection("realtime_data")
          .doc(userId)
          .update({notification_count: FieldValue.increment(1)});
    },
);

// ✅ FIX #3: Retry failed webhooks every 5 minutes
const retryFailedWebhooks = functions.pubsub
    .schedule("every 5 minutes")
    .onRun(async (context) => {
      try {
        const failedWebhooks = await db
            .collection("failed_webhooks")
            .where("retry_count", "<", 5)
            .orderBy("failed_at", "asc")
            .limit(10)
            .get();

        for (const doc of failedWebhooks.docs) {
          const webhook = doc.data();

          try {
            const metadata = webhook.payload;
            if (!metadata) {
              logger.warn("No payload in failed webhook:", doc.id);
              continue;
            }

            // Attempt to create ticket document
            await db
                .collection("users")
                .doc(metadata.userId)
                .collection("tickets")
                .doc(metadata.docId)
                .set({
                  user_id: metadata.userId,
                  contract_address: metadata.contractAddress,
                  wallet_address: metadata.walletAddress,
                  event: {
                    id: metadata.eventId,
                  },
                  used: false,
                  ticket_id: metadata.ticketId,
                  quantity: parseInt(metadata.quantity),
                  price: parseFloat(metadata.price),
                  charge_id: metadata.charge_id || webhook.charge_id,
                  is_fiat: true,
                  created_at: admin.firestore.FieldValue.serverTimestamp(),
                }, {merge: true});

            // Mark as recovered
            await doc.ref.update({
              status: "recovered",
              recovered_at: admin.firestore.FieldValue.serverTimestamp(),
            });

            logger.info(`Recovered failed webhook: ${doc.id}`);
          } catch (error) {
            // Increment retry count
            await doc.ref.update({
              retry_count: webhook.retry_count + 1,
              last_error: error.message,
              last_retry_at: admin.firestore.FieldValue.serverTimestamp(),
            });

            logger.error(`Retry attempt failed for webhook ${doc.id}:`, error);
          }
        }
      } catch (error) {
        logger.error("Error in retryFailedWebhooks:", error);
      }
    });

// ✅ FIX #25: Clean up expired nonce reservations every minute to prevent accumulation
const cleanupExpiredNonces = functions.pubsub
    .schedule("every 1 minutes")
    .onRun(async (context) => {
      try {
        const now = admin.firestore.Timestamp.now();
        const snapshot = await db.collection("nonce_reservations")
            .where("expiresAt", "<", now)
            .get();

        if (snapshot.empty) {
          logger.info("No expired nonce reservations to clean up");
          return;
        }

        const batch = db.batch();
        snapshot.docs.forEach((doc) => {
          batch.delete(doc.ref);
        });

        await batch.commit();
        logger.info(`Cleaned up ${snapshot.size} expired nonce reservations`);
      } catch (error) {
        logger.error("Error in cleanupExpiredNonces:", error);
      }
    });

module.exports = {
  onUserSignup,
  onUserUpdate,
  onEventUpdate,
  onEventReviewed,
  onTicketCreated,
  onTicketDeleted,
  onVideoDelete,
  onVenueWrite,
  onDecorationsWrite,
  onCateringsWrite,
  onNotificationCreated,
  onBookingCreated,
  onBookingUpdated,
  onVenueReviewed,
  onCateringReviewed,
  onDecorationReviewed,
  retryFailedWebhooks,
  cleanupExpiredNonces,  // ✅ FIX #25: Cleanup task for nonce reservations
};
