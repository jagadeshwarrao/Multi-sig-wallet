// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/*
  Production-style multisig wallet.
  - Owners set in constructor.
  - required confirmations threshold.
  - Submit / confirm / revoke / execute flows.
  - Owner management (add/remove/replace) can only be done by the wallet itself
    (i.e., via an executed multisig transaction) to ensure governance happens
    through the same approval rules.
  - Uses OpenZeppelin ReentrancyGuard for safety.
  - Supports arbitrary calldata (so it can manage tokens, call other contracts).
*/

import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

contract MultiSigWallet is ReentrancyGuard {
    using SafeERC20 for IERC20;

    /* ========== EVENTS ========== */
    event Deposit(address indexed sender, uint256 amount, uint256 balance);
    event SubmitTransaction(address indexed owner, uint256 indexed txId, address indexed to, uint256 value, bytes data);
    event ConfirmTransaction(address indexed owner, uint256 indexed txId);
    event RevokeConfirmation(address indexed owner, uint256 indexed txId);
    event ExecuteTransaction(address indexed owner, uint256 indexed txId);
    event OwnerAdded(address indexed owner);
    event OwnerRemoved(address indexed owner);
    event RequirementChanged(uint256 required);

    /* ========== STATE ========== */
    address[] public owners;
    mapping(address => bool) public isOwner;
    uint256 public required; // confirmations required

    struct Transaction {
        address to;
        uint256 value;
        bytes data;
        bool executed;
        uint256 numConfirmations;
        uint256 submitTime;
    }

    // txId => owner => bool
    mapping(uint256 => mapping(address => bool)) public confirmations;
    Transaction[] public transactions;

    /* ========== MODIFIERS ========== */
    modifier onlyOwner() {
        require(isOwner[msg.sender], "not owner");
        _;
    }

    modifier txExists(uint256 _txId) {
        require(_txId < transactions.length, "tx not exist");
        _;
    }

    modifier notExecuted(uint256 _txId) {
        require(!transactions[_txId].executed, "tx already executed");
        _;
    }

    modifier notConfirmed(uint256 _txId) {
        require(!confirmations[_txId][msg.sender], "tx already confirmed");
        _;
    }

    /* ========== CONSTRUCTOR ========== */
    constructor(address[] memory _owners, uint256 _required) {
        require(_owners.length > 0, "owners required");
        require(_required > 0 && _required <= _owners.length, "invalid required number");

        for (uint i = 0; i < _owners.length; i++) {
            address owner = _owners[i];
            require(owner != address(0), "zero owner");
            require(!isOwner[owner], "owner not unique");

            isOwner[owner] = true;
            owners.push(owner);
        }

        required = _required;
    }

    /* ========== RECEIVE / FALLBACK ========== */
    receive() external payable {
        emit Deposit(msg.sender, msg.value, address(this).balance);
    }

    /* ========== OWNER ACTIONS ========== */

    // submit a transaction for approval
    function submitTransaction(address _to, uint256 _value, bytes calldata _data) external onlyOwner returns (uint256) {
        uint256 txId = transactions.length;

        transactions.push(Transaction({
            to: _to,
            value: _value,
            data: _data,
            executed: false,
            numConfirmations: 0,
            submitTime: block.timestamp
        }));

        emit SubmitTransaction(msg.sender, txId, _to, _value, _data);
        return txId;
    }

    // confirm a pending tx
    function confirmTransaction(uint256 _txId) external onlyOwner txExists(_txId) notExecuted(_txId) notConfirmed(_txId) {
        confirmations[_txId][msg.sender] = true;
        transactions[_txId].numConfirmations += 1;

        emit ConfirmTransaction(msg.sender, _txId);
    }

    // revoke confirmation if not yet executed
    function revokeConfirmation(uint256 _txId) external onlyOwner txExists(_txId) notExecuted(_txId) {
        require(confirmations[_txId][msg.sender], "not confirmed");
        confirmations[_txId][msg.sender] = false;
        transactions[_txId].numConfirmations -= 1;

        emit RevokeConfirmation(msg.sender, _txId);
    }

    // execute transaction if enough confirmations
    function executeTransaction(uint256 _txId) external nonReentrant onlyOwner txExists(_txId) notExecuted(_txId) {
        Transaction storage transaction = transactions[_txId];
        require(transaction.numConfirmations >= required, "insufficient confirmations");

        transaction.executed = true;

        // checks-effects-interactions pattern
        (bool success, ) = transaction.to.call{value: transaction.value}(transaction.data);
        require(success, "tx execution failed");

        emit ExecuteTransaction(msg.sender, _txId);
    }

    /* ========== Helper: Safe token transfer via wallet ==========
       To move ERC20 tokens, owners submit a tx where `to` is the token
       contract and `data` is the encoded transfer call (ERC20.transfer).
       Alternatively, expose a convenience wrapper below that can be executed
       by the wallet itself (i.e., via an executed tx calling this function).
    */

    function safeTokenTransfer(IERC20 token, address to, uint256 amount) external onlySelf {
        token.safeTransfer(to, amount);
    }

    /* ========== OWNER MANAGEMENT (callable ONLY BY WALLET) ==========
       The administrative functions are protected by onlySelf, meaning they
       can only be invoked by the wallet contract itself. To change owners,
       owners must submit, confirm, and execute a tx where `to` is this
       contract and `data` encodes one of these functions. This makes changes
       subject to the same multisig rules.
    */

    modifier onlySelf() {
        require(msg.sender == address(this), "only wallet");
        _;
    }

    function addOwner(address _owner) external onlySelf {
        require(_owner != address(0), "zero owner");
        require(!isOwner[_owner], "already owner");

        isOwner[_owner] = true;
        owners.push(_owner);

        emit OwnerAdded(_owner);
    }

    function removeOwner(address _owner) external onlySelf {
        require(isOwner[_owner], "not owner");

        // remove from mapping and array
        isOwner[_owner] = false;

        // find and remove in owners array (preserve order by swapping last)
        for (uint i = 0; i < owners.length; i++) {
            if (owners[i] == _owner) {
                owners[i] = owners[owners.length - 1];
                owners.pop();
                break;
            }
        }

        // adjust required if necessary
        if (required > owners.length) {
            required = owners.length;
            emit RequirementChanged(required);
        }

        emit OwnerRemoved(_owner);
    }

    function replaceOwner(address _oldOwner, address _newOwner) external onlySelf {
        require(isOwner[_oldOwner], "old not owner");
        require(_newOwner != address(0), "zero owner");
        require(!isOwner[_newOwner], "new already owner");

        for (uint i = 0; i < owners.length; i++) {
            if (owners[i] == _oldOwner) {
                owners[i] = _newOwner;
                break;
            }
        }

        isOwner[_oldOwner] = false;
        isOwner[_newOwner] = true;
    }

    function changeRequirement(uint256 _required) external onlySelf {
        require(_required > 0 && _required <= owners.length, "invalid required");
        required = _required;
        emit RequirementChanged(_required);
    }

    /* ========== VIEW HELPERS ========== */

    function getOwners() external view returns (address[] memory) {
        return owners;
    }

    function getTransactionCount() external view returns (uint256) {
        return transactions.length;
    }

    function getTransaction(uint256 _txId) external view returns (
        address to,
        uint256 value,
        bytes memory data,
        bool executed,
        uint256 numConfirmations,
        uint256 submitTime
    ) {
        Transaction storage t = transactions[_txId];
        return (t.to, t.value, t.data, t.executed, t.numConfirmations, t.submitTime);
    }
}
