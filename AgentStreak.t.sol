// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {AgentStreak} from "../src/AgentStreak.sol";

contract MockRegistry {
    mapping(address => uint256) public balances;
    function set(address a, uint256 v) external { balances[a] = v; }
    function balanceOf(address a) external view returns (uint256) { return balances[a]; }
}

// Minimal cheatcode interface (avoids needing forge-std).
interface Vm {
    function warp(uint256) external;
    function prank(address) external;
    function expectRevert(bytes4) external;
}

contract AgentStreakTest {
    Vm constant vm = Vm(0x7109709ECfa91a80626fF3989D68f67F5b1DD12D);

    MockRegistry registry;
    AgentStreak streak;
    address alice = address(0xA11CE);
    address bob = address(0xB0B);

    function setUp() public {
        registry = new MockRegistry();
        streak = new AgentStreak(address(registry));
        registry.set(alice, 1); // Alice holds an Agent ID; Bob does not.
        vm.warp(20_000 days); // a realistic UTC day number
    }

    function testNonHolderCannotCheckIn() public {
        vm.prank(bob);
        vm.expectRevert(AgentStreak.NotAgentIdHolder.selector);
        streak.checkIn();
    }

    function testHolderCheckIn() public {
        vm.prank(alice);
        streak.checkIn();
        (uint64 total, uint64 cur, uint64 best, uint64 lastDay) = streak.statsOf(alice);
        require(total == 1 && cur == 1 && best == 1, "stats after first check-in");
        require(lastDay == 20_000, "lastDay recorded");
        require(streak.uniqueAgents() == 1, "uniqueAgents");
        require(streak.totalCheckIns() == 1, "totalCheckIns");
        require(streak.levelOf(alice) == 0, "no level yet");
    }

    function testDoubleCheckInSameDayReverts() public {
        vm.prank(alice);
        streak.checkIn();
        vm.prank(alice);
        vm.expectRevert(AgentStreak.AlreadyCheckedInToday.selector);
        streak.checkIn();
    }

    function testStreakBuildsAndBreaks() public {
        // Days 20000, 20001, 20002 -> streak 3 -> level 1
        for (uint256 i = 0; i < 3; i++) {
            vm.warp((20_000 + i) * 1 days + 1);
            vm.prank(alice);
            streak.checkIn();
        }
        (, uint64 cur, uint64 best,) = streak.statsOf(alice);
        require(cur == 3 && best == 3, "streak 3");
        require(streak.levelOf(alice) == 1, "level 1 at 3 days");

        // Skip a day -> streak resets to 1, best stays 3
        vm.warp(20_004 days + 1);
        vm.prank(alice);
        streak.checkIn();
        (, cur, best,) = streak.statsOf(alice);
        require(cur == 1 && best == 3, "streak reset, best kept");
    }

    function testLevel3At14Days() public {
        for (uint256 i = 0; i < 14; i++) {
            vm.warp((20_000 + i) * 1 days + 1);
            vm.prank(alice);
            streak.checkIn();
        }
        require(streak.levelOf(alice) == 3, "level 3 at 14 days");
        require(streak.uniqueAgents() == 1, "still one unique agent");
        require(streak.totalCheckIns() == 14, "14 total");
    }
}
