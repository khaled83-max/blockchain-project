// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title VulnerableReward
 * @dev FRONT-RUNNING / MEV VULNERABILITY
 * Claim function reveals the reward amount on-chain, allowing
 * searchers to front-run and claim rewards before the intended user.
 */
contract VulnerableReward {
    mapping(address => uint256) public pendingRewards;
    mapping(address => bool) public claimed;
    address public owner;

    constructor() {
        owner = msg.sender;
    }

    function depositReward(address user, uint256 amount) external {
        require(msg.sender == owner, "Not owner");
        pendingRewards[user] += amount;
    }

    // VULNERABILITY: Reward amount visible in calldata, front-runnable
    function claimReward() external {
        require(!claimed[msg.sender], "Already claimed");
        uint256 amount = pendingRewards[msg.sender];
        require(amount > 0, "No rewards");
        
        claimed[msg.sender] = true;
        pendingRewards[msg.sender] = 0;
        payable(msg.sender).transfer(amount);
    }

    function getContractBalance() external view returns (uint256) {
        return address(this).balance;
    }

    // Allows the treasury to be funded so claimed rewards can actually be paid
    receive() external payable {}
}