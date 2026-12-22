<div align="center">

# 🛡️ ETHERSHIELD

### Ethereum Smart Contract Security & Exploitation Lab

A 6-module hands-on security laboratory for reproducing classic EVM vulnerabilities, auditing Solidity code with **Slither**, and verifying remediations across both **Hardhat** and **Remix IDE**.

<p>
  <img src="https://img.shields.io/badge/Solidity-0.8.24-363636?style=for-the-badge&logo=solidity&logoColor=white" alt="Solidity 0.8.24" />
  <img src="https://img.shields.io/badge/Hardhat-2.30-FFF100?style=for-the-badge&logo=ethereum&logoColor=black" alt="Hardhat" />
  <img src="https://img.shields.io/badge/Remix_IDE-Supported-007AA6?style=for-the-badge&logo=ethereum&logoColor=white" alt="Remix IDE" />
  <img src="https://img.shields.io/badge/OpenZeppelin-5.6-4E5EE4?style=for-the-badge&logo=openzeppelin&logoColor=white" alt="OpenZeppelin" />
  <img src="https://img.shields.io/badge/Slither-Static_Analysis-D93F0B?style=for-the-badge&logo=python&logoColor=white" alt="Slither Static Analysis" />
  <img src="https://img.shields.io/badge/Tests-28_Hardhat_%7C_40_Remix_Passing-2EA44F?style=for-the-badge" alt="28 Hardhat | 40 Remix Passing" />
</p>

<p>
  <a href="#-overview--objectives">Overview</a> •
  <a href="#-vulnerability--remediation-matrix">Vulnerabilities</a> •
  <a href="#-project-structure">Structure</a> •
  <a href="#-quick-start--dual-workflow">Quick Start</a> •
  <a href="#-static-analysis--audit-report">Audit & Slither</a> •
  <a href="#-disclaimer">Disclaimer</a>
</p>

</div>

---

## 📋 Overview & Objectives

**ETHERSHIELD** pairs deliberately vulnerable smart contracts with hardened remediations and proof-of-concept attacker contracts across six high-impact EVM vulnerability classes.

- **⚔️ Exploit Reproduction:** Execute real attack vectors against `contracts/vulnerable/` using dedicated exploit contracts (`contracts/attackers/`) and automated test suites.
- **🛡️ Defense Verification:** Compare each exploit side-by-side against its remediated counterpart in `contracts/fixed/` to verify the fix blocks the attack while preserving intended behavior.
- **🔍 Static Analysis:** Run **Slither** against vulnerable and fixed contract directories to inspect detector output before and after remediation.
- **🔁 Dual Execution Workflow:** Run everything locally via **Hardhat** (Mocha/Chai + live localhost demo + Remix test verifier) or interactively in **Remix IDE** via `remixd`.

---

## ⚔️ Vulnerability & Remediation Matrix

| # | Vulnerability | SWC | Vulnerable → Fixed | Attacker / PoC | Remediation Pattern | Status |
| :-: | :--- | :---: | :--- | :--- | :--- | :---: |
| 1 | **Reentrancy** | `SWC-107` | [`VulnerableVault`](ethershield/contracts/vulnerable/VulnerableVault.sol) → [`FixedVault`](ethershield/contracts/fixed/FixedVault.sol) | [`ReentrancyAttacker.sol`](ethershield/contracts/attackers/ReentrancyAttacker.sol) | Checks-Effects-Interactions (CEI) + `nonReentrant` guard (`ReentrancyGuard` pattern) | ![Fixed](https://img.shields.io/badge/Fixed-Verified-2EA44F?style=flat-square) |
| 2 | **Access Control** | `SWC-106` | [`VulnerableConfig`](ethershield/contracts/vulnerable/VulnerableConfig.sol) → [`FixedConfig`](ethershield/contracts/fixed/FixedConfig.sol) | Direct unauthorized calls | `Ownable` pattern (`onlyOwner` modifier, `transferOwnership`, fee cap, zero-address check) | ![Fixed](https://img.shields.io/badge/Fixed-Verified-2EA44F?style=flat-square) |
| 3 | **`tx.origin` Phishing** | `SWC-115` | [`VulnerableWallet`](ethershield/contracts/vulnerable/VulnerableWallet.sol) → [`FixedWallet`](ethershield/contracts/fixed/FixedWallet.sol) | [`TxOriginPhisher.sol`](ethershield/contracts/attackers/TxOriginPhisher.sol) | Authenticate callers with `msg.sender` instead of `tx.origin` | ![Fixed](https://img.shields.io/badge/Fixed-Verified-2EA44F?style=flat-square) |
| 4 | **Signature Replay** | `SWC-117` | [`VulnerableSigVault`](ethershield/contracts/vulnerable/VulnerableSigVault.sol) → [`FixedSigVault`](ethershield/contracts/fixed/FixedSigVault.sol) | [`sign_message.js`](ethershield/scripts/sign_message.js) | EIP-712 domain separator + `nonce` + `deadline` + `usedMessages` tracking | ![Fixed](https://img.shields.io/badge/Fixed-Verified-2EA44F?style=flat-square) |
| 5 | **Front-Running / MEV** | `SWC-114` | [`VulnerableReward`](ethershield/contracts/vulnerable/VulnerableReward.sol) → [`FixedReward`](ethershield/contracts/fixed/FixedReward.sol) | Mempool observation PoC | Two-phase **Commit-Reveal** scheme (`keccak256(abi.encodePacked(secret, msg.sender))`) | ![Fixed](https://img.shields.io/badge/Fixed-Verified-2EA44F?style=flat-square) |
| 6 | **Denial of Service** | `SWC-113` | [`VulnerableAuction`](ethershield/contracts/vulnerable/VulnerableAuction.sol) → [`FixedAuction`](ethershield/contracts/fixed/FixedAuction.sol) | [`DoSBidder.sol`](ethershield/contracts/attackers/DoSBidder.sol) | **Pull-over-Push** payment pattern (`pendingReturns` + `withdrawRefund()`) | ![Fixed](https://img.shields.io/badge/Fixed-Verified-2EA44F?style=flat-square) |

### Test Coverage Breakdown

| Module | Hardhat Suite (`test/`) | Tests | Remix Suite (`tests/`) | Tests |
| :--- | :--- | :---: | :--- | :---: |
| Reentrancy | `1_Reentrancy.test.js` | 3 | `1_Reentrancy_test.sol` | 7 |
| Access Control | `2_AccessControl.test.js` | 9 | `2_AccessControl_test.sol` | 11 |
| `tx.origin` Phishing | `3_TxOrigin.test.js` | 4 | `3_TxOrigin_test.sol` | 4 |
| Signature Replay | `4_SignatureReplay.test.js` | 3 | `4_SignatureReplay_test.sol` | 6 |
| Front-Running / MEV | `5_FrontRunning.test.js` | 5 | `5_FrontRunning_test.sol` | 6 |
| Denial of Service | `6_DenialOfService.test.js` | 4 | `6_DenialOfService_test.sol` | 6 |
| **Total** | **6 suites** | **28** | **6 suites** | **40** |

---

## 🗂️ Project Structure

```text
blockchain-project/
├── README.md                          # Repository overview (this file)
└── ethershield/
    ├── README.md                      # Lab handbook & learning guide
    ├── hardhat.config.js              # Solidity 0.8.24, localhost network, paths
    ├── package.json                   # Dependencies & npm scripts
    ├── .env.example                   # Environment variable template for sign_message.js
    ├── contracts/
    │   ├── vulnerable/                # 6 intentionally vulnerable contracts
    │   │   ├── VulnerableVault.sol
    │   │   ├── VulnerableConfig.sol
    │   │   ├── VulnerableWallet.sol
    │   │   ├── VulnerableSigVault.sol
    │   │   ├── VulnerableReward.sol
    │   │   └── VulnerableAuction.sol
    │   ├── fixed/                     # 6 remediated contracts (parallel structure)
    │   │   ├── FixedVault.sol
    │   │   ├── FixedConfig.sol
    │   │   ├── FixedWallet.sol
    │   │   ├── FixedSigVault.sol
    │   │   ├── FixedReward.sol
    │   │   └── FixedAuction.sol
    │   └── attackers/                 # 3 proof-of-concept exploit contracts
    │       ├── ReentrancyAttacker.sol
    │       ├── TxOriginPhisher.sol
    │       └── DoSBidder.sol
    ├── test/                          # Hardhat tests (Mocha + Chai — 28 tests)
    │   ├── 1_Reentrancy.test.js
    │   ├── 2_AccessControl.test.js
    │   ├── 3_TxOrigin.test.js
    │   ├── 4_SignatureReplay.test.js
    │   ├── 5_FrontRunning.test.js
    │   └── 6_DenialOfService.test.js
    ├── tests/                         # Remix Solidity unit tests (40 tests)
    │   ├── 1_Reentrancy_test.sol
    │   ├── 2_AccessControl_test.sol
    │   ├── 3_TxOrigin_test.sol
    │   ├── 4_SignatureReplay_test.sol
    │   ├── 5_FrontRunning_test.sol
    │   ├── 6_DenialOfService_test.sol
    │   └── helpers/                   # Helper / proxy contracts for Remix tests
    │       ├── AccessControlHelpers.sol
    │       ├── FrontRunningHelpers.sol
    │       └── TxOriginHelpers.sol
    ├── scripts/
    │   ├── demo.js                    # End-to-end live exploit vs fix demo
    │   ├── sign_message.js            # EIP-712 signature generator (uses dotenv)
    │   └── verify-remix-tests.js      # Runs tests/*.sol on Hardhat network
    └── audit/
        └── AUDIT_REPORT.md            # Security audit report & findings (ETH-001 to ETH-012)
```

---

## 🚀 Quick Start — Dual Workflow

**Prerequisites:** Node.js `>= 18.0.0` and npm.

All commands below run from inside the `ethershield/` directory:

```bash
git clone https://github.com/khaled83-max/blockchain-project.git
cd blockchain-project/ethershield
npm install
```

### Workflow A: Hardhat (VS Code / CLI)

Compile all 15 contracts and run both the Hardhat and Remix verification suites:

```bash
# 1. Compile contracts (Solidity 0.8.24)
npm run compile

# 2. Run Hardhat Mocha/Chai test suites (28 passing)
npm test

# 3. Verify Remix Solidity unit tests from the CLI (40 passing)
npm run verify:remix
```

Run the interactive live exploit demonstration against a local Hardhat chain (`http://127.0.0.1:8545`, chain ID `31337`):

```bash
# Terminal 1 — Start local Hardhat node
npm run node

# Terminal 2 — Deploy all pairs and execute exploits vs fixes
npm run demo
```

### Workflow B: Remix IDE (Browser)

1. **Start `remixd`** from `ethershield/` to sync the workspace with Remix:
   ```bash
   # Sync with https://app.remix.live
   npm run remixd

   # Or sync with https://remix.ethereum.org (verbose logging)
   npm run remixd:verbose
   ```
2. **Connect to localhost:** Open Remix IDE → **File Explorer** → **Workspaces** → **Connect to localhost** → accept the prompt.
3. **Compile:** Open the **Solidity Compiler** tab, select version **`0.8.24`**, and compile contracts under `contracts/vulnerable/`, `contracts/fixed/`, and `contracts/attackers/`.
4. **Deploy & Test:**
   - Use **Deploy & Run Transactions** (`Remix VM`) to manually deploy vulnerable/fixed pairs and trigger exploits.
   - Use the **Solidity Unit Testing** plugin to run any test file in `tests/*_test.sol`.

### NPM Scripts Reference

| Script | Command | Description |
| :--- | :--- | :--- |
| `npm run compile` | `hardhat compile` | Compiles all Solidity `0.8.24` contracts in `contracts/` |
| `npm test` | `hardhat test` | Runs all 6 Hardhat test suites (`28` passing) |
| `npm run node` | `hardhat node` | Starts a local Hardhat JSON-RPC node on `127.0.0.1:8545` |
| `npm run demo` | `hardhat run scripts/demo.js --network localhost` | Executes all 6 live exploit/fix demos against `localhost` |
| `npm run verify:remix` | `hardhat run scripts/verify-remix-tests.js` | Runs `tests/*.sol` outside Remix IDE (`40` passing) |
| `npm run test:remix` | `hardhat run scripts/verify-remix-tests.js` | Alias for `verify:remix` |
| `npm run remixd` | `remixd -s . --remix-ide https://app.remix.live` | Syncs `ethershield/` with `app.remix.live` |
| `npm run remixd:verbose` | `remixd -s . --remix-ide https://remix.ethereum.org --verbose` | Syncs `ethershield/` with `remix.ethereum.org` with verbose logs |
| `npm run sign:message` | `node scripts/sign_message.js` | Generates EIP-712 signatures using `.env` configuration |
| `npm run slither:vuln` | `slither contracts/vulnerable/ --json -o slither-vuln.json` | Runs Slither on vulnerable contracts (JSON report) |
| `npm run slither:fixed` | `slither contracts/fixed/ --json -o slither-fixed.json` | Runs Slither on fixed contracts (JSON report) |
| `npm run slither:all` | `npm run slither:vuln && npm run slither:fixed` | Runs Slither on both vulnerable and fixed directories |
| `npm run slither:ci` | `slither contracts/vulnerable/ contracts/fixed/ --fail-on high --filter-results "high,medium"` | CI-mode Slither scan filtering High/Medium findings |
| `npm run clean` | `rm -f slither-*.json` | Removes generated Slither JSON output files |

---

## 🔍 Static Analysis & Audit Report

Install **Slither** (Python 3):

```bash
pip install slither-analyzer
# or
pipx install slither-analyzer
```

Run static analysis from `ethershield/` to compare vulnerable vs. fixed contracts:

```bash
# Generate JSON reports for vulnerable & fixed contracts
npm run slither:vuln
npm run slither:fixed

# Run both sequentially
npm run slither:all

# Fail on high-severity findings (high & medium filter)
npm run slither:ci

# Clean generated JSON artifacts
npm run clean
```

Quick targeted triage examples:

```bash
slither contracts/vulnerable/VulnerableVault.sol --detect reentrancy-eth
slither contracts/vulnerable/ --filter-results "high,medium"
slither contracts/fixed/ --exclude-informational
```

### 📄 Documentation & Audit Artifacts

- **[Security Audit Report (`ethershield/audit/AUDIT_REPORT.md`)](ethershield/audit/AUDIT_REPORT.md)** — Documents scope, methodology, 12 findings (`ETH-001` through `ETH-012`: 6 Critical, 3 High, 2 Medium, 1 Low), Slither expectations, and remediation verification.
- **[Lab Handbook (`ethershield/README.md`)](ethershield/README.md)** — Detailed learning path, external security references (SWC Registry, EIP-712, OpenZeppelin, Slither), and Remix guide.

---

## 👥 Team

- **Khaled Ben Hmida**
- **Nour Soltani**
- **Oussema Haj Khlifa**
- **Zaineb Garbaa**

---

## ⚠️ Disclaimer

> **For educational and local security research use only.**
>
> All contracts under `ethershield/contracts/vulnerable/` and `ethershield/contracts/attackers/` contain intentional security flaws and exploit logic. They are designed strictly for local testing inside Hardhat Network (chain ID `31337`) or Remix VM. **Never deploy vulnerable or attacker contracts to Ethereum mainnet or any public network, and never use real private keys or funds.**

---

<div align="center">
  <sub>Licensed under the <strong>MIT License</strong> • Built for the ETHERSHIELD Ethereum Security Lab</sub>
</div>
