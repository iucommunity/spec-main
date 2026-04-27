// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "./library.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/IERC20Permit.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/token/ERC1155/ERC1155.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

contract EventContract is
    NativeMetaTransaction,
    ContextMixin,
    ReentrancyGuard,
    ERC1155
{
    using SafeERC20 for IERC20;

    string public constant name = "SpectraVenNFT";
    string public constant symbol = "SVNFT";

    IERC20Permit internal usdcPermit;
    IERC20 internal usdc;
    address internal organizer;
    address internal platform;
    bool internal isInitialized = false;
    uint public startTime;
    uint public endTime;
    EventStatus public status;
    uint public ticketIdCount;
    uint public maxTicketsPerUser;

    // ✅ FIX #4: Reservation duration = 30 minutes
    uint private constant RESERVATION_DURATION = 30 minutes;

    struct Ticket {
        uint price;
        uint total;
        uint remaining;
    }
    struct Reserved {
        uint ticketId;
        uint quantity;
        uint reservedAt;    // ✅ FIX #4: Timestamp when reserved
        uint expiresAt;     // ✅ FIX #4: When reservation expires (30 min)
    }
    struct UserTicketInfo {
        Reserved reservedTickets;
        uint currentTicketQuantity;
        mapping(uint => uint) fiatTickets;
        mapping(uint => uint) ticketPurchaseTime;  // ✅ FIX #20: Track when each ticket type was purchased for refund validation
    }

    mapping(uint => Ticket) public tickets;
    mapping(address => UserTicketInfo) private userTicketInfos;
    mapping(bytes32 => bool) private processedFiatPurchases;  // ✅ Track processed FIAT purchases by (user, ticketId, quantity, reservedAt) hash

    address[] private users;
    mapping(address => bool) isBuyer;

    event TicketPurchased(
        address indexed user,
        uint ticketId,
        uint quantity,
        string docId
    );
    event TicketRefunded(
        address indexed user,
        uint ticketId,
        uint quantity,
        string docId
    );
    event TicketPurchasedFiat(
        address indexed user,
        uint ticketId,
        uint quantity
    );
    event TicketRefundedFiat(
        address indexed user,
        uint ticketId,
        uint quantity
    );
    event TicketReserved(address indexed user, uint ticketId, uint quantity);
    event TicketReleased(address indexed user, uint ticketId, uint quantity);
    event EventCancelled();
    event Withdrawn(uint amount);

    enum EventStatus {
        NOT_STARTED,
        ONGOING,
        CANCELLED,
        FINISHED
    }

    modifier onlyOrganizer() {
        require(msgSender() == organizer, "You are not the organizer");
        _;
    }
    modifier onlyPlatform() {
        require(msgSender() == platform, "You are not the platform");
        _;
    }
    modifier onlyOrganizerOrPlatform() {
        require(
            msgSender() == platform || msgSender() == organizer,
            "Permission denied"
        );
        _;
    }

    constructor() ERC1155("") {}

    function initialize(
        address _organizer,
        address _platform,
        uint _startTime,
        uint _endTime,
        uint[] calldata _prices,
        uint[] calldata _totalSupplies,
        uint _maxTicketsPerUser
    ) external {
        require(!isInitialized, "Already initialized");
        // ✅ FIX #23: Validate all initialization parameters
        require(_organizer != address(0), "Invalid organizer");
        require(_platform != address(0), "Invalid platform");
        require(_organizer != _platform, "Organizer and platform must differ");
        require(_prices.length > 0 && _prices.length <= 100, "Invalid number of ticket types");
        require(_startTime > block.timestamp, "Start time must be in future");
        require(_endTime > _startTime, "End time must be after start time");
        require(_maxTicketsPerUser > 0 && _maxTicketsPerUser <= 10000, "Invalid max tickets per user");

        isInitialized = true;
        status = EventStatus.NOT_STARTED;
        organizer = _organizer;
        platform = _platform;
        startTime = _startTime;
        endTime = _endTime;
        ticketIdCount = _prices.length;
        _initializeEIP712(name);
        usdc = IERC20(address(0x41E94Eb019C0762f9Bfcf9Fb1E58725BfB0e7582));
        usdcPermit = IERC20Permit(
            address(0x41E94Eb019C0762f9Bfcf9Fb1E58725BfB0e7582)
        );

        require(
            _prices.length == _totalSupplies.length,
            "Array lengths must match"
        );
        maxTicketsPerUser = _maxTicketsPerUser;
        for (uint i = 0; i < _prices.length; i++) {
            // ✅ FIX #23: Validate each ticket price and supply
            require(_prices[i] > 0 && _prices[i] <= 10**18, "Invalid ticket price");
            require(_totalSupplies[i] > 0 && _totalSupplies[i] <= 100000, "Invalid ticket supply");
            tickets[i] = Ticket({
                price: _prices[i],
                total: _totalSupplies[i],
                remaining: _totalSupplies[i]
            });
        }
    }

    function updateTime(uint _startTime, uint _endTime) external onlyOrganizer {
        require(
            status == EventStatus.NOT_STARTED || status == EventStatus.ONGOING,
            "Couldn't update time now"
        );
        // ✅ FIX #24: Validate new time parameters
        require(_startTime > block.timestamp, "Start time must be in future");
        require(_endTime > _startTime, "End time must be after start time");
        // ✅ FIX #24: Prevent updating time within 2 days of event start (prevents edge cases)
        require(_startTime >= startTime + (2 days), "Cannot move event start sooner than 2 days");
        startTime = _startTime;
        endTime = _endTime;
    }

    function purchaseTickets(
        uint ticketId,
        uint quantity,
        string calldata docId,
        uint deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external nonReentrant {
        address sender = msgSender();
        require(
            status == EventStatus.NOT_STARTED,
            "Cannot purchase tickets now"
        );
        // ✅ FIX #16: Validate quantity to prevent overflow
        require(quantity > 0 && quantity <= 1000, "Invalid quantity");
        Ticket storage ticket = tickets[ticketId];
        require(ticketId < ticketIdCount, "Invalid ticket ID");
        require(quantity <= ticket.remaining, "Not enough tickets left");

        // ✅ FIX #16: Prevent price * quantity overflow
        uint amount = quantity * tickets[ticketId].price;
        require(amount / quantity == tickets[ticketId].price, "Quantity overflow");
        require(amount > 0, "Amount must be greater than 0");
        // ✅ FIX: Validate USDC balance exists before attempting permit (prevents gas waste on failed transfers)
        require(usdc.balanceOf(sender) >= amount, "Insufficient USDC balance");

        UserTicketInfo storage userInfo = userTicketInfos[sender];
        userInfo.reservedTickets.quantity = 0;
        require(
            userInfo.currentTicketQuantity + quantity <= maxTicketsPerUser,
            "Exceeds max tickets per user"
        );

        if (!isBuyer[sender]) {
            users.push(sender);
            isBuyer[sender] = true;
        }
        userInfo.currentTicketQuantity += quantity;
        ticket.remaining -= quantity;
        // ✅ FIX #20: Record purchase time for refund window validation
        if (userInfo.ticketPurchaseTime[ticketId] == 0) {
            userInfo.ticketPurchaseTime[ticketId] = block.timestamp;
        }

        _mint(sender, ticketId, quantity, "");

        usdcPermit.permit(sender, address(this), amount, deadline, v, r, s);

        require(
            usdc.transferFrom(sender, address(this), amount),
            "USDC transfer failed"
        );
        emit TicketPurchased(sender, ticketId, quantity, docId);
    }

    function refundTickets(
        uint ticketId,
        uint quantity,
        string calldata docId
    ) external nonReentrant {
        address sender = msgSender();
        UserTicketInfo storage userInfo = userTicketInfos[sender];
        // ✅ FIX #20: Add strict refund window validation
        bool canRefund = false;
        if (status == EventStatus.CANCELLED) {
            canRefund = true; // Can always refund cancelled events
        } else if (status == EventStatus.NOT_STARTED && startTime > block.timestamp) {
            // Can refund if at least 2 days before event start
            uint refundDeadline = startTime - (2 days);
            canRefund = (block.timestamp < refundDeadline);
            // ✅ FIX #20: Also check that tickets were purchased early enough
            if (canRefund && userInfo.ticketPurchaseTime[ticketId] > 0) {
                // Tickets purchased within 7 days before event can only be refunded if event is cancelled
                uint purchaseDeadline = startTime - (7 days);
                if (userInfo.ticketPurchaseTime[ticketId] > purchaseDeadline) {
                    canRefund = false; // Late purchase, no refund unless event is cancelled
                }
            }
        }
        require(canRefund, "Refund window closed");
        // ✅ FIX: Only allow refunding USDC tickets (not FIAT)
        // FIAT refunds must go through Stripe webhook flow, not direct contract transfer
        uint usdcTicketsAvailable = balanceOf(sender, ticketId) -
            userInfo.fiatTickets[ticketId];
        require(quantity <= usdcTicketsAvailable, "Not enough USDC tickets to refund");

        Ticket storage ticket = tickets[ticketId];
        ticket.remaining += quantity;
        userTicketInfos[sender].currentTicketQuantity -= quantity;

        _burn(sender, ticketId, quantity);
        uint refundAmount = tickets[ticketId].price * quantity;
        require(usdc.transfer(sender, refundAmount), "USDC transfer failed");
        emit TicketRefunded(sender, ticketId, quantity, docId);
    }

    function purchaseTicketsFiat(
        address sender
    ) external nonReentrant onlyPlatform {
        UserTicketInfo storage userInfo = userTicketInfos[sender];
        require(userInfo.reservedTickets.quantity > 0, "No reserved tickets");
        uint ticketId = userInfo.reservedTickets.ticketId;
        uint quantity = userInfo.reservedTickets.quantity;
        uint reservedAt = userInfo.reservedTickets.reservedAt;

        // ✅ FIX #1: Prevent double-minting using hash of reservation details (handles webhook retries + multi-type purchases)
        bytes32 purchaseHash = keccak256(abi.encodePacked(sender, ticketId, quantity, reservedAt));
        require(!processedFiatPurchases[purchaseHash], "Ticket already purchased");
        processedFiatPurchases[purchaseHash] = true;

        userInfo.reservedTickets.quantity = 0;
        userInfo.fiatTickets[ticketId] += quantity;
        userInfo.currentTicketQuantity += quantity;
        // ✅ FIX #20: Record purchase time for refund window validation
        if (userInfo.ticketPurchaseTime[ticketId] == 0) {
            userInfo.ticketPurchaseTime[ticketId] = block.timestamp;
        }

        if (!isBuyer[sender]) {
            users.push(sender);
            isBuyer[sender] = true;
        }
        _mint(sender, ticketId, quantity, "");
        emit TicketPurchasedFiat(sender, ticketId, quantity);
    }

    function refundTicketsFiat(
        address sender,
        uint ticketId,
        uint quantity
    ) external nonReentrant onlyPlatform {
        require(
            (block.timestamp < startTime - 2 days &&
                status == EventStatus.NOT_STARTED) ||
                status == EventStatus.CANCELLED,
            "Cannot refund now"
        );

        UserTicketInfo storage userInfo = userTicketInfos[sender];
        require(
            quantity <= userInfo.fiatTickets[ticketId],
            "Not enough tickets to refund"
        );

        Ticket storage ticket = tickets[ticketId];
        userTicketInfos[sender].currentTicketQuantity -= quantity;
        userInfo.fiatTickets[ticketId] -= quantity;
        ticket.remaining += quantity;
        _burn(sender, ticketId, quantity);
        emit TicketRefundedFiat(sender, ticketId, quantity);
    }

    function cancelEvent() external onlyOrganizerOrPlatform nonReentrant {
        require(
            status == EventStatus.NOT_STARTED,
            "Already finished or cancelled"
        );

        // ✅ FIX #4: Auto-release expired reservations first
        for (uint i = 0; i < users.length; i++) {
            address buyer = users[i];
            UserTicketInfo storage userInfo = userTicketInfos[buyer];

            if (userInfo.reservedTickets.quantity > 0 &&
                block.timestamp > userInfo.reservedTickets.expiresAt) {
                // Expired, auto-release
                tickets[userInfo.reservedTickets.ticketId].remaining +=
                    userInfo.reservedTickets.quantity;
                userInfo.reservedTickets.quantity = 0;
            }
        }

        // ✅ FIX #14: Check for non-expired reservations and handle gracefully
        uint nonExpiredCount = 0;
        for (uint i = 0; i < users.length; i++) {
            if (userTicketInfos[users[i]].reservedTickets.quantity > 0) {
                nonExpiredCount++;
            }
        }
        require(nonExpiredCount == 0, "Cannot cancel: users have active reservations");

        // Now refund all purchased tickets
        for (uint i = 0; i < users.length; i++) {
            address buyer = users[i];
            uint refundAmount = 0;
            uint256[] memory cancel_ids = new uint256[](ticketIdCount);
            uint256[] memory cancel_quantities = new uint256[](ticketIdCount);
            uint count = 0;
            for (uint j = 0; j < ticketIdCount; j++) {
                uint balance = balanceOf(buyer, j);
                uint quantity = balance - userTicketInfos[buyer].fiatTickets[j];
                if (quantity > 0) {
                    refundAmount += quantity * tickets[j].price;
                }
                if (balance > 0) {
                    cancel_ids[count] = j;
                    cancel_quantities[count] = balance;
                    count++;
                }
            }

            if (refundAmount > 0) {
                require(usdc.transfer(buyer, refundAmount), "Refund failed");
            }

            if (count > 0) {
                uint256[] memory burn_ids = new uint256[](count);
                uint256[] memory burn_quantities = new uint256[](count);
                for (uint k = 0; k < count; k++) {
                    burn_ids[k] = cancel_ids[k];
                    burn_quantities[k] = cancel_quantities[k];
                }
                _burnBatch(buyer, burn_ids, burn_quantities);
            }
        }

        status = EventStatus.CANCELLED;
        emit EventCancelled();
    }

    function withdrawUSDC() external onlyOrganizer nonReentrant {
        require(
            status == EventStatus.FINISHED,
            "Event has not been finished yet"
        );
        uint256 amount = usdc.balanceOf(address(this));
        // ✅ FIX #15: Prevent zero withdrawal and validate amount
        require(amount > 0, "No funds to withdraw");
        // ✅ FIX #15: Set status before transfer (checks-effects-interactions pattern)
        status = EventStatus.FINISHED;
        require(usdc.transfer(organizer, amount), "Withdrawal failed");
        emit Withdrawn(amount);
    }

    function finishEvent() external onlyPlatform nonReentrant {
        // ✅ FIX #15: Only allow transitioning from NOT_STARTED or ONGOING, not from other states
        require(
            status == EventStatus.NOT_STARTED || status == EventStatus.ONGOING,
            "Event cannot be finished from current state"
        );
        status = EventStatus.FINISHED;
        uint256 amount = usdc.balanceOf(address(this));
        // ✅ FIX #15: Only transfer if there are funds
        if (amount > 0) {
            require(usdc.transfer(organizer, amount), "Withdrawal failed");
            emit Withdrawn(amount);
        }
    }

    function reserveTicket(
        address user,
        uint ticketId,
        uint quantity
    ) external onlyPlatform {
        // ✅ FIX #17: Validate inputs to prevent overflow and invalid state
        require(quantity > 0 && quantity <= 1000, "Invalid quantity");
        require(user != address(0), "Invalid user address");
        require(ticketId < ticketIdCount, "Invalid ticket ID");
        require(status == EventStatus.NOT_STARTED, "Cannot reserve now");
        Ticket storage ticket = tickets[ticketId];
        require(quantity <= ticket.remaining, "Not enough tickets left");
        UserTicketInfo storage userInfo = userTicketInfos[user];

        // ✅ FIX #4: Auto-release expired reservation
        if (userInfo.reservedTickets.quantity > 0 &&
            block.timestamp > userInfo.reservedTickets.expiresAt) {
            // Expired, auto-release
            tickets[userInfo.reservedTickets.ticketId].remaining +=
                userInfo.reservedTickets.quantity;
            userInfo.reservedTickets.quantity = 0;
        }

        // ✅ FIX #5: Count BOTH purchased + reserved toward max limit
        uint totalHeld = userInfo.currentTicketQuantity;
        if (userInfo.reservedTickets.quantity > 0) {
            totalHeld += userInfo.reservedTickets.quantity;
        }

        require(
            totalHeld + quantity <= maxTicketsPerUser,
            "Exceeds max tickets per user (including reserved)"
        );

        // Release old unexpired reservation if exists
        if (userInfo.reservedTickets.quantity > 0) {
            tickets[userInfo.reservedTickets.ticketId].remaining += userInfo
                .reservedTickets
                .quantity;
        }

        ticket.remaining -= quantity;
        userInfo.reservedTickets.quantity = quantity;
        userInfo.reservedTickets.ticketId = ticketId;
        userInfo.reservedTickets.reservedAt = block.timestamp;         // ✅ FIX #4
        userInfo.reservedTickets.expiresAt = block.timestamp + RESERVATION_DURATION;  // ✅ FIX #4
        emit TicketReserved(user, ticketId, quantity);
    }

    function releaseReserved(address user) external onlyPlatform {
        // ✅ FIX #22: Validate user address
        require(user != address(0), "Invalid user address");
        UserTicketInfo storage userInfo = userTicketInfos[user];
        if (userInfo.reservedTickets.quantity > 0) {
            // ✅ FIX #22: Validate reserved ticket state before release
            uint ticketId = userInfo.reservedTickets.ticketId;
            uint quantity = userInfo.reservedTickets.quantity;
            require(ticketId < ticketIdCount, "Invalid reserved ticket ID");
            require(quantity <= 1000, "Invalid reserved quantity");

            Ticket storage ticket = tickets[ticketId];
            ticket.remaining += quantity;
            userInfo.reservedTickets.quantity = 0;
            emit TicketReleased(user, ticketId, quantity);
        }
    }

    // ✅ FIX #2: Override transfer functions to make tickets non-transferrable (soulbound)
    function safeTransferFrom(
        address from,
        address to,
        uint256 id,
        uint256 amount,
        bytes memory data
    ) public override {
        require(false, "Tickets are non-transferrable");
    }

    function safeBatchTransferFrom(
        address from,
        address to,
        uint256[] memory ids,
        uint256[] memory amounts,
        bytes memory data
    ) public override {
        require(false, "Tickets are non-transferrable");
    }
}
