// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @dev Minimal interface used to validate a Transaction contract at authorization time.
interface ITransaction {
    /// @notice Returns the on-chain property ID this contract was deployed for.
    function propertyId() external view returns (uint256);
    /// @notice Returns the current state (0 = WaitingSellerSignature = fresh and unused).
    function contractState() external view returns (uint8);
}

/// @title PropertyRegistry
/// @notice Persistent on-chain registry of property listings.
///         Deployed once; every Transaction contract references a propertyId
///         stored here instead of embedding raw strings at deploy-time.
contract PropertyRegistry {

    // ─── Ownership ────────────────────────────────────────────────────────────

    address public owner;
    bool    public paused;

    modifier onlyOwner() {
        require(msg.sender == owner, "PropertyRegistry: not owner");
        _;
    }

    modifier whenNotPaused() {
        require(!paused, "PropertyRegistry: paused");
        _;
    }

    constructor() {
        owner = msg.sender;
    }

    // ─── Data ─────────────────────────────────────────────────────────────────

    struct Property {
        bytes32 offchainId;     // MongoDB _id encoded as bytes32
        string  streetAddress;
        string  city;
        string  zip;
        uint256 priceWei;
        address payable seller;
        bool    isActive;
    }

    uint256 public propertyCount;
    mapping(uint256 => Property) public properties;

    /// @notice Reverse lookup: offchainId → on-chain propertyId (0 = not registered).
    mapping(bytes32 => uint256) public offchainIdToPropertyId;

    /// @notice Maps each authorized Transaction address to the specific propertyId
    ///         it may mark sold.  A value of 0 means not authorized.
    mapping(address => uint256) public authorizedTransactions;

    /// @notice Reverse mapping: propertyId → the one active authorized Transaction contract.
    ///         address(0) = no active deal.  Prevents double-authorization (#2), prevents
    ///         txContract binding overwrite (#3), and blocks cancelListing while a buyer's
    ///         deposit is held in escrow (#1).  Cleared on markSold and revokeAuthorization (#5).
    mapping(uint256 => address) public activeTransactionForProperty;

    // ─── Events ───────────────────────────────────────────────────────────────

    event PropertyRegistered(uint256 indexed propertyId, address indexed seller, bytes32 indexed offchainId);
    event PropertyPriceUpdated(uint256 indexed propertyId, uint256 newPrice);
    event PropertySold(uint256 indexed propertyId, address indexed buyer);
    event PropertyCancelled(uint256 indexed propertyId, bytes32 indexed offchainId);
    event TransactionAuthorized(uint256 indexed propertyId, address indexed txContract);
    event TransactionRevoked(uint256 indexed propertyId, address indexed txContract);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event PauseToggled(bool paused);
    /// @notice Emitted when an authorized Transaction reports a deal rejection,
    ///         clearing authorization so the property can be re-listed.
    event DealFailed(uint256 indexed propertyId, address indexed txContract);

    // ─── Ownership Functions ──────────────────────────────────────────────────

    /// @notice Transfer contract ownership to a new address.
    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "PropertyRegistry: zero address");
        require(newOwner != owner,      "PropertyRegistry: already owner");
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    /// @notice Pause or unpause registry mutations (emergency stop).
    function setPaused(bool _paused) external onlyOwner {
        require(_paused != paused, "PropertyRegistry: already in requested state");
        paused = _paused;
        emit PauseToggled(_paused);
    }

    // ─── Registry Functions ───────────────────────────────────────────────────

    /// @notice Register a new property listing.
    /// @param _offchainId  MongoDB _id encoded as bytes32; must be unique across all listings.
    /// @param _address     Street address string (non-empty)
    /// @param _city        City string (non-empty)
    /// @param _zip         ZIP code string (non-empty)
    /// @param _priceWei    Asking price in wei (> 0)
    /// @return propertyId  The newly assigned on-chain property ID
    function registerProperty(
        bytes32 _offchainId,
        string calldata _address,
        string calldata _city,
        string calldata _zip,
        uint256 _priceWei
    ) external whenNotPaused returns (uint256 propertyId) {
        require(_priceWei > 0,                                    "PropertyRegistry: price must be > 0");
        require(_offchainId != bytes32(0),                         "PropertyRegistry: zero offchainId");
        require(bytes(_address).length > 0,                       "PropertyRegistry: empty address");
        require(bytes(_city).length > 0,                          "PropertyRegistry: empty city");
        require(bytes(_zip).length > 0,                           "PropertyRegistry: empty zip");
        require(offchainIdToPropertyId[_offchainId] == 0,         "PropertyRegistry: offchainId already registered");

        propertyId = ++propertyCount;
        properties[propertyId] = Property({
            offchainId:    _offchainId,
            streetAddress: _address,
            city:          _city,
            zip:           _zip,
            priceWei:      _priceWei,
            seller:        payable(msg.sender),
            isActive:      true
        });
        offchainIdToPropertyId[_offchainId] = propertyId;
        emit PropertyRegistered(propertyId, msg.sender, _offchainId);
    }

    /// @notice Seller updates the asking price for their active listing.
    function updatePrice(uint256 propertyId, uint256 newPrice) external {
        require(properties[propertyId].seller == msg.sender, "PropertyRegistry: not seller");
        require(properties[propertyId].isActive,             "PropertyRegistry: property not active");
        require(newPrice > 0,                                "PropertyRegistry: price must be > 0");
        require(activeTransactionForProperty[propertyId] == address(0),
                                                             "PropertyRegistry: deal in progress");
        properties[propertyId].priceWei = newPrice;
        emit PropertyPriceUpdated(propertyId, newPrice);
    }

    /// @notice Seller de-lists an active property without a buyer.
    function cancelListing(uint256 propertyId) external {
        require(properties[propertyId].seller == msg.sender,         "PropertyRegistry: not seller");
        require(properties[propertyId].isActive,                     "PropertyRegistry: property not active");
        require(activeTransactionForProperty[propertyId] == address(0),
                                                                     "PropertyRegistry: active transaction — cancel not permitted");
        bytes32 oid = properties[propertyId].offchainId;
        delete offchainIdToPropertyId[oid];
        properties[propertyId].offchainId = bytes32(0);  // mirror markSold; prevents stale data via getProperty
        properties[propertyId].isActive = false;
        emit PropertyCancelled(propertyId, oid);
    }

    /// @notice Return a full property struct (used by Transaction.sol constructor).
    ///         Reverts for propertyId 0 or any ID beyond the current count.
    function getProperty(uint256 propertyId) external view returns (Property memory) {
        require(propertyId > 0 && propertyId <= propertyCount, "PropertyRegistry: invalid propertyId");
        return properties[propertyId];
    }

    // ─── Authorization ────────────────────────────────────────────────────────

    /// @notice Registry owner grants a deployed Transaction contract the right
    ///         to mark a specific property as sold when finalized.
    ///         Each Transaction address is authorized for exactly one propertyId.
    function authorizeTransaction(uint256 propertyId, address txContract) external onlyOwner whenNotPaused {
        require(txContract != address(0),                        "PropertyRegistry: zero address");
        // Finding #1: reject EOA addresses — only deployed contracts hold escrow state.
        require(txContract.code.length > 0,                      "PropertyRegistry: not a contract");
        require(properties[propertyId].isActive,                 "PropertyRegistry: property not active");
        require(authorizedTransactions[txContract] == 0,         "PropertyRegistry: txContract already authorized");
        require(activeTransactionForProperty[propertyId] == address(0),
                                                                 "PropertyRegistry: property already has active transaction");
        // Finding #2: ensure the contract was deployed for this exact propertyId.
        require(ITransaction(txContract).propertyId() == propertyId,
                                                                 "PropertyRegistry: contract propertyId mismatch");
        // Finding #6: reject re-authorization of a contract that has already run (state != WaitingSellerSignature).
        require(ITransaction(txContract).contractState() == 0,   "PropertyRegistry: contract already used");
        authorizedTransactions[txContract] = propertyId;
        activeTransactionForProperty[propertyId] = txContract;
        emit TransactionAuthorized(propertyId, txContract);
    }

    /// @notice Registry owner revokes a previously authorized Transaction contract.
    function revokeAuthorization(address txContract) external onlyOwner {
        uint256 propertyId = authorizedTransactions[txContract];
        require(propertyId != 0, "PropertyRegistry: not authorized");
        delete authorizedTransactions[txContract];
        delete activeTransactionForProperty[propertyId];
        emit TransactionRevoked(propertyId, txContract);
    }

    /// @notice Called by an authorized Transaction contract upon finalization.
    ///         The caller must be authorized specifically for the propertyId it passes.
    function markSold(uint256 propertyId, address buyer) external {
        require(
            authorizedTransactions[msg.sender] == propertyId,
            "PropertyRegistry: caller not authorized for this property"
        );
        require(properties[propertyId].isActive, "PropertyRegistry: property not active");
        bytes32 oid = properties[propertyId].offchainId;
        properties[propertyId].isActive   = false;
        properties[propertyId].seller     = payable(buyer);
        properties[propertyId].offchainId = bytes32(0);
        delete offchainIdToPropertyId[oid];
        delete authorizedTransactions[msg.sender];
        delete activeTransactionForProperty[propertyId];
        emit PropertySold(propertyId, buyer);
    }

    /// @notice Called by an authorized Transaction contract when a deal ends in
    ///         rejection (buyer withdrew, realtor rejected, deadline expired, etc.).
    ///         Clears both authorization mappings without deactivating the listing,
    ///         allowing the seller to re-list without a manual revokeAuthorization call.
    function notifyRejected(uint256 propertyId) external {
        require(
            authorizedTransactions[msg.sender] == propertyId,
            "PropertyRegistry: caller not authorized for this property"
        );
        delete authorizedTransactions[msg.sender];
        delete activeTransactionForProperty[propertyId];
        emit DealFailed(propertyId, msg.sender);
    }
}
