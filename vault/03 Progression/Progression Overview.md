---
area: progression
status: implemented
updated: 2026-12-01
sources:
  - ReplicatedStorage/Shared/Config.luau
  - ReplicatedStorage/Shared/Formulas.luau
---
# Progression Overview

> [!success] Implemented
> All of it is in the code and was exercised by the scripted playtest and the simulators. Numbers are deliberately not repeated here: every tuning value lives in [ReplicatedStorage/Shared/Config.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Config.luau) and the math in [ReplicatedStorage/Shared/Formulas.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Formulas.luau).

## Two currencies, two kinds of place

| | HUSS Energy | HUSS Power |
| --- | --- | --- |
| Earned by | HUSSing | Showing off |
| Capped by | Lung capacity | Nothing |
| Spent on | A show-off (all of it at once) | Upgrades, balls, moves |
| Boosted by place | [[Training Zones]] | Venues: [[Venue Unlocks]] |

Training zones and venues are complementary on purpose: zones raise the energy you bring, venues raise what a show-off pays for it.

## The layers, shortest to longest

1. **One loop** (seconds): fill the tank, walk, show off, spend. See [[Core Loop]].
2. **Upgrades** (minutes): six upgrade tracks, a better ball, a better move. See [[HUSS Power and Upgrades]].
3. **Ranks** (across runs): earned from all-time HUSS Power; each one is a permanent bonus and a bigger aura.
4. **Venues and zones** (once each, kept for good): the next stage and the training zone that comes with it. See [[Venue Unlocks]], [[Training Zones]].
5. **LOCK IN** (a whole run): reset for a permanent multiplier and a transformation. See [[LOCK IN]].

## What carries over a LOCK IN

| Resets | Kept |
| --- | --- |
| Spendable power, power earned this run, energy | All-time power and rank |
| Upgrade levels, Lock-In Focus included | Venue lists and training zones |
| Ball and moves | Lifetime counters, daily streak, drills, gifts, codes, settings |
| The training meter | Running boosts and game passes |

## Reasons to come back

> [!success] Implemented
> Daily login streak, daily drills, playtime gifts, promo codes and a welcome-back bonus, all in `RetentionService`. Rewards scale with the player's best show-off so they stay worth claiming at any stage.

> [!warning] Built on `rc-economy` (2026-12-01), not on `main`
> A reward is sized by the best show-off of the current run (before its first, what a full tank would pay), not the best ever, and does not count towards LOCK IN; codes pay no flat amount. The later balls and moves each need a LOCK IN level before they can be bought. See [[Balancing]].

## Paid items

> [!warning] Not active
> Game passes and developer products are defined in `Config` with id `0`, so the store shows them as coming soon and never opens a purchase prompt. Creating them needs Andrew. See [[Known Issues]].

## Notes in this area

- [[HUSS Energy]]
- [[HUSS Power and Upgrades]]
- [[Venue Unlocks]]
- [[Training Zones]]
- [[LOCK IN]]
- [[Balancing]]
