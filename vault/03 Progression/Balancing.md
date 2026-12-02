---
area: progression
status: implemented
updated: 2026-12-01
sources:
  - tools/balance_sim.py
  - ServerScriptService/Server/DevService.luau
  - ReplicatedStorage/Shared/Config.luau
  - ReplicatedStorage/Shared/Formulas.luau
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
| `trap` | What SHOW OFF asks for before it opens, for players who buy Lung Capacity ahead of Lung Power or spend a reward with MAX (on `progression-fixes`, 2026-11-30) |
| `pacing` | When each ball and move unlocks, since first join and since each LOCK IN, for the reference player and a casual one (on `progression-fixes`, 2026-11-30) |
| `economy` | The economy proposed on 2026-12-01 (the `ECONOMY` table, not in the game) against the game today, for three assumed players: when the first LOCK IN, the Meteor Dunk, ASCENSION and the last ball arrive. A section name after it (`first`, `meteor`, `balls`, `habits`, `rewards`, `cheers`, `venue`, `tail`, `keep`, `lungs`, `camp`, `events`, or `all`) prints one of the analyses behind the proposal (on `progression-fixes`, 2026-12-01) |

Since 2026-11-30 (on `progression-fixes`) any mode also takes prices to try, written after it (`pacing ball6=7.5e10 lockin=8e10`): they apply to that run only and change no file. That is how a proposed price is projected before it is decided. Under `economy` they apply on top of the proposal, and `lockin3=` sets the third run's requirement.

The reference player of the first four modes always arrives with a full tank and buys the cheapest upgrade. `trap`, `pacing` and the newer checks in `exploits` and `compare` use a second model, `play()`, in which the habits are arguments: what the spare HUSS Power goes to, how full the tank is when the player walks, how long they will HUSS for one show-off, pauses, a slower walk, time away. With the reference's habits it gives the reference's timeline to the second. The casual player of `pacing` is a set of assumed habits (`PLAYERS` in the file), not a measurement, and so are the optimized, ordinary and casual players of `economy` (`ECONOMY_PLAYERS`). `play(events=True)` adds a converted venue's server-wide boost the way `PartyService` applies it, for a player alone on a server; it is off unless asked for.

## What "balanced" means here

> [!todo] Planned: Andrew's direction of 2026-12-01
> The first LOCK IN in about 8 to 10 minutes for an ordinary engaged first-time player, not 48: rapid early rewards, growing anticipation, an earned first LOCK IN, the Meteor Dunk as the next goal, then steady long-term progression ([[Decision Log]]). It replaces the third point below. A proposal now exists: the simulator's `ECONOMY` table (prices of balls and moves, the LOCK IN requirements, OVERTIME's requirement, the two crowds, the LOCK INs that gate the later balls and moves, the title thresholds) and its rule options for rewards, cheers and stage camping (`ECONOMY_RULES`), projected with `economy` on 2026-12-01 ([[Playtest Log]]). It is not applied: `Config` and the simulator's own tables are unchanged, and it waits for his approval.

- The first show-off comes within the first minute.
- The second venue opens a few minutes in, not after a grind.
- The first LOCK IN lands inside one long session.
- Later runs are not longer than the first until deep into the game.
- No strategy that skips the intended loop wins: never leaving the starter area, skipping training zones, relying on Auto-HUSS, or clicking faster.
- No purchase puts SHOW OFF out of reach (since 2026-11-30, below).

The concrete targets are the `TARGET` table in the simulator.

## Rules of thumb learned so far

- **Keep the simulator honest.** An earlier version assumed the lock-in meter was nearly always full. Most refills are shorter than the meter's ramp, so it over-estimated speed by about a tenth. It now models the ramp and real walking times.
- **Walking dominates.** Each loop is mostly the walk and the move, so doubling tap speed changes little, and so does a faster refill once refills are short.
- **Length is balance.** A longer move animation lengthens every loop. If the overhaul changes how long moves run, re-run the simulator.
- **Keep the three copies in sync.** `Config`, the table at the top of `balance_sim.py`, and the prices in `tools/playtest.js` must change together.
- **The reference player is not the fastest one.** It buys whichever upgrade is cheapest. A player who leans towards Lung Capacity, or buys whatever adds most HUSS Power per second for its price, finishes a first run a few minutes sooner, because a loop is mostly walking and a bigger tank makes each walk pay more ([[Playtest Log]], 2026-11-30). Prices are fitted to the reference; judge an exploit against the faster of the two.
- **A price chooses the run, not the minute.** A later run retraces the one before it in half to two thirds of its length, so anything new can only arrive after that, usually in the run's last quarter. Changing a price moves an item to another run, or changes how many arrive in one.
- **A tank gets slower to fill as the levels rise.** Lung Capacity grows faster per level than Lung Power (`Formulas.capacity`, `Formulas.lungs`), so with the two level with each other a full tank is worth more plain HUSSes at every level. It is seconds in a first run and about a minute by the seventh, and it is part of the late-game wall below.

## SHOW OFF's minimum and Lung Capacity

> [!warning] Built on `progression-fixes`, not merged
> Simulated on 2026-11-30, checked in a Studio playtest and against Andrew's seven points on 2026-12-01 ([[Playtest Log]]); what is still unverified (two players, a person's eye) is in [[Verification Status]]. Andrew asked for the fix and approved it on 2026-12-01; the rule is Claude's ([[Decision Log]]).

**The trap, before the fix.** A show-off needed a share (`SHOWOFF_MIN_FRACTION`) of the whole tank, and Lung Capacity grows the tank and nothing else, so every level of it put the next show-off further away. With the levels bought in step that is a second or two. Bought ahead of Lung Power it is not: one press of MAX on Lung Capacity with a reward in hand, at a moment when Lung Power is low (right after a LOCK IN, when every level is back at zero and rewards are still sized by the best show-off ever), left SHOW OFF more than an hour of HUSSing away, with HUSS Power only coming from show-offs.

**The rule now.** The minimum is the same share of the **driven tank** (`Formulas.derive`, `drivenCapacity` and `showMin`): the tank itself, or the tank Lung Capacity would give at the player's Lung Power level if that is smaller. The Giant Lungs pass does not count towards it. For a player whose Lung Capacity is not ahead of their Lung Power nothing changes. For one whose is, the tank still holds more and a full one still pays the FULL SEND, but SHOW OFF opens where it would have opened without the extra levels.

**A cheer follows the same tank.** A cheer's refill (`CHEER_ENERGY_FRACTION`) is a share of the driven tank too, and stays smaller than the minimum, so one cheer alone never pays for a show-off. Had the minimum been lowered and the cheer left on the whole tank, two players with big tanks could have passed energy back and forth without HUSSing (`exploits` prints the figure).

**Rollback.** `DevFlags.showMinLegacy` puts both back on the whole tank, in every game; in a Studio playtest the dev link's `server showmin old|new` switches it for the session and prints the numbers.

**What it does not change.** A tank that is slow to fill because both levels are high (the rule of thumb above), and the lab's `late` and `max` presets, whose levels no wallet could have bought ([[Known Issues]]).

## Known pacing issue

> [!warning] Late-game wall
> Runs get long several LOCK INs in, because the requirement grows faster than the multiplier. A third venue and zone are the intended answer, and they are not part of the current phase. See [[Known Issues]].

> [!question] Open question: the prices of balls and moves
> Projected on 2026-11-30 with `pacing` ([[Playtest Log]]): the last three moves first arrive after one, two and four LOCK INs, two of the first eight runs bring nothing new, and the last three balls are not reached at all. A set of new prices was put to Andrew that day, with its projections; no price changes until he decides ([[Decision Log]]).

## What visual work must not do

Change a number as a side effect. If an animation, effect or UI change needs a timing or a value changed, treat it as a balance change: simulate, cross-check, log it in [[Decision Log]].
