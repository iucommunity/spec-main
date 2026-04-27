require("dotenv").config();
const { ethers } = require("ethers");
function createWallet() {
    const wallet = ethers.Wallet.createRandom();

    const address = wallet.address;
    const privateKey = wallet.privateKey;

    console.log("New Wallet Address: ", address);
    console.log("New Wallet Private Key: ", privateKey);
}
createWallet();
