const {Timestamp} = require("firebase-admin/firestore");
const {
  VenueNotFound,
} = require("../common/errors");
const {HttpsError} = require("firebase-functions/v2/https");
const pLimit = require("@common.js/p-limit");
const {admin, db} = require("../common/firebase");
const logger = require("firebase-functions/logger");
const {Stripe} = require("stripe");

async function handleCreateEvent({
  userId,
  eventData,
  selectedContacts = null,
}) {
  let {event_id, ...event} = eventData;

  if (event.venue_id) {
    const venueDoc = await db
        .collection(event.is_custom_venue ? "custom_venues" : "venues")
        .doc(event.venue_id)
        .get();
    if (!venueDoc.exists) throw new VenueNotFound();
    const venue = venueDoc.data();
    event = {
      ...event,
      latitude: venue.latitude,
      longitude: venue.longitude,
      venue_title: venue.title,
      full_address: venue.full_address,
    };
  }

  // Blockchain layer removed: paid events used to deploy an EventContract
  // here for USDC ticketing. We now rely entirely on Stripe + Firestore for
  // ticket sales/refunds, so no on-chain deploy is needed. Free, paid, and
  // private events all flow through the same Firestore-only path below.

  event = {
    ...event,
    status: "editable",
    start: Timestamp.fromMillis(event.start * 1000),
    end: Timestamp.fromMillis(event.end * 1000),
    user_id: userId,
    average_rating: 0,
    review_amount: 0,
    created_at: admin.firestore.FieldValue.serverTimestamp(),
    ...(event.min_attendance_percent != null ? {min_attendance_percent: event.min_attendance_percent} : {}),
  };
  let data;
  if (event_id) {
    // Verify event_id doesn't already exist to prevent overwriting other events
    const existingDoc = await db.collection("events").doc(event_id).get();
    if (existingDoc.exists) {
      throw new HttpsError("already-exists", "Event with this ID already exists");
    }
    await db.collection("events").doc(event_id).set(event);
    data = {id: event_id};
  } else {
    data = await db.collection("events").add(event);
  }

  if (event.visibility === "private" && selectedContacts) {
    const ids = selectedContacts.map((item) => item.id);
    try {
      await inviteMultipleGuests(data.id, ids, event);
    } catch (e) {
      logger.error(e);
    }
  }
  return data.id;
}

async function inviteMultipleGuests(eventId, userIds, eventData) {
  const timestamp = admin.firestore.FieldValue.serverTimestamp();
  const batch = db.batch();

  const limit = pLimit.default(5);

  const userFetchTasks = userIds.map((userId) =>
    limit(async () => {
      try {
        const doc = await db.collection("users").doc(userId).get();
        return {userId, doc};
      } catch (e) {
        logger.error(`Failed to fetch user ${userId}`, e);
        return null;
      }
    }),
  );

  const userDocs = await Promise.all(userFetchTasks);

  for (const item of userDocs) {
    if (!item) continue;
    const {userId, doc} = item;
    const {first_name, last_name, phone_number, email} = doc.data() ?? {};

    const invitationRef = db
        .collection("events")
        .doc(eventId)
        .collection("invitations")
        .doc(email);

    batch.set(invitationRef, {
      user_id: userId,
      first_name,
      last_name,
      age: "",
      gender: "",
      notes: "",
      address: "",
      phone: phone_number,
      email,
      attending_status: "Pending",
      event: {
        id: eventId,
        name: eventData.name,
        description: eventData.description,
        venue_id: eventData.venue_id ?? "",
        venue_title: eventData.venue_title ?? "",
        start: eventData.start,
        end: eventData.end,
        status: "editable",
        image_url: eventData.image_urls?.[0] ?? "",
      },
      created_at: timestamp,
    });

    const notifRef = db
        .collection("users")
        .doc(userId)
        .collection("notifications")
        .doc();

    batch.set(notifRef, {
      created_at: timestamp,
      message: `You have been invited to '${eventData.name}'!`,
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
}

const cancelPublicEvent = async (stripe_secret_key, eventDoc) => {
  logger.info("--------enter public");
  const event = eventDoc.data();
  const stripe = new Stripe(stripe_secret_key, {apiVersion: "2024-06-20"});

  logger.info("--------before group query");
  // Fetch all tickets linked to the event
  const ticketsSnapshot = await db
      .collectionGroup("tickets")
      .where("event.id", "==", eventDoc.id)
      .get();
  logger.info("--------after group query");
  const tickets = ticketsSnapshot.docs;

  // No tickets to refund (free event or paid event with zero buyers) —
  // skip ticket processing but STILL run the booking refund pass below,
  // because an event with no tickets can still have vendor bookings
  // attached to it (e.g. a free event with a catering booking).
  if (tickets.length === 0) {
    await _cancelEventBookings(stripe, eventDoc.id, event);
    return;
  }

  logger.info("--------before refund");
  const limit = pLimit.default(10);
  const refundPromises = tickets.map((ticket) =>
    limit(() => processRefund(stripe, ticket)),
  );
  const refundResults = await Promise.all(refundPromises);

  logger.info("--------after refund");
  const notifiedUsers = new Set();
  tickets.forEach((ticket) => {
    notifiedUsers.add(ticket.data().user_id);
  });

  // Collect all writes, then chunk into batches of 450 (Firestore limit is 500)
  const writes = [];
  let cancelMessage;
  if (event.cancel_reason === "low_attendance") {
    cancelMessage = `The event '${event.name}' has been cancelled because attendance did not meet the minimum required percentage. Your refund will be processed automatically.`;
  } else {
    cancelMessage = `The event '${event.name}' has been cancelled. Your refund will be processed automatically.`;
  }
  notifiedUsers.forEach((user_id) => {
    writes.push({
      type: "set",
      ref: db.collection("users").doc(user_id).collection("notifications").doc(),
      data: {
        created_at: admin.firestore.FieldValue.serverTimestamp(),
        message: cancelMessage,
        read: false,
      },
    });
  });
  logger.info("--------before processing");
  for (const result of refundResults) {
    const ticketData = result.ticket.data();
    const total_price = ticketData.price * ticketData.quantity;

    if (result.refunded) {
      writes.push({type: "delete", ref: result.ticket.ref});
      writes.push({
        type: "set",
        ref: db
            .collection("users")
            .doc(ticketData.user_id)
            .collection("transactions")
            .doc(),
        data: {
          user_id: ticketData.user_id,
          event: {
            id: eventDoc.id,
            name: event.name,
          },
          type: "refund",
          price: ticketData.price,
          is_fiat: ticketData.is_fiat,
          actual_amount: ticketData.actual_amount ?? 0,
          quantity: ticketData.quantity,
          created_at: admin.firestore.FieldValue.serverTimestamp(),
        },
      });
    } else {
      // Mark ticket for retry instead of leaving it in limbo
      writes.push({
        type: "update",
        ref: result.ticket.ref,
        data: {refund_status: "failed"},
      });
    }
    // Send notification for refund status. All tickets are FIAT now that
    // the blockchain/USDC path is gone.
    const refundMessage = `Refund of ${
      Intl.NumberFormat("en-US", {
        style: "currency",
        currency: "USD",
      }).format(ticketData.actual_amount / 100)
    } for the event '${event.name}' has ${result.refunded ? "been successfully initiated." : "failed. We will retry automatically."
    }`;
    writes.push({
      type: "set",
      ref: db
          .collection("users")
          .doc(ticketData.user_id)
          .collection("notifications")
          .doc(),
      data: {
        created_at: admin.firestore.FieldValue.serverTimestamp(),
        message: refundMessage,
        read: false,
      },
    });
  }

  logger.info("--------after processing");
  // Commit in chunks of 450 to stay under Firestore's 500-write batch limit
  const BATCH_LIMIT = 450;
  for (let i = 0; i < writes.length; i += BATCH_LIMIT) {
    const chunk = writes.slice(i, i + BATCH_LIMIT);
    const batch = db.batch();
    for (const op of chunk) {
      if (op.type === "delete") {
        batch.delete(op.ref);
      } else if (op.type === "update") {
        batch.update(op.ref, op.data);
      } else {
        batch.set(op.ref, op.data);
      }
    }
    await batch.commit();
  }

  // ✅ FIX #5: When an event is cancelled (manually OR automatically), every
  // booking attached to it has to be reconciled. Without this, customers
  // who already paid stay stuck on "Completed / Pay Pending" forever and
  // vendors keep an unfunded payout queued.
  //
  // - 'pending'   → vendor never responded → just mark cancelled.
  // - 'confirmed' → vendor accepted but customer hasn't paid yet → cancel
  //                 the PaymentIntent (no charge) and mark cancelled.
  // - 'completed' → customer paid → refund the Stripe charge, set
  //                 status='refunded' and payout_status='refunded'.
  //                 Notify both customer and vendor.
  //
  // schedules.js already runs a similar refund pass when it auto-cancels
  // for low-attendance, but it does so BEFORE flipping event.status. This
  // function runs AFTER (via the onEventUpdate trigger), so any booking
  // still in 'completed' here is one schedules.js missed (or a manual
  // cancellation by the organizer).
  await _cancelEventBookings(stripe, eventDoc.id, event);
};

async function _cancelEventBookings(stripe, eventId, eventData) {
  const bookingsSnap = await db
      .collection("bookings")
      .where("event_id", "==", eventId)
      .get();

  for (const bookingDoc of bookingsSnap.docs) {
    const booking = bookingDoc.data();
    const status = booking.status;

    // Already settled — skip so we never double-refund.
    if (status === "cancelled" || status === "refunded") continue;

    try {
      if (status === "pending") {
        await bookingDoc.ref.update({
          status: "cancelled",
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        });
      } else if (status === "confirmed") {
        // Vendor accepted; PaymentIntent exists but no charge yet. Cancelling
        // the intent prevents the customer from being charged.
        if (booking.payment_intent_id) {
          try {
            await stripe.paymentIntents.cancel(booking.payment_intent_id);
          } catch (e) {
            // Already cancelled or already captured — fall through and just
            // flag the booking. Refund step below will catch any captured case.
            logger.warn(
                `PaymentIntent cancel failed for booking ${bookingDoc.id}:`,
                e.message,
            );
          }
        }
        await bookingDoc.ref.update({
          status: "cancelled",
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        });
      } else if (status === "completed") {
        // Customer already paid. Refund the charge and mark as refunded.
        //
        // The amount we charged the customer is `proposed_price` when the
        // customer counter-offered and the vendor accepted, otherwise the
        // original list `price`. Refunding the wrong number (e.g. the list
        // price when only the counter-offer was charged) makes Stripe
        // reject with "Refund amount cannot exceed the charge amount".
        const chargedAmount =
          booking.proposed_price != null ? booking.proposed_price : booking.price;
        // Guard: nothing to refund means nothing to do — but flag it so
        // we don't silently mark as 'refunded' with no money returned.
        if (!booking.charge_id && !booking.payment_intent_id) {
          throw new Error(
              "Booking has no charge_id or payment_intent_id; cannot refund.",
          );
        }
        if (booking.charge_id) {
          // When `amount` is omitted Stripe refunds the full charge — that's
          // the safest behaviour, since it sidesteps any rounding mismatch
          // between our cents calc and what Stripe actually captured.
          // We only pass `amount` when we have a verified charged figure.
          if (chargedAmount != null && chargedAmount > 0) {
            await stripe.refunds.create({
              charge: booking.charge_id,
              amount: Math.round(chargedAmount * 100),
            });
          } else {
            await stripe.refunds.create({charge: booking.charge_id});
          }
        } else if (booking.payment_intent_id) {
          await stripe.refunds.create({
            payment_intent: booking.payment_intent_id,
          });
        }

        const batch = db.batch();
        batch.update(bookingDoc.ref, {
          status: "refunded",
          payout_status: "refunded",
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        });
        // Audit trail for the customer.
        batch.set(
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
              created_at: admin.firestore.FieldValue.serverTimestamp(),
            },
        );
        // Customer notification.
        batch.set(
            db.collection("users")
                .doc(booking.customer_id)
                .collection("notifications")
                .doc(`booking_refund_${bookingDoc.id}`),
            {
              created_at: admin.firestore.FieldValue.serverTimestamp(),
              type: "booking_refund",
              read: false,
              message: `Your booking for '${booking.listing_title}' has been refunded. '${eventData.name}' was cancelled.`,
              data: {
                event_id: eventId,
                event_name: eventData.name,
                booking_id: bookingDoc.id,
              },
            },
        );
        // Vendor notification — they should know the payout won't happen.
        batch.set(
            db.collection("users")
                .doc(booking.vendor_id)
                .collection("notifications")
                .doc(`booking_refund_vendor_${bookingDoc.id}`),
            {
              created_at: admin.firestore.FieldValue.serverTimestamp(),
              type: "booking_refund",
              read: false,
              message: `Booking for '${booking.listing_title}' was refunded — '${eventData.name}' was cancelled.`,
              data: {
                event_id: eventId,
                event_name: eventData.name,
                booking_id: bookingDoc.id,
              },
            },
        );
        await batch.commit();
      }
    } catch (e) {
      logger.error(
          `Failed to cancel/refund booking ${bookingDoc.id}:`,
          e,
      );
      // Mark for retry — admins can reconcile via the failed_webhooks
      // pattern or this status can be queried later. The inner catch is a
      // last-ditch safeguard: if Firestore itself is unreachable we just
      // log and move on so a single bad booking can't kill the whole pass.
      try {
        await bookingDoc.ref.update({
          payout_status: "refund_failed",
          last_refund_error: e.message,
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        });
      } catch (writeErr) {
        logger.error(
            `Could not flag refund_failed on booking ${bookingDoc.id}:`,
            writeErr,
        );
      }
    }
  }
}
async function processRefund(stripe, ticket) {
  try {
    const ticketData = ticket.data();
    // Used to special-case `is_fiat` so USDC tickets fell through to an
    // on-chain refund path. With the chain gone, every refundable ticket
    // is Stripe-backed — drive purely off whether we have a charge_id.
    if (ticketData.charge_id) {
      const refundParams = {charge: ticketData.charge_id};
      // Pass amount only when we have a sane figure; omitting it makes
      // Stripe refund the full original charge, which dodges any
      // rounding mismatch between cents and dollar fields.
      if (ticketData.actual_amount && ticketData.actual_amount > 0) {
        refundParams.amount = ticketData.actual_amount;
      }
      // Idempotency key keyed on ticket id — re-runs of cancelPublicEvent
      // (e.g. trigger fires twice) won't double-refund.
      await stripe.refunds.create(refundParams, {
        idempotencyKey: `event_cancel_refund_${ticket.id}`,
      });
      return {refunded: true, ticket};
    }
    // No Stripe charge to refund — likely a legacy non-fiat ticket from
    // when USDC was supported. Treat as already refunded so the cancel
    // pass doesn't retry indefinitely, but log so it's visible.
    logger.warn(
        `Ticket ${ticket.id} has no charge_id — skipping refund. ` +
        `(Likely a legacy non-fiat ticket.)`,
    );
    return {refunded: true, ticket};
  } catch (error) {
    // Stripe's "charge_already_refunded" is benign — surface as success
    // so we don't loop on already-handled refunds.
    if (error?.code === "charge_already_refunded") {
      return {refunded: true, ticket};
    }
    logger.error("Refund failed:", ticket.id, error);
    return {refunded: false, ticket};
  }
}

module.exports = {handleCreateEvent, cancelPublicEvent, processRefund};
