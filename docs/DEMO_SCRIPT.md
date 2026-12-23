# ETHERSHIELD — Five-Minute Hardhat Lab Walkthrough

## Pre-Demo Checklist

- [ ] Open two VS Code terminals side by side. From the repository root, run `cd ethershield` in **both** terminals.
- [ ] In Terminal 2, run `npm test` and confirm **28 passing** across 6 suites.
- [ ] In Terminal 2, run `npm run verify:remix` and confirm **40 passing, 0 failing**.

## Minute 0–2 — Local Hardhat Node & Automated Comparison Demo

### 0:00–0:20 | Terminal 1: Start the local Ethereum node

```powershell
npx hardhat node
```

Wait for the RPC server to start. Leave it running and switch to Terminal 2.

> “ETHERSHIELD compares six pairs of contracts on a local Ethereum network. Hardhat gives us funded test accounts, so we can watch balances change without spending real Ether.”

### 0:20–0:35 | Terminal 2: Run the comparisons

```powershell
npm run demo
```

Point to the owner, attacker, and victim addresses. If the output scrolls past, scroll back to `1. Reentrancy`.

> “Terminal 1 logs the transactions. Terminal 2 shows what happened. For each pair, watch for the baseline failure and then the `FIX WORKS` line.”

### 0:35–2:00 | Terminal 2: Walk through the six results

| Time | Point to | Say |
| --- | --- | --- |
| 0:35–0:50 | `VulnerableVault` → `FixedVault` | “One withdrawal paid out three times. In the fixed vault, the balance updates before payment and the guard blocks nested withdrawals. Look at the successful nested withdrawal count: zero.” |
| 0:50–1:02 | `VulnerableConfig` → `FixedConfig` | “A non-owner changed the protocol fee. The fixed contract checks ownership, so the same request fails and the fee stays unchanged.” |
| 1:02–1:16 | `VulnerableWallet` → `FixedWallet` | “The first wallet trusted `tx.origin` and lost its 10 ETH. The fixed wallet checks the immediate caller with `msg.sender`, rejects the intermediary, and keeps all 10 ETH.” |
| 1:16–1:30 | `VulnerableSigVault` → `FixedSigVault` | “The same signature authorized two withdrawals. The fixed vault uses EIP-712 and consumes a nonce on the first withdrawal, so it rejects the replay.” |
| 1:30–1:45 | `VulnerableReward` → `FixedReward` | “The first reward could be claimed immediately. Watch the fixed version: the victim commits a hash, the wrong secret fails, and the victim reveals the correct secret to claim 5 ETH.” |
| 1:45–2:00 | `VulnerableAuction` → `FixedAuction` | “A bidder who rejected a refund blocked the next bid. The fixed auction lets bidders withdraw refunds separately, so the honest 4 ETH bid goes through. That completes all six comparisons.” |

## Minute 2–4 — Side-by-Side Code Review Talking Points

### 2:00–3:00 | `VulnerableVault` and `FixedVault`

Place the baseline on the left and the fix on the right. Trace the balance check, balance update, and Ether transfer in each withdrawal.

> “On the left, the vault sends Ether before it updates the balance. The recipient can run code during that transfer. What balance does it see? The old one. That explains the three payouts we just saw.”
>
> “On the right, follow Checks-Effects-Interactions, or CEI. First check the available balance, then debit it in storage, then send Ether. A callback now sees the reduced balance.”

Point to `nonReentrant` on the fixed withdrawal.

> “OpenZeppelin’s `ReentrancyGuard` adds a separate check. While a guarded call is active, another call through the same guard reverts. CEI controls what a callback can observe. The guard controls which functions it can enter.”

### 3:00–4:00 | `VulnerableSigVault` and `FixedSigVault`

Compare the signed data on both sides. On the right, distinguish the EIP-712 domain from the fields in the signed withdrawal.

> “On the left, the signature still verified after the first payment. On the right, ask three questions: Where is this authorization valid? Has it been used? Is it still timely?”
>
> “First, the EIP-712 domain separator includes `chainId` and `verifyingContract`, the vault’s address. Changing either changes the digest that the signer authorizes.”

Point to the user’s nonce and the deadline check.

> “Second, each user has a separate nonce. A successful withdrawal advances that user’s counter. The old signature still covers the previous nonce, so the second withdrawal fails. Third, the vault checks the signed deadline against the block timestamp. Even an unused authorization expires.”

## Minute 4–5 — Static Analysis & Design Tradeoffs

### 4:00–4:30 | Assess the findings

Reference: `audit/SLITHER_ANALYSIS.md`. Keep the vault comparison visible.

> “For a Slither warning, I trace the code and check what rule could break. Here, one withdrawal should pay once. The three payouts confirm a real defect. An informational finding can flag something worth reviewing without demonstrating harm. Slither alone can’t infer every business rule, so we also test that a signed withdrawal succeeds once and fails on replay.”

### 4:30–5:00 | Close with the tradeoffs

Point to [Residual Limits & Design Tradeoffs](../audit/AUDIT_REPORT.md#residual-limits--design-tradeoffs).

> “The vault guard costs gas on each guarded call. The signature vault needs clients to track pending nonces, and a compromised signing key can still authorize new withdrawals. Commit-reveal adds a second transaction, and auction bidders pay to claim refunds. Across all six pairs, we’ve shown which rule each fix enforces and what users and developers still need to manage.”

## Q&A Preparation

| Instructor question | Short answer |
| --- | --- |
| Why use both CEI and `ReentrancyGuard`? | CEI updates state before handing over control. The guard rejects nested calls through guarded entry points. Unguarded functions still need review. |
| Why run unit tests alongside Slither? | Static analysis flags code patterns. Tests express the intended behavior and check concrete outcomes, such as rejecting a second use of the same authorization. |
| Who pays for pull-based refunds? | Each bidder pays gas for a separate `withdraw()` transaction. A failed refund no longer blocks another bidder’s bid. |
| What does commit-reveal cost the user? | Users send two transactions, retain the secret, and wait for the reveal window. Missing that window can leave a commitment unresolved. |
| Why authorize with `msg.sender` instead of `tx.origin`? | `msg.sender` identifies the immediate caller. `tx.origin` stays the original account through intermediary calls, so checking it alone can give an intermediary the owner’s authority. |
