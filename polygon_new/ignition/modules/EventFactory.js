require("dotenv").config();
const { buildModule } = require("@nomicfoundation/hardhat-ignition/modules");
const EventFactoryModule = buildModule("EventFactoryModule", (m) => {
  const eventFactory = m.contract("EventFactory", [process.env.CONTRACT_ADDRESS]);

  return { myContract: eventFactory };
});

module.exports = EventFactoryModule;
