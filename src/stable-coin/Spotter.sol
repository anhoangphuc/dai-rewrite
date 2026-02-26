// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

import {Auth} from "../lib/Auth.sol";
import {CircuitBreaker} from "../lib/CircuitBreaker.sol";
import {Math} from "../lib/Math.sol";

interface ICDPEngine {
    function set(bytes32, bytes32, uint256) external;
}

interface IPriceFeed {
    // wad
    function peek() external returns (uint256, bool);
}

contract Spotter is Auth, CircuitBreaker {
    struct Collateral {
        IPriceFeed pip;
        uint256 liquidationRatio;
    }

    mapping(bytes32 => Collateral) public collaterals;

    ICDPEngine cdpEngine;
    uint256 public par;

    event Poke(bytes32 colType, uint256 val, uint256 spot);

    constructor(address _cdpEngine) {
        cdpEngine = ICDPEngine(_cdpEngine);
        par = 10 ** 27;
    }

    function set(bytes32 colType, bytes32 key, address pip_) external auth notStopped {
        if (key == "pip") collaterals[colType].pip = IPriceFeed(pip_);
        else revert("Spotter/set-unrecognized-param");
    }

    function set(bytes32 key, uint256 data) external auth notStopped {
        if (key == "par") par = data;
        else revert("Spotter/set-unrecognized-param");
    }

    function set(bytes32 colType, bytes32 key, uint256 data) external notStopped {
        if (key == "liquidation_ratio") collaterals[colType].liquidationRatio = data;
        else revert("Spotter/set-unrecognized-param");
    }

    function poke(bytes32 colType) external {
        (uint256 val, bool ok) = collaterals[colType].pip.peek();
        // spot = (val * 10**9 / par) / liquidationRatio
        uint256 spot = ok ? Math.rdiv(Math.rdiv(val * 10 ** 9, par), collaterals[colType].liquidationRatio) : 0;
        cdpEngine.set(colType, "spot", spot);
        emit Poke(colType, val, spot);
    }

    function stop() external auth {
        _stop();
    }
}
