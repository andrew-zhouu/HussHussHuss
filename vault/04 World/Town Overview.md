---
area: world
status: implemented
updated: 2026-11-23
sources:
  - ReplicatedStorage/Shared/WorldSpec.luau
  - ServerScriptService/Server/WorldBuilder.luau
  - ServerScriptService/Server/Downtown.luau
  - ServerScriptService/Server/ClubBuilder.luau
---
# Town Overview

> [!success] Implemented
> One connected town, built from code at server start. Walked end to end by the scripted playtest; the walk from the party to the club took about 18 seconds. See [[Playtest Log]].

The diagram is in [[Town Map.canvas]].

## The layout

It is always night. The player spawns on the [[Lonely Court]] facing the party.

```
                (roadworks: future venue)
                          |
 [ Lonely Court ]         |
        |            Buzzer Boulevard
 == Main Street ==========+==== forecourt ==[ OVERTIME ]--[ alley court ]
        |          shops, diner, arcade     |
   [ The Party ]                            |
                                   (roadworks: future venue)
```

- **[[Lonely Court]]** at the origin: the starting training zone.
- **Main Street** runs east to west between the court and the party. See [[Main Street and Buzzer Boulevard]].
- **[[The Party]]** is straight across the street from the court: venue 1.
- Follow Main Street east past the shops and it ends at **Buzzer Boulevard**, with **[[OVERTIME]]** straight across: venue 2. Its marquee and searchlights are visible from the party's gate.
- The boulevard continues north and south to roadworks. That is where future venues go.

Exact positions are in [ReplicatedStorage/Shared/WorldSpec.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/WorldSpec.luau).

## Principles Andrew set

- **One cohesive town.** New places extend the existing streets; nothing is reorganised or teleported to.
- **Walk everywhere.** Fast travel is a later convenience, not the main way around.
- **Nothing is physically locked.** Progression gates performing and bonuses, never access. See [[Venue Unlocks]].
- **Fewer, better-developed locations** over many unfinished ones.
- **The contrast tells the story:** a dark, empty court against a bright, loud party.

## Finding your way

> [!success] Implemented

A billboard on the mart's roof visible from the court, a signpost at the party's gate, chevrons in the pavement that light up in sequence towards the club, banners on the lamps, and people walking that way. The HUD adds a marker when the player asks to be guided; see [[HUD and Panels]].

## Edges of the world

Invisible walls close the playable area, and the roadworks have fences with blockers behind them. The backdrop is a skyline of dark blocks and a crane.

## How it looks today, and why that changes

> [!success] Implemented, procedural
> Roughly three thousand primitive parts, built in well under a second, lit with Roblox's Future lighting, bloom and a night atmosphere. No meshes, no textures beyond built-in materials.

> [!todo] Planned
> Environment and model improvements are priority 5 in [[Development Priorities]]: authored models through the [[Blender Asset Pipeline]]. Nothing is designed yet. The layout and the venue records stay; what replaces the primitives is open.

Screenshots of the current state: [[Baseline Screenshots]].

## Notes in this area

- [[Lonely Court]]
- [[The Party]]
- [[OVERTIME]]
- [[Main Street and Buzzer Boulevard]]
- [[World Building System]]
