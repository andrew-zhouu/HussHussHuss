---
area: progression
status: implemented
updated: 2026-11-23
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

An amount of HUSS Power **earned in the current run**. The amount grows with every LOCK IN level (`REBIRTH_BASE_REQUIREMENT`, `REBIRTH_REQUIREMENT_GROWTH`).

## What it gives

- A **permanent multiplier** on energy per HUSS and on capacity, growing with each level.
- A **transformation**: something visible the character gains.
- A **bigger character**, up to a cap.

## What it resets and keeps

Resets spendable power, power earned this run, energy, upgrade levels, the ball and the moves. Keeps venue lists, training zones, all-time power and rank, counters and everything else. The table is in [[Progression Overview]].

## Transformations today

> [!success] Implemented, procedural

`Cosmetics.luau` attaches parts and particle emitters to the character on the server so everyone sees them. Per its header, the tiers are a sweatband, then steam, flames, sparks, a halo, and a final-form glow, at increasing levels. The names shown to the player are in `Config.Transformations`.

> [!todo] Planned
> Transformations are built from primitive parts and built-in particle textures. They are a natural candidate for authored assets later in the overhaul (priority 5 in [[Development Priorities]]), but nothing is designed yet.

## Pacing

How long a run takes, and how that changes from one LOCK IN to the next, is measured with the simulators. The current figures and the known late-game wall are in [[Balancing]] and [[Playtest Log]].

## Source

- [ServerScriptService/Server/ShopService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/ShopService.luau): the `rebirth` action
- [ServerScriptService/Server/Cosmetics.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/Cosmetics.luau)
- Settings: the `LOCK IN` section of [Config.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Config.luau)
