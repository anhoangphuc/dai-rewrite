// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

import {ICDPEngine} from "../interfaces/ICDPEngine.sol";
import {Auth} from "../lib/Auth.sol";
import "../lib/Math.sol";

contract Jug is Auth {
    // ------- Data ---------
    struct Collateral {
        // Collateral-specific, per-second stability fee contribution [ray]
        uint256 fee;
        // Time of last drip [unix epoch timestamp]
        uint256 updatedAt;
    }

    mapping(bytes32 => Collateral) public collaterals;
    ICDPEngine public cdpEngine;
    address public dsEngine; // debtEngine
    uint256 public baseFee; // Global, per-second stability fee contribution [ray]

    constructor(address cdpEngine_) {
        cdpEngine = ICDPEngine(cdpEngine_);
    }

    function init(bytes32 colType) external {
        Collateral storage collateral = collaterals[colType];
        require(collateral.fee == 0, "Jug/ilk-already-init");
        collateral.fee = RAY;
        collateral.updatedAt = block.timestamp;
    }

    function set(bytes32 colType, bytes32 key, uint256 data) external auth {
        require(block.timestamp == collaterals[colType].updatedAt, "Jug/rho-not-updated");
        if (key == "fee") collaterals[colType].fee = data;
        else revert("Jug/set-recognized-param");
    }

    function set(bytes32 key, uint256 data) external auth {
        if (key == "base_fee") baseFee = data;
        else revert("Jug/set-unrcognized-param");
    }

    function set(bytes32 key, address data) external auth {
        if (key == "ds_engine") dsEngine = data;
        else revert("Jug/file-unrecognized-param");
    }

    // -- Stability Fee Collection ---
    function drip(bytes32 colType) external returns (uint256 rate) {
        require(block.timestamp >= collaterals[colType].updatedAt, "Jug/invalid-time-update");
        ICDPEngine.Collateral memory collateral = cdpEngine.collaterals(colType);
        rate = Math.rmul(
            Math.rpow(baseFee + collaterals[colType].fee, block.timestamp - collaterals[colType].updatedAt, RAY),
            collateral.rateAcc
        );
        cdpEngine.updateRateAcc(colType, dsEngine, Math.diff(rate, collateral.rateAcc));
        collaterals[colType].updatedAt = block.timestamp;
    }
}
