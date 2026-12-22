// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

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
