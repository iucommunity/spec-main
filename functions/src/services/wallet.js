const {ethers} = require("ethers");
const crypto = require("crypto");
const {db} = require("../common/firebase");
const logger = require("firebase-functions/logger");

const ALGORITHM = "aes-256-gcm";
const IV_LENGTH = 12;
const AUTH_TAG_LENGTH = 16;

function encrypt(plaintext, keyHex) {
  const key = Buffer.from(keyHex, "hex");
  const iv = crypto.randomBytes(IV_LENGTH);
  const cipher = crypto.createCipheriv(ALGORITHM, key, iv);
  const encrypted = Buffer.concat([
    cipher.update(plaintext, "utf8"),
    cipher.final(),
  ]);
  const authTag = cipher.getAuthTag();
  return Buffer.concat([iv, authTag, encrypted]).toString("base64");
}

function decrypt(encryptedBase64, keyHex) {
  const key = Buffer.from(keyHex, "hex");
  const buf = Buffer.from(encryptedBase64, "base64");
  const iv = buf.subarray(0, IV_LENGTH);
  const authTag = buf.subarray(IV_LENGTH, IV_LENGTH + AUTH_TAG_LENGTH);
  const ciphertext = buf.subarray(IV_LENGTH + AUTH_TAG_LENGTH);
  const decipher = crypto.createDecipheriv(ALGORITHM, key, iv);
  decipher.setAuthTag(authTag);
  return decipher.update(ciphertext) + decipher.final("utf8");
}

async function ensureVirtualWallet(userId, encryptionKey) {
  const userRef = db.collection("users").doc(userId);
  const userDoc = await userRef.get();

  if (!userDoc.exists) throw new Error("User not found");

  const existingAddress = userDoc.data().virtual_wallet_address;
  if (existingAddress) return existingAddress;

  const wallet = ethers.Wallet.createRandom();
  const address = wallet.address.toLowerCase();
  const encryptedKey = encrypt(wallet.privateKey, encryptionKey);

  try {
    await db.collection("users").doc(userId)
        .collection("secrets").doc("wallet")
        .create({
          encrypted_private_key: encryptedKey,
          created_at: new Date(),
        });
    await userRef.update({virtual_wallet_address: address});
  } catch (e) {
    if (e.code === 6) {
      // ALREADY_EXISTS — another concurrent call created it
      const refreshed = await userRef.get();
      return refreshed.data().virtual_wallet_address;
    }
    throw e;
  }

  logger.info(`Virtual wallet created for user ${userId}: ${address}`);
  return address;
}

async function getVirtualWalletAddress(userId) {
  const userDoc = await db.collection("users").doc(userId).get();
  if (!userDoc.exists) return null;
  return userDoc.data().virtual_wallet_address || null;
}

async function getVirtualWalletSigner(userId, encryptionKey) {
  const secretDoc = await db.collection("users").doc(userId)
      .collection("secrets").doc("wallet").get();

  if (!secretDoc.exists) throw new Error("Virtual wallet not found for user");

  const decryptedKey = decrypt(
      secretDoc.data().encrypted_private_key,
      encryptionKey,
  );
  const provider = new ethers.JsonRpcProvider(process.env.RPC_URL);
  return new ethers.Wallet(decryptedKey, provider);
}

module.exports = {
  ensureVirtualWallet,
  getVirtualWalletAddress,
  getVirtualWalletSigner,
};
