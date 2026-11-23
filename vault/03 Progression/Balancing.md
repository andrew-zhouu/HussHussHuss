---
area: progression
status: implemented
updated: 2026-11-23
sources:
  - tools/balance_sim.py
  - ServerScriptService/Server/DevService.luau
  - ReplicatedStorage/Shared/Config.luau
---
# Balancing

> [!success] Implemented
> The method and tools below are what produced the current numbers. The numbers themselves are in [Config.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Config.luau); results of each tuning pass are dated entries in [[Playtest Log]].

## How the economy is tuned

1. **Offline simulator**, [tools/balance_sim.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/balance_sim.py). It mirrors `Config` and `Formulas` and plays a whole run in a fraction of a second with a fixed policy: tap at a steady rate, walk between a venue's training zone and its stage, always show off with a full tank, play whichever unlocked venue earns most per second, buy the next ball or move when affordable and otherwise the cheapest upgrade.
2. **In-engine cross-check.** `DevService` runs the same policy against the real formulas (`sim` over the dev link). The two must agree; on 2026-11-23 they matched to the second.
3. **Real play.** `tools/playtest.js` plays a first session with real taps, walking and remotes. It is slower than the simulator in known ways (spending pauses, payout card) and is the reality check.

## Simulator modes

| Mode | Answers |
| --- | --- |
| *(none)* | A timeline of the first run and a summary of later runs |
| `tune` | Re-fits ball and move prices, the LOCK IN requirement and the club's crowd to the targets at the top of the file |
| `compare` | What each rule change did, run by run |
| `exploits` | Whether a degenerate strategy beats normal play |

## What "balanced" means here

- The first show-off comes within the first minute.
- The second venue opens a few minutes in, not after a grind.
- The first LOCK IN lands inside one long session.
- Later runs are not longer than the first until deep into the game.
- No strategy that skips the intended loop wins: never leaving the starter area, skipping training zones, relying on Auto-HUSS, or clicking faster.

The concrete targets are the `TARGET` table in the simulator.

## Rules of thumb learned so far

- **Keep the simulator honest.** An earlier version assumed the lock-in meter was nearly always full. Most refills are shorter than the meter's ramp, so it over-estimated speed by about a tenth. It now models the ramp and real walking times.
- **Walking dominates.** Each loop is mostly the walk and the move, so doubling tap speed changes little, and so does a faster refill once refills are short.
- **Length is balance.** A longer move animation lengthens every loop. If the overhaul changes how long moves run, re-run the simulator.
- **Keep the three copies in sync.** `Config`, the table at the top of `balance_sim.py`, and the prices in `tools/playtest.js` must change together.

## Known pacing issue

> [!warning] Late-game wall
> Runs get long several LOCK INs in, because the requirement grows faster than the multiplier. A third venue and zone are the intended answer, and they are not part of the current phase. See [[Known Issues]].

## What visual work must not do

Change a number as a side effect. If an animation, effect or UI change needs a timing or a value changed, treat it as a balance change: simulate, cross-check, log it in [[Decision Log]].
