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
| **SHOW OFF** | Step onto a venue's stage with at least 20% energy (less if Lung Capacity has outrun Lung Power: the minimum never grows with a tank your lungs cannot fill). Your move plays, a shockwave rolls through the crowd, and inspired people add to the payout. A full tank is a FULL SEND (+25%). |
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
   `BuildKit.tag(part, tagName, venueId)`. Build its show-off stage with the kit's `showStage` (the same
   pad at every venue: `BuildKit.SHOW_STAGE`).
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
tools/                   dev.ps1 (build/open/backup), devlink.js, playtest.js, balance_sim.py,
                         studio-mcp.js (direct client for Studio's MCP server),
                         check_vault.py (link and label check for vault/),
                         blender/ (the animation pipeline: rig, keys, review, export)
assets/                  Art sources: Blender files, exports, textures, audio (see assets/README.md).
                         Empty for now; not part of the Rojo tree
vault/                   The project knowledge base: an Obsidian vault of linked notes and diagrams.
                         Start at vault/Home.md. Our own screenshots are in vault/Attachments/
CLAUDE.md                How an AI development session should use and maintain the vault
docs/                    starter-kit/ (documents this project began from; not current)
rokit.toml               Pins Rojo to the version the game is built with
.gitattributes           LF line endings everywhere; Git LFS for the art formats under assets/
backups/place/           Timestamped snapshots of every built place file (not in Git)
```

File suffixes follow Roblox Script Sync: `.server.luau` = Script, `.luau` = ModuleScript,
`.local.luau` = LocalScript (a sync rule in the project files teaches Rojo the last one), so the
three folders can also be linked with Script Sync for live editing.

## Knowledge base

Design intent, how each system works, the animation and visual-overhaul plans, playtest results and
decisions live in `vault/`, an [Obsidian](https://obsidian.md) vault. Open the `vault` folder as a
vault in Obsidian and start at `Home`. The notes are plain Markdown, so they can also be read here
or on GitHub. This README stays the reference for setup and commands.

After editing notes, run `python tools\check_vault.py`. It fails when a link, a property or a
source path in the vault no longer holds.

## Set up on a new Windows PC

Everything needed to rebuild the game is in this repository. The place file is generated from
source, so there is no place to download from Roblox and no file to copy between machines.

### 1. Install

| Tool | Needed for | Version this was built with |
| --- | --- | --- |
| [Roblox Studio](https://create.roblox.com/docs/studio/setup) | running and testing the game | current release; sign in once |
| [Git for Windows](https://git-scm.com/download/win) (includes Git LFS) | cloning the repository | Git 2.41, Git LFS 3.3 |
| [Rojo](https://rojo.space) | building the place file from source | **7.6.1** (pinned in `rokit.toml`) |
| [Node.js](https://nodejs.org) | optional: `tools\devlink.js`, `tools\playtest.js`, `tools\studio-mcp.js` | 22 |
| [Python 3](https://www.python.org) | optional: `tools\balance_sim.py`, `tools\check_vault.py` | 3.13 |
| [Blender](https://www.blender.org) | optional: making or changing an animation (`tools\blender\`). Exported clips are already in the repository | 5.3 |

PowerShell 5.1, which is part of Windows, runs `tools\dev.ps1`. The Node and Python tools use
only built-in modules: there is no `npm install` or `pip install` step.

Install Rojo either way:

- **With [Rokit](https://github.com/rojo-rbx/rokit):** run `rokit install` in the repository
  folder. It installs the version pinned in `rokit.toml`.
- **By hand:** download `rojo-7.6.1-windows-x86_64.zip` from the
  [Rojo 7.6.1 release](https://github.com/rojo-rbx/rojo/releases/tag/v7.6.1), unzip `rojo.exe`
  into a folder such as `C:\Tools\Rojo`, and add that folder to your PATH.

Check it in a new terminal:

```powershell
rojo --version
```

It should print `Rojo 7.6.1`. Only the `rojo` command-line tool is needed: no Studio plugin, no
`rojo serve`, no Script Sync setup.

### 2. Clone

```powershell
git clone https://github.com/andrew-zhouu/HussHussHuss.git
```

```powershell
cd HussHussHuss
```

```powershell
git lfs install
```

The repository is private, so Git asks you to sign in to GitHub the first time (a browser window
opens). `git lfs install` is needed once per machine; it matters as soon as there are art files
under `assets/`.

### 3. Build and play

```powershell
powershell -ExecutionPolicy Bypass -File tools\dev.ps1 cycle
```

This builds `HussHussHuss.rbxl` with Rojo, keeps a timestamped copy in `backups\place\`, and opens
it in Studio. Press **Play** (F5). The Output window should show:

```
[World] built ... parts in ... ms
[Boot] HUSS HUSS HUSS Simulator server ready in ... ms
[Client] ready in ... ms
```

A warning that DataStores are unavailable is expected in an unpublished place: progress is kept
in memory for that session only, and the HUD says "TEST SESSION - NOT SAVED".

`cycle` also closes the Studio window that already has `HussHussHuss.rbxl` open, **without
saving it**. That is deliberate: the place is a build artifact, and anything changed inside it by
hand would be overwritten by the next build anyway. If Studio asks whether to save when you close
it yourself, choose Don't Save.

## Development workflow

1. Start from an up-to-date `main` and make a branch for the piece of work:
   `git pull`, then `git switch -c my-change`.
2. Edit the Luau source in `ReplicatedStorage/`, `ServerScriptService/` and
   `StarterPlayerScripts/`. Never edit the place in Studio's edit mode: the next build overwrites it.
3. Rebuild and play: `tools\dev.ps1 cycle`, then Play in Studio.
4. Test. The dev link lets a terminal drive the running playtest, and `playtest.js` plays a whole
   first session by itself and fails loudly when a rule breaks. For balance changes, run the
   simulator and cross-check it against the real formulas in the running game.
5. Commit, push the branch, and merge into `main` once it is validated.

```powershell
powershell -ExecutionPolicy Bypass -File tools\dev.ps1 cycle   # close Studio's copy, rebuild, snapshot, reopen
powershell -ExecutionPolicy Bypass -File tools\dev.ps1 build   # only rebuild the place file
node tools\devlink.js serve                                    # command channel into a playtest (keep it running)
node tools\devlink.js send server venues                       # e.g. who may perform where
node tools\devlink.js send server zones                        # training zones and the lock-in meter
node tools\devlink.js send server sim 2                        # in-engine pacing of the run after 2 LOCK INs
node tools\playtest.js                                         # scripted first session: court -> party -> club -> LOCK IN
python tools\balance_sim.py                                    # pacing simulation of the economy
python tools\balance_sim.py tune                               # re-fit prices and the club's crowd
python tools\balance_sim.py compare                            # what each rule change does, run by run
python tools\balance_sim.py exploits                           # strategies that must not beat normal play
python tools\check_vault.py                                    # every link, label and source path in vault\ still holds
blender --background --python tools\blender\make.py -- windmill_dunk   # rebuild a move in Blender and export its clip
powershell -ExecutionPolicy Bypass -File tools\dev.ps1 cycle -Lab     # the animation lab: any HUSS or move at once, nothing else
node tools\devlink.js send client move 1                              # in the lab: play show-off move 1
node tools\devlink.js send server reload show1                        # in the lab: reload that move's choreography from disk
```

Animation work is done in the lab (`HussLab.rbxl`, built from `lab.project.json`), not in the game:
see `vault/05 Animation/Animation Lab.md`. Do not run `playtest.js` for animation or polish work;
it is for changes that could affect progression, saving or the economy.

The dev link only exists in Studio and only in builds made from `dev.project.json` (which is what
`dev.ps1` builds): it turns on HttpService so the game can reach `127.0.0.1`. For a release build
use `rojo build default.project.json -o HussHussHuss.rbxl`.

### What is not in the repository

- `HussHussHuss.rbxl` and `backups/`: generated on each machine by the build.
- Player data: it lives in Roblox DataStores once the place is published.
- Audio files: the game plays Roblox-hosted sounds by id (see `Client/Audio.luau`).
- Credentials of any kind. Nothing in the build needs one.

## Before publishing

- Saving uses DataStores with session locking; it needs a published place with API access.
  In an unpublished Studio session an in-memory stand-in is used and the HUD says so.
- Game passes and developer products are defined in `Config.luau` with `id = 0`. Create them on the
  Creator Dashboard and fill in the IDs; until then the shop shows them as "coming soon".
- All audio comes from Roblox's licensed libraries (see `Client/Audio.luau` for the list).
