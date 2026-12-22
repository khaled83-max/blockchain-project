// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "remix_tests.sol";
import "./helpers/AccessControlHelpers.sol";
import "../contracts/vulnerable/VulnerableConfig.sol";
import "../contracts/fixed/FixedConfig.sol";


/**
 * @title AccessControlTest (Remix Solidity Unit Testing)
 */
contract AccessControlTest {
    // ========== VULNERABLE CONFIG ==========

    function testVulnerableConfig_ownerIsDeployer() public {
        VulnerableConfig config = new VulnerableConfig();
        Assert.equal(config.getOwner(), address(this), "Owner should be the deployer");
    }

    function testVulnerableConfig_nonOwnerCanChangeFee() public {
        VulnerableConfig config = new VulnerableConfig();
        ExternalCaller attacker = new ExternalCaller();

        bool ok = attacker.call(
            address(config),
            abi.encodeWithSignature("setProtocolFee(uint256)", uint256(500))
        );

        Assert.ok(ok, "Non-owner call should succeed (VULNERABILITY)");
        Assert.equal(config.protocolFee(), 500, "Fee changed by non-owner");
    }

    function testVulnerableConfig_nonOwnerCanChangeRecipient() public {
        VulnerableConfig config = new VulnerableConfig();
        ExternalCaller attacker = new ExternalCaller();

        bool ok = attacker.call(
            address(config),
            abi.encodeWithSignature("setFeeRecipient(address)", address(attacker))
        );

        Assert.ok(ok, "Non-owner call should succeed (VULNERABILITY)");
        Assert.equal(config.feeRecipient(), address(attacker), "Recipient changed by non-owner");
    }

    function testVulnerableConfig_nonOwnerCanPause() public {
        VulnerableConfig config = new VulnerableConfig();
        ExternalCaller attacker = new ExternalCaller();

        bool ok = attacker.call(
            address(config),
            abi.encodeWithSignature("setPaused(bool)", true)
        );

        Assert.ok(ok, "Non-owner call should succeed (VULNERABILITY)");
        Assert.ok(config.paused(), "Paused by non-owner");
    }

    /// #value: 50000000000000000
    function testVulnerableConfig_nonOwnerCanWithdraw() public payable {
        VulnerableConfig config = new VulnerableConfig();
        ExternalCaller attacker = new ExternalCaller();

        // withdrawAll() is payable: the 5 ETH lands in the config and is then
        // pushed straight to the unprivileged caller.
        bool ok = attacker.call{value: 0.05 ether}(
            address(config),
            abi.encodeWithSignature("withdrawAll()")
        );

        Assert.ok(ok, "Non-owner withdrawal should succeed (VULNERABILITY)");
        Assert.equal(address(attacker).balance, 0.05 ether, "Attacker received the funds");
        Assert.equal(address(config).balance, 0, "Config drained");
    }

    // ========== FIXED CONFIG ==========

    function testFixedConfig_ownerIsDeployer() public {
        FixedConfig config = new FixedConfig();
        Assert.equal(config.owner(), address(this), "Owner should be the deployer");
    }

    function testFixedConfig_nonOwnerCannotChangeFee() public {
        FixedConfig config = new FixedConfig();
        ExternalCaller attacker = new ExternalCaller();

        bool ok = attacker.call(
            address(config),
            abi.encodeWithSignature("setProtocolFee(uint256)", uint256(500))
        );

        Assert.ok(!ok, "Non-owner must be rejected");
        Assert.equal(config.protocolFee(), 100, "Fee unchanged");
    }

    function testFixedConfig_nonOwnerCannotChangeRecipient() public {
        FixedConfig config = new FixedConfig();
        ExternalCaller attacker = new ExternalCaller();

        bool ok = attacker.call(
            address(config),
            abi.encodeWithSignature("setFeeRecipient(address)", address(attacker))
        );

        Assert.ok(!ok, "Non-owner must be rejected");
        Assert.equal(config.feeRecipient(), address(this), "Recipient unchanged");
    }

    function testFixedConfig_nonOwnerCannotPause() public {
        FixedConfig config = new FixedConfig();
        ExternalCaller attacker = new ExternalCaller();

        bool ok = attacker.call(
            address(config),
            abi.encodeWithSignature("setPaused(bool)", true)
        );

        Assert.ok(!ok, "Non-owner must be rejected");
        Assert.ok(!config.paused(), "Contract still unpaused");
    }

    /// #value: 10000000000000000
    function testFixedConfig_nonOwnerCannotWithdraw() public payable {
        FixedConfig config = new FixedConfig();
        ExternalCaller attacker = new ExternalCaller();

        bool ok = attacker.call{value: 0.01 ether}(
            address(config),
            abi.encodeWithSignature("withdrawAll()")
        );

        Assert.ok(!ok, "Non-owner must be rejected");
        Assert.equal(address(config).balance, 0, "Nothing was withdrawn");
    }

    function testFixedConfig_ownerCanChangeSettings() public {
        FixedConfig config = new FixedConfig();

        config.setProtocolFee(200);
        config.setFeeRecipient(address(this));
        config.setPaused(true);

        Assert.equal(config.protocolFee(), 200, "Owner can change fee");
        Assert.equal(config.feeRecipient(), address(this), "Owner can change recipient");
        Assert.ok(config.paused(), "Owner can pause");
    }
}
