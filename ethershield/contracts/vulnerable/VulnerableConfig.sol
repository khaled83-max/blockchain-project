// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title VulnerableConfig
 * @dev ACCESS CONTROL VULNERABILITY
 * Missing role validation on critical functions allows any caller
 * to change protocol parameters or withdraw funds.
 */
contract VulnerableConfig {
    address public owner;
    uint256 public protocolFee;
    address public feeRecipient;
    bool public paused;

    constructor() {
        owner = msg.sender;
        protocolFee = 100; // 1%
        feeRecipient = msg.sender;
    }

    // VULNERABILITY: No access control - anyone can call
    function setProtocolFee(uint256 newFee) external {
        protocolFee = newFee;
    }

    // VULNERABILITY: No access control - anyone can call
    function setFeeRecipient(address newRecipient) external {
        feeRecipient = newRecipient;
    }

    // VULNERABILITY: No access control - anyone can pause/unpause
    function setPaused(bool newPaused) external {
        paused = newPaused;
    }

    // VULNERABILITY: No access control - anyone can withdraw
    function withdrawAll() external payable {
        payable(msg.sender).transfer(address(this).balance);
    }

    function getOwner() external view returns (address) {
        return owner;
    }
}