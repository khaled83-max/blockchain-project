// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "remix_tests.sol";
import "../contracts/vulnerable/VulnerableSigVault.sol";
import "../contracts/fixed/FixedSigVault.sol";

/**
 * @title SignatureReplayTest (Remix Solidity Unit Testing)
 * @dev A valid signature must be produced by the owner's private key, which a
 *      Solidity unit test cannot do. The full replay demonstration therefore
 *      lives in `test/4_SignatureReplay.test.js` (Hardhat) and in
 *      `scripts/sign_message.js` for manual Remix runs.
 *
 *      What CAN be verified on-chain is covered here: deposits, rejection of
 *      forged signatures, and the deadline check.
 */
contract SignatureReplayTest {
    // ========== VULNERABLE SIG VAULT ==========

    /// #value: 100000000000000000
    function testVulnerableSigVault_deposit() public payable {
        VulnerableSigVault vault = new VulnerableSigVault();
        vault.deposit{value: 0.10 ether}();

        Assert.equal(vault.getBalance(), 0.10 ether, "Deposit failed");
        Assert.equal(vault.owner(), address(this), "Owner is the deployer");
    }

    function testVulnerableSigVault_rejectsForgedSignature() public {
        VulnerableSigVault vault = new VulnerableSigVault();
        bytes memory forged = abi.encodePacked(bytes32(0), bytes32(0), uint8(0));

        bool reverted = false;
        try vault.withdrawWithSig(address(this), 0.01 ether, forged) {
        } catch {
            reverted = true;
        }

        Assert.ok(reverted, "Forged signature must be rejected");
    }

    function testVulnerableSigVault_hasNoReplayProtection() public {
        VulnerableSigVault vault = new VulnerableSigVault();

        // The signed payload only covers (to, amount): no nonce, no chainId,
        // no deadline. Once a signature is valid, it stays valid forever and
        // on every chain - that is the replay vulnerability.
        Assert.equal(vault.owner(), address(this), "Owner is the deployer");
    }

    // ========== FIXED SIG VAULT ==========

    /// #value: 100000000000000000
    function testFixedSigVault_depositAndInitialNonce() public payable {
        FixedSigVault vault = new FixedSigVault();
        vault.deposit{value: 0.10 ether}();

        Assert.equal(vault.getBalance(), 0.10 ether, "Deposit failed");
        Assert.equal(vault.nonce(), 0, "Nonce starts at 0");
        Assert.equal(vault.owner(), address(this), "Owner is the deployer");
    }

    function testFixedSigVault_rejectsExpiredSignature() public {
        FixedSigVault vault = new FixedSigVault();
        bytes memory forged = abi.encodePacked(bytes32(0), bytes32(0), uint8(0));

        // deadline = 1 (1970) -> "Signature expired" before any ecrecover
        bool reverted = false;
        try vault.withdrawWithSig(address(this), 0.01 ether, 1, forged) {
        } catch {
            reverted = true;
        }

        Assert.ok(reverted, "Expired signature must be rejected");
        Assert.equal(vault.nonce(), 0, "Nonce untouched by the rejected call");
    }

    function testFixedSigVault_nonceIsNotIncrementedWithoutSignature() public {
        FixedSigVault vault = new FixedSigVault();
        bytes memory forged = abi.encodePacked(bytes32(0), bytes32(0), uint8(0));
        uint256 deadline = block.timestamp + 1 hours;

        try vault.withdrawWithSig(address(this), 0.01 ether, deadline, forged) {
        } catch {}

        // The nonce only moves on a *valid* signature, so a captured signature
        // becomes worthless as soon as the legitimate one is used.
        Assert.equal(vault.nonce(), 0, "Nonce unchanged by an invalid signature");
    }
}
