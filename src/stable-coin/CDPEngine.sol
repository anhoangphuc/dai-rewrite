// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

import {Auth} from "../lib/Auth.sol";
import {CircuitBreaker} from "../lib/CircuitBreaker.sol";

library Math {
    function add(uint256 x, int256 y) internal pure returns (uint256 z) {
        return y >= 0 ? x + uint256(y) : x - uint256(-y);
    }
}

contract CDPEngine is Auth, CircuitBreaker {
    // collateral type => user => balance
    mapping(bytes32 => mapping(address => uint256)) public gem;

    function modifyCollateralBalance(bytes32 colType, address usr, int256 wad) external auth {
        gem[colType][usr] = Math.add(gem[colType][usr], wad);
    }
}

