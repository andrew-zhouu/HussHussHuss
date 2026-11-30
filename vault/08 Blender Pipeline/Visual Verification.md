---
area: pipeline
status: mixed
updated: 2026-11-29
sources:
  - StarterPlayerScripts/Client/DevTools.luau
  - ServerScriptService/Server/DevService.luau
  - tools/devlink.js
  - tools/studio-mcp.js
  - tools/blender/huss_review.py
  - tools/blender/huss_replay.py
  - tools/studio/avatar_dump.luau
---
# Visual Verification

How we check that something looks right, and what those checks can and cannot prove. For a visual overhaul this matters as much as the build itself.

## What we can do today

> [!success] Implemented and used throughout development

**Run the real game.** Build with `tools/dev.ps1`, start a playtest in Studio, and drive it from a terminal through the dev link. See [[Build and Tooling]].

**Put the game in any state.** Server commands set energy, power, upgrades, balls, moves and LOCK IN level, teleport the player, unlock venues and start a venue lock-in, so any screen can be reached in seconds.

**Aim the camera.** Client commands place the camera at a point looking at a point, or relative to the character, and reset it.

**Trigger what we want to see.** Preview any move with or without the cinematic, pretend another player is performing to see the spectator view, switch to the touch layout, open and scroll panels.

**Capture it.** Roblox Studio's MCP server takes a screenshot of the running game. Captures worth keeping go into `Attachments/Screenshots/` and are listed in [[Baseline Screenshots]].

**Read state instead of pixels.** The `state` and `zones` commands report what the HUD and the server believe, for things a picture cannot show.

## What a capture cannot show

> [!warning] Known blind spots
> Each of these has already caused a wrong first impression at least once.

- **Roblox's own interface** (player list, chat, mobile controls) is not in a capture. Overlap with it cannot be checked this way.
- **Always-on-top markers** are not in a capture either. The objective marker looked missing until it was checked by state and by temporarily turning that setting off.
- **Motion.** A capture is one still. Timing, easing and rhythm cannot be judged from stills.
- **Sound.** Nothing audio has been verified by ear.
- **Frame rate.** Studio limits an unfocused window to 15 frames a second, so smoothness and real performance cannot be read from an automated playtest. Script cost can be measured with the `perf` command.
- **A real device.** Nothing has been seen on a phone.
- **Size in Studio's device emulator.** The 3D picture is drawn about 5% larger than the emulated screen, and a little higher, because Studio renders it for the whole viewport panel. Measured on 2026-11-29 ([[Playtest Log]]).
- **More than one player.**

## Checking an animation

> [!success] Implemented on 2026-11-23

Stills cannot show motion, so motion is laid out as stills.

**In Blender**, before anything is exported ([tools/blender/huss_review.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/blender/huss_review.py)):

- A **contact sheet**: one tile per frame, the camera following the body. Each pose is judged for its line, its silhouette and what it says.
- A **strobe**: every pose in one picture from a camera that does not move. The line a hand or the ball draws through the poses shows the arc; the gaps between poses show the speed. Spread left to right, a jump becomes a graph of itself.
- A **film**: the move through its own cameras, with the game's letterbox drawn over it. This is the only one of the three that shows what the player will actually be shown.
- **Numbers**: a move's `check()` reports a held ball below the floor, a planted foot that drifts, anything under the ground, and any frame where something fast stalls for no reason. Speeds, frame by frame, found three faults in the Windmill Dunk that no picture had shown.
- **A rebuild of the game's frame** ([tools/blender/huss_replay.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/blender/huss_replay.py)): from a clip's data, on the stand-in or on an avatar measured with [tools/studio/avatar_dump.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/studio/avatar_dump.luau), with the camera, the field of view and the letterbox the game will use. It gives each frame's numbers (where the body's box, the head, the feet and the ball fall in the picture) and a render with accessories drawn as boxes. Checked against the game on the Windmill Dunk on 2026-11-29 ([[Playtest Log]]).
- **Measure the body's outline, not points on the skeleton, and count accessories separately.** Getting both wrong once produced a gap between Blender and the game that was not there.

**In the game**, on a real avatar:

- `freeze <seconds>` holds a playing move at a moment so a capture can be taken from any camera.
- `pose` prints where every body part and the ball are, in the same coordinates Blender uses, so the game can be compared with Blender by number.
- `clips off` plays the old procedural version of the same move, for a before and after.
- Studio's **video capture**, driven by an assistant, records the playtest; `ffmpeg` tiles the frames into a contact sheet. This is how a whole move is seen in the engine.
- **Three viewpoints.** The cinematic (a real show-off, or `preview <move> true`); a spectator's camera in the crowd (`cam` then `preview <move>`); and a camera on the stage looking out at the crowd. A move that looks right in its own cinematic can leave a spectator's picture or hide the crowd's reaction.

> [!warning] Two ways to record nothing
> Both produce a recording with the HUD drawn over a flat dark background, and both happened on 2026-11-23.
> - **The 3D view is not the active tab.** If a script is open in front of the viewport, Studio draws no 3D. Check that the window title is the place's name alone.
> - **The viewport is showing the server.** Studio's state must say the focused data model is the client.
>
> One click on a source link in the Output window does both: it opens the script, in the server's view. On the development PC an auto-clicker was running and the pointer happened to rest on such a link, so every `print` from the dev service was followed by Studio opening that script. Parking the pointer on the window's title strip ended it. To recover: close the script tabs, stop the playtest and start it again.

> [!warning] What this still cannot do
> - A recording is fifteen to thirty frames a second depending on whether Studio has focus. It shows what happens and when. It does not show smoothness.
> - An assistant sees frames, not motion. Timing can be measured and poses judged, but whether the move *feels* good is a person's call. Andrew's eyes are the final check.
> - Sound is still not checked by ear.

> [!question] Open question
> What is the smallest set of avatars and devices an animation must be seen on before it replaces the old one? A draft is in [[Animation Quality Standards]]. So far a clip has been seen on two body shapes on one PC, and the finished Windmill Dunk on one.

## Recording what was checked

Every check goes in [[Playtest Log]] with the date, the build, what was looked at and how. "Looked right in a capture" and "state reported the right value" are different kinds of evidence; say which.

## Related

- [[Evaluation Criteria]]
- [[Verification Status]]
- [[Baseline Screenshots]]
