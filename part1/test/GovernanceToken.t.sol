// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/GovernanceToken.sol";
import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";

contract GovernanceTokenTest is Test {

    GovernanceToken token;

    address treasury = address(1);
    address airdrop = address(2);
    address liquidity = address(3);
    address vesting = address(4);

    uint256 privateKey = 0xA11CE;
    address user;

    function setUp() public {
        token = new GovernanceToken(treasury, airdrop, liquidity, vesting);
        user = vm.addr(privateKey);
    }

    function testTotalSupply() public {
        assertEq(token.totalSupply(), 1_000_000 ether);
    }

    function testDistribution() public {
        assertEq(token.balanceOf(vesting), 400_000 ether);
        assertEq(token.balanceOf(treasury), 300_000 ether);
        assertEq(token.balanceOf(airdrop), 200_000 ether);
        assertEq(token.balanceOf(liquidity), 100_000 ether);
    }

    function testDelegation() public {
        vm.prank(treasury);
        token.delegate(treasury);

        assertEq(token.getVotes(treasury), token.balanceOf(treasury));
    }

    function testVotingPowerSnapshot() public {
        vm.prank(treasury);
        token.delegate(treasury);

        uint256 beforeVotes = token.getVotes(treasury);

        vm.prank(treasury);
        token.transfer(address(9), 100 ether);

        uint256 afterVotes = token.getVotes(treasury);

        assertLt(afterVotes, beforeVotes);
    }

    function testPermit() public {
        uint256 value = 100 ether;
        uint256 deadline = block.timestamp + 1 hours;

        bytes32 structHash = keccak256(
            abi.encode(
                keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)"),
                user,
                address(this),
                value,
                token.nonces(user),
                deadline
            )
        );

        bytes32 hash = keccak256(
            abi.encodePacked("\x19\x01", token.DOMAIN_SEPARATOR(), structHash)
        );

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(privateKey, hash);

        token.permit(user, address(this), value, deadline, v, r, s);

        assertEq(token.allowance(user, address(this)), value);
    }
}