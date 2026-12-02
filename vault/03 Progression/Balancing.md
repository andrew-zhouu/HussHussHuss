---
area: progression
status: implemented
updated: 2026-12-01
sources:
  - tools/balance_sim.py
  - ServerScriptService/Server/DevService.luau
  - ServerScriptService/Server/ShopService.luau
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
| `economy` | The economy of 2026-12-01 for three assumed players: the game as applied (`now`), the proposal as written (the `ECONOMY` table: its base numbers) and the game before it (`BEFORE`), with when the first LOCK IN, the Meteor Dunk, ASCENSION and the last ball arrive. A section name after it (`first`, `meteor`, `balls`, `habits`, `rewards`, `cheers`, `venue`, `tail`, `keep`, `lungs`, `camp`, `events`, or `all`) prints one of the analyses behind the proposal (on `progression-fixes`, 2026-12-01; the three-way comparison since the economy was applied, `rc-economy`) |

Since 2026-11-30 (on `progression-fixes`) any mode also takes prices to try, written after it (`pacing ball6=7.5e10 lockin=8e10`): they apply to that run only and change no file. That is how a proposed price is projected before it is decided. Under `economy` they apply on top of the proposal, and `lockin3=` sets the third run's requirement.

The simulator's tables at the top of the file (`P`) are the game as applied; the older modes run on them too, so `tune` and `compare` now describe the game of 2026-12-01, not the one they were written for. The reference player of the first four modes always arrives with a full tank and buys the cheapest upgrade. `trap`, `pacing` and the newer checks in `exploits` and `compare` use a second model, `play()`, in which the habits are arguments: what the spare HUSS Power goes to, how full the tank is when the player walks, how long they will HUSS for one show-off, pauses, a slower walk, time away. With the reference's habits it gives the reference's timeline to the second. The casual player of `pacing` is a set of assumed habits (`PLAYERS` in the file), not a measurement, and so are the optimized, ordinary and casual players of `economy` (`ECONOMY_PLAYERS`). `play(events=True)` adds a converted venue's server-wide boost the way `PartyService` applies it, for a player alone on a server; it is off unless asked for.

## What "balanced" means here

> [!warning] Built on `rc-economy` (2026-12-01), simulated and checked once in Studio, never played by a person
> Andrew's direction of 2026-12-01: the first LOCK IN in about 8 to 10 minutes for an ordinary engaged first-time player, not 48 ([[Decision Log]]). It replaces the third point below. The economy below carries it. Every time quoted comes from the simulator's three assumed players; nobody has played it.

- The first show-off comes within the first minute.
- The second venue opens a few minutes in, not after a grind.
- The first LOCK IN lands inside one long session.
- Later runs are not longer than the first until deep into the game.
- No strategy that skips the intended loop wins: never leaving the starter area, skipping training zones, relying on Auto-HUSS, or clicking faster.
- No purchase puts SHOW OFF out of reach (since 2026-11-30, below).

The `TARGET` table in the simulator holds the targets of the economy before 2026-12-01; the economy of 2026-12-01 was fitted show-off by show-off instead (below).

## The economy of 2026-12-01

> [!warning] Built on `rc-economy`, not on `main`
> The proposal of 2026-12-01 (`review/progression/ECONOMY.md` in the main checkout) as Andrew approved it for the release: its decisions 1 to 8, 10 and 14. Not in it: keeping moves through a LOCK IN, the additions to the LOCK IN moment, a reveal of the new form and the six deficiencies of moves 1 to 5 (decisions 9, 11, 12 and 13, later).

What is now in `Config` and the code (the values themselves are in [Config.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Config.luau)):

- **Prices** of balls 2 to 12 and moves 2 to 8, cut so that the first run is about eighteen show-offs and each early ball or move costs a little under what one show-off pays where it should arrive.
- **The LOCK IN requirements** are a table for the first eight (`REBIRTH_REQUIREMENTS`), then the last one times `REBIRTH_REQUIREMENT_GROWTH` a level (`Formulas.rebirthRequirement`). The first is two show-offs after the fifth ball.
- **Tiers.** A ball or move may carry `lockIn`, the LOCK IN level it needs before it can be bought (`Config.tierOf`, `Formulas.tierLocked`): Tornado Handles, the Meteor Dunk, Inferno and Frostbite after the first, then one or two items for each level up to Pure HUSS after the seventh. The server refuses the purchase below it, with "Inferno opens at LOCK IN 1." (`ShopService`); BALLS and MOVES show the item locked with "LOCK IN 1" on its strip or button and on the big button, in both looks, in the windows' existing locked style; the menu's buy dot does not light for it. Without tiers a player who never presses LOCK IN would reach the Meteor Dunk sooner than one who does.
- **The two crowds** (`thresholdBase`, `thresholdGrowth` in `Config.Venues`) and OVERTIME's requirement: the whole party converts within the first few show-offs, the club's first night is a step up from it. The party's `thresholdBase` is decision 14, the easier crowd, applied after a check in Studio: a fresh player's first show-off on a full tank turns 23 of the 42 guests with it, 17 without it (and 5 in the game before 2026-12-01), and the second, third and fourth turn 26, 35 and all 42 ([[Playtest Log]]).
- **Title thresholds** 6 to 11 (`Config.Ranks`), so titles keep landing between purchases.
- **Rewards** (daily, drills, gifts, codes, welcome back, the Power packs) are worth N times the best show-off of **this run**, or before the run's first what a full tank would pay (`Formulas.rewardBasis`; the first claim fixes that value, as this run's best, so spending a reward does not raise the next). They no longer count towards LOCK IN (`Profiles.addReward`), the codes' flat amounts are not paid and the floor is `DAILY_MIN_REWARD`. The REWARDS window shows the same amounts. Rollback: `DevFlags.rewardsLegacy`. *Why:* sized by the best show-off ever, one night's reward replaced most of a run after a LOCK IN.
- **Cheers:** only `CHEER_REFILLS_PER_SHOW` cheers refill the cheerer between two of their own show-offs; every cheer still pays the performer's bonus (`PartyService`). 0 is the rule before. *Why:* three or more players could pass energy round without HUSSing.
- **A HUSS outside every training zone** (on a stage, in the street; Auto-HUSS too) is worth `TOWN_HUSS_MULT` (`HussService.apply`; the client predicts the same, `HussController.placeMult`). The proposal's quarter is built but **off (1) for the launch**, by the lead's call of 2026-12-01: nothing on screen explains it, so a new player HUSSing on the stage would see the bar fill four times slower for no visible reason. It changes nothing for the three simulated players, who HUSS only in zones; the cost is that never leaving the stage wins the first run again (5:42 against 8:32 for the ordinary player, [[Known Issues]]).
- **Lung Power** grows by `LUNG_POWER_GROWTH` a level (1.10, before 1.08), and the requirements from the second LOCK IN on were re-fitted to it so that the runs keep the proposal's lengths. *Why:* a tank otherwise takes minutes to fill late in the game.

Unchanged: upgrade prices and effects, the multipliers of balls and moves, energy and the tank, FULL SEND, the venues' and zones' multipliers, Auto-HUSS, and what a LOCK IN gives, resets and keeps.

**The simulator's numbers, 2026-12-01** (`python tools\balance_sim.py economy`, the game as applied, the party's `thresholdBase` at 3; three assumed players, all filling the first tank before the first show-off, as the tutorial now asks; no rewards, codes or other players):

| Since joining | Optimized | Ordinary | Casual |
| --- | --- | --- | --- |
| First LOCK IN available | 5:03 | 8:32 | 12:50 |
| Meteor Dunk first performed | 8:52 | 15:49 | 23:25 |
| ASCENSION bought | 55:56 | 1h38m | 2h30m |
| Pure HUSS, the last ball | 2h20m | 3h59m | 5h59m |

The ordinary player's runs to each LOCK IN: 8:32, 20:21, 25:46, 29:26, 39:42, 44:17, 48:39, 56:30, 1h23m. With the party's `thresholdBase` at 6 his first LOCK IN is 8:57 and the Meteor Dunk 16:15; the proposal as written (Lung Power 1.08, the base 6) gave 9:15 and 16:54. These are projections, not measurements ([[Playtest Log]]).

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
> Before 2026-12-01 runs got long several LOCK INs in, because the requirement grew x10 a level and the multiplier only +1. The economy of 2026-12-01 holds the ordinary player's runs between 20 and 57 minutes up to the eighth (above), but from the fourth run each brings one new thing, and after the eighth the requirement still grows x3 a level with nothing left to buy. A third venue and zone are the intended answer, and they are not part of the current phase. See [[Known Issues]].

The prices of balls and moves, an open question since 2026-11-30, are settled by the economy of 2026-12-01 above.

## What visual work must not do

Change a number as a side effect. If an animation, effect or UI change needs a timing or a value changed, treat it as a balance change: simulate, cross-check, log it in [[Decision Log]].
