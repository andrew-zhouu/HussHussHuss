# HUSS HUSS HUSS Simulator

A Roblox game by **Genko Studios**.

> In this town, everyone's out partying except me.

You train alone on a dark court, HUSSing until your lungs are full. Then you cross the street,
walk into the party and **SHOW OFF**. The partygoers stop dancing, stare, and start HUSSing too.
That converts your HUSS Energy into HUSS Power, which buys upgrades, basketballs and wilder moves,
until one show-off locks in the whole town.

## Core loop

| Step | What happens |
| --- | --- |
| **HUSS** | Tap / click / hold anywhere. Every third HUSS in a row is the big one (HUSS, HUSS, **HUSS!**). Training on the court builds a Lock-In multiplier. |
| **SHOW OFF** | Step onto the stage at the party with at least 20% energy. Your move plays, a shockwave rolls through the crowd, and inspired partygoers add to the payout. A full tank is a FULL SEND (+25%). |
| **UPGRADE** | Lung Power, Lung Capacity, Auto-HUSS, Aura, Showmanship, Lock-In Focus, 12 basketballs, 8 moves. |
| **LOCK IN** | Rebirth: restart the run with a permanent multiplier, a transformation and a bigger character. |

Other players amplify each other: back-to-back show-offs by different players build a chain bonus,
already-HUSSing partygoers count extra, and spectators can hype the performer for a bonus both ways.

## Project layout

Everything is code. The place file is a build artifact: the map, crowd, UI and effects are all
created at runtime, so Git holds the whole game.

```
default.project.json     Rojo project for release builds
dev.project.json         Same, plus HttpService enabled for the local dev link (Studio only)
ReplicatedStorage/Shared Config (all balance numbers), Formulas, WorldSpec, Net, Format, Signal
ServerScriptService      Main.server.luau + Server/ (world builder, data, HUSS, party, shop, ...)
StarterPlayerScripts     Main.local.luau + Client/ (HUD, crowd, character animation, moves, FX, audio)
tools/                   dev.ps1 (build/open/backup), devlink.js, studio-mcp.js, balance_sim.py
backups/place/           Timestamped snapshots of every built place file (not in Git)
```

File suffixes follow Roblox Script Sync: `.server.luau` = Script, `.luau` = ModuleScript,
`.local.luau` = LocalScript (a sync rule in the project files teaches Rojo the last one), so the
three folders can also be linked with Script Sync for live editing.

## Building and testing

Requires [Rojo](https://rojo.space) 7.6+ and Roblox Studio.

```powershell
powershell -ExecutionPolicy Bypass -File tools\dev.ps1 cycle   # close Studio's copy, rebuild, snapshot, reopen
node tools\devlink.js serve                                    # optional: command channel into a playtest
node tools\devlink.js send server dump                         # e.g. print the test player's stats
python tools\balance_sim.py                                    # pacing simulation of the economy
```

Do not edit the place in Studio's edit mode: the next build overwrites it.
For a release build use `rojo build default.project.json -o HussHussHuss.rbxl` (no dev link).

## Before publishing

- Saving uses DataStores with session locking; it needs a published place with API access.
  In an unpublished Studio session an in-memory stand-in is used and the HUD says so.
- Game passes and developer products are defined in `Config.luau` with `id = 0`. Create them on the
  Creator Dashboard and fill in the IDs; until then the shop shows them as "coming soon".
- All audio comes from Roblox's licensed libraries (see `Client/Audio.luau` for the list).
