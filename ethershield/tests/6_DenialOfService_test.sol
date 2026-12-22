// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "remix_tests.sol";
import "../contracts/vulnerable/VulnerableAuction.sol";
import "../contracts/fixed/FixedAuction.sol";
import "../contracts/attackers/DoSBidder.sol";

/**
 * @title DenialOfServiceTest (Remix Solidity Unit Testing)
 */
contract DenialOfServiceTest {
    /// @dev Accept ETH refunds/withdrawals from the contracts under test
    receive() external payable {}

    // ========== VULNERABLE AUCTION ==========

    /// #value: 10000000000000000
    function testVulnerableAuction_bid() public payable {
        VulnerableAuction auction = new VulnerableAuction();
        auction.bid{value: 0.01 ether}();

        Assert.equal(auction.highestBidder(), address(this), "Bidder not set");
        Assert.equal(auction.highestBid(), 0.01 ether, "Bid amount wrong");
    }

    /// #value: 70000000000000000
    function testVulnerableAuction_dosBricksBidding() public payable {
        VulnerableAuction auction = new VulnerableAuction();
        DoSBidder dosBidder = new DoSBidder(address(auction));

        // Malicious bidder takes the lead
        dosBidder.becomeHighestBidder{value: 0.03 ether}();
        Assert.equal(auction.highestBidder(), address(dosBidder), "DoS bidder not highest");
        Assert.equal(auction.highestBid(), 0.03 ether, "DoS bid amount wrong");

        // Any honest bid must refund the DoS bidder -> receive() reverts
        bool reverted = false;
        try auction.bid{value: 0.04 ether}() {
        } catch {
            reverted = true;
        }

        Assert.ok(reverted, "Honest bid blocked (VULNERABILITY)");
        Assert.equal(auction.highestBidder(), address(dosBidder), "DoS bidder still highest");
        Assert.equal(auction.highestBid(), 0.03 ether, "Bid amount unchanged");
    }

    // ========== FIXED AUCTION ==========

    /// #value: 10000000000000000
    function testFixedAuction_bid() public payable {
        FixedAuction auction = new FixedAuction();
        auction.bid{value: 0.01 ether}();

        Assert.equal(auction.highestBidder(), address(this), "Bidder not set");
        Assert.equal(auction.highestBid(), 0.01 ether, "Bid amount wrong");
    }

    /// #value: 30000000000000000
    function testFixedAuction_outbidRecordsRefund() public payable {
        FixedAuction auction = new FixedAuction();

        // First bid comes from this test contract
        auction.bid{value: 0.01 ether}();
        // Second bid (2 ETH) outbids it
        auction.bid{value: 0.02 ether}();

        Assert.equal(auction.highestBid(), 0.02 ether, "Highest bid wrong");
        Assert.equal(auction.pendingReturns(address(this)), 0.01 ether, "Refund recorded, not pushed");
    }

    /// #value: 70000000000000000
    function testFixedAuction_dosBidderCannotBlockBidding() public payable {
        FixedAuction auction = new FixedAuction();
        DoSBidder dosBidder = new DoSBidder(address(auction));

        dosBidder.becomeHighestBidder{value: 0.03 ether}();
        Assert.equal(auction.highestBidder(), address(dosBidder), "DoS bidder not highest");

        // Honest bid succeeds: the refund is only recorded, never pushed
        auction.bid{value: 0.04 ether}();

        Assert.equal(auction.highestBidder(), address(this), "Honest bidder wins");
        Assert.equal(auction.highestBid(), 0.04 ether, "New bid amount wrong");
        Assert.equal(auction.pendingReturns(address(dosBidder)), 0.03 ether, "Refund owed to DoS bidder");
    }

    /// #value: 40000000000000000
    function testFixedAuction_winnerWithdrawsAfterEnd() public payable {
        FixedAuction auction = new FixedAuction();
        auction.bid{value: 0.04 ether}();

        // Owner (this test contract) ends the auction
        auction.endAuction();

        uint256 before = address(this).balance;
        auction.withdraw();
        uint256 afterBal = address(this).balance;

        Assert.equal(afterBal, before + 0.04 ether, "Winner refunded via pull");
        Assert.equal(auction.getBalance(), 0, "Auction emptied");
    }
}
