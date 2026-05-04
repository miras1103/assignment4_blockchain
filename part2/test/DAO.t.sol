// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/MyGovernor.sol";
import "../src/GovernanceToken.sol";
import "../src/Box.sol";
import "@openzeppelin/contracts/governance/TimelockController.sol";

contract DAOTest is Test {
    GovernanceToken token;
    TimelockController timelock;
    MyGovernor governor;
    Box box;

    address deployer = address(1);
    address user1 = address(2);
    address user2 = address(3);

    function setUp() public {
        vm.startPrank(deployer);

        token = new GovernanceToken(deployer, deployer, deployer, deployer);
        token.delegate(deployer);

        timelock = new TimelockController(
            2 days,
            new address[](0),
            new address[](1),
            deployer
        );

        governor = new MyGovernor(IVotes(address(token)), timelock);

        timelock.grantRole(timelock.PROPOSER_ROLE(), address(governor));
        timelock.grantRole(timelock.EXECUTOR_ROLE(), address(0));
        timelock.renounceRole(timelock.DEFAULT_ADMIN_ROLE(), deployer);

        token.transfer(address(timelock), 1000 ether);

        box = new Box();

        vm.stopPrank();
    }

    //  HELPERS 

    function _moveToActive() internal {
        vm.roll(block.number + 7201);
    }

    function _moveToEnd() internal {
        vm.roll(block.number + 50401);
    }

    function _execute(
        address[] memory targets,
        uint256[] memory values,
        bytes[] memory calldatas,
        string memory description
    ) internal {
        bytes32 hash = keccak256(bytes(description));
        governor.queue(targets, values, calldatas, hash);
        vm.warp(block.timestamp + 2 days);
        governor.execute(targets, values, calldatas, hash);
    }

    // TESTS

    function testTransferProposal() public {
        vm.startPrank(deployer);

        uint256 amount = 100 ether;

        address[] memory t = new address[](1);
        t[0] = address(token);

        uint256[] memory v = new uint256[](1);
        v[0] = 0;

        bytes[] memory c = new bytes[](1);
        c[0] = abi.encodeWithSignature("transfer(address,uint256)", user1, amount);

        string memory d = "transfer";

        uint256 id = governor.propose(t, v, c, d);

        _moveToActive();
        governor.castVote(id, 1);
        _moveToEnd();

        _execute(t, v, c, d);

        assertEq(token.balanceOf(user1), amount);

        vm.stopPrank();
    }

    function testBoxProposal() public {
        vm.startPrank(deployer);

        address[] memory t = new address[](1);
        t[0] = address(box);

        uint256[] memory v = new uint256[](1);

        bytes[] memory c = new bytes[](1);
        c[0] = abi.encodeWithSignature("store(uint256)", 42);

        string memory d = "store";

        uint256 id = governor.propose(t, v, c, d);

        _moveToActive();
        governor.castVote(id, 1);
        _moveToEnd();

        _execute(t, v, c, d);

        assertEq(box.retrieve(), 42);

        vm.stopPrank();
    }

   function testDelegationVoting() public {

    vm.startPrank(deployer);
    token.transfer(user1, 50_000 ether);
    vm.stopPrank();


    vm.prank(user1);
    token.delegate(user2);


    vm.roll(block.number + 1);


    vm.startPrank(deployer);

    address[] memory t = new address[](1);
    t[0] = address(box);

    uint256[] memory v = new uint256[](1);

    bytes[] memory c = new bytes[](1);
    c[0] = abi.encodeWithSignature("store(uint256)", 99);

    string memory d = "delegation";

    uint256 id = governor.propose(t, v, c, d);
    vm.stopPrank();

    vm.roll(block.number + 1);


    vm.roll(block.number + 7201);


    vm.prank(user2);
    governor.castVote(id, 1);


    vm.roll(block.number + 50401);


    bytes32 hash = keccak256(bytes(d));

    vm.startPrank(deployer);
    governor.queue(t, v, c, hash);

    vm.warp(block.timestamp + 2 days);

    governor.execute(t, v, c, hash);
    vm.stopPrank();

    assertEq(box.retrieve(), 99);
}

    function test_RevertIf_NoVotes() public {
    vm.startPrank(deployer);

    address[] memory t = new address[](1);
    t[0] = address(box);

    uint256[] memory v = new uint256[](1);

    bytes[] memory c = new bytes[](1);
    c[0] = abi.encodeWithSignature("store(uint256)", 55);

    string memory d = "fail";

    uint256 id = governor.propose(t, v, c, d);

    _moveToActive();
    _moveToEnd();

    bytes32 hash = keccak256(bytes(d));

    vm.expectRevert(); 
    governor.queue(t, v, c, hash);

    vm.stopPrank();
}

    function testAbstainVote() public {
        vm.startPrank(deployer);

        address[] memory t = new address[](1);
        t[0] = address(box);

        uint256[] memory v = new uint256[](1);

        bytes[] memory c = new bytes[](1);
        c[0] = abi.encodeWithSignature("store(uint256)", 7);

        string memory d = "abstain";

        uint256 id = governor.propose(t, v, c, d);

        _moveToActive();
        governor.castVote(id, 2); // abstain
        _moveToEnd();

        vm.stopPrank();
    }

    function testMultipleVotes() public {
        vm.startPrank(deployer);

        address[] memory t = new address[](1);
        t[0] = address(box);

        uint256[] memory v = new uint256[](1);

        bytes[] memory c = new bytes[](1);
        c[0] = abi.encodeWithSignature("store(uint256)", 11);

        string memory d = "multi";

        uint256 id = governor.propose(t, v, c, d);

        _moveToActive();
        governor.castVote(id, 1);

        vm.expectRevert();
        governor.castVote(id, 1);

        vm.stopPrank();
    }
    function testProposalStatePending() public {
    vm.startPrank(deployer);

    address[] memory t = new address[](1);
    t[0] = address(box);

    uint256[] memory v = new uint256[](1);

    bytes[] memory c = new bytes[](1);
    c[0] = abi.encodeWithSignature("store(uint256)", 1);

    uint256 id = governor.propose(t, v, c, "pending");

    assertEq(uint8(governor.state(id)), 0); // Pending

    vm.stopPrank();
}

function testProposalStateActive() public {
    vm.startPrank(deployer);

    address[] memory t = new address[](1);
    t[0] = address(box);

    uint256[] memory v = new uint256[](1);

    bytes[] memory c = new bytes[](1);
    c[0] = abi.encodeWithSignature("store(uint256)", 2);

    uint256 id = governor.propose(t, v, c, "active");

    vm.roll(block.number + 7201);

    assertEq(uint8(governor.state(id)), 1); // Active

    vm.stopPrank();
}

function testProposalStateSucceeded() public {
    vm.startPrank(deployer);

    address[] memory t = new address[](1);
    t[0] = address(box);

    uint256[] memory v = new uint256[](1);

    bytes[] memory c = new bytes[](1);
    c[0] = abi.encodeWithSignature("store(uint256)", 3);

    uint256 id = governor.propose(t, v, c, "succeeded");

    vm.roll(block.number + 7201);
    governor.castVote(id, 1);

    vm.roll(block.number + 50401);

    assertEq(uint8(governor.state(id)), 4); // Succeeded

    vm.stopPrank();
}

function testExecuteWithoutQueueRevert() public {
    vm.startPrank(deployer);

    address[] memory t = new address[](1);
    t[0] = address(box);

    uint256[] memory v = new uint256[](1);

    bytes[] memory c = new bytes[](1);
    c[0] = abi.encodeWithSignature("store(uint256)", 5);

    string memory d = "no queue";

    uint256 id = governor.propose(t, v, c, d);

    vm.roll(block.number + 7201);
    governor.castVote(id, 1);

    vm.roll(block.number + 50401);

    bytes32 hash = keccak256(bytes(d));

    vm.expectRevert();
    governor.execute(t, v, c, hash);

    vm.stopPrank();
}

function testVoteAgainst() public {
    vm.startPrank(deployer);

    address[] memory t = new address[](1);
    t[0] = address(box);

    uint256[] memory v = new uint256[](1);

    bytes[] memory c = new bytes[](1);
    c[0] = abi.encodeWithSignature("store(uint256)", 6);

    uint256 id = governor.propose(t, v, c, "against");

    vm.roll(block.number + 7201);
    governor.castVote(id, 0); // Against

    vm.roll(block.number + 50401);

    assertEq(uint8(governor.state(id)), 3); // Defeated

    vm.stopPrank();
}

function testQueueThenExecute() public {
    vm.startPrank(deployer);

    address[] memory t = new address[](1);
    t[0] = address(box);

    uint256[] memory v = new uint256[](1);

    bytes[] memory c = new bytes[](1);
    c[0] = abi.encodeWithSignature("store(uint256)", 77);

    string memory d = "queue execute";

    uint256 id = governor.propose(t, v, c, d);

    vm.roll(block.number + 7201);
    governor.castVote(id, 1);

    vm.roll(block.number + 50401);

    bytes32 hash = keccak256(bytes(d));

    governor.queue(t, v, c, hash);

    vm.warp(block.timestamp + 2 days);

    governor.execute(t, v, c, hash);

    assertEq(box.retrieve(), 77);

    vm.stopPrank();
}
}