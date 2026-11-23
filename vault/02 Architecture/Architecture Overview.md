---
area: architecture
status: implemented
updated: 2026-11-23
sources:
  - ServerScriptService/Main.server.luau
  - StarterPlayerScripts/Main.local.luau
  - ReplicatedStorage/Shared/WorldSpec.luau
---
# Architecture Overview

> [!success] Implemented
> Describes the code on `main` as of 2026-11-23.

The diagram is in [[System Map.canvas]]. The file-by-file list is [[Source Map]].

## The one idea to hold on to

**Everything is code.** The Roblox place file is a build artifact: Rojo assembles it from three source folders, and the map, the crowds, the UI and the effects are all created at runtime. Nothing is authored inside Studio, so Git holds the whole game and a fresh clone rebuilds it exactly. See [[Build and Tooling]].

This is also the main thing the visual overhaul changes: authored assets (models, animations) are coming, and they need a home and a pipeline. See [[Blender Asset Pipeline]].

## Three layers

| Layer | Folder | Role |
| --- | --- | --- |
| Shared | `ReplicatedStorage/Shared/` | Data and rules both sides agree on: balance tables, formulas, venue and zone records, world layout, remotes |
| Server | `ServerScriptService/` | The authority: profiles, HUSS validation, show-off payouts, purchases, saving. Also builds the map at start |
| Client | `StarterPlayerScripts/` | Everything seen and heard: input, HUD, character animation, crowds, lighting effects, audio |

## Patterns used throughout

- **Server decides, client shows.** Energy, power, unlocks and payouts are computed on the server. The client predicts energy between updates so taps feel instant, and runs the same formulas to preview a payout. See [[Data and Networking]].
- **The server tags, the client animates.** Map builders create static parts and mark the ones that should move or glow with CollectionService tags and attributes. `WorldFX`, `VenueScene` and `Training` find them on the client and bring them to life. See [[World Building System]].
- **Crowds are visual only.** The server stores, for each person in each crowd, the time until which they stay inspired. Every client builds and animates the same crowd from deterministic slots. See [[Crowd System]].
- **Venues and training zones are data.** A venue or zone is a balance entry plus a geometry record, merged into one record that every system reads. Nothing is special-cased per venue. See [[Venue Unlocks]] and [[Training Zones]].
- **Animation is procedural.** Characters and crowds are posed by code every frame; there are no animation assets. See the [[Animation Bible]].

## Server start-up order

`Main.server.luau` requires the remotes first, then boots each service in this order. A service that fails to boot logs a warning and the rest continue.

1. `WorldBuilder` (builds the whole map, calling `Downtown` and `ClubBuilder`)
2. `DataService`
3. `PartyService`
4. `HussService`
5. `Actions`
6. `ShopService`
7. `RetentionService`
8. `Monetization`
9. `Leaderboards`
10. `DevService` (does nothing outside Studio)
11. `Profiles`, last, because it starts loading players once everything else is listening

## Client start-up order

`Main.local.luau` waits for the game to load and boots, in order: `State`, `VFX`, `Audio`, `Crowd`, `WorldFX`, `CharacterFX`, `VenueScene`, `HussController`, then the UI (`Hud`, `Panels`, `Rewards`, `VenueUI`), `Training`, `ShowOffController`, `Notifications`, `Onboarding`, `Intro`, `DevTools`.

## What a show-off touches

A useful way to see how the pieces connect. This is the path the overhaul's first two priorities run through.

1. The player presses SHOW OFF. `ShowOffController` sends `ShowOffRequest`.
2. `PartyService` checks the stage, the venue list, energy and cooldown, computes the payout with `Formulas.previewShow`, updates which crowd members are inspired, and fires `ShowOff` to every client.
3. On each client, `ShowOffController` has `CharacterFX` play the move from `Moves`, tells `Crowd` to run the reaction wave, and triggers `WorldFX`, `VenueScene`, `VFX` and `Audio` for that venue.
4. The performer also gets the cinematic camera and, at the end, the payout card from `Results`. Spectators get a hype button.

Details: [[Show-Off Cinematics]], [[SHOW OFF Moves]], [[Crowd Choreography]].

## Related

- [[Data and Networking]] for remotes, the profile and replication
- [[Build and Tooling]] for Rojo, the dev scripts and test tools
- [[World Building System]] for how the map is generated
