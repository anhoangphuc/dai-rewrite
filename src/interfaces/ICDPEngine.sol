// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

interface ICDPEngine {
    function modifyCollateralBalance(bytes32, address, int256) external;
    function transferCoin(address src, address dst, uint256 wad) external;
}
