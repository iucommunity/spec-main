const {onCall, HttpsError} = require("firebase-functions/https");
const {withAuth} = require("./common/middleware");
const {
  PLATFORM_WALLET_PRIVATE_KEY,
  STRIPE_SECRET_KEY,
  WALLET_ENCRYPTION_KEY,
  db,
  admin,
} = require("./common/firebase");
const {getVirtualWalletSigner} = require("./services/wallet");
const fs = require("fs");
const {ethers} = require("ethers");
const {Timestamp} = require("firebase-admin/firestore");
const {logger} = require("firebase-functions");
const relayTransaction = onCall(
    {
      secrets: [PLATFORM_WALLET_PRIVATE_KEY, STRIPE_SECRET_KEY],
      // enforceAppCheck: true,
    },
    withAuth(async (request) => {
      const {
        contractAddress,
        walletAddress,
        functionSignature,
        sigR,
        sigS,
        sigV,
        reservationId,  // ✅ FIX #25: Require reservation ID to validate nonce allocation
      } = request.data;

      // ✅ FIX #25: Validate reservation exists and belongs to this user
      if (!reservationId) {
        throw new HttpsError("invalid-argument", "Missing reservation ID");
      }

      // ✅ FIX #25: Verify nonce reservation exists and is still valid
      let nonceReservation;
      try {
        const reservations = await db.collection("nonce_reservations")
            .where("reservationId", "==", reservationId)
            .where("userId", "==", request.auth.uid)
            .limit(1)
            .get();

        if (reservations.empty) {
          throw new HttpsError("permission-denied", "Invalid or expired reservation");
        }

        nonceReservation = reservations.docs[0];
        const reservationData = nonceReservation.data();

        // Check if reservation has expired
        if (reservationData.expiresAt.toMillis() < Date.now()) {
          throw new HttpsError("failed-precondition", "Reservation expired. Request new nonce.");
        }
      } catch (e) {
        if (e instanceof HttpsError) throw e;
        logger.error("Reservation validation failed:", e);
        throw new HttpsError("aborted", "Failed to validate nonce reservation");
      }

      // Validate contract address belongs to a known event
      const eventSnap = await db
          .collection("events")
          .where("contract_address", "==", contractAddress)
          .limit(1)
          .get();
      if (eventSnap.empty) {
        throw new HttpsError("invalid-argument", "Unknown contract address");
      }

      const eventDoc = eventSnap.docs[0];
      const eventData = eventDoc.data();

      // Parse the function to check what operation is being performed
      const ABI = JSON.parse(
          fs.readFileSync("./abi/nft.json", {encoding: "utf8"}),
      ).abi;

      // For cancel/update operations, verify event ownership
      const tempInterface = new ethers.Interface(ABI);
      const parsedTx = tempInterface.parseTransaction({data: functionSignature});
      if (parsedTx && (parsedTx.name === "cancelEvent" || parsedTx.name === "updateTime")) {
        if (eventData.user_id !== request.auth.uid) {
          throw new HttpsError("permission-denied", "Not the event owner");
        }
      }
      if (eventData.status !== "editable") {
        throw new HttpsError("failed-precondition", "Event is not active");
      }

      // ✅ FIX #10: Validate wallet exists and is usable before relay
      try {
        // ✅ CORRECTED PATH: /users/{userId}/secrets/wallet (not /wallet/main)
        const walletDoc = await db
            .collection("users")
            .doc(request.auth.uid)
            .collection("secrets")
            .doc("wallet")
            .get();

        if (!walletDoc.exists) {
          throw new HttpsError(
              "failed-precondition",
              "Wallet not found. Please contact support.",
          );
        }

        // ✅ CORRECTED FIELD: encrypted_private_key (not encrypted_key)
        const walletData = walletDoc.data();
        if (!walletData.encrypted_private_key) {
          throw new HttpsError(
              "failed-precondition",
              "Wallet data corrupted. Please contact support.",
          );
        }
      } catch (e) {
        if (e instanceof HttpsError) throw e;
        logger.error("Wallet validation failed:", e);
        throw new HttpsError(
            "failed-precondition",
            "Unable to validate wallet. Please try again.",
        );
      }

      const provider = new ethers.JsonRpcProvider(process.env.RPC_URL);
      const relayerWallet = new ethers.Wallet(
          PLATFORM_WALLET_PRIVATE_KEY.value(),
          provider,
      );
      const contract = new ethers.Contract(contractAddress, ABI, relayerWallet);
      try {
        const tx = await contract.executeMetaTransaction(
            walletAddress,
            functionSignature,
            sigR,
            sigS,
            sigV,
        );
        await tx.wait();

        if (parsedTx.name === "cancelEvent") {
          await eventDoc.ref.update({status: "cancelled"});
        } else if (parsedTx.name === "updateTime") {
          await eventDoc.ref.update({
            start: Timestamp.fromMillis(Number(parsedTx.args[0])),
            end: Timestamp.fromMillis(Number(parsedTx.args[1])),
          });
        }

        // ✅ FIX #25: Clean up nonce reservation after successful execution
        try {
          await nonceReservation.ref.delete();
        } catch (cleanupErr) {
          logger.warn("Failed to clean up nonce reservation:", cleanupErr);
        }
      } catch (e) {
        logger.error(e);
        throw new HttpsError(
            "resource-exhausted",
            e.reason ?? "Failed to do transaction",
        );
      }
    }),
);
const generatePermitParams = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (req) => {
      const {contractAddress, eventId, ticketId, quantity, walletAddress} = req.data;

      // Compute amount server-side from event data
      const eventDoc = await db.collection("events").doc(eventId).get();
      if (!eventDoc.exists) {
        throw new HttpsError("not-found", "Event not found");
      }
      const eventData = eventDoc.data();
      const tid = parseInt(ticketId, 10);
      const qty = parseInt(quantity, 10);
      if (isNaN(tid) || tid < 0 || !eventData.tickets || tid >= eventData.tickets.length) {
        throw new HttpsError("invalid-argument", "Invalid ticket type");
      }
      if (isNaN(qty) || qty < 1 || qty > 100) {
        throw new HttpsError("invalid-argument", "Invalid quantity");
      }
      if (eventData.contract_address !== contractAddress) {
        throw new HttpsError("invalid-argument", "Contract address mismatch");
      }
      const amount = eventData.tickets[tid].price * qty;
      const correctAmount = ethers.parseUnits(amount.toString(), 6);
      const provider = new ethers.JsonRpcProvider(process.env.RPC_URL);
      const USDC_ABI = JSON.parse(
          fs.readFileSync("./abi/usdc.json", {encoding: "utf8"}),
      ).abi;
      const USDC_CONTRACT = new ethers.Contract(
          process.env.USDC_CONTRACT_ADDRESS,
          USDC_ABI,
          provider,
      );
      const domain = {
        name: await USDC_CONTRACT.name(),
        version: await USDC_CONTRACT.version(),
        verifyingContract: process.env.USDC_CONTRACT_ADDRESS,
        chainId: parseInt(process.env.CHAIN_ID),
      };
      const types = {
        EIP712Domain: [
          {name: "name", type: "string"},
          {name: "version", type: "string"},
          {name: "chainId", type: "uint256"},
          {name: "verifyingContract", type: "address"},
        ],
        Permit: [
          {name: "owner", type: "address"},
          {name: "spender", type: "address"},
          {name: "value", type: "uint256"},
          {name: "nonce", type: "uint256"},
          {name: "deadline", type: "uint256"},
        ],
      };
      const block = await provider.getBlock("latest");
      const currentBlockTimestamp = block.timestamp;
      // ✅ FIX #7: Extend deadline from 10 min to 1 hour for hardware wallet users
      const deadline = currentBlockTimestamp + 3600;  // 1 hour instead of 10 min

      const permitMessage = {
        owner: walletAddress,
        spender: contractAddress,
        value: correctAmount.toString(),
        nonce: (await USDC_CONTRACT.nonces(walletAddress)).toString(),
        deadline: deadline,
      };
      return {
        params: {
          domain,
          types,
          primaryType: "Permit",
          message: permitMessage,
        },
        deadline: deadline,
      };
    }));
const generateTransactionParams = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (req) => {
      const {contractAddress, walletAddress, functionName, params} = req.data;

      // ✅ FIX #25: Implement atomic nonce reservation to handle concurrent purchases
      const nonceReservationId = `${contractAddress}_${walletAddress}_${Date.now()}_${Math.random()}`;
      let allocatedNonce;

      try {
        const nonceLocked = await db.runTransaction(async (transaction) => {
          // Get current nonce from contract via provider
          const ABI = JSON.parse(
              fs.readFileSync("./abi/nft.json", {encoding: "utf8"}),
          ).abi;
          const provider = new ethers.JsonRpcProvider(process.env.RPC_URL);
          const contract = new ethers.Contract(contractAddress, ABI, provider);
          const currentNonce = await contract.getNonce(walletAddress);

          // Check if this nonce is already reserved by another request
          const reservedRef = db.collection("nonce_reservations")
              .doc(`${contractAddress}_${walletAddress}_${currentNonce}`);
          const reserved = await transaction.get(reservedRef);

          if (reserved.exists && reserved.data().expiresAt > admin.firestore.Timestamp.now()) {
            // Nonce is locked, try next one
            return null;
          }

          // Reserve this nonce for 5 minutes (enough time for user to sign and submit)
          transaction.set(reservedRef, {
            userId: req.auth.uid,
            reservationId: nonceReservationId,
            reservedAt: admin.firestore.FieldValue.serverTimestamp(),
            expiresAt: new admin.firestore.Timestamp(Math.floor(Date.now() / 1000) + 300, 0), // 5 min
          });

          allocatedNonce = currentNonce.toString();
          return currentNonce;
        });

        if (nonceLocked === null) {
          throw new HttpsError("resource-exhausted", "All nonces locked. Please retry in a moment.");
        }
      } catch (e) {
        if (e instanceof HttpsError) throw e;
        logger.error("Nonce reservation failed:", e);
        throw new HttpsError("aborted", "Failed to reserve nonce");
      }

      const ABI = JSON.parse(
          fs.readFileSync("./abi/nft.json", {encoding: "utf8"}),
      ).abi;
      const provider = new ethers.JsonRpcProvider(process.env.RPC_URL);
      const contract = new ethers.Contract(contractAddress, ABI, provider);
      const domain = {
        name: await contract.name(),
        version: await contract.version(),
        verifyingContract: contractAddress,
        chainId: parseInt(process.env.CHAIN_ID),
      };
      const types = {
        EIP712Domain: [
          {name: "name", type: "string"},
          {name: "version", type: "string"},
          {name: "chainId", type: "uint256"},
          {name: "verifyingContract", type: "address"},
        ],
        MetaTransaction: [
          {name: "nonce", type: "uint256"},
          {name: "from", type: "address"},
          {name: "functionSignature", type: "bytes"},
        ],
      };
      let functionSignature;
      if (functionName == "purchase") {
        const {quantity, ticketId, deadline, docId, v, r, s} = params;
        functionSignature = contract.interface.encodeFunctionData(
            "purchaseTickets",
            [ticketId, quantity, docId, deadline, v, r, s],
        );
      } else if (functionName == "refund") {
        const {quantity, ticketId, docId} = params;
        functionSignature = contract.interface.encodeFunctionData("refundTickets", [
          ticketId,
          quantity,
          docId,
        ]);
      } else if (functionName == "cancel") {
        functionSignature = contract.interface.encodeFunctionData("cancelEvent");
      } else if (functionName == "updateTime") {
        const {start, end} = params;
        functionSignature = contract.interface.encodeFunctionData("updateTime", [
          start,
          end,
        ]);
      } else {
        throw new HttpsError("invalid-argument", "Unknown function name");
      }

      const message = {
        nonce: allocatedNonce,
        from: walletAddress,
        functionSignature,
      };
      return {
        domain,
        types,
        primaryType: "MetaTransaction",
        message,
        reservationId: nonceReservationId,  // Return so client can include in relayTransaction
      };
    }));

const cancelEventDirect = onCall(
    {secrets: [PLATFORM_WALLET_PRIVATE_KEY, WALLET_ENCRYPTION_KEY] /* enforceAppCheck: true */},
    withAuth(async (request) => {
      const {contractAddress, eventId} = request.data;

      const eventDoc = await db.collection("events").doc(eventId).get();
      if (!eventDoc.exists) throw new HttpsError("not-found", "Event not found");
      if (eventDoc.data().user_id !== request.auth.uid) {
        throw new HttpsError("permission-denied", "Not the event owner");
      }
      if (eventDoc.data().status !== "editable") {
        throw new HttpsError("failed-precondition", "Event cannot be cancelled");
      }

      const eventData = eventDoc.data();

      // Free events don't have smart contracts - just update status
      if (eventData.pay_type === "Free") {
        await eventDoc.ref.update({status: "cancelled"});
        return {success: true, message: "Event cancelled"};
      }

      let virtualSigner;
      try {
        virtualSigner = await getVirtualWalletSigner(
            request.auth.uid, WALLET_ENCRYPTION_KEY.value(),
        );
      } catch (e) {
        logger.error("Failed to get virtual wallet signer:", e);
        throw new HttpsError("failed-precondition",
            "Virtual wallet not available. Please contact support.");
      }

      let contract;
      try {
        const provider = new ethers.JsonRpcProvider(process.env.RPC_URL);
        const relayerWallet = new ethers.Wallet(
            PLATFORM_WALLET_PRIVATE_KEY.value(), provider,
        );
        const ABI = JSON.parse(
            fs.readFileSync("./abi/nft.json", {encoding: "utf8"}),
        ).abi;
        contract = new ethers.Contract(contractAddress, ABI, relayerWallet);
      } catch (e) {
        logger.error("Failed to initialize blockchain connection:", e);
        throw new HttpsError("unavailable",
            "Blockchain service unavailable. Please try again later.");
      }

      try {
        const functionSignature = contract.interface.encodeFunctionData("cancelEvent");
        const nonce = await contract.getNonce(virtualSigner.address);

        const domain = {
          name: await contract.name(),
          version: await contract.version(),
          verifyingContract: contractAddress,
          chainId: parseInt(process.env.CHAIN_ID),
        };
        const types = {
          MetaTransaction: [
            {name: "nonce", type: "uint256"},
            {name: "from", type: "address"},
            {name: "functionSignature", type: "bytes"},
          ],
        };
        const message = {
          nonce: nonce.toString(),
          from: virtualSigner.address,
          functionSignature,
        };

        const signature = await virtualSigner.signTypedData(domain, types, message);
        const {r, s, v} = ethers.Signature.from(signature);

        const tx = await contract.executeMetaTransaction(
            virtualSigner.address, functionSignature, r, s, v,
        );
        await tx.wait();
      } catch (e) {
        logger.error("Failed to cancel event on-chain:", e);
        throw new HttpsError("aborted", e.reason ?? "Failed to cancel event on-chain");
      }

      await eventDoc.ref.update({status: "cancelled"});
    }),
);

const updateTimeDirect = onCall(
    {secrets: [PLATFORM_WALLET_PRIVATE_KEY, WALLET_ENCRYPTION_KEY] /* enforceAppCheck: true */},
    withAuth(async (request) => {
      const {contractAddress, eventId, start, end} = request.data;

      const eventDoc = await db.collection("events").doc(eventId).get();
      if (!eventDoc.exists) throw new HttpsError("not-found", "Event not found");
      if (eventDoc.data().user_id !== request.auth.uid) {
        throw new HttpsError("permission-denied", "Not the event owner");
      }
      if (eventDoc.data().status !== "editable") {
        throw new HttpsError("failed-precondition", "Event is not editable");
      }

      const eventData = eventDoc.data();

      // Free events don't have smart contracts - just update in Firestore
      if (eventData.pay_type === "Free") {
        await eventDoc.ref.update({
          start: Timestamp.fromMillis(Number(start)),
          end: Timestamp.fromMillis(Number(end)),
        });
        return {success: true, message: "Event updated"};
      }

      // Block changes within 2 days of event start
      const TWO_DAYS = 2 * 24 * 60 * 60 * 1000;
      const evStart = eventData.start;
      if (evStart && evStart.toMillis() - Date.now() < TWO_DAYS) {
        throw new HttpsError("failed-precondition", "Cannot change the date within 2 days of the event start.");
      }

      let virtualSigner;
      try {
        virtualSigner = await getVirtualWalletSigner(
            request.auth.uid, WALLET_ENCRYPTION_KEY.value(),
        );
      } catch (e) {
        logger.error("Failed to get virtual wallet signer:", e);
        throw new HttpsError("failed-precondition",
            "Virtual wallet not available. Please contact support.");
      }

      let contract;
      try {
        const provider = new ethers.JsonRpcProvider(process.env.RPC_URL);
        const relayerWallet = new ethers.Wallet(
            PLATFORM_WALLET_PRIVATE_KEY.value(), provider,
        );
        const ABI = JSON.parse(
            fs.readFileSync("./abi/nft.json", {encoding: "utf8"}),
        ).abi;
        contract = new ethers.Contract(contractAddress, ABI, relayerWallet);
      } catch (e) {
        logger.error("Failed to initialize blockchain connection:", e);
        throw new HttpsError("unavailable",
            "Blockchain service unavailable. Please try again later.");
      }

      try {
        const functionSignature = contract.interface.encodeFunctionData(
            "updateTime", [start, end],
        );
        const nonce = await contract.getNonce(virtualSigner.address);

        const domain = {
          name: await contract.name(),
          version: await contract.version(),
          verifyingContract: contractAddress,
          chainId: parseInt(process.env.CHAIN_ID),
        };
        const types = {
          MetaTransaction: [
            {name: "nonce", type: "uint256"},
            {name: "from", type: "address"},
            {name: "functionSignature", type: "bytes"},
          ],
        };
        const message = {
          nonce: nonce.toString(),
          from: virtualSigner.address,
          functionSignature,
        };

        const signature = await virtualSigner.signTypedData(domain, types, message);
        const {r, s, v} = ethers.Signature.from(signature);

        const tx = await contract.executeMetaTransaction(
            virtualSigner.address, functionSignature, r, s, v,
        );
        await tx.wait();
      } catch (e) {
        logger.error("Failed to update time on-chain:", e);
        throw new HttpsError("aborted", e.reason ?? "Failed to update time on-chain");
      }

      await eventDoc.ref.update({
        start: Timestamp.fromMillis(Number(start)),
        end: Timestamp.fromMillis(Number(end)),
      });
    }),
);

module.exports = {
  relayTransaction,
  generatePermitParams,
  generateTransactionParams,
  cancelEventDirect,
  updateTimeDirect,
};
