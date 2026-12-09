// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title VulnerableAuction
 * @dev DENIAL OF SERVICE (PUSH PAYMENT) VULNERABILITY
 * Refunding the previous highest bidder via push payment can fail
 * if the bidder is a contract that reverts on receive(), blocking
 * all future bids.
 */
contract VulnerableAuction {
    address public owner;
    address public highestBidder;
    uint256 public highestBid;
    bool public ended;

    constructor() {
        owner = msg.sender;
    }

    function bid() external payable {
        require(!ended, "Auction ended");
        require(msg.value > highestBid, "Bid too low");

        // VULNERABILITY: Push payment to previous bidder can fail
        if (highestBidder != address(0)) {
            payable(highestBidder).transfer(highestBid);
        }

        highestBidder = msg.sender;
        highestBid = msg.value;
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