require("dotenv").config();
const { ethers } = require("ethers");
const fs = require("fs");

const RELAYER_PRIVATE_KEY = process.env.PRIVATE_KEY;
const RPC_URL = process.env.AMOY_RPC_URL;
const CONTRACT_ADDRESS = process.env.CONTRACT_ADDRESS;
const CONTRACT_ABI_PATH = "./ignition/deployments/chain-80002/artifacts/EventFactoryModule#EventFactory.json";

const provider = new ethers.JsonRpcProvider(RPC_URL);
const relayerWallet = new ethers.Wallet(RELAYER_PRIVATE_KEY, provider);
let userWallet = new ethers.Wallet(process.env.USER_WALLET_PRIVATE_KEY, provider);

const contractABI = JSON.parse(fs.readFileSync(CONTRACT_ABI_PATH, { encoding: 'utf8' })).abi;
const contract = new ethers.Contract('0x1aCf0EC40d6ee63c9d7Ffe159af4F4D8129BeCD5', [ 
    {
        "inputs": [
          {
            "internalType": "uint256",
            "name": "",
            "type": "uint256"
          }
        ],
        "name": "tickets",
        "outputs": [
          {
            "internalType": "uint256",
            "name": "price",
            "type": "uint256"
          },
          {
            "internalType": "uint256",
            "name": "total",
            "type": "uint256"
          },
          {
            "internalType": "uint256",
            "name": "sold",
            "type": "uint256"
          },
          {
            "internalType": "uint256",
            "name": "maxTicketsPerUser",
            "type": "uint256"
          }
        ],
        "stateMutability": "view",
        "type": "function"
      }
], relayerWallet);
const factory_contract = new ethers.Contract('0x3ae08BDDD738a3eBe4afc7EfCcae3b97b5B32173', contractABI, relayerWallet);
const usdcContract = new ethers.Contract(process.env.USDC_CONTRACT_ADDRESS, JSON.parse(fs.readFileSync('./scripts/usdcContractAbi.json', { encoding: 'utf8' })), provider);

async function generatePermitSignature(userAddress, amount, deadline) {
    const domain = {
        name: await usdcContract.name(),
        version: await usdcContract.version(),
        verifyingContract: process.env.USDC_CONTRACT_ADDRESS,
        chainId: parseInt(process.env.CHAIN_ID)
    };

    const types = {
        Permit: [
            { name: "owner", type: "address" },
            { name: "spender", type: "address" },
            { name: "value", type: "uint256" },
            { name: "nonce", type: "uint256" },
            { name: "deadline", type: "uint256" },
        ],
    };

    const permitMessage = {
        owner: userAddress,
        spender: CONTRACT_ADDRESS,
        value: amount,
        nonce: await usdcContract.nonces(userWallet.address),
        deadline: deadline,
    };
    const signature = await userWallet.signTypedData(domain, types, permitMessage);
    const { r, s, v } = ethers.Signature.from(signature);

    return { r, s, v };
}


async function createMetaTransaction() {
    const domain = {
        name: await contract.name(),
        version: await contract.version(),
        verifyingContract: CONTRACT_ADDRESS,
        chainId: parseInt(process.env.CHAIN_ID)
    };
    console.log(domain);

    const types = {
        MetaTransaction: [
            { name: "nonce", type: "uint256" },
            { name: "from", type: "address" },
            { name: "functionSignature", type: "bytes" },
        ],
    };
    try {
        const userAddress = await userWallet.getAddress();
        console.log(userAddress);
        const nonce = await contract.getNonce(userAddress);
        console.log("User address:", userAddress);
        console.log("Nonce:", nonce.toString());

        const amount = ethers.parseUnits("10", 6);
        const block = await provider.getBlock("latest");
        const currentBlockTimestamp = block.timestamp;
        const deadline = currentBlockTimestamp + 600;
        const permitSignature = await generatePermitSignature(userAddress, amount, deadline);
        // const functionSignature = contract.interface.encodeFunctionData("cancelEvent");
        const functionSignature = contract.interface.encodeFunctionData("purchaseTicketsWithCrypto", [1, 10, deadline, permitSignature.v, permitSignature.r, permitSignature.s]);
        // const functionSignature = contract.interface.encodeFunctionData("refundTickets", [3]);
        console.log(contract.interface.parseTransaction({ data: functionSignature }).name);
        console.log("Function Signature:", functionSignature);

        const message = {
            nonce: nonce,
            from: userAddress,
            functionSignature: functionSignature,
        };

        const signature = await userWallet.signTypedData(domain, types, message);

        console.log(signature);
        const { r, s, v } = ethers.Signature.from('0x05697b9b50878997ec6bb342a16638fb65e4a1f715b5c2c11608d7825abc556c67f45687d41387ded21e21507a0740c155c48aad5fd5b9a90df7d0a29d5f12231c');
        console.log("Signature:", { r, s, v });

        return {
            userAddress,
            functionSignature,
            sigR: r,
            sigS: s,
            sigV: v,
        };
    } catch (error) {
        console.error("Error creating meta-transaction:", error);
        return null;
    }
}

async function relay(data) {
    try {
        const { userAddress, functionSignature, sigR, sigS, sigV } = data;

        console.log("Received meta-transaction:", { userAddress, functionSignature });

        const tx = await contract.executeMetaTransaction(
            userAddress,
            functionSignature,
            sigR,
            sigS,
            sigV
        );
        const receipt = await tx.wait();
        if (receipt.status === 1) {
            console.log("Transaction successful:", receipt);
        } else {
            console.error("Transaction failed:", receipt);
        }
    } catch (error) {
        console.error("Error relaying meta-transaction:", error);
    }
}
async function test() {
    console.log(await factory_contract.updateImpl('0x2D894baA36D698C23f0cb09Af4CD72Fc58c4251F'));
    // await factory_contract.updateImpl('0xc5315d45b8eE82417524BebE9a4b526dF3366dD6');
    // const data = await createMetaTransaction();
    // if (!data) return;
    // await relay(data);
}
 async function cancelEvents() {
    userWallet = new ethers.Wallet(process.env.ORGANIZER_WALLET_PRIVATE_KEY, provider);
    const data = await createMetaTransaction();
    if (!data) return;
    await relay(data);
}
test();
// cancelEvents();
