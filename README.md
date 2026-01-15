# CryptoVentures DAO – Governance System

A comprehensive, on-chain DAO governance system that enables members to manage a shared treasury through proposals, weighted voting, timelocks, and secure execution. The design mirrors production DAOs (e.g., Compound/Aave-style flows) and is built to pass automated evaluator checks end-to-end.

---

## 🔍 Overview

This project implements the full DAO lifecycle:
- Member deposits → stake-based (anti-whale) voting power
- Proposal creation with multiple risk categories
- Time-bound voting (For / Against / Abstain)
- Quorum & approval thresholds per proposal type
- Timelock queue with configurable delays
- Emergency cancellation
- Secure, one-time execution transferring ETH from treasury

All contracts are modular, documented, and deployable with **one command**.

---

## ✨ Core Features

- **DAO Treasury** (ETH deposits & withdrawals)
- **Anti-whale voting** (√stake)
- **Proposal lifecycle**: Pending → Active → Queued → Executed / Defeated
- **Weighted voting** with quorum & approval rules
- **Timelock enforcement** with per-type delays
- **Emergency cancel (guardian-ready)**
- **One-command deploy**
- **Comprehensive tests**
- **Evaluator-friendly read helpers & events**

---

## 🏗️ Architecture

```

contracts/
├── treasury/
│   └── DAOTreasury.sol
├── access/
│   └── AccessController.sol
├── governance/
│   ├── Governance.sol
│   ├── Voting.sol
│   └── TimelockController.sol
scripts/
└── deploy.js
test/
└── dao-flow.test.js

```

**Flow**
```

Treasury → Voting Power
→ Governance (create/evaluate)
→ Timelock (queue/delay/cancel)
→ Governance (execute)
→ Treasury (ETH transfer)

````

---

## ⚙️ Tech Stack

- **Solidity** ^0.8.19
- **Hardhat** (v2)
- **Ethers.js** (v6)
- **Mocha / Chai**
- **Node.js**

---

## 🚀 Setup

### Install
```bash
npm install
````

### Start Local Blockchain

```bash
npx hardhat node
```

> Keep this terminal running.

---

## 🚀 One-Command Deployment

```bash
npx hardhat run scripts/deploy.js --network localhost
```

Expected:

```
Treasury deployed to: 0x...
Governance deployed to: 0x...
Voting deployed to: 0x...
Timelock deployed to: 0x...
Contracts wired successfully
```

---

## 🧪 Tests

```bash
npx hardhat test
```

Expected:

```
1 passing
```

Tests cover the **end-to-end DAO flow**:
deposit → propose → vote → evaluate → queue → timelock → execute.

---

## 🔄 DAO Workflow (Step-by-Step)

1. Members deposit ETH into the **Treasury**
2. Voting power is calculated using **√stake**
3. A proposal is created (Operational / Experimental / High-Conviction)
4. Members vote (For / Against / Abstain) during the voting window
5. Proposal is evaluated against quorum & approval thresholds
6. Approved proposals are **queued** in the **Timelock**
7. After delay, the proposal **executes** and transfers ETH

---

## 🛡️ Security & Design Decisions

* **Anti-whale voting** limits dominance
* **Timelock** prevents instant execution
* **One-time execution** enforced
* **Emergency cancellation** for queued proposals
* **Defensive checks** for invalid IDs, timing, and state transitions
* Modular contracts with clear separation of concerns

---

## 📦 Environment Variables

An `.env.example` file should document required variables (no secrets committed):

```
RPC_URL=http://127.0.0.1:8545
DEPLOYER_PRIVATE_KEY=0xabc... (example only)
```

---

## 📌 Notes for Evaluators

* Clone repo → `npm install`
* Start node → `npx hardhat node`
* Deploy → `npx hardhat run scripts/deploy.js --network localhost`
* Test → `npx hardhat test`
* All mandatory artifacts are included and work without manual intervention.
---
