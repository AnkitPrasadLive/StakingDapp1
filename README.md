# StakingPool

A minimal ERC20 staking contract with time-based rewards and round-based top staker tracking.

## Features

* Stake ERC20 tokens
* Earn linear, time-proportional rewards
* Owner-funded reward pool
* Round system with top 3 stakers
* Uses OpenZeppelin (`Ownable`, `SafeERC20`, `ReentrancyGuard`)

## Deployment

```js
const stakingToken = "0xYourERC20Token";
const roundDuration = 7 * 24 * 60 * 60; // 7 days

const StakingPool = await ethers.getContractFactory("StakingPool");
const pool = await StakingPool.deploy(stakingToken, roundDuration);
await pool.waitForDeployment();
```

## Usage

### Fund Rewards (Owner)

```js
await token.approve(pool.getAddress(), amount);
await pool.fundRewards(amount);
```

### Stake

```js
await token.approve(pool.getAddress(), amount);
await pool.stake(amount);
```

### Withdraw

```js
await pool.withdraw();
```

### End Round (Owner)

```js
await pool.endRound();
```

### View Top Stakers

```js
await pool.getRoundTopStakers(roundId);
```

## Notes

* Rewards must be funded before withdrawals succeed.
* Staker addresses are not removed from internal tracking for gas efficiency.
* Reward logic is intentionally simple and meant as an example.

