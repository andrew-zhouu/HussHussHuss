---
area: vision
status: implemented
updated: 2026-11-23
sources:
  - ServerScriptService/Server/HussService.luau
  - ServerScriptService/Server/PartyService.luau
  - ServerScriptService/Server/ShopService.luau
  - ReplicatedStorage/Shared/Formulas.luau
---
# Core Loop

> [!success] Implemented
> The whole loop below runs today. It was played end to end by a scripted bot in Studio; see [[Playtest Log]].

**HUSS → SHOW OFF → UPGRADE**, repeated, with two longer arcs wrapped around it: graduating to better venues, and LOCK IN.

The diagram is in [[Core Loop.canvas]].

## The loop, step by step

| Step | What the player does | What they get | More |
| --- | --- | --- | --- |
| **HUSS** | Taps, clicks or holds. Every third HUSS in a row is the big one. | HUSS Energy, up to their capacity | [[HUSS Energy]], [[HUSS Animation]] |
| **Train in a zone** | HUSSes by hand inside a training zone | A lock-in meter that makes each HUSS worth more | [[Training Zones]] |
| **Walk** | Crosses to a venue's stage with a full tank | The anticipation; the town is walked, not teleported | [[Town Overview]] |
| **SHOW OFF** | Presses SHOW OFF on a stage they are allowed on | A move plays, the crowd reacts, energy becomes HUSS Power | [[SHOW OFF Moves]], [[Crowd Choreography]] |
| **UPGRADE** | Spends HUSS Power | Stronger HUSSing, bigger tank, better balls and moves | [[HUSS Power and Upgrades]] |
| **Graduate** | Earns enough to get on the next venue's list | A stage that pays more, a tougher crowd, a better training zone, for good | [[Venue Unlocks]] |
| **LOCK IN** | Resets the run | A permanent multiplier, a transformation, a bigger character | [[LOCK IN]] |

## Why each step exists

- **HUSS** is the lonely part. It has to feel good by itself because the player does it thousands of times.
- **The walk** separates training from performing. It is short on purpose, and it is why the court faces the party.
- **SHOW OFF** is the payoff and the shareable moment. Its payout depends on how much energy was brought and how much of the crowd it reached, so a full tank and a better move both matter.
- **UPGRADE** changes how the next loop looks as well as what it pays.

## Multiplayer amplifiers

> [!success] Implemented
> In code, but see the warning.

- **Chains:** back-to-back show-offs at the same venue by different players add a bonus.
- **Cheers:** a spectator can hype a performer; both get something.
- **Venue lock-in:** converting a venue's whole crowd in one show-off boosts everyone on the server for a while.

> [!warning] Unverified
> None of the multiplayer parts have been tried with two real players. See [[Verification Status]].

## Source

- [ServerScriptService/Server/HussService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/HussService.luau): taps, Auto-HUSS, the lock-in meter
- [ServerScriptService/Server/PartyService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/PartyService.luau): show-offs, crowd state, chains, cheers, venue lock-ins
- [ServerScriptService/Server/ShopService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/ShopService.luau): upgrades, balls, moves, LOCK IN
