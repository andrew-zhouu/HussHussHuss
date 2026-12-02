---
area: architecture
status: implemented
updated: 2026-12-01
sources:
  - default.project.json
  - dev.project.json
  - rokit.toml
  - tools/dev.ps1
  - tools/devlink.js
  - tools/playtest.js
  - tools/balance_sim.py
  - tools/studio-mcp.js
  - tools/check_vault.py
  - tools/blender/make.py
---
# Build and Tooling

> [!success] Implemented
> Verified on 2026-11-23: a fresh clone from GitHub, built with the documented command, produced a place file byte-identical to the working build, and that build booted in Studio. See [[Playtest Log]].

Setup on a new computer is in the repository's [README.md](https://github.com/andrew-zhouu/HussHussHuss/blob/main/README.md). This note explains how the pieces fit, not how to install them.

## From source to a running game

1. **Source** is Luau in `ReplicatedStorage/`, `ServerScriptService/` and `StarterPlayerScripts/`.
2. **Rojo** builds those folders into `HussHussHuss.rbxl`. The build is deterministic: the same source gives the same file, byte for byte.
3. **Studio** opens the place. Pressing Play runs the server bootstrap, which builds the world from code.

File suffixes decide the script type: `.server.luau` is a Script, `.luau` a ModuleScript, `.local.luau` a LocalScript. The last one needs a sync rule, which both project files declare.

> [!warning] Never edit the place in Studio's edit mode
> The next build overwrites it. All changes go into source.

## Two project files

| File | Used for | Difference |
| --- | --- | --- |
| `dev.project.json` | Day-to-day work; what `tools/dev.ps1` builds | Turns on HttpService so the dev link can reach `127.0.0.1` |
| `default.project.json` | Release builds | No HttpService |

## Tools

| Tool | What it does |
| --- | --- |
| `tools/dev.ps1` | `build`, `backup`, `close`, `open`, and `cycle` (all four). Snapshots every built place into `backups/place/`, which Git ignores |
| `tools/devlink.js` | A small local daemon. A Studio playtest polls it for commands, so a terminal can drive the running game and read results |
| `tools/playtest.js` | A scripted first session that plays with real taps, walking and remotes, and fails loudly when a rule breaks |
| `tools/balance_sim.py` | Offline economy simulator with `tune`, `compare` and `exploits` modes. See [[Balancing]] |
| `tools/studio-mcp.js` | A direct client for Roblox Studio's own MCP server, for when an editor integration cannot pass the arguments a tool needs |
| `tools/blender/` | The animation pipeline: builds the stand-in rig, keys a move, renders review pictures, exports the clip the game plays. Run inside Blender, or headless through `make.py`. See [[Animation Clip Pipeline]] |
| `tools/studio/rig_dump.luau` | Measures the R15 rig in a playtest so the Blender rig matches it |
| `lab.project.json`, `lab/`, `tools/lab/` | The animation lab: a tiny separate place for triggering and replaying any HUSS or move, and the scripts that turn a recording of it into review clips. `tools/dev.ps1 cycle -Lab` builds and opens it. See [[Animation Lab]] |
| `tools/uilab/`, `tools/ui/` | The UI lab's capture scripts (run states, cut stills, pair before and after) and the icon pipeline (serve `assets/ui` to the browser, write `Icons.luau`). See [[UI Lab]], [[UI Design System]] |
| `tools/check_vault.py` | Checks this vault: links and embeds resolve, notes carry their properties, source paths name real files, canvases are sound, every note is linked from somewhere. See [[About This Vault]] |

> [!warning] `dev.ps1 cycle` closes Studio without saving
> It ends every Studio window whose title contains `HussHussHuss.rbxl`, whichever folder that file is in. That is deliberate (the place is a build artifact), but it means a second clone on the same machine should only run `dev.ps1 build`.

## Test commands

The dev link has two halves. Both exist only in Studio.

- **Server commands** live in `DevService`: set energy or power, teleport, force a show-off, list venues and zones, unlock a venue, set upgrades, balls, moves and LOCK IN level, reset the profile, save and reload it, run the in-engine economy simulation.
- **Client commands** live in `DevTools`: place and reset the camera, tap, walk, press buttons by name, open and scroll panels, read HUD state, preview a move (with or without its cinematic, at any speed), freeze a move on a frame, switch clips and reduced motion on and off, measure script cost, pretend another player is performing, switch to the touch layout.

Use these, not the code, to learn the exact command names: the lists change as tests are added.

**The port.** The daemon listens on 38917 and the playtest polls it there. Since 2026-11-30 (`ui-polish-2`) a build can ask for another: `DevService` reads the Workspace attribute `DevLinkPort`, and `tools/devlink.js` uses the environment variable `DEVLINK_PORT` for `serve` and `send`. A second build opened in its own Studio window beside the main one (its own place file name, a project file that sets the attribute) then has a channel of its own, and neither playtest takes the other's commands ([[UI Lab]]). The tracked project files set no port.

For UI work the same two halves are the [[UI Lab]]: progression scenarios and sample announcements on the server, emulated devices, an overlay of Roblox's controls and a component gallery on the client.

For animation work the [[Animation Lab]] has its own commands, and `tools/devlink.js` can also hand a file from the repository to a running session, which is how the lab reloads a move's choreography without a rebuild.

> [!todo] Built on `tutorial-overhaul`, not on `main` (2026-12-01): a dev link per Studio window
> The same lines as on the `ui-polish-2` branch. `DevService.luau` talks to the daemon on its usual port unless the place sets the Workspace attribute `DevLinkPort`, and `tools/devlink.js` listens on the port in the environment variable `DEVLINK_PORT` when it is set. A second build, given its own port through its project file, then runs in its own Studio window beside the main one with a daemon of its own, so a playtest left running is never stopped. Used for the tutorial's builds and tests on 2026-12-01 ([[Playtest Log]]).

## Dependencies

| Dependency | Needed for |
| --- | --- |
| Roblox Studio | Running and testing |
| Rojo, pinned in `rokit.toml` | Building the place |
| Git and Git LFS | The repository; LFS only matters once art files exist under `assets/` |
| Node.js | Optional: the dev link, the playtest bot, the Studio MCP client |
| Python 3 | Optional: the balance simulator and the vault check |
| GitHub CLI | Optional: repository and pull-request work from a terminal |
| Obsidian | Reading and editing this vault |
| Blender | Making or changing an animation. Not needed to build or play: exported clips are in the repository |
| Blender MCP | Optional: lets an assistant drive Blender. Connected on the main development PC |
| ffmpeg | Optional: tiles a Studio recording into a contact sheet |

The Node and Python tools use only built-in modules. There is nothing to install with npm or pip.

## Git workflow

- `main` is the validated branch. Each piece of work gets its own branch, is tested, then merged.
- The repository is private on GitHub. No force pushes and no history rewriting.
- Publishing the game and spending Robux need Andrew's approval every time.

## Using an AI assistant

Roblox Studio ships an MCP server that lets an assistant list Studio windows, start and stop a playtest, read the console and capture the screen. What it can and cannot verify is in [[Visual Verification]]. The repository's `CLAUDE.md` tells a new session where to start.
