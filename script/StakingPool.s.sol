// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {StakingPool} from "../src/StakingPool.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// @dev Simple mock token for local deployment
contract MockToken is ERC20 {
    constructor() ERC20("MockToken", "MTK") {
        _mint(msg.sender, 1_000_000 ether);
    }
}

contract StakingScript is Script {
    StakingPool public stakingPool;
    MockToken public token;

    function setUp() public {}

    function run() public {
        vm.startBroadcast();

        // 1. Deploy mock token
        token = new MockToken();

        // 2. Deploy staking pool (1 day round duration)
        stakingPool = new StakingPool(IERC20(address(token)), 1 days);

        console.log("MockToken deployed at:", address(token));
        console.log("StakingPool deployed at:", address(stakingPool));

        vm.stopBroadcast();
    }
}
