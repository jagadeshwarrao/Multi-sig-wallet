# 🧾 MultiSig Wallet (Hardhat)

A secure, production-grade **Ethereum Multi-Signature Wallet** built with **Solidity** and **Hardhat**.  
It allows multiple owners to collectively manage funds — no single owner can execute transactions without reaching a required approval threshold.

---

## 🚀 Features

- ✅ Multiple wallet owners  
- ✅ Configurable confirmation threshold  
- ✅ Submit / Confirm / Revoke / Execute transaction flow  
- ✅ Supports ETH transfers **and** arbitrary contract calls  
- ✅ Emits detailed events for off-chain tracking  
- ✅ Easily extendable (add owners, timelocks, or off-chain signatures)

---

## 🧰 Tech Stack

- **Solidity** `^0.8.20`  
- **Hardhat** (Ethereum dev environment)  
- **Ethers.js** + **Waffle** + **Chai** for testing  
- Local Hardhat network for development  

---

## 📦 Installation

Clone the repository and install dependencies:

```bash
git clone https://github.com/<your-username>/multisig-hardhat.git
cd multisig-hardhat
npm install
```

---

## ⚙️ Configuration

The default Hardhat network configuration uses chainId: 1337.

If you'd like to deploy to testnets (Goerli, Sepolia, etc.), add your credentials in hardhat.config.js:

```js
networks: {
  sepolia: {
    url: "https://sepolia.infura.io/v3/<INFURA_API_KEY>",
    accounts: ["0x<PRIVATE_KEY>"]
  }
}
```

---

## 🧑‍💻 Compile Contracts

```bash
npx hardhat compile
```

---

## 🧪 Run Tests

Comprehensive test suite located in test/multisig.test.js:

```bash
npx hardhat test
```

Sample test output:

```
  MultiSigWallet
    ✔ submits, confirms and executes ETH transfer (250ms)
    ✔ executes a contract call (130ms)
```

---

## 🧱 Deploy Locally

Start a local Hardhat network:

```bash
npx hardhat node
```

Then, in a new terminal, deploy the contract:

```bash
npx hardhat run scripts/deploy.js --network localhost
```

Example output:

```
Deployer: 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266
Owner1: 0x70997970C51812dc3A010C7d01b50e0d17dc79C8
Owner2: 0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC
Owner3: 0x90F79bf6EB2c4f870365E785982E1f101E93b906
MultiSig deployed to: 0x5FbDB2315678afecb367f032d93F642f64180aa3
Funded multisig with 5 ETH
```

---

## 💸 Propose, Confirm & Execute a Transaction

Use the provided script scripts/proposeConfirmExecute.js to simulate the multisig workflow.

Set your deployed contract address:

```bash
export MULTISIG=0x5FbDB2315678afecb367f032d93F642f64180aa3
```

Run the script:

```bash
npx hardhat run scripts/proposeConfirmExecute.js --network localhost
```

Example output:

```
Network: localhost
Submitted txId: 0
Owner2 confirmed tx
Executed tx. Recipient balance increased by: 1.0
```

---

## 🧩 Contract Overview

### Constructor

```solidity
constructor(address[] memory _owners, uint256 _required)
```

Initializes the multisig with a list of owners and the number of confirmations required.

### Core Functions

| Function | Description |
|----------|-------------|
| `submitTransaction(address to, uint256 value, bytes data)` | Propose a new transaction |
| `confirmTransaction(uint txId)` | Approve a transaction |
| `revokeConfirmation(uint txId)` | Revoke your confirmation |
| `executeTransaction(uint txId)` | Execute when enough confirmations exist |
| `getOwners()` | View all owners |
| `getTransaction(uint txId)` | Inspect a specific transaction |

---

## 🧠 Example Use Cases

- DAO or startup treasury management
- Shared wallet for project teams
- Safeguarded fund disbursements (requires multiple approvals)
- Multi-owner DeFi interactions

---

## 🔐 Security Notes

- Contract marks transactions as executed before external calls to prevent reentrancy.
- Always verify owner addresses before deployment.
- For production use, add:
  - Off-chain signature support (executeWithSignatures)
  - Timelock between approval and execution
  - Weighted owners or guardian roles

---

## 🪄 Next Steps (Optional Enhancements)

- 🧾 Add Off-Chain Signature Flow (Gnosis Safe-style ECDSA approvals)
- ⏳ Introduce Timelock for scheduled or delayed executions
- 🧑‍⚖️ Weighted Multisig (e.g., 3 owners, 5 votes total)
- 🌐 Frontend UI using React + Ethers.js

---

## 🧠 License

MIT License © 2025  
Developed for educational and professional blockchain development purposes.

---

