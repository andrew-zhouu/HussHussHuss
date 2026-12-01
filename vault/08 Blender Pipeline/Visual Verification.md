---
area: pipeline
status: mixed
updated: 2026-11-30
sources:
  - StarterPlayerScripts/Client/DevTools.luau
  - ServerScriptService/Server/DevService.luau
  - tools/devlink.js
  - tools/studio-mcp.js
  - tools/blender/huss_review.py
  - tools/blender/huss_replay.py
  - tools/studio/avatar_dump.luau
  - tools/studio/sight_probe.luau
  - tools/lab/sight.py
  - tools/blender/huss_venue.py
  - lab/client/Lab.luau
  - ReplicatedStorage/Shared/DevFlags.luau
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

## Checking what the camera can see

> [!todo] Built on `showoff-advanced`, not on `main` (2026-11-30)
> Written for the advanced show-offs ([[Advanced Show-Offs]]). The offline check and the live probe were compared on the Windmill Dunk and agreed ([[Verification Status]]); the evidence is in the git-ignored `review/showoff-advanced/venues/SIGHT_REPORT.md`.

A schematic set in Blender is not the venue. These tools test a camera against the venue as the running game builds it.

**The venue dumps.** [tools/studio/sight_probe.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/studio/sight_probe.luau) (`dumpVenue`), pasted into the client of a running playtest, writes every part near a stage (server-built, client scenery and the crowd where it stood) with its shape, size, place, colour and whether it is solid, a light or an effect. The dumps are pulled through the dev link and kept as working files in `review/showoff-advanced/venues/` (`party.json`, `overtime.json`, with a `README.md` on their format), which Git ignores. `huss_venue.real(venue)` builds a Blender set from a dump, so reference frames show the real room.

**The offline check.** [tools/lab/sight.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/lab/sight.py) replays a clip on a measured rig as the game plays it (or takes hand-written camera keys, or a live recording) and tests every frame against a dump: which of the head, torso, hands, feet and ball are hidden and by which part, whether each is inside the band the letterbox leaves at several screen shapes, the performer's height in the frame, and whether the lens is inside or brushing a part. It runs in plain Python, so a camera can be tried at every character size without Studio.

**The live probe.** The same probe records the same test from the game's real camera and character during a show-off, without changing anything in the game, and hands the recording out through the dev link. `sight.py --compare` sets a live recording against the offline replay point by point. This is how the offline check earns trust: where the two agree, the offline numbers can stand in for a playtest.

> [!warning] What it cannot tell
> It tests named points on the body, not the whole silhouette, and the effects are not in the dump (the live probe ignores them too). Whether an effect covers the performer is checked in Blender with `huss_fx.covering`, on stand-ins. Moving parts (the crowd, lights) are in a dump where they were at that moment.

## Recording a rebuilt move against the old one

> [!todo] Built on `showoff-advanced`, not on `main` (2026-11-30)

A rebuilt move is recorded next to the move as it was, from the same cameras. For the Meteor Dunk the new move is the default and the old one is its rollback (`DevFlags.meteorDunkLegacy`); while it was a pilot the switch worked the other way round. Andrew asked that old and new stay comparable until each replacement is approved ([[Decision Log]]).

- **The switch:** `meteor old` and `meteor new` on the dev link (client), or Shift+F8 in a Studio playtest (F8 steps through the three pilots), in the game and in the [[Animation Lab]]. `meteor` alone says which version plays and which venues the clip has a camera for.
- **Camera-only mode:** `meteor camera on` plays the Meteor Dunk with every effect in the game off for the move (its own, the shared impact, the crowd's confetti, the CO2 jets, the ball's trail; the sounds stay), so particles cannot hide a camera problem in a recording.
- **In the lab:** `venue party` or `venue overtime` picks which of the clip's cameras and which venue's limits apply; `cam clip` looks through the clip's own camera; `cam ground` and `cam flight` are two fixed cameras for a move that flies, one at the stage's edge and one side-on holding the whole flight.
- **Before and after:** with the new move switched out, slowed previews of the old moves are compared frame by frame with recordings made before the change, to show that nothing else moved.
- **Frame by frame:** `freeze` holds a show-off on a frame, `pose` and the probe give the body and the real camera, and the same frame rebuilt by `huss_replay` from the clip is set against them.
- **Studio in front.** Bring Studio's window to the front before a take: an unfocused window records at about half the rate (see above).

## Recording what was checked

Every check goes in [[Playtest Log]] with the date, the build, what was looked at and how. "Looked right in a capture" and "state reported the right value" are different kinds of evidence; say which.

## Related

- [[Evaluation Criteria]]
- [[Verification Status]]
- [[Baseline Screenshots]]
