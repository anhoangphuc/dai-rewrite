// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

interface ICDPEngine {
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

    function collaterals(bytes32 colType) external view returns (Collateral memory);
    function modifyCollateralBalance(bytes32, address, int256) external;
    function transferCoin(address src, address dst, uint256 wad) external;
    function updateRateAcc(bytes32 colType, address coinDst, int256 deltaRateAcc) external;
    function mint(address debtDst, address coinDst, uint256 rad) external;
}
