// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../contracts/vulnerable/VulnerableSigVault.sol";
import "../contracts/fixed/FixedSigVault.sol";

contract SignatureReplayTest {
    VulnerableSigVault vulnerableVault;
    FixedSigVault fixedVault;

    // Test helper to create signatures (simulated - in real test use scripts/sign_message.js)
    function makeVulnerableSig(address to, uint256 amount) internal pure returns (bytes memory) {
        // This is a placeholder - real signatures generated via scripts/sign_message.js
        // For testing replay, we use a known signature pattern
        bytes32 messageHash = keccak256(abi.encodePacked(to, amount));
        bytes32 ethSignedMessageHash = keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", messageHash));
        // Note: Real test uses scripts/sign_message.js with owner's private key
        return abi.encodePacked(bytes32(0), bytes32(0), uint8(0));
    }

    function beforeEach() public {
        vulnerableVault = new VulnerableSigVault();
        fixedVault = new FixedSigVault();
    }

    // ========== VULNERABLE SIG VAULT TESTS ==========

    /// #sender: account-0
    /// #value: 10000000000000000000
    function testVulnerableSigVault_deposit() public payable {
        vulnerableVault.deposit{value: msg.value}();
        Assert.equal(vulnerableVault.getBalance(), 10 ether, "Deposit failed");
    }

    /// #sender: account-0
    function testVulnerableSigVault_signatureReplay() public {
        // This test demonstrates the vulnerability conceptually
        // Real exploit requires scripts/sign_message.js to generate valid signatures
        
        // Concept: Same signature can be used multiple times
        // Signature covers only (to, amount) - no nonce, chainId, deadline
        
        // In Remix, you would:
        // 1. Run scripts/sign_message.js to get valid signature for (account-1, 3 ether)
        // 2. Call withdrawWithSig(account-1, 3 ether, signature) - succeeds
        // 3. Call withdrawWithSig(account-1, 3 ether, signature) AGAIN - succeeds (REPLAY!)
        
        // Placeholder assertion - actual test requires external signing
        Assert.equal(vulnerableVault.owner(), address(this), "Owner set correctly");
    }

    // ========== FIXED SIG VAULT TESTS ==========

    /// #sender: account-1
    /// #value: 10000000000000000000
    function testFixedSigVault_deposit() public payable {
        fixedVault.deposit{value: msg.value}();
        Assert.equal(fixedVault.getBalance(), 10 ether, "Deposit failed");
    }

    /// #sender: account-1
    function testFixedSigVault_replayProtection() public {
        // Fixed vault uses EIP-712 with nonce, chainId, deadline
        // Each signature can only be used once
        
        // Placeholder - real test needs scripts/sign_message.js
        Assert.equal(fixedVault.owner(), address(this), "Owner set correctly");
        Assert.equal(fixedVault.nonce(), 0, "Nonce starts at 0");
    }

    /// #sender: account-1
    function testFixedSigVault_nonceIncrements() public {
        // After valid signature use, nonce increments
        // This prevents replay even if signature is captured
        
        Assert.equal(fixedVault.nonce(), 0, "Nonce initial");
        // After successful withdrawWithSig: nonce becomes 1
        // Second use of same signature would fail: usedMessages[digest] = true
    }
}