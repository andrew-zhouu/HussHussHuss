# HUSS HUSS HUSS Simulator

A Roblox game by **Genko Studios**.

> In this town, everyone's out partying except me.

You train alone on a dark court, HUSSing until your lungs are full. Then you cross the street,
walk into the party and **SHOW OFF**. The partygoers stop dancing, stare, and start HUSSing too.
That converts your HUSS Energy into HUSS Power, which buys upgrades, basketballs and wilder moves,
and gets you onto the guest list of the next, more prestigious venue down the road.

## Core loop

| Step | What happens |
| --- | --- |
| **HUSS** | Tap / click / hold anywhere. Every third HUSS in a row is the big one (HUSS, HUSS, **HUSS!**). Training on a court builds a Lock-In multiplier. |
| **SHOW OFF** | Step onto a venue's stage with at least 20% energy. Your move plays, a shockwave rolls through the crowd, and inspired people add to the payout. A full tank is a FULL SEND (+25%). |
| **UPGRADE** | Lung Power, Lung Capacity, Auto-HUSS, Aura, Showmanship, Lock-In Focus, 12 basketballs, 8 moves. |
| **NEXT VENUE** | Earning HUSS Power gets you on the list of the next venue: more HUSS Power per show-off, a bigger and tougher crowd. |
| **LOCK IN** | Rebirth: restart the run (and the climb through the venues) with a permanent multiplier, a transformation and a bigger character. |

Other players amplify each other: back-to-back show-offs at the same venue by different players
build a chain bonus, people who are already HUSSing count extra, and spectators can hype the
performer for a bonus both ways.

## The town and its venues

One connected town, walked on foot. Everyone can go everywhere and watch; what a venue's
requirement gates is **performing** on its stage.

| # | Venue | Where | To perform | Pays | Crowd |
| --- | --- | --- | --- | --- | --- |
| 1 | **THE PARTY** (house party) | Across Main Street from the court | Open to everyone | x1 | 42 partygoers |
| 2 | **OVERTIME** (nightclub) | East end of Main Street, across Buzzer Boulevard | 15K HUSS Power earned this run | x3 | 54 clubbers |

- Locking in a venue's **whole** crowd with one show-off doubles that payout and boosts everyone
  on the server for a minute (x1.5 for the party, x2 for the club, x3 while every venue in town is
  locked in at once).
- Each venue district has a training spot: the court at the start, the alley court behind
  OVERTIME (through the stage door).
- The first visit to a venue pays a finder's fee and is remembered in the profile
  (`venues.seen`). Together with each venue's `arrival` point and the action button on every card
  of the VENUES panel, that is what fast travel will plug into later. It is not implemented.
- Buzzer Boulevard ends in roadworks north and south: that is where the next venues go.

### Adding a venue

1. Add its balance to `Config.Venues` (requirement, `powerMult`, crowd thresholds, `eventMult`, `bpm`).
2. Add its geometry to `WorldSpec.Venues` (stage, dance floor, music, arrival point) and its
   crowd slots to `WorldSpec` (`SLOT_BUILDERS`, optionally `AMBIENT_BUILDERS`).
3. Write its map builder (see `Server/ClubBuilder.luau`) and tag the animated parts with
   `BuildKit.tag(part, tagName, venueId)`.
4. Give it a track in `Client/Audio.luau` (`VENUE_MUSIC`).

Everything else (who may perform, payouts, the crowd, lights, HUD, the VENUES panel, the guide
marker, the economy simulators) reads the venue list.

## Project layout

Everything is code. The place file is a build artifact: the map, crowds, UI and effects are all
created at runtime, so Git holds the whole game.

```
default.project.json     Rojo project for release builds
dev.project.json         Same, plus HttpService enabled for the local dev link (Studio only)
ReplicatedStorage/Shared Config (all balance numbers), Formulas, Venues, WorldSpec, Net, Format, Signal
ServerScriptService      Main.server.luau + Server/
                           WorldBuilder (court, Main Street, the party), Downtown (shops, the
                           boulevard, signage), ClubBuilder (OVERTIME, the alley court), BuildKit
                           PartyService (show-offs, venues), HussService, Profiles, DataService, ...
StarterPlayerScripts     Main.local.luau + Client/
                           Crowd, WorldFX, VenueScene, CharacterFX, Moves, Audio, ShowOffController
                           UI/ Hud, Panels, VenueUI, Kit (incl. the design foundations), ...
tools/                   dev.ps1 (build/open/backup), devlink.js, playtest.js, balance_sim.py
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
node tools\devlink.js send server venues                       # e.g. who may perform where
node tools\playtest.js                                         # scripted first session: court -> party -> club
python tools\balance_sim.py                                    # pacing simulation of the economy
python tools\balance_sim.py tune                               # re-fit prices and the club's crowd
```

Do not edit the place in Studio's edit mode: the next build overwrites it.
For a release build use `rojo build default.project.json -o HussHussHuss.rbxl` (no dev link).

## Before publishing

- Saving uses DataStores with session locking; it needs a published place with API access.
  In an unpublished Studio session an in-memory stand-in is used and the HUD says so.
- Game passes and developer products are defined in `Config.luau` with `id = 0`. Create them on the
  Creator Dashboard and fill in the IDs; until then the shop shows them as "coming soon".
- All audio comes from Roblox's licensed libraries (see `Client/Audio.luau` for the list).
