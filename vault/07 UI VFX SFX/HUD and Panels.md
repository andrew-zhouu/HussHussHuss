---
area: ui-vfx-sfx
status: implemented
updated: 2026-11-24
sources:
  - StarterPlayerScripts/Client/UI/Hud.luau
  - StarterPlayerScripts/Client/UI/Panels.luau
  - StarterPlayerScripts/Client/UI/VenueUI.luau
  - StarterPlayerScripts/Client/UI/Results.luau
  - StarterPlayerScripts/Client/UI/Rewards.luau
  - StarterPlayerScripts/Client/UI/Onboarding.luau
  - StarterPlayerScripts/Client/UI/Intro.luau
  - StarterPlayerScripts/Client/Notifications.luau
---
# HUD and Panels

An inventory of everything on screen. How it is built is in [[UI System]]; the look is in [[UI Design System]].

> [!warning] Built, not yet accepted
> This is the layout of the UI overhaul (2026-11-24, `ui-overhaul` branch), waiting for Andrew's review. The layout before it is in [[Baseline Screenshots]] and the comparison image below.

![[31-ui-hud-before-after.jpg]]

## Always on screen

| Element | Desktop and tablet | Phone | Shows |
| --- | --- | --- | --- |
| HUSS Power | Top centre | Top centre | Spendable power, counting up |
| Rank | Under HUSS Power | Same | Current rank and progress to the next |
| Venue tracker | Top right | Top right | The next venue with progress, or the best venue you can play. Opens VENUES |
| Chips | Under the tracker | Same | Boosts with timers, venue lock-in or server hype, the LOCK IN multiplier, "test session" when saving is off |
| Menu | Left, two columns, mid height | Top left, three columns | UPGRADES, BALLS, MOVES, VENUES, LOCK IN, REWARDS, each with a red dot when something waits |
| HUSS Energy tank | Bottom centre | Same | Energy against capacity; gold and pulsing when full |
| Training strip | On the tank | Same | The zone you are in, the lock-in meter, what a HUSS is worth now; locked version for zones not yet earned ([[Training Zones]]) |
| HUSS button | Bottom right | Bottom right, clear of the jump button | Click, tap or hold; `F` on a keyboard |
| SHOW OFF button | Above HUSS, only on a stage | Beside HUSS | The payout preview and the crowd it would inspire, or why the stage is closed to you |
| Hint line | Bottom centre, over the strip | Same | Tutorial prompts |

## Moments

- **Floating pops** beside the character on each HUSS.
- **Toasts** for short messages, in the colour of what they are about; **banners** for big ones (rank up, new ball or move, venue discovered or locked in): the title over turning rays, the detail in a pill.
- **One at a time:** while the payout card or the unlock card is open, banners and toasts wait for it ([[UI Design System]]).
- **Edge glow:** an orange vignette while the lock-in meter is high.
- **Show-off overlay:** letterbox bars, the move's name, the inspired counter, and for spectators a hype button. See [[Show-Off Cinematics]].
- **Payout card** after your own show-off: every multiplier in turn, then the total over rays.
- **Unlock card** when you get on a venue's list, naming the training zone that comes with it.
- **Objective marker** in the world: where to show off, where to train, or where you asked to be guided.
- **Intro card** for brand-new players: "IN THIS TOWN... EVERYONE'S OUT PARTYING. EXCEPT ME."

## Panels

One window whose content is swapped: a striped blue body, a title tab in the panel's colour with its icon, a red close button.

![[29-ui-upgrades-panel.jpg]]

| Panel | Contents |
| --- | --- |
| UPGRADES | Six cards, two columns: icon, level, current and next effect; buy one, ten or as many as affordable |
| BASKETBALLS | The ball ladder as tall cards, three columns: the ball in its colours, its bonus, IN HAND, OWNED, a price or locked |
| SHOW-OFF MOVES | Numbered cards: owned, equipped, the next to buy |
| VENUES | A card per venue and per training zone: what it gives, what it takes, a guide button. See [[Venue Unlocks]] |
| LOCK IN | What it gives, resets and keeps; progress; a two-step confirm |
| REWARDS | Tabs for the daily streak, daily drills, playtime gifts, codes and the store; settings |

## First session

`Onboarding.luau` points at one thing at a time: HUSS until full, walk to the party, press SHOW OFF, buy an upgrade. The server owns the step; the client only draws the arrow, the hint and the marker.

## Known gaps

> [!warning] Unverified
> - Everything on a real phone and tablet, including where Roblox's own top bar, thumbstick and jump button land against ours. The [[UI Lab]] overlay marks them from Roblox's published sizes, approximately.
> - Whether the uploaded icon atlas shows for other players (moderation).
>
> Not yet restyled beyond fonts and colours: the onboarding arrow and the intro card. The VENUES panel's cards keep their earlier layout, drawn by the new kit. See [[Known Issues]] and [[Verification Status]].

## Source

- [Hud.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Hud.luau), [Panels.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Panels.luau), [VenueUI.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/VenueUI.luau)
- [Results.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Results.luau), [Rewards.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Rewards.luau), [Onboarding.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Onboarding.luau), [Intro.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Intro.luau)
