---
area: pipeline
status: implemented
updated: 2026-11-23
sources:
  - tools/blender/make.py
  - tools/blender/huss_rig.py
  - tools/blender/huss_anim.py
  - tools/blender/huss_export.py
  - tools/blender/huss_review.py
  - tools/blender/huss_scene.py
  - assets/blender/animations/windmill_dunk.py
  - StarterPlayerScripts/Client/ClipPlayer.luau
  - StarterPlayerScripts/Client/Moves.luau
  - StarterPlayerScripts/Client/CharacterFX.luau
  - StarterPlayerScripts/Client/DevTools.luau
---
# Animation Clip Pipeline

How a character animation gets from Blender into the running game, step by step. Follow it to make a new move or change an existing one.

> [!success] Implemented
> Proven end to end on 2026-11-23: a pose in Blender and the same pose on a real avatar in Studio agreed to a fraction of a thousandth of a stud. The first move through it is the Windmill Dunk. Why it works is in [[Rigging and Animation Export]]; the evidence is in [[Playtest Log]].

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
- named moments on the timeline (`take.event`), which the game receives as events.

Feet are IK while planted and FK in the air. The ball hand is IK whenever the ball must be somewhere exact.

> [!warning] The script is the source for this move
> `build()` writes every key from scratch. Editing the `.blend` by hand works and exports fine, but the next `build()` overwrites it. Change the script, or stop running `build()` for that move and say so in its file.

## 3. Look at it before exporting

[huss_review.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/blender/huss_review.py) makes the pictures an animation is judged by:

- `sheet(frames, eye)`: one tile per frame with the camera following the body. Is each pose good?
- `strobe(frames, eye, spread)`: every pose in one picture. Are the arcs clean and is the spacing right? `spread` lays the poses out left to right, which turns a jump into a graph of itself.
- `trail(bone, start, end)`: positions and speeds as numbers.

The move's own `check()` reports what a picture cannot: a held ball below the floor, a planted foot that drifts, a hand or foot under the ground.

## 4. Build and export

```
blender --background --python tools/blender/make.py -- windmill_dunk
```

[make.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/blender/make.py) rebuilds the rig and the move in an empty scene and writes the `.blend`, the `.json`, the `.fbx` and the `.luau` the game loads from `StarterPlayerScripts/Client/Clips/`. It prints the events with their times and the result of `check()`.

## 5. Tell the game about it

In [Moves.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Moves.luau) the move's entry gets `clip = loadClip("<NAME>")` and an `events` table: one function per event name that should do something (dust, a shockwave, a sound). Three event names mean something by themselves:

- `impact`: the move's big moment. The crowd's reaction and the impact sound are timed from it.
- `huss1`, `huss2`, `huss3`: the three finisher beats.

The move keeps its old procedural pose as the fallback. `Moves.useClips = false` plays every move the old way.

## 6. See it in the game

Rebuild and play (`tools\dev.ps1 cycle`), then drive it with the dev link:

| Command (client) | What it does |
| --- | --- |
| `clips`, `clips off`, `clips on` | Which clips are loaded; play moves from clips or the old way |
| `preview <move>` | Play a move without the server or the cinematic |
| `freeze <seconds>`, `freeze off` | Hold the playing move at that moment, for captures |
| `pose` | Where every body part and the ball are, in the move's own space: the numbers Blender's tools print |
| `cam ...`, `hud off` | Put the camera where you want it; hide the HUD |

To see it move, record with Studio's capture and tile the frames:

```
ffmpeg -ss <start> -i <recording>.mp4 -vf "fps=7.5,scale=300:-1,tile=8x5" -frames:v 1 sheet.png
```

Studio records an unfocused window at 15 frames a second, so a recording shows what happens, not how smooth it is.

## What is in a clip

Per frame: a rotation for each of the fifteen joints, the pelvis's translation, the ball, a camera, and events. The clip also says which rig it was authored on, which the game uses to scale the motion to the avatar. See [[Rigging and Animation Export]].

## Limits

> [!warning] Know these before designing a move
> - **The performer does not travel.** The avatar's root stays where the show-off started; only the body moves relative to it. A move must end where it began, or the body snaps back when control returns.
> - **Contacts depend on proportions.** One hand on the ball is exact on every avatar. Two hands, or a hand on the floor, are only exact on the rig the move was authored on.
> - **A move has the length the game gives it.** Changing a move's length changes pacing, which is a balance change. See [[Balancing]].
> - **Clip files are large text files.** A move of this length is tens of kilobytes of numbers. They are generated: never edit one by hand.

## Related

- [[Rigging and Animation Export]]
- [[Blender Asset Pipeline]]
- [[Visual Verification]]
- [[SHOW OFF Moves]]
