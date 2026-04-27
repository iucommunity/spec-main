const {onRequest} = require("firebase-functions/v2/https");
const logger = require("firebase-functions/logger");
const {ethers} = require("ethers");
const crypto = require("crypto");
const {
  db,
  admin,
  STRIPE_SECRET_KEY,
  PLATFORM_WALLET_PRIVATE_KEY,
} = require("./common/firebase");
const fs = require("fs");
const {Stripe} = require("stripe");
const {default: Mux} = require("@mux/mux-node/index.mjs");
const {Timestamp} = require("firebase-admin/firestore");
const {getDownloadURL, getStorage} = require("firebase-admin/storage");

const StripeConnectWebhook = onRequest(
    {secrets: [STRIPE_SECRET_KEY]},
    async (request, response) => {
      const stripe = new Stripe(STRIPE_SECRET_KEY.value(), {
        apiVersion: "2024-06-20",
      });
      if (!process.env.STRIPE_CONNECT_WEBHOOK_SECRET) {
        logger.error("STRIPE_CONNECT_WEBHOOK_SECRET not configured");
        return response.sendStatus(500);
      }
      let event;
      const signature = request.headers["stripe-signature"];
      try {
        event = stripe.webhooks.constructEvent(
            request.rawBody,
            signature,
            process.env.STRIPE_CONNECT_WEBHOOK_SECRET,
        );
      } catch (err) {
        console.log(`⚠️  Webhook signature verification failed.`, err.message);
        return response.sendStatus(400);
      }
      switch (event.type) {
        case "account.updated":
          try {
            const users = await db
                .collection("users")
                .where("stripe_account_id", "==", event.data.object.id)
                .get();
            if (users.docs.length == 0) throw new Error("no such user");
            users.docs[0].ref.update({
              onboarding_finished: event.data.object.details_submitted,
            });
          } catch (e) {
            logger.error(e);
          }
      }
      response.send();
    },
);
const StripeWebhook = onRequest(
    {secrets: [STRIPE_SECRET_KEY, PLATFORM_WALLET_PRIVATE_KEY]},

    async (request, response) => {
      const stripe = new Stripe(STRIPE_SECRET_KEY.value(), {
        apiVersion: "2024-06-20",
      });
      if (!process.env.STRIPE_WEBHOOK_SECRET) {
        logger.error("STRIPE_WEBHOOK_SECRET not configured");
        return response.sendStatus(500);
      }
      let event;
      const signature = request.headers["stripe-signature"];
      try {
        event = stripe.webhooks.constructEvent(
            request.rawBody,
            signature,
            process.env.STRIPE_WEBHOOK_SECRET,
        );
      } catch (err) {
        console.log(`⚠️  Webhook signature verification failed.`, err.message);
        return response.sendStatus(400);
      }

      // Handle the event
      switch (event.type) {
        case "charge.updated":
          {
            const charge = event.data.object;
            // ✅ FIX #1: Add idempotency check using transactional write to prevent concurrent duplicate processing
            const idempotencyKey = `stripe_charge_${charge.id}`;

            try {
              const processed = await db.runTransaction(async (transaction) => {
                const idempotencyDoc = await transaction.get(
                    db.collection("webhook_idempotency").doc(idempotencyKey),
                );

                if (idempotencyDoc.exists) {
                  logger.log("Webhook already processed:", idempotencyKey);
                  return true; // Already processed
                }

                // Mark as being processed immediately to prevent race conditions
                transaction.set(db.collection("webhook_idempotency").doc(idempotencyKey), {
                  status: "processing",
                  charge_id: charge.id,
                  started_at: admin.firestore.FieldValue.serverTimestamp(),
                });

                return false; // Not yet processed, continue
              });

              if (processed) {
                break; // Already processed, skip
              }
            } catch (e) {
              logger.error("Idempotency check failed:", e);
              // Continue anyway - better to process twice than not at all
            }
            const {
              type,
              userId,
              price,
              eventId,
              ticketId,
              quantity,
              contractAddress,
              walletAddress,
              docId,
            } = charge.metadata;

            // ✅ FIX #18: Validate all metadata fields exist and are properly formatted
            if (!type || !userId || !price || !eventId || !ticketId || !quantity ||
                !contractAddress || !walletAddress || !docId) {
              logger.error("Missing required metadata fields in charge:", charge.id);
              throw new Error("Incomplete charge metadata");
            }
            if (type != "purchase") break;

            // ✅ FIX #18: Validate numeric fields are valid
            const qty = parseInt(quantity, 10);
            const tid = parseInt(ticketId, 10);
            if (isNaN(qty) || qty < 1 || qty > 1000 || isNaN(tid) || tid < 0) {
              logger.error("Invalid numeric metadata in charge:", charge.id);
              throw new Error("Invalid metadata values");
            }
            const provider = new ethers.JsonRpcProvider(process.env.RPC_URL);
            const relayerWallet = new ethers.Wallet(
                PLATFORM_WALLET_PRIVATE_KEY.value(),
                provider,
            );
            const ABI = JSON.parse(
                fs.readFileSync("./abi/nft.json", {encoding: "utf8"}),
            ).abi;
            const contract = new ethers.Contract(
                contractAddress,
                ABI,
                relayerWallet,
            );
            let tx;
            try {
              tx = await contract.purchaseTicketsFiat(walletAddress);
              await tx.wait();
            } catch (e) {
              logger.error(`⚠️ Failed to purchase ticket execution.`, e);
              // ✅ FIX #3: Save failed webhook for recovery
              await db
                  .collection("failed_webhooks")
                  .add({
                    event_id: event.id,
                    type: event.type,
                    charge_id: charge.id,
                    user_id: userId,
                    payload: event.data.object.metadata,
                    error: e.message,
                    stage: "blockchain_purchase",
                    failed_at: admin.firestore.FieldValue.serverTimestamp(),
                    retry_count: 0,
                  });
              break;
            }

            try {
              // Creator only receives the ticket price (no service/network fees)
              const creatorAmount = Math.round(parseFloat(price) * parseInt(quantity) * 100);

              // Check if AlchemyWebhook already created a ticket for this tx
              const existingTicket = await db
                  .collection("users")
                  .doc(userId)
                  .collection("tickets")
                  .where("transaction_hash", "==", tx.hash)
                  .limit(1)
                  .get();

              if (!existingTicket.empty) {
                // AlchemyWebhook created the ticket first with is_fiat: false.
                // Update it with the fiat payment fields.
                await existingTicket.docs[0].ref.update({
                  actual_amount: creatorAmount,
                  charge_id: charge.id,
                  is_fiat: true,
                });
                break;
              }

              await db.runTransaction(async (transaction) => {
                const eventDoc = await transaction.get(
                    db.collection("events").doc(eventId),
                );
                const eventData = eventDoc.data();
                const ticketDocRef = db
                    .collection("users")
                    .doc(userId)
                    .collection("tickets")
                    .doc(docId);
                transaction.set(ticketDocRef, {
                  user_id: userId,
                  transaction_hash: tx.hash,
                  contract_address: contractAddress,
                  wallet_address: walletAddress,
                  event: {
                    id: eventId,
                    image_url: eventData.image_urls[0],
                    name: eventData.name,
                    start: eventData.start,
                    end: eventData.end,
                    venue_title: eventData.venue_title ?? "",
                    venue_id: eventData.venue_id ?? "",
                    status: eventData.status,
                  },
                  used: false,
                  ticket_id: ticketId,
                  quantity: parseInt(quantity),
                  actual_amount: creatorAmount,
                  price: parseFloat(price),
                  charge_id: charge.id,
                  is_fiat: true,
                  created_at: admin.firestore.FieldValue.serverTimestamp(),
                });
                // Deterministic ID prevents duplicate if both webhooks fire
                const transactionDocRef = db
                    .collection("users")
                    .doc(userId)
                    .collection("transactions")
                    .doc(`purchase_${docId}`);
                transaction.set(transactionDocRef, {
                  user_id: userId,
                  event: {
                    id: eventId,
                    name: eventData.name,
                  },
                  type: "purchase",
                  charge_id: charge.id,
                  quantity: parseInt(quantity),
                  transaction_hash: tx.hash,
                  price: parseFloat(price),
                  actual_amount: creatorAmount,
                  is_fiat: true,
                  created_at: admin.firestore.FieldValue.serverTimestamp(),
                });
              });
            } catch (e) {
              logger.error(`⚠️ Failed to create transaction document.`, e);
              // ✅ FIX #3: Save failed webhook for recovery
              await db
                  .collection("failed_webhooks")
                  .add({
                    event_id: event.id,
                    type: event.type,
                    charge_id: charge.id,
                    user_id: userId,
                    payload: event.data.object.metadata,
                    error: e.message,
                    stage: "ticket_document_creation",
                    failed_at: admin.firestore.FieldValue.serverTimestamp(),
                    retry_count: 0,
                  });
            }

            // ✅ Mark webhook as completed after successful processing
            try {
              await db
                  .collection("webhook_idempotency")
                  .doc(idempotencyKey)
                  .update({
                    status: "completed",
                    completed_at: admin.firestore.FieldValue.serverTimestamp(),
                    charge_id: charge.id,
                    user_id: userId,
                  });
            } catch (e) {
              logger.error(`⚠️ Failed to mark webhook as completed.`, e);
            }
          }
          break;
      }
      response.send();
    },
);

const AlchemyWebhook = onRequest(async (req, res) => {
  // check signature
  const hmac = crypto.createHmac("sha256", process.env.ALCHEMY_SIGNING_KEY);
  const body = req.rawBody.toString(req.readableEncoding || "utf8");
  hmac.update(body, "utf8");
  const digest = hmac.digest("hex");
  if (req.headers["x-alchemy-signature"] != digest) {
    logger.log("Signature validation failed, unauthorized");
    return res.status(403).send();
  }
  const ABI = JSON.parse(
      fs.readFileSync("./abi/nft.json", {encoding: "utf8"}),
  ).abi;
  const contractInterface = new ethers.Interface(ABI);

  for (const log of req.body.event.data.block.logs) {
    const parsed = contractInterface.parseLog(log);
    try {
      const contractAddress = log.account.address;
      logger.info(contractAddress);
      const hash = log.transaction.hash;
      const eventDoc = (
        await db
            .collection("events")
            .where("contract_address", "==", contractAddress)
            .get()
      ).docs[0];
      // Look up user by virtual_wallet_address (fiat) or wallet_address (USDC)
      const {Filter} = require("firebase-admin/firestore");
      const userDocs = await db.collection("users")
          .where(Filter.or(
              Filter.where("virtual_wallet_address", "==", parsed.args[0]),
              Filter.where("wallet_address", "==", parsed.args[0]),
          ))
          .get();
      const userDoc = userDocs.docs[0];
      if (eventDoc == undefined || userDoc == undefined) continue;
      if (
        parsed.name === "TicketPurchased" ||
        parsed.name === "TicketRefunded"
      ) {
        // Skip if StripeWebhook already created a ticket for this transaction
        if (parsed.name === "TicketPurchased") {
          const existing = await db
              .collection("users")
              .doc(userDoc.id)
              .collection("tickets")
              .where("transaction_hash", "==", hash)
              .limit(1)
              .get();
          if (!existing.empty) continue;
        }
        await admin.firestore().runTransaction(async (transaction) => {
          const doc = await transaction.get(eventDoc.ref);
          const eventData = doc.data();

          const ticketDocRef = db
              .collection("users")
              .doc(userDoc.id)
              .collection("tickets")
              .doc(parsed.args[3]);
          if (parsed.name === "TicketRefunded") {
            const ticketData = await transaction.get(ticketDocRef);
            if (ticketData.data().user_id != userDoc.id) return;
          }
          if (parsed.name === "TicketRefunded") {
            transaction.delete(ticketDocRef);
          } else {
            transaction.set(ticketDocRef, {
              user_id: userDoc.id,
              transaction_hash: hash,
              contract_address: contractAddress,
              wallet_address: parsed.args[0],
              event: {
                id: eventDoc.id,
                image_url: eventData.image_urls?.[0] ?? "",
                name: eventData.name,
                start: eventData.start,
                end: eventData.end,
                venue_title: eventData.venue_title ?? "",
                venue_id: eventData.venue_id ?? "",
                status: eventData.status,
              },
              used: false,
              ticket_id: parsed.args[1].toString(),
              quantity: parsed.args[2],
              price: eventData.tickets[parsed.args[1]].price,
              is_fiat: false,
              created_at: admin.firestore.FieldValue.serverTimestamp(),
            });
          }

          // Deterministic ID prevents duplicate if both webhooks fire
          const txType = parsed.name === "TicketPurchased" ? "purchase" : "refund";
          const transactionDocRef = db
              .collection("users")
              .doc(userDoc.id)
              .collection("transactions")
              .doc(`${txType}_${parsed.args[3]}`);
          transaction.set(transactionDocRef, {
            user_id: userDoc.id,
            event: {
              id: eventDoc.id,
              name: eventData.name,
            },
            type: txType,
            transaction_hash: hash,
            quantity: parsed.args[2],
            price: eventData.tickets[parsed.args[1]].price,
            is_fiat: false,
            created_at: admin.firestore.FieldValue.serverTimestamp(),
          });
        });
      }
    } catch (e) {
      console.log(`⚠️ Failed to process log.`, log, e);
    }
  }
  res.send("OK");
});

const MuxWebhook = onRequest(async (req, res) => {
  const muxClient = new Mux({
    tokenId: process.env.MUX_TOKEN_ID,
    secretKey: process.env.MUX_TOKEN_SECRET,
    webhookSecret: process.env.MUX_WEBHOOK_SECRET,
  });
  try {
    muxClient.webhooks.verifySignature(
        req.rawBody.toString(req.readableEncoding || "utf8"),
        req.headers,
    );
  } catch (e) {
    logger.error(`⚠️ Failed to verify Mux webhook signature.`, e);
    return res.status(400).send();
  }
  if (req.body.type == "video.asset.ready") {
    const data = req.body.data;
    if (data.meta.external_id) {
      const response = await fetch(
          `https://image.mux.com/${data.playback_ids[0].id}/thumbnail.png?time=1`,
      );
      const arrayBuffer = await response.arrayBuffer();
      const buffer = Buffer.from(arrayBuffer);
      const ref = getStorage()
          .bucket()
          .file("videos/" + data.meta.external_id + ".png");
      await ref.save(buffer, {
        metadata: {
          contentType: response.headers.get("content-type"),
        },
      });
      const thumbUrl = await getDownloadURL(ref);
      const temp = {
        asset_id: req.body.object.id,
        thumb_url: thumbUrl,
        playback_id: data.playback_ids[0].id,
      };
      if (data.meta.title == "ondemand") {
        temp.video_status = "ready";
      }
      await db.collection("videos").doc(data.meta.external_id).update(temp);

      if (data.meta.title == "ondemand" && data.passthrough != "private") {
        const followersSnapshot = await db
            .collection("following")
            .where("following_id", "==", data.meta.creator_id)
            .get();
        const bulkWriter = db.bulkWriter();
        bulkWriter.onWriteError((error) => {
          console.error(
              `Write failed for document ${error.documentRef.path}:`,
              error,
          );
          return error.failedAttempts < 3;
        });
        followersSnapshot.forEach((doc) => {
          const followerId = doc.data().follower_id;

          const feedRef = db
              .collection("users")
              .doc(followerId)
              .collection("feeds")
              .doc(data.meta.external_id);

          bulkWriter.set(feedRef, {
            id: data.meta.external_id,
            creator_id: data.meta.creator_id,
            created_at: Timestamp.fromMillis(data.created_at * 1000),
          });
        });
        try {
          await bulkWriter.close();
        } catch (error) {
          logger.error("Bulk write failed:", error);
        }
      }
    }
  } else if (req.body.type == "video.live_stream.active") {
    console.log(req.body.data);
    const externalId = req.body.data.new_asset_settings.meta.external_id;
    if (externalId) {
      console.log("live active", externalId);
      await db.runTransaction(async (transaction) => {
        const doc = await transaction.get(
            db.collection("videos").doc(externalId),
        );
        if (doc.data().video_status == "idle") {
          transaction.update(doc.ref, {
            video_status: "live_active",
          });
        }
      });
    }
  } else if (req.body.type == "video.asset.live_stream_completed") {
    const data = req.body.data;
    if (data.meta.external_id) {
      console.log("live complete", data.meta.external_id);
      await db.collection("videos").doc(data.meta.external_id).update({
        video_status: "ready",
      });

      if (data.passthrough != "private") {
        const followersSnapshot = await db
            .collection("following")
            .where("following_id", "==", data.meta.creator_id)
            .get();

        const bulkWriter = db.bulkWriter();

        bulkWriter.onWriteError((error) => {
          console.error(
              `Write failed for document ${error.documentRef.path}:`,
              error,
          );
          return error.failedAttempts < 3;
        });

        followersSnapshot.forEach((doc) => {
          const followerId = doc.data().follower_id;

          const feedRef = db
              .collection("users")
              .doc(followerId)
              .collection("feeds")
              .doc(data.meta.external_id);

          bulkWriter.set(feedRef, {
            created_at: Timestamp.fromMillis(data.created_at * 1000),
          });
        });
        try {
          await bulkWriter.close();
        } catch (error) {
          logger.error("Bulk write failed:", error);
        }
      }
    }
  }
  res.send();
});
module.exports = {
  StripeConnectWebhook,
  StripeWebhook,
  AlchemyWebhook,
  MuxWebhook,
};
