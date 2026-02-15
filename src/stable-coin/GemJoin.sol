// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {Auth} from "../lib/Auth.sol";
import {CircuitBreaker} from "../lib/CircuitBreaker.sol";

interface IGem {
  function decimals() external view returns (uint256);
  function transfer(address,uint256) external returns (bool);
  function transferFrom(address,address,uint256) external returns (bool);
}

interface ICDPEngine {
  function modifyCollateralBalance(bytes32,address,int256) external;
}


contract GemJoin is Auth, CircuitBreaker {
  ICDPEngine public cdpEngine;
  IGem public gem;
  bytes32 public collateralType;
  uint8 public decimals;

  event Join(address indexed usr, uint256 wad);
  event Exit(address indexed usr, uint256 wad);

  constructor(address vat_, bytes32 ilk_, address gem_) {
    cdpEngine = ICDPEngine(vat_);
    collateralType = ilk_;
    gem = IGem(gem_);
    decimals = uint8(gem.decimals());
  }

  function stop() external auth {
    _stop();
  }

  function join(address usr, uint256 wad) external notStopped {
    // casting to 'int256', if value >= 2**255, it will revert because wrap to negative
    // forge-lint: disable-next-line(unsafe-typecast)
    require(int(wad) >= 0, "overflow");
    cdpEngine.modifyCollateralBalance(collateralType, usr, int(wad));
    require(gem.transferFrom(msg.sender, address(this), wad), "transfer failed");
    emit Join(usr, wad);
  }

  function exit(address usr, uint256 wad) external {
    require(wad <= 2**255, "overflow");
    cdpEngine.modifyCollateralBalance(collateralType, msg.sender, -int(wad));
    require(gem.transfer(usr, wad), "transfer failed");
    emit Exit(usr, wad);
  }
}

