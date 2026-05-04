// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract TokenVesting {

    IERC20 public immutable token;
    address public immutable beneficiary;

    uint256 public immutable start;
    uint256 public immutable duration;

    uint256 public released;

    constructor(address _token, address _beneficiary, uint256 _duration) {
        token = IERC20(_token);
        beneficiary = _beneficiary;
        duration = _duration;
        start = block.timestamp;
    }

    function release() public {
        uint256 releasable = vestedAmount(block.timestamp) - released;
        require(releasable > 0, "Nothing to release");

        released += releasable;
        token.transfer(beneficiary, releasable);
    }

    function vestedAmount(uint256 timestamp) public view returns (uint256) {
        uint256 total = token.balanceOf(address(this)) + released;

        if (timestamp < start) {
            return 0;
        } else if (timestamp >= start + duration) {
            return total;
        } else {
            return (total * (timestamp - start)) / duration;
        }
    }
}