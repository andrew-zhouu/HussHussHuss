---
area: animation
status: mixed
updated: 2026-11-23
sources:
  - StarterPlayerScripts/Client/Moves.luau
  - StarterPlayerScripts/Client/CharacterFX.luau
  - StarterPlayerScripts/Client/ClipPlayer.luau
  - assets/blender/animations/windmill_dunk.py
  - ReplicatedStorage/Shared/Config.luau
---
# SHOW OFF Moves

The basketball moves a player performs on a stage. **Priority 1** in [[Development Priorities]]: this is the moment the game exists for.

![[06-ascension.jpg]]

## The eight moves

> [!success] Implemented
> All in [StarterPlayerScripts/Client/Moves.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Moves.luau). Names, prices, power, wow and length are in `Config.Moves`. Show-offs were verified in Studio at both venues; any single move can be previewed with the `preview` dev command (see [[Build and Tooling]]).

| # | Move | What the body does | Where it ends | Extra effects |
| --- | --- | --- | --- | --- |
| 1 | Basic Crossover | Low stance, sways side to side as the ball crosses between hands | Ball held out wide, other hand pointing at the crowd | Dust on each dribble |
| 2 | Spin Cycle | Two full spins while the ball orbits the body | Ball spinning on one finger, other hand on the hip | Rings on the floor |
| 3 | Ankle Breaker | Hesitation dribbles, a hard jab left, an explosion right, a step back | A foot on the ball, palms up | Dust, a ring, a small camera shake |
| 4 | Windmill Dunk | Crouch, jump, a full windmill with the ball arm, slam | Landing forward of the start; the ball rockets off the floor and returns | Take-off ring; the impact lands where the ball hits |
| 5 | Tornado Handles | Rises a little and spins faster and faster while the ball spirals out and up | Both arms raised | A dust devil, rings |
| 6 | Meteor Dunk | Crouch, launch far into the sky, dive head first | A three-point landing | Light pillars at launch and re-entry, a glowing crater |
| 7 | Galaxy Dribble | Floats cross-legged through one slow turn while the ball orbits | Back on the ground | Orbiting "planets" that collapse inward, bursts of sparks |
| 8 | ASCENSION | Rises with arms spread while the ball grows overhead | Back on the ground | A column of light, expanding rings, a full-screen flash |

The absurdity escalates on purpose: the first three are things a person could do; the last three leave the ground entirely.

> [!todo] In progress: the Windmill Dunk as an authored clip
> Since 2026-11-23 move 4 plays a clip animated in Blender when clips are on, which is the default ([[Animation Clip Pipeline]]). The body and the ball are in; the camera, the effects and the crowd's reaction are still the old ones and are being redone around it. The row above describes the old procedural version, which stays in the code as the fallback (`clips off`). The other seven moves are unchanged.

## The shared timeline

Every move runs on the same clock, expressed as a fraction of its length:

1. **The move** builds up.
2. **Impact**, a little past halfway: the big moment. The crowd's reaction starts here, and so do the impact effects. `Crowd.luau` uses the same fraction.
3. **The finisher:** the character blends into the HUSS stance and does three HUSSes, the third one big, each with a "HUSS" pop over their head.

The fractions are `Moves.IMPACT` and `Moves.HUSS_BEATS`.

## How a move is built

A move is procedural, or it is a clip.

**A clip** is a performance animated in Blender and baked to one pose per frame: every joint, the pelvis's travel, the ball, a camera and named events. `CharacterFX` sets the joints from it outright, `Moves.luau` maps event names to effects, and the move says for itself when its impact and its three HUSS beats fall. See [[Animation Clip Pipeline]].

**A procedural move** is:

- **A pose function.** Given the time fraction, it returns rotations for up to thirteen joints and, optionally, where the ball is, how big it is and how fast it spins.
- **Cues.** A list of moments at which an effect fires once: dust, rings, pillars, shakes.
- **A shared impact** scaled by the move's number: more rings, a blast, a pillar, more particles, a brighter light, a stronger shake and flash as moves get bigger.
- **A colour** per move, used by its effects.

`CharacterFX.playMove` runs it: it evaluates the pose each frame from the server clock, applies it to the joints, fires cues as time passes them, and hands the ball position to the ball.

## Limitations

> [!success] Observed

- **Hand-written angles.** Each move is a few dozen numbers. They read as the idea of the move, not as a body performing it: there is little weight, no anticipation beyond a crouch, and no follow-through.
- **The same shape every time.** Shared impact fraction, shared finisher, mostly smooth-step easing. Eight moves, one rhythm.
- **The ball is not held.** It follows its own formula; the hands are posed nearby.
- **The feet slide and float.** No foot planting, no contact.
- **Spectacle comes from particles.** The later moves are mostly effects around a nearly static pose.
- **Nothing is specific to a venue.** The same move plays the same way at the party and in the club.

## What they should become

> [!todo] Planned
> Authored, original animations made in Blender. Direction from the founding brief: *"increasingly spectacular basketball moves"*; *"funny, satisfying, and worth recording."*

> [!tip] Ideas to evaluate (not agreed)
> - Give each move its own rhythm and its own final pose held long enough to read.
> - Make the first three moves convincing basketball before the later ones go cosmic: the joke lands harder if the fundamentals look real.
> - Let hands and ball actually meet.
> - A distinct camera plan per move. See [[Show-Off Cinematics]].
> - A reaction beat from the performer when the crowd converts.

> [!question] Open questions
> - Do all eight moves get replaced, or do the first few become the quality bar and the rest follow?
> - Does the list of moves stay the same? Names and order are also progression content; see [[HUSS Power and Upgrades]].
> - Does the finisher stay identical for every move?
> - How long may a move be? Longer moves slow the whole loop; see [[Balancing]].

Each replacement starts with an [[Animation Spec]] and is judged against [[Animation Quality Standards]].

## Related

- [[Animation Bible]]
- [[Show-Off Cinematics]] for the camera, the overlay and the sound
- [[Crowd Choreography]] for what the crowd does in response
- [[VFX]] for the effects the cues call
