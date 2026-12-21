// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "remix_tests.sol";
import "../contracts/vulnerable/VulnerableWallet.sol";
import "../contracts/fixed/FixedWallet.sol";
import "../contracts/attackers/TxOriginPhisher.sol";

/**
 * @dev A Remix unit-test contract can only call other contracts from its own
 *      address - it can never be an EOA. That makes tx.origin contracts
 *      impossible to drive directly: VulnerableWallet stores msg.sender (the
 *      test contract) as owner, while tx.origin is always the EOA running the
 *      test, so the two can never match.
 *
 *      These mocks mirror the exact authorization check of the lab contracts
 *      but take tx.origin as the owner, which makes the difference observable.
 */
contract TxOriginWalletMock {
    address public owner;

    constructor() {
        owner = tx.origin; // the EOA running the test
    }

    function deposit() external payable {}

    function executeTransfer(address payable to, uint256 amount) external {
        require(tx.origin == owner, "Not owner"); // same check as VulnerableWallet
        to.transfer(amount);
    }

    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }
}

contract MsgSenderWalletMock {
    address public owner;

    constructor() {
        owner = tx.origin;
    }

    function deposit() external payable {}

    function executeTransfer(address payable to, uint256 amount) external {
        require(msg.sender == owner, "Not owner"); // same check as FixedWallet
        to.transfer(amount);
    }

    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }
}

/// @dev Malicious contract: the wallet sees a legitimate owner-initiated call.
contract PhisherMock {
    function drain(address wallet) external returns (bool ok) {
        (ok, ) = wallet.call(
            abi.encodeWithSignature(
                "executeTransfer(address,uint256)",
                address(this),
                address(wallet).balance
            )
        );
    }

    receive() external payable {}
}

/**
 * @title TxOriginTest (Remix Solidity Unit Testing)
 */
contract TxOriginTest {
    // ========== tx.origin (VULNERABLE PATTERN) ==========

    /// #value: 10 ether
    function testTxOrigin_phisherDrainsWallet() public payable {
        TxOriginWalletMock wallet = new TxOriginWalletMock();
        wallet.deposit{value: 10 ether}();

        Assert.equal(wallet.owner(), tx.origin, "Owner is the EOA running the test");

        PhisherMock phisher = new PhisherMock();
        bool ok = phisher.drain(address(wallet));

        Assert.ok(ok, "Phisher authorized through tx.origin (VULNERABILITY)");
        Assert.equal(wallet.getBalance(), 0, "Wallet drained");
        Assert.equal(address(phisher).balance, 10 ether, "Phisher holds the funds");
    }

    // ========== msg.sender (FIXED PATTERN) ==========

    /// #value: 10 ether
    function testMsgSender_phisherBlocked() public payable {
        MsgSenderWalletMock wallet = new MsgSenderWalletMock();
        wallet.deposit{value: 10 ether}();

        PhisherMock phisher = new PhisherMock();
        bool ok = phisher.drain(address(wallet));

        Assert.ok(!ok, "Phisher rejected by msg.sender check");
        Assert.equal(wallet.getBalance(), 10 ether, "Funds stay in the wallet");
    }

    // ========== REAL LAB CONTRACTS ==========

    function testVulnerableWallet_ownerIsDeployer() public {
        VulnerableWallet wallet = new VulnerableWallet();
        Assert.equal(wallet.owner(), address(this), "Owner is the test contract");
    }

    /// #value: 10 ether
    function testFixedWallet_blocksRealPhisher() public payable {
        FixedWallet wallet = new FixedWallet();
        wallet.deposit{value: 10 ether}();

        TxOriginPhisher phisher = new TxOriginPhisher(address(wallet));

        bool reverted = false;
        try phisher.claimAirdrop() {
        } catch {
            reverted = true;
        }

        Assert.ok(reverted, "msg.sender check blocks the phisher");
        Assert.equal(wallet.getBalance(), 10 ether, "Funds safe");
    }
}
