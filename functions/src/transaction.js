const {onCall, HttpsError} = require("firebase-functions/https");
const {withAuth} = require("./common/middleware");
const {
  PLATFORM_WALLET_PRIVATE_KEY,
  STRIPE_SECRET_KEY,
  WALLET_ENCRYPTION_KEY,
  db,
} = require("./common/firebase");
const {getVirtualWalletSigner} = require("./services/wallet");
const fs = require("fs");
const {ethers} = require("ethers");
const {Timestamp} = require("firebase-admin/firestore");
const {logger} = require("firebase-functions");
const relayTransaction = onCall(
    {
      secrets: [PLATFORM_WALLET_PRIVATE_KEY, STRIPE_SECRET_KEY],
    },
    withAuth(async (request) => {
      const {
        contractAddress,
        walletAddress,
        functionSignature,
        sigR,
        sigS,
        sigV,
      } = request.data;
      const provider = new ethers.JsonRpcProvider(process.env.RPC_URL);
      const relayerWallet = new ethers.Wallet(
          PLATFORM_WALLET_PRIVATE_KEY.value(),
          provider,
      );
      const ABI = JSON.parse(
          fs.readFileSync("./abi/nft.json", {encoding: "utf8"}),
      ).abi;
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
        const transaction = contract.interface.parseTransaction({
          data: functionSignature,
        });
        if (transaction.name == "cancelEvent") {
          const eventSnap = await db
              .collection("events")
              .where("contract_address", "==", contractAddress)
              .get();
          if (eventSnap.docs.length > 0) {
            await eventSnap.docs[0].ref.update("status", "cancelled");
          }
        } else if (transaction.name == "updateTime") {
          const eventSnap = await db
              .collection("events")
              .where("contract_address", "==", contractAddress)
              .get();
          if (eventSnap.docs.length > 0) {
            await eventSnap.docs[0].ref.update({
              start: Timestamp.fromMillis(Number(transaction.args[0])),
              end: Timestamp.fromMillis(Number(transaction.args[1])),
            });
          }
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
const generatePermitParams = onCall(async (req) => {
  const {contractAddress, amount, walletAddress} = req.data;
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
  const deadline = currentBlockTimestamp + 600;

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
});
const generateTransactionParams = onCall(async (req) => {
  const {contractAddress, walletAddress, functionName, params} = req.data;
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
  }

  const message = {
    nonce: (await contract.getNonce(walletAddress)).toString(),
    from: walletAddress,
    functionSignature,
  };
  return {
    domain,
    types,
    primaryType: "MetaTransaction",
    message,
  };
});

const cancelEventDirect = onCall(
    {secrets: [PLATFORM_WALLET_PRIVATE_KEY, WALLET_ENCRYPTION_KEY]},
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

      await eventDoc.ref.update("status", "cancelled");
    }),
);

const updateTimeDirect = onCall(
    {secrets: [PLATFORM_WALLET_PRIVATE_KEY, WALLET_ENCRYPTION_KEY]},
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
