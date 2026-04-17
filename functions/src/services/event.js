const {Timestamp} = require("firebase-admin/firestore");
const {ethers} = require("ethers");
const {
  VenueNotFound,
} = require("../common/errors");
const {ensureVirtualWallet} = require("./wallet");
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
  encryptionKey,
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
    const walletAddress = await ensureVirtualWallet(userId, encryptionKey);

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

      // For online events, max_tickets_per_user should be 1
      const maxTicketsPerUser = event.is_online ? 1 : (event.max_tickets_per_user || 1);

      const tx = await contract.createEvent(
          walletAddress,
          event.start,
          event.end,
          event.tickets.map((t) =>
            Math.floor(t.price * 1000000),
          ),
          event.tickets.map((t) => t.quantity),
          maxTicketsPerUser,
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

  if (tickets.length === 0) {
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
    // Send notification for refund status
    const refundMessage = `Refund of ${ticketData.is_fiat ?
        Intl.NumberFormat("en-US", {
          style: "currency",
          currency: "USD",
        }).format(ticketData.actual_amount / 100) :
        total_price + " USDC"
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
