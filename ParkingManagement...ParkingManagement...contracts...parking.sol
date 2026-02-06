// SPDX-License-Identifier: MIT
pragma solidity ^0.8.31;

contract Parking {

    // Address of the contract owner (administrator)
    address public owner;

    // Mapping to store approved parking operators
    mapping(address => bool) public operators;

    // Modifier to restrict access to the contract owner
    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner");
        _;
    }

    // Modifier to restrict access to approved operators
    modifier onlyOperator() {
        require(operators[msg.sender], "Only operator");
        _;
    }

    // Constructor sets the deployer as the owner
    constructor() {
        owner = msg.sender;
    }

    // Allows the owner to add a new parking operator
    function addOperator(address _operator) external onlyOwner {
        operators[_operator] = true;
    }

    /*
        Structure representing a parking slot.
        - occupied: whether the slot is currently in use
        - driver: address of the driver using the slot
        - checkInTime: timestamp when the driver checked in
    */
    struct ParkingSlot {
        bool occupied;
        address driver;
        uint256 checkInTime;
    }

    /*
        Structure used to store parking history of a driver.
        - slotId: ID of the parking slot used
        - checkIn: check-in timestamp
        - checkOut: check-out timestamp
        - amountPaid: parking fee paid
    */
    struct ParkingRecord {
        uint256 slotId;
        uint256 checkIn;
        uint256 checkOut;
        uint256 amountPaid;
    }

    // Total number of parking slots available
    uint256 public slotCount;

    // Price per minute of parking 
    uint256 public pricePerMinute = 1 wei;

    // Mapping of slot ID to ParkingSlot details
    mapping(uint256 => ParkingSlot) public slots;

    // Mapping of driver address to their parking history
    mapping(address => ParkingRecord[]) private history;

    // Allows an operator to add a new parking slot
    function addParkingSlot() external onlyOperator {
        slots[slotCount] = ParkingSlot(false, address(0), 0);
        slotCount++;
    }

    // Allows a driver to check into an available parking slot
    function checkIn(uint256 slotId) external {
        require(slotId < slotCount, "Invalid slot");

        ParkingSlot storage slot = slots[slotId];
        require(!slot.occupied, "Slot occupied");

        slot.occupied = true;
        slot.driver = msg.sender;
        slot.checkInTime = block.timestamp;
    }

    /**
        Allows a driver to check out from a parking slot.
        The parking fee is calculated based on time spent.
        Payment must be equal to or greater than the fee.
    */
    function checkOut(uint256 slotId) external payable {
        require(slotId < slotCount, "Invalid slot");

        ParkingSlot storage slot = slots[slotId];
        require(slot.occupied, "Slot free");
        require(slot.driver == msg.sender, "Not your slot");

        uint256 duration = block.timestamp - slot.checkInTime;

        // Convert seconds to minutes and round up
        uint256 minutesUsed = (duration / 60) + 1;

        uint256 fee = minutesUsed * pricePerMinute;
        require(msg.value >= fee, "Insufficient payment");

        // Save parking record in driver's history
        history[msg.sender].push(
            ParkingRecord(
                slotId,
                slot.checkInTime,
                block.timestamp,
                fee
            )
        );

        // Reset the parking slot
        slot.occupied = false;
        slot.driver = address(0);
        slot.checkInTime = 0;
    }

    // Returns the parking history of a specific driver
    function getHistory(address driver)
        external
        view
        returns (ParkingRecord[] memory)
    {
        return history[driver];
    }

    // Returns the total balance held by the contract
    function contractBalance() external view returns (uint256) {
        return address(this).balance;
    }

    // Allows the owner to withdraw all funds from the contract
    function withdraw(address payable to) external onlyOwner {
        to.transfer(address(this).balance);
    }

    // Allows the contract to receive Ether directly
    receive() external payable {}
}
