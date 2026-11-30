---
area: animation
status: mixed
updated: 2026-11-30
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
  - tools/blender/huss_replay.py
  - tools/blender/huss_venue.py
  - tools/blender/huss_fx.py
  - tools/studio/avatar_dump.luau
  - assets/blender/animations/meteor_dunk.py
  - assets/blender/rigs/avatar_andrew.json
  - ServerScriptService/Server/ClubBuilder.luau
  - ServerScriptService/Server/WorldBuilder.luau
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
> - **After phase one he chose** the hybrid, reference-first pipeline, the Meteor Dunk as the pilot, a height designed round OVERTIME's real geometry, one choreography with venue-aware cameras and effects allowed, the lengths as they are, and Gemini as optional ([[Decision Log]]).

## What the four moves are today

> [!success] Observed, 2026-11-29
> Read from the code and from captures of real show-offs at both venues ([[Playtest Log]]). How a procedural move is built is in [[SHOW OFF Moves]]; the shared camera in [[Show-Off Cinematics]].

- **They are pose functions.** Each is a handful of joint angles as functions of time in `Moves.luau`, with cues that fire effects. The body holds one shape (arms out, a tucked leg, a cross-legged sit, a spread) and is carried up, turned or dropped as a whole. There is no anticipation beyond the Meteor's crouch, no foot contact, and the pose switches in one frame at the impact.
- **The ball is not handled.** In the Tornado and the Galaxy it orbits the mark on its own formula; in ASCENSION it hangs overhead and grows; in the Meteor it stays in the hand.
- **The shared camera does not show them.** Its second shot, which holds the climax and the impact of every procedural move, is behind and above the performer and aimed out at the crowd. At the party the venue's sign and arch fill the frame; at OVERTIME the performer is small at the bottom of a wide shot. Its first shot aims at the performer from the floor, so a move that climbs is seen from underneath, or not at all.
- **The Meteor Dunk is off screen for most of its length:** the camera tips up a light pillar into the sky, then cuts to the sign. The launch, the flight, the dive and the landing are not seen.
- **The impact is a wash.** The shared impact effect covers the frame for the better part of a second in every one of the four, from the cinematic and from a fixed camera alike ([[Known Issues]]).
- **Effects stand between the lens and the performer:** the Galaxy's trails cross him, ASCENSION's column reads as a grey box around him, and the title sits on the head of anyone who rises in the first seconds.
- **The Meteor's top is above OVERTIME's roof,** and the camera, which the game keeps inside the club, cannot follow it there. The body itself passes through: over the stage the roof is open (see The space above the stages).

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
- **A Blender frame predicts the game's frame.** The gap phase one reported between the stand-in and a real avatar was a measurement artefact: skeleton points had been measured on one side and accessories read by eye on the other. Measured properly, on the Windmill Dunk frozen at ten clip times, the game's body, ball and camera match a rebuild from the clip's data to a thousandth of a stud, and Andrew's body is the stand-in's size in the frame. `tools/blender/huss_replay.py` draws that rebuild for the stand-in or for an avatar measured with `tools/studio/avatar_dump.luau` ([[Visual Verification]]).
- **Studio's device emulator draws the 3D picture about 5% larger than the emulated screen,** so framing judged there reads large.
- **Driving Andrew's open Blender through the add-on is not reliable:** one render request hung it. Headless runs are the path.
- **Claude Design is a review surface, not an animation tool:** a canvas of boards that shows the pictures it is given, text, and timelines driven by numbers, and takes comments. It has no rig and exports nothing to Roblox. The lead cannot see what it renders unless the Browser pane is signed in to claude.ai. It carries the Meteor Dunk's reference boards.
- **Gemini was not reached** (signed out; the add-on's image generator is not in the installed version, and is paid). A manual pack is prepared. Nothing is claimed about it.
- **Studio's text-to-animation generator is not usable here:** it ignored the specifics of both prompts, bakes joints an R15 avatar does not have, and uploads its result to the signed-in account without asking. It is not to be called again without Andrew's say.
- **Studio records at half rate when its window is not in front** ([[Visual Verification]]), and the takes of moves 5 to 8 came out at that rate. Captures that must resolve single frames are taken with Studio in front, and a fast beat is also checked from values the client logs each frame.

## The space above the stages

> [!success] Observed, 2026-11-29
> Measured in the running game against every visible part, and read from the builders. The numbers are in [[Playtest Log]].

- **OVERTIME's ceiling is open over the stage.** `ClubBuilder` leaves a square opening centred on the stage (`hole` in `buildShell`), fills its corners and rings it with neon segments: the oculus. Nothing but one truss comes near the vertical line through the mark, and the truss passes in front of it, below the ceiling. Phase one took the ceiling for a limit on the Meteor Dunk's height; it is not. What stops at the ceiling is the camera (`WorldSpec.clampCamera`).
- **The party** has open sky over the stage. A string of bulbs crosses in front of the mark and the gate stands behind it; both are clear of the vertical line.
- **The moon is nearly overhead at both venues** (`Lighting.ClockTime` and `GeographicLatitude` in `WorldBuilder`; its size is `Sky.MoonAngularSize`). The two stages face different ways, so in a performer's own space the moon is a few degrees off vertical in a different direction at each.
- **So three circles are on one vertical line at both venues:** the stage's ring, a ring at ceiling height (real at OVERTIME, absent at the party) and the moon.
- **Each stage has a light shaft over it** (`StageBeam`). A camera looking up the line looks through it.
- **Searchlights and the club's moving lights sweep the sky** over both stages and can cross a performer in the air.

## The Meteor Dunk pilot

> [!tip] Idea (the lead's proposal of 2026-11-29, with Andrew for review)
> Blocked in Blender and rendered as references. **Nothing in the game is changed, no clip is exported, and it has not been played in Roblox.** The references are local in `review/showoff-advanced/meteor/` (the page `index.html`, frames, full-speed videos, and `gemini-pack/`, paint-over prompts for Gemini that have not been run) and published privately to him as a page and as a Claude Design canvas.

**The idea.** The move travels the line of three circles: he points at the sky, launches up through the ring, hangs in front of the moon, sets the ball alight, and comes back down the same line with the burning ball leading, through the ring, into the stage. Then he puts the fire out with a HUSS and points back at where he came from. Where the Windmill Dunk is a circle, this is a straight line.

**What exists (Blender only).**
- `assets/blender/animations/meteor_dunk.py`: the blocking. Ten named poses, the ball's path, four shots and the clip's events. Its length is move 6's length in `Config`; its `impact` and three HUSS events keep the shared pacing. The flight is computed from Roblox's own gravity, with only the top held.
- `tools/blender/huss_venue.py`: schematic sets of both venues (stage, floor, crowd, OVERTIME's ceiling with the oculus and its ring and trusses, the party's gate and bulbs, the moon), so a reference frame shows what is behind him.
- `tools/blender/huss_fx.py`: stand-ins for the effects in nine states (ember, gather, launch, ring up, ignite, meteor, ring down, impact, aftermath), and `covering()`, which casts rays from each frame's camera to his body and reports what any effect covers.

**The design in brief** (the page has every frame and reason):
- **Body:** a held point at the sky; a deep load; a launch as one straight line with the ball leading; a spread pose at the top, seen from below; a head-first dive with the ball on one vertical line; the legs folding under in the last third of a second; a three-point landing held for three frames, the head arriving late; then three HUSS beats: a pound on the hot floor, a breath that puts the fire out, and the point at the sky again.
- **Camera:** four shots. The first is unbroken from the call to the top of the flight: it starts in front of him and, while he loads, glides to the one place on the stage floor from which the top of the flight sits beside the moon. That place differs by venue, so the game has to work out the glide for each. Then the fall from high on his right (side-on as he tips, above him as he falls away), the hit low and close on the ball side, and a profile for the breath that ends behind him with the crowd.
- **Fire:** one family, on the ball, each state with a job. The fire's head is kept small and its mass is behind his feet, and the fall is filmed from the side, because the ray check showed that a large head of fire, seen along his line of fall, hides his own head. The target on the stage is a pool of the fire's own light, not a mark. The impact is one point, one ring and one crater; the shared impact that washes the frame is not used.
- **Sound:** every cue is one the game already has, tied to the clip's events.

**What the build would add to the game** (none of it written): the clip behind a switch that leaves today's move the default; its events' effects and sounds; gliding the first shot to each venue's moon line; fading the stage's light shaft and the moving lights for the flight; a flare on OVERTIME's ring and a ring for the party; trails for the tail; and a way for the lab to play a clip through its own camera.

> [!question] Open questions, for Andrew (the decisions on the page)
> - Whether he goes out through OVERTIME's roof (the proposed top) or stays under the ceiling.
> - Whether the party gets a ring of fire in the sky to stand in for the oculus.
> - Head-first with a fold, or feet-first with the ball hammered down.
> - Whether the three HUSS beats are the pound, the breath that puts the fire out and the point, or plain power poses.
> - Whether the small impact is right.
> - Whether the two moments where he is deliberately small or absent are acceptable.
> - Whether the moon may belong to this move as well as the Windmill Dunk.
> - Whether the venue-aware pieces of code may be added.
> - Whether these cinematics need a way to skip them. There is none today; this has still not been put to him.

## Agreed, and proposed for the other three moves

> [!todo] Planned (agreed by Andrew on 2026-11-29, [[Decision Log]])
> - **Pipeline:** Blender is the source of the motion and the camera, and of the reference frames, all from one file per move. Roblox footage is the judge: the build is compared with the references at the same timestamps and recorded at full speed. A Claude Design canvas is the review surface. Gemini is optional. Roblox's text-to-animation generator is not part of it.
> - **Pilot:** the Meteor Dunk (above). The other three moves wait until it convinces him.

> [!tip] Idea (the lead's, not yet discussed)
> A direction for each of the other three, one paragraph each on the phase-one page (`review/showoff-advanced/index.html`): the Tornado stays on the floor and close, built from real handles and a real spin; the Galaxy is the quiet one, a dribble that stops coming down; ASCENSION is the widest picture in the game, once.

## Related

- [[SHOW OFF Moves]] · [[Show-Off Cinematics]] · [[Animation Clip Pipeline]] · [[Performed Animation]]
- [[Animation Lab]] · [[Animation References]] · [[Animation Quality Standards]] · [[VFX]] · [[Crowd Choreography]]
- [[Animation Bible]]
