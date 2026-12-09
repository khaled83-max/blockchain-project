// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title FixedAuction
 * @dev DOS FIX: Pull payment pattern instead of push payment
 * Bidders withdraw their own refunds - a malicious bidder cannot block others.
 */
contract FixedAuction {
    address public owner;
    address public highestBidder;
    uint256 public highestBid;
    mapping(address => uint256) public pendingReturns;
    bool public ended;

    constructor() {
        owner = msg.sender;
    }

    function bid() external payable {
        require(!ended, "Auction ended");
        require(msg.value > highestBid, "Bid too low");

        // FIX: Pull pattern - record refund, don't push
        if (highestBidder != address(0)) {
            pendingReturns[highestBidder] += highestBid;
        }

        highestBidder = msg.sender;
        highestBid = msg.value;
    }

    // FIX: Users withdraw their own refunds
    function withdrawRefund() external {
        uint256 amount = pendingReturns[msg.sender];
        require(amount > 0, "No refund");
        
        pendingReturns[msg.sender] = 0;
        payable(msg.sender).transfer(amount);
    }

    function endAuction() external {
        require(msg.sender == owner, "Not owner");
        require(!ended, "Already ended");
        ended = true;
    }

    function withdraw() external {
        require(ended, "Auction not ended");
        require(msg.sender == highestBidder, "Not winner");
        payable(msg.sender).transfer(highestBid);
    }

    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }
}