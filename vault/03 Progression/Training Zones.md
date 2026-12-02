---
area: progression
status: implemented
updated: 2026-12-01
sources:
  - ReplicatedStorage/Shared/TrainingZones.luau
  - ServerScriptService/Server/HussService.luau
  - StarterPlayerScripts/Client/Training.luau
  - ReplicatedStorage/Shared/Formulas.luau
---
# Training Zones

> [!success] Implemented
> Verified on 2026-11-23 in Studio: the street pays plain energy, the starter court pays its bonus, the alley court pays nothing extra until OVERTIME is unlocked and its bonus after, the bonus drains within about a second of leaving, and Auto-HUSS alone earns none. See [[Playtest Log]].

## The rule

**Venues multiply the HUSS Power a show-off pays. Training zones multiply the HUSS Energy you bring to it.** Anywhere that is not a zone, a HUSS is worth its plain value.

> [!warning] Built on `rc-economy` (2026-12-01), not on `main`
> Anywhere that is not a zone a HUSS is worth a quarter of its plain value (`TOWN_HUSS_MULT`), Auto-HUSS's too, so that training in a zone is needed and standing on the stage is not the fastest way to play. A zone not yet earned still pays the plain value. The zones' signs and the HUD do not say so yet ([[Known Issues]]); [[HUSS Energy]], [[Balancing]].

| Zone | Where | To earn it |
| --- | --- | --- |
| [[Lonely Court]] | Where the player spawns | Open to everyone |
| Alley court at [[OVERTIME]] | Behind the club, through the stage door | Be on the OVERTIME list |

Multipliers are in `Config.TrainingZones`. Earned zones are kept through LOCK IN, like venues.

## One meter, not two bonuses

A zone is **not** a second multiplier stacked on the lock-in meter. It **is** the meter's strength.

- HUSS by hand inside a zone you have earned and the **lock-in meter** fills.
- At full, every HUSS is worth the zone's multiplier. While it fills, the value climbs from plain to that.
- Stop HUSSing and it fades. Step out of the zone and it is gone in about a second.
- **Auto-HUSS rides along** with whatever the meter currently is, but never fills it. The bonus is for actively training.

This was a deliberate integration: the court already had a meter worth a fixed bonus, and Andrew asked that zones not duplicate it. See [[Decision Log]].

## The Lock-In Focus upgrade

It stretches the **bonus part** of every zone by the same proportion per level (`Formulas.trainingMult`). A better zone therefore gets more out of each level, and the gap between zones widens as the player invests.

## Earned, not walled

Anyone can walk into any zone. In one they have not earned, the HUD says what it would give and what it takes, and HUSSing there is plain. The alley court asks for the OVERTIME list, so the two unlock together.

## What the player sees

- **The training strip** under the energy bar: zone name, the meter, and what a HUSS is worth right now. It turns gold at full ("LOCKED IN").
- **In the world:** a board over each court's hoop and corner marks on the ground. Both are per-player: dark red until the zone is yours, lit while you train in it.
- **Cues:** a short sound and a ground ring on entering, a quieter one on leaving, a chime when the meter fills.
- **VENUES panel:** a card per zone with a guide button.

Screenshots: [[Baseline Screenshots]].

## How it works

- A zone is a balance entry in `Config.TrainingZones` plus a rectangle in `WorldSpec.TrainingZones`, merged by `TrainingZones.luau`.
- `HussService` checks several times a second which zone each player stands in and whether they have earned it. The meter and its ceiling are server state and travel to the client in `Sync`.
- `Training.luau` on the client only presents: HUD strip, signs, corner marks, cues. It never changes what a HUSS is worth.

## Adding a zone

The checklist is in the repository's [README.md](https://github.com/andrew-zhouu/HussHussHuss/blob/main/README.md): a config entry, a rectangle, and two `BuildKit` calls for the sign and corner marks.

## Source

- [ReplicatedStorage/Shared/TrainingZones.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/TrainingZones.luau)
- [ServerScriptService/Server/HussService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/HussService.luau)
- [StarterPlayerScripts/Client/Training.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Training.luau)
