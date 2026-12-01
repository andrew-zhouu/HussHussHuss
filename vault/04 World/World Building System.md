---
area: world
status: mixed
updated: 2026-12-01
sources:
  - ServerScriptService/Server/WorldBuilder.luau
  - ServerScriptService/Server/Downtown.luau
  - ServerScriptService/Server/ClubBuilder.luau
  - ServerScriptService/Server/BuildKit.luau
  - ReplicatedStorage/Shared/WorldSpec.luau
  - StarterPlayerScripts/Client/WorldFX.luau
---
# World Building System

How the town comes to exist every time the server starts, and the conventions that connect it to the client.

## The pipeline

> [!success] Implemented
> Measured on 2026-11-23: about 3,100 parts built in about 40 to 50 milliseconds.

1. `WorldBuilder.build()` sets up the lighting and creates one `World` model.
2. It builds the ground and Main Street, the court, the party, the surroundings and the leaderboards itself, then calls `Downtown.build` and `ClubBuilder.build`.
3. It adds the spawn point and invisible boundary walls, parents the model to the workspace, and sets a `Ready` attribute.
4. Clients wait for `Ready`, then collect the tagged parts and start animating them.

Nothing is stored in the place file. The world is versioned with the source.

## Where the numbers live

[ReplicatedStorage/Shared/WorldSpec.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/WorldSpec.luau) is the geometry source of truth for both sides: the court, the streets, each venue's stage, dance floor, DJ and music emitter, training-zone rectangles, crowd slots, camera limits and the playable bounds. Builders read it to place things; the server reads it to validate where players are; the client reads it for crowds, audio and effects.

If something moves, it moves in `WorldSpec`, and everything follows.

## BuildKit

[ServerScriptService/Server/BuildKit.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/BuildKit.luau) is the shared toolbox:

- A colour palette.
- Part helpers: blocks, poles, discs, balls, struts between two points, lines painted on the ground.
- `decor`, which marks a part as pure decoration (no collision, no queries, no shadow).
- Lights, single-line and multi-line signs, light beams.
- **Framed helpers:** `BuildKit.framed(cframe)` returns the same helpers bound to a coordinate frame, so a whole building can be written facing one way at the origin and then placed anywhere. The club is built this way.
- Training-zone dressing: `zoneSign` and `zoneCorners`.
- **The show-off stage:** `kit.showStage` builds every venue's pad (on `ui-polish-2` since 2026-12-01): the dark stage, the orange ring glowing round its base, the lit ring and the dark disc on its top, and SHOW OFF across it. Its numbers are `BuildKit.SHOW_STAGE`. A venue's builder gives it the stage's place, its radius, the floor it stands on and where the crowd is, and the words turn to whoever faces that crowd; nothing about the pad is written per venue, so a new venue's cannot come out differently. The ring's top stays under the stage's own top and no two of its faces share a height: level surfaces flickered into dark wedges on the party's stage until 2026-11-30.

## The tag convention

**The server tags; the client animates.** A builder marks a part with `BuildKit.tag(part, name, venueId)`. The optional venue id puts it in that venue's effects group; untagged parts belong to the party.

| Tag | What the client does with it | Handled in |
| --- | --- | --- |
| `DanceTile`, `FloorGlow` | Lit dance floor, on the beat | `WorldFX` |
| `Bulb`, `EqBar`, `SpeakerCone` | String lights, equaliser, speakers pumping | `WorldFX` |
| `DiscoLight`, `DiscoBall`, `PartySpot`, `PartySpotLens`, `Laser` | Moving and colour-changing lights | `WorldFX` |
| `VenueGlow`, `WindowGlow` | Trim and windows that drift in colour and turn orange when locked in | `WorldFX` |
| `StageRing`, `StageBeam` | The show-off stage: bright when usable, dull red when closed | `WorldFX` |
| `Co2Jet`, `ConfettiSource` | Bursts on a show-off's impact | `WorldFX` |
| `PartySign` | A sign whose text swaps when its venue locks in | `WorldFX` |
| `Searchlight`, `Bob`, `FloatModel`, `Silhouette`, `Flicker`, `Chase` | Searchlights, balloons, figures in windows, faulty lamps, chasing chevrons and marquee bulbs | `WorldFX` |
| `GuestList`, `LedWall`, `Marquee` | Per-player venue text and the performer's name in lights | `VenueScene` |
| `ZoneSign`, `ZoneGlow` | Per-player training-zone board and corner marks | `Training` |

Several tags read extra attributes from the part (an index, a phase, a flicker style, a chase group, sign texts).

## Lighting

Night, with Roblox's Future lighting, bloom, an atmosphere and a colour grade, set in `WorldBuilder`. Bright neon blooms strongly against the dark; several signs and lights were dimmed for that reason.

## What changes with authored assets

> [!todo] Planned
> Priority 5 in [[Development Priorities]]. Not designed.

The builders place primitives today. With authored models they would place models instead, and the tag convention can stay exactly as it is: a model's glowing or moving parts get tagged, and the client animates them as before.

> [!question] Open questions
> - Where do imported models live so that Rojo builds them into the place? The plan in `assets/README.md` is Roblox model files under `ReplicatedStorage/Assets/`. That folder does not exist yet, on purpose: creating it changes the built place.
> - Do builders clone models at server start, or does the map move partly into authored files?
> - What is the part and triangle budget for a venue? It needs measuring on a phone.

## Related

- [[Town Overview]]
- [[VFX]]
- [[Blender Asset Pipeline]]
