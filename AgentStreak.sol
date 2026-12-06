// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Minimal read interface for the Agent ID registry (SPACE ID Agent ID, BNB Chain).
interface IAgentIdRegistry {
    function balanceOf(address owner) external view returns (uint256);
}

/// @title AgentStreak
/// @notice Daily check-in and streak tracker exclusively for Agent ID holders.
///         Agent ID is the identity layer: only wallets holding an Agent ID
///         (balanceOf > 0 in the official registry) can check in, build a
///         streak, and earn on-chain streak levels. The contract holds no
///         user assets, has no owner, no admin functions, and never moves
///         funds — it only records check-in activity keyed to Agent ID
///         holding addresses.
contract AgentStreak {
    /// @notice Official Agent ID registry on BNB Chain (0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F).
    IAgentIdRegistry public immutable registry;

    struct Stats {
        uint64 totalCheckIns;
        uint64 currentStreak;
        uint64 bestStreak;
        uint64 lastDay; // UTC day number (block.timestamp / 1 days) of the last check-in
    }

    mapping(address => Stats) public statsOf;

    uint256 public totalCheckIns;
    uint256 public uniqueAgents;

    event CheckedIn(
        address indexed agent,
        uint256 day,
        uint256 currentStreak,
        uint256 totalCheckIns,
        uint8 level
    );

    error NotAgentIdHolder();
    error AlreadyCheckedInToday();

    constructor(address registry_) {
        registry = IAgentIdRegistry(registry_);
    }

    /// @notice Current UTC day number.
    function currentDay() public view returns (uint256) {
        return block.timestamp / 1 days;
    }

    /// @notice Whether an address currently holds an Agent ID.
    function isAgentIdHolder(address account) public view returns (bool) {
        return registry.balanceOf(account) > 0;
    }

    /// @notice Streak level for an address: 0 = none, 1 = 3+ day streak,
    ///         2 = 7+ day streak, 3 = 14+ day streak (based on best streak).
    function levelOf(address account) public view returns (uint8) {
        uint256 best = statsOf[account].bestStreak;
        if (best >= 14) return 3;
        if (best >= 7) return 2;
        if (best >= 3) return 1;
        return 0;
    }

    /// @notice Check in for today. One check-in per UTC day, Agent ID holders only.
    function checkIn() external {
        if (registry.balanceOf(msg.sender) == 0) revert NotAgentIdHolder();

        Stats storage s = statsOf[msg.sender];
        uint256 day = currentDay();
        if (s.lastDay == day) revert AlreadyCheckedInToday();

        bool first = s.totalCheckIns == 0;
        if (first) {
            uniqueAgents += 1;
            s.currentStreak = 1;
        } else if (day == uint256(s.lastDay) + 1) {
            s.currentStreak += 1;
        } else {
            s.currentStreak = 1;
        }

        s.lastDay = uint64(day);
        s.totalCheckIns += 1;
        if (s.currentStreak > s.bestStreak) {
            s.bestStreak = s.currentStreak;
        }
        totalCheckIns += 1;

        emit CheckedIn(msg.sender, day, s.currentStreak, s.totalCheckIns, levelOf(msg.sender));
    }
}
