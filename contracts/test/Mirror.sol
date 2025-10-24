// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {DN404Mirror} from "dn404/DN404Mirror.sol";

contract AstMirror is DN404Mirror {
    constructor(address deployer) DN404Mirror(deployer) {}
}