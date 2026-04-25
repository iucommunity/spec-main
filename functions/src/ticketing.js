const {onCall, HttpsError} = require("firebase-functions/https");
const {withAuth} = require("./common/middleware");
const {
  db,
  STRIPE_SECRET_KEY,
  PLATFORM_WALLET_PRIVATE_KEY,
  WALLET_ENCRYPTION_KEY,
  admin,
} = require("./common/firebase");
const {
  EventNotFound,
  PermissionDenied,
  InvalidArgumentError,
  NotPublicEvent,
} = require("./common/errors");
const {ensureVirtualWallet} = require("./services/wallet");
const {Stripe} = require("stripe");

const fs = require("fs");
const {ethers} = require("ethers");
const {logger} = require("firebase-functions");
const createPaymentIntent = onCall(
    {secrets: [STRIPE_SECRET_KEY, WALLET_ENCRYPTION_KEY] /* enforceAppCheck: true */},

    withAuth(async (request) => {
      const {eventId, ticketId, quantity, newDocId} = request.data;

      // Validate quantity
      const qty = parseInt(quantity, 10);
      if (isNaN(qty) || qty < 1 || qty > 100) {
        throw new HttpsError("invalid-argument", "Invalid quantity");
      }

      const eventDoc = await db.collection("events").doc(eventId).get();
      if (!eventDoc.exists) throw new EventNotFound();
      const eventData = eventDoc.data();

      // Validate ticketId bounds
      const tid = parseInt(ticketId, 10);
      if (isNaN(tid) || tid < 0 || !eventData.tickets || tid >= eventData.tickets.length) {
        throw new HttpsError("invalid-argument", "Invalid ticket type");
      }

      // Validate newDocId is a reasonable Firestore ID
      if (!newDocId || typeof newDocId !== "string" || newDocId.length > 128) {
        throw new HttpsError("invalid-argument", "Invalid document ID");
      }

      // Check ticket won't exceed remaining supply
      const ticketType = eventData.tickets[tid];
      if (qty > ticketType.quantity) {
        throw new HttpsError("resource-exhausted", "Not enough tickets available");
      }

      if (eventData.visibility == "private" || eventData.pay_type == "USDC") {
        throw new HttpsError("invalid-argument");
      }

      if (eventData.status !== "editable") {
        throw new HttpsError("failed-precondition", "Event is not active");
      }

      const walletAddress = await ensureVirtualWallet(
          request.auth.uid, WALLET_ENCRYPTION_KEY.value(),
      );

      const stripe = new Stripe(STRIPE_SECRET_KEY.value(), {
        apiVersion: "2024-06-20",
      });
      const searchResult = await stripe.customers.search({
        query: `email:"${request.auth.token.email}"`,
      });
      let customer;
      if (searchResult.data.length == 0) {
        customer = await stripe.customers.create({
          email: request.auth.token.email,
        });
      } else customer = searchResult.data[0];
      const ephemeralKey = await stripe.ephemeralKeys.create(
          {customer: customer.id},
          {apiVersion: "2024-06-20"},
      );
      const price = ticketType.price;
      const subtotal = price * qty;
      const serviceFee = subtotal * 0.015; // 1.5% platform service fee
      const stripeFee = (subtotal + serviceFee) * 0.029 + 0.30; // Stripe 2.9% + $0.30
      const totalAmount = subtotal + serviceFee + stripeFee;
      const amountCents = Math.round(totalAmount * 100);

      const paymentIntent = await stripe.paymentIntents.create({
        amount: amountCents,
        currency: "usd",
        customer: customer.id,
        setup_future_usage: "off_session",
        metadata: {
          type: "purchase",
          userId: request.auth.uid,
          price: price,
          subtotal: subtotal.toFixed(2),
          serviceFee: serviceFee.toFixed(2),
          stripeFee: stripeFee.toFixed(2),
          contractAddress: eventData.contract_address,
          walletAddress: walletAddress,
          ticketId: tid,
          quantity: qty,
          eventId,
          docId: newDocId,
        },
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
      secrets: [STRIPE_SECRET_KEY, PLATFORM_WALLET_PRIVATE_KEY],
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
      if (!ticketData.is_fiat || ticketData.used) {
        throw new InvalidArgumentError();
      }
      let contract;
      try {
        const provider = new ethers.JsonRpcProvider(process.env.RPC_URL);
        const relayerWallet = new ethers.Wallet(
            PLATFORM_WALLET_PRIVATE_KEY.value(),
            provider,
        );
        const ABI = JSON.parse(
            fs.readFileSync("./abi/nft.json", {encoding: "utf8"}),
        ).abi;
        contract = new ethers.Contract(
            ticketData.contract_address,
            ABI,
            relayerWallet,
        );
      } catch (e) {
        logger.error("Failed to initialize blockchain connection:", e);
        throw new HttpsError("unavailable",
            "Blockchain service unavailable. Please try again later.");
      }
      try {
        // Mark ticket as refund_pending to prevent double-refund
        await ticketDoc.ref.update({refund_status: "pending"});

        // Blockchain refund first — on-chain state is the source of truth
        const tx = await contract.refundTicketsFiat(
            ticketData.wallet_address,
            ticketData.ticket_id,
            ticketData.quantity,
        );
        await tx.wait();

        // Stripe refund after blockchain succeeds
        const stripe = new Stripe(STRIPE_SECRET_KEY.value(), {
          apiVersion: "2024-06-20",
        });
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
              transaction_hash: tx.hash,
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
      } catch (error) {
        logger.error("Error processing refund:", error);
        if (error instanceof HttpsError) throw error;
        throw new HttpsError("aborted",
            error.reason ?? "Failed to process refund. Please try again.");
      }
    }),
);

const reserveTicket = onCall(
    {secrets: [PLATFORM_WALLET_PRIVATE_KEY, WALLET_ENCRYPTION_KEY] /* enforceAppCheck: true */},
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

      const walletAddress = await ensureVirtualWallet(
          request.auth.uid, WALLET_ENCRYPTION_KEY.value(),
      );

      const provider = new ethers.JsonRpcProvider(process.env.RPC_URL);
      const relayerWallet = new ethers.Wallet(
          PLATFORM_WALLET_PRIVATE_KEY.value(),
          provider,
      );
      const ABI = JSON.parse(
          fs.readFileSync("./abi/nft.json", {encoding: "utf8"}),
      ).abi;
      const contract = new ethers.Contract(
          eventData.contract_address,
          ABI,
          relayerWallet,
      );
      try {
        const tx = await contract.reserveTicket(
            walletAddress,
            tid,
            qty,
        );
        await tx.wait();
      } catch (e) {
        logger.error(e);
        throw new HttpsError("aborted", e.reason ?? "Failed to reserve");
      }
    }),
);
const releaseReservedTicket = onCall(
    {secrets: [PLATFORM_WALLET_PRIVATE_KEY, WALLET_ENCRYPTION_KEY] /* enforceAppCheck: true */},
    withAuth(async (request) => {
      const {eventId} = request.data;
      const eventDoc = await admin
          .firestore()
          .collection("events")
          .doc(eventId)
          .get();
      if (!eventDoc.exists) throw new EventNotFound();
      const eventData = eventDoc.data();
      const walletAddress = await ensureVirtualWallet(
          request.auth.uid, WALLET_ENCRYPTION_KEY.value(),
      );
      const provider = new ethers.JsonRpcProvider(process.env.RPC_URL);
      const relayerWallet = new ethers.Wallet(
          PLATFORM_WALLET_PRIVATE_KEY.value(),
          provider,
      );
      const ABI = JSON.parse(
          fs.readFileSync("./abi/nft.json", {encoding: "utf8"}),
      ).abi;
      const contract = new ethers.Contract(
          eventData.contract_address,
          ABI,
          relayerWallet,
      );

      try {
        const tx = await contract.releaseReserved(walletAddress);
        await tx.wait();
      } catch (e) {
        logger.error("Failed to release reservation:", e);
        throw new HttpsError("aborted", e.reason ?? "Failed to release reservation");
      }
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

// Verify QR code for online paid events (does NOT mark as used)
const verifyOnlineEventQR = onCall(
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

      // Verify ticket exists and belongs to event
      const ticketRef = db
          .collection("users")
          .doc(userId)
          .collection("tickets")
          .doc(ticketId);
      const ticketDoc = await ticketRef.get();
      if (!ticketDoc.exists) {
        throw new HttpsError("not-found", "Ticket does not exist");
      }
      const data = ticketDoc.data();
      if (data.event.id != eventId) {
        throw new HttpsError("invalid-argument", "Ticket does not match event");
      }
      if (data.used) {
        throw new HttpsError("permission-denied", "Ticket already used");
      }
      // For online events, we verify but do NOT mark as used
      return {
        success: true,
        message: "QR code verified successfully",
      };
    }),
);

module.exports = {
  reserveTicket,
  releaseReservedTicket,
  chargeTip,
  getTicketQR,
  verifyTicketQR,
  verifyOnlineEventQR,
  createPaymentIntent,
  refundTicket,
};
