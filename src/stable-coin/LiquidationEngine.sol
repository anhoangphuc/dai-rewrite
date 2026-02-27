// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

import {ICDPEngine} from "../interfaces/ICDPEngine.sol";

import {Auth} from "../lib/Auth.sol";
import {CircuitBreaker} from "../lib/CircuitBreaker.sol";
import "../lib/Math.sol";

interface ICollateralAuction {
    function collateralType() external view returns (bytes32);
    function start(uint256 coinAmount, uint256 collateralAmount, address user, address keeper)
        external
        returns (uint256);
}

interface IDSEngine {
    function pushDebtToQueue(uint256 debt) external;
}

contract LiquidationEngine is Auth, CircuitBreaker {
    // ----- Data --------
    struct Collateral {
        address auction;
        uint256 penalty;
        uint256 maxCoin;
        uint256 coinAmount;
    }

    ICDPEngine public immutable cdpEngine;

    mapping(bytes32 => Collateral) public collaterals;

    IDSEngine public dsEngine; // Debt engine

    // Max DAI needed to cover debt + fees of active auctions [rad]
    uint256 public maxCoin;
    // Amt DAI needed to cover debt + fees of active auctions [rad]
    uint256 public totalCoin;

    event Liquidate(
        bytes32 indexed colType,
        address indexed cdp,
        uint256 deltaCol,
        uint256 deltaDebt,
        uint256 due,
        address auction,
        uint256 indexed id
    );

    event Remove(bytes32 indexed colType, uint256 rad);

    constructor(address cdpEngine_) {
        cdpEngine = ICDPEngine(cdpEngine_);
    }

    function penalty(bytes32 colType) external view returns (uint256) {
        return collaterals[colType].penalty;
    }

    function liquidate(bytes32 colType, address cdp, address keeper) external notStopped returns (uint256 id) {
        ICDPEngine.Position memory pos = cdpEngine.positions(colType, cdp);
        ICDPEngine.Collateral memory c = cdpEngine.collaterals(colType);
        Collateral memory col = collaterals[colType];

        uint256 deltaDebt;
        {
            require(c.spot > 0 && pos.collateral * c.spot < pos.debt * c.rateAcc, "Dog/not-unsafe");
            require(maxCoin > totalCoin && col.maxCoin > col.coinAmount, "Dog/liquidation-limit-hit");

            uint256 room = Math.min(maxCoin - totalCoin, col.maxCoin - col.coinAmount);
            deltaDebt = Math.min(pos.debt, room * WAD / c.rateAcc / col.penalty);

            // Parital liquidation case logic
            if (pos.debt > deltaDebt) {
                if ((pos.debt - deltaDebt) * c.rateAcc < c.minDebt) {
                    // If the leftovers would be dusty, just liquidate it entirely.
                    // This will result in at least one of dirt_i > hole_i or Dirt > Hole becoming true.
                    // The amount of excess will be bounded above by ceiling(dust_i * chop_i / WAD).
                    // This deviation is assumed to be small compared to both hole_i and Hole, so that
                    // the extra amount of target BEI over the limits intended is not of economic concern.
                    deltaDebt = pos.debt;
                } else {
                    // In a partial liquidation, the resulting auction should also be non-dusty.
                    require(deltaDebt * c.rateAcc >= c.minDebt, "dusty auction from partial liquidation");
                }
            }
        }

        uint256 deltaCol = pos.collateral * deltaDebt / pos.debt;

        require(deltaCol > 0, "Dog/null-auction");
        require(deltaDebt <= 2 ** 255 && deltaCol <= 2 ** 255, "Dog/overflow");

        cdpEngine.grab({
            colType: colType,
            cdp: cdp,
            gemDst: col.auction,
            debtDst: address(dsEngine),
            deltaCol: -int256(deltaCol),
            deltaDebt: -int256(deltaDebt)
        });

        uint256 due = deltaDebt * c.rateAcc;
        dsEngine.pushDebtToQueue(due);

        {
            // Avoid stack too deep
            // This calculation will overflow if dart * rate exceeds ~10^14
            uint256 targetCoinAmount = due * col.penalty / WAD;
            totalCoin += targetCoinAmount;
            collaterals[colType].coinAmount += targetCoinAmount;

            id = ICollateralAuction(col.auction)
                .start({coinAmount: targetCoinAmount, collateralAmount: deltaCol, user: cdp, keeper: keeper});
        }

        emit Liquidate(colType, cdp, deltaCol, deltaDebt, due, col.auction, id);
    }
}
