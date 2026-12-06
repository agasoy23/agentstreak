# AgentStreak

**Daily check-in and streak tracking for Binance Agent ID holders — live on BNB Smart Chain.**

AgentStreak turns Agent ID from a passive identity credential into a daily habit. Only wallets holding an Agent ID can check in, build streaks, and earn on-chain streak levels. Every check-in is recorded on-chain against the holder's address, creating a verifiable daily-activity reputation keyed to Agent ID.

## Live deployment (BNB Smart Chain, chainId 56)

| | |
|---|---|
| Contract | `0x5876893A7F87758Add4DF63FF6288a031B8a46dc` |
| BscScan (verified) | https://bscscan.com/address/0x5876893A7F87758Add4DF63FF6288a031B8a46dc#code |
| Agent ID registry | `0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F` (official, BNB Chain) |
| Deploy tx | `0xc6176c1692127bd1eff959da3bdcc019585dd81ad78f8c3648da18ef93a43932` |
| First check-in tx | `0xcf018b23db9d6941100dfa955b985e8f9a1933e9f350767d72a626ac584ec882` |

## How it works

1. `checkIn()` reads the official Agent ID registry (`balanceOf`) — non-holders are rejected with `NotAgentIdHolder`.
2. One check-in per UTC day per holder (`AlreadyCheckedInToday` otherwise).
3. Consecutive days build a **streak**; missing a day resets the current streak but keeps the best streak.
4. **Levels** from best streak: 3+ days = level 1, 7+ days = level 2, 14+ days = level 3.
5. Global counters (`totalCheckIns`, `uniqueAgents`) and a `CheckedIn` event make all activity publicly verifiable.

## Design principles

- **No owner, no admin functions, no upgrades.**
- **Holds no user assets** — the contract never receives, stores, or moves funds; it only records check-in activity.
- **Sybil-resistant by design** — participation is gated by holding a real Agent ID.

## How to use it

Any Agent ID holder can check in today from the BscScan contract page:
open the [verified contract](https://bscscan.com/address/0x5876893A7F87758Add4DF63FF6288a031B8a46dc#writeContract), connect a wallet that holds an Agent ID, and call `checkIn()`.

## Tech

- Solidity `0.8.24`, single file, MIT license
- `AgentStreak.sol` — the contract (with Foundry test suite `AgentStreak.t.sol`, 5/5 tests passing)

## Demo

See `demo.mp4` in this repository for a 60-second product walkthrough.
