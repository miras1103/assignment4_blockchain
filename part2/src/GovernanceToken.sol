// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {ERC20Permit} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";
import {ERC20Votes} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Votes.sol";
import {Nonces} from "@openzeppelin/contracts/utils/Nonces.sol";

contract GovernanceToken is ERC20, ERC20Permit, ERC20Votes {

    constructor(address treasury, address airdrop, address liquidity, address vesting)
        ERC20("GovernanceToken", "GT")
        ERC20Permit("GovernanceToken")
    {
        uint256 totalSupply = 1_000_000 * 10 ** decimals();

        _mint(vesting, totalSupply * 40 / 100);   // team (vesting)
        _mint(treasury, totalSupply * 30 / 100);  // treasury
        _mint(airdrop, totalSupply * 20 / 100);   // community
        _mint(liquidity, totalSupply * 10 / 100); // liquidity
    }

    function _update(address from, address to, uint256 amount)
        internal
        override(ERC20, ERC20Votes)
    {
        super._update(from, to, amount);
    }

        function nonces(address owner)
        public
        view
        override(ERC20Permit, Nonces)
        returns (uint256)
    {
        return super.nonces(owner);
    }
}