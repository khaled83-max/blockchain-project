// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title FixedConfig
 * @dev ACCESS CONTROL FIX: Ownable pattern with onlyOwner modifier
 * All privileged functions restricted to owner.
 */
contract FixedConfig {
    address public owner;
    uint256 public protocolFee;
    address public feeRecipient;
    bool public paused;

    constructor() {
        owner = msg.sender;
        protocolFee = 100;
        feeRecipient = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    function setProtocolFee(uint256 newFee) external onlyOwner {
        require(newFee <= 1000, "Fee too high"); // Max 10%
        protocolFee = newFee;
    }

    function setFeeRecipient(address newRecipient) external onlyOwner {
        require(newRecipient != address(0), "Zero address");
        feeRecipient = newRecipient;
    }

    function setPaused(bool newPaused) external onlyOwner {
        paused = newPaused;
    }

    function withdrawAll() external onlyOwner {
        payable(owner).transfer(address(this).balance);
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "Zero address");
        owner = newOwner;
    }
}