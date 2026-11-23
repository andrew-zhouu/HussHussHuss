---
area: world
status: implemented
updated: 2026-11-23
sources:
  - ServerScriptService/Server/WorldBuilder.luau
  - ReplicatedStorage/Shared/WorldSpec.luau
---
# Lonely Court

> [!success] Implemented

Where every player starts, and the first [[Training Zones|training zone]]. It is the "except me" half of the joke: dark, quiet and empty, with the party glowing across the street.

![[02-huss-stance.jpg]]

## What is there

Built by `buildCourt` in [ServerScriptService/Server/WorldBuilder.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/WorldBuilder.luau):

- A cracked asphalt court with faded lines, puddles and "LOCK IN" graffiti at centre court.
- One hoop at the party end. Over it, the training-zone board.
- **One working streetlight** that pools warm light and flickers now and then, and a second lamp at the back that never got fixed.
- A chain-link fence on the back and sides. The side facing the party is open: you can always see what you are missing.
- A bench with a gym bag, a water bottle and a towel; a row of training cones; a banner reading "TRAINING ARC IN PROGRESS".
- Two leaderboards beside the path to the crosswalk: "TOP HUSSERS" and "MOST INSPIRING".

## What it does

- The player spawns here, looking straight down the court at the party.
- It is a training zone open to everyone. See [[Training Zones]].
- The first-session tutorial starts here: HUSS until full, then walk to the party. See [[HUD and Panels]].

## Sound

A lonely lo-fi loop plays wherever the player trains, with the nearest venue's music thumping, muffled, in the distance. See [[SFX and Music]].

## Intent to protect

The court should stay **lonely**. No crowd, no clutter, one light. Visual upgrades here should make the emptiness more striking, not fill it.

> [!todo] Planned
> No changes are designed. As the place the player spends most of their time, it matters most for priority 3, [[HUSS Animation]]: the camera sits behind a character on this court for most of a session.
