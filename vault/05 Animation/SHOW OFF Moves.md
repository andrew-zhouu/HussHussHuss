---
area: animation
status: mixed
updated: 2026-11-30
sources:
  - StarterPlayerScripts/Client/Moves.luau
  - StarterPlayerScripts/Client/ShowAnim.luau
  - StarterPlayerScripts/Client/Shows/BasicCrossover.luau
  - StarterPlayerScripts/Client/Shows/SpinCycle.luau
  - StarterPlayerScripts/Client/Shows/AnkleBreaker.luau
  - StarterPlayerScripts/Client/CharacterFX.luau
  - StarterPlayerScripts/Client/ClipPlayer.luau
  - StarterPlayerScripts/Client/Clips/WindmillDunk.luau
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
| 4 | Windmill Dunk | **An authored clip**, described below. The old procedural version (crouch, jump, windmill, slam) is the fallback | A lunge, presenting the ball to the crowd | A disc of light behind the flight; a crater, rings and a wave along the floor at the impact |
| 5 | Tornado Handles | Rises a little and spins faster and faster while the ball spirals out and up | Both arms raised | A dust devil, rings |
| 6 | Meteor Dunk | Crouch, launch far into the sky, dive head first | A three-point landing | Light pillars at launch and re-entry, a glowing crater |
| 7 | Galaxy Dribble | Floats cross-legged through one slow turn while the ball orbits | Back on the ground | Orbiting "planets" that collapse inward, bursts of sparks |
| 8 | ASCENSION | Rises with arms spread while the ball grows overhead | Back on the ground | A column of light, expanding rings, a full-screen flash |

The absurdity escalates on purpose: the first three are things a person could do; the last three leave the ground entirely.

> [!todo] Built on `showoff-advanced`, not on `main` (2026-11-30)
> Move 6 is no longer the procedural move described in the table: it is the rebuilt Meteor Dunk, an authored clip with a camera per venue and its own effects and sound, approved by Andrew, with the old move kept as a rollback (`DevFlags.meteorDunkLegacy`). The procedural moves' shared camera carries a stopgap that keeps it out of the party's gate. Moves 5, 7 and 8 are otherwise unchanged; their rebuilds are proposed, not built. See [[Advanced Show-Offs]]. The table describes `main`.

## Moves 1 to 3, performed

> [!success] Implemented: built on `visual-overhaul`, on `main` since the merge of 2026-11-29
> How they are made is in [[Performed Animation]]. The merge was not a review: Andrew's eye on them is still listed as needed in [[Verification Status]]. The old versions are the fallback (`shows off`).

Each is choreography in its own file, written from a real move watched frame by frame, played bigger than life, and ending in three real HUSSes. Their lengths are unchanged.

| Move | What he does | File |
| --- | --- | --- |
| Basic Crossover | A hard dribble, a tall hesitation, a deep wide lunge that sells one way with the ball hung out at arm's length, the ball whipped across under him, and a rise into one long diagonal lean the other way. Then he stands up as if nothing happened. | `Shows/BasicCrossover.luau` |
| Spin Cycle | A real spin move, low and closed. He looks left, then right: nobody noticed. So he coils and does two more turns on one toe, and stops dead with the ball held up. | `Shows/SpinCycle.luau` |
| Ankle Breaker | Two quick crossovers, a hard fake one way, the ball behind his back and a long low burst the other way to a skid, a hop back. Then he stands still, looks down at the floor where a defender would be, and points. | `Shows/AnkleBreaker.luau` |

They get less real in order, as Andrew asked: the first is a real move, the second adds turns no body could do, the third is played against someone who is not there.

For these moves the shared camera plan holds the front view until the HUSSes and only then goes round to the crowd, and the shared impact effect is replaced by a small accent on the floor, so that nothing covers the pose. See [[Show-Off Cinematics]] and [[VFX]].

## The Windmill Dunk, authored

> [!success] Implemented on the `visual-overhaul` branch, 2026-11-23 (merged into `main` on 2026-11-29)
> Animated in Blender and played from a baked clip ([[Animation Clip Pipeline]]). It is the first move made this way and is meant as the standard the others are measured against. Run in Studio at both venues and from a spectator's camera; looked at as recordings cut into frames, never yet by a person at full speed. See [[Playtest Log]] and [[Verification Status]]. Andrew reviewed it and asked for a higher standard of motion ([[Decision Log]], 2026-11-23); what is still unjudged is in [[Verification Status]].

![[21-windmill-dunk-cinematic.jpg]]

The move is the length `Config` gives it. What happens, in order (the frame numbers are in [assets/blender/animations/windmill_dunk.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/blender/animations/windmill_dunk.py)):

1. **The call.** One hard pound dribble: the ball goes up before it goes down, and the body follows it.
2. **The load.** A hop *backwards* into a deep, wide gather: moving away before going in. The ball swings back past the knee as he sinks.
3. **The launch.** The crouch holds, then both legs fire. The pelvis leaves the floor at the speed the flight starts with; anything slower reads as a float.
4. **The reach-back.** The body is long, the legs trail, and the ball arm sweeps its circle behind him: slow and wide on the way up.
5. **The bow.** At the top he is arched in the air, the ball cocked behind his head, heels up.
6. **The hammer.** He drops feet first. The ball comes up from behind his head until the arm is straight above it, its highest point, while the body is already falling away underneath. The free arm goes the other way and points at the spot.
7. **The smash.** Eight frames from overhead to the floor, as one arc that only ever gets faster. The torso goes first, the arm follows, the hand and ball trail the arm and snap through at the end.
8. **The landing.** Feet, body and ball arrive together: front foot planted, back knee down, a straight arm pinning the ball to the floor. One frozen frame, then the body gives.
9. **The look.** Head down, then the eyes come up. The ball has left the floor straight up.
10. **HUSS, HUSS, HUSS.** A flex; a hand that goes up without a glance and the ball landing in it; a wind-up, a step and the ball presented to the crowd. The last pose is held.
11. **Hand back.** A small hop onto the mark, into the HUSS stance the game continues from.

Things that make it work, each learned from a failed version:

- **The pelvis follows a real parabola,** keyed on every frame, with gravity a little heavier on the way down. A spline through a few poses fell at one speed and then lunged at the floor.
- **The smash is written relative to the shoulder,** which is itself falling. Keyed as poses, the hand reached shoulder height, rose again while the body dropped away, and only then went down: two swings where there must be one.
- **The ball's bounce is one parabola** from the floor to the hand, with one gravity up and down. With eased keys it slowed in mid-air to be caught.
- **A planted foot does not move.** The front foot stays exactly where it lands until the final step.
- **Poses are chosen for where they are seen from.** A ball behind the head is hidden from the front, which is where the crowd and the camera are, so on the way down it goes over the head.
- **Two arms never do the same thing.** Both up was a cheer, not a wind-up.

These came from measuring speeds frame by frame (`check()` in the move's file fails on a hitch) as well as from looking at pictures.

The move also brings its own camera ([[Show-Off Cinematics]]) and tells the crowd what to do and when ([[Crowd Choreography]]).

### What is still weak

- The first second is plain next to the rest: a small dribble and a hop.
- Dark avatars are hard to read against a dark venue in the few frames between the backlight going out and the impact.
- The landing pose has the screen for about a quarter of a second.
- Hand and ball agree exactly on the rig it was drawn on. On an avatar with shorter or longer arms the ball is still put on the floor at the impact, but the hand may not be quite on it.
- It has been judged from frames. Whether it *feels* right at full speed, and how it sounds, is for a person to say.
- It is one move. The other seven are unchanged and look older beside it.

### Old and new, from the crowd

The same camera, a spectator's, on the old procedural move (top) and the clip (bottom). The old one leaves the top of the picture, comes back as a white-out that covers the landing for most of a second, and ends in the ordinary HUSS stance.

![[23-windmill-dunk-old-and-new.jpg]]

## The shared timeline

Every move runs on the same clock, expressed as a fraction of its length:

1. **The move** builds up.
2. **Impact**, a little past halfway: the big moment. The crowd's reaction starts here, and so do the impact effects.
3. **The finisher:** three HUSSes, the third one big, each with a "HUSS" pop over the performer's head.

For a procedural move the fractions are `Moves.IMPACT` and `Moves.HUSS_BEATS`, and the finisher is a blend into the HUSS stance. A clip says for itself when its impact and its three beats fall (`Moves.impactAt`, `Moves.crowdScript`) and animates its own finisher. The Windmill Dunk's impact is within a frame of the shared one; its beats are a little earlier, so the last pose can be held (see [[Decision Log]]).

## How a move is built

A move is procedural, or it is a clip.

**A clip** is a performance animated in Blender and baked to one pose per frame: every joint, the pelvis's travel, the ball, a camera with its cuts, and named events. `CharacterFX` sets the joints from it outright, `Moves.luau` maps event names to effects and sounds, and the move's entry can add a description of the shockwave the crowd reacts to. See [[Animation Clip Pipeline]].

**A procedural move** is:

- **A pose function.** Given the time fraction, it returns rotations for up to thirteen joints and, optionally, where the ball is, how big it is and how fast it spins.
- **Cues.** A list of moments at which an effect fires once: dust, rings, pillars, shakes.
- **A shared impact** scaled by the move's number: more rings, a blast, a pillar, more particles, a brighter light, a stronger shake and flash as moves get bigger.
- **A colour** per move, used by its effects.

`CharacterFX.playMove` runs either kind: it reads the server clock each frame, applies the pose to the joints, fires cues or events as time passes them, and places the ball. A move with a clip keeps its procedural pose as the fallback; `Moves.useClips = false` (the `clips off` dev command) plays everything the old way.

## Limitations of the procedural moves

> [!success] Observed

- **Hand-written angles.** Each move is a few dozen numbers. They read as the idea of the move, not as a body performing it: there is little weight, no anticipation beyond a crouch, and no follow-through.
- **The same shape every time.** Shared impact fraction, shared finisher, mostly smooth-step easing. Seven moves, one rhythm.
- **The ball is not held.** It follows its own formula; the hands are posed nearby.
- **The feet slide and float.** No foot planting, no contact.
- **Spectacle comes from particles.** The later moves are mostly effects around a nearly static pose.
- **Nothing is specific to a venue.** The same move plays the same way at the party and in the club.

## What they should become

> [!todo] Planned
> Authored, original animations made in Blender, to the standard the Windmill Dunk sets. Direction from the founding brief: *"increasingly spectacular basketball moves"*; *"funny, satisfying, and worth recording."* Which move is next is not decided.

> [!tip] Ideas to evaluate (not agreed)
> - Make the first three moves convincing basketball before the later ones go cosmic: the joke lands harder if the fundamentals look real.
> - A reaction beat from the performer when the crowd converts.
> - A version of each move's ending for a show-off that converts nobody.

> [!question] Open questions
> - Do all eight moves get replaced, or do the first few become the quality bar and the rest follow?
> - Does the list of moves stay the same? Names and order are also progression content; see [[HUSS Power and Upgrades]].
> - How long may a move be? Longer moves slow the whole loop; see [[Balancing]].
> - Is a disc of light behind the performer the right backlight indoors, where it cannot pass for a moon?

Each replacement starts with an [[Animation Spec]] and is judged against [[Animation Quality Standards]].

## Related

- [[Animation Bible]]
- [[Show-Off Cinematics]] for the camera, the overlay and the sound
- [[Crowd Choreography]] for what the crowd does in response
- [[VFX]] for the effects the cues call
