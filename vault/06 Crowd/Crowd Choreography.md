---
area: crowd
status: mixed
updated: 2026-11-30
sources:
  - StarterPlayerScripts/Client/Crowd.luau
  - StarterPlayerScripts/Client/CrowdClips.luau
  - StarterPlayerScripts/Client/ShowOffController.luau
  - StarterPlayerScripts/Client/Moves.luau
  - StarterPlayerScripts/Client/WorldFX.luau
---
# Crowd Choreography

What the crowd does before, during and after a show-off. **Priority 2** in [[Development Priorities]]: the reward for showing off is watching the crowd change, so this is where the joke pays out.

![[03-show-off-crowd.jpg]]

How the crowd is built and driven is in [[Crowd System]]. This note is about the performance.

## The arc of one show-off

> [!success] Implemented on the `visual-overhaul` branch, 2026-11-23 (merged into `main` on 2026-11-29)
> Seen in Studio recordings at both venues, from the cinematic's cameras and from a camera placed on the stage looking out. It applies to every move; the Windmill Dunk adds a shockwave of its own. Judged from frames, not yet by a person at full speed.

![[22-windmill-dunk-crowd.jpg]]

*Six moments of one show-off, seen from the stage: partying; watching the jump; the wave reaching the front; the reactions spreading; nearly everyone gone; HUSSing together.*

1. **Before:** everyone is partying on the beat, facing wherever they were facing, ignoring the player.
2. **They notice.** A moment into the move, nearest first and never all on the same frame, people stop what they were doing and turn to the stage. Their dance dies down and their heads find the performer and follow them, up into the air if that is where they go. Each has one of four ways of standing there: pointing, hands to the head when the performer is far above, leaning in, or simply stopped mid-move. This includes people the show-off will not convert.
3. **Impact:** the venue's lights burst. If anyone is inspired, the music cuts out for a beat with a record scratch and a gasp.
4. **The wave reaches them.** One by one, as it arrives, each inspired person goes off with their own reaction and gets a "!" over their head; the performer's counter ticks up with each. People the show-off did not reach still flinch as it passes, then go back to their evening.
5. **Conversion:** each reaction ends in the HUSS stance. Their drink or glow stick disappears; a small basketball appears.
6. **HUSS, together:** everyone converted so far pumps on the performer's own three beats, in step with them, the third one biggest. Afterwards they go back to pumping on the venue's beat.
7. **Aftermath:** the venue's lights and dance floor shift towards orange in proportion to how much of the crowd is HUSSing. Converted people stay that way for a while, then turn back and party again.

## How a move directs the crowd

A show-off hands the crowd a small script (`Crowd.onShowOff`, built by `Moves.crowdScript` and `ShowOffController`):

- **when to start watching,**
- **when the big moment lands,**
- **the performer's three HUSS beats,**
- **optionally a shockwave:** a point on the floor and a speed. Each person reacts when the front reaches them.
- **where the performer is,** so heads can follow.

A procedural move uses the shared timings and has no shockwave: its reactions spread outward over the rest of the move by distance, as they always did. A clip takes all of it from its own events. The Windmill Dunk's wave starts where the ball hits the floor, and the ring that crosses the floor ([[VFX]]) is drawn from the same point at the same speed, so what is seen passing is what people react to.

## The pieces Andrew named

### Dance animations

> [!success] Implemented
> Five dance styles for dancers, plus idles for every other role (bar, pool, VIP, DJ, bartender, bouncer, queue, paparazzi, walker). All driven by the venue's tempo. Unchanged by this work.

Limits: stiff six-box figures, small repeating motions, no interaction between neighbours, the same five styles at both venues.

### Noticing and watching

> [!success] Implemented on the `visual-overhaul` branch, 2026-11-23 (merged into `main` on 2026-11-29)
> Described above. Four stances, picked per person from their seed, so the same person always watches the same way.

Limits: watching is a blend on top of whatever they were doing, not an animation of deciding to look. Nobody nudges a neighbour.

### Reactions

> [!success] Implemented on the `visual-overhaul` branch, 2026-11-23 (merged into `main` on 2026-11-29)
> Five reactions for the people a show-off converts, in [StarterPlayerScripts/Client/CrowdClips.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/CrowdClips.luau): knocked back a step with arms wheeling; straight up with both arms; hands to the head, staggering; ducking and coming up; pointing and jumping. Each person has one, mirrored for half of them and played larger near the stage. Plus a flinch for people who are not converted. People who were already HUSSing get the old bigger hop and a "!!".

Limits: everyone still reacts within the same second or so of the wave reaching them. No disbelief that lasts, no phones coming out, no one resisting. Roles do not react in character: the bouncer has the same five reactions as everyone else. Seated people keep the old hop.

### Shockwaves

> [!success] Implemented on the `visual-overhaul` branch, 2026-11-23 (merged into `main` on 2026-11-29)
> For a move that declares one, the wave on the floor and the crowd's timing are the same thing: one origin, one speed.

Limits: only the Windmill Dunk declares one. The dance floor and the lights do not respond as it passes; the venue's lights still burst once at impact.

### Transition into HUSSING

> [!success] Implemented on the `visual-overhaul` branch, 2026-11-23 (merged into `main` on 2026-11-29)
> Every converting reaction is drawn to end in the HUSS stance, so there is no blend between two unrelated poses. Then the converted pump on the performer's beats. In a whole-venue lock-in everyone pumps in unison and the extras outside join, as before.

Limits: there is still no moment of decision. Nobody looks at their drink, drops it and locks in.

## In the cinematic

The Windmill Dunk gives the crowd a shot of its own: the camera sits on the stage at the performer's shoulder and looks out as the wave goes through them ([[Show-Off Cinematics]]). Before that shot existed the whole reaction was a row of dots behind the performer.

## What it should become

> [!todo] Planned
> Direction from the founding brief: *"NPCs stop partying, become inspired, and start HUSSING themselves"*, reacting *"dramatically"*, in a way that is *"funny, satisfying, and worth recording."* The timing and the variety are in. The figures themselves are the limit now.

> [!tip] Ideas to evaluate (not agreed)
> - **Figures that can act.** A crowd character with elbows, knees and a face, cheap enough to have about a hundred on screen.
> - **A conversion with beats:** freeze, stare, realise, drop the drink, lock in.
> - **Reactions by role and by toughness.** The easy ones lose it immediately; the DJ and the bouncers hold out, then give in.
> - **The venue responds to the wave:** dance-floor tiles and lights ripple as it passes.
> - **Venue character:** the club's crowd moves differently from the house party's.
> - **A shockwave for every big move,** each with its own shape.

> [!question] Open questions
> - **What is a crowd figure?** Options include keeping anchored parts with more joints, skinned meshes with a shared skeleton, or real rigs with animation tracks. Each has a very different cost for a hundred figures. This needs a measured prototype before anything else is designed.
> - **How many figures can be detailed at once?** Possibly full detail near the stage and simple figures at the back.
> - **Should crowd reactions be authored in Blender** like the performer's moves? Today they are a few keys typed into a Luau table, which is enough for six boxes and would not be for a figure with joints.

## Constraints to keep

- Crowds stay deterministic per slot, so every player sees the same person in the same place doing the same thing.
- The server keeps tracking only inspired-until times. Everything in this note is client-side.
- The reaction must still finish before the move ends, and still scale from a handful of people to the whole venue.
- Frame-time cost is measured before and after. See [[Evaluation Criteria]] and the figures in [[Crowd System]].

## Related

- [[Crowd System]]
- [[Show-Off Cinematics]]
- [[SHOW OFF Moves]]
- [[Animation Quality Standards]]
