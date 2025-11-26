// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.7;
pragma abicoder v2;

import { Ownable } from "@openzeppelin/contracts/access/Ownable.sol";
import { ERC20 } from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract TestERC20 is ERC20 {
  constructor() ERC20("testERC20", "testERC20") {}

  function mint(address _account, uint256 _amount) external {
    _mint(_account, _amount);
  }
}

contract AdminERC20 is ERC20, Ownable {
  constructor(string memory name, string memory symbol) ERC20(name, symbol) {
    // Transfer ownership
    Ownable.transferOwnership(msg.sender);
  }

  function adminMint(address _to, uint256 _amount) external onlyOwner {
    _mint(_to, _amount);
  }

  function adminBurn(address _from, uint256 _amount) external onlyOwner {
    _burn(_from, _amount);
  }
}

contract NonTransferringERC20 is TestERC20 {
  function transfer(address to, uint256 amount) public virtual override returns (bool) {
    to;
    amount;
    return true;
  }

  function transferFrom(
    address from,
    address to,
    uint256 amount
  ) public virtual override returns (bool) {
    from;
    to;
    amount;
    return true;
  }
}