// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./PropertyRegistry.sol";

/// @title Transaction
/// @notice Per-deal escrow contract. Property metadata lives in PropertyRegistry;
///         this contract only handles the state machine and ETH escrow.
///         Deploy flow:
///           1. Seller calls PropertyRegistry.registerProperty(...)  → propertyId
///           2. Deploy Transaction(registryAddr, propertyId, realtorFee, realtor, buyer, depositPercent)
///           3. Registry owner calls PropertyRegistry.authorizeTransaction(propertyId, txAddr)
///           4. Seller → sellerSignContract()
///           5. Buyer  → buyerSignContractAndPayDeposit()  [starts REALTOR_REVIEW_WINDOW]
///           6. Realtor→ realtorReviewedClosingConditions(true/false)  [starts FINALIZE_WINDOW on accept]
///           7. Buyer  → buyerFinalizeTransaction()
///
///         Escape hatches:
///           - Realtor rejects (step 6)             → state = Rejected, deposit returned to buyer
///           - Buyer withdraws (step 7)              → withdrawOrExpire() before deadline
///           - Realtor stale after deposit (step 5)  → buyerReclaimIfRealtorStale() after REALTOR_REVIEW_WINDOW
///           - Finalize window expires (step 7)      → withdrawOrExpire() callable by buyer or seller
///           - Seller cancels before buyer signs     → sellerCancelBeforeBuyerSigns()
contract Transaction {

    // ─── Timing Constants ─────────────────────────────────────────────────────
    // NOTE: ARCH-BC-003 tracks governance of these values for production.
    uint constant SELLER_SIGN_WINDOW    = 7 days;  // seller must sign within this period after contract deploy
    uint constant REALTOR_REVIEW_WINDOW = 7 days;  // realtor must review within this period after deposit
    uint constant FINALIZE_WINDOW       = 7 days;  // buyer must finalize within this period after realtor approval

    // ─── State Machine ────────────────────────────────────────────────────────

    enum ContractState {
        WaitingSellerSignature,
        WaitingBuyerSignature,
        WaitingRealtorReview,
        WaitingFinalization,
        Finalized,
        Rejected
    }
    ContractState public contractState = ContractState.WaitingSellerSignature;

    // ─── Roles ────────────────────────────────────────────────────────────────

    address payable public realtor;
    address payable public seller;
    address payable public buyer;

    // ─── Registry Reference ───────────────────────────────────────────────────

    PropertyRegistry public registry;
    uint256          public propertyId;

    // ─── Deal Terms (read from registry at deploy time) ───────────────────────

    uint public realtorFee;
    uint public price;
    uint public depositPercent;  // earnest money as a percentage of price (1–100)

    // ─── Runtime State ────────────────────────────────────────────────────────

    uint public deposit;
    uint public sellerSignDeadline;     // set in constructor; any address can abort after this passes
    uint public realtorReviewDeadline;  // set when buyer pays deposit
    uint public finalizeDeadline;       // set when realtor approves

    /// @notice Pull-payment ledger.  Replaces direct transfer() calls to support
    ///         smart-contract recipients (multisigs, etc.) that require > 2300 gas.
    ///         Call withdraw() to claim your balance after a deal outcome.
    mapping(address => uint256) public pendingWithdrawals;

    // ─── Events ───────────────────────────────────────────────────────────────

    event SellerSigned(uint256 indexed propertyId);
    event BuyerDepositPaid(uint256 indexed propertyId, address indexed buyer, uint256 depositAmount);
    event ClosingConditionsReviewed(uint256 indexed propertyId, bool accepted);
    event TransactionFinalized(uint256 indexed propertyId, address indexed buyer, uint256 price);
    event TransactionRejected(uint256 indexed propertyId, string reason);
    /// @notice Emitted when ETH is credited to a recipient's pendingWithdrawals ledger.
    ///         Funds are QUEUED — the recipient must call withdraw() to claim them.
    event DepositCredited(uint256 indexed propertyId, address indexed recipient, uint256 amount);
    /// @notice Emitted when a rejected deal's deposit is distributed as liquidated damages.
    event DepositDistributed(uint256 indexed propertyId, uint256 toSeller, uint256 toRealtor);
    /// @notice Emitted when a party claims their pending ETH balance via withdraw().
    event Withdrawn(address indexed recipient, uint256 amount);
    /// @notice Emitted when the registry's notifyRejected call fails so the dirty
    ///         authorization state is visible on-chain rather than silently swallowed.
    ///         The registry owner must call revokeAuthorization to unblock the property.
    event RegistryNotifyFailed(uint256 indexed propertyId, bytes reason);

    // ─── Constructor ──────────────────────────────────────────────────────────

    /// @param _registry        Address of the deployed PropertyRegistry contract (non-zero)
    /// @param _propertyId      On-chain ID returned by PropertyRegistry.registerProperty
    /// @param _realtorFee      Realtor fee in wei (must be > 0 and < property price)
    /// @param _realtor         Realtor wallet address (non-zero)
    /// @param _buyer           Buyer wallet address (non-zero)
    /// @param _depositPercent  Earnest money as a percentage of price (1–100)
    /// @dev   `price` is snapshotted from the registry at deploy time and is immutable for
    ///        the life of this contract. Subsequent calls to PropertyRegistry.updatePrice do
    ///        not affect the deal terms locked here — escrow terms are fixed at deployment.
    constructor(
        address _registry,
        uint256 _propertyId,
        uint    _realtorFee,
        address payable _realtor,
        address payable _buyer,
        uint    _depositPercent
    ) {
        require(_registry    != address(0), "Transaction: zero registry address");
        require(_realtor     != address(0), "Transaction: zero realtor address");
        require(_buyer       != address(0), "Transaction: zero buyer address");
        require(_realtorFee  > 0,           "Transaction: zero realtor fee");
        require(_depositPercent >= 1 && _depositPercent <= 100, "Transaction: depositPercent out of range");

        PropertyRegistry reg = PropertyRegistry(_registry);
        PropertyRegistry.Property memory prop = reg.getProperty(_propertyId);

        require(prop.isActive,               "Transaction: property not active in registry");
        require(prop.priceWei > _realtorFee, "Transaction: realtorFee must be less than price");

        registry       = reg;
        propertyId     = _propertyId;
        realtor        = _realtor;
        seller         = prop.seller;
        buyer          = _buyer;
        price          = prop.priceWei;
        realtorFee     = _realtorFee;
        depositPercent = _depositPercent;

        require(seller != realtor, "Transaction: seller cannot be realtor");
        require(buyer  != realtor, "Transaction: buyer cannot be realtor");
        require(seller != buyer,   "Transaction: seller cannot be buyer");

        sellerSignDeadline = block.timestamp + SELLER_SIGN_WINDOW;
    }

    // ─── State Machine Functions ──────────────────────────────────────────────

    function sellerSignContract() external {
        require(msg.sender == seller,                                  "Only seller can sign contract");
        require(contractState == ContractState.WaitingSellerSignature, "Wrong contract state");

        contractState = ContractState.WaitingBuyerSignature;
        emit SellerSigned(propertyId);
    }

    /// @notice Anyone may abort the deal if the seller has not signed within SELLER_SIGN_WINDOW.
    ///         No ETH is at risk at this stage. Clearing registry authorization unblocks the
    ///         property for re-listing without requiring a manual revokeAuthorization admin call.
    function buyerAbortIfSellerStale() external {
        require(contractState == ContractState.WaitingSellerSignature, "Wrong contract state");
        require(block.timestamp > sellerSignDeadline,                  "Seller sign window still open");

        contractState = ContractState.Rejected;
        _notifyRegistryRejected();
        emit TransactionRejected(propertyId, "Seller failed to sign within deadline");
    }

    /// @notice Seller aborts the deal before they have signed it.
    ///         Operates in WaitingSellerSignature and clears registry authorization
    ///         so the property can be re-listed without a manual revokeAuthorization call.
    function sellerAbortIfUnsigned() external {
        require(msg.sender == seller,                                  "Only seller can abort");
        require(contractState == ContractState.WaitingSellerSignature, "Wrong contract state");

        contractState = ContractState.Rejected;
        _notifyRegistryRejected();
        emit TransactionRejected(propertyId, "Seller aborted before signing");
    }

    /// @notice Seller cancels the deal if the buyer has not yet signed.
    function sellerCancelBeforeBuyerSigns() external {
        require(msg.sender == seller,                                 "Only seller can cancel");
        require(contractState == ContractState.WaitingBuyerSignature, "Wrong contract state");

        contractState = ContractState.Rejected;
        _notifyRegistryRejected();
        emit TransactionRejected(propertyId, "Seller cancelled before buyer signed");
    }

    /// @notice Buyer signs the contract and pays earnest money.
    /// @dev    Deposit may range from depositPercent% up to 100% of price.
    ///         Any amount above the minimum is locked until deal completion and
    ///         is NOT refunded at sign time.  On finalization, any excess above
    ///         `price` is credited to pendingWithdrawals; call withdraw() to claim.
    function buyerSignContractAndPayDeposit() external payable {
        require(msg.sender == buyer,                                  "Only buyer can sign contract");
        require(contractState == ContractState.WaitingBuyerSignature, "Wrong contract state");

        uint256 minDeposit = price * depositPercent / 100;
        require(minDeposit > 0, "Transaction: deposit rounds to zero — increase price or depositPercent");
        require(
            msg.value >= minDeposit && msg.value <= price,
            "Buyer deposit must be between depositPercent% and 100% of price"
        );

        contractState         = ContractState.WaitingRealtorReview;
        deposit               = msg.value;
        realtorReviewDeadline = block.timestamp + REALTOR_REVIEW_WINDOW;
        emit BuyerDepositPaid(propertyId, buyer, msg.value);
    }

    /// @notice Buyer reclaims deposit if realtor fails to review within REALTOR_REVIEW_WINDOW.
    function buyerReclaimIfRealtorStale() external {
        require(msg.sender == buyer,                                  "Only buyer can reclaim");
        require(contractState == ContractState.WaitingRealtorReview, "Wrong contract state");
        require(block.timestamp > realtorReviewDeadline,             "Realtor review window still open");

        contractState = ContractState.Rejected;
        uint256 amount = deposit;
        deposit = 0;
        pendingWithdrawals[buyer] += amount;
        _notifyRegistryRejected();
        emit TransactionRejected(propertyId, "Realtor review deadline passed");
        emit DepositCredited(propertyId, buyer, amount);
    }

    function realtorReviewedClosingConditions(bool accepted) external {
        require(msg.sender == realtor,                               "Only realtor can review closing conditions");
        require(contractState == ContractState.WaitingRealtorReview, "Wrong contract state");

        emit ClosingConditionsReviewed(propertyId, accepted);

        if (accepted) {
            contractState    = ContractState.WaitingFinalization;
            finalizeDeadline = block.timestamp + FINALIZE_WINDOW;
        } else {
            contractState = ContractState.Rejected;
            uint256 amount = deposit;
            deposit = 0;
            pendingWithdrawals[buyer] += amount;
            _notifyRegistryRejected();
            emit TransactionRejected(propertyId, "Realtor rejected closing conditions");
            emit DepositCredited(propertyId, buyer, amount);
        }
    }

    function buyerFinalizeTransaction() external payable {
        require(msg.sender == buyer,                                "Only buyer can finalize transaction");
        require(contractState == ContractState.WaitingFinalization, "Wrong contract state");
        require(block.timestamp <= finalizeDeadline,               "Finalize window has expired");
        require(msg.value + deposit >= price,                      "Buyer needs to pay the remaining balance");

        contractState = ContractState.Finalized;

        // Settle all storage (CEI) before any external calls.
        uint256 totalPaid = msg.value + deposit;
        deposit = 0;
        uint256 excess = totalPaid - price;

        // Credit all parties before any external call (strict CEI).
        pendingWithdrawals[seller]  += price - realtorFee;
        pendingWithdrawals[realtor] += realtorFee;
        if (excess > 0) {
            pendingWithdrawals[buyer] += excess;
        }

        // External call last — all storage effects already applied.
        registry.markSold(propertyId, buyer);

        emit TransactionFinalized(propertyId, buyer, price);
    }

    /// @notice Buyer voluntarily exits before the finalize deadline, or buyer/seller
    ///         triggers forced expiry after the deadline passes.
    ///         The deposit (minus realtor fee) goes to the seller as liquidated damages.
    /// @dev    Renamed from anyWithdrawFromTransaction; restricted to deal participants only.
    function withdrawOrExpire() external {
        bool beforeDeadline = block.timestamp <= finalizeDeadline;
        if (beforeDeadline) {
            require(msg.sender == buyer, "Only buyer can withdraw before deadline");
        } else {
            require(
                msg.sender == buyer || msg.sender == seller,
                "Only buyer or seller can trigger expiry after deadline"
            );
        }
        require(contractState == ContractState.WaitingFinalization, "Wrong contract state");
        require(deposit >= realtorFee,                              "Deposit insufficient to cover realtor fee");

        contractState = ContractState.Rejected;
        uint256 toSeller  = deposit - realtorFee;
        uint256 toRealtor = realtorFee;
        deposit = 0;
        pendingWithdrawals[seller]  += toSeller;
        pendingWithdrawals[realtor] += toRealtor;
        _notifyRegistryRejected();
        emit TransactionRejected(
            propertyId,
            beforeDeadline ? "Buyer withdrew" : "Finalize deadline expired"
        );
        emit DepositDistributed(propertyId, toSeller, toRealtor);
    }

    /// @notice Claim any ETH credited to your address from a deal outcome.
    ///         Uses the pull-payment pattern — direct transfer() calls were removed
    ///         to support smart-contract wallets (multisigs) that require > 2300 gas.
    function withdraw() external {
        uint256 amount = pendingWithdrawals[msg.sender];
        require(amount > 0, "Transaction: nothing to withdraw");
        pendingWithdrawals[msg.sender] = 0;
        emit Withdrawn(msg.sender, amount);        // emit before external call (standard practice)
        (bool ok,) = payable(msg.sender).call{value: amount}("");
        require(ok, "Transaction: ETH transfer failed");
    }

    /// @dev Clears registry authorization for this deal on any rejection path so the
    ///      property can be re-listed without requiring a manual revokeAuthorization
    ///      call from the registry owner.
    ///      Emits RegistryNotifyFailed if the call reverts so dirty state is visible
    ///      on-chain rather than silently swallowed.
    function _notifyRegistryRejected() internal {
        // Finding #5: skip the call (and avoid a false-positive RegistryNotifyFailed event)
        // if the registry owner already cleared the authorization via revokeAuthorization.
        if (registry.authorizedTransactions(address(this)) != propertyId) return;
        try registry.notifyRejected(propertyId) {}
        catch (bytes memory reason) {
            emit RegistryNotifyFailed(propertyId, reason);
        }
    }

    /// @notice Reject accidental direct ETH transfers.
    receive() external payable {
        revert("Transaction: use payable state-machine functions");
    }
}