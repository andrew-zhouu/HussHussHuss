---
area: animation
status: mixed
updated: 2026-12-01
sources:
  - StarterPlayerScripts/Client/Moves.luau
  - StarterPlayerScripts/Client/ShowOffController.luau
  - StarterPlayerScripts/Client/CharacterFX.luau
  - StarterPlayerScripts/Client/ClipPlayer.luau
  - StarterPlayerScripts/Client/ShowAnim.luau
  - StarterPlayerScripts/Client/VFX.luau
  - StarterPlayerScripts/Client/MeteorFX.luau
  - StarterPlayerScripts/Client/TornadoFX.luau
  - StarterPlayerScripts/Client/GalaxyFX.luau
  - StarterPlayerScripts/Client/AscensionFX.luau
  - StarterPlayerScripts/Client/SolarFX.luau
  - StarterPlayerScripts/Client/GloryFX.luau
  - StarterPlayerScripts/Client/GloryWings.luau
  - StarterPlayerScripts/Client/ShowDim.luau
  - assets/blender/animations/tornado_handles.py
  - assets/blender/animations/galaxy_dribble.py
  - assets/blender/animations/ascension.py
  - assets/blender/animations/galaxy_solar.py
  - assets/blender/animations/ascension_glory.py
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
  - assets/blender/animations/proto_turn.py
  - assets/blender/animations/proto_ball.py
  - tools/blender/huss_anim.py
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
> This is the moves as they were before 2026-11-30. Since then, on the branch, move 6 is the rebuilt Meteor Dunk (see The Meteor Dunk) and the shared camera carries a stopgap that keeps it out of the party's gate (see The shared camera's stopgap); the other three moves are otherwise as described.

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
- **The ball's size can only change in a procedural pose.** Clips and shows have no field for it. (Since 2026-11-30, on the branch, a clip can carry a size track: see The foundations.)
- **Clips are not mirrored** and are stretched to the move's length in `Config`; a move's length is balance ([[Balancing]]).
- **Some rules are tied to the move's number,** not to what animates it: the camera's lift for flying moves (`Moves.heightAt`), which impact sound plays, when the crowd roars.
- **The camera is clamped only inside OVERTIME.** At the party nothing keeps a lens out of the scenery, and only crowd figures close to the lens are hidden. (Since 2026-11-30, on the branch, a show-off camera at the party is also kept on the stage's side of the gate: see The shared camera's stopgap.)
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

## The Meteor Dunk

> [!success] Implemented on the `showoff-advanced` branch, 2026-11-30, and approved by Andrew; not on `main`
> He played the pilot himself (F8) and approved it as the production move: *"It's a huge improvement over the original, and I'm approving it as the new production version."* ([[Decision Log]]). Move 6 now plays the `MeteorDunk` clip, with its camera per venue and `MeteorFX`'s effects and sound, in every game and through ordinary play, with nothing to switch on. The Studio-only pilot switch is gone. A focused regression check in the running playtest passed ([[Playtest Log]]).
>
> **The rollback:** `DevFlags.meteorDunkLegacy` in [DevFlags.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/DevFlags.luau), off by default. On, move 6 is the previous procedural move. It is honoured in every game, so setting it in the file rolls production back. In a Studio playtest Shift+F8 (F8 now steps through the three pilots) or the dev link (`client meteor old|new`) flips it for the session, and the [[Animation Lab]] has the same command and key. `DevFlags.meteorCameraOnly` (the move without its own effects, for camera recordings) is kept, Studio only.

**The idea** (unchanged). The move travels the line of three circles: he points at the sky, launches up through the ring, hangs in front of the moon, sets the ball alight, and comes back down the same line with the burning ball leading, through the ring, into the stage. Then he pounds the burning ball, puts the fire out with a HUSS, and points back at where he came from.

**What Andrew changed on 2026-11-30.** The performer must be visible and large on every frame (see The visibility standard): the two moments where the first proposal let him be small or absent are gone. The impact is heavy, not small, and runs away from him. The fold into the landing must not snap.

**The design now** (direction: `review/showoff-advanced/meteor/DESIGN_V4.md`; the page has every frame):
- **Camera:** two shots and one cut, in place of four and three. The lens is solved per frame from a target for his size. The camera has a track per venue. At the party it leads him from above, so the party is the backdrop, slides under him for the eagle in front of the moon, cuts on the frame the wings start to fold, and then falls with him and lands with him. At OVERTIME it stays under the roof, so the roof's opening and the gold ring frame him. At the party no camera of the move looks toward the gate.
- **Body:** the fold into the landing is spread and finished early (hips, a tuck, open, the landing pose one frame above the floor); the hit is deeper and held; standing out of the crater is the wind-up of the pound.
- **Fire:** the nine states stay. The impact is rebuilt in layers that run away from the lens (flash, shockwave, a crown of fire that is tall on the far side and low toward the lens, crater, cracks, plates, debris). The ring's two passes each get an accent in body, camera, fire and sound.
- **Size of the character:** the flight keeps the clip's own height at every character size, so the ring and OVERTIME's roof are met on the same frames by everyone, while the camera's distance scales with the character.

**What exists in Blender:** `assets/blender/animations/meteor_dunk.py` (body, ball, two shots per venue, events), `tools/blender/huss_venue.py` (schematic sets, and sets built from the real venues' dumps), `tools/blender/huss_fx.py` (effect stand-ins and the ray check of what they cover).

**What exists in the game, on the branch:** the generated clip `Clips/MeteorDunk.luau`; `MeteorFX.luau` (the move's effects and sound, from the game's existing vocabulary); move 6's entry in `Moves.luau`, which names its rollback switch (`legacy`: `Moves.clipOf` plays the clip unless that switch is on); a camera track per venue with aim points in the exporter and `ClipPlayer`; the kept flight altitude (`ClipPlayer:keepAltitude`); limits for these clips' cameras in `WorldSpec` (the room at OVERTIME, a keep-out round the party's gate, a floor), with a moved lens turned back onto him and tightened; the venue's stage lights fading for the flight (`WorldFX.showLights`); the camera of these clips reading the clip time the body was posed at, so the two cannot drift apart at full speed; a camera-only mode (`DevFlags.meteorCameraOnly`); lab commands for the clip's own camera and fixed cameras.

**Fixed while promoting it (2026-11-30, [[Playtest Log]]):**
- **A move's clock outlived a performer who left.** `ctx.progress` in `CharacterFX.playMove` never ended if the performer left the game, reset or respawned in mid-move, so `MeteorFX`'s parts and the dimmed stage lights could be left behind. It now ends when the move ends, is replaced, or the performer's rig is gone.
- **Flat boards in the dive.** The fire's tail and the shoulder streaks read as a flat board beside him for a few frames when the lens looked straight along them. They stop drawing while seen end-on.

**For other players** (from the code): `MeteorFX` runs on every client that sees the performer; whatever has a side facing the lens reads that client's own camera; camera knocks and grading stay with the performer or nearby viewers; every client fades the stage's lights for the flight and brings them back.

**The review page and the canvas** were brought up to date on 2026-11-30: every board shows the move as built (the first proposal's pose, fire and timeline boards were replaced by captures of the game and the clip's own timeline).

> [!warning] Unverified
> - **Two real players in one server.** Not run: a multi-client test could not be started from the agent's tools. What other players see was checked only by reading the code, a spectator-style preview from the player's own camera, the mid-move respawn and back-to-back show-offs.
> - **Sound:** not heard by the lead. Andrew has played it; the lead reads frames and cannot hear the game.
> - **Devices:** aspect ratios are checked by projection from the real camera; nothing ran on a phone.
> - **Character sizes:** run live at two (a new character and the late-game profile); the cap and other body shapes offline only.
> - **The rollback in a live server:** flipped and played in a Studio playtest only.

## The shared camera's stopgap

> [!success] Implemented on the `showoff-advanced` branch, 2026-11-30, as a temporary safety fix; not on `main`
> Andrew allowed it as a stopgap, *"not the deliverable"* ([[Decision Log]]). Each move's own camera replaces it.

The procedural moves (1, 2 and 3 after their front view, and 5, 7 and 8) share `cameraFor` in [ShowOffController.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/ShowOffController.luau). Two changes, the ones measured and proposed earlier the same day:

1. **A rule for the party in `WorldSpec.clampCamera`** ([WorldSpec.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/WorldSpec.luau)): a show-off camera stays on the stage's side of the gate, short of it by `WorldSpec.Party.gateKeepClear`.
2. **The second shot aims nearer the stage** (its aim point in `cameraFor`). The value was chosen by an offline sweep of candidates: the first one tried cleared the gate but put the ball or the body out of the picture on a few frames for big characters; the one in the code has none out of the picture at any of the sizes checked, adds no hidden frame and keeps the gate out of the shot, at the cost of making him slightly smaller in that shot.

`limitClipCamera` calls `clampCamera`, so the party rule also bounds the cameras of clips (the Windmill Dunk's and the Meteor Dunk's). It moves no frame of either: computed from the clips' own data (not probed live), the Meteor Dunk's party camera stays short of the limit at every character size up to the cap and beyond, and the Windmill Dunk's stays far short of it ([[Playtest Log]]). The Meteor Dunk's OVERTIME track is not affected: the rule is the party's.

**What it fixes** (offline at five character sizes up to the cap, and live on the late-game profile; [[Playtest Log]]): the gate is out of the second shot at every size, and the performer is no longer hidden in it.

**What it does not fix:** he is still small in the second shot, seen from behind and above; the first shot still has the gate's pillars and beam behind him (not in front of him); the shared impact effect still washes the frame (in move 8 it whites out the frame round the impact); in move 5 he sits behind the impact's translucent dome near the bottom of the picture for a moment; ASCENSION's column still stands round him; nothing changes at OVERTIME; the moves themselves are unchanged. Move 8 at the cap size has one hidden frame, in its first shot, as before ([[Known Issues]]).

## Andrew's direction for the other three (2026-11-30)

> [!todo] Planned (Andrew, 2026-11-30, [[Decision Log]])
> - **Tornado Handles, Galaxy Dribble and ASCENSION are to be upgraded, each in its own way.** *"The moves should not all become variations of Meteor Dunk."* Each gets distinctive choreography and signature poses, anticipation and momentum, its own camera path, better basketball interactions, stronger effects and auras, a satisfying impact and recovery, synced audio, and a clear escalation in spectacle up the tiers. His starting points are *"not prescribed choreography"*.
> - **A camera per move.** *"Don't return to one shared camera path for all advanced moves."* No sign obstruction in any advanced move, at both venues, at every avatar size up to the cap, at phone, desktop and other aspect ratios, every transition validated.
> - **The motion first.** *"The best animation should remain visually compelling with the effects temporarily disabled."* The Meteor Dunk is *"our baseline, not our ceiling"*: no move is forced to have an enormous explosion or vertical flight.
> - **Reference-first, as for the Meteor Dunk:** for each move a concept and rationale, references with specific takeaways, a beat sheet, rendered key poses at their timestamps, interpolation and timing, a camera storyboard with framing measurements, the ball's trajectory, the effects frame by frame, audio and impact sync, a full-speed animatic, and Roblox captures at matching timestamps. At least two meaningfully different directions where appropriate, compared, one recommended, put to him before a major replacement.
> - **Testing:** the lab for iteration; per move full-speed recordings with low and full effects, both venues, normal and late-game sizes, before and after, camera checks and reference-to-Roblox comparisons. The old and new versions stay comparable until each replacement is approved. Rewards, unlocks and balance unchanged unless he approves a change. No unnecessary uploads; not Studio's animation generator.
> - **Git:** on `showoff-advanced`, each move implemented and tested on its own; `main` untouched until he approves the next merge.

## The directions for the other three

> [!todo] Planned: approved by Andrew on 2026-11-30 ([[Decision Log]], "The three directions are approved; cinematics become skippable; one move at a time, the Tornado first")
> He approved the three recommended directions (*The Eye*, *First Light*, *The Mirror Ball*) after the concept round, with notes for each move, the order Tornado, Galaxy, ASCENSION, one move at a time, and the mechanics the game lacked prototyped first (see The foundations). Since then the three exist as pilots behind switches (see Production: the three pilots). The direction document and the references (43 pages read, three more on lifting round stones added afterwards, with what could not be verified) are local: `review/showoff-advanced/directions/DIRECTIONS.md` and `research/REFERENCES.md`. The text below is the directions as they were put to him; his notes on each are in the Decision Log entry.

**The four as a set.** The escalation is in how much of the world answers him (the stage, the sky, space, the whole party), not in how high he goes. No two moves share a climax camera or a signature silhouette; no frame is blank; the body carries each move with the effects off.

**What the first concept frames showed (an observation, 2026-11-30, from the lead's renders in the real party venue).** At the party, a camera on the crowd's side looking back at the performer has the gate's pillars and the street outside the party as its backdrop, and a pillar can stand right behind him. So a view of his front is taken either from high up looking down, with the stage as the backdrop, or from the back of the stage with him turned to face it, with the party as the backdrop. The party's string of bulbs also crosses a high camera in front of the stage. The three directions below were changed for this.

**Tornado Handles.** Recommended, *The Eye*: he builds the storm from a body-circle dribble (ankles, knees, waist, head, faster and faster, each circle leaving a ring of wind, so a funnel stacks up round him), is dragged into a spin, stamps to a stop and stands still in the eye with the ball spinning on a finger. The pound is a wide, low straddle with the arm driven to the floor, and it collapses the storm outward along the floor. After it he rises turning and is left facing the back of the stage: the three swipes that keep the ball spinning for the three HUSS beats, and the weather-presenter pose, are played to a low camera at the back of the stage, with the party behind him as the map; one heel spin back to the crowd ends the move. Camera: one unbroken move, round the back of him and then high down the funnel (the pound from a high angle, not from straight above: a crouch seen from above is a block), then a slow spiral down to that low camera. Alternative, *The Twister*: he is the storm, a chain of spin moves on a shrinking spiral.

**Galaxy Dribble.** Recommended, *First Light*: the whole move is played to the back of the stage. On the first beat he turns from the crowd to the lens and turns the lights down with one hand. Every bounce leaves a star where the ball hit; he lopes between bounces like an astronaut on the Moon; the ball stops in mid-air and he goes round it into a one-arm freeze; he comes off it and draws the ball back over his head with both hands as everything falls into it in the dark; one two-handed bounce unrolls a flat spiral of stars; three ordinary bounces leave three stars in a row; he turns back to the crowd in the last frames. Camera: far behind the stage, to one side of the gate, on a long lens, looking at the dimmed party, whose lights read as stars behind him; the ball at the centre of the frame, with a slow roll as he swings up that is level again for the freeze; then low across the floor. Alternative, *The Orrery*: planets circling a figure on the ground, nearer to today's move.

**ASCENSION.** Recommended, *The Mirror Ball*: he lifts the ball the way a strongman lifts a round stone (grip, into his lap, heaved onto a shoulder, pressed overhead), not a barbell's clean and jerk, which held a big ball in front of him and hid him from the lens; it grows at each stage of the lift. At the lockout it becomes the party's mirror ball, lit by the stage's own light shaft as a pin spot while the venue's other lights go out; it carries him up, he swings round on one arm to face the lens and climbs over the top of the ball toward it, then calls the lights with his hands, jumps, and ball and rider drop into the stage as every light comes back; he rides three bounces for the three HUSS beats and catches the ball without looking. Camera: the lift from high in front of him, arcing onto the centre line for the one symmetric frame of the lockout; the one cut is on the held lockout, not when he stands on top; after it the rise is filmed from the back of the stage, low, and the camera rises with him to the picture of him on top with the whole party beyond. Alternative, *The Conductor*: he stays on the stage and lifts the crowd.

**What the references corrected in the first draft:** the Moon gait is a lope, not a two-footed hop; a finger spin is kept alive by strokes down the ball's side, not slaps; a mirror ball gives no light of its own and turns slowly. For the stone lift, three pages on lifting round stones were added to the research file.

**What the concept round found (2026-11-30; stills only, [[Playtest Log]]).** Thirty-five key poses (ten, twelve and thirteen) were posed on the stand-in and rendered through a camera each, with nothing between them, in sets built from the real venues. They are on the directions review page and on a canvas with a board per move.
- **Sight lines hold on every key frame,** at both venues, for a new character and at the cap: head, torso and ball in the picture, nothing between the lens and him, the party's sign in no frame, and his body never under a third of the frame's height. A pillar of the gate still shows at the edge of some frames on the widest screens.
- **Tornado Handles:** the ankles are a block from any side, and the knees and the waist have nearly the same outline. The key cameras for the dribble all ended on the back half of the stage, low: as drawn it is an arc that swings, not a full circle.
- **Galaxy Dribble** is the hardest to make read: the poke, the swing up, the freeze and the wind-up are the smallest and least clear stills. The freeze reads only from one angle and only without a camera roll (rolled, a handstand reads as a fall). From a low camera the spiral on the floor flattens into rows of points: the camera has to rise for the galaxy to be seen whole.
- **ASCENSION:** the stand-in's arms cannot wrap the ball on his shoulder; from the only camera the gate allows, the landings hide his fists; the frames on top of the ball share one outline. Behind the stage, at the cap, the camera ends a fraction of a stud short of the gate's keep-out. The rise is the same height at every character size, as the Meteor Dunk's flight is, which makes it a smaller ascent for a big character: whether it should grow is open.

**What the game could not do when they were proposed:** a turn of the whole body inside a clip, a ball that changes size inside a clip, and a performer standing on the ball. These three are now built (see The foundations). Still missing, below.

**Assumptions stated to him:** lengths, rewards, costs and unlock order unchanged; the dark passages are local for other players; the moves keep their colours; no uploads.

**His answers (2026-11-30, [[Decision Log]]):** the three recommended directions; ASCENSION keeps its grand-and-funny tone; the order Tornado, Galaxy, ASCENSION, each finished and checked in Roblox before the next; and players can skip their own cinematics (built: see [[Show-Off Cinematics]]).

> [!question] Open questions (for production)
> - (Answered 2026-11-30, the lead's call: ASCENSION's rise scales with the character; [[Decision Log]].)
> - Whether the Tornado's camera can close into a full orbit.

## The foundations: a body turn, a ball's size, standing on the ball

> [!success] Implemented on the `showoff-advanced` branch, 2026-11-30; not on `main`; used since by the three pilots (Studio only)
> Asked for by Andrew before any detailed choreography ([[Decision Log]]). Built and measured in the [[Animation Lab]] with prototype clips that only the lab loads; an independent code review read it. Nothing of it was judged at full speed by a person ([[Playtest Log]], [[Verification Status]]). How an author uses each is in [[Animation Clip Pipeline]].

- **A turn of the whole body inside a clip.** The root part still never moves; the turn is carried by the hips joint, and the feet, hands and IK poles are placed in root space turned with it (`huss_anim.Facing`). The exporter needed no change. Measured on `proto_turn.py`, which turns through a quarter, a half and a fast spin.
- **An engine fault found on the way, and guarded.** A joint rotation that is exactly, or within a hair of, a half turn can be dropped by the engine (seen on `AnimationConstraint` joints): a body facing the back flipped to the front for single drawn frames. `CharacterFX` now writes a clip's joints through `setTransform`, which reads such a joint back and, if it did not take the rotation, turns the target back a fraction of a degree about the half turn's own axis. Any other rotation is written exactly as before.
- **A ball that changes size inside a clip** (`ball.size`, keyed by `Take.ball_size`). The game eases it in and out with the clip's own blend, and the clip's size wins over a procedural move's leftover ball scale.
- **A performer on the ball** (`ball.under`, keyed by `Take.ball_under`). While it is on, the game puts the ball's top under his real soles, so a rider stands on it on any avatar; the ball never goes below the floor. A performer hanging from the ball needs no new field: a held ball with a grip keyed every frame does it.
- Clips without the new tracks export byte for byte as before: the Windmill Dunk and the Meteor Dunk were re-exported and did not change.

> [!todo] Planned: what was missing then
> - Dimming the whole venue: since built as `ShowDim` (see Production: the three pilots).
> - The mirror ball's beams and a small star: since built inside `AscensionFX` and `GalaxyFX`.
> - An altitude rule for a ridden ball: `clip:keepAltitude` breaks a ridden ball that lands on the floor. ASCENSION avoids it by scaling everything with the character; no such rule is built ([[Animation Clip Pipeline]], Limits).
> - For *The Conductor* (not chosen), lifting crowd figures.

## Production: the three pilots

> [!success] Implemented on `showoff-advanced` as pilots, 2026-11-30; not on `main`, and none is the production move
> Built in parallel, one workstream each ([[Decision Log]], "Ship the animations"). Each move is a clip with a camera per venue plus an effects module, behind a switch in [DevFlags.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/DevFlags.luau) that is off by default and read only in Studio: `tornadoPilot` (move 5), `galaxyPilot` (move 7), `ascensionPilot` (move 8). With a switch off the move is exactly the old procedural one. In a Studio playtest F8 steps through them (all off, Tornado, Galaxy, ASCENSION, all off); the dev link has `tornado|galaxy|ascension on|off|status` and `<name> camera on|off` (the move with none of its own effects). The wiring is `pilot()` and `Moves.PILOTS` in [Moves.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Moves.luau). All three wait for Andrew to play them. What was measured is in [[Playtest Log]]. Since 2026-12-01 `galaxyPilot` and `ascensionPilot` play SOLAR and GLORY; the Galaxy and ASCENSION described here also need `galaxyFirstLight` or `ascensionMirrorBall` on (see The second round).

**Tornado Handles, *The Eye*** ([tornado_handles.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/blender/animations/tornado_handles.py), [TornadoFX.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/TornadoFX.luau)).
- **As built:** a wind check, the ball pounded into the floor, one lap of the ball at the ankles, the knees and the waist and two overhead that drag him into a spin; he stamps to a stop and stands dead still in the eye, the ball spinning on a fingertip. Then a wind-up, the pound in a sumo squat, a turning rise, the catch on the finger, three strokes for the HUSS beats with his back to the crowd, the weather presenter, one spin back to the stance. One unbroken camera take per venue.
- **Effects and sound:** a ribbon behind the ball; seven rings of wind laid by the laps that breathe out into a funnel; dust bands on the floor; confetti drawn in; the venue a little darker (`ShowDim`). In the eye nothing new is born. On the pound the rings fall and run out along the floor as fronts, with straight streaks of dust. Each client hides the parts of a ring that cross him from its own camera. The game's own sounds, with a looped whoosh as a wind bed that follows the ball's speed.
- **Where it differs from the approved direction** (the lead's calls, [[Decision Log]], "The three directions are approved"): one lap per level instead of up to two; the eye held still and seen from the opening camera's position, not from high above; the impact two frames later; the wind check with the left hand and a bent elbow; the pound as a sumo squat with the ball rebounding free; one closed clockwise orbit that stops when he stops; a mirrored ending that follows from the left hand. Why: Andrew's notes on stillness, readable ball handling and the overhead camera.
- **Known faults:** the wind bed is one looped whoosh and sounds thin (a licensed wind loop is the lead's call); the game ran at about 43 frames a second with the effects in one Studio measurement; a small step in his facing at the hand-over at both ends (the HUSS stance sits a few degrees off the clip's).

**Galaxy Dribble, *First Light*** ([galaxy_dribble.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/blender/animations/galaxy_dribble.py), [GalaxyFX.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/GalaxyFX.luau)).
- **As built:** he turns to the lens and presses the lights down; three loping bounces, each leaving a star; the ball stops dead in the air; his pat misses it, he looks up, jumps, hangs from it and swings round it one and a half turns like a gymnast on a bar into a handstand on top; he tips off with it and throws it down two-handed. That is FIRST LIGHT: two arms of star points unroll flat across the stage round a warm core, with a faint scatter past the rim, while he floats and sinks in a moon landing. Three pounds leave three stars in a row; a bow and the turn back.
- **Effects and sound:** the venue darkens a step per bounce and stays dark through FIRST LIGHT; a warm light on the still ball; the three stars circle the ball and wind into it; a slight violet grade. A rising note per bounce, silence at the stop, a deep note and a shimmer on FIRST LIGHT.
- **Where it differs:** three stars, the miss, the hang and the giant swing into a handstand instead of the poke and the one-arm freeze (the lead's call, [[Decision Log]], "Ship the animations": it reads at any angle). Filmed from the gate's side of the stage, so the gate is behind the lens. After the impact the camera rises behind and above him, because from a low eye the spiral flattens into rows.
- **Known faults:** from the low eye the moon landing reads as him lying in the air; in the swing shot he is under the aimed share of the picture and the background crowd stretches at the edges (a wide lens); the hands miss their targets by a tenth to a quarter of a stud on the belt's low pushes and the palm look; the stars' orbit and births were not judged frame by frame; at OVERTIME a club column shows at the edge on one low frame.

**ASCENSION, *The Mirror Ball*** ([ascension.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/blender/animations/ascension.py), [AscensionFX.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/AscensionFX.luau)).
- **As built:** a strongman's stone lift (set down, into the lap, onto the right shoulder, pressed overhead), the ball growing at each stage. At the lockout it is a mirror ball under a pin spot while the venue goes dark, with thin beams turning with it. It rises with him hanging from one hand; he runs up the turning ball, crouches on top, calls the beams up, jumps, and ball and rider drop into the stage. Three bounces, three landings (a wide squat, a low surfer's lunge in profile, sitting with arms crossed); the ball shrinks, he slides off and catches it on his palm without looking. One cut, on the held lockout.
- **Effects and sound:** on the drop every light comes back at once, the beams double, rings of light run out through the crowd, the crowd's wave starts from the contact point and the game's impact fires the cannons and jets; a ring and a swell of light on each landing; the beams fold back into the ball as it shrinks. Each client drops any beam that points at its lens or passes close to the line from its lens to his chest. The game's own sounds.
- **Where it differs:** everything scales with the character, the rise included (the held ball follows his real hand, the ridden ball his real soles), because a fixed height breaks a ridden ball that lands (the lead's call, [[Decision Log]], "Ship the animations"); he runs up the turning ball to get on top; three different landings, for Andrew's note on weak landings; the mirror ball is the game's own ball turned silver metal, with a tile grid and glinting facets built from parts.
- **Known faults:** on the shoulder the right arm passes into the ball's edge, and the press sweeps the ball across his head for two or three frames; the second apex is seen from behind mid-turn; on Andrew's avatar the surfer's soles sit a hair above the ball and the seat of the sit floats a little; the shins dip into the ball on the deepest squats on top; OVERTIME's "NO HUSSING INDOORS" sign is not in the venue dump, so it was not checked.

**Shared pieces** (on the branch, used by the pilots):
- **[ShowDim.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/ShowDim.luau)** dims a venue for the performer's own client only: the venue's show lights, the ambient light and the camera's exposure, so neon and lit windows go dark too. It lets go by itself when the move ends, is skipped or he dies; Reduce Effects halves it. His key light is raised by `ShowDim.boost()`, and a move's own lights multiply their brightness by it to keep their level. The party's neon dance floor stays fairly bright.
- **Clip blends per move:** an entry may set `clipBlendIn` and `clipBlendOut` (`CharacterFX`). The three pilots end on a two-frame blend and hold the exact stance on their last frames, because the joints blend the short way round: a clip must face the stance's way before its end blend.
- **A clip started while the HUSS stance is on screen** blends in from the pose drawn at that moment (`CharacterFX.playMove`), which removed the jump on its first frame after quick HUSS taps.
- **In a letterboxed cinematic the INSPIRED counter sits in the top bar,** out of the picture (`Hud.placeCinematicText`). A skip's glide home keeps a distance from his body that grows with his size ([[Show-Off Cinematics]]).

> [!warning] Unverified
> - **Nobody has judged any of the three at full speed in person.** The lead read 30 fps Studio recordings and frame sheets.
> - **The sound has not been heard** (Studio recordings here are silent).
> - **Two players in one server** were not tested; what others see is from the code.
> - **Devices:** screen shapes by projection only; frame rate measured only in Studio.

## The second round: SOLAR and GLORY

> [!success] Implemented on `showoff-advanced` as pilots, 2026-12-01; not on `main`, and neither is the production move
> The directions Andrew approved on 2026-11-30 ([[Decision Log]], "Galaxy Dribble becomes SOLAR; ASCENSION turns heavenly, winged and golden; the Tornado stays a pilot"), built in two workstreams and merged (SOLAR in 3b0c9ae and 8db1f58, GLORY in d420314). The same switches as before, off by default and read only in Studio, F8 stepping through them: with `galaxyPilot` on, move 7 is SOLAR; with `ascensionPilot` on, move 8 is GLORY. `DevFlags.galaxyFirstLight` (`galaxy firstlight on|off`) and `DevFlags.ascensionMirrorBall` (`ascension mirrorball on|off`) bring back *First Light* and *The Mirror Ball* (above). With a pilot switch off the move is the old procedural one. The wiring is in [Moves.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Moves.luau). An independent code review read the effects modules before the merges; its findings were fixed in 3a559ff (SOLAR) and 9dcf938 (GLORY). Both wait for Andrew to play them.

**Galaxy Dribble, *SOLAR*** ([galaxy_solar.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/blender/animations/galaxy_solar.py), [SolarFX.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/SolarFX.luau)).
- **As built:** three low dribbles each leave a small orb at knee height; he rises weightless and the ball becomes a sun between his hands, then hovers above him. Two arm sweeps and a nod send the orbs into orbit, each becoming its planet (ice, a ringed giant, an ocean world with a moon); the orbits widen, sized and tilted per venue, and pass over his head. The planets line up and the nearest covers the sun: the eclipse is drawn for each client's own camera. He snaps his fingers (the impact): the disc slides off, a diamond ring, the light comes back. The camera holds on the eclipse through the snap; the sun's fall to the stage is the first HUSS, and on each beat a planet dives into the sun, which cools back into his ball.
- **The dark is the performer's own:** `ShowDim` below its full level, a colour grade of the move's own that follows it, the venue's bulbs, balloons and LEDs faded for his picture only, and a fill on him that does not depend on the engine's lights (a light toward the lens and a `Highlight`). A client far from the performer draws none of the move's pictures.
- **Where it differs from the brief:** the brief asked for `ShowDim` at full and a tint of at most 8%; at a low graphics quality the full dark turns him black, so the dark is shallower, the grade deeper and the fill added (the lead's call, 2026-12-01). The HUSS beats come a few frames later than the brief's, so the camera can hold the diamond ring before the sun falls. On the way down the planets chase the falling sun in tight orbits round it and dive in one per bounce.
- **Known faults** (the builder's notes): at the lowest graphics quality the sun reads whiter than gold (a gold orb at the highest), and at the highest the corona is a little grey far out; the planets are small in the wide shot once the orbits have grown, and the ringed giant is not always in it; OVERTIME's laser beams are not faded with the dark (only parts are); the re-entry was judged from stills chosen by eye, not from logged frames.

**ASCENSION, *GLORY*** ([ascension_glory.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/blender/animations/ascension_glory.py), [GloryFX.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/GloryFX.luau), [GloryWings.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/GloryWings.luau)).
- **As built:** the stone lift of *The Mirror Ball*; at the lockout the ball turns gold and wings grow from its sides and unfurl: the wings belong to the ball. Its wingbeats lift him in surges, hanging by one hand; he lets go and floats in a column of light. At the apex the winged disc stands above his head for the lens, thin uneven gold rays behind it. He takes it overhead and swoops down under its wings, braked by one hard beat; the landing is the impact (a gold ring out through the crowd, feathers). Three strongman poses on the HUSS beats, a stroke before each and a flex of the wings on the third; the wings fold and the ball drops into his palm.
- **The wings** (`GloryWings`): three joints and three feather groups a wing, a quick closed downstroke and a slower parted upstroke from the clip's beats, the joints and feathers lagging; the span is limited by the room round the ball (the party's strings, bulbs and gate; OVERTIME's walls, columns, truss and jets). Wings, feathers and motes are hidden where they cross him for the drawing client's lens; the column and rays are drawn behind him. The venue dims only slightly, for the performer.
- **Where it differs from the brief:** the disc stands above his head, not exactly behind it (the brief's sight rule allowed it behind his head, never over it): behind his head only a rim of gold showed and the picture was a man with angel's wings and a halo ([[Decision Log]], 2026-12-01). The optional second pair of light, from the seraphim, was tried and removed: it read as two yellow cones over the disc. The apex was raised after the first takes to about nine studs under his feet, so the rise reads as an ascension. The venue dims less than the brief asked.
- **Known faults:** at the lowest graphics quality the gold ball reads as a flat bright disc and the rays and the column are faint against the sky; the column is a camera-facing band; at the party at character sizes of about 1.5 the wings' span drops to about a quarter for a moment while he hangs (a bulb of the front string at their height; full span at every beat at every size tested); flipping `ascensionMirrorBall` in the middle of a run re-routes the rest of the clip's events (development only).

**The wing's references** (linked, not copied): the [winged sun disc](https://en.wikipedia.org/wiki/Winged_sun) for the silhouette at full spread; a [bird's wing](https://en.wikipedia.org/wiki/Bird_wing) and its [flight feathers](https://en.wikipedia.org/wiki/Flight_feather) for three joints and three feather groups that fold like a fan; a large bird's [take-off](https://en.wikipedia.org/wiki/Bird_flight) for the quick closed downstroke, the slower parted upstroke and the lag of the tips; the [Winged Victory of Samothrace](https://en.wikipedia.org/wiki/Winged_Victory_of_Samothrace) for wings swept up and back behind the body; the [seraphim](https://en.wikipedia.org/wiki/Seraph) of Byzantine mosaics for the second pair of light (removed); Bernini's Gloria over the [Chair of Saint Peter](https://en.wikipedia.org/wiki/Chair_of_Saint_Peter) for a crown of thin uneven rays; [crepuscular rays](https://en.wikipedia.org/wiki/Crepuscular_rays) for a shaft of light that shows against darker air.

> [!warning] Unverified
> - **Nobody has judged either at full speed in person.** The lead read 30 fps Studio recordings, nearly all at the lowest graphics quality ([[Animation Lab]]).
> - **The sound has not been heard.**
> - **Two players in one server** were not tested; what others see is from the code.
> - **Nothing ran on a real device.**
> - **The review fixes** (SOLAR 3a559ff and 5df3a53, GLORY 9dcf938 to fda8ee8) were run in Studio by the builders and again in the integration check of the merged build ([[Playtest Log]], 2026-12-01), but the recordings sent to Andrew are from before them, and no Level21 take exists of the final build.

**Tornado Handles** stays a pilot until Andrew has judged it at full speed with its sound.

## Agreed for the whole pass

> [!todo] Planned (agreed by Andrew on 2026-11-29 and confirmed on 2026-11-30, [[Decision Log]])
> - **Pipeline:** Blender is the source of the motion and the camera, and of the reference frames, all from one file per move. Roblox footage is the judge: the build is compared with the references at the same timestamps and recorded at full speed. A Claude Design canvas is the review surface. Gemini is optional (*"don't block production on its availability"*). Roblox's text-to-animation generator is not part of it.
> - **The pilot:** the Meteor Dunk, now approved (above).
> - **The order** (2026-11-30): Tornado Handles, Galaxy Dribble, ASCENSION, one at a time, each verified in Roblox before the next.

## Related

- [[SHOW OFF Moves]] · [[Show-Off Cinematics]] · [[Animation Clip Pipeline]] · [[Performed Animation]]
- [[Animation Lab]] · [[Animation References]] · [[Animation Quality Standards]] · [[VFX]] · [[Crowd Choreography]]
- [[Animation Bible]]
