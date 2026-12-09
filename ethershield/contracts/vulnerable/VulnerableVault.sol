// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title VulnerableVault
 * @dev REENTRANCY VULNERABILITY
 * The withdraw() function sends ETH before updating the balance,
 * allowing a malicious contract to re-enter and drain the vault.
 */
contract VulnerableVault {
    mapping(address => uint256) public balances;

    function deposit() external payable {
        balances[msg.sender] += msg.value;
    }

    function withdraw(uint256 amount) external {
        require(balances[msg.sender] >= amount, "Insufficient balance");

        // VULNERABILITY: External call BEFORE state update
        (bool sent, ) = msg.sender.call{value: amount}("");
        require(sent, "Transfer failed");

        // State update AFTER external call - too late!
        balances[msg.sender] -= amount;
    }

    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }
}