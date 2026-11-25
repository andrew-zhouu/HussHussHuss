---
area: crowd
status: implemented
updated: 2026-11-24
sources:
  - StarterPlayerScripts/Client/Crowd.luau
  - StarterPlayerScripts/Client/CrowdClips.luau
  - ReplicatedStorage/Shared/WorldSpec.luau
  - ServerScriptService/Server/PartyService.luau
---
# Crowd System

> [!success] Implemented
> How the crowds are built and animated today. Verified in Studio at both venues, including a whole-venue lock-in. What they perform during a show-off, and what we want next, is in [[Crowd Choreography]]. The watching, the reaction clips and the beat sync described here were added on the `visual-overhaul` branch on 2026-11-23 and seen in Studio recordings.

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
| **party** | Their own thing, on the venue's beat. Dancers use one of five dance styles (fist pump, two-step, hands in the air, twist, side-to-side with a point). Others nod along with a drink, lounge on a sofa, mix a drink, DJ, stand guard with arms crossed, shuffle in line, or hold a camera. Two things can be layered on top while a show-off is on: **watching** (the dance fades, the body turns to the stage, the head follows the performer) and a **flinch** as the shockwave passes someone it did not convert |
| **shock** | About a second: one of five reaction clips, turning to face the performer, a "!" over the head. Seated people do the older hop with hands to the head |
| **huss** | Wide stance, forward lean, arms pumping once per beat with a sharp exhale and a slow recovery. Every third pump is the big one. Props vanish and the little basketball appears |

When their time runs out they turn back to where they were facing and go back to partying.

## Reaction clips

[StarterPlayerScripts/Client/CrowdClips.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/CrowdClips.luau) holds the reactions as keys over time on the same handful of pose numbers, plus a step back from the stage. They are typed in by hand; they did not come through Blender, because a figure has no skeleton to animate there. A channel a clip does not mention is left to whatever the figure was doing. Each person is given one reaction, a mirror flag and a way of watching from their slot's seed when they are built, so every client sees the same person do the same thing. Every reaction that converts someone ends in the HUSS stance.

## The reaction wave

A show-off gives the crowd a script (`Crowd.onShowOff`): when to start watching, when the big moment lands, the performer's HUSS beats, optionally a shockwave, and a way to ask where the performer is. From it each person gets three times: when they start watching (nearest first, spread out by their seed), when the wave reaches them, and when they stop watching.

- With a shockwave, the wave reaches a person when its front does: distance along the floor from its origin, divided by its speed.
- Without one, reactions spread over the rest of the move by **distance from the performer**, so they finish before the move does.

Inspired people react and convert. People in range who are not inspired flinch and keep watching a little longer. People who were already HUSSing get a hop and a "!!" instead.

## In step, or not

- Each person normally pumps on the beat with their own phase offset, so the crowd looks loose.
- **Since the sound pass of 2026-11-24 (on the `vfx-sfx` branch) the converted pump roughly together:** each one's offset is scaled down (`Crowd.HUSS_LOOSENESS`), so a converted crowd reads as one chant while still looking like people. The chant itself, one sound event per beat whatever the crowd's size, is in [[Sound System]]. Seen in Studio recordings, not yet judged by Andrew.
- **Right after a show-off, the converted pump on the performer's own three beats,** all together, and hold coiled in between. Then they go back to the venue's beat.
- When the whole venue is locked in, the offsets are dropped and **everyone pumps in unison**, and the ambient extras join.
- The beat comes from the venue's `bpm` and the shared server clock, so every client sees the same pump at the same moment, and it matches that venue's music.

## Out of the camera's way

While the player's own cinematic is running (`Crowd.clearCamera`), any figure standing within a few studs of the camera is hidden for that client only, so nobody fills the lens.

## Performance

- A crowd near the camera updates every frame; farther ones update every second, fourth or eighth frame.
- If the frame rate drops below about forty frames a second, everything halves again.
- Breath puffs and text pops only appear near the camera.

> [!success] Measured on 2026-11-23, Studio, both crowds present
> Before the watching and reaction clips were added, the crowd update took roughly one to two milliseconds a frame. After: about 1.5 with everyone partying, 1.6 during a show-off's cinematic, and 2.6 with a converted crowd pumping. No measurement of a pumping crowd was taken before the change, so that last figure has nothing to be compared with. This is script cost on one PC in Studio, not a frame rate on a phone. See [[Playtest Log]].

## What the overhaul inherits

- **Kept for free:** deterministic slots, server-side inspired times, the wave schedule, beat sync, level of detail.
- **In the way:** figures have no joints to animate. The reactions added in this phase are as much as six boxes can say; anything beyond stiff limbs needs a different kind of figure. See [[Crowd Choreography]].

## Related

- [[Crowd Choreography]]
- [[Sound System]] for the chant, its mix, the conversion wave's sound and sparks, and the audience's reactions (CrowdReact: guests calling out as they turn, cheers by the size of the moment, confetti, hype). Since 2026-11-24 the chant can take its voices from guests still in their moment of shock (`Crowd.chantSpots` with `turning`), and the sound lab counts the crowd's states (`Crowd.stateCounts`).
- [[The Party]] and [[OVERTIME]] for who stands where
- [[Animation Bible]]
