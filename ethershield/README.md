# ETHERSHIELD — Ethereum Smart Contract Security & Exploitation Lab

> A hands-on security laboratory for learning, exploiting, and fixing the most critical Ethereum smart contract vulnerabilities. Runs **two ways**: fully local with **Hardhat** (compile, test, live demo) or interactively in **Remix IDE** via `remixd`.

---

## 🎯 Vulnerabilities Covered

| # | Vulnerability | Vulnerable Contract | Fixed Contract | Attacker Contract | Hardhat Test | Remix Test |
|---|---------------|---------------------|----------------|-------------------|--------------|------------|
| 1 | **Reentrancy** | `VulnerableVault.sol` | `FixedVault.sol` | `ReentrancyAttacker.sol` | `test/1_Reentrancy.test.js` | `tests/1_Reentrancy_test.sol` |
| 2 | **Access Control** | `VulnerableConfig.sol` | `FixedConfig.sol` | — | `test/2_AccessControl.test.js` | `tests/2_AccessControl_test.sol` |
| 3 | **tx.origin** | `VulnerableWallet.sol` | `FixedWallet.sol` | `TxOriginPhisher.sol` | `test/3_TxOrigin.test.js` | `tests/3_TxOrigin_test.sol` |
| 4 | **Signature Replay** | `VulnerableSigVault.sol` | `FixedSigVault.sol` | — | `test/4_SignatureReplay.test.js` | `tests/4_SignatureReplay_test.sol` |
| 5 | **Front-running/MEV** | `VulnerableReward.sol` | `FixedReward.sol` | — | `test/5_FrontRunning.test.js` | `tests/5_FrontRunning_test.sol` |
| 6 | **DoS (Push Payment)** | `VulnerableAuction.sol` | `FixedAuction.sol` | `DoSBidder.sol` | `test/6_DenialOfService.test.js` | `tests/6_DenialOfService_test.sol` |

---

## 🚀 Quick Start

**Prerequisites:** Node.js ≥ 18 (`npm install` pulls in Hardhat, Hardhat Toolbox and OpenZeppelin).

```bash
git clone <this-repo> ethershield
cd ethershield
npm install
```

Then pick one of the two workflows below.

### Workflow A — Hardhat (recommended, fully automated)

```bash
npm run compile        # npx hardhat compile  -> 15 contracts, solc 0.8.24
npm test               # npx hardhat test     -> 28 passing tests across 6 suites
```

Live exploit demo against a real local chain:

```bash
# Terminal 1 - start a local node (chainId 31337, pre-funded accounts)
npm run node

# Terminal 2 - run the demo against that node
npm run demo
```

`npm run demo` deploys every vulnerable/fixed pair, executes each attack and prints
`✅ EXPLOIT SUCCESSFUL` / `✅ FIX WORKS` for all six vulnerabilities.

### Workflow B — Remix IDE (interactive)

1. **Start local sync** (from the `ethershield/` root):
   ```bash
   npm run remixd
   # equivalent: remixd -s . --remix-ide https://remix.ethereum.org
   ```
   Expected output: `remixd is listening on 127.0.0.1:65520`

2. **Connect Remix**: open https://remix.ethereum.org → **File Explorer** → **Workspaces** → **Connect to localhost** → accept. The `ethershield/` folder appears in the tree.

3. **Compile**: **Solidity Compiler** tab → compiler `0.8.24` → enable **Auto compile** → compile `contracts/vulnerable/*.sol` and `contracts/fixed/*.sol`.

4. **Deploy & Run**: environment **Remix VM (Cancun)** → deploy a vulnerable contract → run the exploit → deploy the fixed contract → confirm the attack fails.

5. **Run the Solidity tests**: **Solidity Unit Testing** tab → select a file from `tests/` → **Run**.

---

## 🧪 Testing

### Workflow A — Hardhat (Mocha + Chai)

```bash
npm test                      # all 6 suites
npx hardhat test test/1_Reentrancy.test.js   # a single suite
```

Each suite deploys both the vulnerable and the fixed contract, executes the attack, and
asserts the observable outcome (drained balance, leaked state, replayed signature, …).

| Suite | What it proves |
|-------|----------------|
| `test/1_Reentrancy.test.js` | One `withdraw()` call pays out 3×; `FixedVault` blocks the re-entry with `nonReentrant` |
| `test/2_AccessControl.test.js` | Anyone can mutate `VulnerableConfig`; `FixedConfig` reverts with `"Not owner"` |
| `test/3_TxOrigin.test.js` | `TxOriginPhisher` drains `VulnerableWallet`; `FixedWallet` uses `msg.sender` |
| `test/4_SignatureReplay.test.js` | Same signature replays on `VulnerableSigVault`; EIP-712 nonce + deadline rejects it |
| `test/5_FrontRunning.test.js` | Instant claim on `VulnerableReward`; commit-reveal blocks the front-runner |
| `test/6_DenialOfService.test.js` | `DoSBidder` bricks `VulnerableAuction`; pull-over-push keeps `FixedAuction` alive |

### Workflow B — Remix Solidity Unit Testing

All tests use `import "remix_tests.sol"` and NatSpec annotations. Accounts are **fixed
dummy addresses** (`ADDR_0` … `ADDR_5`), so no `remix_accounts.sol` import is required:

```solidity
address constant ADDR_0 = address(0x1111111111111111111111111111111111111111);

/// #sender: account-0
/// #value: 10 ether
function testSomething() public payable { ... }
```

1. Open the **Solidity Unit Testing** plugin (checkbox icon, left sidebar)
2. Select a file from `tests/`
3. Click **Run** → green = vulnerability exploited / fix verified

| Remix test file | What it proves |
|-----------------|----------------|
| `tests/1_Reentrancy_test.sol` | One `withdraw()` call pays out 3×; `FixedVault` blocks the re-entry |
| `tests/2_AccessControl_test.sol` | A proxy caller mutates `VulnerableConfig`; every `FixedConfig` setter reverts |
| `tests/3_TxOrigin_test.sol` | `tx.origin` wallet drained by a phisher; `msg.sender` wallet refuses |
| `tests/4_SignatureReplay_test.sol` | Deposits, forged-signature rejection, deadline + nonce guarantees |
| `tests/5_FrontRunning_test.sol` | Instant claim on `VulnerableReward`; commit-reveal blocks the front-runner |
| `tests/6_DenialOfService_test.sol` | `DoSBidder` bricks `VulnerableAuction`; pull-over-push keeps `FixedAuction` alive |

> `test/` (JS) is for Hardhat, `tests/` (`.sol`) is for Remix. Both are kept in sync.

### Verifying the Remix suite without the IDE

The Remix tests import `remix_tests.sol`, which only exists inside Remix. To check them
from a terminal, `npm run verify:remix` compiles each file against a local `Assert` shim
and executes every `test*` function on the Hardhat network (honouring `/// #value:`):

```bash
npm run verify:remix
# Remix test functions: 40 passing, 0 failing
```

**A note on `tx.origin`:** a Remix test contract can only call other contracts from its own
address, so it can never be an EOA. `tests/3_TxOrigin_test.sol` therefore uses two mocks
that mirror the exact `tx.origin` / `msg.sender` checks of the lab contracts (taking
`tx.origin` as the owner) to make the difference observable from a unit test, and also
asserts the real `FixedWallet` rejects the real `TxOriginPhisher`.

---

## 🛠️ Scripts

| Command | What it does |
|---------|--------------|
| `npm run compile` | `npx hardhat compile` (solc 0.8.24, 15 contracts) |
| `npm test` | `npx hardhat test` (28 tests, 6 suites) |
| `npm run node` | `npx hardhat node` — local chain on `127.0.0.1:8545`, chainId 31337 |
| `npm run demo` | `npx hardhat run scripts/demo.js --network localhost` — live attack demo |
| `npm run verify:remix` | runs `tests/*.sol` outside Remix (40 assertions) |
| `npm run remixd` | `remixd -s . --remix-ide https://remix.ethereum.org` — sync with Remix IDE |

### `scripts/demo.js`
Deploys every pair, runs each exploit, and prints the result. Run it against a live node
(`npm run node` in another terminal) or in-process with
`npx hardhat run scripts/demo.js`.

### `scripts/sign_message.js`
Generates valid EIP-712 signatures for the Signature Replay demo (Remix **Scripts** plugin).

**Configuration** (edit before running):
```javascript
const PRIVATE_KEY = "0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80"; // Hardhat account-0 (public test key)
const VAULT_ADDRESS = "0x5FbDB2315678afecb367f032d93F642f64180aa3"; // Your deployed vault
const CHAIN_ID = 31337; // local chain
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
├── hardhat.config.js         # solc 0.8.24, localhost network, test paths
├── package.json              # scripts: compile, test, node, demo, remixd
├── .env.example              # optional overrides (no secrets committed)
├── contracts/
│   ├── vulnerable/           # 6 vulnerable contracts
│   ├── fixed/                # 6 fixed versions (parallel structure)
│   └── attackers/            # 3 malicious exploit contracts
├── test/                     # Hardhat tests (Mocha + Chai)
│   ├── 1_Reentrancy.test.js
│   ├── 2_AccessControl.test.js
│   ├── 3_TxOrigin.test.js
│   ├── 4_SignatureReplay.test.js
│   ├── 5_FrontRunning.test.js
│   └── 6_DenialOfService.test.js
├── tests/                    # Remix Solidity unit tests
│   ├── 1_Reentrancy_test.sol
│   ├── 2_AccessControl_test.sol
│   ├── 3_TxOrigin_test.sol
│   ├── 4_SignatureReplay_test.sol
│   ├── 5_FrontRunning_test.sol
│   └── 6_DenialOfService_test.sol
├── scripts/
│   ├── demo.js               # live exploit demo (Hardhat)
│   ├── verify-remix-tests.js # runs tests/*.sol outside the Remix IDE
│   └── sign_message.js       # signature generator for Remix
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

- **Local Only**: all contracts deploy to the Hardhat network (chainId 31337) or Remix VM (Cancun)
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