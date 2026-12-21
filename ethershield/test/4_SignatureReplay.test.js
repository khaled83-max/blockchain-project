const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("4. Signature Replay", function () {
    let vulnerableSigVault, fixedSigVault, owner;

    beforeEach(async function () {
        [owner] = await ethers.getSigners();

        // Deploy VulnerableSigVault (owner = deployer)
        const VulnerableSigVault = await ethers.getContractFactory("VulnerableSigVault");
        vulnerableSigVault = await VulnerableSigVault.deploy();
        await vulnerableSigVault.waitForDeployment();

        // Deploy FixedSigVault (owner = deployer)
        const FixedSigVault = await ethers.getContractFactory("FixedSigVault");
        fixedSigVault = await FixedSigVault.deploy();
        await fixedSigVault.waitForDeployment();
    });

    it("VulnerableSigVault: same signature can be replayed multiple times", async function () {
        // Fund the vault with 10 ETH via deposit()
        await vulnerableSigVault.deposit({ value: ethers.parseEther("10") });

        const to = "0x70997970C51812dc3A010C7d01b50e0d17dc79C8"; // recipient
        const amount = ethers.parseEther("3");

        // Generate signature matching Solidity's hashing:
        // keccak256("\x19Ethereum Signed Message:\n32" + keccak256(abi.encodePacked(to, amount)))
        // Using solidityPackedKeccak256 to match abi.encodePacked
        const messageHash = ethers.solidityPackedKeccak256(["address", "uint256"], [to, amount]);
        const signature = await owner.signMessage(ethers.getBytes(messageHash));

        // First withdrawal succeeds
        await vulnerableSigVault.withdrawWithSig(to, amount, signature);

        // Same signature can be replayed - VULNERABILITY
        await vulnerableSigVault.withdrawWithSig(to, amount, signature);
    });

    it("FixedSigVault: EIP-712 signature with nonce + deadline prevents replay", async function () {
        // Fund the vault with 10 ETH via deposit()
        await fixedSigVault.deposit({ value: ethers.parseEther("10") });

        const to = "0x70997970C51812dc3A010C7d01b50e0d17dc79C8";
        const amount = ethers.parseEther("3");
        const nonce = 0;
        const deadline = Math.floor(Date.now() / 1000) + 3600; // 1 hour from now

        // EIP-712 typed data signing
        const domain = {
            name: "FixedSigVault",
            version: "1",
            chainId: 31337,
            verifyingContract: await fixedSigVault.getAddress(),
        };

        const types = {
            Withdraw: [
                { name: "to", type: "address" },
                { name: "amount", type: "uint256" },
                { name: "nonce", type: "uint256" },
                { name: "deadline", type: "uint256" },
            ],
        };

        const value = { to, amount, nonce, deadline };
        const signature = await owner.signTypedData(domain, types, value);

        // First withdrawal succeeds
        await fixedSigVault.withdrawWithSig(to, amount, deadline, signature);

        // Replay with same signature should fail - nonce incremented, digest changed
        await expect(
            fixedSigVault.withdrawWithSig(to, amount, deadline, signature)
        ).to.be.revertedWith("Invalid signature");
    });

    it("FixedSigVault: expired signature is rejected", async function () {
        const to = "0x70997970C51812dc3A010C7d01b50e0d17dc79C8";
        const amount = ethers.parseEther("3");
        const nonce = 0;
        const deadline = Math.floor(Date.now() / 1000) - 3600; // 1 hour ago (expired)

        const domain = {
            name: "FixedSigVault",
            version: "1",
            chainId: 31337,
            verifyingContract: await fixedSigVault.getAddress(),
        };

        const types = {
            Withdraw: [
                { name: "to", type: "address" },
                { name: "amount", type: "uint256" },
                { name: "nonce", type: "uint256" },
                { name: "deadline", type: "uint256" },
            ],
        };

        const value = { to, amount, nonce, deadline };
        const signature = await owner.signTypedData(domain, types, value);

        await expect(
            fixedSigVault.withdrawWithSig(to, amount, deadline, signature)
        ).to.be.revertedWith("Signature expired");
    });
});