# Audit Report

## Local QA validation

| Check | Command | Result |
| --- | --- | --- |
| Hardhat test suite | `npm test` | **28 passing** across 6 test suites |
| Remix verification suite | `npm run verify:remix` | **40 passing, 0 failing** |
| Local Hardhat demo | `npm run demo` | **6 of 6 contract pairs verified** |

In each demo pair, the original contract failed the invariant check, and the corresponding `Fixed*` contract enforced the safeguard.
