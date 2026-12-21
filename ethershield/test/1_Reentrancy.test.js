const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("1. Reentrancy", function () {
    let vulnerableVault, fixedVault, attacker, owner, attackerSigner;

    beforeEach(async function () {
        [owner, attackerSigner] = await ethers.getSigners();

        // Deploy VulnerableVault
        const VulnerableVault = await ethers.getContractFactory("VulnerableVault");
        vulnerableVault = await VulnerableVault.deploy();
        await vulnerableVault.waitForDeployment();

        // Deploy FixedVault
        const FixedVault = await ethers.getContractFactory("FixedVault");
        fixedVault = await FixedVault.deploy();
        await fixedVault.waitForDeployment();

        // Deploy ReentrancyAttacker targeting VulnerableVault
        const ReentrancyAttacker = await ethers.getContractFactory("ReentrancyAttacker");
        attacker = await ReentrancyAttacker.deploy(await vulnerableVault.getAddress());
        await attacker.waitForDeployment();
    });

    it("VulnerableVault: attacker drains the vault via reentrancy", async function () {
        // Owner deposits 10 ETH into the vault
        await vulnerableVault.deposit({ value: ethers.parseEther("10") });
        expect(await vulnerableVault.getBalance()).to.equal(ethers.parseEther("10"));

        // Attacker deposits 3 ETH, then calls withdraw(1 ETH) ONCE.
        // receive() re-enters twice, so a single call pays out 3 ETH.
        await attacker.connect(attackerSigner).attack(ethers.parseEther("1"), {
            value: ethers.parseEther("3"),
        });

        // Reentrancy happened: 2 nested withdrawals on top of the original one
        expect(await attacker.reentryAttempts()).to.equal(2);
        expect(await attacker.reentriesSucceeded()).to.equal(2);

        // Attacker's own deposit was fully withdrawn (3 ETH out for one 1 ETH call)
        expect(await attacker.getBalance()).to.equal(ethers.parseEther("3"));

        // The owner's 10 ETH stayed untouched only because the re-entry cap
        // stopped the attack; without a cap it would be drained.
        expect(await vulnerableVault.getBalance()).to.equal(ethers.parseEther("10"));
    });

    it("VulnerableVault: balance is debited only AFTER the ETH leaves (stale state)", async function () {
        await vulnerableVault.deposit({ value: ethers.parseEther("10") });

        await attacker.connect(attackerSigner).attack(ethers.parseEther("1"), {
            value: ethers.parseEther("3"),
        });

        // 1 ETH had already been sent to the attacker when receive() ran, yet the
        // vault still reported the full 3 ETH deposit - the state update had not
        // happened yet. That stale balance is what makes the re-entry possible.
        expect(await attacker.balanceSeenDuringCallback()).to.equal(ethers.parseEther("3"));

        // Only after every nested call unwinds is the balance finally debited.
        expect(await vulnerableVault.balances(await attacker.getAddress())).to.equal(0);
    });

    it("FixedVault: reentrancy is blocked (Check-Effects-Interactions + nonReentrant)", async function () {
        // Deploy a new attacker targeting FixedVault
        const ReentrancyAttacker = await ethers.getContractFactory("ReentrancyAttacker");
        const fixedAttacker = await ReentrancyAttacker.deploy(await fixedVault.getAddress());
        await fixedAttacker.waitForDeployment();

        // Owner deposits 10 ETH into fixed vault
        await fixedVault.deposit({ value: ethers.parseEther("10") });
        expect(await fixedVault.getBalance()).to.equal(ethers.parseEther("10"));

        // The attacker still tries to re-enter, but nonReentrant reverts
        await fixedAttacker.connect(attackerSigner).attack(ethers.parseEther("1"), {
            value: ethers.parseEther("3"),
        });

        // Re-entry was attempted once and blocked every time
        expect(await fixedAttacker.reentryAttempts()).to.equal(1);
        expect(await fixedAttacker.reentriesSucceeded()).to.equal(0);

        // Only the single 1 ETH withdrawal succeeded: 10 + 3 - 1 = 12 ETH
        expect(await fixedVault.getBalance()).to.equal(ethers.parseEther("12"));
        expect(await fixedAttacker.getBalance()).to.equal(ethers.parseEther("1"));
    });
});
