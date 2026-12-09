// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "remix_tests.sol";
import "remix_accounts.sol";
import "../contracts/vulnerable/VulnerableReward.sol";
import "../contracts/fixed/FixedReward.sol";

contract FrontRunningTest {
    VulnerableReward vulnerableReward;
    FixedReward fixedReward;

    function beforeEach() public {
        vulnerableReward = new VulnerableReward();
        fixedReward = new FixedReward();
    }

    // ========== VULNERABLE REWARD TESTS ==========

    /// #sender: account-0
    function testVulnerableReward_deposit() public {
        address user = TestsAccounts.getAccount(1);
        vulnerableReward.depositReward(user, 5 ether);
        Assert.equal(vulnerableReward.pendingRewards(user), 5 ether, "Reward deposit failed");
        Assert.equal(vulnerableReward.getContractBalance(), 0, "No ETH accepted by depositReward");
    }

    /// #sender: account-1
    function testVulnerableReward_claimWithoutRewardsReverts() public {
        bool reverted = false;
        try vulnerableReward.claimReward() {
        } catch {
            reverted = true;
        }
        Assert.equal(reverted, true, "Claim with zero rewards should revert");
    }

    /// #sender: account-2
    function testVulnerableReward_frontRunningConcept() public {
        // VULNERABILITY: claimReward() has no parameters - reward amount visible in storage
        // Front-runner sees pendingRewards[user] > 0, submits claimReward() with higher gas
        // Miner includes front-runner's tx first, front-runner gets the reward
        Assert.equal(vulnerableReward.getContractBalance(), 0, "No balance without deposit");
    }

    // ========== FIXED REWARD TESTS ==========

    /// #sender: account-3
    function testFixedReward_deposit() public {
        address user = TestsAccounts.getAccount(4);
        fixedReward.depositReward(user, 5 ether);
        Assert.equal(fixedReward.pendingRewards(user), 5 ether, "Reward deposit failed");
        Assert.equal(fixedReward.getContractBalance(), 0, "No ETH accepted by depositReward");
    }

    /// #sender: account-4
    function testFixedReward_commitReveal() public {
        // Setup: owner deposits reward for address(this)
        fixedReward.depositReward(address(this), 5 ether);
        
        // Step 1: Commit - hash(secret + msg.sender)
        bytes32 secret = keccak256(abi.encodePacked("mySecret123", address(this)));
        bytes32 commitment = keccak256(abi.encodePacked(secret, address(this)));
        
        fixedReward.commit(commitment);
        Assert.equal(fixedReward.commitments(address(this)), commitment, "Commit failed");
    }

    /// #sender: account-4
    function testFixedReward_doubleCommitBlocked() public {
        bytes32 secret = keccak256(abi.encodePacked("mySecret123", address(this)));
        bytes32 commitment = keccak256(abi.encodePacked(secret, address(this)));
        
        fixedReward.commit(commitment);
        
        bool reverted = false;
        try fixedReward.commit(commitment) {
        } catch {
            reverted = true;
        }
        Assert.equal(reverted, true, "Double commit blocked");
    }

    /// #sender: account-5
    function testFixedReward_frontRunningBlocked() public {
        // Setup: owner deposits reward for address(this)
        fixedReward.depositReward(address(this), 5 ether);
        
        bytes32 secret = keccak256(abi.encodePacked("mySecret123", address(this)));
        bytes32 commitment = keccak256(abi.encodePacked(secret, address(this)));
        fixedReward.commit(commitment);
        
        // Attacker tries to front-run by calling revealAndClaim with wrong secret
        bytes32 wrongSecret = keccak256(abi.encodePacked("wrongSecret", address(this)));
        
        bool reverted = false;
        try fixedReward.revealAndClaim(wrongSecret) {
        } catch {
            reverted = true;
        }
        
        Assert.equal(reverted, true, "Wrong secret rejected");
        Assert.equal(fixedReward.pendingRewards(address(this)), 5 ether, "Reward still pending");
    }

    /// #sender: account-4
    function testFixedReward_revealWithoutCommitBlocked() public {
        bytes32 secret = keccak256(abi.encodePacked("mySecret123", address(this)));
        
        bool reverted = false;
        try fixedReward.revealAndClaim(secret) {
        } catch {
            reverted = true;
        }
        
        Assert.equal(reverted, true, "Reveal without commit blocked");
    }
}