// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

contract Auth {
    mapping(address => bool) public authorized;

    event GrantAuthorization(address indexed usr);
    event DenyAuthorization(address indexed usr);

    modifier auth() {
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
