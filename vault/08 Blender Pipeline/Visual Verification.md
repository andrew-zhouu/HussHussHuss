---
area: pipeline
status: mixed
updated: 2026-11-23
sources:
  - StarterPlayerScripts/Client/DevTools.luau
  - ServerScriptService/Server/DevService.luau
  - tools/devlink.js
  - tools/studio-mcp.js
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
- **More than one player.**

## What that means for animation work

> [!todo] Planned
> Stills are enough to check a pose, a silhouette, framing and layout. They are not enough to approve an animation.

> [!tip] Ideas to evaluate (not agreed)
> - A sequence of stills at fixed fractions of a move, laid side by side, as a contact sheet.
> - A slow-motion preview so stills can be taken at chosen moments (the `preview` command already has a slow option).
> - Short screen recordings made by a person, kept outside Git or in a `_local` folder if large.
> - Andrew's eyes as the final check for anything about motion or sound.

> [!question] Open questions
> - Can Blender MCP render stills or sequences for review before an asset ever reaches Roblox?
> - What is the smallest set of avatars and devices an animation must be seen on before it replaces the old one? A draft is in [[Animation Quality Standards]].

## Recording what was checked

Every check goes in [[Playtest Log]] with the date, the build, what was looked at and how. "Looked right in a capture" and "state reported the right value" are different kinds of evidence; say which.

## Related

- [[Evaluation Criteria]]
- [[Verification Status]]
- [[Baseline Screenshots]]
