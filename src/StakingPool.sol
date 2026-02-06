// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract StakingPool is Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;

    IERC20 public immutable stakingToken;
    uint256 public roundDuration;
    uint256 public currentRoundId;

    struct Stake {
        uint256 amount;
        uint256 timestamp;
    }

    mapping(address => Stake) public stakes;
    mapping(uint256 => address[3]) private _roundTopStakers;
    address[] private stakerList;

    event Staked(address indexed user, uint256 amount);
    event Withdrawn(address indexed user, uint256 amount, uint256 reward);
    event RoundEnded(uint256 indexed roundId, address[3] topStakers);
    event RewardsFunded(uint256 amount);

    // NOTE: if your OpenZeppelin Ownable requires an initial owner, forward msg.sender.
    constructor(
        IERC20 _stakingToken,
        uint256 _roundDuration
    ) Ownable(msg.sender) {
        stakingToken = _stakingToken;
        roundDuration = _roundDuration;
        currentRoundId = 1;
    }

    /// @notice Owner deposits tokens that will be used to pay rewards
    function fundRewards(uint256 amount) external onlyOwner {
        require(amount > 0, "Amount must be > 0");
        stakingToken.safeTransferFrom(msg.sender, address(this), amount);
        emit RewardsFunded(amount);
    }

    /// @notice Stake ERC20 tokens into the pool
    function stake(uint256 _amount) external nonReentrant {
        require(_amount > 0, "Cannot stake zero");

        stakingToken.safeTransferFrom(msg.sender, address(this), _amount);

        Stake storage s = stakes[msg.sender];
        if (s.amount == 0) {
            // new staker => track for ranking
            stakerList.push(msg.sender);
        }
        s.amount += _amount;
        s.timestamp = block.timestamp;

        emit Staked(msg.sender, _amount);
    }

    /// @notice Calculate simple time-proportional reward (example logic)
    function calculateReward(address _user) public view returns (uint256) {
        Stake storage s = stakes[_user];
        if (s.amount == 0) return 0;

        uint256 stakingTime = block.timestamp - s.timestamp;
        uint256 rewardRate = 10; // 10% per round (example)
        uint256 reward = (s.amount * rewardRate * stakingTime) /
            (100 * roundDuration);
        return reward;
    }

    /// @notice Withdraw stake + reward (owner must have funded rewards)
    function withdraw() external nonReentrant {
        Stake storage s = stakes[msg.sender];
        require(s.amount > 0, "No stake found");

        uint256 reward = calculateReward(msg.sender);
        uint256 total = s.amount + reward;

        require(
            stakingToken.balanceOf(address(this)) >= total,
            "Pool underfunded"
        );

        stakingToken.safeTransfer(msg.sender, total);

        emit Withdrawn(msg.sender, s.amount, reward);

        delete stakes[msg.sender];
        // note: we intentionally keep address in stakerList to avoid expensive removals
    }

    /// @notice End the current round and store top 3 stakers by amount
    function endRound() external onlyOwner {
        address[3] memory topStakers;
        uint256[3] memory topAmounts;

        // iterate over tracked stakers and compute top 3 by amount
        for (uint256 i = 0; i < stakerList.length; i++) {
            address user = stakerList[i];
            uint256 amount = stakes[user].amount;

            if (amount > topAmounts[0]) {
                // shift down 0 -> 1, 1 -> 2
                topAmounts[2] = topAmounts[1];
                topStakers[2] = topStakers[1];

                topAmounts[1] = topAmounts[0];
                topStakers[1] = topStakers[0];

                topAmounts[0] = amount;
                topStakers[0] = user;
            } else if (amount > topAmounts[1]) {
                topAmounts[2] = topAmounts[1];
                topStakers[2] = topStakers[1];

                topAmounts[1] = amount;
                topStakers[1] = user;
            } else if (amount > topAmounts[2]) {
                topAmounts[2] = amount;
                topStakers[2] = user;
            }
        }

        // store fixed-size array directly (no conversions, no undeclared vars)
        _roundTopStakers[currentRoundId] = topStakers;

        // emit the fixed-size array directly
        emit RoundEnded(currentRoundId, topStakers);

        currentRoundId++;
    }

    /// @notice Explicit getter to return the fixed-size top-3 array
    function getRoundTopStakers(
        uint256 roundId
    ) external view returns (address[3] memory) {
        return _roundTopStakers[roundId];
    }

    /// @notice Expose staker list length (optional helper for tests)
    function stakerCount() external view returns (uint256) {
        return stakerList.length;
    }
}
