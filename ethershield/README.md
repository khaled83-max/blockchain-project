# ETHERSHIELD — Ethereum Smart Contract Security & Exploitation Lab

> A hands-on security laboratory for learning, exploiting, and fixing the most critical Ethereum smart contract vulnerabilities. Designed to run entirely in **Remix IDE** with local `remixd` sync.

---

## 🎯 Vulnerabilities Covered

| # | Vulnerability | Vulnerable Contract | Fixed Contract | Attacker Contract | Test File |
|---|---------------|---------------------|----------------|-------------------|-----------|
| 1 | **Reentrancy** | `VulnerableVault.sol` | `FixedVault.sol` | `ReentrancyAttacker.sol` | `1_Reentrancy_test.sol` |
| 2 | **Access Control** | `VulnerableConfig.sol` | `FixedConfig.sol` | — | `2_AccessControl_test.sol` |
| 3 | **tx.origin** | `VulnerableWallet.sol` | `FixedWallet.sol` | `TxOriginPhisher.sol` | `3_TxOrigin_test.sol` |
| 4 | **Signature Replay** | `VulnerableSigVault.sol` | `FixedSigVault.sol` | — | `4_SignatureReplay_test.sol` |
| 5 | **Front-running/MEV** | `VulnerableReward.sol` | `FixedReward.sol` | — | `5_FrontRunning_test.sol` |
| 6 | **DoS (Push Payment)** | `VulnerableAuction.sol` | `FixedAuction.sol` | `DoSBidder.sol` | `6_DenialOfService_test.sol` |

---

## 🚀 Quick Start

### Prerequisites
- **Node.js** ≥ 18
- **Remix IDE** (browser): https://remix.ethereum.org
- **remixd** (global): `npm install -g @remix-project/remixd`

### 1. Clone & Install
```bash
git clone <this-repo> ethershield
cd ethershield
npm install
```

### 2. Start remixd (Local Sync)
```bash
# From ethershield/ root directory
npm run remixd
# OR manually:
remixd -s . --remix-ide https://remix.ethereum.org
```
Output should show: `remixd is listening on 127.0.0.1:65520`

### 3. Connect Remix IDE
1. Open https://remix.ethereum.org
2. Click **File Explorer** (left sidebar) → **Workspaces** → **Connect to localhost**
3. Accept the connection prompt
4. You'll see the `ethershield/` folder in Remix's file tree

### 4. Compile & Test
1. **Compiler tab**: Select `0.8.24` (or matching pragma), enable **Auto compile**
2. **Compile** `contracts/vulnerable/*.sol` and `contracts/fixed/*.sol`
3. **Deploy & Run tab**: 
   - Environment: **VM (Cancun)**
   - Deploy vulnerable contract → Test exploit
   - Deploy fixed contract → Verify fix
4. **Solidity Unit Testing tab**:
   - Select test file (e.g., `1_Reentrancy_test.sol`)
   - Click **Run**

---

## 🧪 Testing in Remix

### Native Remix Tests (No Foundry Needed)
All tests use `import "remix_tests.sol"` and `import "remix_accounts.sol"` with NatSpec annotations:

```solidity
/// #sender: account-1
/// #value: 5 ether
function testSomething() public { ... }
```

**Accounts available**: `account-0` through `account-9` (pre-funded with 100 ETH each on VM)

### Running Tests
1. Open **Solidity Unit Testing** plugin (checkbox icon, left sidebar)
2. Select test file from dropdown
3. Click **Run** → View pass/fail results
4. Green = vulnerability exploited / fix verified

### Test Coverage
| Test File | Vulnerable Exploit | Fixed Contract Secure |
|-----------|-------------------|----------------------|
| `1_Reentrancy_test.sol` | ✅ Drains vault | ✅ Blocks reentry |
| `2_AccessControl_test.sol` | ✅ Unauthorized changes | ✅ Reverts non-owner |
| `3_TxOrigin_test.sol` | ✅ Phisher steals funds | ✅ Blocks phisher |
| `4_SignatureReplay_test.sol` | ✅ Conceptual | ✅ Nonce prevents replay |
| `5_FrontRunning_test.sol` | ✅ Conceptual | ✅ Commit-reveal blocks |
| `6_DenialOfService_test.sol` | ✅ Blocks auction | ✅ Pull pattern works |

---

## 🛠️ Scripts

### `scripts/sign_message.js`
Generates valid EIP-712 signatures for Signature Replay demo.

**Usage in Remix:**
1. Open **Scripts** plugin (terminal icon, left sidebar)
2. Load `scripts/sign_message.js`
3. Click **Run**
4. Copy generated signatures
5. Paste into `withdrawWithSig()` calls in Deploy tab

**Configuration** (edit before running):
```javascript
const PRIVATE_KEY = "0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80"; // Anvil account-0
const VAULT_ADDRESS = "0x5FbDB2315678afecb367f032d93F642f64180aa3"; // Your deployed vault
const CHAIN_ID = 31337; // Anvil default
```

---

## 🔍 Static Analysis with Slither

### Install Slither
```bash
pip install slither-analyzer
# OR
pipx install slither-analyzer
```

### Run on Vulnerable Contracts
```bash
# From ethershield/ root
slither contracts/vulnerable/ --json -o slither-vuln.json
```

### Run on Fixed Contracts
```bash
slither contracts/fixed/ --json -o slither-fixed.json
```

### Expected Findings

| Contract | Slither Detectors Triggered |
|----------|----------------------------|
| `VulnerableVault.sol` | `reentrancy-eth`, `reentrancy-no-eth` |
| `VulnerableConfig.sol` | `missing-access-control`, `tx-origin` (if used) |
| `VulnerableWallet.sol` | `tx-origin` |
| `VulnerableSigVault.sol` | `weak-signature`, `replay-attack` |
| `VulnerableReward.sol` | `front-running` (informational) |
| `VulnerableAuction.sol` | `dos-with-failed-call` |

### Slither Triage Commands
```bash
# Filter high/medium only
slither contracts/vulnerable/ --filter-results "high,medium"

# Show only reentrancy
slither contracts/vulnerable/VulnerableVault.sol --detect reentrancy-eth

# Exclude informational
slither contracts/vulnerable/ --exclude-informational
```

### CI Integration (GitHub Actions)
```yaml
# .github/workflows/slither.yml
name: Slither Analysis
on: [push, pull_request]
jobs:
  slither:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Install Slither
        run: pipx install slither-analyzer
      - name: Analyze Vulnerable
        run: slither contracts/vulnerable/ --fail-on high --filter-results "high,medium"
      - name: Analyze Fixed
        run: slither contracts/fixed/ --fail-on high --filter-results "high,medium"
```

---

## 📁 Project Structure

```
ethershield/
├── README.md                 # This file
├── package.json              # npm scripts (remixd, etc.)
├── contracts/
│   ├── vulnerable/           # 6 vulnerable contracts (~50 lines each)
│   ├── fixed/                # 6 fixed versions (parallel structure)
│   └── attackers/            # 3 malicious exploit contracts
├── tests/
│   ├── 1_Reentrancy_test.sol
│   ├── 2_AccessControl_test.sol
│   ├── 3_TxOrigin_test.sol
│   ├── 4_SignatureReplay_test.sol
│   ├── 5_FrontRunning_test.sol
│   └── 6_DenialOfService_test.sol
├── scripts/
│   └── sign_message.js       # Signature generator for Remix
└── audit/
    └── AUDIT_REPORT.md       # Audit report template + findings
```

---

## 🎓 Learning Path

### For Each Vulnerability:
1. **Read** the vulnerable contract → Identify the flaw
2. **Deploy** vulnerable contract in Remix VM
3. **Run** the exploit (deploy attacker / call malicious function)
4. **Observe** the attack succeed (funds drained, state corrupted)
5. **Read** the fixed contract → Understand the mitigation
6. **Deploy** fixed contract → Verify attack fails
7. **Run** the test file → All tests pass
8. **Run Slither** → See detector output before/after

### Recommended Order:
1. **Reentrancy** (classic, high impact)
2. **Access Control** (most common in audits)
3. **tx.origin** (subtle, often missed)
4. **Signature Replay** (EIP-712 deep dive)
5. **Front-running** (MEV awareness)
6. **DoS Push Payment** (architecture pattern)

---

## ⚠️ Safety & Ethics

- **Local Only**: All contracts deploy to Remix VM (Cancun) or local Anvil
- **No Real Funds**: Never use real private keys or mainnet RPCs
- **Educational Purpose**: Attackers demonstrate impact; never deploy to public networks
- **Responsible Disclosure**: If you find similar bugs in production, report privately

---

## 📚 Resources

- **SWC Registry**: https://swcregistry.io/
- **Solidity Patterns**: https://fravoll.github.io/solidity-patterns/
- **OpenZeppelin Contracts**: https://docs.openzeppelin.com/contracts/
- **EIP-712**: https://eips.ethereum.org/EIPS/eip-712
- **Remix Docs**: https://remix-ide.readthedocs.io/
- **Slither Detectors**: https://github.com/crytic/slither/wiki/Detector-Documentation

---

## 📄 License

MIT — Free for educational and audit use.

---

> **Built for security researchers, auditors, and developers who believe the best way to learn defense is to understand offense.** 🛡️