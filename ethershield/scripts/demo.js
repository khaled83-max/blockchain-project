/**
 * @title scripts/demo.js
 * @dev Local Hardhat demo: live exploit on vulnerable contracts vs blocked on fixed contracts.
 * 
 * USAGE:
 *   Terminal 1: npx hardhat node        (starts local Hardhat node on port 8545)
 *   Terminal 2: npm run demo            (runs this script against localhost)
 *   OR:         npx hardhat run scripts/demo.js --network localhost
 */

const { ethers } = require("hardhat");

async function main() {
    console.log("========================================");
    console.log("  ETHERSHIELD - Hardhat Live Demo");
    console.log("========================================");
    console.log("");

    const [owner, attacker, victim, honestBidder] = await ethers.getSigners();
    console.log("Owner:", owner.address);
    console.log("Attacker:", attacker.address);
    console.log("Victim:", victim.address);
    console.log("");

    // ============================================================
    // 1. REENTRANCY
    // ============================================================
    console.log("--- 1. Reentrancy ---");

    const VulnerableVault = await ethers.getContractFactory("VulnerableVault");
    const vulnerableVault = await VulnerableVault.deploy();
    await vulnerableVault.waitForDeployment();

    const FixedVault = await ethers.getContractFactory("FixedVault");
    const fixedVault = await FixedVault.deploy();
    await fixedVault.waitForDeployment();

    const ReentrancyAttacker = await ethers.getContractFactory("ReentrancyAttacker");

    // --- Vulnerable Vault Exploit ---
    await vulnerableVault.deposit({ value: ethers.parseEther("10") });
    console.log("VulnerableVault funded with 10 ETH");

    const attackerVault = await ReentrancyAttacker.deploy(await vulnerableVault.getAddress());
    await attackerVault.waitForDeployment();

    // Attack: deposit 3 ETH, then call withdraw(1 ETH) ONCE.
    // receive() re-enters twice, so that single call pays out 3 ETH.
    await attackerVault.connect(attacker).attack(ethers.parseEther("1"), { value: ethers.parseEther("3") });

    const reentryAttempts = await attackerVault.reentryAttempts();
    const reentriesSucceeded = await attackerVault.reentriesSucceeded();
    const staleBalance = await attackerVault.balanceSeenDuringCallback();
    const vulnBalance = await vulnerableVault.getBalance();
    const attackerBal = await attackerVault.getBalance();
    console.log(`Re-entry attempts: ${reentryAttempts} | successful nested withdrawals: ${reentriesSucceeded}`);
    console.log(`Balance the vault still reported during the callback: ${ethers.formatEther(staleBalance)} ETH`);
    console.log(`VulnerableVault balance after attack: ${ethers.formatEther(vulnBalance)} ETH`);
    console.log(`Attacker contract balance: ${ethers.formatEther(attackerBal)} ETH`);

    if (reentriesSucceeded === 2n) {
        console.log("✅ EXPLOIT SUCCESSFUL: one withdraw() call paid out 3 times (ETH sent before balance update)");
    } else {
        console.log("❌ EXPLOIT FAILED: No reentrancy detected");
    }
    console.log("");

    // --- Fixed Vault (exploit blocked) ---
    await fixedVault.deposit({ value: ethers.parseEther("10") });
    console.log("FixedVault funded with 10 ETH");

    const fixedAttacker = await ReentrancyAttacker.deploy(await fixedVault.getAddress());
    await fixedAttacker.waitForDeployment();

    await fixedAttacker.connect(attacker).attack(ethers.parseEther("1"), { value: ethers.parseEther("3") });

    const fixedAttempts = await fixedAttacker.reentryAttempts();
    const fixedSucceeded = await fixedAttacker.reentriesSucceeded();
    const fixedBalance = await fixedVault.getBalance();
    console.log(`Re-entry attempts: ${fixedAttempts} | successful nested withdrawals: ${fixedSucceeded}`);
    console.log(`FixedVault balance after attack: ${ethers.formatEther(fixedBalance)} ETH`);

    if (fixedSucceeded === 0n) {
        console.log("✅ FIX WORKS: re-entry reverted with 'Reentrant call' (nonReentrant + Checks-Effects-Interactions)");
    } else {
        console.log("❌ FIX FAILED: Reentrancy not blocked");
    }
    console.log("");

    // ============================================================
    // 2. ACCESS CONTROL
    // ============================================================
    console.log("--- 2. Access Control ---");

    const VulnerableConfig = await ethers.getContractFactory("VulnerableConfig");
    const vulnerableConfig = await VulnerableConfig.deploy();
    await vulnerableConfig.waitForDeployment();

    const FixedConfig = await ethers.getContractFactory("FixedConfig");
    const fixedConfig = await FixedConfig.deploy();
    await fixedConfig.waitForDeployment();

    // --- Vulnerable Config Exploit ---
    await vulnerableConfig.connect(attacker).setProtocolFee(999);
    const fee = await vulnerableConfig.protocolFee();
    console.log(`VulnerableConfig protocolFee after attacker change: ${fee}`);
    if (fee === 999n) {
        console.log("✅ EXPLOIT SUCCESSFUL: Non-owner changed protocol fee (no access control)");
    } else {
        console.log("❌ EXPLOIT FAILED: Fee not changed");
    }
    console.log("");

    // --- Fixed Config (exploit blocked) ---
    try {
        await fixedConfig.connect(attacker).setProtocolFee(999);
        console.log("❌ FIX FAILED: Non-owner changed protocol fee on FixedConfig");
    } catch (e) {
        console.log("✅ FIX WORKS: Non-owner blocked from changing protocol fee (onlyOwner modifier)");
    }
    const fixedFee = await fixedConfig.protocolFee();
    console.log(`FixedConfig protocolFee remains: ${fixedFee}`);
    console.log("");

    // ============================================================
    // 3. TX.ORIGIN
    // ============================================================
    console.log("--- 3. tx.origin Phishing ---");

    const VulnerableWallet = await ethers.getContractFactory("VulnerableWallet");
    const vulnerableWallet = await VulnerableWallet.deploy();
    await vulnerableWallet.waitForDeployment();

    const FixedWallet = await ethers.getContractFactory("FixedWallet");
    const fixedWallet = await FixedWallet.deploy();
    await fixedWallet.waitForDeployment();

    const TxOriginPhisher = await ethers.getContractFactory("TxOriginPhisher");

    // --- Vulnerable Wallet Exploit ---
    await vulnerableWallet.deposit({ value: ethers.parseEther("10") });
    console.log("VulnerableWallet funded with 10 ETH");

    const phisher = await TxOriginPhisher.deploy(await vulnerableWallet.getAddress());
    await phisher.waitForDeployment();

    // Owner calls phisher.claimAirdrop() - tx.origin == owner authorizes the transfer
    await phisher.connect(owner).claimAirdrop();

    const walletBalance = await vulnerableWallet.getBalance();
    const phisherBalance = await phisher.getBalance();
    console.log(`VulnerableWallet balance after phish: ${ethers.formatEther(walletBalance)} ETH`);
    console.log(`Phisher balance after phish: ${ethers.formatEther(phisherBalance)} ETH`);

    if (walletBalance === 0n) {
        console.log("✅ EXPLOIT SUCCESSFUL: Phisher drained wallet via tx.origin");
    } else {
        console.log("❌ EXPLOIT FAILED: Wallet not drained");
    }
    console.log("");

    // --- Fixed Wallet (exploit blocked) ---
    await fixedWallet.deposit({ value: ethers.parseEther("10") });
    console.log("FixedWallet funded with 10 ETH");

    const fixedPhisher = await TxOriginPhisher.deploy(await fixedWallet.getAddress());
    await fixedPhisher.waitForDeployment();

    try {
        await fixedPhisher.connect(owner).claimAirdrop();
        console.log("❌ FIX FAILED: Phisher drained FixedWallet");
    } catch (e) {
        console.log("✅ FIX WORKS: Phisher blocked on FixedWallet (msg.sender check)");
    }
    const fixedWalletBalance = await fixedWallet.getBalance();
    console.log(`FixedWallet balance after phish attempt: ${ethers.formatEther(fixedWalletBalance)} ETH`);
    console.log("");

    // ============================================================
    // 4. SIGNATURE REPLAY
    // ============================================================
    console.log("--- 4. Signature Replay ---");

    const VulnerableSigVault = await ethers.getContractFactory("VulnerableSigVault");
    const vulnerableSigVault = await VulnerableSigVault.deploy();
    await vulnerableSigVault.waitForDeployment();

    const FixedSigVault = await ethers.getContractFactory("FixedSigVault");
    const fixedSigVault = await FixedSigVault.deploy();
    await fixedSigVault.waitForDeployment();

    // Fund vulnerable sig vault via deposit()
    await vulnerableSigVault.deposit({ value: ethers.parseEther("10") });

    const to = victim.address;
    const amount = ethers.parseEther("3");

    // Generate signature matching Solidity's hashing:
    // keccak256("\x19Ethereum Signed Message:\n32" + keccak256(abi.encodePacked(to, amount)))
    const messageHash = ethers.solidityPackedKeccak256(["address", "uint256"], [to, amount]);
    const signature = await owner.signMessage(ethers.getBytes(messageHash));

    // First withdrawal succeeds
    await vulnerableSigVault.withdrawWithSig(to, amount, signature);
    console.log("VulnerableSigVault: first withdrawal succeeded");

    // Same signature replayed - VULNERABILITY
    await vulnerableSigVault.withdrawWithSig(to, amount, signature);
    console.log("VulnerableSigVault: second withdrawal with SAME signature succeeded (REPLAY!)");
    console.log("✅ EXPLOIT SUCCESSFUL: Signature replayed on VulnerableSigVault");
    console.log("");

    // --- Fixed Sig Vault (exploit blocked) ---
    await fixedSigVault.deposit({ value: ethers.parseEther("10") });

    const deadline = Math.floor(Date.now() / 1000) + 3600;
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
    const value = { to, amount, nonce: 0, deadline };
    const fixedSig = await owner.signTypedData(domain, types, value);

    await fixedSigVault.withdrawWithSig(to, amount, deadline, fixedSig);
    console.log("FixedSigVault: first withdrawal succeeded");

    try {
        await fixedSigVault.withdrawWithSig(to, amount, deadline, fixedSig);
        console.log("❌ FIX FAILED: Signature replay succeeded on FixedSigVault");
    } catch (e) {
        console.log("✅ FIX WORKS: Signature replay blocked on FixedSigVault (nonce + EIP-712)");
    }
    console.log("");

    // ============================================================
    // 5. FRONT-RUNNING
    // ============================================================
    console.log("--- 5. Front-Running / MEV ---");

    const VulnerableReward = await ethers.getContractFactory("VulnerableReward");
    const vulnerableReward = await VulnerableReward.deploy();
    await vulnerableReward.waitForDeployment();

    const FixedReward = await ethers.getContractFactory("FixedReward");
    const fixedReward = await FixedReward.deploy();
    await fixedReward.waitForDeployment();

    // --- Vulnerable Reward Exploit ---
    await vulnerableReward.connect(owner).depositReward(victim.address, ethers.parseEther("5"));
    await owner.sendTransaction({ to: await vulnerableReward.getAddress(), value: ethers.parseEther("5") });
    console.log("VulnerableReward: 5 ETH reward booked for victim, treasury funded with 5 ETH");

    // Vulnerability: claimReward() is public - victim can claim immediately (no commitment)
    await vulnerableReward.connect(victim).claimReward();
    const victimClaimed = await vulnerableReward.claimed(victim.address);
    const rewardTreasury = await vulnerableReward.getContractBalance();
    console.log(`Victim claimed reward immediately: ${victimClaimed}`);
    console.log(`VulnerableReward treasury after claim: ${ethers.formatEther(rewardTreasury)} ETH`);
    if (victimClaimed && rewardTreasury === 0n) {
        console.log("✅ VULNERABILITY: No commit-reveal - reward claimed instantly, front-runnable");
    }
    console.log("");

    // --- Fixed Reward (exploit blocked) ---
    await fixedReward.connect(owner).depositReward(victim.address, ethers.parseEther("5"));
    await owner.sendTransaction({ to: await fixedReward.getAddress(), value: ethers.parseEther("5") });
    console.log("FixedReward: 5 ETH reward booked for victim, treasury funded with 5 ETH");

    // Victim commits secret
    const secret = ethers.keccak256(ethers.toUtf8Bytes("mySecret123"));
    const commitment = ethers.solidityPackedKeccak256(["bytes32", "address"], [secret, victim.address]);
    await fixedReward.connect(victim).commit(commitment);
    console.log("FixedReward: victim committed secret hash");

    // Attacker commits their own secret, then tries wrong secret
    const attackerSecret = ethers.keccak256(ethers.toUtf8Bytes("attackerSecret"));
    const attackerCommitment = ethers.solidityPackedKeccak256(["bytes32", "address"], [attackerSecret, attacker.address]);
    await fixedReward.connect(attacker).commit(attackerCommitment);

    const wrongSecret = ethers.keccak256(ethers.toUtf8Bytes("wrongSecret"));
    try {
        await fixedReward.connect(attacker).revealAndClaim(wrongSecret);
        console.log("❌ FIX FAILED: Attacker claimed with wrong secret");
    } catch (e) {
        console.log("✅ FIX WORKS: Attacker blocked by commit-reveal (wrong secret rejected)");
    }

    // Victim reveals correct secret and claims
    await fixedReward.connect(victim).revealAndClaim(secret);
    const victimClaimedFixed = await fixedReward.revealed(victim.address);
    console.log(`Victim revealed and claimed: ${victimClaimedFixed}`);
    console.log("");

    // ============================================================
    // 6. DENIAL OF SERVICE
    // ============================================================
    console.log("--- 6. Denial of Service (Push Payment) ---");

    const VulnerableAuction = await ethers.getContractFactory("VulnerableAuction");
    const vulnerableAuction = await VulnerableAuction.deploy();
    await vulnerableAuction.waitForDeployment();

    const FixedAuction = await ethers.getContractFactory("FixedAuction");
    const fixedAuction = await FixedAuction.deploy();
    await fixedAuction.waitForDeployment();

    const DoSBidder = await ethers.getContractFactory("DoSBidder");

    // --- Vulnerable Auction Exploit ---
    const dosBidderVuln = await DoSBidder.deploy(await vulnerableAuction.getAddress());
    await dosBidderVuln.waitForDeployment();

    await dosBidderVuln.becomeHighestBidder({ value: ethers.parseEther("3") });
    console.log("VulnerableAuction: DoSBidder became highest bidder (3 ETH)");

    try {
        await vulnerableAuction.connect(honestBidder).bid({ value: ethers.parseEther("4") });
        console.log("❌ EXPLOIT FAILED: Honest bid succeeded (should have been blocked)");
    } catch (e) {
        console.log("✅ EXPLOIT SUCCESSFUL: DoSBidder blocked honest bid (refund to contract reverts)");
    }
    console.log("");

    // --- Fixed Auction (exploit blocked) ---
    const dosBidderFixed = await DoSBidder.deploy(await fixedAuction.getAddress());
    await dosBidderFixed.waitForDeployment();

    await dosBidderFixed.becomeHighestBidder({ value: ethers.parseEther("3") });
    console.log("FixedAuction: DoSBidder became highest bidder (3 ETH)");

    // Honest bid succeeds with pull pattern
    await fixedAuction.connect(honestBidder).bid({ value: ethers.parseEther("4") });
    console.log("FixedAuction: honest bid succeeded (4 ETH) despite DoSBidder");

    const pendingReturns = await fixedAuction.pendingReturns(await dosBidderFixed.getAddress());
    console.log(`DoSBidder pending refund: ${ethers.formatEther(pendingReturns)} ETH (pull, not push)`);

    if (pendingReturns === 3n * 10n ** 18n) {
        console.log("✅ FIX WORKS: Pull-over-push prevents DoS");
    } else {
        console.log("❌ FIX FAILED: Refund not recorded correctly");
    }
    console.log("");

    console.log("========================================");
    console.log("  ETHERSHIELD Demo Complete");
    console.log("========================================");
}

main()
    .then(() => process.exit(0))
    .catch((error) => {
        console.error(error);
        process.exit(1);
    });