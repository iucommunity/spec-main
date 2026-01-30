const {Timestamp} = require("firebase-admin/firestore");
const {ethers} = require("ethers");
const {
  UserNotFound,
  VenueNotFound,
  WalletNotConnected,
} = require("../common/errors");
const {HttpsError} = require("firebase-functions/v2/https");
const fs = require("fs");
const pLimit = require("@common.js/p-limit");
const {admin, db} = require("../common/firebase");
const logger = require("firebase-functions/logger");
const {Stripe} = require("stripe");

async function handleCreateEvent({
  userId,
  eventData,
  privateKey,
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

  if (event.visibility === "public" && event.pay_type !== "Free") {
    const userDoc = await db.collection("users").doc(userId).get();
    if (!userDoc.exists) throw new UserNotFound();
    const walletAddress = userDoc.data().wallet_address;
    if (!walletAddress) throw new WalletNotConnected();

    try {
      const provider = new ethers.JsonRpcProvider(process.env.RPC_URL);
      const relayerWallet = new ethers.Wallet(privateKey, provider);
      const ABI = JSON.parse(
          fs.readFileSync("./abi/factory.json", {encoding: "utf8"}),
      ).abi;
      const contract = new ethers.Contract(
          process.env.FACTORY_CONTRACT_ADDRESS ?? "",
          ABI,
          relayerWallet,
      );
      const tx = await contract.createEvent(
          walletAddress,
          event.start,
          event.end,
          event.tickets.map((t) =>
            Math.floor(t.price * 1000000),
          ),
          event.tickets.map((t) => t.quantity),
          event.max_tickets_per_user,
      );
      const receipt = await tx.wait();
      const log = receipt.logs.find(
          (log) => contract.interface.parseLog(log).name === "EventCreated",
      );
      const contractAddress = contract.interface
          .parseLog(log)
          .args[0].toLowerCase();
      event.contract_address = contractAddress;
    } catch (e) {
      logger.error("Failed to create contract", e);
      throw new HttpsError("aborted", e.reason ?? "Failed to create event");
    }
  }

  event = {
    ...event,
    status: "editable",
    start: Timestamp.fromMillis(event.start * 1000),
    end: Timestamp.fromMillis(event.end * 1000),
    user_id: userId,
    rating: 0,
    created_at: admin.firestore.FieldValue.serverTimestamp(),
  };
  let data;
  if (event_id) {
    data = await db.collection("events").doc(event_id).set(event);
  } else data = await db.collection("events").add(event);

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
      message: `You have been invited to "${eventData.name}"!`,
      read: false,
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

  if (tickets.length === 0) {
    return;
  }

  logger.info("--------before refund");
  const limit = pLimit.default(10);
  const refundPromises = tickets.map((ticket) =>
    limit(() => processRefund(stripe, ticket)),
  );
  const refundResults = await Promise.all(refundPromises);

  const batch = db.batch();
  logger.info("--------after refund");
  const notifiedUsers = new Set();
  tickets.forEach((ticket) => {
    notifiedUsers.add(ticket.data().user_id);
  });
  notifiedUsers.forEach((user_id) => {
    batch.set(
        db.collection("users").doc(user_id).collection("notifications").doc(),
        {
          created_at: admin.firestore.FieldValue.serverTimestamp(),
          message: `The event '${event.name}' has been canceled.`,
          read: false,
        },
    );
  });
  logger.info("--------before processing");
  for (const result of refundResults) {
    const ticketData = result.ticket.data();
    const total_price = ticketData.price * ticketData.quantity;

    if (result.refunded) {
      batch.delete(result.ticket.ref);

      const data = {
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
      };
      batch.set(
          db
              .collection("users")
              .doc(ticketData.user_id)
              .collection("transactions")
              .doc(),
          data,
      );
    }
    // Send notification for refund status
    const refundMessage = `Refund of ${ticketData.is_fiat ?
        Intl.NumberFormat("en-US", {
          style: "currency",
          currency: "USD",
        }).format(ticketData.actual_amount / 100) :
        total_price + " USDC"
    } for the event '${event.name}' has ${result.refunded ? "been successfully initiated." : "failed."
    }`;
    batch.set(
        db
            .collection("users")
            .doc(ticketData.user_id)
            .collection("notifications")
            .doc(),
        {
          created_at: admin.firestore.FieldValue.serverTimestamp(),
          message: refundMessage,
          read: false,
        },
    );
  }

  logger.info("--------after processing");
  // Delete event only if all refunds were successful
  // if (allRefunded) {
  //   batch.delete(db.collection('events').doc(eventId));
  // }

  await batch.commit();
};
async function processRefund(stripe, ticket) {
  try {
    const ticketData = ticket.data();
    if (ticketData.is_fiat) {
      await stripe.refunds.create({
        charge: ticketData.charge_id,
        amount: ticketData.actual_amount,
      });
    }
    return {refunded: true, ticket};
  } catch (error) {
    logger.error("Refund failed:", ticket.id, error);
    return {refunded: false, ticket};
  }
}

module.exports = {handleCreateEvent, cancelPublicEvent, processRefund};
