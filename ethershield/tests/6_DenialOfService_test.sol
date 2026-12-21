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

    /// #value: 1 ether
    function testVulnerableAuction_bid() public payable {
        VulnerableAuction auction = new VulnerableAuction();
        auction.bid{value: 1 ether}();

        Assert.equal(auction.highestBidder(), address(this), "Bidder not set");
        Assert.equal(auction.highestBid(), 1 ether, "Bid amount wrong");
    }

    /// #value: 7 ether
    function testVulnerableAuction_dosBricksBidding() public payable {
        VulnerableAuction auction = new VulnerableAuction();
        DoSBidder dosBidder = new DoSBidder(address(auction));

        // Malicious bidder takes the lead
        dosBidder.becomeHighestBidder{value: 3 ether}();
        Assert.equal(auction.highestBidder(), address(dosBidder), "DoS bidder not highest");
        Assert.equal(auction.highestBid(), 3 ether, "DoS bid amount wrong");

        // Any honest bid must refund the DoS bidder -> receive() reverts
        bool reverted = false;
        try auction.bid{value: 4 ether}() {
        } catch {
            reverted = true;
        }

        Assert.ok(reverted, "Honest bid blocked (VULNERABILITY)");
        Assert.equal(auction.highestBidder(), address(dosBidder), "DoS bidder still highest");
        Assert.equal(auction.highestBid(), 3 ether, "Bid amount unchanged");
    }

    // ========== FIXED AUCTION ==========

    /// #value: 1 ether
    function testFixedAuction_bid() public payable {
        FixedAuction auction = new FixedAuction();
        auction.bid{value: 1 ether}();

        Assert.equal(auction.highestBidder(), address(this), "Bidder not set");
        Assert.equal(auction.highestBid(), 1 ether, "Bid amount wrong");
    }

    /// #value: 3 ether
    function testFixedAuction_outbidRecordsRefund() public payable {
        FixedAuction auction = new FixedAuction();

        // First bid comes from this test contract
        auction.bid{value: 1 ether}();
        // Second bid (2 ETH) outbids it
        auction.bid{value: 2 ether}();

        Assert.equal(auction.highestBid(), 2 ether, "Highest bid wrong");
        Assert.equal(auction.pendingReturns(address(this)), 1 ether, "Refund recorded, not pushed");
    }

    /// #value: 7 ether
    function testFixedAuction_dosBidderCannotBlockBidding() public payable {
        FixedAuction auction = new FixedAuction();
        DoSBidder dosBidder = new DoSBidder(address(auction));

        dosBidder.becomeHighestBidder{value: 3 ether}();
        Assert.equal(auction.highestBidder(), address(dosBidder), "DoS bidder not highest");

        // Honest bid succeeds: the refund is only recorded, never pushed
        auction.bid{value: 4 ether}();

        Assert.equal(auction.highestBidder(), address(this), "Honest bidder wins");
        Assert.equal(auction.highestBid(), 4 ether, "New bid amount wrong");
        Assert.equal(auction.pendingReturns(address(dosBidder)), 3 ether, "Refund owed to DoS bidder");
    }

    /// #value: 4 ether
    function testFixedAuction_winnerWithdrawsAfterEnd() public payable {
        FixedAuction auction = new FixedAuction();
        auction.bid{value: 4 ether}();

        // Owner (this test contract) ends the auction
        auction.endAuction();

        uint256 before = address(this).balance;
        auction.withdraw();
        uint256 afterBal = address(this).balance;

        Assert.equal(afterBal, before + 4 ether, "Winner refunded via pull");
        Assert.equal(auction.getBalance(), 0, "Auction emptied");
    }
}
