---
area: ui-vfx-sfx
status: implemented
updated: 2026-11-23
sources:
  - StarterPlayerScripts/Client/UI/Hud.luau
  - StarterPlayerScripts/Client/UI/Panels.luau
  - StarterPlayerScripts/Client/UI/VenueUI.luau
  - StarterPlayerScripts/Client/UI/Results.luau
  - StarterPlayerScripts/Client/UI/Rewards.luau
  - StarterPlayerScripts/Client/UI/Onboarding.luau
  - StarterPlayerScripts/Client/UI/Intro.luau
---
# HUD and Panels

> [!success] Implemented
> An inventory of everything on screen today. How it is built and styled is in [[UI System]].

![[16-training-zone-court.jpg]]

## Always on screen

| Element | Where | Shows |
| --- | --- | --- |
| Energy bar | Top centre | HUSS Energy against capacity; turns gold and pulses when full |
| Training strip | Under the energy bar | The training zone you are in, the lock-in meter, what a HUSS is worth now; a locked version for zones not yet earned. See [[Training Zones]] |
| HUSS Power | Top left | Spendable power, counting up smoothly |
| Rank bar | Under it | Current rank and progress to the next |
| Chips | Under that | Active boosts with timers, a venue lock-in or server hype in progress, the LOCK IN multiplier, a "test session" warning when saving is off |
| Venue tracker | Left | The next venue with progress, or a pointer to the best venue you can play. Opens the VENUES panel |
| Menu | Right, two columns | UPGRADES, BALLS, MOVES, VENUES, LOCK IN, REWARDS, with a red dot when something is waiting |
| HUSS button | Bottom right | Tap or hold |
| SHOW OFF button | Bottom centre, only on a stage | A preview of the payout and how many people it would inspire; or why the stage is closed to you |
| Hint line | Above it | Tutorial prompts |

## Moments

- **Floating pops** beside the character on each HUSS, and the energy gained.
- **Toasts** for short messages; **banners** for big ones (rank up, new ball or move, venue discovered, venue locked in).
- **Edge glow:** an orange vignette while the lock-in meter is high.
- **Show-off overlay:** letterbox bars, the move's name, the inspired counter, and for spectators a hype button. See [[Show-Off Cinematics]].
- **Payout card** after your own show-off: every multiplier in turn, then the total.
- **Unlock card** when you get on a venue's list, naming the training zone that comes with it.
- **Objective marker** in the world: where to show off, where to train, or where you asked to be guided.
- **Intro card** for brand-new players: "IN THIS TOWN... EVERYONE'S OUT PARTYING. EXCEPT ME."

## Panels

One modal window whose content is swapped.

| Panel | Contents |
| --- | --- |
| UPGRADES | The six upgrades with current and next effect; buy one, ten or as many as affordable |
| BASKETBALLS | The ball ladder |
| SHOW-OFF MOVES | Owned moves, the next one to buy, and which is equipped |
| VENUES | A card per venue and per training zone: what it gives, what it takes, a guide button. See [[Venue Unlocks]] |
| LOCK IN | What it gives, resets and keeps; progress; a two-step confirm |
| REWARDS | Tabs for the daily streak, daily drills, playtime gifts, the store and codes, plus settings |

![[19-venues-training-zones.jpg]]

## First session

`Onboarding.luau` points at one thing at a time: HUSS until full, walk to the party, press SHOW OFF, buy an upgrade. The server owns the step; the client only draws the arrow, the hint and the marker.

## Known gaps

> [!warning] Unverified
> - Whether our menu overlaps Roblox's player list or mobile controls on a real device. Captures from Studio do not include Roblox's own interface.
> - Everything on a real phone.
>
> See [[Verification Status]].

> [!todo] Planned
> A full re-skin in the style of [[UI References]], as its own pass. See [[Polish Backlog]].

## Source

- [Hud.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Hud.luau), [Panels.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Panels.luau), [VenueUI.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/VenueUI.luau)
- [Results.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Results.luau), [Rewards.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Rewards.luau), [Onboarding.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Onboarding.luau), [Intro.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Intro.luau)
