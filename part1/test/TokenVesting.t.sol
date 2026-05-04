// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/GovernanceToken.sol";
import "../src/TokenVesting.sol";

contract TokenVestingTest is Test {

    GovernanceToken token;
    TokenVesting vesting;

    address beneficiary = address(1);

    function setUp() public {
        token = new GovernanceToken(address(2), address(3), address(4), address(this));
        vesting = new TokenVesting(address(token), beneficiary, 365 days);

        token.transfer(address(vesting), 400_000 ether);
    }

    function testCannotReleaseEarly() public {
        vm.expectRevert();
        vesting.release();
    }

    function testPartialRelease() public {
        vm.warp(block.timestamp + 180 days);

        vesting.release();

        assertGt(token.balanceOf(beneficiary), 0);
    }

    function testFullRelease() public {
        vm.warp(block.timestamp + 365 days);

        vesting.release();

        assertEq(token.balanceOf(beneficiary), 400_000 ether);
    }

    function testLinearVesting() public {
    vm.warp(block.timestamp + 180 days);

    uint256 vested = vesting.vestedAmount(block.timestamp);

    assertApproxEqAbs(vested, 197_260 ether, 1e21);
}
}