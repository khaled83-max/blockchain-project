// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "remix_tests.sol";
import "./helpers/TxOriginHelpers.sol";
import "../contracts/vulnerable/VulnerableWallet.sol";
import "../contracts/fixed/FixedWallet.sol";
import "../contracts/attackers/TxOriginPhisher.sol";




/**
 * @title TxOriginTest (Remix Solidity Unit Testing)
 */
contract TxOriginTest {
    // ========== tx.origin (VULNERABLE PATTERN) ==========

    /// #value: 100000000000000000
    function testTxOrigin_phisherDrainsWallet() public payable {
        TxOriginWalletMock wallet = new TxOriginWalletMock();
        wallet.deposit{value: 0.10 ether}();

        Assert.equal(wallet.owner(), tx.origin, "Owner is the EOA running the test");

        PhisherMock phisher = new PhisherMock();
        bool ok = phisher.drain(address(wallet));

        Assert.ok(ok, "Phisher authorized through tx.origin (VULNERABILITY)");
        Assert.equal(wallet.getBalance(), 0, "Wallet drained");
        Assert.equal(address(phisher).balance, 0.10 ether, "Phisher holds the funds");
    }

    // ========== msg.sender (FIXED PATTERN) ==========

    /// #value: 100000000000000000
    function testMsgSender_phisherBlocked() public payable {
        MsgSenderWalletMock wallet = new MsgSenderWalletMock();
        wallet.deposit{value: 0.10 ether}();

        PhisherMock phisher = new PhisherMock();
        bool ok = phisher.drain(address(wallet));

        Assert.ok(!ok, "Phisher rejected by msg.sender check");
        Assert.equal(wallet.getBalance(), 0.10 ether, "Funds stay in the wallet");
    }

    // ========== REAL LAB CONTRACTS ==========

    function testVulnerableWallet_ownerIsDeployer() public {
        VulnerableWallet wallet = new VulnerableWallet();
        Assert.equal(wallet.owner(), address(this), "Owner is the test contract");
    }

    /// #value: 100000000000000000
    function testFixedWallet_blocksRealPhisher() public payable {
        FixedWallet wallet = new FixedWallet();
        wallet.deposit{value: 0.10 ether}();

        TxOriginPhisher phisher = new TxOriginPhisher(address(wallet));

        bool reverted = false;
        try phisher.claimAirdrop() {
        } catch {
            reverted = true;
        }

        Assert.ok(reverted, "msg.sender check blocks the phisher");
        Assert.equal(wallet.getBalance(), 0.10 ether, "Funds safe");
    }
}
