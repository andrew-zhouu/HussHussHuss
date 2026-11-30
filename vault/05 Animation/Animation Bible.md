---
area: animation
status: mixed
updated: 2026-11-30
sources:
  - StarterPlayerScripts/Client/CharacterFX.luau
  - StarterPlayerScripts/Client/Moves.luau
  - StarterPlayerScripts/Client/ShowOffController.luau
  - StarterPlayerScripts/Client/Crowd.luau
---
# Animation Bible

The reference for every animation in the game: what exists, how it is made, where it falls short, and the standard its replacement has to meet. Animation is the top of [[Development Priorities]].

## Inventory

> [!success] Implemented
> Everything in this table exists today and is **procedural**: poses are computed by code every frame. There is not a single animation asset in the game.

| Animation | Who | Made by | Note |
| --- | --- | --- | --- |
| The crossover HUSS (on `main`; not yet reviewed by Andrew) | Player avatars and the ball | `HussAnim.luau`, `Body.luau` | [[Performed Animation]], [[HUSS Animation]] |
| Moves 1 to 3 as choreography (on `main`; not yet reviewed by Andrew) | Player avatars and the ball | `ShowAnim.luau`, `Shows/` | [[Performed Animation]], [[SHOW OFF Moves]] |
| HUSS stance and pump | Player avatars | `CharacterFX.luau` | [[HUSS Animation]] |
| Dribble, one bounce per HUSS | The ball | `CharacterFX.luau` | [[HUSS Animation]] |
| Eight show-off moves | Player avatars and the ball | `Moves.luau` | [[SHOW OFF Moves]] |
| The finisher: HUSS. HUSS. HUSS. | Player avatars | `CharacterFX.luau` | [[SHOW OFF Moves]] |
| Show-off camera | The performer's camera | `ShowOffController.luau` | [[Show-Off Cinematics]] |
| Party idles and dances | Crowd figures | `Crowd.luau` | [[Crowd System]] |
| Shock, then HUSSing | Crowd figures | `Crowd.luau` | [[Crowd Choreography]] |
| Walking, standing in line, photographing | Ambient figures | `Crowd.luau` | [[Crowd System]] |
| Everything else (walk, run, jump, idle) | Player avatars | Roblox's default animations | Untouched |

## How player animation works today

- Only **R15** avatars are animated. Thirteen joints are driven: root, waist, neck, and both shoulders, elbows, hips, knees and ankles.
- Each frame, code builds a pose (a rotation per joint) and **multiplies it onto whatever the default animation already wrote** to the joint. Nothing is replaced; the procedural layer sits on top.
- Avatars use either `Motor6D` or the newer `AnimationConstraint` joints. Both expose `Transform`, and the code accepts both.
- A show-off move is a function of time from 0 to 1 that returns a pose and a ball position. Time comes from the server clock, so every client plays the same frame.
- **Other players** are animated locally from two things the server replicates: a HUSS beat counter and the show-off event. Roblox's own animation replication is not involved.
- The ball is a separate anchored part that code moves every frame. It is not attached to the hand.

## Where the current approach falls short

> [!success] Observed in the code and in Studio
> These are properties of the implementation, not opinions about taste.

- **No authored motion.** Every pose is a handful of angles written as formulas. Weight, anticipation, overshoot and follow-through only exist where someone wrote a formula for them.
- **A coarse skeleton.** No wrists, hands, fingers or face. The crowd figures are coarser still: six rigid boxes with no elbows or knees.
- **No contact.** Feet are not planted (legs bend symmetrically to keep the feet under the hips). Hands do not hold the ball; the ball flies its own path near them.
- **One rhythm for everything.** All eight moves share the same timeline: the big moment lands at the same fraction of the move, followed by the same finisher.
- **One camera for every move.** The same three shots, cut at the same moments, whatever the move is.
- **Layering side effects.** Because the stance is multiplied onto the default animation, it combines with whatever the avatar is doing, including walking.

## What we are aiming for

> [!todo] Planned
> Direction set by Andrew; nothing below is built.

- **Original animations**, authored in Blender, replacing the procedural ones. See [[Blender Asset Pipeline]].
- From the founding brief: HUSSing should be *"exaggerated breathing, basketball training animations"* that becomes *"increasingly powerful and visually ridiculous"*; show-offs are *"increasingly spectacular basketball moves"* that make the crowd *"react dramatically"*; the result should be *"funny, satisfying, and worth recording."*
- The measurable version is in [[Animation Quality Standards]].

## Order of work

1. [[SHOW OFF Moves]] and [[Show-Off Cinematics]]
2. [[Crowd Choreography]]
3. [[HUSS Animation]]

## Open questions

> [!question] To settle before the first authored animation goes in
> None of these is decided. Each needs a short test in Studio, and the answer goes in [[Decision Log]].

- **How do authored animations play?** Through each character's `Animator` with uploaded animation assets is the standard Roblox route. It has to be confirmed that this works with our constraints: assets owned by the right account, playback in a place that is not published, and replication to other players.
- **What happens to the procedural layer?** Replace it move by move, keep it as a fallback, or keep parts of it (the ball path, for instance) driven by code while the body is authored.
- **How is the ball animated?** As part of the rig, as a separate animated object, or still by code following markers in the animation.
- **How do effects stay in step?** Today cues fire at fractions of the move. Authored animations can carry named markers; whether we use them needs deciding.
- **Does a move's length stay fixed?** Length is balance data and the server freezes the performer for it. See [[Balancing]].
- **What do crowd figures become?** They are not avatars and have no rig. See [[Crowd Choreography]].
- **Which avatars must it work on?** Players wear arbitrary R15 avatars with different proportions and scales, plus our LOCK IN scaling.

## Rules for replacing an animation

- One animation at a time, behind a switch, with the procedural version kept until the new one is verified in Studio.
- Look at it in the [[Animation Lab]], not in the game.
- Moves 5 to 8 are being redone under their own rules: [[Advanced Show-Offs]].
- Write an [[Animation Spec]] first: intent, beats, timing, what the crowd and camera do.
- Judge it against [[Evaluation Criteria]] and record the result in [[Playtest Log]].
- Add the source `.blend`, the export and a provenance line as described in [[Blender Asset Pipeline]].

## Source

- [StarterPlayerScripts/Client/CharacterFX.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/CharacterFX.luau)
- [StarterPlayerScripts/Client/Moves.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Moves.luau)
- [StarterPlayerScripts/Client/ShowOffController.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/ShowOffController.luau)
- [StarterPlayerScripts/Client/Crowd.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Crowd.luau)
