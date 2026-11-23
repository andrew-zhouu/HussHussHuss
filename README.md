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
| **HUSS** | Tap / click / hold anywhere. Every third HUSS in a row is the big one (HUSS, HUSS, **HUSS!**). HUSSing in a training zone locks you in: more HUSS Energy per HUSS. |
| **SHOW OFF** | Step onto a venue's stage with at least 20% energy. Your move plays, a shockwave rolls through the crowd, and inspired people add to the payout. A full tank is a FULL SEND (+25%). |
| **UPGRADE** | Lung Power, Lung Capacity, Auto-HUSS, Aura, Showmanship, Lock-In Focus, 12 basketballs, 8 moves. |
| **NEXT VENUE** | Earning HUSS Power gets you on the list of the next venue, for good: more HUSS Power per show-off, a bigger and tougher crowd, and a better training zone next door. |
| **LOCK IN** | Rebirth: restart the run with a permanent multiplier, a transformation and a bigger character. Venues and training zones you unlocked stay unlocked. |

Other players amplify each other: back-to-back show-offs at the same venue by different players
build a chain bonus, people who are already HUSSing count extra, and spectators can hype the
performer for a bonus both ways.

## The town and its venues

One connected town, walked on foot. Everyone can go everywhere and watch; what a venue's
requirement gates is **performing** on its stage. A requirement is met once: from then on you are
on that venue's list for good (`profile.venues.unlocked`), through every LOCK IN.

| # | Venue | Where | To get on the list | Pays | Crowd |
| --- | --- | --- | --- | --- | --- |
| 1 | **THE PARTY** (house party) | Across Main Street from the court | Open to everyone | x1 | 42 partygoers |
| 2 | **OVERTIME** (nightclub) | East end of Main Street, across Buzzer Boulevard | 15K HUSS Power, all-time | x3 | 54 clubbers |

- Locking in a venue's **whole** crowd with one show-off doubles that payout and boosts everyone
  on the server for a minute (x1.5 for the party, x2 for the club, x3 while every venue in town is
  locked in at once).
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

## Training zones

Venues multiply the HUSS **Power** a show-off pays; training zones multiply the HUSS **Energy**
you bring to it. Anywhere in town a HUSS is worth x1.

| Zone | Where | To earn it | HUSS Energy |
| --- | --- | --- | --- |
| **LONELY COURT** | Where you spawn | Open to everyone | x1.5 |
| **ALLEY COURT** | Behind OVERTIME, through the stage door | Be on the OVERTIME list | x2 |

- A zone is not a second bonus on top of the lock-in meter: it is the meter's strength. HUSS by
  hand inside a zone and the meter fills (15 HUSSes); at full, every HUSS is worth the zone's
  multiplier. Stop HUSSing and it fades; step out and it is gone in a second. Auto-HUSS rides
  along with the meter but never fills it, so the bonus is for actively training.
- The **Lock-In Focus** upgrade stretches the bonus part of every zone by 20% per level
  (`Formulas.trainingMult`): x1.5 becomes x1.6, x1.7...; x2 becomes x2.2, x2.4... Better zones get
  more out of each level.
- Anyone can walk into any zone. One you have not earned shows what it would give and what it
  takes, and pays plain x1. Earned zones are kept through LOCK INs (`profile.zones.unlocked`).
- In the world a zone has a board over its hoop and corner marks on the ground; both are
  per-player (dark red until it is yours, lit while you train). The HUD's training strip under the
  energy bar shows the zone, the meter and the current multiplier while you are in one.

### Adding a training zone

1. Add its balance to `Config.TrainingZones` (`energyMult`, `requirement`, the `venue` it serves).
2. Add its rectangle to `WorldSpec.TrainingZones` (and its id to `TrainingZoneOrder`).
3. In its map builder call `BuildKit.zoneSign(parent, zone)` and `BuildKit.zoneCorners(parent, zone)`.

Requirements (`Shared/Requirements.luau`) are shared with venues: `totalPower`, `runPower`, `rank`,
`rebirths`, or `venue` (be on that venue's list). The server grants and saves unlocks in
`Profiles.refreshUnlocks`; nothing ever removes one.

## Project layout

Everything is code. The place file is a build artifact: the map, crowds, UI and effects are all
created at runtime, so Git holds the whole game.

```
default.project.json     Rojo project for release builds
dev.project.json         Same, plus HttpService enabled for the local dev link (Studio only)
ReplicatedStorage/Shared Config (all balance numbers), Formulas, Venues, TrainingZones, Requirements,
                         WorldSpec, Net, Format, Signal
ServerScriptService      Main.server.luau + Server/
                           WorldBuilder (court, Main Street, the party), Downtown (shops, the
                           boulevard, signage), ClubBuilder (OVERTIME, the alley court), BuildKit
                           PartyService (show-offs, venues), HussService, Profiles, DataService, ...
StarterPlayerScripts     Main.local.luau + Client/
                           Crowd, WorldFX, VenueScene, Training, CharacterFX, Moves, Audio, ShowOffController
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
node tools\devlink.js send server zones                        # training zones and the lock-in meter
node tools\devlink.js send server sim 2                        # in-engine pacing of the run after 2 LOCK INs
node tools\playtest.js                                         # scripted first session: court -> party -> club -> LOCK IN
python tools\balance_sim.py                                    # pacing simulation of the economy
python tools\balance_sim.py tune                               # re-fit prices and the club's crowd
python tools\balance_sim.py compare                            # what each rule change does, run by run
python tools\balance_sim.py exploits                           # strategies that must not beat normal play
```

Do not edit the place in Studio's edit mode: the next build overwrites it.
For a release build use `rojo build default.project.json -o HussHussHuss.rbxl` (no dev link).

## Before publishing

- Saving uses DataStores with session locking; it needs a published place with API access.
  In an unpublished Studio session an in-memory stand-in is used and the HUD says so.
- Game passes and developer products are defined in `Config.luau` with `id = 0`. Create them on the
  Creator Dashboard and fill in the IDs; until then the shop shows them as "coming soon".
- All audio comes from Roblox's licensed libraries (see `Client/Audio.luau` for the list).
