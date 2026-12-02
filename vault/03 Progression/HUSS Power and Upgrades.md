---
area: progression
status: implemented
updated: 2026-12-01
sources:
  - ServerScriptService/Server/PartyService.luau
  - ServerScriptService/Server/ShopService.luau
  - ReplicatedStorage/Shared/Formulas.luau
  - ReplicatedStorage/Shared/Config.luau
---
# HUSS Power and Upgrades

> [!success] Implemented

HUSS Power is earned by showing off and spent on everything that makes the next show-off bigger.

## What a show-off pays

`Formulas.previewShow` computes the solo payout; `PartyService` adds the multiplayer parts. In words:

> energy spent × Showmanship × the move's power × the crowd multiplier × FULL SEND × the player's power multiplier × the venue's multiplier × a bonus for converting the whole crowd

- **The crowd multiplier** grows with every person the show-off inspires. How many it inspires depends on "wow": energy spent, the Aura upgrade and the move's wow factor. Each venue's crowd is a ladder of people who are each harder to impress than the last.
- **The player's power multiplier** combines rank, power passes, timed boosts and server-wide events.
- **The venue's multiplier** is why graduating matters. See [[Venue Unlocks]].
- **Multiplayer extras:** people who were already HUSSing count again (re-hype), back-to-back show-offs by different players build a chain, and each cheering spectator adds a little. A cheer also refills part of the cheerer's own energy: a share of their tank on `main`, of their driven tank on `progression-fixes` ([[HUSS Energy]]). On `rc-economy` (2026-12-01) only `CHEER_REFILLS_PER_SHOW` cheers (one) refill the cheerer between two of their own show-offs; the rest still pay the performer's bonus ([[Balancing]]).

The payout card shows every one of these landing in turn; see [[Show-Off Cinematics]].

## What power buys

| Purchase | Effect | Visible change |
| --- | --- | --- |
| **Lung Power** | More energy per HUSS | |
| **Lung Capacity** | A bigger tank, so bigger show-offs. It adds nothing to how fast the tank fills: see the trap in [[Balancing]] | |
| **Auto-HUSS** | HUSSes without input | |
| **Aura** | Reaches more of the crowd; more per person | |
| **Showmanship** | More power from the same energy | |
| **Lock-In Focus** | A bigger bonus in every training zone | The meter's ceiling in the HUD |
| **Basketballs** | One multiplier on energy per HUSS and capacity | A new ball |
| **Moves** | More power and much more wow | A new show-off animation |

Upgrade prices grow geometrically per level. Ball and move prices are hand-fitted to the pacing targets; see [[Balancing]]. On `rc-economy` (2026-12-01) the later balls and moves also need a LOCK IN level before they can be bought (their tier), and BALLS and MOVES show them locked with "LOCK IN 1" and so on until then.

## Ranks

Earned from all-time HUSS Power, so they survive LOCK IN. Each rank adds a permanent power bonus and changes the aura and the name plate. The interface calls them **titles** (Glaze, since 2026-11-25): the HUD's title plate shows the one you hold and the bar to the next, and TITLES shows them all, the next one revealed and the rest as mystery cards ([[UI Overhaul 2]], the polish pass).

## Design notes for the overhaul

- A move has two jobs that must stay in step: it is a balance item (power, wow, length) and it is the game's main spectacle. See [[SHOW OFF Moves]].
- Balls and LOCK IN transformations are the main ways progress shows on the character. Their current look is procedural; see [[HUSS Animation]] and [[LOCK IN]].

## Source

- [ServerScriptService/Server/PartyService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/PartyService.luau): `tryShowOff`
- [ServerScriptService/Server/ShopService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/ShopService.luau)
- Tables: `Upgrades`, `Balls`, `Moves`, `Ranks` in [Config.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Config.luau)
