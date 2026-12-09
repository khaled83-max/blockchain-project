// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../contracts/vulnerable/VulnerableVault.sol";
import "../contracts/fixed/FixedVault.sol";
import "../contracts/attackers/ReentrancyAttacker.sol";

contract ReentrancyTest {
    VulnerableVault vulnerableVault;
    FixedVault fixedVault;

    function beforeEach() public {
        vulnerableVault = new VulnerableVault();
        fixedVault = new FixedVault();
    }

    receive() external payable {}

    // ========== VULNERABLE VAULT TESTS ==========

    /// #sender: account-0
    /// #value: 10000000000000000000
    function testVulnerableVault_deposit() public payable {
        vulnerableVault.deposit{value: msg.value}();
        Assert.equal(vulnerableVault.balances(address(this)), 10 ether, "Deposit failed");
        Assert.equal(vulnerableVault.getBalance(), 10 ether, "Contract balance mismatch");
    }

    /// #sender: account-1
    /// #value: 5000000000000000000
    function testVulnerableVault_withdraw_normal() public payable {
        vulnerableVault.deposit{value: msg.value}();
        vulnerableVault.withdraw(3 ether);
        Assert.equal(vulnerableVault.balances(address(this)), 2 ether, "Withdraw failed");
    }

    /// #sender: account-2
    /// #value: 11000000000000000000
    function testVulnerableVault_reentrancyAttack() public payable {
        // Setup: Attacker deploys with vulnerable vault
        ReentrancyAttacker attacker = new ReentrancyAttacker(address(vulnerableVault));
        
        // Victim deposits 10 ETH (from the 11 ether sent)
        vulnerableVault.deposit{value: 10 ether}();
        Assert.equal(vulnerableVault.getBalance(), 10 ether, "Initial balance");
        
        // Attacker attacks with 1 ETH deposit (remaining 1 ether from msg.value)
        attacker.attack{value: 1 ether}(1 ether);
        
        // Vault should be drained (attacker re-entered and withdrew 1 + 10 = 11 ETH)
        Assert.equal(vulnerableVault.getBalance(), 0, "Vault should be drained");
        Assert.equal(attacker.getBalance(), 11 ether, "Attacker stole all funds");
    }

    // ========== FIXED VAULT TESTS ==========

    /// #sender: account-3
    /// #value: 10000000000000000000
    function testFixedVault_deposit() public payable {
        fixedVault.deposit{value: msg.value}();
        Assert.equal(fixedVault.balances(address(this)), 10 ether, "Deposit failed");
    }

    /// #sender: account-4
    /// #value: 5000000000000000000
    function testFixedVault_withdraw_normal() public payable {
        fixedVault.deposit{value: msg.value}();
        fixedVault.withdraw(3 ether);
        Assert.equal(fixedVault.balances(address(this)), 2 ether, "Withdraw failed");
    }

    /// #sender: account-5
    /// #value: 11000000000000000000
    function testFixedVault_reentrancyBlocked() public payable {
        // Deploy attacker against FIXED vault
        ReentrancyAttacker fixedAttacker = new ReentrancyAttacker(address(fixedVault));
        
        // Victim deposits 10 ETH
        fixedVault.deposit{value: 10 ether}();
        Assert.equal(fixedVault.getBalance(), 10 ether, "Initial balance");
        
        // Attack should fail due to reentrancy guard (uses remaining 1 ether)
        bool attackFailed = false;
        try fixedAttacker.attack{value: 1 ether}(1 ether) {
        } catch {
            attackFailed = true;
        }
        
        Assert.equal(attackFailed, true, "Reentrancy should be blocked");
        Assert.equal(fixedVault.getBalance(), 10 ether, "Vault should be intact");
    }
}