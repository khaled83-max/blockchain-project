// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @dev A Remix unit-test contract can only call other contracts from its own
 *      address - it can never be an EOA. That makes tx.origin contracts
 *      impossible to drive directly: VulnerableWallet stores msg.sender (the
 *      test contract) as owner, while tx.origin is always the EOA running the
 *      test, so the two can never match.
 *
 *      These mocks mirror the exact authorization check of the lab contracts
 *      but take tx.origin as the owner, which makes the difference observable.
 */
contract TxOriginWalletMock {
    address public owner;

    constructor() {
        owner = tx.origin; // the EOA running the test
    }

    function deposit() external payable {}

    function executeTransfer(address payable to, uint256 amount) external {
        require(tx.origin == owner, "Not owner"); // same check as VulnerableWallet
        to.transfer(amount);
    }

    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }
}

contract MsgSenderWalletMock {
    address public owner;

    constructor() {
        owner = tx.origin;
    }

    function deposit() external payable {}

    function executeTransfer(address payable to, uint256 amount) external {
        require(msg.sender == owner, "Not owner"); // same check as FixedWallet
        to.transfer(amount);
    }

    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }
}

/// @dev Malicious contract: the wallet sees a legitimate owner-initiated call.
contract PhisherMock {
    function drain(address wallet) external returns (bool ok) {
        (ok, ) = wallet.call(
            abi.encodeWithSignature(
                "executeTransfer(address,uint256)",
                address(this),
                address(wallet).balance
            )
        );
    }

    receive() external payable {}
}
