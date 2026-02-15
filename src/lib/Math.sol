// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

library Math {
    function add(uint256 x, int256 y) internal pure returns (uint256 z) {
        return y >= 0 ? x + uint256(y) : x - uint256(-y);
    }
}
