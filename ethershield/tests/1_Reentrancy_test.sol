// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "remix_tests.sol";
import "../contracts/vulnerable/VulnerableVault.sol";
import "../contracts/fixed/FixedVault.sol";
import "../contracts/attackers/ReentrancyAttacker.sol";

/**
 * @title ReentrancyTest (Remix Solidity Unit Testing)
 * @dev Every test deploys fresh instances, so `msg.sender` inside the lab
 *      contracts is always this test contract: assert against `address(this)`.
 */
contract ReentrancyTest {
    /// @dev Accept ETH withdrawals from the vaults
    receive() external payable {}

    // ========== VULNERABLE VAULT ==========

    /// #value: 10 ether
    function testVulnerableVault_deposit() public payable {
        VulnerableVault vault = new VulnerableVault();
        vault.deposit{value: 10 ether}();

        Assert.equal(vault.balances(address(this)), 10 ether, "Deposit not recorded");
        Assert.equal(vault.getBalance(), 10 ether, "Vault balance mismatch");
    }

    /// #value: 5 ether
    function testVulnerableVault_normalWithdraw() public payable {
        VulnerableVault vault = new VulnerableVault();
        vault.deposit{value: 5 ether}();
        vault.withdraw(3 ether);

        Assert.equal(vault.balances(address(this)), 2 ether, "Balance not debited");
        Assert.equal(vault.getBalance(), 2 ether, "ETH not transferred");
    }

    /// #value: 13 ether
    function testVulnerableVault_reentrancyPaysThreeTimes() public payable {
        VulnerableVault vault = new VulnerableVault();
        vault.deposit{value: 10 ether}();

        // Attacker deposits 3 ETH, then calls withdraw(1 ETH) ONCE
        ReentrancyAttacker attacker = new ReentrancyAttacker(address(vault));
        attacker.attack{value: 3 ether}(1 ether);

        // receive() re-entered twice: one call paid out 3 times
        Assert.equal(attacker.reentriesSucceeded(), 2, "Re-entry should pay out 3x");
        Assert.equal(attacker.getBalance(), 3 ether, "Attacker withdrew its 3 ETH in 3 payments");
    }

    /// #value: 13 ether
    function testVulnerableVault_staleBalanceDuringCallback() public payable {
        VulnerableVault vault = new VulnerableVault();
        vault.deposit{value: 10 ether}();

        ReentrancyAttacker attacker = new ReentrancyAttacker(address(vault));
        attacker.attack{value: 3 ether}(1 ether);

        // 1 ETH had already left the vault when receive() ran, yet the vault
        // still reported the full 3 ETH deposit (state updated after the call).
        Assert.equal(attacker.balanceSeenDuringCallback(), 3 ether, "Vault balance was stale");
    }

    // ========== FIXED VAULT ==========

    /// #value: 10 ether
    function testFixedVault_deposit() public payable {
        FixedVault vault = new FixedVault();
        vault.deposit{value: 10 ether}();

        Assert.equal(vault.balances(address(this)), 10 ether, "Deposit not recorded");
    }

    /// #value: 5 ether
    function testFixedVault_normalWithdraw() public payable {
        FixedVault vault = new FixedVault();
        vault.deposit{value: 5 ether}();
        vault.withdraw(3 ether);

        Assert.equal(vault.balances(address(this)), 2 ether, "Balance not debited");
    }

    /// #value: 13 ether
    function testFixedVault_reentrancyBlocked() public payable {
        FixedVault vault = new FixedVault();
        vault.deposit{value: 10 ether}();

        ReentrancyAttacker attacker = new ReentrancyAttacker(address(vault));
        attacker.attack{value: 3 ether}(1 ether);

        // nonReentrant reverts the nested call: only one withdrawal happens
        Assert.equal(attacker.reentriesSucceeded(), 0, "Re-entry must be blocked");
        Assert.equal(vault.getBalance(), 12 ether, "Only one withdrawal allowed");
    }
}
