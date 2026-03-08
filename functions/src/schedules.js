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

async function processRelease(stripe, ticket, destination) {
  try {
    const ticketData = ticket.data();
    await stripe.transfers.create({
      amount: ticketData.actual_amount,
      source_transaction: ticketData.charge_id,
      destination: destination,
    });
    return ticketData.actual_amount;
  } catch (e) {
    logger.error("transfer failed:", ticket.id, e);
    return 0;
  }
}
const checkEventTime = onSchedule(
    {
      schedule: "every 5 minutes",
      timeoutSeconds: 540,
      memory: "1GiB",
      secrets: [PLATFORM_WALLET_PRIVATE_KEY, STRIPE_SECRET_KEY],
    },
    async (event) => {
      const snapshot = await db
          .collection("events")
          .where("status", "==", "editable")
          .where("end", "<=", Timestamp.now())
          .get();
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
      const limit1 = pLimit.default(3);
      const limit = pLimit.default(10);
      const promises = snapshot.docs.map((eventDoc) =>
        limit1(async () => {
          const eventData = eventDoc.data();
          const eventId = eventDoc.id;
          try {
          // Skip public processing if the event is private
            if (
              eventData.visibility === "private" ||
            eventData.pay_type == "Free"
            ) {
              await eventDoc.ref.update({status: "finished"});
              return;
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
            const usedTickets = tickets.filter((doc) => doc.data().used);
            const isMajorityUsed = usedTickets.length >= tickets.length / 2;

            if (isMajorityUsed) {
            // Finish the event in Firestore
              await eventDoc.ref.update({status: "finished"});

              // Attempt to finish the event on-chain
              try {
                const tx = await contract.finishEvent();
                await tx.wait();
              } catch (error) {
                logger.error("finishEvent failed", eventId, error);
              }

              // Prepare user and ticket data
              const userRef = db.collection("users").doc(eventData.user_id);
              const userDoc = await userRef.get();
              const stripeAccountId = userDoc.data()?.stripe_account_id;

              // Process fiat releases only if organizer has a Stripe account
              const fiatTickets = tickets.filter((doc) => doc.data().is_fiat);
              let fiatAmounts = [];
              if (stripeAccountId && fiatTickets.length > 0) {
                const releasePromises = fiatTickets.map((ticket) =>
                  limit(() => processRelease(stripe, ticket, stripeAccountId)),
                );
                fiatAmounts = await Promise.all(releasePromises);
              } else if (fiatTickets.length > 0) {
                logger.error(
                    `Event ${eventId}: organizer ${eventData.user_id} has no Stripe account. ` +
                    `${fiatTickets.length} fiat ticket payouts skipped.`,
                );
              }

              // Calculate USDC amount
              const usdcAmount = tickets
                  .filter((doc) => !doc.data().is_fiat)
                  .reduce(
                      (sum, doc) => sum + doc.data().price * doc.data().quantity,
                      0,
                  );

              // Prepare and commit batched writes
              const batch = db.batch();
              const notificationRef = userRef.collection("notifications").doc();
              const transactionRef = userRef.collection("transactions").doc();

              batch.set(notificationRef, {
                created_at: FieldValue.serverTimestamp(),
                message: `${eventData.name} has been ended. Check transaction history.`,
                read: false,
              });

              batch.set(transactionRef, {
                created_at: FieldValue.serverTimestamp(),
                event: {
                  id: eventId,
                  name: eventData.name,
                },
                type: "fund",
                usdc_amount: usdcAmount,
                fiat_amount: fiatAmounts.reduce((sum, val) => sum + val, 0),
              });
              await batch.commit();
            } else {
              // Cancel on-chain first, then update Firestore status
              // (status change triggers cancelPublicEvent which refunds tickets)
              try {
                const tx = await contract.cancelEvent();
                await tx.wait();
              } catch (e) {
                logger.error("cancel event failed", eventDoc.id, e);
                return; // Don't update Firestore if blockchain cancel failed
              }
              await eventDoc.ref.update({status: "cancelled"});
            }
          } catch (e) {
            logger.error(`error event ${eventId} finishing`);
          }
        }),
      );
      await Promise.all(promises);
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
                message: `Booking for ${booking.listing_title} was cancelled due to payment expiry.`,
                data: {
                  booking_id: doc.id,
                  listing_id: booking.listing_id,
                  listing_title: booking.listing_title,
                },
              });
        } catch (e) {
          logger.error(`Failed to cancel expired booking ${doc.id}:`, e);
        }
      }
    },
);

module.exports = {
  checkEventTime,
  cancelExpiredBookings,
};
