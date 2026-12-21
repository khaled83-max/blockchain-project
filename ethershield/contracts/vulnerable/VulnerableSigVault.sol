// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title VulnerableSigVault
 * @dev SIGNATURE REPLAY VULNERABILITY
 * Missing nonce and chainId in signed message allows signatures
 * to be replayed across transactions and chains.
 */
contract VulnerableSigVault {
    address public owner;
    mapping(bytes32 => bool) public usedNonces;

    constructor() {
        owner = msg.sender;
    }

    function deposit() external payable {}

    // VULNERABILITY: No nonce, no chainId, no deadline in signed message
    function withdrawWithSig(address to, uint256 amount, bytes calldata signature) external {
        bytes32 messageHash = keccak256(abi.encodePacked(to, amount));
        bytes32 ethSignedMessageHash = keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", messageHash));
        address signer = ecrecover(ethSignedMessageHash, uint8(signature[64]), bytes32(signature[0:32]), bytes32(signature[32:64]));
        
        require(signer == owner, "Invalid signature");
        // VULNERABILITY: No replay protection - same signature works multiple times
        payable(to).transfer(amount);
    }

    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }
}