// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

interface IGem {
  function decimals() external view returns (uint256);
  function transfer(address,uint256) external returns (bool);
  function transferFrom(address,address,uint256) external returns (bool);
}

interface ICDPEngine {
  function modifyCollateralBalance(bytes32,address,int256) external;
}

contract Auth {
  mapping(address => bool) public authorized;

  event GrantAuthorization(address indexed usr);
  event DenyAuthorization(address indexed usr);

  modifier auth {
    require(authorized[msg.sender] == true, "not authorized");
    _;
  }

  constructor() {
    authorized[msg.sender] = true;
  }

  function grantAuth(address usr) external auth {
    authorized[usr] = true;
    emit GrantAuthorization(usr);
  }

  function denyAuth(address usr) external auth {
    authorized[usr] = false;
    emit DenyAuthorization(usr);
  }
}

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

