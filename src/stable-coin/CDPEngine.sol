// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

import {Auth} from "../lib/Auth.sol";
import {CircuitBreaker} from "../lib/CircuitBreaker.sol";
import {Math} from "../lib/Math.sol";

contract CDPEngine is Auth, CircuitBreaker {
    // collateral type => user => balance
    mapping(bytes32 => mapping(address => uint256)) public gem;

    // owner => user => boolean
    mapping(address => mapping(address => bool)) public can;

    mapping(address => uint256) public coin;

    function allowAccountModification(address usr) external {
        can[msg.sender][usr] = true;
    }

    function denyAccountModification(address usr) external {
        can[msg.sender][usr] = false;
    }

    function canModifyAccount(address owner, address usr) internal view returns (bool) {
        return owner == usr || can[owner][usr];
    }

    function modifyCollateralBalance(bytes32 colType, address usr, int256 wad) external auth {
        gem[colType][usr] = Math.add(gem[colType][usr], wad);
    }

    function transferCoin(address src, address dst, uint256 rad) external {
        require(canModifyAccount(src, msg.sender), "not allowed");
        coin[src] -= rad;
        coin[dst] += rad;
    }
}

