---
area: progression
status: implemented
updated: 2026-11-23
sources:
  - ReplicatedStorage/Shared/Venues.luau
  - ReplicatedStorage/Shared/Requirements.luau
  - ServerScriptService/Server/Profiles.luau
---
# Venue Unlocks

> [!success] Implemented
> Verified on 2026-11-23 by the scripted playtest: OVERTIME unlocked during normal play, stayed unlocked through a real LOCK IN, and survived a save and reload. See [[Playtest Log]].

## The rule

**Everyone can walk into every venue and watch. What a venue gates is performing on its stage.** There are no gates or invisible walls. A player who has not earned a stage sees it marked guest-list only, with what it takes to get on.

**Getting on a list is permanent.** The server records it in the profile the moment the requirement is met and never takes it back, LOCK IN included. Andrew's reason (2026-11-23): players should feel they have *"genuinely graduated to more prestigious venues rather than repeatedly losing access."* See [[Decision Log]].

## The venues today

| Venue | Kind | To get on the list | Note |
| --- | --- | --- | --- |
| [[The Party]] | House party | Open to everyone | Where every player starts |
| [[OVERTIME]] | Nightclub | An amount of all-time HUSS Power | Pays more, has a larger and tougher crowd |

The amounts, multipliers and crowd difficulty are in `Config.Venues`.

## How it works

- A venue is a balance entry in `Config.Venues` plus a geometry record in `WorldSpec.Venues`, merged by `Venues.luau`. Every system reads that merged record.
- A requirement can ask for all-time power, power in one run, a rank, a LOCK IN level, or membership of another venue's list. The kinds are shared with training zones in `Requirements.luau`.
- `Profiles.refreshUnlocks` grants unlocks whenever power is earned, on joining, and after a LOCK IN. Nothing ever removes one.
- `PartyService` refuses a show-off on a stage the player is not listed for and says what is missing.

## What the player sees

- A **next-venue tracker** in the HUD and a **VENUES panel** with progress and a guide button.
- At the club: a **guest list board** with their name on it (red with progress, or green), **bouncers** with a line for each state, and a **sign over the stage**.
- On unlocking: a **"You're on the list"** card that names the training zone that comes with the venue, then a marker leading there.
- The **first visit** to a venue pays a small finder's fee, once.

See [[HUD and Panels]].

## Adding a venue

The checklist is in the repository's [README.md](https://github.com/andrew-zhouu/HussHussHuss/blob/main/README.md). Buzzer Boulevard ends in roadworks to the north and south; that is where the next ones go. Not part of the current phase: see [[Development Priorities]].

> [!todo] Planned
> Fast travel between venues the player has visited. The data it needs is already saved and each card in the VENUES panel has a button for it, but nothing is implemented. Walking stays the main way to travel.

## Source

- [ReplicatedStorage/Shared/Venues.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Venues.luau)
- [ReplicatedStorage/Shared/Requirements.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Requirements.luau)
- [ServerScriptService/Server/Profiles.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/Profiles.luau): `refreshUnlocks`
