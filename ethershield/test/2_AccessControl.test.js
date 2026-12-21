const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("2. Access Control", function () {
    let vulnerableConfig, fixedConfig, owner, attacker;

    beforeEach(async function () {
        [owner, attacker] = await ethers.getSigners();

        // Deploy VulnerableConfig
        const VulnerableConfig = await ethers.getContractFactory("VulnerableConfig");
        vulnerableConfig = await VulnerableConfig.deploy();
        await vulnerableConfig.waitForDeployment();

        // Deploy FixedConfig
        const FixedConfig = await ethers.getContractFactory("FixedConfig");
        fixedConfig = await FixedConfig.deploy();
        await fixedConfig.waitForDeployment();
    });

    it("VulnerableConfig: non-owner can change protocol fee", async function () {
        // Anyone can call setProtocolFee - VULNERABILITY
        await vulnerableConfig.connect(attacker).setProtocolFee(500);
        expect(await vulnerableConfig.protocolFee()).to.equal(500);
    });

    it("VulnerableConfig: non-owner can change fee recipient", async function () {
        await vulnerableConfig.connect(attacker).setFeeRecipient(attacker.address);
        expect(await vulnerableConfig.feeRecipient()).to.equal(attacker.address);
    });

    it("VulnerableConfig: non-owner can pause/unpause", async function () {
        await vulnerableConfig.connect(attacker).setPaused(true);
        expect(await vulnerableConfig.paused()).to.equal(true);

        await vulnerableConfig.connect(attacker).setPaused(false);
        expect(await vulnerableConfig.paused()).to.equal(false);
    });

    it("VulnerableConfig: non-owner can withdraw all funds", async function () {
        // Anyone can call withdrawAll - VULNERABILITY (no onlyOwner check)
        await vulnerableConfig.connect(attacker).withdrawAll();
    });

    it("FixedConfig: non-owner CANNOT change protocol fee", async function () {
        await expect(
            fixedConfig.connect(attacker).setProtocolFee(500)
        ).to.be.revertedWith("Not owner");
    });

    it("FixedConfig: non-owner CANNOT change fee recipient", async function () {
        await expect(
            fixedConfig.connect(attacker).setFeeRecipient(attacker.address)
        ).to.be.revertedWith("Not owner");
    });

    it("FixedConfig: non-owner CANNOT pause", async function () {
        await expect(
            fixedConfig.connect(attacker).setPaused(true)
        ).to.be.revertedWith("Not owner");
    });

    it("FixedConfig: non-owner CANNOT withdraw all funds", async function () {
        await expect(
            fixedConfig.connect(attacker).withdrawAll()
        ).to.be.revertedWith("Not owner");
    });

    it("FixedConfig: owner can change settings", async function () {
        await fixedConfig.connect(owner).setProtocolFee(200);
        await fixedConfig.connect(owner).setFeeRecipient(attacker.address);
        await fixedConfig.connect(owner).setPaused(true);

        expect(await fixedConfig.protocolFee()).to.equal(200);
        expect(await fixedConfig.feeRecipient()).to.equal(attacker.address);
        expect(await fixedConfig.paused()).to.equal(true);
    });
});