// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

import {Auth} from "../lib/Auth.sol";
import {CircuitBreaker} from "../lib/CircuitBreaker.sol";
import {RAY} from "../lib/Math.sol";

import {ICDPEngine} from "../interfaces/ICDPEngine.sol";
import {ICoin} from "../interfaces/ICoin.sol";

contract CoinJoin is Auth, CircuitBreaker {
    ICDPEngine public cdpEngine;
    ICoin public coin;
    event Join(address indexed usr, uint256 wad);
    event Exit(address indexed usr, uint256 wad);

    constructor(address cdpEngine_, address coin_) {
        cdpEngine = ICDPEngine(cdpEngine_);
        coin = ICoin(coin_);
    }

    function stop() external auth {
        _stop();
    }

    function join(address usr, uint256 wad) external notStopped {
        cdpEngine.transferCoin(address(this), usr, RAY * wad);
        coin.burn(msg.sender, wad);
        emit Join(usr, wad);
    }

    function exit(address usr, uint256 wad) external notStopped {
        cdpEngine.transferCoin(msg.sender, address(this), RAY * wad);
        coin.mint(usr, wad);
        emit Exit(usr, wad);
    }
}
