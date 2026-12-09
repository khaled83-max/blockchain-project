// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title FixedVault
 * @dev REENTRANCY FIX: Checks-Effects-Interactions pattern + ReentrancyGuard
 * State updates happen BEFORE external calls. Non-reentrant modifier prevents re-entry.
 */
contract FixedVault {
    mapping(address => uint256) public balances;
    bool private locked;

    modifier nonReentrant() {
        require(!locked, "Reentrant call");
        locked = true;
        _;
        locked = false;
    }

    function deposit() external payable {
        balances[msg.sender] += msg.value;
    }

    function withdraw(uint256 amount) external nonReentrant {
        require(balances[msg.sender] >= amount, "Insufficient balance");

        // FIX: State update BEFORE external call (Checks-Effects-Interactions)
        balances[msg.sender] -= amount;

        (bool sent, ) = msg.sender.call{value: amount}("");
        require(sent, "Transfer failed");
    }

    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }
}