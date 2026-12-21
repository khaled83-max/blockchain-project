// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title FixedSigVault
 * @dev SIGNATURE REPLAY FIX: EIP-712 structured data with nonce, chainId, deadline
 * Each signature is unique and can only be used once within validity period.
 */
contract FixedSigVault {
    address public owner;
    uint256 public nonce;
    mapping(bytes32 => bool) public usedMessages;

    constructor() {
        owner = msg.sender;
        nonce = 0;
    }

    function deposit() external payable {}

    // FIX: EIP-712 domain separator + nonce + deadline
    function withdrawWithSig(
        address to,
        uint256 amount,
        uint256 deadline,
        bytes calldata signature
    ) external {
        require(block.timestamp <= deadline, "Signature expired");
        
        bytes32 domainSeparator = keccak256(abi.encode(
            keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
            keccak256(bytes("FixedSigVault")),
            keccak256(bytes("1")),
            block.chainid,
            address(this)
        ));

        bytes32 structHash = keccak256(abi.encode(
            keccak256("Withdraw(address to,uint256 amount,uint256 nonce,uint256 deadline)"),
            to,
            amount,
            nonce,
            deadline
        ));

        bytes32 digest = keccak256(abi.encodePacked("\x19\x01", domainSeparator, structHash));
        
        address signer = ecrecover(digest, uint8(signature[64]), bytes32(signature[0:32]), bytes32(signature[32:64]));
        require(signer == owner, "Invalid signature");
        
        // FIX: Mark nonce as used - prevents replay
        require(!usedMessages[digest], "Signature already used");
        usedMessages[digest] = true;
        nonce++;

        payable(to).transfer(amount);
    }

    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }
}