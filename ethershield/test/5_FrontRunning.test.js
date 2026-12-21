const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("5. Front-Running / MEV", function () {
    let vulnerableReward, fixedReward, owner, user, attacker;

    // Reward contract must actually hold ETH to pay claims (receive() funds the treasury)
    async function fund(contract, signer, eth) {
        await signer.sendTransaction({ to: await contract.getAddress(), value: ethers.parseEther(eth) });
    }

    beforeEach(async function () {
        [owner, user, attacker] = await ethers.getSigners();

        // Deploy VulnerableReward
        const VulnerableReward = await ethers.getContractFactory("VulnerableReward");
        vulnerableReward = await VulnerableReward.deploy();
        await vulnerableReward.waitForDeployment();

        // Deploy FixedReward
        const FixedReward = await ethers.getContractFactory("FixedReward");
        fixedReward = await FixedReward.deploy();
        await fixedReward.waitForDeployment();
    });

    it("VulnerableReward: no commitment required - reward can be claimed immediately", async function () {
        // Owner books a 5 ETH reward and funds the treasury
        await vulnerableReward.connect(owner).depositReward(user.address, ethers.parseEther("5"));
        await fund(vulnerableReward, owner, "5");

        expect(await vulnerableReward.pendingRewards(user.address)).to.equal(ethers.parseEther("5"));
        expect(await vulnerableReward.getContractBalance()).to.equal(ethers.parseEther("5"));

        // VULNERABILITY: claimReward() takes no secret and has no time delay,
        // so anyone who can send the first transaction takes the payout.
        const before = await ethers.provider.getBalance(user.address);
        await vulnerableReward.connect(user).claimReward();
        const after = await ethers.provider.getBalance(user.address);

        expect(after).to.be.above(before);
        expect(await vulnerableReward.claimed(user.address)).to.equal(true);
        expect(await vulnerableReward.pendingRewards(user.address)).to.equal(0);
        expect(await vulnerableReward.getContractBalance()).to.equal(0);
    });

    it("VulnerableReward: reward amounts are publicly visible (front-running info leakage)", async function () {
        // Owner deposits reward for user
        await vulnerableReward.connect(owner).depositReward(user.address, ethers.parseEther("5"));

        // The reward amount is visible on-chain - anyone can read it
        const pending = await vulnerableReward.pendingRewards(user.address);
        expect(pending).to.equal(ethers.parseEther("5"));

        // This public visibility allows searchers to front-run the user's claim
        // by submitting their own claimReward() with higher gas
    });

    it("FixedReward: commit-reveal blocks front-running", async function () {
        // Owner deposits 5 ETH reward for user and funds the treasury
        await fixedReward.connect(owner).depositReward(user.address, ethers.parseEther("5"));
        await fund(fixedReward, owner, "5");

        // Step 1: User commits hash(secret + user address)
        const secret = ethers.keccak256(ethers.toUtf8Bytes("mySecret123"));
        const commitment = ethers.solidityPackedKeccak256(["bytes32", "address"], [secret, user.address]);

        await fixedReward.connect(user).commit(commitment);
        expect(await fixedReward.commitments(user.address)).to.equal(commitment);

        // Step 2: Attacker commits their own commitment and tries to reveal with
        // a guessed secret - the commitment binding blocks it.
        const attackerSecret = ethers.keccak256(ethers.toUtf8Bytes("attackerSecret"));
        const attackerCommitment = ethers.solidityPackedKeccak256(
            ["bytes32", "address"],
            [attackerSecret, attacker.address]
        );
        await fixedReward.connect(attacker).commit(attackerCommitment);

        const wrongSecret = ethers.keccak256(ethers.toUtf8Bytes("wrongSecret"));
        await expect(
            fixedReward.connect(attacker).revealAndClaim(wrongSecret)
        ).to.be.revertedWith("Invalid secret");

        // User reveals the correct secret and gets paid
        await fixedReward.connect(user).revealAndClaim(secret);

        expect(await fixedReward.revealed(user.address)).to.equal(true);
        expect(await fixedReward.pendingRewards(user.address)).to.equal(0);
        expect(await fixedReward.getContractBalance()).to.equal(0);
    });

    it("FixedReward: attacker cannot claim without commitment", async function () {
        // Owner deposits reward for user
        await fixedReward.connect(owner).depositReward(user.address, ethers.parseEther("5"));

        // Attacker tries to revealAndClaim without committing first
        const secret = ethers.keccak256(ethers.toUtf8Bytes("mySecret123"));
        await expect(
            fixedReward.connect(attacker).revealAndClaim(secret)
        ).to.be.revertedWith("No commitment");
    });

    it("FixedReward: double reveal is blocked", async function () {
        // Owner deposits reward and funds the treasury
        await fixedReward.connect(owner).depositReward(user.address, ethers.parseEther("5"));
        await fund(fixedReward, owner, "5");

        const secret = ethers.keccak256(ethers.toUtf8Bytes("mySecret123"));
        const commitment = ethers.solidityPackedKeccak256(["bytes32", "address"], [secret, user.address]);

        await fixedReward.connect(user).commit(commitment);

        // First reveal succeeds
        await fixedReward.connect(user).revealAndClaim(secret);

        // Second reveal fails (commitment cleared, reward already revealed)
        await expect(
            fixedReward.connect(user).revealAndClaim(secret)
        ).to.be.reverted;
    });
});
