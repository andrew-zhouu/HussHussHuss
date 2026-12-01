---
area: architecture
status: implemented
updated: 2026-12-01
sources:
  - ServerScriptService/Server/TutorialService.luau
  - ReplicatedStorage/Shared/Net.luau
  - ServerScriptService/Server/Profiles.luau
  - ServerScriptService/Server/DataService.luau
  - ServerScriptService/Server/PartyService.luau
  - ServerScriptService/Server/Actions.luau
  - StarterPlayerScripts/Client/State.luau
---
# Data and Networking

> [!success] Implemented
> Describes the code on `main` as of 2026-11-23.

## Remotes

All remotes live in one folder created by the server ([ReplicatedStorage/Shared/Net.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Net.luau)).

| Remote | Direction | Carries |
| --- | --- | --- |
| `Huss` | client to server | A batch of taps since the last send |
| `ShowOffRequest` | client to server | A request to show off on the stage the player stands on |
| `Cheer` | client to server | Hype another player's show-off |
| `Action` (function) | client to server | Purchases, claims and settings; returns ok and a message |
| `Sync` | server to one client | A shallow patch of that player's state |
| `ShowOff` | server to all | Someone started a show-off; the performer also gets the payout breakdown |
| `PartyState` | server to client | Crowd state for late joiners and when a venue locks in |
| `Notify` | server to client | One-off events: toasts, rank-ups, unlocks, cheers, venue events |
| `Dev` | both, Studio only | Test hooks; the remote does not exist in live servers |

## Who is trusted with what

- **HUSS taps** are rate-limited on the server with a token bucket. The client can ask for more than it is allowed; it will not get it.
- **Show-offs** are validated on the server: the stage, whether the player is on that venue's list, enough energy, and the cooldown.
- **Purchases and claims** go through `Actions`, which only runs handlers for a player whose profile is loaded.
- **Robux purchases** are recorded in the profile and saved before they are acknowledged, so a crash makes Roblox retry rather than lose or duplicate one.

> [!todo] Built on `tutorial-overhaul`, not on `main` (2026-12-01): the tutorial's skip and funnel
> - **`skipTutorial`**, a new `Action` registered by [TutorialService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/TutorialService.luau): the profile's tutorial step becomes DONE if it is lower; energy, power and everything else stay as they were. The client sends the phase it was in, for the record only.
> - **The onboarding funnel:** the same service reads each new player's profile a few times a second and logs six one-time steps through `AnalyticsService:LogOnboardingFunnelStepEvent` (joined, first HUSS, energy ready, on a stage, first SHOW OFF, first upgrade), and a custom event for a skip with the step it came at. Roblox records these only in a published game; in Studio the service keeps a log of what would have been sent. Nothing new is saved in the profile. See [[First-Time Tutorial]].

## The profile

One table per player, saved in a DataStore with a session lock so two servers never write the same profile. The template and the clean-up of loaded data are in [ServerScriptService/Server/DataService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/DataService.luau).

It holds, in groups:

- **Currency and run:** spendable power, all-time power, power earned this run, energy
- **Purchases:** upgrade levels, best ball, owned and equipped moves
- **Rebirth:** LOCK IN level
- **Permanent unlocks:** venues on whose list the player is, zones whose bonus they have earned, venues and zones they have visited, show-offs per venue
- **Retention:** daily streak, drills, gifts, boosts, redeemed codes
- **Bookkeeping:** lifetime counters, tutorial step, settings, purchase receipts, first and last seen

> [!todo] Built on `showoff-advanced`, not on `main` (2026-11-30)
> - `settings.cinematics` (SHOW-OFF CINEMATICS, on by default), a switch the server accepts like the others.
> - `moveShows`: show-offs performed with each move, keyed by the move's id as text so the DataStore never sees a sparse array; kept through LOCK IN. `PartyService` counts them and puts `firstOfMove` in the performer's show-off result. A loaded profile without them gets both from the template, and a `moveShows` that is not a table is repaired. Run against the in-memory stand-in only. See [[Show-Off Cinematics]].

> [!warning] Unverified
> Saving has only run against the in-memory stand-in used in unpublished Studio sessions. Real DataStores need a published place. See [[Verification Status]].

## Replication

- **To the owner:** `Profiles` marks keys dirty and sends a `Sync` patch several times a second. `State` on the client applies it and lets any module observe a key.
- **Energy is predicted.** `HussController` adds the expected gain on every tap; `State` ignores small backward corrections while the player is tapping, then settles on the server's value.
- **To everyone:** a few Player attributes (all-time power, rank, LOCK IN level, ball, move, best venue, a HUSS beat counter, whether they are performing) and a `leaderstats` folder. Other players' avatars are animated from these and from `ShowOff` events.
- **The lock-in meter** travels with `Sync` as two values: how full it is and what it is worth at full. See [[Training Zones]].

## Notify kinds

`toast`, `rank`, `unlock`, `cheer`, `venueLocked`, `venueUnlocked`, `venueDiscovered`, `zoneUnlocked`, `rebirth`, `serverHype`, `reward`. Each has a handler in [StarterPlayerScripts/Client/Notifications.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Notifications.luau).

## What the overhaul must keep in mind

- Other players' animation is driven by replicated attributes and one event, not by Roblox's animation replication. Authored animations played through an `Animator` replicate differently. This is an open design point: see [[Animation Bible]].
- A move's length is game data (`duration` on each move in `Config`) and the server freezes the performer for that long. Changing how long an animation runs is a balance change as well as a visual one.
