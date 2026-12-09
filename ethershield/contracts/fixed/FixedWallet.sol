// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title FixedWallet
 * @dev TX.ORIGIN FIX: Use msg.sender for authorization
 * msg.sender cannot be spoofed by intermediate contracts.
 */
contract FixedWallet {
    address public owner;

    constructor() {
        owner = msg.sender;
    }

    function deposit() external payable {}

    // FIX: Use msg.sender instead of tx.origin
    function executeTransfer(address to, uint256 amount) external {
        require(msg.sender == owner, "Not owner");
        payable(to).transfer(amount);
    }

    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }
}