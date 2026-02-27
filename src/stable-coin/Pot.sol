// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

import {ICDPEngine} from "../interfaces/ICDPEngine.sol";

import {Auth} from "../lib/Auth.sol";
import {CircuitBreaker} from "../lib/CircuitBreaker.sol";
import "../lib/Math.sol";

contract Pot is Auth, CircuitBreaker {
    // Normalised Saving DAI [wad]
    mapping(address => uint256) public pie;
    // Total normalised saving DAI
    uint256 public totalPie;
    // The DAI saving rate
    uint256 public savingsRate;
    // The Rate Accumulator
    uint256 public rateAcc;

    ICDPEngine public cdpEngine;
    address public dsEngine;
    // Time of the last drip
    uint256 public updatedAt;

    constructor(address cdpEngine_) {
        cdpEngine = ICDPEngine(cdpEngine_);
        savingsRate = RAY;
        rateAcc = RAY;
        updatedAt = block.timestamp;
    }

    function set(bytes32 key, uint256 data) external auth notStopped {
        require(block.timestamp == updatedAt, "Pot/rho-not-updated");
        if (key == "savingRates") savingsRate = data;
        else revert("Pot/file-unrecognized-param");
    }

    function set(bytes32 key, address addr) external auth {
        if (key == "ds_engine") dsEngine = addr;
        else revert("Pot/file-unrecognized-param");
    }

    function stop() external auth {
        _stop();
        savingsRate = RAY;
    }

    // --- Saving Rate Accumulation ---
    function collectStabilityFee() external returns (uint256) {
        require(block.timestamp >= updatedAt, "Pot/invalid-now");

        uint256 acc = Math.rmul(Math.rpow(savingsRate, block.timestamp - updatedAt, RAY), rateAcc);

        uint256 deltaRateAcc = acc - rateAcc;
        rateAcc = acc;
        updatedAt = block.timestamp;
        cdpEngine.mint(address(dsEngine), address(this), totalPie * deltaRateAcc);

        return acc;
    }

    // ------ Saving Dai management -------
    function join(uint256 wad) external {
        require(block.timestamp == updatedAt, "Pot/rho-not-updated");
        pie[msg.sender] += wad;
        totalPie += wad;
        cdpEngine.transferCoin(msg.sender, address(this), rateAcc * wad);
    }

    function exit(uint256 wad) external {
        pie[msg.sender] -= wad;
        totalPie -= wad;
        cdpEngine.transferCoin(address(this), msg.sender, rateAcc * wad);
    }
}
