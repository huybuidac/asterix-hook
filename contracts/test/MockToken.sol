// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";

contract MockToken is ERC20Permit {
    uint8 public tokenDecimals;
    constructor(
        string memory name,
        string memory symbol,
        uint256 amountToMint,
        uint8 _tokenDecimals
    ) ERC20(name, symbol) ERC20Permit(name) {
        tokenDecimals = _tokenDecimals;
        _mint(msg.sender, amountToMint);
    }

    function decimals() public view override returns (uint8) {
        return tokenDecimals;
    }

    function mint(address to, uint256 amount) public {
        _mint(to, amount);
    }
}
