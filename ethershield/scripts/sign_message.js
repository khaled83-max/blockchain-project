/**
 * @title sign_message.js
 * @dev Remix IDE Script for Signature Replay Demo
 * 
 * USAGE IN REMIX:
 * 1. Open this file in Remix (File Explorer → scripts/)
 * 2. Click "Run" in the Script Manager (left sidebar, terminal icon)
 * 3. Or run in Remix Console: `loadScript("scripts/sign_message.js")`
 * 
 * Generates EIP-712 signatures for VulnerableSigVault and FixedSigVault testing.
 * 
 * CONFIGURATION: Set environment variables or create .env file:
 *   PRIVATE_KEY=0x...        # Private key for signing (Anvil default: 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80)
 *   VAULT_ADDRESS=0x...      # Deployed vault contract address
 *   CHAIN_ID=31337           # Chain ID (Anvil default: 31337)
 */

const { ethers } = require("ethers");
require("dotenv").config();

// ============================================================
// CONFIGURATION - Set via environment variables
// ============================================================
const PRIVATE_KEY = process.env.PRIVATE_KEY || "0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80";
const VAULT_ADDRESS = process.env.VAULT_ADDRESS || "0x5FbDB2315678afecb367f032d93F642f64180aa3";
const CHAIN_ID = parseInt(process.env.CHAIN_ID || "31337", 10);

// Validate private key format
if (!PRIVATE_KEY.startsWith("0x") || PRIVATE_KEY.length !== 66) {
    console.error("❌ Invalid PRIVATE_KEY format. Must be 66 chars (0x + 64 hex chars)");
    process.exit(1);
}

// ============================================================
// VULNERABLE VAULT SIGNATURE (No replay protection)
// ============================================================
async function signVulnerableWithdraw(to, amount) {
    const wallet = new ethers.Wallet(PRIVATE_KEY);
    
    // Message format: keccak256(abi.encodePacked(to, amount))
    const messageHash = ethers.keccak256(ethers.AbiCoder.defaultAbiCoder().encode(
        ["address", "uint256"],
        [to, amount]
    ));
    
    // Ethereum signed message prefix
    const ethSignedMessageHash = ethers.hashMessage(ethers.getBytes(messageHash));
    
    const signature = await wallet.signMessage(ethers.getBytes(ethSignedMessageHash));
    
    console.log("=== VULNERABLE VAULT SIGNATURE ===");
    console.log("To:", to);
    console.log("Amount:", amount.toString());
    console.log("Message Hash:", messageHash);
    console.log("Eth Signed Hash:", ethSignedMessageHash);
    console.log("Signature:", signature);
    console.log("");
    console.log("⚠️  THIS SIGNATURE CAN BE REPLAYED MULTIPLE TIMES!");
    console.log("Call withdrawWithSig(to, amount, signature) repeatedly to drain vault.");
    
    return signature;
}

// ============================================================
// FIXED VAULT SIGNATURE (EIP-712 with replay protection)
// ============================================================
async function signFixedWithdraw(to, amount, nonce, deadline) {
    const wallet = new ethers.Wallet(PRIVATE_KEY);
    
    // EIP-712 Domain
    const domain = {
        name: "FixedSigVault",
        version: "1",
        chainId: CHAIN_ID,
        verifyingContract: VAULT_ADDRESS
    };
    
    // EIP-712 Types
    const types = {
        Withdraw: [
            { name: "to", type: "address" },
            { name: "amount", type: "uint256" },
            { name: "nonce", type: "uint256" },
            { name: "deadline", type: "uint256" }
        ]
    };
    
    // Message value
    const value = {
        to,
        amount,
        nonce,
        deadline
    };
    
    const signature = await wallet.signTypedData(domain, types, value);
    
    console.log("=== FIXED VAULT SIGNATURE (EIP-712) ===");
    console.log("To:", to);
    console.log("Amount:", amount.toString());
    console.log("Nonce:", nonce.toString());
    console.log("Deadline:", deadline.toString());
    console.log("Signature:", signature);
    console.log("");
    console.log("✅ THIS SIGNATURE CAN ONLY BE USED ONCE!");
    console.log("Nonce increments after use. Replay will fail.");
    
    return signature;
}

// ============================================================
// MAIN - Run demonstrations
// ============================================================
async function main() {
    console.log("🔐 ETHERSHIELD - Signature Generation Demo");
    console.log("==========================================\n");
    console.log("Config: CHAIN_ID=" + CHAIN_ID + ", VAULT=" + VAULT_ADDRESS);
    console.log("");
    
    // Example: Withdraw 3 ETH to account-1
    const to = "0x70997970C51812dc3A010C7d01b50e0d17dc79C8"; // Anvil account-1
    const amount = ethers.parseEther("3");
    const nonce = 0;
    const deadline = Math.floor(Date.now() / 1000) + 3600; // 1 hour from now
    
    // Generate vulnerable signature
    await signVulnerableWithdraw(to, amount);
    
    console.log("------------------------------------------\n");
    
    // Generate fixed signature
    await signFixedWithdraw(to, amount, nonce, deadline);
    
    console.log("\n📋 NEXT STEPS:");
    console.log("1. Deploy VulnerableSigVault / FixedSigVault in Remix");
    console.log("2. Fund with 10 ETH from account-0");
    console.log("3. Call withdrawWithSig with generated signatures");
    console.log("4. For Vulnerable: Call multiple times to see replay");
    console.log("5. For Fixed: Second call will fail (nonce used)");
}

// Run if executed directly
if (typeof module !== "undefined" && require.main === module) {
    main().catch(console.error);
}

module.exports = { signVulnerableWithdraw, signFixedWithdraw };