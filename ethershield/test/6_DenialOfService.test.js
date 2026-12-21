const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("6. Denial of Service (Push Payment)", function () {
    let vulnerableAuction, fixedAuction, dosBidder, owner, honestBidder;

    beforeEach(async function () {
        [owner, honestBidder] = await ethers.getSigners();

        // Deploy VulnerableAuction
        const VulnerableAuction = await ethers.getContractFactory("VulnerableAuction");
        vulnerableAuction = await VulnerableAuction.deploy();
        await vulnerableAuction.waitForDeployment();

        // Deploy FixedAuction
        const FixedAuction = await ethers.getContractFactory("FixedAuction");
        fixedAuction = await FixedAuction.deploy();
        await fixedAuction.waitForDeployment();

        // Deploy DoSBidder targeting VulnerableAuction
        const DoSBidder = await ethers.getContractFactory("DoSBidder");
        dosBidder = await DoSBidder.deploy(await vulnerableAuction.getAddress());
        await dosBidder.waitForDeployment();
    });

    it("VulnerableAuction: DoSBidder bricks the auction via push payment", async function () {
        // DoSBidder becomes highest bidder with 3 ETH
        await dosBidder.becomeHighestBidder({ value: ethers.parseEther("3") });
        expect(await vulnerableAuction.highestBidder()).to.equal(await dosBidder.getAddress());
        expect(await vulnerableAuction.highestBid()).to.equal(ethers.parseEther("3"));

        // Honest bidder tries to bid 4 ETH - fails because refund to DoSBidder reverts
        await expect(
            vulnerableAuction.connect(honestBidder).bid({ value: ethers.parseEther("4") })
        ).to.be.reverted;

        // DoSBidder remains highest bidder
        expect(await vulnerableAuction.highestBidder()).to.equal(await dosBidder.getAddress());
        expect(await vulnerableAuction.highestBid()).to.equal(ethers.parseEther("3"));
    });

    it("VulnerableAuction: normal bidding works without DoS bidder", async function () {
        // Deploy a fresh auction without DoS bidder
        const VulnerableAuction = await ethers.getContractFactory("VulnerableAuction");
        const cleanAuction = await VulnerableAuction.deploy();
        await cleanAuction.waitForDeployment();

        // Honest bidder bids 1 ETH
        await cleanAuction.connect(honestBidder).bid({ value: ethers.parseEther("1") });
        expect(await cleanAuction.highestBidder()).to.equal(honestBidder.address);
        expect(await cleanAuction.highestBid()).to.equal(ethers.parseEther("1"));

        // Another bidder bids 2 ETH - refund to first bidder succeeds (EOA, not contract)
        await cleanAuction.bid({ value: ethers.parseEther("2") });
        expect(await cleanAuction.highestBidder()).to.equal(owner.address); // deployer is the second bidder
        expect(await cleanAuction.highestBid()).to.equal(ethers.parseEther("2"));
    });

    it("FixedAuction: DoS bidder does NOT block honest bids (pull-over-push)", async function () {
        // Deploy a new DoSBidder targeting FixedAuction
        const DoSBidder = await ethers.getContractFactory("DoSBidder");
        const fixedDosBidder = await DoSBidder.deploy(await fixedAuction.getAddress());
        await fixedDosBidder.waitForDeployment();

        // DoSBidder becomes highest bidder with 3 ETH
        await fixedDosBidder.becomeHighestBidder({ value: ethers.parseEther("3") });
        expect(await fixedAuction.highestBidder()).to.equal(await fixedDosBidder.getAddress());
        expect(await fixedAuction.highestBid()).to.equal(ethers.parseEther("3"));

        // Honest bidder bids 4 ETH - SUCCEEDS with pull pattern (no push refund)
        await fixedAuction.connect(honestBidder).bid({ value: ethers.parseEther("4") });
        expect(await fixedAuction.highestBidder()).to.equal(honestBidder.address);
        expect(await fixedAuction.highestBid()).to.equal(ethers.parseEther("4"));

        // DoSBidder's refund is recorded but NOT pushed (pull pattern)
        expect(await fixedAuction.pendingReturns(await fixedDosBidder.getAddress())).to.equal(
            ethers.parseEther("3")
        );
    });

    it("FixedAuction: EOA bidder can withdraw their own refund via withdrawRefund()", async function () {
        // Deploy a fresh FixedAuction
        const FixedAuction = await ethers.getContractFactory("FixedAuction");
        const auction = await FixedAuction.deploy();
        await auction.waitForDeployment();

        // Bidder 1 (owner) bids 1 ETH
        await auction.connect(owner).bid({ value: ethers.parseEther("1") });

        // Bidder 2 (honestBidder) bids 2 ETH - bidder 1's refund recorded
        await auction.connect(honestBidder).bid({ value: ethers.parseEther("2") });

        // Bidder 1 withdraws their refund
        const balanceBefore = await ethers.provider.getBalance(owner.address);
        await auction.connect(owner).withdrawRefund();
        const balanceAfter = await ethers.provider.getBalance(owner.address);

        expect(balanceAfter).to.be.above(balanceBefore);
        expect(await auction.pendingReturns(owner.address)).to.equal(0);
    });
});