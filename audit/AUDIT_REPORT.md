# Audit Report

For detailed static analysis, see the [Slither analysis report](./SLITHER_ANALYSIS.md).

## EVM Engineering Fundamentals

- **Persistent state.** Checks-Effects-Interactions (CEI) validates a request, updates persistent `storage`, then makes external calls. For example, debiting a balance before sending Ether ensures that a callback sees the reduced balance.
- **Caller identity.** `msg.sender` identifies the immediate caller, while `tx.origin` identifies the externally owned account (EOA) that initiated the transaction. Use `msg.sender` for direct access checks so an intermediary cannot inherit the initiator’s authority.
- **Gas forwarding.** `transfer` and `send` give the recipient a fixed 2,300-gas stipend. By default, `.call{value: amount}("")` forwards most remaining gas, subject to the EVM’s 63/64 rule. The caller must check the success flag and account for callbacks.
- **Typed signatures.** EIP-712 combines a hash of the typed message with a domain separator. Including `chainId` and `verifyingContract` in the domain binds the signature to a chain and contract. The signed message includes a nonce and deadline; the contract consumes each nonce once and rejects expired messages.

## Local QA Validation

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
