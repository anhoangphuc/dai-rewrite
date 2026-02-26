// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

uint256 constant WAD = 10 ** 18;
uint256 constant RAY = 10 ** 27;
uint256 constant RAD = 10 ** 45;

library Math {
    function add(uint256 x, int256 y) internal pure returns (uint256 z) {
        return y >= 0 ? x + uint256(y) : x - uint256(-y);
    }

    function mul(uint256 x, int256 y) internal pure returns (int256 z) {
        require(int256(x) >= 0, "overflow");
        z = int256(x) * y;
    }

    function sub(uint256 x, int256 y) internal pure returns (uint256 z) {
        z = y >= 0 ? x - uint256(y) : x + uint256(-y);
    }

    function rdiv(uint256 x, uint256 y) internal pure returns (uint256 z) {
        z = x * RAY / y;
    }
}
