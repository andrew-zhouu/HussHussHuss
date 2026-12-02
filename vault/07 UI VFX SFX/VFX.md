---
area: ui-vfx-sfx
status: mixed
updated: 2026-12-01
sources:
  - StarterPlayerScripts/Client/VFX.luau
  - StarterPlayerScripts/Client/HussFeel.luau
  - StarterPlayerScripts/Client/ShowFeel.luau
  - StarterPlayerScripts/Client/WorldFX.luau
  - StarterPlayerScripts/Client/Moves.luau
  - StarterPlayerScripts/Client/CharacterFX.luau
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
| `wave` | A low ring that crosses the floor at a set speed, out to a set distance | The Windmill Dunk's shockwave: the crowd reacts as it reaches them |
| `crater` | A glowing disc on the floor that cools and fades | Where the Windmill Dunk's ball lands |
| `grade` | The whole picture's contrast, saturation and brightness, eased to a value and back | The hang at the top of the Windmill Dunk goes quiet and grey; colour snaps back with the hit |
| `shake`, `jolt`, `fovPunch` | Camera feedback | See [[Camera Feedback]] |

`wave`, `crater`, `grade` and `jolt` were added on the `visual-overhaul` branch on 2026-11-23 for the Windmill Dunk and seen in Studio recordings.

**Reduce Effects** (SETTINGS, on the `vfx-sfx` branch since 2026-11-24): with it on, `shake`, `jolt`, `fovPunch` and `flash` are cut to the same comfort level as Roblox's own Reduce Motion (which is still followed on its own), and every `burst`, and the new pooled effects below, make fewer particles (`VFX.density`). Toggled in Studio and seen to switch; how much calmer it looks has not been compared side by side.

**Everything is made from four built-in particle textures** (sparkles, smoke, fire, a square) and primitive parts. There is no custom effect art.

## The HUSS

> [!success] Implemented on the `vfx-sfx` branch, 2026-11-24 (merged into `main` on 2026-11-29)
> In [StarterPlayerScripts/Client/HussFeel.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/HussFeel.luau). Seen in Studio recordings (`review/vfx-sfx/`), not yet by Andrew.

Where the ball meets the floor: a ring of light flat on the floor, white turning cyan with momentum, and a low puff of dust. On the third beat a wider gold ring (orange once locked in), sparks from charging up, and a blink of a star where it lands once locked in. Around the player a light gathers with momentum and pulses on each beat, cyan to gold to orange. When the tank fills, a gold ring at the feet. Nothing on the floor during a show-off: the move owns the picture.

It is all **pooled**: one invisible part with a few emitters that moves to where the ball lands, and one light on the player, instead of new parts for every effect. It replaces the old third-beat ring (a large flat gold disc), which comes back with the classic switch ([[Sound System]]).

Two older layers were thinned **when HUSSing fast** (held, or tapped faster than about four a second): the breath puff emits fewer particles, and the floating HUSS words go sooner and the first two of each three are smaller, so about two are on screen instead of four ([[HUD and Panels]]).

## Effects owned by moves

Each procedural show-off move lists its own cues and shares one impact routine that scales with the move's number. See [[SHOW OFF Moves]]. A few moves build bespoke effects on the spot: the tornado's dust devil, the meteor's crater, the galaxy's planets.

> [!success] Changed on the `vfx-sfx` branch, 2026-11-24 (merged into `main` on 2026-11-29)
> - **The ball's trail is each move's own:** its colour, and a length that grows with the move's family, from a street move's quick snap to the sky moves' long arcs (`trail` on each move in `Moves.luau`). The ball's own look comes back when the move ends.
> - **The Meteor Dunk's ball catches fire** for the first half of the move.
> - **The Spin Cycle throws a small ring of air** at its feet as it turns.
> - **No white-out:** the shared impact's screen flash is now a tint of the move's colour, capped low (it reached half the screen's brightness on the biggest moves), and Ascension's full white flash is gone, replaced by a big light in the move's colour.
> - **Converted guests throw a few sparks** where they stand as the wave reaches them ([[Sound System]]).
>
> Seen in Studio recordings. The trail and the fire are hard to see at the 15 frames a second Studio records in the background, and on the procedural moves the camera is too far from the ball to show them ([[Known Issues]]).

> [!success] Implemented on the `visual-overhaul` branch, 2026-11-23 (merged into `main` on 2026-11-29)
> A move played from a clip does not use the shared impact. Its effects hang off **named events on its own timeline**, which are markers set in Blender next to the keys ([[Animation Clip Pipeline]]): the Windmill Dunk has dust where the ball is pounded, a ring where he takes off, and at the impact a crater, two tight rings, the wave, sparks that go up and away, a thin pillar along the line the ball leaves on, and a light. Each is placed where the clip puts the ball or the feet, so an effect appears where the contact is. The impact was redesigned around one rule: the landing pose is the picture, so nothing may cover it and nothing may white the frame out. The shared impact did both.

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

## Confetti for the big moments

> [!success] Implemented on the `vfx-sfx` branch, 2026-11-24 (merged into `main` on 2026-11-29)
> In [CrowdReact.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/CrowdReact.luau); seen in Studio recordings ([[Playtest Log]]). Not yet judged by Andrew.

The party's confetti above the dance floor only drifts down slowly, so a show-off's impact read as a gentle fall from the ceiling. The audience pass ([[Sound System]]) adds bursts that fly. Each is the engine's square particle in five colours. Each piece flutters (its squash flips back and forth over its life) and has a size of its own.

- **Cannons** at the front corners of a venue's stage throw confetti up and out over the crowd. Their size follows the moment:

  | Moment | Pieces per cannon |
  | --- | --- |
  | A few guests turned | 14 |
  | About half | 45 |
  | Most | 80 |
  | Everyone | 80 at the impact, then two volleys (120 and 70) as the last guest turns |
  | An ovation | 40 |
  | Every fourth chant cycle while locked in | 22 |

- **Puffs** at a guest: one for every seventh guest who turns, five at most.
- **A fountain** at the player's feet when the tank fills, mostly gold, landing with the big HUSS. Seen at first barely clearing the player's head, so it was thrown higher: about the height of the stage's arch.

Ordinary HUSSing throws none. **HUSS POP-UPS** (SETTINGS, on `ui-polish-2` since 2026-11-30): off, a HUSS's floating word and number are not shown and the rings and sparks where the ball meets the floor are not thrown; the dust and every sound stay. What the switch covers is one table, `VFX.HUSS_POPUPS`, read through `VFX.popup(kind)`; show-offs, the crowd and announcements do not ask it ([[HUD and Panels]], [[Decision Log]]). Whatever the switch says, no more than `VFX.HUSS_POP_LIMIT` of the player's own floating words and numbers are on screen at once (since 2026-12-01). Reduce Effects thins every burst (`VFX.count`), and nothing is thrown while the lab has effects off.

## On characters

> [!success] Implemented
> Breath puffs, ball trails and lights, rank auras (in `CharacterFX`), LOCK IN transformations (in `Cosmetics`), overhead "HUSS" pops. See [[HUSS Animation]] and [[LOCK IN]]. The momentum light and contact effects are HussFeel's (above).

While a clip plays, `CharacterFX` also lights the performer for whoever is watching: a key light on the side each client sees, and for the Windmill Dunk a disc of light behind the flight. See [[Show-Off Cinematics]]. The ball's trail tapers to a point.

## Screen and grade

Set once: Future lighting, bloom, a night atmosphere and a colour grade on the server; a light depth-of-field haze on the client.

## Limitations

> [!success] Observed

- A small vocabulary. Most effects are rings, smoke and sparks in different sizes and colours, so big moments differ in scale more than in character.
- Stock textures only.
- In the procedural moves, effects are fired by time, not by contact: a ring appears when the clock says so, whether or not the ball looks like it has landed. A clip's events sit on the frame of the contact.
- Bright neon blooms easily at night; several parts were dimmed during the venue build for that reason.

## What it should become

> [!todo] Planned
> Part of the dedicated UI, VFX and SFX work. Nothing is designed.

> [!tip] Ideas to evaluate (not agreed)
> - Original particle textures and flipbooks, so each move has its own look.
> - A visual language for "HUSS": one recognisable shape for the breath that scales from a puff to something absurd.
> - A distinct effect for the lock-in meter filling.

Proposals collect in [[Polish Backlog]].

## Related

- [[Camera Feedback]]
- [[SFX and Music]] and [[Sound System]]
- [[World Building System]]
