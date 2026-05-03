const {onSchedule} = require("firebase-functions/v2/scheduler");
const {
  PLATFORM_WALLET_PRIVATE_KEY,
  STRIPE_SECRET_KEY,
  db,
} = require("./common/firebase");
const fs = require("fs");
const {ethers} = require("ethers");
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
// Grace window after the event start time before we judge "low attendance".
// Set to 0 — the check fires as soon as the event start time has passed.
// This assumes door check-ins happen BEFORE the event starts, so by the
// time `now >= start` the verified count should already reflect real
// attendance. The schedule runs every 2 min, so in practice the check fires
// 0–2 min after start.
const ATTENDANCE_GRACE_MS = 0;

const checkEventTime = onSchedule(
    {
      schedule: "every 2 minutes",
      timeoutSeconds: 540,
      memory: "1GiB",
      secrets: [PLATFORM_WALLET_PRIVATE_KEY, STRIPE_SECRET_KEY],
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

      // Shared infra for both passes (start-time low-attendance + end-time finish).
      const stripe = new Stripe(STRIPE_SECRET_KEY.value(), {
        apiVersion: "2024-06-20",
      });
      const provider = new ethers.JsonRpcProvider(process.env.RPC_URL);
      const relayerWallet = new ethers.Wallet(
          PLATFORM_WALLET_PRIVATE_KEY.value(),
          provider,
      );
      const ABI = JSON.parse(
          fs.readFileSync("./abi/nft.json", {encoding: "utf8"}),
      ).abi;
      const limit = pLimit.default(10);

      // ─────────────────────────────────────────────────────────────
      // PASS 1 — Start-time low-attendance cancellation
      // ─────────────────────────────────────────────────────────────
      // Cancel offline / public / paid events EARLY (right after doors open)
      // when too few ticket holders actually showed up. The metric is the
      // count of VERIFIED tickets (tickets where `used == true`, i.e. the
      // door scanned the QR), not just the count of purchased tickets.
      // Cancelling at start instead of waiting until end means refunds are
      // issued sooner and the organizer/attendees aren't kept hanging.
      //
      // We give a `ATTENDANCE_GRACE_MS` window after the start time before
      // making the call, so a normal check-in queue has had a chance to
      // process arrivals.
      const startCutoff = Timestamp.fromMillis(
          now.toMillis() - ATTENDANCE_GRACE_MS,
      );
      const startedSnap = await db
          .collection("events")
          .where("status", "==", "editable")
          .where("start", "<=", startCutoff)
          .get();
      for (const eventDoc of startedSnap.docs) {
        const eventData = eventDoc.data();
        // Only public + paid + offline events run this attendance check.
        if (
          eventData.visibility === "private" ||
          eventData.pay_type === "Free" ||
          eventData.is_online === true
        ) continue;
        // Skip events that have already passed their end time — those are
        // PASS 2's job (and would otherwise be processed twice in the same run).
        if (eventData.end && eventData.end.toMillis() <= now.toMillis()) {
          continue;
        }

        try {
          const ticketsSnap = await db
              .collectionGroup("tickets")
              .where("event.id", "==", eventDoc.id)
              .get();
          const attendeeTickets = ticketsSnap.docs.filter(
              (doc) => doc.data().user_id !== eventData.user_id,
          );
          // VERIFIED = ticket holders who actually had their QR scanned at
          // the door. A purchased-but-not-checked-in ticket doesn't count
          // toward attendance — those are essentially "ghost" buyers.
          const verifiedQuantity = attendeeTickets
              .filter((doc) => doc.data().used)
              .reduce(
                  (sum, doc) => sum + (doc.data().quantity || 1),
                  0,
              );

          // The metric is verifications vs TOTAL TICKET CAPACITY, not vs
          // purchasers. Reason: a purchaser who never checks in shouldn't
          // shrink the denominator and trick the formula into passing
          // (e.g. 5 sold + 5 verified = 100% under purchaser-based math
          // even though the venue is empty). Capacity-based math captures
          // real attendance against what the organizer planned for.
          const totalCapacity = (eventData.tickets || []).reduce(
              (sum, t) => sum + ((t && t.quantity) || 0),
              0,
          );
          if (totalCapacity === 0) continue; // Misconfigured event — skip.

          const minPercent = eventData.min_attendance_percent ?? 50;
          const verifiedPercent =
            (verifiedQuantity / totalCapacity) * 100;

          if (verifiedPercent >= minPercent) continue;

          logger.info(
              `Event ${eventDoc.id}: low attendance at start ` +
              `(${verifiedQuantity}/${totalCapacity} verified vs capacity, ` +
              `${verifiedPercent.toFixed(1)}% < ${minPercent}%). Cancelling.`,
          );

          // Flip status FIRST. The onEventUpdate trigger fires on this
          // change and runs cancelPublicEvent, which now refunds tickets
          // AND bookings (idempotently). We don't need to inline that work.
          await eventDoc.ref.update({
            status: "cancelled",
            cancel_reason: "low_attendance",
          });

          // Best-effort on-chain cancel — keeps the smart contract state in
          // sync with Firestore. Failures are logged but don't block: the
          // off-chain refund pass already ran via the trigger.
          try {
            const contract = new ethers.Contract(
                eventData.contract_address,
                ABI,
                relayerWallet,
            );
            const tx = await contract.cancelEvent();
            await tx.wait();
          } catch (chainErr) {
            logger.error(
                "On-chain cancelEvent failed (start-time pass)",
                eventDoc.id,
                chainErr,
            );
          }
        } catch (err) {
          logger.error(
              `Start-time attendance check failed for ${eventDoc.id}:`,
              err,
          );
        }
      }

      // ─────────────────────────────────────────────────────────────
      // PASS 2 — End-time finish (and fallback cancel)
      // ─────────────────────────────────────────────────────────────
      // Fetch editable events whose end time has passed
      const snapshot = await db
          .collection("events")
          .where("status", "==", "editable")
          .where("end", "<=", now)
          .get();
      if (snapshot.docs.length === 0) return;

      // Process events one at a time to avoid on-chain nonce collisions.
      // Stripe transfers within each event stay concurrent via pLimit.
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

          const contract = new ethers.Contract(
              eventData.contract_address,
              ABI,
              relayerWallet,
          );

          const ticketsSnap = await db
              .collectionGroup("tickets")
              .where("event.id", "==", eventId)
              .get();

          const tickets = ticketsSnap.docs;
          // Exclude organizer's own tickets from counts
          const attendeeTickets = tickets.filter(
              (doc) => doc.data().user_id !== eventData.user_id,
          );

          // Post-event fallback: same verifications-vs-capacity metric as
          // PASS 1, so this fallback agrees with the start-time call.
          // Why capacity (not purchasers) as the denominator: a purchaser
          // who never checks in shouldn't shrink the denominator and let a
          // mostly-empty venue pass the threshold.
          const verifiedQuantity = attendeeTickets
              .filter((doc) => doc.data().used)
              .reduce(
                  (sum, doc) => sum + (doc.data().quantity || 1),
                  0,
              );
          const totalCapacity = (eventData.tickets || []).reduce(
              (sum, t) => sum + ((t && t.quantity) || 0),
              0,
          );
          const minPercent = eventData.min_attendance_percent ?? 50;
          const usedPercent = totalCapacity > 0 ?
              (verifiedQuantity / totalCapacity) * 100 :
              0;
          const isAttendanceMet = totalCapacity > 0 &&
              usedPercent >= minPercent;

          if (isAttendanceMet) {
            // Finish in Firestore first, then attempt on-chain
            await eventDoc.ref.update({status: "finished"});

            // On-chain finishEvent — sequential, no nonce collision
            try {
              const tx = await contract.finishEvent();
              await tx.wait();
            } catch (error) {
              logger.error("finishEvent on-chain failed", eventId, error);
            }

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

            // Calculate amounts for transaction record
            const fiatAmount = releaseResults
                .filter((r) => r.success)
                .reduce((sum, r) => sum + r.amount, 0);
            const usdcAmount = tickets
                .filter((doc) => !doc.data().is_fiat)
                .reduce(
                    (sum, doc) => sum + doc.data().price * doc.data().quantity,
                    0,
                );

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
            if (fiatAmount > 0 || usdcAmount > 0) {
              const transactionRef = userRef.collection("transactions").doc();
              batch.set(transactionRef, {
                created_at: FieldValue.serverTimestamp(),
                event: {
                  id: eventId,
                  name: eventData.name,
                },
                type: "fund",
                usdc_amount: usdcAmount,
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
                  usdc_amount: usdcAmount,
                },
            );
          } else {
            // Cancel in Firestore first, then attempt on-chain
            await eventDoc.ref.update({
              status: "cancelled",
              cancel_reason: "low_attendance",
            });

            // On-chain cancelEvent — sequential, no nonce collision
            try {
              const tx = await contract.cancelEvent();
              await tx.wait();
            } catch (e) {
              logger.error("cancelEvent on-chain failed", eventDoc.id, e);
            }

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

const releaseOrphanedReservations = onSchedule(
    {
      schedule: "every 10 minutes",
      secrets: [PLATFORM_WALLET_PRIVATE_KEY],
    },
    async () => {
      // Find events that have reservations older than 15 minutes
      const fifteenMinAgo = Timestamp.fromDate(
          new Date(Date.now() - 15 * 60 * 1000),
      );

      const staleReservations = await db
          .collectionGroup("reservations")
          .where("reserved_at", "<", fifteenMinAgo)
          .limit(50)
          .get();

      if (staleReservations.empty) return;

      const provider = new ethers.JsonRpcProvider(process.env.RPC_URL);
      const relayerWallet = new ethers.Wallet(
          PLATFORM_WALLET_PRIVATE_KEY.value(),
          provider,
      );
      const ABI = JSON.parse(
          fs.readFileSync("./abi/nft.json", {encoding: "utf8"}),
      ).abi;

      // Process reservations one at a time to avoid nonce collisions
      for (const resDoc of staleReservations.docs) {
        const resData = resDoc.data();
        try {
          const contract = new ethers.Contract(
              resData.contract_address,
              ABI,
              relayerWallet,
          );
          const tx = await contract.releaseReserved(resData.wallet_address);
          await tx.wait();
          await resDoc.ref.delete();
          logger.info(`Released orphaned reservation ${resDoc.id}`);
        } catch (e) {
          logger.error(`Failed to release reservation ${resDoc.id}:`, e);
          // Delete the doc anyway if the on-chain call fails (reservation may already be released)
          await resDoc.ref.delete();
        }
      }
    },
);

module.exports = {
  checkEventTime,
  cancelExpiredBookings,
  retryFailedPayouts,
  retryFailedRefunds,
  releaseOrphanedReservations,
};
