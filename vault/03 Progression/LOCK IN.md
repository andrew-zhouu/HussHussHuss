---
area: progression
status: implemented
updated: 2026-12-01
sources:
  - ServerScriptService/Server/ShopService.luau
  - ServerScriptService/Server/Cosmetics.luau
  - ReplicatedStorage/Shared/Formulas.luau
---
# LOCK IN

> [!success] Implemented
> A real LOCK IN was performed in the scripted playtest on 2026-11-23: the run reset, venues and zones stayed, and the first show-off of the new run was accepted at OVERTIME. See [[Playtest Log]].

LOCK IN is the game's rebirth: start the training arc over and come back permanently stronger.

> [!warning] Two things share the words "lock in"
> **LOCK IN** (capitals, the menu button) is the rebirth described here. The **lock-in meter** is the training bonus that fills while you HUSS in a zone; see [[Training Zones]]. Keep them apart in UI text and in notes.

## What it asks

An amount of HUSS Power **earned in the current run**. The amount grows with every LOCK IN level. Before 2026-12-01 it was `REBIRTH_BASE_REQUIREMENT` times `REBIRTH_REQUIREMENT_GROWTH` a level.

> [!warning] Built on `rc-economy` (2026-12-01), not on `main`
> A table for the first eight levels (`REBIRTH_REQUIREMENTS`), then the last one times `REBIRTH_REQUIREMENT_GROWTH` a level (`Formulas.rebirthRequirement`). Rewards no longer count towards it, only show-offs and cheers' bonuses do. **What a LOCK IN opens:** the later balls and moves each need a LOCK IN level before they can be bought (their tier, `lockIn` in `Config`); the first LOCK IN opens Tornado Handles, the Meteor Dunk, Inferno and Frostbite. The windows do not yet name what the next LOCK IN opens (decision 11 of the proposal, later). See [[Balancing]].

## What it gives

- A **permanent multiplier** on energy per HUSS and on capacity, growing with each level.
- A **transformation**: something visible the character gains.
- A **bigger character**, up to a cap.

## What it resets and keeps

Checked against the code on 2026-11-25 (`ShopService.luau`, the `rebirth` action):

- **Resets:** spendable HUSS Power and the power earned this run; HUSS Energy; every upgrade's level, Lock-In Focus included; the ball and the moves, back to the first of each; the training meter (it empties and refills in a few HUSSes).
- **Keeps:** all-time HUSS Power and the rank it gives; venue lists and their show counts; training zones; lifetime counters; the daily streak, drills, gifts and codes; running boosts; game passes (owned on Roblox, never touched); settings.

The table is in [[Progression Overview]]. The Glaze window lists the same (below).

## Transformations today

> [!success] Implemented, procedural

`Cosmetics.luau` attaches parts and particle emitters to the character on the server so everyone sees them. Per its header, the tiers are a sweatband, then steam, flames, sparks, a halo, and a final-form glow, at increasing levels. The names shown to the player are in `Config.Transformations`.

> [!todo] Planned
> Transformations are built from primitive parts and built-in particle textures. They are a natural candidate for authored assets later in the overhaul (priority 5 in [[Development Priorities]]), but nothing is designed yet.

## The window

In the classic look the LOCK IN panel is a card with the headline, the line, the multiplier, the run's bar and the button ([[HUD and Panels]]). In the Glaze look (`ui-overhaul-2`) LOCK IN opens a Foil window instead: the ladder of forms, NOW and NEXT on two pedestals at one shared zoom, the multiplier as the hero, what resets and what stays as two panels of chips (RESETS: HUSS Power, HUSS Energy, balls and moves, Lock-In Focus, the other upgrades, the training meter; KEEPS: title, venues, zones unlocked, stats, game passes, boosts; since the polish pass, 2026-11-25, so that the zones you earned staying and the meter emptying read apart, and Lock-In Focus reads as an upgrade), the run's bar and the button ([[UI Overhaul 2]], Stage 3A and the final round). Both looks ask twice, through one shared confirmation (`LockInConfirm.luau`, since 2026-11-25): the first press turns the button into TAP AGAIN!, which goes back after the confirmation window (`LockInConfirm.WINDOW`); only the second press sends the action, once. In the Glaze look the first press also lights RESETS and turns the run's bar red with what a second press does. A short arming moment follows it (`Motion.lockInArming`), shown in the Glaze window as the button's bar filling in gold: a press in it is the rest of a double tap and does nothing, so an accidental double tap does not LOCK IN, in either look. Then the button flashes and its bar runs down through the window, and a second press shows LOCKING IN! until the server answers (the arming moment is the lead's decision, the wording and a confirmation that answers every press Andrew's direction, 2026-11-25, [[Decision Log]]). The classic panel had no arming moment and an incomplete list until 2026-11-25; it now confirms through the same two-step and lists what resets and stays (Andrew, [[Decision Log]]).

## Pacing

How long a run takes, and how that changes from one LOCK IN to the next, is measured with the simulators. The current figures and the known late-game wall are in [[Balancing]] and [[Playtest Log]].

## Source

- [ServerScriptService/Server/ShopService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/ShopService.luau): the `rebirth` action
- [ServerScriptService/Server/Cosmetics.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/Cosmetics.luau)
- Settings: the `LOCK IN` section of [Config.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Config.luau)
