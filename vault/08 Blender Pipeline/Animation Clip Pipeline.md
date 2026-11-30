---
area: pipeline
status: implemented
updated: 2026-11-30
sources:
  - tools/blender/make.py
  - tools/blender/huss_rig.py
  - tools/blender/huss_anim.py
  - tools/blender/huss_export.py
  - tools/blender/huss_review.py
  - tools/blender/huss_scene.py
  - tools/blender/huss_replay.py
  - tools/blender/huss_venue.py
  - tools/blender/huss_fx.py
  - assets/blender/animations/windmill_dunk.py
  - assets/blender/animations/meteor_dunk.py
  - tools/lab/sight.py
  - tools/studio/sight_probe.luau
  - StarterPlayerScripts/Client/ClipPlayer.luau
  - StarterPlayerScripts/Client/Moves.luau
  - StarterPlayerScripts/Client/CharacterFX.luau
  - StarterPlayerScripts/Client/ShowOffController.luau
  - StarterPlayerScripts/Client/DevTools.luau
  - ReplicatedStorage/Shared/WorldSpec.luau
  - ReplicatedStorage/Shared/DevFlags.luau
---
# Animation Clip Pipeline

How a character animation gets from Blender into the running game, step by step. Follow it to make a new move or change an existing one.

> [!success] Implemented
> Proven end to end on 2026-11-23: a pose in Blender and the same pose on a real avatar in Studio agreed to a fraction of a thousandth of a stud. The first move through it is the Windmill Dunk, which went round the whole loop below about fifteen times before it was left alone. Why it works is in [[Rigging and Animation Export]]; the evidence is in [[Playtest Log]].

## The idea

A move is animated in Blender on a stand-in R15 character, then **baked into data**: the pose of every joint on every frame, written out as a Luau module. The game plays that data itself. No animation is uploaded to Roblox, so nothing depends on an account, a permission or an asset id, and the whole move rebuilds from this repository.

```
choreography (.py)  ->  Blender scene (.blend)  ->  clip (.json, .luau, .fbx)  ->  the game
     written              keys, IK, curves            one pose per frame            ClipPlayer
```

## What you need

- **Blender** (5.3 was used). Nothing else: the tools are plain Python that ships with it.
- **Roblox Studio** and the dev tools in [[Build and Tooling]].
- Optional: **ffmpeg**, to turn a Studio recording into a contact sheet.
- An assistant can drive Blender through **Blender MCP**, which runs Python in the open Blender and returns pictures. It was connected and used on 2026-11-23. Everything it did can also be done from Blender's Scripting tab or the command line.

## 1. The rig

Run once, or after Roblox changes its default character:

1. In a Studio playtest, run [tools/studio/rig_dump.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/studio/rig_dump.luau) on the server. It prints the rig as JSON.
2. Save that as a file in `assets/blender/rigs/`. `huss_rig.build()` makes the Blender rig from it.

## 2. The choreography

A move is one Python file in `assets/blender/animations/`, for example [windmill_dunk.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/blender/animations/windmill_dunk.py). It offers `build()`, `check()`, `NAME` and `LAST` (the last frame), and sets keys through the helpers in [huss_anim.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/blender/huss_anim.py):

- joint angles the way Roblox means them (`take.fk(frame, "shoulder.R", x, y, z)`),
- the pelvis (`take.hips`), the soles of the feet and the wrists in floor coordinates (`take.foot`, `take.hand`),
- a limb's switch between IK and FK without a jump (`take.ik`, `take.match_fk`, `take.match_ik`),
- the ball: riding in a hand or on its own path (`take.ball_hold`, `take.ball_at`),
- named moments on the timeline (`take.event`), which the game receives as events,
- the camera: `take.shot(name, frame)` starts a shot with a cut on that frame, and `take.cam(name, frame, eye, aim, fov)` keys where the lens is, what it looks at and its field of view. A shot made with `take.shot(name, frame, track=False)` has no tracking constraint: `cam(..., up=, roll=)` keys the camera's rotation itself, which stays steady where a tracked camera would flip (looking almost straight up or down). Either way the shot's `Aim_<shot>` empty holds what it looks at.

Feet are IK while planted and FK in the air. The ball hand is IK whenever the ball must be somewhere exact.

### Fast things are written, not posed

Three passages of the Windmill Dunk are keyed on **every frame from a formula** instead of as a few poses: the pelvis during the jump (a parabola), the ball arm during the smash (one arc around the shoulder, which is itself moving), and the ball's bounce (another parabola). Each was first keyed as poses and each was wrong in a way no still picture showed: a spline between pose keys eases, so a fall held one speed and then lunged, a hand stopped in mid-swing where a limb changed from FK to IK, and a ball slowed down in the air to be caught. If something is ballistic, or has to speed up all the way into a hit, compute it.

When a limb goes from FK to IK or back, key everything it depends on first. A match made before the pelvis was keyed matched to a body that was not there yet.

### A camera for each venue

> [!todo] Built on `showoff-advanced`, not on `main`
> Used so far only by the Meteor Dunk ([[Advanced Show-Offs]]), move 6 on the branch since Andrew approved it on 2026-11-30. Run in Studio at both venues.

A move whose `cameras(take, venue)` takes a `venue` argument gets a camera made for each of the game's venues (`huss_export.VENUES`, or the move's own `VENUES`), so each room gets shots made for its own geometry (at the party, the gate behind the stage; at OVERTIME, the roof). [meteor_dunk.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/blender/animations/meteor_dunk.py) is the example: two shots, `A` and `B`, for each venue. `build()` leaves the scene with the first venue's shots; the exporter rebuilds the shots once per venue and samples each (`huss_export.venue_cameras`). Each track also records its aim point on every frame, so the game can turn a lens that a venue's limit moved back onto what it was looking at. A move whose `cameras()` takes no venue is exported exactly as before.

### A flight that keeps its height

> [!todo] Built on `showoff-advanced`, not on `main`
> Used only by the Meteor Dunk.

A clip's travel is scaled to the avatar. A move designed against the venue's own heights (through a ring, under a roof) can opt out for its climb: `clip:keepAltitude("takeoff")` in [Moves.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Moves.luau) keeps the height climbed above the root's height on that event the clip's own, and `ClipPlayer:drop` lowers the body, a ball on its own path, the camera's eye and its aim by the difference on each frame. The camera's distance still scales with the character. `huss_replay.keep_altitude` and `drop` do the same offline.

> [!warning] The script is the source for this move
> `build()` writes every key from scratch. Editing the `.blend` by hand works and exports fine, but the next `build()` overwrites it. Change the script, or stop running `build()` for that move and say so in its file.

## 3. Look at it before exporting

[huss_review.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/blender/huss_review.py) makes the pictures an animation is judged by:

- `sheet(frames, eye)`: one tile per frame with the camera following the body. Is each pose good?
- `strobe(frames, eye, spread)`: every pose in one picture. Are the arcs clean and is the spacing right? `spread` lays the poses out left to right, which turns a jump into a graph of itself.
- `film(frames)`: one tile per frame through the move's own cameras, cuts included, with the game's letterbox drawn in. Is the thing that matters in the picture?
- `trail(bone, start, end)` and `trails(names, start, end)`: positions and speeds as numbers.
- `stalls(rows)`: frames where something fast all but stops and then carries on the same way. That is what a hitch looks like in numbers.
- `huss_replay.framing(clip, rig, frames)` and `huss_replay.film(...)`: the frame as the game will show it, on the stand-in or on a measured avatar ([[Visual Verification]]). For a clip with a camera per venue, `huss_replay.load_clip(source, venue=)` picks the venue's track.
- `huss_venue.party()` and `huss_venue.overtime()`: schematic sets of the venues, so a film frame shows what is behind the performer. `huss_venue.real(venue)` builds the venue from its dump instead (every visible part as the game has it), where the dump exists.
- `huss_fx`: stand-ins for a move's effects in reference frames, with `covering()` to check by ray that none stands between the lens and the performer. Written for the Meteor Dunk ([[Advanced Show-Offs]]).

![[26-windmill-dunk-blender-strobe.jpg]]

*A strobe of the smash from the side. The gaps between the balls are the speed: bunched at the top, wider and wider into the floor.*

![[25-windmill-dunk-blender-film.jpg]]

*The same move through its own cameras, as `film` shows it.*

The move's own `check()` reports what a picture cannot: a held ball below the floor, a planted foot that drifts, a hand or foot under the ground, and any stall that is not on its list of deliberate ones. `make.py` prints it; a line starting with `!` is a fault.

### Can the camera see him?

> [!todo] Built on `showoff-advanced`, not on `main`
> Written for the advanced show-offs and run on the Windmill Dunk, the Meteor Dunk and the shared camera's stopgap. The offline and live checks agreed on the Windmill Dunk ([[Verification Status]]).

A film frame shows a schematic set; the real venue has more in it. The sight check tests a camera against the venue as the game builds it, from a dump of its parts taken in a running playtest (the working files are in the git-ignored `review/showoff-advanced/venues/`):

- [tools/lab/sight.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/lab/sight.py), plain Python, offline: an exported clip (replayed on a measured rig as the game plays it), a file of camera keys for an idea that is not a clip yet, or a live recording, against a venue dump. For every frame it says which of the head, torso, hands, feet and ball are hidden and by what, whether each is inside the band the letterbox leaves at several screen shapes, the performer's height in the frame, and whether the camera is inside or brushing a part. Its exit status is 1 when the head, torso or ball is hidden or out of the band on any frame.
- [tools/studio/sight_probe.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/studio/sight_probe.luau), live: the same test from the game's real camera and character, recorded in a playtest and pulled out through the dev link; it also makes the venue dumps. See [[Visual Verification]].

Run it on the exported clip at each venue, and at more than one character size (`--rig-scale`). The rules it checks are the visibility standard in [[Advanced Show-Offs]].

## 4. Build and export

```
blender --background --python tools/blender/make.py -- windmill_dunk
```

[make.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/blender/make.py) rebuilds the rig and the move in an empty scene and writes the `.blend`, the `.json`, the `.fbx` and the `.luau` the game loads from `StarterPlayerScripts/Client/Clips/`. It prints the events with their times and the result of `check()`, and for a move with a camera per venue the cuts of each venue's track.

## 5. Tell the game about it

In [Moves.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Moves.luau) the move's entry gets `clip = loadClip("<NAME>")` and an `events` table: one function per event name that should do something (dust, a shockwave, a sound). Three event names mean something by themselves:

- `impact`: the move's big moment. The crowd's reaction and the impact sound are timed from it.
- `huss1`, `huss2`, `huss3`: the three finisher beats. The performer HUSSes on them and so does the crowd.
- `takeoff`: when the crowd starts to watch.

An entry may also carry `wave = { right, back, speed }`: a shockwave from that point on the floor, in the move's own space. The crowd reacts as it reaches them ([[Crowd Choreography]]).

The clip's camera needs nothing here: if the clip has one, `ShowOffController` uses it ([[Show-Off Cinematics]]). A clip with a camera per venue plays the track of the venue the show-off is in.

> [!todo] Built on `showoff-advanced`, not on `main`
> - An entry whose clip replaced a procedural move may name a `legacy` switch in [DevFlags.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/DevFlags.luau): `Moves.clipOf` plays the clip unless that switch is on, in every game, and with it on the move is the previous procedural one (the rollback). The Meteor Dunk uses `meteorDunkLegacy`. (Until 2026-11-30 the same field was a `pilot` switch that let the clip play only while on, and only in Studio.)
> - An entry may carry `begin`: a function started on the clip's first frame, for effects that run all through the move rather than on one event (the Meteor Dunk's [MeteorFX.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/MeteorFX.luau)).

The move keeps its old procedural pose as the fallback. `Moves.useClips = false` plays every move the old way.

## 6. See it in the game

Rebuild and play (`tools\dev.ps1 cycle`), then drive it with the dev link:

| Command (client) | What it does |
| --- | --- |
| `clips`, `clips off`, `clips on` | Which clips are loaded; play moves from clips or the old way |
| `preview <move>` | Play a move without the server or the cinematic |
| `freeze <seconds>`, `freeze off` | Hold the playing move at that moment, for captures |
| `pose` | Where every body part and the ball are, in the move's own space: the numbers Blender's tools print |
| `preview <move> true` | The same with the cinematic, so the clip's camera can be checked without spending energy |
| `preview <move> true <slow>` with `freeze` | Hold the cinematic on one frame for as long as it takes to look |
| `cam ...`, `hud off` | Put the camera where you want it; hide the HUD |
| `calm on`, `calm off`, `calm auto` | Camera knocks and flashes as with Roblox's Reduce Motion setting on, off, or following the player |

To see it move, record with Studio's capture and tile the frames:

```
ffmpeg -ss <start> -i <recording>.mp4 -vf "fps=7.5,scale=300:-1,tile=8x5" -frames:v 1 sheet.png
```

A focused Studio window recorded about thirty frames a second on the development PC, an unfocused one fifteen. Either way a recording shows what happens and when, not how smooth it is. Before recording, read [[Visual Verification]]: there are two ways to record a black picture without noticing.

Look at it from three places, because each shows different faults: the cinematic itself, a spectator's camera in the crowd, and a camera on the stage looking at the crowd.

## What is in a clip

Per frame: a rotation for each of the fifteen joints, the pelvis's translation, the ball, a camera (position, rotation, field of view, and the frames it cuts on), and events. The clip also says which rig it was authored on, which the game uses to scale the motion to the avatar. See [[Rigging and Animation Export]].

A clip with a camera per venue (on `showoff-advanced`) has `camera`, the first venue's track, which names its `venue` and carries `aim`, the point each frame looks at; and `cameras`, the other venues' tracks by venue id. A clip with one camera is written exactly as before, without `venue`, `aim` or `cameras`.

## Limits

> [!warning] Know these before designing a move
> - **The performer does not travel.** The avatar's root stays where the show-off started; only the body moves relative to it. A move must end where it began, or the body snaps back when control returns.
> - **Contacts depend on proportions.** One hand on the ball is exact on every avatar. Two hands, a hand on the floor, or a held ball on the floor are only exact on the rig the move was authored on. The game puts a ball that the clip has on the floor on the floor, and never lets a held ball through it, but it cannot move the hand to match.
> - **The letterbox hides a tenth of the picture** top and bottom. Frame for the middle three quarters.
> - **The camera is in the stage's space.** It assumes clear floor around the performer and is clamped to the venue. A shot far from the stage is at the mercy of whatever is built there. On `showoff-advanced`, a clip with a camera per venue is held to more limits (`WorldSpec.limitClipCamera`: the room, a keep-out round the party's gate, a floor above the stage), and a lens a limit moved is turned back onto its aim point with its field of view tightened (`ClipPlayer.aimed`). A lens nothing moved plays exactly as exported. The shared camera and clips with one camera keep `WorldSpec.clampCamera` alone, which on `showoff-advanced` also keeps a camera at the party on the stage's side of the gate ([[Advanced Show-Offs]], the shared camera's stopgap).
> - **A move has the length the game gives it.** Changing a move's length changes pacing, which is a balance change. See [[Balancing]].
> - **Clip files are large text files.** A move of this length is tens of kilobytes of numbers. They are generated: never edit one by hand.

## Related

- [[Rigging and Animation Export]]
- [[Blender Asset Pipeline]]
- [[Visual Verification]]
- [[SHOW OFF Moves]]
