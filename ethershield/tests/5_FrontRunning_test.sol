// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "remix_tests.sol";
import "../contracts/vulnerable/VulnerableReward.sol";
import "../contracts/fixed/FixedReward.sol";

/**
 * @dev Minimal proxy so the test can play the role of a front-runner whose
 *      address differs from the test contract (which is the reward owner).
 */
contract FrontRunner {
    function call(address target, bytes memory data) external payable returns (bool ok) {
        (ok, ) = target.call{value: msg.value}(data);
    }

    receive() external payable {}
}

/**
 * @title FrontRunningTest (Remix Solidity Unit Testing)
 * @dev Rewards are booked with `depositReward()` and the treasury is funded
 *      with a plain ETH transfer (both contracts implement receive()).
 */
contract FrontRunningTest {
    /// @dev Accept ETH payouts from the reward contracts
    receive() external payable {}

    // ========== VULNERABLE REWARD ==========

    /// #value: 10 ether
    function testVulnerableReward_deposit() public payable {
        VulnerableReward reward = new VulnerableReward();
        reward.depositReward(address(this), 5 ether);

        // Fund the treasury so the reward can actually be paid out
        (bool funded, ) = address(reward).call{value: 5 ether}("");

        Assert.ok(funded, "Treasury funding failed");
        Assert.equal(reward.pendingRewards(address(this)), 5 ether, "Reward not booked");
        Assert.equal(reward.getContractBalance(), 5 ether, "Treasury balance mismatch");
    }

    /// #value: 10 ether
    function testVulnerableReward_instantClaim() public payable {
        VulnerableReward reward = new VulnerableReward();
        reward.depositReward(address(this), 5 ether);
        (bool funded, ) = address(reward).call{value: 5 ether}("");
        Assert.ok(funded, "Treasury funding failed");

        // No secret, no delay: whoever sends claimReward() first gets paid
        reward.claimReward();

        Assert.ok(reward.claimed(address(this)), "Reward claimed immediately (VULNERABILITY)");
        Assert.equal(reward.pendingRewards(address(this)), 0, "Reward not cleared");
        Assert.equal(reward.getContractBalance(), 0, "Treasury emptied");
    }

    // ========== FIXED REWARD ==========

    /// #value: 10 ether
    function testFixedReward_commitRevealClaims() public payable {
        FixedReward reward = new FixedReward();
        reward.depositReward(address(this), 5 ether);
        (bool funded, ) = address(reward).call{value: 5 ether}("");
        Assert.ok(funded, "Treasury funding failed");

        bytes32 secret = keccak256(abi.encodePacked("mySecret123"));
        bytes32 commitment = keccak256(abi.encodePacked(secret, address(this)));

        reward.commit(commitment);
        Assert.equal(reward.commitments(address(this)), commitment, "Commitment not stored");

        reward.revealAndClaim(secret);

        Assert.ok(reward.revealed(address(this)), "Reveal failed");
        Assert.equal(reward.pendingRewards(address(this)), 0, "Reward not cleared");
        Assert.equal(reward.getContractBalance(), 0, "Treasury emptied");
    }

    function testFixedReward_frontRunnerCannotGuessSecret() public {
        FixedReward reward = new FixedReward();
        reward.depositReward(address(this), 5 ether);

        bytes32 secret = keccak256(abi.encodePacked("mySecret123"));
        bytes32 commitment = keccak256(abi.encodePacked(secret, address(this)));
        reward.commit(commitment);

        // The front-runner commits to its own secret and then guesses the
        // victim's - the commitment binds the secret to the caller.
        FrontRunner attacker = new FrontRunner();
        bytes32 attackerSecret = keccak256(abi.encodePacked("attackerSecret"));
        bytes32 attackerCommitment = keccak256(abi.encodePacked(attackerSecret, address(attacker)));
        attacker.call(address(reward), abi.encodeWithSignature("commit(bytes32)", attackerCommitment));

        bool ok = attacker.call(
            address(reward),
            abi.encodeWithSignature("revealAndClaim(bytes32)", keccak256(abi.encodePacked("wrongSecret")))
        );

        Assert.ok(!ok, "Wrong secret rejected");
        Assert.equal(reward.pendingRewards(address(this)), 5 ether, "Victim reward still pending");
    }

    function testFixedReward_revealWithoutCommitmentReverts() public {
        FixedReward reward = new FixedReward();
        reward.depositReward(address(this), 5 ether);

        bool reverted = false;
        try reward.revealAndClaim(keccak256(abi.encodePacked("mySecret123"))) {
        } catch {
            reverted = true;
        }

        Assert.ok(reverted, "Reveal without commitment must fail");
    }

    /// #value: 10 ether
    function testFixedReward_doubleRevealBlocked() public payable {
        FixedReward reward = new FixedReward();
        reward.depositReward(address(this), 5 ether);
        (bool funded, ) = address(reward).call{value: 5 ether}("");
        Assert.ok(funded, "Treasury funding failed");

        bytes32 secret = keccak256(abi.encodePacked("mySecret123"));
        bytes32 commitment = keccak256(abi.encodePacked(secret, address(this)));
        reward.commit(commitment);

        reward.revealAndClaim(secret);

        bool reverted = false;
        try reward.revealAndClaim(secret) {
        } catch {
            reverted = true;
        }

        Assert.ok(reverted, "Double reveal must be blocked");
    }
}
