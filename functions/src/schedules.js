const {onSchedule} = require("firebase-functions/v2/scheduler");
const {
  STRIPE_SECRET_KEY,
  db,
} = require("./common/firebase");
const {Timestamp, FieldValue} = require("firebase-admin/firestore");
const {Stripe} = require("stripe");
const pLimit = require("@common.js/p-limit");
const logger = require("firebase-functions/logger");
const {admin} = require("./common/firebase");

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
        ttl: 3600,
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
  } catch (err) {
    logger.error(`Failed to send FCM notification to ${userId}:`, err);
  }
}

async function processRelease(stripe, ticket, destination) {
  const ticketData = ticket.data();
  // Use idempotency key to prevent duplicate transfers
  const idempotencyKey = `release_${ticket.id}`;
  try {
    await stripe.transfers.create({
      amount: ticketData.actual_amount,
      currency: "usd",
      source_transaction: ticketData.charge_id,
      destination: destination,
    }, {idempotencyKey});
    return {amount: ticketData.actual_amount, success: true, ticketId: ticket.id};
  } catch (e) {
    logger.error("transfer failed:", ticket.id, e);
    return {amount: 0, success: false, ticketId: ticket.id, error: e.message};
  }
}
const checkEventTime = onSchedule(
    {
      schedule: "every 2 minutes",
      timeoutSeconds: 540,
      memory: "1GiB",
      secrets: [STRIPE_SECRET_KEY],
    },
    async (event) => {
      const now = Timestamp.now();

      // Recover events stuck in "processing" for over 10 minutes
      const tenMinAgo = new Date(now.toDate().getTime() - 10 * 60 * 1000);
      const stuckEvents = await db
          .collection("events")
          .where("status", "==", "processing")
          .get();
      for (const doc of stuckEvents.docs) {
        const startedAt = doc.data().processing_started_at;
        // Reset if processing_started_at is missing (old events) or older than 10 min
        if (!startedAt || startedAt.toDate() <= tenMinAgo) {
          logger.warn(`Resetting stuck event ${doc.id} from processing to editable`);
          await doc.ref.update({status: "editable"});
        }
      }

      // Fetch editable events whose end time has passed
      const snapshot = await db
          .collection("events")
          .where("status", "==", "editable")
          .where("end", "<=", now)
          .get();
      if (snapshot.docs.length === 0) return;
      const stripe = new Stripe(STRIPE_SECRET_KEY.value(), {
        apiVersion: "2024-06-20",
      });
      const limit = pLimit.default(10);

      // Process events one at a time. (Used to be sequential to avoid
      // on-chain nonce collisions; that constraint is gone with the chain
      // removed, but the simple sequential loop is still fine for the
      // current volume.)
      for (const eventDoc of snapshot.docs) {
        const eventData = eventDoc.data();
        const eventId = eventDoc.id;
        try {
          // Atomically claim this event for processing to prevent double-execution.
          try {
            await db.runTransaction(async (t) => {
              const freshDoc = await t.get(eventDoc.ref);
              if (freshDoc.data().status !== "editable") {
                throw new Error("already_processing");
              }
              t.update(eventDoc.ref, {
                status: "processing",
                processing_started_at: Timestamp.now(),
              });
            });
          } catch (e) {
            if (e.message === "already_processing") continue;
            throw e;
          }

          // Skip public processing if the event is private, free, or online
          if (
            eventData.visibility === "private" ||
            eventData.pay_type == "Free" ||
            eventData.is_online === true
          ) {
            await eventDoc.ref.update({status: "finished"});
            continue;
          }

          // Blockchain layer removed — no per-event contract handle needed.
          const ticketsSnap = await db
              .collectionGroup("tickets")
              .where("event.id", "==", eventId)
              .get();

          const tickets = ticketsSnap.docs;
          // Exclude organizer's own tickets from counts
          const attendeeTickets = tickets.filter(
              (doc) => doc.data().user_id !== eventData.user_id,
          );

          // Post-event: check attendance against min_attendance_percent.
          //
          // Formula (as agreed with product):
          //     attendancePercent = 100 * totalVerifications / totalPurchases
          // Where both numerator and denominator count PEOPLE (sum of the
          // `quantity` field), not ticket docs — one purchase doc can cover
          // multiple attendees (e.g. a group of 3 = one doc with quantity=3).
          // Counting docs would mis-weight group purchases vs individual ones.
          //
          //   attendancePercent < min_attendance_percent  →  cancel
          //   attendancePercent ≥ min_attendance_percent  →  finish
          const totalPurchases = attendeeTickets.reduce(
              (sum, doc) => sum + (doc.data().quantity || 0),
              0,
          );
          const totalVerifications = attendeeTickets.reduce(
              (sum, doc) =>
                sum + (doc.data().used ? (doc.data().quantity || 0) : 0),
              0,
          );
          const minPercent = eventData.min_attendance_percent ?? 50;
          const usedPercent = totalPurchases > 0 ?
              (totalVerifications / totalPurchases) * 100 :
              0;
          const isAttendanceMet =
              totalPurchases > 0 && usedPercent >= minPercent;

          if (isAttendanceMet) {
            // Mark finished in Firestore. Used to be followed by an
            // on-chain finishEvent + USDC payout; with the chain removed,
            // payouts now run purely through Stripe transfers below.
            await eventDoc.ref.update({status: "finished"});

            // Prepare user and ticket data
            const userRef = db.collection("users").doc(eventData.user_id);
            const userDoc = await userRef.get();
            const stripeAccountId = userDoc.data()?.stripe_account_id;

            // Process fiat releases in chunks of 10 (Stripe transfers)
            const fiatTickets = tickets.filter((doc) => doc.data().is_fiat);
            const releaseResults = [];
            if (stripeAccountId && fiatTickets.length > 0) {
              for (let i = 0; i < fiatTickets.length; i += 10) {
                const chunk = fiatTickets.slice(i, i + 10);
                const chunkResults = await Promise.all(
                    chunk.map((ticket) =>
                      limit(() => processRelease(stripe, ticket, stripeAccountId)),
                    ),
                );
                releaseResults.push(...chunkResults);
              }
            } else if (fiatTickets.length > 0) {
              logger.error(
                  `Event ${eventId}: organizer ${eventData.user_id} has no Stripe account. ` +
                  `${fiatTickets.length} fiat ticket payouts skipped.`,
              );
            }

            // Check if any transfers failed
            const failedTransfers = releaseResults.filter((r) => !r.success);
            if (failedTransfers.length > 0) {
              logger.error(
                  `Event ${eventId}: ${failedTransfers.length}/${releaseResults.length} ` +
                  `transfers failed. Setting status to payout_pending.`,
              );
              await eventDoc.ref.update({
                status: "payout_pending",
                failed_payouts: failedTransfers.map((r) => ({
                  ticket_id: r.ticketId,
                  error: r.error,
                })),
              });
            }

            // Calculate amounts for transaction record (Stripe-only now —
            // USDC tickets no longer exist).
            const fiatAmount = releaseResults
                .filter((r) => r.success)
                .reduce((sum, r) => sum + r.amount, 0);

            // Prepare and commit batched writes
            const batch = db.batch();
            const notificationRef = userRef.collection("notifications").doc();

            batch.set(notificationRef, {
              created_at: FieldValue.serverTimestamp(),
              type: "event_fund",
              message: `'${eventData.name}' has been ended. Check transaction history.`,
              read: false,
            });

            // Only write transaction record if there are actual earnings
            if (fiatAmount > 0) {
              const transactionRef = userRef.collection("transactions").doc();
              batch.set(transactionRef, {
                created_at: FieldValue.serverTimestamp(),
                event: {
                  id: eventId,
                  name: eventData.name,
                },
                type: "fund",
                fiat_amount: fiatAmount,
              });
            }
            await batch.commit();

            // Send FCM notification about event fund
            await sendFCMNotification(
                eventData.user_id,
                "Event Ended",
                `'${eventData.name}' has ended. Check your transaction history.`,
                {
                  type: "event_fund",
                  event_id: eventId,
                  event_name: eventData.name,
                  fiat_amount: fiatAmount,
                },
            );
          } else {
            // Cancel in Firestore — used to also call on-chain cancelEvent
            // and burn USDC ticket NFTs. With the chain gone, the Firestore
            // update plus the Stripe refund pass below is the whole story.
            await eventDoc.ref.update({
              status: "cancelled",
              cancel_reason: "low_attendance",
            });

            // Refund fiat ticket holders in chunks of 10
            const fiatTickets = tickets.filter((doc) => doc.data().is_fiat);
            for (let i = 0; i < fiatTickets.length; i += 10) {
              const chunk = fiatTickets.slice(i, i + 10);
              for (const ticketDoc of chunk) {
                const td = ticketDoc.data();
                try {
                  if (td.charge_id && td.actual_amount) {
                    await stripe.refunds.create({
                      charge: td.charge_id,
                      amount: td.actual_amount,
                    });
                  }
                  // Delete ticket and write refund transaction + notification
                  const refundBatch = db.batch();
                  refundBatch.delete(ticketDoc.ref);
                  refundBatch.set(
                      db.collection("users")
                          .doc(td.user_id)
                          .collection("transactions")
                          .doc(),
                      {
                        user_id: td.user_id,
                        event: {id: eventId, name: eventData.name},
                        type: "refund",
                        price: td.price,
                        is_fiat: true,
                        actual_amount: td.actual_amount ?? 0,
                        quantity: td.quantity,
                        created_at: FieldValue.serverTimestamp(),
                      },
                  );
                  refundBatch.set(
                      db.collection("users")
                          .doc(td.user_id)
                          .collection("notifications")
                          .doc(),
                      {
                        created_at: FieldValue.serverTimestamp(),
                        type: "refund",
                        message: `'${eventData.name}' was cancelled. Your refund has been processed.`,
                        read: false,
                      },
                  );
                  await refundBatch.commit();
                } catch (refundErr) {
                  logger.error(`Refund failed for ticket ${ticketDoc.id}:`, refundErr);
                  await ticketDoc.ref.update({refund_status: "failed"});
                }
              }
            }

            // Refund completed booking payments to the event organizer
            const completedBookings = await db
                .collection("bookings")
                .where("event_id", "==", eventId)
                .where("status", "==", "completed")
                .get();
            for (const bookingDoc of completedBookings.docs) {
              const booking = bookingDoc.data();
              try {
                if (booking.charge_id) {
                  await stripe.refunds.create({
                    charge: booking.charge_id,
                    amount: Math.round(booking.price * 100),
                  });
                } else if (booking.payment_intent_id) {
                  await stripe.refunds.create({
                    payment_intent: booking.payment_intent_id,
                  });
                }
                const refundBatch = db.batch();
                refundBatch.update(bookingDoc.ref, {
                  status: "refunded",
                  payout_status: "refunded",
                  updated_at: FieldValue.serverTimestamp(),
                });
                refundBatch.set(
                    db.collection("users")
                        .doc(booking.customer_id)
                        .collection("transactions")
                        .doc(),
                    {
                      user_id: booking.customer_id,
                      event: {id: eventId, name: eventData.name},
                      booking_id: bookingDoc.id,
                      type: "booking_refund",
                      amount: booking.price,
                      listing_title: booking.listing_title,
                      created_at: FieldValue.serverTimestamp(),
                    },
                );
                refundBatch.set(
                    db.collection("users")
                        .doc(booking.customer_id)
                        .collection("notifications")
                        .doc(),
                    {
                      created_at: FieldValue.serverTimestamp(),
                      type: "booking_refund",
                      message: `Your booking for '${booking.listing_title}' has been refunded. '${eventData.name}' was cancelled.`,
                      read: false,
                    },
                );
                // Notify the vendor that the booking was cancelled
                refundBatch.set(
                    db.collection("users")
                        .doc(booking.vendor_id)
                        .collection("notifications")
                        .doc(),
                    {
                      created_at: FieldValue.serverTimestamp(),
                      type: "booking_cancelled",
                      message: `Booking for '${booking.listing_title}' was cancelled. '${eventData.name}' was cancelled due to low attendance.`,
                      read: false,
                    },
                );
                await refundBatch.commit();

                // Send FCM notifications after batch commit
                await sendFCMNotification(
                    booking.customer_id,
                    "Booking Refunded",
                    `Your booking for '${booking.listing_title}' has been refunded`,
                    {
                      type: "booking_refund",
                      booking_id: bookingDoc.id,
                      event_id: eventId,
                      event_name: eventData.name,
                    },
                );

                await sendFCMNotification(
                    booking.vendor_id,
                    "Booking Cancelled",
                    `Booking for '${booking.listing_title}' was cancelled`,
                    {
                      type: "booking_cancelled",
                      booking_id: bookingDoc.id,
                      event_id: eventId,
                      event_name: eventData.name,
                    },
                );
              } catch (bookingRefundErr) {
                logger.error(`Booking refund failed for ${bookingDoc.id}:`, bookingRefundErr);
              }
            }

            // Notify the organizer
            const orgRef = db.collection("users").doc(eventData.user_id);
            await orgRef.collection("notifications").doc().set({
              created_at: FieldValue.serverTimestamp(),
              type: "event_cancelled",
              message: `'${eventData.name}' was cancelled due to low attendance.`,
              read: false,
              data: {event_id: eventId},
            });
          }
        } catch (e) {
          logger.error(`error event ${eventId} finishing:`, e);
        }
      }
    },
);

const cancelExpiredBookings = onSchedule(
    {
      schedule: "every 6 hours",
      secrets: [STRIPE_SECRET_KEY],
    },
    async () => {
      const sevenDaysAgo = Timestamp.fromDate(
          new Date(Date.now() - 7 * 24 * 60 * 60 * 1000),
      );

      const expiredBookings = await db
          .collection("bookings")
          .where("status", "==", "confirmed")
          .where("updated_at", "<", sevenDaysAgo)
          .get();

      if (expiredBookings.empty) return;

      const stripe = new Stripe(STRIPE_SECRET_KEY.value(), {
        apiVersion: "2024-06-20",
      });

      for (const doc of expiredBookings.docs) {
        const booking = doc.data();
        try {
          // Cancel the PaymentIntent on Stripe
          if (booking.payment_intent_id) {
            await stripe.paymentIntents.cancel(booking.payment_intent_id);
          }

          await doc.ref.update({
            status: "cancelled",
            cancel_reason: "payment_expired",
            updated_at: FieldValue.serverTimestamp(),
          });

          // Notify the vendor
          await db
              .collection("users")
              .doc(booking.vendor_id)
              .collection("notifications")
              .doc(`booking_expired_${doc.id}`)
              .set({
                created_at: FieldValue.serverTimestamp(),
                read: false,
                type: "booking_expired",
                message: `Booking for '${booking.listing_title}' was cancelled due to payment expiry.`,
                data: {
                  booking_id: doc.id,
                  listing_id: booking.listing_id,
                  listing_title: booking.listing_title,
                },
              });

          // Send FCM push notification
          await sendFCMNotification(
              booking.vendor_id,
              "Booking Expired",
              `Booking for '${booking.listing_title}' was cancelled due to payment expiry`,
              {
                type: "booking_expired",
                booking_id: doc.id,
                listing_title: booking.listing_title,
              },
          );
        } catch (e) {
          logger.error(`Failed to cancel expired booking ${doc.id}:`, e);
        }
      }
    },
);

const retryFailedPayouts = onSchedule(
    {
      schedule: "every 30 minutes",
      secrets: [STRIPE_SECRET_KEY],
    },
    async () => {
      const pendingEvents = await db
          .collection("events")
          .where("status", "==", "payout_pending")
          .get();

      if (pendingEvents.empty) return;

      const stripe = new Stripe(STRIPE_SECRET_KEY.value(), {
        apiVersion: "2024-06-20",
      });
      const limit = pLimit.default(5);

      const promises = pendingEvents.docs.map((eventDoc) =>
        limit(async () => {
          const eventData = eventDoc.data();
          const eventId = eventDoc.id;
          try {
            const userRef = db.collection("users").doc(eventData.user_id);
            const userDoc = await userRef.get();
            const stripeAccountId = userDoc.data()?.stripe_account_id;
            if (!stripeAccountId) {
              logger.error(`Retry payout: organizer ${eventData.user_id} has no Stripe account`);
              return;
            }

            // Only retry tickets that previously failed
            const failedTicketIds = (eventData.failed_payouts || [])
                .map((p) => p.ticket_id);
            if (failedTicketIds.length === 0) return;

            const ticketsSnap = await db
                .collectionGroup("tickets")
                .where("event.id", "==", eventId)
                .get();
            const fiatTickets = ticketsSnap.docs.filter((doc) =>
              doc.data().is_fiat && failedTicketIds.includes(doc.id),
            );

            const results = await Promise.all(
                fiatTickets.map((ticket) =>
                  processRelease(stripe, ticket, stripeAccountId),
                ),
            );

            const stillFailed = results.filter((r) => !r.success);
            if (stillFailed.length === 0) {
              await eventDoc.ref.update({
                status: "finished",
                failed_payouts: FieldValue.delete(),
              });
              logger.info(`Event ${eventId}: all payouts retried successfully`);
            } else {
              // Update failed_payouts list
              const retryCount = (eventData.payout_retry_count || 0) + 1;
              if (retryCount >= 6) {
                // After ~3 hours of retries, mark as needing manual intervention
                await eventDoc.ref.update({
                  payout_retry_count: retryCount,
                  failed_payouts: stillFailed.map((r) => ({
                    ticket_id: r.ticketId,
                    error: r.error,
                  })),
                });
                logger.error(
                    `Event ${eventId}: payouts failed after ${retryCount} retries. ` +
                    `Manual intervention required.`,
                );
              } else {
                await eventDoc.ref.update({
                  payout_retry_count: retryCount,
                  failed_payouts: stillFailed.map((r) => ({
                    ticket_id: r.ticketId,
                    error: r.error,
                  })),
                });
              }
            }
          } catch (e) {
            logger.error(`Retry payout error for event ${eventId}:`, e);
          }
        }),
      );
      await Promise.all(promises);
    },
);

const retryFailedRefunds = onSchedule(
    {
      schedule: "every 30 minutes",
      secrets: [STRIPE_SECRET_KEY],
    },
    async () => {
      const stripe = new Stripe(STRIPE_SECRET_KEY.value(), {
        apiVersion: "2024-06-20",
      });

      // Find tickets marked as refund_failed for cancelled events
      const failedTickets = await db
          .collectionGroup("tickets")
          .where("refund_status", "==", "failed")
          .limit(100)
          .get();

      if (failedTickets.empty) return;

      const limit = pLimit.default(5);
      const promises = failedTickets.docs.map((ticketDoc) =>
        limit(async () => {
          const ticketData = ticketDoc.data();
          try {
            // Only retry fiat refunds — USDC refunds are handled on-chain
            if (ticketData.is_fiat && ticketData.charge_id) {
              await stripe.refunds.create({
                charge: ticketData.charge_id,
                amount: ticketData.actual_amount,
              });
            }

            // Refund succeeded — delete ticket and write transaction
            const batch = db.batch();
            batch.delete(ticketDoc.ref);
            batch.set(
                db.collection("users")
                    .doc(ticketData.user_id)
                    .collection("transactions")
                    .doc(),
                {
                  user_id: ticketData.user_id,
                  event: {
                    id: ticketData.event.id,
                    name: ticketData.event.name,
                  },
                  type: "refund",
                  price: ticketData.price,
                  is_fiat: ticketData.is_fiat,
                  actual_amount: ticketData.actual_amount ?? 0,
                  quantity: ticketData.quantity,
                  created_at: FieldValue.serverTimestamp(),
                },
            );
            batch.set(
                db.collection("users")
                    .doc(ticketData.user_id)
                    .collection("notifications")
                    .doc(),
                {
                  created_at: FieldValue.serverTimestamp(),
                  message: `Your refund for '${ticketData.event.name}' has been successfully processed.`,
                  read: false,
                },
            );
            await batch.commit();
            logger.info(`Retry refund succeeded for ticket ${ticketDoc.id}`);
          } catch (e) {
            const retryCount = (ticketData.refund_retry_count || 0) + 1;
            await ticketDoc.ref.update({refund_retry_count: retryCount});
            logger.error(`Retry refund failed for ticket ${ticketDoc.id} (attempt ${retryCount}):`, e);
          }
        }),
      );
      await Promise.all(promises);
    },
);

// Sweeper for stale Firestore reservations. Used to also call the smart
// contract's `releaseReserved` to free the on-chain hold; with the chain
// removed, the only state to clean up is the Firestore doc itself.
//
// Drives off `expires_at` so the sweeper matches whatever TTL
// `reserveTicket` wrote (currently 30 min). Anything still flagged
// `active` past its own expiry timestamp is moved to `expired`.
const releaseOrphanedReservations = onSchedule(
    {
      schedule: "every 5 minutes",
    },
    async () => {
      const now = Timestamp.now();

      const stale = await db
          .collectionGroup("reservations")
          .where("status", "==", "active")
          .where("expires_at", "<", now)
          .limit(200)
          .get();
      if (stale.empty) return;

      const batch = db.batch();
      for (const resDoc of stale.docs) {
        batch.update(resDoc.ref, {
          status: "expired",
          expired_at: FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      logger.info(`Marked ${stale.size} stale reservations as expired`);
    },
);

module.exports = {
  checkEventTime,
  cancelExpiredBookings,
  retryFailedPayouts,
  retryFailedRefunds,
  releaseOrphanedReservations,
};
