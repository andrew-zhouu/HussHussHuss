---
area: crowd
status: implemented
updated: 2026-11-23
sources:
  - StarterPlayerScripts/Client/Crowd.luau
  - ReplicatedStorage/Shared/WorldSpec.luau
  - ServerScriptService/Server/PartyService.luau
---
# Crowd System

> [!success] Implemented
> How the crowds are built and animated today. Verified in Studio at both venues, including a whole-venue lock-in. What we want them to do next is in [[Crowd Choreography]].

## The division of labour

- **The server** knows nothing about how a crowd looks. For each person in each venue's crowd it stores one number: the server time until which they stay inspired. `PartyService` updates those when someone shows off.
- **Every client** builds the same crowd from the same deterministic slots in `WorldSpec` and animates it locally in [StarterPlayerScripts/Client/Crowd.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Crowd.luau).

So the crowd costs the server almost nothing, and all of its animation is ours to change on the client.

## Who is in a crowd

- **Guests:** the people a show-off can convert, in order of how hard they are to impress. Their slots come from `WorldSpec.getNpcSlots(venue)`.
- **Ambient extras:** the line outside the club and the paparazzi. They cannot be converted and only join in when the whole venue is locked in.
- **Walkers:** a few people walking along Main Street to the club. Scenery only.

Each slot has a **kind** (what they are doing: dancer, at the bar, by the pool, VIP, DJ, bartender, bouncer, in the queue, paparazzi, walker) and a **look** (how they are dressed: party, club, VIP, bouncer, bartender, DJ).

## What a figure is

A classic blocky character made of **six anchored parts**: head, torso, two arms, two legs. Colours, size, hair, hats, shades and props (cups, glow sticks, phones, cameras, a cocktail shaker) are picked from the slot's seed, so every client builds the same person. Each also carries a small basketball that appears when they lock in, a breath emitter, and can show a short text pop over their head.

There is no rig, no skeleton and no Humanoid.

## How a figure moves

A pose is a small set of numbers: a bounce, a lean, a twist, a sway, head pitch and yaw, two rotations for each arm, one for each leg, a stance width and a sideways step. Code turns those into positions for the six parts, and each crowd is moved with one bulk update per frame.

Arms and legs are single rigid boxes: **no elbows, no knees, no hands.**

## Three states

| State | What they do |
| --- | --- |
| **party** | Their own thing, on the venue's beat. Dancers use one of five dance styles (fist pump, two-step, hands in the air, twist, side-to-side with a point). Others nod along with a drink, lounge on a sofa, mix a drink, DJ, stand guard with arms crossed, shuffle in line, or hold a camera |
| **shock** | For under a second: a hop up and back with hands to the head, turning to face the performer, a "!" over the head |
| **huss** | Wide stance, forward lean, arms pumping once per beat with a sharp exhale and a slow recovery. Every third pump is the big one. Props vanish and the little basketball appears |

When their time runs out they turn back to where they were facing and go back to partying.

## The reaction wave

When a show-off's impact lands, each person it inspired is scheduled to react at a time that grows with their **distance from the performer**, so the reaction spreads outward from the stage and finishes before the move does. People who were already HUSSing get a second, bigger hop and a "!!" instead.

## In step, or not

- Each person normally pumps on the beat with their own phase offset, so the crowd looks loose.
- When the whole venue is locked in, the offsets are dropped and **everyone pumps in unison**, and the ambient extras join.
- The beat comes from the venue's `bpm` and the shared server clock, so every client sees the same pump at the same moment, and it matches that venue's music.

## Performance

- A crowd near the camera updates every frame; farther ones update every second, fourth or eighth frame.
- If the frame rate drops below about forty frames a second, everything halves again.
- Breath puffs and text pops only appear near the camera.

> [!success] Measured on 2026-11-23, Studio, both crowds present
> The crowd update took roughly one to two milliseconds a frame. Studio was capped at 15 frames a second by an unfocused window, so this is script cost, not a real frame rate. See [[Playtest Log]].

## What the overhaul inherits

- **Kept for free:** deterministic slots, server-side inspired times, the wave schedule, beat sync, level of detail.
- **In the way:** figures have no joints to animate. Anything beyond stiff limbs needs a different kind of figure. See [[Crowd Choreography]].

## Related

- [[Crowd Choreography]]
- [[The Party]] and [[OVERTIME]] for who stands where
- [[Animation Bible]]
