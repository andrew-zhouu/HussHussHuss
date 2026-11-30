---
area: pipeline
status: implemented
updated: 2026-11-29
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
  - StarterPlayerScripts/Client/ClipPlayer.luau
  - StarterPlayerScripts/Client/Moves.luau
  - StarterPlayerScripts/Client/CharacterFX.luau
  - StarterPlayerScripts/Client/ShowOffController.luau
  - StarterPlayerScripts/Client/DevTools.luau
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
- the camera: `take.shot(name, frame)` starts a shot with a cut on that frame, and `take.cam(name, frame, eye, aim, fov)` keys where the lens is, what it looks at and its field of view.

Feet are IK while planted and FK in the air. The ball hand is IK whenever the ball must be somewhere exact.

### Fast things are written, not posed

Three passages of the Windmill Dunk are keyed on **every frame from a formula** instead of as a few poses: the pelvis during the jump (a parabola), the ball arm during the smash (one arc around the shoulder, which is itself moving), and the ball's bounce (another parabola). Each was first keyed as poses and each was wrong in a way no still picture showed: a spline between pose keys eases, so a fall held one speed and then lunged, a hand stopped in mid-swing where a limb changed from FK to IK, and a ball slowed down in the air to be caught. If something is ballistic, or has to speed up all the way into a hit, compute it.

When a limb goes from FK to IK or back, key everything it depends on first. A match made before the pelvis was keyed matched to a body that was not there yet.

> [!warning] The script is the source for this move
> `build()` writes every key from scratch. Editing the `.blend` by hand works and exports fine, but the next `build()` overwrites it. Change the script, or stop running `build()` for that move and say so in its file.

## 3. Look at it before exporting

[huss_review.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/blender/huss_review.py) makes the pictures an animation is judged by:

- `sheet(frames, eye)`: one tile per frame with the camera following the body. Is each pose good?
- `strobe(frames, eye, spread)`: every pose in one picture. Are the arcs clean and is the spacing right? `spread` lays the poses out left to right, which turns a jump into a graph of itself.
- `film(frames)`: one tile per frame through the move's own cameras, cuts included, with the game's letterbox drawn in. Is the thing that matters in the picture?
- `trail(bone, start, end)` and `trails(names, start, end)`: positions and speeds as numbers.
- `stalls(rows)`: frames where something fast all but stops and then carries on the same way. That is what a hitch looks like in numbers.
- `huss_replay.framing(clip, rig, frames)` and `huss_replay.film(...)`: the frame as the game will show it, on the stand-in or on a measured avatar ([[Visual Verification]]).
- `huss_venue.party()` and `huss_venue.overtime()`: schematic sets of the venues, so a film frame shows what is behind the performer.
- `huss_fx`: stand-ins for a move's effects in reference frames, with `covering()` to check by ray that none stands between the lens and the performer. Written for the Meteor Dunk pilot ([[Advanced Show-Offs]]).

![[26-windmill-dunk-blender-strobe.jpg]]

*A strobe of the smash from the side. The gaps between the balls are the speed: bunched at the top, wider and wider into the floor.*

![[25-windmill-dunk-blender-film.jpg]]

*The same move through its own cameras, as `film` shows it.*

The move's own `check()` reports what a picture cannot: a held ball below the floor, a planted foot that drifts, a hand or foot under the ground, and any stall that is not on its list of deliberate ones. `make.py` prints it; a line starting with `!` is a fault.

## 4. Build and export

```
blender --background --python tools/blender/make.py -- windmill_dunk
```

[make.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/blender/make.py) rebuilds the rig and the move in an empty scene and writes the `.blend`, the `.json`, the `.fbx` and the `.luau` the game loads from `StarterPlayerScripts/Client/Clips/`. It prints the events with their times and the result of `check()`.

## 5. Tell the game about it

In [Moves.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Moves.luau) the move's entry gets `clip = loadClip("<NAME>")` and an `events` table: one function per event name that should do something (dust, a shockwave, a sound). Three event names mean something by themselves:

- `impact`: the move's big moment. The crowd's reaction and the impact sound are timed from it.
- `huss1`, `huss2`, `huss3`: the three finisher beats. The performer HUSSes on them and so does the crowd.
- `takeoff`: when the crowd starts to watch.

An entry may also carry `wave = { right, back, speed }`: a shockwave from that point on the floor, in the move's own space. The crowd reacts as it reaches them ([[Crowd Choreography]]).

The clip's camera needs nothing here: if the clip has one, `ShowOffController` uses it ([[Show-Off Cinematics]]).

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

## Limits

> [!warning] Know these before designing a move
> - **The performer does not travel.** The avatar's root stays where the show-off started; only the body moves relative to it. A move must end where it began, or the body snaps back when control returns.
> - **Contacts depend on proportions.** One hand on the ball is exact on every avatar. Two hands, a hand on the floor, or a held ball on the floor are only exact on the rig the move was authored on. The game puts a ball that the clip has on the floor on the floor, and never lets a held ball through it, but it cannot move the hand to match.
> - **The letterbox hides a tenth of the picture** top and bottom. Frame for the middle three quarters.
> - **The camera is in the stage's space.** It assumes clear floor around the performer and is clamped to the venue. A shot far from the stage is at the mercy of whatever is built there.
> - **A move has the length the game gives it.** Changing a move's length changes pacing, which is a balance change. See [[Balancing]].
> - **Clip files are large text files.** A move of this length is tens of kilobytes of numbers. They are generated: never edit one by hand.

## Related

- [[Rigging and Animation Export]]
- [[Blender Asset Pipeline]]
- [[Visual Verification]]
- [[SHOW OFF Moves]]
