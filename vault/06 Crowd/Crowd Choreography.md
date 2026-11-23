---
area: crowd
status: mixed
updated: 2026-11-23
sources:
  - StarterPlayerScripts/Client/Crowd.luau
  - StarterPlayerScripts/Client/ShowOffController.luau
  - StarterPlayerScripts/Client/WorldFX.luau
---
# Crowd Choreography

What the crowd does before, during and after a show-off. **Priority 2** in [[Development Priorities]]: the reward for showing off is watching the crowd change, so this is where the joke pays out.

![[03-show-off-crowd.jpg]]

How the crowd is built and driven is in [[Crowd System]]. This note is about the performance.

## The arc of one show-off

> [!success] Implemented

1. **Before:** everyone is partying on the beat, facing wherever they were facing, ignoring the player.
2. **Impact:** the venue's lights burst. If anyone is inspired, the music cuts out for a beat with a record scratch and a gasp.
3. **The wave:** inspired people react one after another, nearest first. Each hops, throws their hands to their head, turns to the performer, and gets a "!" over their head. The performer's counter ticks up with each one.
4. **Conversion:** a moment later each drops into the HUSS stance and starts pumping on the beat. Their drink or glow stick disappears; a small basketball appears.
5. **Aftermath:** the venue's lights and dance floor shift towards orange in proportion to how much of the crowd is HUSSing. Converted people stay that way for a while, then turn back and party again.

## The four pieces Andrew named

### Dance animations

> [!success] Implemented
> Five dance styles for dancers, plus idles for every other role (bar, pool, VIP, DJ, bartender, bouncer, queue, paparazzi, walker). All driven by the venue's tempo.

Limits: stiff six-box figures, small repeating motions, no interaction between neighbours, the same five styles at both venues.

### Reactions

> [!success] Implemented
> One reaction: the hop with hands to the head and a turn, lasting under a second. A bigger hop for people who were already HUSSing.

Limits: everyone reacts the same way. No disbelief, no pointing, no phones coming out, no one resisting. Roles do not react in character (the bouncer hops like everyone else).

### Shockwaves

> [!success] Implemented
> Two things carry the wave: the timing of reactions spreading outward by distance, and expanding rings and bursts on the ground from the move's impact. The venue's lights burst once at impact.

Limits: the visual shockwave and the crowd's reaction are separate systems that happen to share timing. Nothing physically passes through the crowd: no ripple in the dance floor, no bodies leaning away as it passes.

### Transition into HUSSING

> [!success] Implemented
> Shock, then a blend into the HUSS pose over a fraction of a second, props hidden, ball shown, pumping on the beat with every third pump bigger. In a whole-venue lock-in everyone pumps in unison and the extras outside join.

Limits: the change is a blend between two poses. There is no moment of decision: nobody looks at their drink, drops it and locks in.

## What it should become

> [!todo] Planned
> Direction from the founding brief: *"NPCs stop partying, become inspired, and start HUSSING themselves"*, reacting *"dramatically"*, in a way that is *"funny, satisfying, and worth recording."* And from this phase's brief: *"crowd reactions and synchronized animation."* Nothing is designed.

> [!tip] Ideas to evaluate (not agreed)
> - **Figures that can act.** A crowd character with elbows, knees and a face, cheap enough to have about a hundred on screen.
> - **A conversion with beats:** freeze, stare, realise, drop the drink, lock in.
> - **Reactions by role and by toughness.** The easy ones lose it immediately; the DJ and the bouncers hold out, then give in.
> - **A wave you can see:** the dance floor, lights and bodies respond as it passes, in one system.
> - **Unison that looks choreographed** when a whole venue locks in, not merely phase-aligned.
> - **Venue character:** the club's crowd moves differently from the house party's.

> [!question] Open questions
> - **What is a crowd figure?** Options include keeping anchored parts with more joints, skinned meshes with a shared skeleton, or real rigs with animation tracks. Each has a very different cost for a hundred figures. This needs a measured prototype before anything else is designed.
> - **How many figures can be detailed at once?** Possibly full detail near the stage and simple figures at the back.
> - **Do reactions need the server?** Today the server only knows who is inspired and until when. Richer choreography might need to stay purely client-side to keep that true.
> - **How is unison authored?** One animation played in step, or code as today.

## Constraints to keep

- Crowds stay deterministic per slot, so every player sees the same person in the same place.
- The server keeps tracking only inspired-until times.
- The reaction must still finish before the move ends, and still scale from a handful of people to the whole venue.
- Frame-time cost is measured before and after. See [[Evaluation Criteria]].

## Related

- [[Crowd System]]
- [[Show-Off Cinematics]]
- [[SHOW OFF Moves]]
- [[Animation Quality Standards]]
