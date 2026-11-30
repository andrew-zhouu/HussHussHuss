---
area: ui-vfx-sfx
status: idea
updated: 2026-11-30
---
# Polish Backlog

One place to collect polish ideas for UI, VFX, SFX and camera feedback so they are not lost and not mistaken for commitments.

> [!tip] Everything here is an idea
> Nothing on this page is agreed or scheduled. An item becomes real when Andrew picks it, it gets an entry in [[Decision Log]], and it moves to the note for its area under a Planned heading. Items are ordered by the [[Development Priorities]] they serve, not by importance within a group.

## How to add an item

One line: what, why it would help, and where it came from (a playtest, a reference, a limitation observed in the code). Link the note that describes the current state.

## Priority 1: show-off

- A camera plan per move instead of one for all. Source: limitation in [[Show-Off Cinematics]].
- A held final pose and a beat of slow motion at impact. Source: [[Camera Feedback]].
- A lighter cinematic for spectators. Source: [[Show-Off Cinematics]].
- A skip or short version after many repeats. Source: over a hundred show-offs per run, [[Balancing]].

## Priority 2: crowd

- Reactions that differ by role and toughness. Source: [[Crowd Choreography]].
- A visible ripple through the floor and lights as the wave passes. Source: [[Crowd Choreography]].
- Choreographed unison for a whole-venue lock-in. Source: [[Crowd Choreography]].

## Priority 3: HUSSing

- Visible breathing and a hand that meets the ball. Source: [[HUSS Animation]].
- Intensity tiers tied to progress. Source: founding brief, "increasingly powerful and visually ridiculous".
- Connect the lock-in spark streaks that are built but never triggered. Source: [[Known Issues]].
- Give other players' HUSSing the third-beat accent. Source: [[HUSS Animation]].

## Priority 4: UI

- Done in the UI overhaul (2026-11-24, on `main` since 2026-11-29): the older panels re-skinned, illustrated icons in place of emoji, a currency treatment for HUSS Energy and HUSS Power. See [[UI Design System]].
- A store that looks like a store, with a featured offer, before any pass or product goes live. Source: [[UI References]].
- The last emoji in UI text replaced with icons. Source: [[Known Issues]].
- The onboarding arrow, the intro card and the VENUES panel's cards in the new style. Source: [[Known Issues]].
- Sound for the new UI: hover, press and banner stingers matched to the look ([[SFX and Music]]). Source: the UI overhaul, 2026-11-24.

## Priority 4: VFX

- Original particle art. Source: [[VFX]].
- A signature look for the HUSS breath. Source: [[VFX]].
- An effect for the lock-in meter filling. Source: [[Training Zones]]. Partly answered on `vfx-sfx` (2026-11-24): the HUSS's momentum light and sparks follow the meter ([[Sound System]]); the streaks `CharacterFX` builds for it are still never switched on ([[Known Issues]]).

## Priority 4: SFX

- An original recorded HUSS for the voice slot. The system is ready: a recording replaces a text-to-speech take as data and lines up by itself ([[Sound System]]). Source: Andrew, 2026-11-24.
- Remove or use the sounds that are defined but never played. Source: [[SFX and Music]].
- A mixing pass by ear, with the sound lab. Source: [[Verification Status]].
- Music that follows the HUSSing. Source: Andrew, 2026-11-24 ("later").

## Priority 4: camera

- Hit-stop on impact; directional kick. Source: [[Camera Feedback]].
- Done on `vfx-sfx` (2026-11-24, on `main` since 2026-11-29; not yet judged by Andrew, [[Verification Status]]): a comfort setting for shake and flashes, Reduce Effects ([[VFX]]).
- Keep the performer and the ball in frame in the procedural moves' cinematic (no venue sign filling the screen). Source: [[Known Issues]].

## Priority 5: environment and models

- Authored models for the hero pieces first: the hoop, the stage, the DJ booths. Source: [[Town Overview]].
- Transformations and balls as real assets. Source: [[LOCK IN]], [[HUSS Animation]].

## Parked

Things raised and deliberately not being worked on in this phase:

- A third venue and training zone. See [[Known Issues]] for the pacing wall they would address.
- Fast travel. See [[Venue Unlocks]].
- Making game passes and products live. Needs Andrew.
