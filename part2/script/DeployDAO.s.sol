// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/MyGovernor.sol";
import "../src/GovernanceToken.sol";
import "@openzeppelin/contracts/governance/TimelockController.sol";

contract DeployDAO is Script {
    function run() external {
        uint256 pk = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(pk);

        vm.startBroadcast(pk);

        // 1. Token
        address treasury = deployer;
        address airdrop = deployer;
        address liquidity = deployer;
        address vesting = deployer;

        GovernanceToken token = new GovernanceToken(
            treasury,
            airdrop,
            liquidity,
            vesting
        );

        token.delegate(deployer);

        // 2. Timelock
        uint256 minDelay = 2 days;

        address[] memory proposers = new address[](0);
        address[] memory executors = new address[](1);
        executors[0] = address(0); // anyone can execute

        TimelockController timelock = new TimelockController(
            minDelay,
            proposers,
            executors,
            deployer
        );

        // 3. Governor
        MyGovernor governor = new MyGovernor(
            IVotes(address(token)),
            timelock
        );

        // 4. Roles
        timelock.grantRole(timelock.PROPOSER_ROLE(), address(governor));
        timelock.grantRole(timelock.EXECUTOR_ROLE(), address(0));

        timelock.renounceRole(
            timelock.DEFAULT_ADMIN_ROLE(),
            deployer
        );

        vm.stopBroadcast();
    }
}