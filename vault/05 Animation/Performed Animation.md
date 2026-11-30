---
area: animation
status: implemented
updated: 2026-11-30
sources:
  - StarterPlayerScripts/Client/Body.luau
  - StarterPlayerScripts/Client/HussAnim.luau
  - StarterPlayerScripts/Client/HussStyle.luau
  - StarterPlayerScripts/Client/ShowAnim.luau
  - StarterPlayerScripts/Client/Shows/BasicCrossover.luau
  - StarterPlayerScripts/Client/Shows/SpinCycle.luau
  - StarterPlayerScripts/Client/Shows/AnkleBreaker.luau
  - StarterPlayerScripts/Client/CharacterFX.luau
  - StarterPlayerScripts/Client/Moves.luau
---
# Performed Animation

How the HUSS and the first three show-off moves are animated since 2026-11-24: not as clips, and not as hand-written joint angles, but performed at run time from a description of what the body is doing.

> [!success] Implemented: built on `visual-overhaul`, on `main` since the merge of 2026-11-29
> It has only been judged by the assistant, from frames of full-speed recordings. The merge was not a review: Andrew's eye on it is still listed as needed in [[Verification Status]]. The old HUSS and the old versions of the three moves are still in the code and one switch away (see Fallbacks). Evidence is in [[Playtest Log]]; what is unchecked is in [[Verification Status]].

## Why it changed

Andrew's review of phase 1 (in [[Decision Log]], 2026-11-23) asked for body mechanics, weight, timing and held poses instead of "mechanically constructed" animation, with the HUSS and the earliest moves first. Two things in the old approach stood in the way. Joint angles written by hand cannot keep a hand on a ball or a foot on the floor across different avatars. And a HUSS can come at any moment and any speed, which a recorded clip cannot follow.

## Three layers

| Layer | File | What it does |
| --- | --- | --- |
| The solver | `Body.luau` | Takes a pose stated as intent (where the pelvis is, how the chest and head are turned, where each hand and foot is, which way elbows and knees point) and works out the fifteen joint transforms for this avatar's own proportions. |
| The HUSS | `HussAnim.luau`, with every number in `HussStyle.luau` | One tap is one crossover, as in the meme. The ball's path is worked out first, the hands go to it, and the body throws its weight after it through springs. Every third tap of a streak is the big one. |
| A show-off | `ShowAnim.luau`, with one file per move in `Shows/` | Choreography keyed the way an animator blocks a shot: poses at chosen moments on a few controls. The ball is keyed and the hands follow it; chest, head and free hands chase their keys through springs, which is where overlap and follow-through come from. |

`CharacterFX.luau` decides which is driving a character and writes the result to the joints. It also carries a soft key light on anyone HUSSing or performing, because the town is dark.

**The HUSS's timing, for the voice** (on `vfx-sfx`, 2026-11-24). `HussAnim:untilFloor()` (through `CharacterFX.untilFloor`) says how long until the latest tap's ball meets the floor. It allows for the smoothed tempo and for a tap that comes mid-crossing and waits for the catch. HussFeel lands the recorded voice there ([[Sound System]]). A rep that begins between frames now counts only the time since its tap on its first step, so the ball no longer meets the floor up to a frame early. In Studio the first HUSS of a streak bounced 18 ms before its planned moment before this fix; the change is less than a frame and no pose changed.

## What a show is made of

The full list of controls, with units and conventions, is at the top of `ShowAnim.luau`. In outline:

- **Hips, pelvis tilt, chest, where the head looks, a whole-body turn** for spins, and **stretch** along the spine.
- **Each foot**: where it is planted and how it is turned. A foot that moves between two keys steps, or slides if told to; it can also be held off the floor. A leg is never stretched: a foot keyed beyond reach is dragged in.
- **The ball**: in a hand (dribbling grip, held up from beneath, or with both hands), on the floor at a spot, in the air, or at a point measured from the hips for behind-the-back work.
- **A free hand and its elbow.**
- **Events** by name (Moves.luau gives them effects and sounds), the moment of **impact** the crowd reacts to, when the crowd starts to **notice**, and the three **HUSS beats**.

A show is written with the ball starting in the right hand. If the performer has it in the left, the whole show plays as its mirror image.

## The hand-over to the HUSS

A show stops before its end and hands the body to `HussAnim` exactly as it is, every spring keeping its position and speed. The three finishing beats are then real taps, so a show-off ends in three real HUSSes. Their spacing follows the meme: quick, then a hold.

## Fallbacks

- `style classic` (DevTools and the lab) puts the first HUSS back; `style cross` is the new one.
- `shows off` plays moves 1 to 3 the old way; `shows on` plays the choreography.
- A show file that fails to load is ignored and the move plays the old way.

## Adding a move this way

1. Find the real move and watch it frame by frame. The poses and their order come from there ([[Animation References]]).
2. Write the key poses first, then the timing, in a new file in `Shows/`, and name it in `Moves.luau` and in the lab's reload list.
3. Iterate in the [[Animation Lab]]: the file reloads into a running session.
4. Check it mirrored, on the default avatar, and starting straight from HUSSing.

## Open questions

- **Is this the right standard?** Only Andrew can say. The clips for his review are described in [[Animation Lab]].
- **Higher moves.** Moves that leave the ground or throw the ball far may be better served by this, by a Blender clip ([[Animation Clip Pipeline]]), or by both. Not decided.
- **Faces.** Nothing here moves a face; the meme's exhale is a face.

## Related

- [[HUSS Animation]] · [[SHOW OFF Moves]] · [[Show-Off Cinematics]]
- [[Animation Lab]] · [[Animation References]] · [[Animation Quality Standards]]
- [[Animation Bible]]
