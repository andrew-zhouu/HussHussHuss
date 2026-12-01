---
area: world
status: implemented
updated: 2026-12-01
sources:
  - ServerScriptService/Server/WorldBuilder.luau
  - ReplicatedStorage/Shared/WorldSpec.luau
  - ReplicatedStorage/Shared/Config.luau
---
# The Party

> [!success] Implemented

Venue 1: a house party at a mansion straight across Main Street from the [[Lonely Court]]. Open to everyone, and where the first show-off of every new player happens.

![[03-show-off-crowd.jpg]]

## What is there

Built by `buildParty` in [ServerScriptService/Server/WorldBuilder.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/WorldBuilder.luau):

- A gate on the street with a low front wall, so the court can always see in, and tall hedges down the sides.
- **The show-off stage** just inside the gate: a glowing ring facing the dance floor. On `ui-polish-2` (2026-11-30) SHOW OFF is written on it to be read left to right by whoever walks on from the gate, its top towards the crowd, on one line nearly as wide as the stage's inner disc (the words lay on their side in two lines), and the orange glow round its base ends under the stage's top instead of level with it: the two surfaces at one height flickered into dark wedges, and a clean orange ring a stud wide now shows round the dark stage. Since 2026-12-01 the pad is the kit's own, the same at every venue ([[World Building System]]).
- A **dance floor** of lit tiles, a **DJ** at the far end in front of the mansion, a **balcony** above.
- A **juice bar** on the left and a **pool** on the right.
- Spotlights, disco lights, balloons, string lights and confetti.

## The crowd

The partygoers are the people a show-off can convert, ordered from easiest to hardest to impress: the dancers nearest the stage first, then the people at the juice bar and by the pool, then the VIPs on the balcony, and last of all the DJ.

Slots and counts come from `WorldSpec.getNpcSlots("party")`; how hard each is to impress comes from `Config.Venues`. How they move is in [[Crowd System]].

## When the whole party locks in

Converting every partygoer with one show-off doubles that payout and starts a server-wide boost. The dance floor and lights shift to orange, the music changes to the lock-in track, and fireworks go up.

![[05-town-locked-in.jpg]]

## Role in the game

- The tutorial's destination and the easiest crowd.
- After a player graduates to [[OVERTIME]] the party still works, at its lower multiplier.

## Intent to protect

The party should read from the court as **everyone having fun without you**: bright, colourful, loud. It is the visual opposite of the court.

> [!todo] Planned
> The crowd here is the first thing the overhaul's priority 2 touches. See [[Crowd Choreography]].
