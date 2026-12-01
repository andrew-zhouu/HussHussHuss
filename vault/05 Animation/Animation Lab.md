---
area: animation
status: implemented
updated: 2026-12-01
sources:
  - lab.project.json
  - lab/LabServer.server.luau
  - lab/client/Lab.luau
  - lab/client/Clips
  - lab/client/LabMain.local.luau
  - tools/lab/take.sh
  - tools/lab/cut.py
  - tools/lab/sheet.py
  - tools/lab/pair.py
  - tools/lab/look.sh
  - tools/dev.ps1
  - tools/devlink.js
---
# Animation Lab

A separate, tiny place for looking at character animation and nothing else. Andrew asked for it on 2026-11-23: a way to trigger any HUSS or move at once and replay it, without grinding, buying or completing the loop.

## What it is

`lab.project.json` builds `HussLab.rbxl`: a bare stage, even light, a plain backdrop, the player's own avatar on a mark, and the dev link. It loads the game's real client animation modules, so what plays in the lab is what plays in the game. There is no town, no economy and no progression in it.

```
powershell -ExecutionPolicy Bypass -File tools\dev.ps1 cycle -Lab
```

Then press Play in Studio. The same warning applies as for the game: `cycle` closes the lab's Studio window without saving.

## By hand

F or click taps a HUSS, the number keys play a move, R replays, C changes camera, X switches the effects off and on, H hides the panel. The panel has the same as buttons.

## By script

`node tools/devlink.js send client <command>` drives it. The commands are listed at the top of `lab/client/Lab.luau`: taps at a rhythm, a move at any speed, fixed cameras by name or by position, effects off, slow motion, a pose held at a moment, a walk, a HUSS straight into a move. Two server commands change the avatar (`avatar default`, `avatar mine`, a user id) and its proportions.

> [!todo] Built on `showoff-advanced`, not on `main` (2026-11-30): prototype clips
> - `proto <name> [slow] [keep]` plays a prototype clip from `lab/client/Clips/` (where `make.py` writes a move that sets `CLIP_DIR`; nothing in the game loads that folder). It is played as move 4's clip for that one call and put back at once, so it runs through the game's own clip code. `keep` turns on `ClipPlayer:keepAltitude` for it. The prototypes are ProtoTurn, ProtoBall, ProtoBallEnds and ProtoFlip ([[Animation Clip Pipeline]]).
> - `probe <key>` records the next prototype on every drawn frame (body parts, ball, feet), read after the ball is placed, so it is the picture that is drawn; `probe get <key>` returns the recording as JSON.
> - Server `grow <k>`: `Model:ScaleTo`, the way the game grows a character with rebirths.
> - After `avatar default` or `avatar mine`, respawn before measuring: the avatar is replaced without a respawn, `CharacterFX` keeps the old joints until its rig is rebuilt (a new character or a scale change), and `ScaleTo` can leave the hip height unscaled. A run in that state showed the head off by up to 59 degrees.

`node tools/devlink.js send server reload <name>` reads a data file from disk and hands it to the running session: the HUSS's numbers (`huss`) or a move's choreography (`show1`, `show2`, `show3`). A change to a number is on screen a second later. Code changes need a rebuild.

## Looking at motion

An assistant cannot watch a video, so the lab's review tools turn a recording into things that can be read, and into clips Andrew can watch.

1. Start a Studio recording. Studio stops a recording at thirty seconds.
2. `tools/lab/take.sh` runs a list of takes: camera, caption, action. The lab flashes a white square when each action starts.
3. `tools/lab/cut.py` cuts the recording on those flashes into one clip per take, at full speed.
4. `tools/lab/sheet.py` lays a take's frames out as one picture, each stamped with its time, for reading poses and spacing. `tools/lab/look.sh` does 3 and 4 on the newest recording.
5. `tools/lab/pair.py` puts two clips side by side with labels: before and after.

Studio's play quality on the development PC is Level01, the lowest (found on 2026-12-01; it was already so): every recording made so far, of every move (one take each of SOLAR and GLORY apart), has no bloom and few lights. Check anything that glows at both Level01 and Level21, and put the setting back after a Level21 take ([[Known Issues]]).

> [!warning] What frames cannot tell
> Poses, spacing, contacts and holds can be read from frames. Whether it *feels* good at speed cannot. That judgement is Andrew's, from the clips.

## Review clips

Clips for Andrew go in `review/` at the top of the repository, which Git ignores, with a `README.md` saying what each is. They are made with the effects off and a fixed camera; in-game previews with camera and effects are separate files.

## Related

- [[Performed Animation]] · [[HUSS Animation]] · [[SHOW OFF Moves]]
- [[Visual Verification]] · [[Build and Tooling]]
- [[Animation Bible]]
