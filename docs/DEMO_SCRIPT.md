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
