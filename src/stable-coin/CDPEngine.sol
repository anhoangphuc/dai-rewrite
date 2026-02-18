// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

import {Auth} from "../lib/Auth.sol";
import {CircuitBreaker} from "../lib/CircuitBreaker.sol";
import {Math} from "../lib/Math.sol";

contract CDPEngine is Auth, CircuitBreaker {
    struct Collateral {
        // total normalized debt [wad]
        // di = delta debt at time i
        // ri = rate_acc at time i
        // d0 / r0 + d1/r1 + ...
        uint256 debt;
        // accumulated rates [ray]
        uint256 rateAcc;
        // price with safety margin [ray]
        uint256 spot;
        // debt celing [rad]
        uint256 maxDebt;
        // user debt floor [rad]
        uint256 minDebt;
    }

    struct Position {
        // locked collateral [wad]
        uint256 collateral;
        // normalised debt [wad]
        uint256 debt;
    }

    // total debt ceiling
    uint256 public sysMaxDebt;

    // collateral type => user => balance
    mapping(bytes32 => mapping(address => uint256)) public gem;

    // owner => user => boolean
    mapping(address => mapping(address => bool)) public can;

    mapping(address => uint256) public coin;

    mapping(bytes32 => Collateral) public collaterals;
    mapping(bytes32 => mapping(address => Position)) public positions;

    function init(bytes32 colType) external auth {
        require(collaterals[colType].rateAcc == 0, "collateral already init");
        collaterals[colType].rateAcc = 10 ** 27;
    }

    function set(bytes32 key, uint256 value) external auth notStopped {
        if (key == "sys_max_debt") sysMaxDebt = value;
        else revert("key not recognized");
    }

    function set(bytes32 colType, bytes32 key, uint256 value) external auth notStopped {
        if (key == "spot") collaterals[colType].spot = value;
        else if (key == "max_debt") collaterals[colType].maxDebt = value;
        else if (key == "min_debt") collaterals[colType].minDebt = value;
        else revert("key not recognized");
    }

    function allowAccountModification(address usr) external {
        can[msg.sender][usr] = true;
    }

    function denyAccountModification(address usr) external {
        can[msg.sender][usr] = false;
    }

    function stop() external auth {
        _stop();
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

