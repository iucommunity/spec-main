const {onCall, HttpsError} = require("firebase-functions/https");
const {withAuth} = require("./common/middleware");
const {
  db,
  STRIPE_SECRET_KEY,
  admin,
} = require("./common/firebase");
const {
  EventNotFound,
  PermissionDenied,
  InvalidArgumentError,
  NotPublicEvent,
} = require("./common/errors");
const {Stripe} = require("stripe");

const {logger} = require("firebase-functions");

const createPaymentIntent = onCall(
    {secrets: [STRIPE_SECRET_KEY] /* enforceAppCheck: true */},

    withAuth(async (request) => {
      const {eventId, ticketId, quantity, newDocId} = request.data;

      // ✅ FIX #21: Validate all inputs are properly formatted
      if (!eventId || typeof eventId !== "string" || eventId.length > 128) {
        throw new HttpsError("invalid-argument", "Invalid event ID");
      }
      const qty = parseInt(quantity, 10);
      if (isNaN(qty) || qty < 1 || qty > 100) {
        throw new HttpsError("invalid-argument", "Invalid quantity");
      }

      const eventDoc = await db.collection("events").doc(eventId).get();
      if (!eventDoc.exists) throw new EventNotFound();
      const eventData = eventDoc.data();
      // ✅ FIX #21: Validate event has required fields
      if (!eventData.tickets || !Array.isArray(eventData.tickets)) {
        throw new HttpsError("invalid-argument", "Event has invalid ticket structure");
      }

      // Validate ticketId bounds
      const tid = parseInt(ticketId, 10);
      if (isNaN(tid) || tid < 0 || !eventData.tickets || tid >= eventData.tickets.length) {
        throw new HttpsError("invalid-argument", "Invalid ticket type");
      }

      // Validate newDocId is a reasonable Firestore ID
      if (!newDocId || typeof newDocId !== "string" || newDocId.length > 128) {
        throw new HttpsError("invalid-argument", "Invalid document ID");
      }

      const ticketType = eventData.tickets[tid];

      if (eventData.visibility == "private") {
        throw new HttpsError("invalid-argument");
      }

      if (eventData.status !== "editable") {
        throw new HttpsError("failed-precondition", "Event is not active");
      }

      // ─────────────────────────────────────────────────────────────
      // OVERSELLING GUARD
      // ─────────────────────────────────────────────────────────────
      // The smart contract used to atomically decrement `ticket.remaining`
      // on purchase. With the chain removed, we enforce remaining supply
      // here in Firestore: capacity − sold − reserved. There's still a
      // small race window between this read and the PaymentIntent
      // creation, but the StripeWebhook re-checks the same invariant
      // before writing the ticket doc, so any over-sell that slips
      // through gets refunded by the webhook.
      const [soldAgg, reservedAgg] = await Promise.all([
        db
            .collectionGroup("tickets")
            .where("event.id", "==", eventId)
            .where("ticket_id", "==", tid.toString())
            .aggregate({sum: admin.firestore.AggregateField.sum("quantity")})
            .get(),
        db
            .collection("events")
            .doc(eventId)
            .collection("reservations")
            .where("ticket_id", "==", tid)
            .where("status", "==", "active")
            .where("expires_at", ">", admin.firestore.Timestamp.now())
            .aggregate({sum: admin.firestore.AggregateField.sum("quantity")})
            .get(),
      ]);
      const sold = soldAgg.data().sum || 0;
      // Subtract THIS user's own active reservation from the reserved
      // count — otherwise their own pre-checkout hold would block them
      // from completing the very purchase that hold was for.
      const myReservation = await db
          .collection("events")
          .doc(eventId)
          .collection("reservations")
          .doc(request.auth.uid)
          .get();
      let reserved = reservedAgg.data().sum || 0;
      if (myReservation.exists) {
        const r = myReservation.data();
        if (r.status === "active" &&
            r.ticket_id === tid &&
            r.expires_at?.toMillis() > Date.now()) {
          reserved -= (r.quantity || 0);
        }
      }
      const remaining = (ticketType.quantity || 0) - sold - Math.max(reserved, 0);
      if (remaining < qty) {
        throw new HttpsError(
            "resource-exhausted",
            remaining <= 0
              ? "This ticket type is sold out"
              : `Only ${remaining} ticket${remaining === 1 ? "" : "s"} left`,
        );
      }

      // Blockchain layer removed: USDC payment + on-chain status checks +
      // virtual-wallet provisioning are gone. Tickets are now Stripe + Firestore
      // only, so we proceed straight to the Stripe customer/PaymentIntent setup.

      const stripe = new Stripe(STRIPE_SECRET_KEY.value(), {
        apiVersion: "2024-06-20",
      });
      const searchResult = await stripe.customers.search({
        query: `email:"${request.auth.token.email}"`,
      });
      let customer;
      if (searchResult.data.length == 0) {
        // Idempotency keyed by uid: if two devices kick off checkout in
        // parallel (Stripe's search index is eventually consistent so
        // they could both miss the existing customer), this guarantees a
        // single customer record per user instead of duplicates.
        customer = await stripe.customers.create(
            {email: request.auth.token.email},
            {idempotencyKey: `customer_${request.auth.uid}`},
        );
      } else customer = searchResult.data[0];
      const ephemeralKey = await stripe.ephemeralKeys.create(
          {customer: customer.id},
          {apiVersion: "2024-06-20"},
      );
      const price = ticketType.price;
      // ✅ FIX #12: Validate price is reasonable (prevent overflow/underflow)
      if (price < 0 || price > 10000 || !Number.isFinite(price)) {
        throw new HttpsError("invalid-argument", "Invalid ticket price");
      }
      const subtotal = price * qty;
      // ✅ FIX #12: Validate subtotal doesn't overflow
      if (subtotal > 1000000 || !Number.isFinite(subtotal)) {
        throw new HttpsError("resource-exhausted", "Order amount exceeds maximum");
      }
      const serviceFee = subtotal * 0.015; // 1.5% platform service fee
      const stripeFee = (subtotal + serviceFee) * 0.029 + 0.30; // Stripe 2.9% + $0.30
      const totalAmount = subtotal + serviceFee + stripeFee;
      // ✅ FIX #12: Ensure total is valid and reasonable
      if (!Number.isFinite(totalAmount) || totalAmount <= 0 || totalAmount > 1000000) {
        throw new HttpsError("invalid-argument", "Invalid total amount");
      }
      const amountCents = Math.round(totalAmount * 100);
      // ✅ FIX #12: Validate Stripe amount is within acceptable range
      if (amountCents < 50 || amountCents > 999999900) {
        throw new HttpsError("invalid-argument", "Amount out of Stripe range ($0.50 - $9999999.00)");
      }

      // ✅ FIX #13: Validate all metadata before creating payment intent (prevent injection)
      // contractAddress / walletAddress dropped along with the blockchain layer.
      const metadata = {
        type: "purchase",
        userId: request.auth.uid,
        price: price.toString(),
        subtotal: subtotal.toFixed(2),
        serviceFee: serviceFee.toFixed(2),
        stripeFee: stripeFee.toFixed(2),
        ticketId: tid.toString(),
        quantity: qty.toString(),
        eventId,
        docId: newDocId,
      };
      // ✅ FIX #13: Ensure all metadata values are strings and reasonable length
      for (const [key, value] of Object.entries(metadata)) {
        if (typeof value !== "string" || value.length > 500) {
          throw new HttpsError("invalid-argument", `Invalid metadata field: ${key}`);
        }
      }

      const paymentIntent = await stripe.paymentIntents.create({
        amount: amountCents,
        currency: "usd",
        customer: customer.id,
        setup_future_usage: "off_session",
        metadata: metadata,
      });
      return {
        clientSecret: paymentIntent.client_secret,
        paymentIntentId: paymentIntent.id,
        ephemeralKey: ephemeralKey.secret,
        customer: customer.id,
        subtotal: subtotal,
        serviceFee: serviceFee,
        stripeFee: stripeFee,
        total: totalAmount,
      };
    }),
);

const refundTicket = onCall(
    {
      secrets: [STRIPE_SECRET_KEY],
      // enforceAppCheck: true,
    },
    withAuth(async (request) => {
      const {ticketId} = request.data;
      const ticketDoc = await db
          .collection("users")
          .doc(request.auth.uid)
          .collection("tickets")
          .doc(ticketId)
          .get();
      if (!ticketDoc.exists) {
        throw new HttpsError("not-found", "Ticket not found");
      }
      const ticketData = ticketDoc.data();
      // Validate ticket status before refund
      if (!ticketData.is_fiat || ticketData.used) {
        throw new InvalidArgumentError();
      }
      // Check refund_status to prevent double-refund race condition
      if (ticketData.refund_status && ticketData.refund_status !== "failed") {
        throw new HttpsError("failed-precondition", "Ticket refund already in progress or completed");
      }
      // Validate ticket has the Stripe fields we need to refund.
      // (wallet_address was previously required for the on-chain burn — no
      // longer needed since the chain layer is gone.)
      if (!ticketData.charge_id || !ticketData.actual_amount) {
        throw new HttpsError("failed-precondition", "Ticket data incomplete. Cannot refund.");
      }

      try {
        // Use transaction to atomically check and mark as pending (prevents race conditions)
        const refundStarted = await db.runTransaction(async (transaction) => {
          const freshTicketDoc = await transaction.get(ticketDoc.ref);
          if (!freshTicketDoc.exists) {
            throw new HttpsError("not-found", "Ticket not found");
          }
          const freshData = freshTicketDoc.data();
          if (freshData.refund_status && freshData.refund_status !== "failed") {
            return false; // Already refunding/refunded
          }
          transaction.update(ticketDoc.ref, {refund_status: "pending"});
          return true;
        });

        if (!refundStarted) {
          throw new HttpsError("failed-precondition", "Refund already in progress");
        }

        // Validate charge amount matches before refunding (prevent Stripe mismatch)
        const stripe = new Stripe(STRIPE_SECRET_KEY.value(), {
          apiVersion: "2024-06-20",
        });
        const charge = await stripe.charges.retrieve(ticketData.charge_id);
        if (charge.amount !== Math.round(ticketData.actual_amount * 100)) {
          logger.warn(`Charge amount mismatch: Firestore=${ticketData.actual_amount * 100}, Stripe=${charge.amount}`);
          throw new HttpsError("failed-precondition", "Charge amount mismatch with records");
        }

        // Stripe refund — used to be preceded by an on-chain burn. Now that
        // tickets are pure Firestore docs, the Stripe refund + ticket-doc
        // delete is the whole story.
        const refund = await stripe.refunds.create({
          charge: ticketData.charge_id,
          amount: ticketData.actual_amount,
        });

        const batch = db.batch();
        batch.set(
            db
                .collection("users")
                .doc(request.auth.uid)
                .collection("transactions")
                .doc(),
            {
              user_id: request.auth.uid,
              event: {
                id: ticketData.event.id,
                name: ticketData.event.name,
              },
              type: "refund",
              refund_id: refund.id,
              quantity: ticketData.quantity,
              price: ticketData.price,
              actual_amount: ticketData.actual_amount ?? 0,
              is_fiat: true,
              created_at: admin.firestore.FieldValue.serverTimestamp(),
            },
        );
        batch.delete(ticketDoc.ref);

        // Notify event organizer about the refund
        const eventDoc = await db.collection("events").doc(ticketData.event.id).get();
        if (eventDoc.exists) {
          const buyerDoc = await db.collection("users").doc(request.auth.uid).get();
          const buyerData = buyerDoc.exists ? buyerDoc.data() : {};
          // Deterministic ID prevents duplicate notifications on retry
          const refundNotifId = `refund_${ticketId}_${request.auth.uid}`;
          batch.set(
              db.collection("users")
                  .doc(eventDoc.data().user_id)
                  .collection("notifications")
                  .doc(refundNotifId),
              {
                created_at: admin.firestore.FieldValue.serverTimestamp(),
                read: false,
                type: "refund",
                message: `${ticketData.quantity} tickets refunded for '${ticketData.event.name}'`,
                data: {
                  buyer_id: request.auth.uid,
                  buyer_first_name: buyerData.first_name || "",
                  buyer_last_name: buyerData.last_name || "",
                  buyer_avatar_url: buyerData.avatar_url || "",
                  event_id: ticketData.event.id,
                  event_name: ticketData.event.name,
                  quantity: ticketData.quantity,
                  price: ticketData.price,
                },
              },
          );
        }

        await batch.commit();
        // ✅ FIX #11: Mark as completed only after entire transaction succeeds
        await ticketDoc.ref.update({refund_status: "completed"});
      } catch (error) {
        logger.error("Error processing refund:", error);
        // ✅ FIX #11: Mark as failed so user can retry or admin can investigate
        try {
          await ticketDoc.ref.update({refund_status: "failed"});
        } catch (updateErr) {
          logger.error("Failed to mark refund status:", updateErr);
        }
        if (error instanceof HttpsError) throw error;
        throw new HttpsError("aborted",
            error.reason ?? "Failed to process refund. Please try again.");
      }
    }),
);

// Reservation hold is now a pure Firestore record. It exists so a buyer who
// starts checkout can briefly hold their requested quantity against the
// event's remaining supply while Stripe confirms payment. The
// `releaseOrphanedReservations` scheduled job sweeps stale reservations.
const RESERVATION_TTL_MS = 30 * 60 * 1000; // 30 minutes

const reserveTicket = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (request) => {
      const {eventId, ticketId, quantity} = request.data;

      // Validate inputs
      const tid = parseInt(ticketId, 10);
      const qty = parseInt(quantity, 10);
      if (isNaN(qty) || qty < 1 || qty > 100) {
        throw new HttpsError("invalid-argument", "Invalid quantity");
      }

      const eventDoc = await admin
          .firestore()
          .collection("events")
          .doc(eventId)
          .get();
      if (!eventDoc.exists) throw new EventNotFound();
      const eventData = eventDoc.data();
      if (eventData.visibility === "private") throw new NotPublicEvent();
      if (eventData.status !== "editable") {
        throw new HttpsError("failed-precondition", "Event is not active");
      }

      // Validate ticketId bounds
      if (isNaN(tid) || tid < 0 || !eventData.tickets || tid >= eventData.tickets.length) {
        throw new HttpsError("invalid-argument", "Invalid ticket type");
      }

      const ticketType = eventData.tickets[tid];

      // Same overselling guard as createPaymentIntent — make sure there's
      // actually room before holding a seat. Excludes this user's own
      // existing (overwriting) reservation from the reserved count.
      const [soldAgg, reservedAgg] = await Promise.all([
        db
            .collectionGroup("tickets")
            .where("event.id", "==", eventId)
            .where("ticket_id", "==", tid.toString())
            .aggregate({sum: admin.firestore.AggregateField.sum("quantity")})
            .get(),
        db
            .collection("events")
            .doc(eventId)
            .collection("reservations")
            .where("ticket_id", "==", tid)
            .where("status", "==", "active")
            .where("expires_at", ">", admin.firestore.Timestamp.now())
            .aggregate({sum: admin.firestore.AggregateField.sum("quantity")})
            .get(),
      ]);
      const sold = soldAgg.data().sum || 0;
      const myExisting = await db
          .collection("events")
          .doc(eventId)
          .collection("reservations")
          .doc(request.auth.uid)
          .get();
      let reserved = reservedAgg.data().sum || 0;
      if (myExisting.exists) {
        const r = myExisting.data();
        if (r.status === "active" &&
            r.ticket_id === tid &&
            r.expires_at?.toMillis() > Date.now()) {
          reserved -= (r.quantity || 0);
        }
      }
      const remaining = (ticketType.quantity || 0) - sold - Math.max(reserved, 0);
      if (remaining < qty) {
        throw new HttpsError(
            "resource-exhausted",
            remaining <= 0
              ? "This ticket type is sold out"
              : `Only ${remaining} ticket${remaining === 1 ? "" : "s"} left`,
        );
      }

      const reservationRef = db
          .collection("events")
          .doc(eventId)
          .collection("reservations")
          .doc(request.auth.uid);

      const now = admin.firestore.Timestamp.now();
      const expiresAt = admin.firestore.Timestamp.fromMillis(
          now.toMillis() + RESERVATION_TTL_MS,
      );

      await reservationRef.set({
        user_id: request.auth.uid,
        ticket_id: tid,
        quantity: qty,
        status: "active",
        created_at: now,
        expires_at: expiresAt,
      });

      return {success: true, reserved: true};
    }),
);

const releaseReservedTicket = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (request) => {
      const {eventId} = request.data;
      // Pure Firestore release — flips the reservation doc to "released" so
      // it doesn't count against remaining supply any more.
      const reservationRef = db
          .collection("events")
          .doc(eventId)
          .collection("reservations")
          .doc(request.auth.uid);
      const snap = await reservationRef.get();
      if (!snap.exists) return;
      await reservationRef.update({
        status: "released",
        released_at: admin.firestore.FieldValue.serverTimestamp(),
      });
    }),
);
const chargeTip = onCall(
    {
      secrets: [STRIPE_SECRET_KEY],
      // enforceAppCheck: true,
    },
    withAuth(async (request) => {
      const {amount} = request.data;
      if (!amount || typeof amount !== "number" || amount <= 0 || amount > 1000) {
        throw new HttpsError("invalid-argument", "Invalid tip amount");
      }
      try {
      // find customer with above email and do recieve tip from any of customer's saved paymenet methods
        const stripe = new Stripe(STRIPE_SECRET_KEY.value(), {
          apiVersion: "2024-06-20",
        });
        const searchResult = await stripe.customers.search({
          query: `email:"${request.auth.token.email}"`,
        });
        if (!searchResult.data.length) {
          throw new HttpsError("not-found", "No payment method on file");
        }
        const customer = searchResult.data[0];
        // should use latest payment method
        const paymentMethods = await stripe.paymentMethods.list({
          customer: customer.id,
        });
        if (!paymentMethods.data.length) {
          throw new HttpsError("not-found", "No payment method on file");
        }
        const paymentMethod = paymentMethods.data[0];
        const tipIntent = await stripe.paymentIntents.create({
          amount: Math.round(amount * 100),
          currency: "usd",
          customer: customer.id,
          payment_method: paymentMethod.id,
          off_session: true,
          confirm: true,
          metadata: {
            type: "tip",
            userId: request.auth.uid,
          },
        });

        // Write audit trail for the tip
        await db
            .collection("users")
            .doc(request.auth.uid)
            .collection("transactions")
            .doc(`tip_${tipIntent.id}`)
            .set({
              user_id: request.auth.uid,
              type: "tip",
              amount: amount,
              payment_intent_id: tipIntent.id,
              created_at: admin.firestore.FieldValue.serverTimestamp(),
            });
        return;
      } catch (e) {
        logger.error(e);
        if (e.code == "authentication_required") {
          throw new HttpsError("permission-denied", "Authentication required");
        } else if (e.code == "insufficient_funds") {
          throw new HttpsError("resource-exhausted", "Insufficient funds");
        }
        throw new HttpsError("internal", "");
      }
    }),
);
const getTicketQR = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (req) => {
      if (!process.env.QR_SECRET) {
        throw new HttpsError("internal", "QR service not configured");
      }
      const ticketId = req.data;
      const ticketDoc = await db
          .collection("users")
          .doc(req.auth.uid)
          .collection("tickets")
          .doc(ticketId)
          .get();
      if (!ticketDoc.exists) throw new PermissionDenied();
      const jwt = require("jsonwebtoken");
      return jwt.sign(
          {data: ticketId + " " + req.auth.uid},
          process.env.QR_SECRET,
          {expiresIn: "50s"},
      );
    }),
);
const verifyTicketQR = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (req) => {
      if (!process.env.QR_SECRET) {
        throw new HttpsError("internal", "QR service not configured");
      }
      const {token, eventId} = req.data;
      const jwt = require("jsonwebtoken");
      let ticketId;
      let userId;
      try {
        const payload = jwt.verify(token, process.env.QR_SECRET);
        [ticketId, userId] = payload.data.split(" ");
      } catch (e) {
        if (e.name === "TokenExpiredError") {
          throw new HttpsError("unauthenticated", "QR code expired");
        } else {
          throw new HttpsError("invalid-argument", "Invalid QR code");
        }
      }
      // Authorize the caller. Two legitimate flows reach this function:
      //   1. Offline events — the event organizer scans the attendee's QR
      //      at the door (caller is the organizer).
      //   2. Online events — the ticket holder self-verifies before
      //      joining the live stream (caller IS the ticket owner from
      //      the JWT payload).
      // Anyone else with a leaked QR is rejected here; they could no
      // longer race the legit user to mark the ticket "used" themselves.
      const eventDoc = await db.collection("events").doc(eventId).get();
      if (!eventDoc.exists) {
        throw new HttpsError("not-found", "Event does not exist");
      }
      const isOrganizer = eventDoc.data().user_id === req.auth.uid;
      const isTicketOwner = userId === req.auth.uid;
      if (!isOrganizer && !isTicketOwner) {
        throw new HttpsError(
            "permission-denied",
            "Only the event organizer or the ticket owner can verify this ticket",
        );
      }

      // Use a Firestore transaction to prevent double-scan race condition
      const ticketRef = db
          .collection("users")
          .doc(userId)
          .collection("tickets")
          .doc(ticketId);
      await db.runTransaction(async (transaction) => {
        const ticketDoc = await transaction.get(ticketRef);
        if (!ticketDoc.exists) {
          throw new HttpsError("not-found", "Ticket does not exist");
        }
        const data = ticketDoc.data();
        if (data.event.id != eventId) {
          throw new HttpsError("invalid-argument", "Not this event");
        }
        if (data.used) {
          throw new HttpsError("permission-denied", "Already used");
        }
        transaction.update(ticketRef, {
          used: true,
          used_at: admin.firestore.FieldValue.serverTimestamp(),
        });
      });
    }),
);
const unmarkTicketAsUsed = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (req) => {
      const ticketId = req.data;
      const ticketDoc = await db
          .collection("users")
          .doc(req.auth.uid)
          .collection("tickets")
          .doc(ticketId)
          .get();
      if (!ticketDoc.exists) {
        throw new HttpsError("not-found", "Ticket not found");
      }
      await ticketDoc.ref.update({used: false});
      return {success: true};
    }),
);

module.exports = {
  reserveTicket,
  releaseReservedTicket,
  chargeTip,
  getTicketQR,
  verifyTicketQR,
  createPaymentIntent,
  refundTicket,
  unmarkTicketAsUsed,
};
