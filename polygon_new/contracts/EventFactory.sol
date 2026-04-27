// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "./EventContract.sol";
import "@openzeppelin/contracts/proxy/Clones.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract EventFactory is Ownable {
    address private implAddress;
    address[] public events;

    event EventCreated(address indexed eventAddress, address indexed organizer);

    constructor(address newImpl) Ownable(msg.sender) {
        require(newImpl != address(0), "Invalid address");
        implAddress = newImpl;
    }

    function createEvent(
        address organizer,
        uint start,
        uint end,
        uint[] calldata _prices,
        uint[] calldata _totalSupplies,
        uint _maxTicketsPerUser
    ) external onlyOwner {
        require(start > block.timestamp, "Event date must be in the future");
        address clone = Clones.clone(implAddress);
        EventContract(clone).initialize(
            organizer,
            owner(),
            start,
            end,
            _prices,
            _totalSupplies,
            _maxTicketsPerUser
        );
        events.push(clone);
        emit EventCreated(clone, msg.sender);
    }

    function getAllEvents() external view returns (address[] memory) {
        return events;
    }

    function updateImpl(address newImpl) external onlyOwner {
        require(newImpl != address(0), "Invalid address");
        implAddress = newImpl;
    }
}
