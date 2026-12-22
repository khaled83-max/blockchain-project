// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @dev Minimal proxy so a Remix unit test can act as a caller that is NOT the
 *      deployer (the test contract always deploys the lab contracts, so it is
 *      their owner).
 */
contract ExternalCaller {
    function call(address target, bytes memory data) external payable returns (bool ok) {
        (ok, ) = target.call{value: msg.value}(data);
    }

    receive() external payable {}
}
