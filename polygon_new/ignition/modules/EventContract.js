require("dotenv").config();
const { buildModule } = require("@nomicfoundation/hardhat-ignition/modules");
const EventContractModule = buildModule("EventContractModule", (m) => {
  const eventContract = m.contract("EventContract");
  // m.call(eventContract, 'initialize', ['0xcA58CE56670390c873DD83f91A9D76888f81f2B5', process.env.USDC_CONTRACT_ADDRESS, 0, 0, 1000, 10])
  return { eventContract: eventContract };
});

module.exports = EventContractModule;
