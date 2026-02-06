// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/StakingPool.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// @dev Minimal mock token
contract MockToken is ERC20 {
    constructor() ERC20("MockToken", "MTK") {
        _mint(msg.sender, 1_000_000 ether);
    }
}

contract StakingPoolTest is Test {
    MockToken token;
    StakingPool pool;
    address user;

    function setUp() public {
        // deploy token and pool (test contract is owner)
        token = new MockToken();
        pool = new StakingPool(IERC20(address(token)), 1 days);

        // create user and fund
        user = address(0x123);
        token.transfer(user, 1000 ether);

        // owner (this test contract) approves and funds the pool with rewards
        token.approve(address(pool), 500 ether);
        pool.fundRewards(500 ether);
    }

    function testStakeIncreasesBalance() public {
        vm.prank(user);
        token.approve(address(pool), 100 ether);

        vm.prank(user);
        pool.stake(100 ether);

        (uint256 amount, ) = pool.stakes(user);
        assertEq(amount, 100 ether, "stake amount stored incorrectly");
    }

    function testWithdrawAfterOneDay() public {
        vm.prank(user);
        token.approve(address(pool), 100 ether);

        vm.prank(user);
        pool.stake(100 ether);

        uint256 beforeBalance = token.balanceOf(user);

        vm.warp(block.timestamp + 1 days);

        vm.prank(user);
        pool.withdraw();

        uint256 afterBalance = token.balanceOf(user);
        assertGt(
            afterBalance,
            beforeBalance,
            "withdraw did not increase user balance (no reward paid)"
        );
    }

    function testOwnerCanEndRound() public {
        pool.endRound();
        assertEq(pool.currentRoundId(), 2, "currentRoundId did not increment");
    }
}
