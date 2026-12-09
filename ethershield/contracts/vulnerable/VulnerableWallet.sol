// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title VulnerableWallet
 * @dev TX.ORIGIN VULNERABILITY
 * Uses tx.origin for authorization instead of msg.sender.
 * If owner interacts with a malicious contract, it can execute
 * privileged functions on behalf of the owner.
 */
contract VulnerableWallet {
    address public owner;

    constructor() {
        owner = msg.sender;
    }

    function deposit() external payable {}

    // VULNERABILITY: Uses tx.origin instead of msg.sender
    function executeTransfer(address to, uint256 amount) external {
        require(tx.origin == owner, "Not owner");
        payable(to).transfer(amount);
    }

    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }
}