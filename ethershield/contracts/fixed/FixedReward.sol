// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title FixedReward
 * @dev FRONT-RUNNING FIX: Commit-Reveal scheme
 * User commits hash(secret + address), then reveals secret to claim.
 * Front-runner cannot claim without knowing the secret.
 */
contract FixedReward {
    mapping(address => uint256) public pendingRewards;
    mapping(address => bytes32) public commitments;
    mapping(address => bool) public revealed;
    address public owner;

    constructor() {
        owner = msg.sender;
    }

    function depositReward(address user, uint256 amount) external {
        require(msg.sender == owner, "Not owner");
        pendingRewards[user] += amount;
    }

    // Step 1: Commit - hash(secret + user address)
    function commit(bytes32 commitment) external {
        require(commitments[msg.sender] == bytes32(0), "Already committed");
        commitments[msg.sender] = commitment;
    }

    // Step 2: Reveal - provide secret, verify, then claim
    function revealAndClaim(bytes32 secret) external {
        require(commitments[msg.sender] != bytes32(0), "No commitment");
        require(!revealed[msg.sender], "Already revealed");
        
        bytes32 expectedCommitment = keccak256(abi.encodePacked(secret, msg.sender));
        require(commitments[msg.sender] == expectedCommitment, "Invalid secret");
        
        uint256 amount = pendingRewards[msg.sender];
        require(amount > 0, "No rewards");
        
        revealed[msg.sender] = true;
        commitments[msg.sender] = bytes32(0);
        pendingRewards[msg.sender] = 0;
        
        payable(msg.sender).transfer(amount);
    }

    function getContractBalance() external view returns (uint256) {
        return address(this).balance;
    }

    // Allows the treasury to be funded so revealed rewards can actually be paid
    receive() external payable {}
}