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
  - StarterPlayerScripts/Client/MeteorFX.luau
  - ReplicatedStorage/Shared/WorldSpec.luau
  - ReplicatedStorage/Shared/DevFlags.luau
  - ReplicatedStorage/Shared/Config.luau
  - tools/blender/make.py
  - tools/blender/huss_review.py
  - tools/blender/huss_replay.py
  - tools/blender/huss_venue.py
  - tools/blender/huss_fx.py
  - tools/studio/avatar_dump.luau
  - tools/studio/sight_probe.luau
  - tools/lab/sight.py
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
- **Why the shared camera shows the sign (measured 2026-11-30, [[Playtest Log]]).** The second shot of `cameraFor` stands behind the performer, and all of its offsets are multiplied by the character's scale. The character grows with rebirths (`Formulas.characterScale`). The party's gate stands behind the stage (`WorldSpec.Party.gateZ`), and `WorldSpec.clampCamera` knows only OVERTIME's room. So the further a player has progressed, the further behind the gate that camera sits; on a late-game profile it is level with the sign and looks through it. A new character's camera stops inside the gate's beam. All four moves are affected, each from a different size up.
- **Their heights scale with the character too** (`Moves.heightAt` is given the scale). Phase one's flight height for the Meteor Dunk was the value for a character of scale one; on the late-game profile it is half as high again.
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

## The visibility standard

> [!todo] Planned (Andrew's acceptance criteria of 2026-11-30, written as rules a script can test; [[Decision Log]])
> For every advanced move, on every frame, at the party and at OVERTIME:
> - **In the picture:** head, torso and ball inside the frame and inside the band the letterbox leaves, at phone and desktop shapes, with room for hair above the head.
> - **Nothing in the way:** no solid part between the lens and the head, torso, hands, feet or ball. Zero frames.
> - **Never small, never absent:** the body keeps a floor share of the frame's height (the lead's number, in `review/showoff-advanced/meteor/DESIGN_V4.md`), and no frame is without the performer.
> - **No picture of the venue:** the party's sign is in no frame, and no frame is mostly venue geometry.
> - **Effects do not cover him,** and never his head.
> - **A cut lands on a held pose or an accent** and hides nothing.
> - **The camera is never inside a part** or brushing one.
> - **At every character size** the game allows (`Formulas.characterScale`), not only the stand-in's.
>
> Where a camera cannot meet it, the conflict and the least disruptive change to the venue go to Andrew; the sign is not hidden to make a shot work.

How it is tested: both venues' real geometry is dumped from the running game (`review/showoff-advanced/venues/`), `tools/lab/sight.py` runs the rules on a clip's data or on a camera idea offline, and `tools/studio/sight_probe.luau` runs them live from the game's real camera and character. The two were compared on the Windmill Dunk ([[Playtest Log]], 2026-11-30).

## The Meteor Dunk pilot

> [!todo] Planned (Andrew approved the direction with changes on 2026-11-30, [[Decision Log]]). Built on `showoff-advanced` behind a flag that is off; not on `main`; waiting for his review of the Roblox footage.
> The rebuilt move plays only while `DevFlags.meteorDunkPilot` is on, and only in Studio (F8 in a playtest, or `meteor on` on the dev link). Off, move 6 is the procedural move it always was, on its old code path.

**The idea** (unchanged). The move travels the line of three circles: he points at the sky, launches up through the ring, hangs in front of the moon, sets the ball alight, and comes back down the same line with the burning ball leading, through the ring, into the stage. Then he pounds the burning ball, puts the fire out with a HUSS, and points back at where he came from.

**What Andrew changed on 2026-11-30.** The performer must be visible and large on every frame (see The visibility standard): the two moments where the first proposal let him be small or absent are gone. The impact is heavy, not small, and runs away from him. The fold into the landing must not snap.

**The design now** (direction: `review/showoff-advanced/meteor/DESIGN_V4.md`; the page has every frame):
- **Camera:** two shots and one cut, in place of four and three. The lens is solved per frame from a target for his size. The camera has a track per venue. At the party it leads him from above, so the party is the backdrop, slides under him for the eagle in front of the moon, cuts on the frame the wings start to fold, and then falls with him and lands with him. At OVERTIME it stays under the roof, so the roof's opening and the gold ring frame him. At the party no camera of the move looks toward the gate.
- **Body:** the fold into the landing is spread and finished early (hips, a tuck, open, the landing pose one frame above the floor); the hit is deeper and held; standing out of the crater is the wind-up of the pound.
- **Fire:** the nine states stay. The impact is rebuilt in layers that run away from the lens (flash, shockwave, a crown of fire that is tall on the far side and low toward the lens, crater, cracks, plates, debris). The ring's two passes each get an accent in body, camera, fire and sound.
- **Size of the character:** the flight keeps the clip's own height at every character size, so the ring and OVERTIME's roof are met on the same frames by everyone, while the camera's distance scales with the character.

**What exists in Blender:** `assets/blender/animations/meteor_dunk.py` (body, ball, two shots per venue, events), `tools/blender/huss_venue.py` (schematic sets, and sets built from the real venues' dumps), `tools/blender/huss_fx.py` (effect stand-ins and the ray check of what they cover).

**What exists in the game, on the branch:** the generated clip `Clips/MeteorDunk.luau`; `MeteorFX.luau` (the move's effects and sound, from the game's existing vocabulary); the pilot's entry in `Moves.luau`; a camera track per venue with aim points in the exporter and `ClipPlayer`; the kept flight altitude (`ClipPlayer:keepAltitude`); limits for these clips' cameras in `WorldSpec` (the room at OVERTIME, a keep-out round the party's gate, a floor), with a moved lens turned back onto him and tightened; the venue's stage lights fading for the flight (`WorldFX.showLights`); the camera of these clips reading the clip time the body was posed at, so the two cannot drift apart at full speed; a camera-only mode (`DevFlags.meteorCameraOnly`); lab commands for the clip's own camera and fixed cameras.

> [!warning] Unverified
> - How it reads in motion, and every sound: the lead reads frames and cannot hear the game. That judgement is Andrew's, from the recordings and the playtest.
> - How the effects look in the engine has been judged from stills only.
> - Devices: aspect ratios are checked by projection from the real camera; nothing ran on a phone.
> - Character sizes: run live at two (a new character and the late-game profile); the cap and other body shapes offline only.
> - The flag is per player: in a shared playtest others see the old move for a performer who has it on.

> [!question] Open questions, for Andrew
> - Whether the pilot convinces him, from the Roblox footage. The other three moves wait for that.
> - Whether to make the two-line change that clears the gate for the three moves still on the shared camera ([[Known Issues]], [[Playtest Log]] 2026-11-30). It changes how those production moves look.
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
