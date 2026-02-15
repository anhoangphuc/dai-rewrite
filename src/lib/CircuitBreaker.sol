// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

contract CircuitBreaker {
    bool public live;

    event Stop();

    modifier notStopped() {
        require(live, "not lived");
        _;
    }

    constructor() {
        live = true;
    }

    function _stop() internal {
        live = false;
        emit Stop();
    }
}
