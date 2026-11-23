---
area: ui-vfx-sfx
status: mixed
updated: 2026-11-23
sources:
  - StarterPlayerScripts/Client/VFX.luau
  - StarterPlayerScripts/Client/WorldFX.luau
  - StarterPlayerScripts/Client/Moves.luau
  - ServerScriptService/Server/Cosmetics.luau
---
# VFX

Visual effects: the one-shot effects around actions, and the lights and motion that make the venues feel alive. Part of priority 4 in [[Development Priorities]].

## One-shot effects

> [!success] Implemented
> In [StarterPlayerScripts/Client/VFX.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/VFX.luau). Local to each client and self-cleaning.

| Effect | What it is | Used for |
| --- | --- | --- |
| `ring` | A shockwave expanding on the ground | Impacts, move cues, the third HUSS, walking into a training zone |
| `blast` | An expanding translucent sphere | Big impacts |
| `pillar` | A column of light | The largest moves |
| `burst` | A puff of particles (smoke, sparks, fire, squares) | Dust, sparks, impact debris |
| `lightPop` | A brief point light | Impacts |
| `flash` | A full-screen brightness and tint pulse | Impacts, rank-ups, venue events |
| `shake`, `fovPunch` | Camera feedback | See [[Camera Feedback]] |

**Everything is made from four built-in particle textures** (sparkles, smoke, fire, a square) and primitive parts. There is no custom effect art.

## Effects owned by moves

Each show-off move lists its own cues and shares one impact routine that scales with the move's number. See [[SHOW OFF Moves]]. A few moves build bespoke effects on the spot: the tornado's dust devil, the meteor's crater, the galaxy's planets.

## The living venues

> [!success] Implemented
> In [StarterPlayerScripts/Client/WorldFX.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/WorldFX.luau).

The server builds static parts and tags the ones that should move or glow. On the client they are gathered into **one effects group per venue** and animated:

- Dance-floor tiles, string-light bulbs, equaliser bars and speaker cones on the beat.
- Disco lights, a mirror ball, sweeping spotlights, lasers, glowing trim and windows.
- CO2 jets, confetti, a stage ring and beam, a glow under the floor.
- Signs that swap their text when the venue locks in.
- Not tied to a venue: searchlights, bobbing balloons, silhouettes in windows, flickering lamps, the pavement chevrons that chase towards the club, fireworks.

**Each group shifts from its own colours towards "locked in" orange** as more of its crowd starts HUSSing, so the whole venue visibly turns. A show-off's impact makes the group burst. Distant venues update less often.

The stage ring also tells the player something: bright when they could show off right now, dull red while the stage is closed to them.

The full list of tags and what sets them is in [[World Building System]].

## On characters

> [!success] Implemented
> Breath puffs, ball trails and lights, rank auras (in `CharacterFX`), LOCK IN transformations (in `Cosmetics`), overhead "HUSS" pops. See [[HUSS Animation]] and [[LOCK IN]].

## Screen and grade

Set once: Future lighting, bloom, a night atmosphere and a colour grade on the server; a light depth-of-field haze on the client.

## Limitations

> [!success] Observed

- A small vocabulary. Most effects are rings, smoke and sparks in different sizes and colours, so big moments differ in scale more than in character.
- Stock textures only.
- Effects are fired by time, not by contact: a ring appears when the clock says so, whether or not the ball looks like it has landed.
- Bright neon blooms easily at night; several parts were dimmed during the venue build for that reason.

## What it should become

> [!todo] Planned
> Part of the dedicated UI, VFX and SFX work. Nothing is designed.

> [!tip] Ideas to evaluate (not agreed)
> - Original particle textures and flipbooks, so each move has its own look.
> - Effects driven by markers in authored animations.
> - A visual language for "HUSS": one recognisable shape for the breath that scales from a puff to something absurd.
> - A distinct effect for the lock-in meter filling.

Proposals collect in [[Polish Backlog]].

## Related

- [[Camera Feedback]]
- [[SFX and Music]]
- [[World Building System]]
