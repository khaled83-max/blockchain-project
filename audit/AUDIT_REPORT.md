# Audit Report

## Local QA validation

| Check | Command | Result |
| --- | --- | --- |
| Hardhat test suite | `npm test` | **28 passing** across 6 test suites |
| Remix verification suite | `npm run verify:remix` | **40 passing, 0 failing** |
| Local Hardhat demo | `npm run demo` | **6 of 6 contract pairs verified** |

In each demo pair, the original contract failed the invariant check, and the corresponding `Fixed*` contract enforced the safeguard.

## Residual Limits & Design Tradeoffs

- **`FixedVault` — Checks-Effects-Interactions (CEI) and `ReentrancyGuard`.** Checking and updating the storage lock costs extra gas on each guarded call. Developers must still preserve state invariants across calls that span multiple functions or contracts.
- **`FixedConfig` — `Ownable` or role-based access control.** A single key can still control administrative changes if it holds the owner or admin role. A multisig wallet can distribute approval authority, and a timelock gives users time to review pending changes.
- **`FixedWallet` — `msg.sender` verification.** Checking the immediate caller prevents confusion over who authorized an indirect call. Owners must still protect their keys, limit approvals, and revoke permissions they no longer need.
- **`FixedSigVault` — EIP-712, nonces, and deadlines.** Anyone with a compromised signing key can still sign valid messages. Clients must track sequential nonces, show users which requests are pending, and handle requests submitted out of order.
- **`FixedReward` — Commit-reveal.** Users must send two transactions and wait for the reveal window. Clients must account for block timing, and the protocol needs a rule for commitments that users never reveal.
- **`FixedAuction` — Pull-based withdrawals.** Each bidder must call `withdraw()` and pay the gas to claim their refund. Funds remain unclaimed until the bidder completes that transaction.
