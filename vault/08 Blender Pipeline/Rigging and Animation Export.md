---
area: pipeline
status: mixed
updated: 2026-11-30
sources:
  - assets/blender/rigs/r15_default.json
  - tools/studio/rig_dump.luau
  - tools/blender/huss_rig.py
  - tools/blender/huss_export.py
  - StarterPlayerScripts/Client/ClipPlayer.luau
  - StarterPlayerScripts/Client/CharacterFX.luau
---
# Rigging and Animation Export

How a pose made in Blender becomes the same pose on a Roblox avatar, and how we know it does. The step-by-step for making a move is in [[Animation Clip Pipeline]]; this note is the reasoning underneath it.

## What a player's avatar really is

> [!success] Implemented: measured in Studio on 2026-11-23
> Read from a live playtest, not from memory. The script that measures it is [tools/studio/rig_dump.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/studio/rig_dump.luau); the result is [assets/blender/rigs/r15_default.json](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/blender/rigs/r15_default.json).

- Players wear their own avatars. Only **R15** is animated: fifteen parts and fifteen joints (`Root`, `Waist`, `Neck`, and for each side `Shoulder`, `Elbow`, `Wrist`, `Hip`, `Knee`, `Ankle`).
- Every joint was an **`AnimationConstraint`**, paired with a `BallSocketConstraint`. There was not one `Motor6D`, on Andrew's avatar or on the character Roblox builds from an empty description. Roblox's documentation describes this as the avatar joint upgrade replacing `Motor6D` on player characters.
- An `AnimationConstraint` joins two **rig attachments**, one in each part, named after the joint (`RightShoulderRigAttachment`). On both rigs measured, none of them was rotated.
- The joint is animated through its `Transform`, exactly like a `Motor6D`: the child part sits at `parent * attachment0 * Transform * attachment1⁻¹`.
- Consequence: with every `Transform` at identity, every part is axis-aligned and the arms hang straight down. That pose is the rig's rest pose, and it is the pose the Blender rig rests in.

Avatars differ in proportions. Two were measured: the default character and Andrew's avatar, which is taller and narrower. Their limb-length ratios were within a few percent of each other.

## The stand-in rig in Blender

> [!success] Implemented

[tools/blender/huss_rig.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/blender/huss_rig.py) builds it from the measured file, so it is ours and it can be rebuilt at any time:

- An armature whose fifteen body bones pivot exactly where the fifteen joints are, named after the Roblox parts.
- A blocky body bound rigidly to those bones. It is a stand-in for posing: the red wristband and toe cap mark the character's **right**, the blue ones its left. The real avatar is judged in Roblox.
- Controls for hands and feet (IK), aim targets for knees and elbows, and a grip point in each hand where the ball rides.
- A basketball.

> [!warning] A straight limb defeats Blender's IK
> R15 limbs rest perfectly straight, and Blender's solver cannot choose a bend direction for a straight chain: it swings the whole limb and misses the target. The rig leaves a small bend on the lower bone as a hint whenever IK is on. Measured: without it the limbs missed by 0.4 to 0.7 studs; with it they reach within 0.0001. The hint and the pole angles are named constants at the top of `huss_rig.py`.

## Coordinates

> [!success] Implemented: each line checked against the engine on 2026-11-23

| | Right | Up | The character faces |
| --- | --- | --- | --- |
| Roblox | +X | +Y | -Z |
| Blender | -X | +Z | -Y |

One Blender unit is one stud. "Root space" in the tools is Roblox's axes with the origin on the floor under the character: the same thing the game calls the show-off origin.

- `CFrame.Angles(x, y, z)` is the rotation `Rx * Ry * Rz`. The keyframing helpers take angles with that meaning.
- For a limb hanging down, `+x` swings it forward and `+z` lifts it to the character's right. For the spine and head, `+x` leans back and `+y` turns left.
- `CFrame.new(0, 0, 0, qx, qy, qz, qw)` builds a rotation from a quaternion in that order, and `CFrame:Lerp` takes the short way round.

## How a pose is exported

> [!success] Implemented

[tools/blender/huss_export.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/blender/huss_export.py) does not trust bone axes or rolls. For every frame it compares where each bone **is** with where it **rests**, converts that difference to Roblox's axes, and derives each joint's `Transform` from the parent's and the child's difference and the two attachment positions. IK, constraints and curves are all resolved by Blender before the exporter looks, so what is exported is what is seen.

A clip holds, per frame: one rotation per joint, the pelvis's translation, the ball (in the scene, and in each hand's own space), a camera (where it is, how it is turned, its field of view, and the frames it cuts on) for moves that have one, and the timeline's markers as named events. The layout is documented at the top of [ClipPlayer.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/ClipPlayer.luau).

> [!todo] Built on `showoff-advanced`, not on `main` (2026-11-30)
> Two optional ball tracks, `size` and `under`, written only by a clip that keys them, so other clips export byte for byte as before. A scaled ball's rotation is exported without its scale. See [[Animation Clip Pipeline]].

## Playing it on any avatar

> [!success] Implemented

- **Rotations** are applied as they are. A joint angle means the same thing on every R15 avatar.
- **The pelvis's travel** is scaled by the avatar's hip height over the hip height of the rig the clip was authored on, so the feet meet the floor on a taller or shorter avatar.
- **The ball** follows the real hand while a hand holds it, using the position the clip gives in that hand's own space. It stays in the hand whatever the arm length is. When it is free it follows the clip's path in the scene. Two corrections are made for arms that are not the length the clip was drawn with: on frames where the clip has the ball resting on the floor it is put on the floor, and a held ball is never allowed below it.
- **The clip replaces** the default animation while it plays (it sets `Transform` outright), easing in from whatever the avatar was doing and out into the HUSS stance. The procedural moves still multiply onto the default animation.

> [!todo] Built on `showoff-advanced`, not on `main` (2026-11-30): a guard for half turns
> The engine can take a joint `Transform` that is exactly, or within a hair of, a half turn as no turn at all: `CFrame:Lerp` between two frames that both face the back can produce one, and the joint then reads back as the identity (seen on `AnimationConstraint` joints in the lab: a body facing the back flipped to the front for single drawn frames). A clip's joints are now written through `CharacterFX`'s `setTransform`: a target near a half turn is read back, and if the joint did not take it, it is turned back by a fraction of a degree about the half turn's own axis and read back again. Every other target is written exactly as before. Measured in the lab ([[Playtest Log]]).

## How we know it is right

> [!success] Verified on 2026-11-23. Evidence in [[Playtest Log]].

1. **Blender against the maths.** A test pose keyed with known angles exported as the same quaternions `CFrame.Angles` gives, to within rounding.
2. **Blender against Roblox.** The exported joint values were set on a real R15 character in Studio and every part's position was read back. All sixteen parts landed where Blender had them, to a fraction of a thousandth of a stud.
3. **Through the game's own code.** The same test clip, played by the game on the default avatar and frozen, reported the same positions for every part and for the ball.
4. **On another avatar.** On Andrew's avatar the feet stayed on the floor and the ball stayed in the hand.

## What Roblox's own animation route would need

> [!warning] From Roblox's documentation, read on 2026-11-23 through an assistant's research pass. Not tried. Check a detail before relying on it.

- The Animation Editor imports FBX animation onto a selected rig; the 3D Importer accepts `.fbx`, `.gltf`/`.glb` and `.obj`. Bone names and hierarchy must match R15.
- A character plays an animation through its `Animator`, which needs an uploaded animation asset. The temporary ids Studio can register for a `KeyframeSequence` do not work outside Studio.
- Uploading is done from the Animation Editor or through Open Cloud. An uploaded animation has permissions tied to its owner.
- The documented way to add motion from a script is the one we use: write `Transform` in `RunService.PreSimulation`, and skip frames on which `Animator.EvaluationThrottled` is true.

We do not use that route for show-off moves, and the reasons are in [[Decision Log]]. The pipeline still writes an FBX of every move with Roblox's bone names, so a move can be published as a Roblox animation later without re-authoring it. That FBX has been re-imported into Blender and checked (bones, hierarchy, baked keys). It has **not** been imported into Roblox.

## Still open

> [!question] Open questions
> - **Very different proportions.** Rotations transfer, contacts do not. A two-handed hold or a hand on the floor will be off on an avatar with much longer or shorter arms. Only two body shapes have been looked at.
> - **Scaled-up avatars.** Characters grow with LOCK IN level. Not looked at with a clip.
> - **The crowd.** The crowd's figures are six boxes with their own pose format. See [[Crowd Choreography]].
> - **Throttled characters.** Roblox may skip animating distant characters on some frames. The clip path writes absolute values, so it should be safe, but it has not been observed with a second player.

## Related

- [[Animation Clip Pipeline]]
- [[Blender Asset Pipeline]]
- [[Animation Bible]]
- [[Visual Verification]]
