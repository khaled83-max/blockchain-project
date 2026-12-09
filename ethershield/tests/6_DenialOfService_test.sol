// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../contracts/vulnerable/VulnerableAuction.sol";
import "../contracts/fixed/FixedAuction.sol";
import "../contracts/attackers/DoSBidder.sol";

contract DenialOfServiceTest {
    VulnerableAuction vulnerableAuction;
    FixedAuction fixedAuction;

    function beforeEach() public {
        vulnerableAuction = new VulnerableAuction();
        fixedAuction = new FixedAuction();
    }

    receive() external payable {}

    // ========== VULNERABLE AUCTION TESTS ==========

    /// #sender: account-0
    /// #value: 1000000000000000000
    function testVulnerableAuction_bid() public payable {
        vulnerableAuction.bid{value: msg.value}();
        Assert.equal(vulnerableAuction.highestBidder(), address(this), "Bidder not set");
        Assert.equal(vulnerableAuction.highestBid(), 1 ether, "Bid amount wrong");
    }

    /// #sender: account-1
    /// #value: 2000000000000000000
    function testVulnerableAuction_higherBid() public payable {
        vulnerableAuction.bid{value: msg.value}();
        Assert.equal(vulnerableAuction.highestBidder(), address(this), "New bidder not set");
        Assert.equal(vulnerableAuction.highestBid(), 2 ether, "New bid amount wrong");
    }

    /// #sender: account-2
    /// #value: 7000000000000000000
    function testVulnerableAuction_dosAttack() public payable {
        // Deploy DoS bidder contract
        DoSBidder dosBidder = new DoSBidder(address(vulnerableAuction));
        
        // DoS bidder becomes highest bidder with 3 ETH (from msg.value)
        dosBidder.becomeHighestBidder{value: 3 ether}();
        Assert.equal(vulnerableAuction.highestBidder(), address(dosBidder), "DoS bidder not set");
        Assert.equal(vulnerableAuction.highestBid(), 3 ether, "DoS bid amount");
        
        // Now honest bidder tries to bid 4 ETH (remaining 4 ETH from msg.value)
        // This will fail because refund to DoS bidder reverts
        bool reverted = false;
        try vulnerableAuction.bid{value: 4 ether}() {
        } catch {
            reverted = true;
        }
        
        Assert.equal(reverted, true, "Honest bid blocked by DoS bidder");
        Assert.equal(vulnerableAuction.highestBidder(), address(dosBidder), "DoS bidder still highest");
        Assert.equal(vulnerableAuction.highestBid(), 3 ether, "Bid amount unchanged");
    }

    // ========== FIXED AUCTION TESTS ==========

    /// #sender: account-3
    /// #value: 1000000000000000000
    function testFixedAuction_bid() public payable {
        fixedAuction.bid{value: msg.value}();
        Assert.equal(fixedAuction.highestBidder(), address(this), "Bidder not set");
        Assert.equal(fixedAuction.highestBid(), 1 ether, "Bid amount wrong");
    }

    /// #sender: account-4
    /// #value: 2000000000000000000
    function testFixedAuction_higherBid() public payable {
        fixedAuction.bid{value: msg.value}();
        Assert.equal(fixedAuction.highestBidder(), address(this), "New bidder not set");
        Assert.equal(fixedAuction.highestBid(), 2 ether, "New bid amount wrong");
    }

    /// #sender: account-3
    /// #value: 3000000000000000000
    function testFixedAuction_withdrawRefund() public payable {
        // Setup: first bid 1 ether, then outbid with 2 ether (total 3 ether <= msg.value)
        fixedAuction.bid{value: 1 ether}();
        fixedAuction.bid{value: 2 ether}();
        
        Assert.equal(fixedAuction.pendingReturns(address(this)), 1 ether, "Refund recorded for first bidder");
        fixedAuction.withdrawRefund();
        Assert.equal(fixedAuction.pendingReturns(address(this)), 0, "Refund withdrawn");
    }

    /// #sender: account-5
    /// #value: 7000000000000000000
    function testFixedAuction_dosAttackFails() public payable {
        // Deploy DoS bidder against FIXED auction
        DoSBidder fixedDosBidder = new DoSBidder(address(fixedAuction));
        
        // DoS bidder becomes highest bidder with 3 ETH
        fixedDosBidder.becomeHighestBidder{value: 3 ether}();
        Assert.equal(fixedAuction.highestBidder(), address(fixedDosBidder), "DoS bidder not set");
        Assert.equal(fixedAuction.highestBid(), 3 ether, "DoS bid amount");
        
        // Honest bidder bids 4 ETH - should SUCCEED with pull pattern
        fixedAuction.bid{value: 4 ether}();
        
        Assert.equal(fixedAuction.highestBidder(), address(this), "Honest bidder should win");
        Assert.equal(fixedAuction.highestBid(), 4 ether, "New bid amount");
        // DoS bidder's refund recorded but NOT pushed
        Assert.equal(fixedAuction.pendingReturns(address(fixedDosBidder)), 3 ether, "Refund recorded");
    }

    /// #sender: account-5
    /// #value: 7000000000000000000
    function testFixedAuction_dosBidderCanWithdrawRefund() public payable {
        // Setup full scenario in one test
        DoSBidder fixedDosBidder = new DoSBidder(address(fixedAuction));
        fixedDosBidder.becomeHighestBidder{value: 3 ether}();
        fixedAuction.bid{value: 4 ether}(); // account-5 outbids
        
        // Now DoS bidder can withdraw their refund (pull pattern)
        // This would be called by the DoS bidder contract, not account-5
        // But we can verify the amount is available
        Assert.equal(fixedAuction.pendingReturns(address(fixedDosBidder)), 3 ether, "Refund available for pull");
        
        // The key point: DoS bidder's malicious receive() doesn't block others
        // because withdrawRefund() is called by the bidder themselves, not pushed
    }
}