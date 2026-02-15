// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

interface IGem {
    function decimals() external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}
