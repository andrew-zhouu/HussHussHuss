---
area: animation
status: mixed
updated: 2026-11-29
sources:
  - StarterPlayerScripts/Client/Moves.luau
  - StarterPlayerScripts/Client/ShowOffController.luau
  - StarterPlayerScripts/Client/CharacterFX.luau
  - StarterPlayerScripts/Client/ClipPlayer.luau
  - StarterPlayerScripts/Client/ShowAnim.luau
  - StarterPlayerScripts/Client/VFX.luau
  - ReplicatedStorage/Shared/WorldSpec.luau
  - ReplicatedStorage/Shared/Config.luau
  - tools/blender/make.py
  - tools/blender/huss_review.py
---
# Advanced Show-Offs

The overhaul of SHOW OFF moves 5 to 8: Tornado Handles, Meteor Dunk, Galaxy Dribble and ASCENSION. Andrew's brief of 2026-11-29 ([[Decision Log]]). Work is on the `showoff-advanced` branch, from `main` as merged that day.

> [!todo] Planned: the rules of this pass (Andrew, 2026-11-29)
> - **Nothing is implemented from a vague description.** Every consequential pose, camera decision, aura, timing and transition has a concrete, inspectable reference before it is built: a pose sheet, a timeline, a camera storyboard, an aura and effects storyboard, an audio timing sheet.
> - **Roblox footage decides.** Each iteration is captured in the game, frames are taken at the reference's own timestamps, compared side by side, deviations ranked and corrected. Nothing is called matching without that check.
> - **Assumptions first.** Phase one is inspection, research, tool checks and limited experiments; it ends with assumptions, findings, proposed workflows and questions, and waits for his answer. No move is rebuilt before that.
> - **A pilot move before the other three**, made with the chosen pipeline, with its full reference package.
> - **Each move its own choreography, silhouette, camera and personality**, progressively more spectacular, still basketball and still HUSS. Not four explosions in four colours.
> - **Unchanged:** moves 1 to 4 (unless a shared fault is found and justified), gameplay calculations, performance, multiplayer readability, the camera's return, reduced-effects behaviour. It must work at the party and at OVERTIME.
> - **Who does what:** Fable directs (research, direction, key poses, shots, effects art direction, critique); Opus builds (Blender and Roblox operations, scripting, rendering, frame extraction, regression tests). Short, targeted tests; no long progression runs.
> - **Not merged into `main` without his approval.**

## What the four moves are today

> [!success] Observed, 2026-11-29
> Read from the code and from captures of real show-offs at both venues ([[Playtest Log]]). How a procedural move is built is in [[SHOW OFF Moves]]; the shared camera in [[Show-Off Cinematics]].

- **They are pose functions.** Each is a handful of joint angles as functions of time in `Moves.luau`, with cues that fire effects. The body holds one shape (arms out, a tucked leg, a cross-legged sit, a spread) and is carried up, turned or dropped as a whole. There is no anticipation beyond the Meteor's crouch, no foot contact, and the pose switches in one frame at the impact.
- **The ball is not handled.** In the Tornado and the Galaxy it orbits the mark on its own formula; in ASCENSION it hangs overhead and grows; in the Meteor it stays in the hand.
- **The shared camera does not show them.** Its second shot, which holds the climax and the impact of every procedural move, is behind and above the performer and aimed out at the crowd. At the party the venue's sign and arch fill the frame; at OVERTIME the performer is small at the bottom of a wide shot. Its first shot aims at the performer from the floor, so a move that climbs is seen from underneath, or not at all.
- **The Meteor Dunk is off screen for most of its length:** the camera tips up a light pillar into the sky, then cuts to the sign. The launch, the flight, the dive and the landing are not seen.
- **The impact is a wash.** The shared impact effect covers the frame for the better part of a second in every one of the four, from the cinematic and from a fixed camera alike ([[Known Issues]]).
- **Effects stand between the lens and the performer:** the Galaxy's trails cross him, ASCENSION's column reads as a grey box around him, and the title sits on the head of anyone who rises in the first seconds.
- **The flying heights were never fitted to the club.** The Meteor's top is above OVERTIME's ceiling (`WorldSpec` gives the club's height; `Moves.luau` the flight's).

## What the code allows and forbids

> [!success] Observed, 2026-11-29 (a read-only audit of the code)

- **A clip can carry its own camera; a performed show cannot.** Only the Blender clip format has a per-frame camera with cuts ([[Animation Clip Pipeline]]). `ShowAnim` shows use the shared plan with a different first shot ([[Performed Animation]]).
- **The performer's root part never moves.** Height and travel are offsets on the Root joint in all three systems, so anything fixed to the root part (the fill light) stays on the mark.
- **No slow motion.** A move's time is the server clock, linear, for every client. A hold or a slow passage can be authored inside a clip's fixed length; effects, sounds and waves run in real seconds.
- **The ball's size can only change in a procedural pose.** Clips and shows have no field for it.
- **Clips are not mirrored** and are stretched to the move's length in `Config`; a move's length is balance ([[Balancing]]).
- **Some rules are tied to the move's number,** not to what animates it: the camera's lift for flying moves (`Moves.heightAt`), which impact sound plays, when the crowd roars.
- **The camera is clamped only inside OVERTIME.** At the party nothing keeps a lens out of the scenery, and only crowd figures close to the lens are hidden.
- **Reduce Effects** scales flashes, shakes, knocks and field-of-view punches and thins `VFX.burst` particles; it does not touch a move's motion, its camera, the colour grade, or the large effect parts.

## What the reference tools did here

> [!success] Observed, 2026-11-29
> Each was run, or tried, that day. The measurements are in [[Playtest Log]]; the files are local, in `review/showoff-advanced/tools/`.

- **Blender, run headless, makes the references and the clip from one file.** Pose sheets, per-frame tables and film strips through a move's own cameras come from `tools/blender/huss_review.py` in about a minute. On the Windmill Dunk the shot cameras and the ball's path reached the game where Blender put them. It cannot draw the game's effects.
- **A real avatar is larger in the frame than the stand-in rig.** On the Windmill Dunk it stood well taller in every shot. The cause is not found, so a film strip under-predicts the performer's size until it is.
- **Driving Andrew's open Blender through the add-on is not reliable:** one render request hung it. Headless runs are the path.
- **Claude Design is a review surface, not an animation tool:** a canvas of boards that shows the pictures it is given, text, and timelines driven by numbers, and takes comments. It has no rig and exports nothing to Roblox. The lead cannot see what it renders unless the Browser pane is signed in to claude.ai.
- **Gemini was not reached** (signed out; the add-on's image generator is not in the installed version, and is paid). A manual pack is prepared. Nothing is claimed about it.
- **Studio's text-to-animation generator is not usable here:** it ignored the specifics of both prompts, bakes joints an R15 avatar does not have, and uploads its result to the signed-in account without asking. It is not to be called again without Andrew's say.
- **Studio records at half rate when its window is not in front** ([[Visual Verification]]), and the takes of moves 5 to 8 came out at that rate. Captures that must resolve single frames are taken with Studio in front, and a fast beat is also checked from values the client logs each frame.

## Proposed, waiting for Andrew

> [!tip] Idea (the lead's proposals of 2026-11-29; nothing here is agreed)
> Presented with the evidence on the phase-one page (`review/showoff-advanced/index.html`, local, and published privately for him). His answers decide.

- **Pipeline: Blender is the source of the motion and the camera; Roblox footage is the judge.** The four moves become Blender clips, because they need their own cameras, flight and large travel. Pose sheets, camera film strips and timing tables are rendered from the same Blender file that exports the clip, so a reference and what is built cannot drift apart. A Claude Design canvas is the review surface (boards, an interactive timing view, comments). Gemini is optional, for effect and mood stills, and only if he enables it. Roblox's text-to-animation generator is not part of it.
- **Verification by numbers as well as by eye:** a marker at the move's first frame for alignment, frames at the reference's timestamps side by side, and per-frame figures logged by the client (how much of the frame's height the performer takes, whether anything stands between the lens and him) checked against stated limits. The references are rendered on Andrew's avatar's proportions as well as on the standard rig.
- **Pilot: the Meteor Dunk.** It is the worst of the four today and contains every hard problem: anticipation, a launch, a held shape in the air, a fall, an impact, an aura, a camera that must follow height, and a ceiling indoors.
- **A direction for each move** (one paragraph each on the page): the Tornado stays on the floor and close, built from real handles and a real spin; the Meteor is one vertical gesture that is seen the whole way; the Galaxy is the quiet one, a dribble that stops coming down; ASCENSION is the widest picture in the game, once.

> [!question] Open questions, for Andrew
> - Which move is the pilot.
> - Whether the Meteor's literal height stays, or the height is sold by the camera and the effects (and what happens under OVERTIME's ceiling).
> - Whether a move may differ indoors and outdoors, or one version must fit under OVERTIME's ceiling.
> - Whether any move's length may change.
> - Whether Gemini is enabled for the comparison (a sign-in in the Browser pane, or the Blender add-on's update and paid images), or left out.
> - Whether Studio's window may be brought to the front for captures while he is using the PC, or captures run at the slower rate.
> - Whether these cinematics need a way to skip them. There is none today; this has not been put to him yet.

## Related

- [[SHOW OFF Moves]] · [[Show-Off Cinematics]] · [[Animation Clip Pipeline]] · [[Performed Animation]]
- [[Animation Lab]] · [[Animation References]] · [[Animation Quality Standards]] · [[VFX]] · [[Crowd Choreography]]
- [[Animation Bible]]
