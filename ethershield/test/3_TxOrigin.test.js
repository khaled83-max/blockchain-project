const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("3. tx.origin", function () {
    let vulnerableWallet, fixedWallet, phisher, owner, attacker;

    beforeEach(async function () {
        [owner, attacker] = await ethers.getSigners();

        // Deploy VulnerableWallet
        const VulnerableWallet = await ethers.getContractFactory("VulnerableWallet");
        vulnerableWallet = await VulnerableWallet.deploy();
        await vulnerableWallet.waitForDeployment();

        // Deploy FixedWallet
        const FixedWallet = await ethers.getContractFactory("FixedWallet");
        fixedWallet = await FixedWallet.deploy();
        await fixedWallet.waitForDeployment();
    });

    it("VulnerableWallet: TxOriginPhisher drains wallet via owner call", async function () {
        // Owner deposits 10 ETH into vulnerable wallet
        await vulnerableWallet.deposit({ value: ethers.parseEther("10") });
        expect(await vulnerableWallet.getBalance()).to.equal(ethers.parseEther("10"));

        // Deploy phisher contract targeting vulnerable wallet
        const TxOriginPhisher = await ethers.getContractFactory("TxOriginPhisher");
        phisher = await TxOriginPhisher.deploy(await vulnerableWallet.getAddress());
        await phisher.waitForDeployment();

        // Owner calls phisher.claimAirdrop() - uses tx.origin (owner) to authorize transfer
        await phisher.connect(owner).claimAirdrop();

        // Wallet drained to phisher via tx.origin exploit
        expect(await vulnerableWallet.getBalance()).to.equal(0);
        expect(await phisher.getBalance()).to.equal(ethers.parseEther("10"));
    });

    it("VulnerableWallet: owner can transfer normally", async function () {
        await vulnerableWallet.deposit({ value: ethers.parseEther("10") });
        await vulnerableWallet.connect(owner).executeTransfer(attacker.address, ethers.parseEther("3"));
        expect(await vulnerableWallet.getBalance()).to.equal(ethers.parseEther("7"));
    });

    it("FixedWallet: phisher is blocked (msg.sender used instead of tx.origin)", async function () {
        // Owner deposits 10 ETH into fixed wallet
        await fixedWallet.deposit({ value: ethers.parseEther("10") });
        expect(await fixedWallet.getBalance()).to.equal(ethers.parseEther("10"));

        // Deploy phisher contract targeting fixed wallet
        const TxOriginPhisher = await ethers.getContractFactory("TxOriginPhisher");
        phisher = await TxOriginPhisher.deploy(await fixedWallet.getAddress());
        await phisher.waitForDeployment();

        // Owner calls phisher.claimAirdrop() - but FixedWallet checks msg.sender (phisher), not tx.origin
        await expect(
            phisher.connect(owner).claimAirdrop()
        ).to.be.revertedWith("Not owner");

        // Funds remain safe
        expect(await fixedWallet.getBalance()).to.equal(ethers.parseEther("10"));
    });

    it("FixedWallet: non-owner cannot transfer", async function () {
        await fixedWallet.deposit({ value: ethers.parseEther("10") });
        await expect(
            fixedWallet.connect(attacker).executeTransfer(attacker.address, ethers.parseEther("1"))
        ).to.be.revertedWith("Not owner");
    });
});