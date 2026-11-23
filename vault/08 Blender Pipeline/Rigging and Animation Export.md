---
area: pipeline
status: planned
updated: 2026-11-23
sources:
  - StarterPlayerScripts/Client/CharacterFX.luau
  - StarterPlayerScripts/Client/Crowd.luau
---
# Rigging and Animation Export

> [!todo] Planned
> Nothing here has been tried. This note separates what we know about our own game from what still has to be confirmed about Blender and Roblox.

## What we know about our own characters

> [!success] From the code

**Player avatars**

- Players wear their own Roblox avatars. Only **R15** rigs are animated; anything else is left alone.
- R15 is fifteen parts: head, upper and lower torso, and for each side an upper arm, lower arm, hand, upper leg, lower leg and foot.
- Our code drives thirteen joints by name: `Root`, `Waist`, `Neck`, and left and right `Shoulder`, `Elbow`, `Hip`, `Knee`, `Ankle`. The wrists exist on the rig but are never driven.
- Joints can be `Motor6D` or `AnimationConstraint`, depending on the avatar. The current code handles both.
- Characters are scaled up by LOCK IN level, and avatars come in many proportions.
- The basketball is not part of the rig. It is a separate part moved by code.

**Crowd figures**

- Not avatars and not rigs: six anchored boxes moved by code. See [[Crowd System]].
- If the crowd is to be animated in Blender, it first needs a character that has a skeleton. That design does not exist. See [[Crowd Choreography]].

## What has to be confirmed

> [!question] Each of these needs a test or a check against current Roblox documentation
> Roblox's animation tooling changes. Do not design around any of these from memory.

**The rig in Blender**

- What do we animate on: a stand-in R15 rig whose bone names match Roblox's, so one animation plays on every player's avatar?
- Does an animation authored on one set of proportions look right on slim, bulky and scaled-up avatars?
- Is the ball animated in the same file, and how does that motion reach the game?

**Export and import**

- Which format, which axis and scale settings, which frame rate.
- How an animation is imported and turned into an asset the game can load.
- Whether looping, priority and named markers survive the import, or are set afterwards.

**Playing it in the game**

- Loading and playing through each character's `Animator`.
- How an authored animation combines with Roblox's default walk and idle, and with whatever remains of our procedural layer.
- Whether playback started by one client is seen by the others, and how that fits with our server-clock timing. See [[Data and Networking]].
- How effects, sounds and the crowd's reaction are kept on the right frame. Today they fire at fractions of the move; see [[SHOW OFF Moves]].

**Ownership and permissions**

- Which account must own an animation for it to load in our place.
- Whether that works before the place is published.

## Naming

> [!tip] Proposed
> `assets/blender/animations/<name>/<name>.blend` exports to `assets/exports/animations/<name>.fbx`, and `<name>` is also the key in code. Lower case with dashes, for example `show-off-crossover`, `huss-loop`, `crowd-convert-a`.

## When something is decided

Write the answer here under an Implemented heading with the date and how it was verified, add the decision to [[Decision Log]], and update [[Animation Bible]].

## Related

- [[Blender Asset Pipeline]]
- [[Animation Bible]]
- [[Animation Spec]] (template)
