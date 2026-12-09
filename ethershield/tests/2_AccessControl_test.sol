// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../contracts/vulnerable/VulnerableConfig.sol";
import "../contracts/fixed/FixedConfig.sol";

contract AccessControlTest {
    VulnerableConfig vulnerableConfig;
    FixedConfig fixedConfig;

    function beforeEach() public {
        vulnerableConfig = new VulnerableConfig();
        fixedConfig = new FixedConfig();
    }

    receive() external payable {}

    // ========== VULNERABLE CONFIG TESTS ==========

    /// #sender: account-0
    function testVulnerableConfig_initialOwner() public {
        Assert.equal(vulnerableConfig.getOwner(), address(this), "Owner mismatch");
    }

    /// #sender: account-1
    function testVulnerableConfig_unauthorizedSetFee() public {
        // Anyone can change protocol fee - VULNERABILITY
        vulnerableConfig.setProtocolFee(500);
        Assert.equal(vulnerableConfig.protocolFee(), 500, "Fee changed by non-owner");
    }

    /// #sender: account-2
    function testVulnerableConfig_unauthorizedSetRecipient() public {
        // Anyone can change fee recipient - VULNERABILITY
        address newRecipient = TestsAccounts.getAccount(2);
        vulnerableConfig.setFeeRecipient(newRecipient);
        Assert.equal(vulnerableConfig.feeRecipient(), newRecipient, "Recipient changed by non-owner");
    }

    /// #sender: account-3
    function testVulnerableConfig_unauthorizedPause() public {
        // Anyone can pause/unpause - VULNERABILITY
        vulnerableConfig.setPaused(true);
        Assert.equal(vulnerableConfig.paused(), true, "Paused by non-owner");
        
        vulnerableConfig.setPaused(false);
        Assert.equal(vulnerableConfig.paused(), false, "Unpaused by non-owner");
    }

    /// #sender: account-4
    /// #value: 5000000000000000000
    function testVulnerableConfig_unauthorizedWithdraw() public payable {
        // Anyone can withdraw all funds - VULNERABILITY
        vulnerableConfig.withdrawAll{value: msg.value}();
        Assert.equal(vulnerableConfig.getOwner(), address(this), "Owner unchanged");
        Assert.equal(address(vulnerableConfig).balance, 0, "Funds withdrawn");
    }

    // ========== FIXED CONFIG TESTS ==========

    /// #sender: account-5
    function testFixedConfig_initialOwner() public {
        Assert.equal(fixedConfig.owner(), address(this), "Owner mismatch");
    }

    /// #sender: account-6
    function testFixedConfig_unauthorizedSetFee_reverts() public {
        fixedConfig.transferOwnership(TestsAccounts.getAccount(5));
        bool reverted = false;
        try fixedConfig.setProtocolFee(500) {
        } catch {
            reverted = true;
        }
        Assert.equal(reverted, true, "Non-owner should not change fee");
        Assert.equal(fixedConfig.protocolFee(), 100, "Fee unchanged");
    }

    /// #sender: account-7
    function testFixedConfig_unauthorizedSetRecipient_reverts() public {
        fixedConfig.transferOwnership(TestsAccounts.getAccount(5));
        bool reverted = false;
        try fixedConfig.setFeeRecipient(TestsAccounts.getAccount(7)) {
        } catch {
            reverted = true;
        }
        Assert.equal(reverted, true, "Non-owner should not change recipient");
    }

    /// #sender: account-8
    function testFixedConfig_unauthorizedPause_reverts() public {
        fixedConfig.transferOwnership(TestsAccounts.getAccount(5));
        bool reverted = false;
        try fixedConfig.setPaused(true) {
        } catch {
            reverted = true;
        }
        Assert.equal(reverted, true, "Non-owner should not pause");
    }

    /// #sender: account-9
    function testFixedConfig_unauthorizedWithdraw_reverts() public {
        fixedConfig.transferOwnership(TestsAccounts.getAccount(5));
        bool reverted = false;
        try fixedConfig.withdrawAll() {
        } catch {
            reverted = true;
        }
        Assert.equal(reverted, true, "Non-owner should not withdraw");
    }

    /// #sender: account-5
    function testFixedConfig_ownerCanChangeSettings() public {
        address newRecipient = TestsAccounts.getAccount(6);
        fixedConfig.setProtocolFee(200);
        fixedConfig.setFeeRecipient(newRecipient);
        fixedConfig.setPaused(true);
        
        Assert.equal(fixedConfig.protocolFee(), 200, "Owner can change fee");
        Assert.equal(fixedConfig.feeRecipient(), newRecipient, "Owner can change recipient");
        Assert.equal(fixedConfig.paused(), true, "Owner can pause");
    }
}