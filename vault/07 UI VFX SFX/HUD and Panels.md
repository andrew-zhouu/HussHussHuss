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

An inventory of everything on screen. How it is built is in [[UI System]]; the look is in [[UI Design System]]; where it goes and why is in [[UI Layout]].

> [!warning] Built, not yet accepted
> This is the layout pass of 2026-11-24 (`ui-layout` branch, on top of the UI overhaul on `ui-overhaul`), waiting for Andrew's review. Earlier layouts are in [[Baseline Screenshots]].

![[32-ui-layout-before-after.jpg]]

## Always on screen

| Element | Desktop and console | Phone and tablet | Shows |
| --- | --- | --- | --- |
| HUSS Power | Top centre | Top centre | Spendable power, counting up |
| Rank | Under HUSS Power | Same | Current rank and progress to the next |
| Next goal | Top left, under Roblox's top bar | Top right | The next venue with progress, or the best venue you can play. Opens VENUES |
| Boosts | Right edge, middle | Top right, under the goal | Boosts with timers, venue lock-in or server hype, the LOCK IN multiplier |
| Menu | A column down the left edge | A 3 by 2 grid under the top bar | UPGRADES, BALLS, MOVES · VENUES, LOCK IN · REWARDS, each with a red dot when something waits |
| HUSS Energy tank | Bottom centre | Same | Energy against capacity; gold and pulsing when full |
| Training strip | On the tank | Same | The zone you are in, the lock-in meter, what a HUSS is worth now; locked version for zones not yet earned ([[Training Zones]]) |
| HUSS | Bottom right | Bottom right, beside the jump button | Click, tap or hold; key cap F (keyboard) or RT (gamepad); FULL when the tank is |
| SHOW OFF | Left of HUSS, always | Same | Away, charging, ready or closed, with a tab: how close you are, the payout, or GUEST LIST ([[UI Layout]]) |
| Hint line | Bottom centre, over the strip | Same | Tutorial prompts |
| Test-session tag | Bottom left | Under the menu | Only while saving is off |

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
> Not yet restyled beyond fonts and colours: the onboarding arrow and the intro card. The other two layout candidates (B and C) can be switched on in the [[UI Lab]]. The VENUES panel's cards keep their earlier layout, drawn by the new kit. See [[Known Issues]] and [[Verification Status]].

## Source

- [Hud.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Hud.luau), [Panels.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Panels.luau), [VenueUI.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/VenueUI.luau)
- [Results.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Results.luau), [Rewards.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Rewards.luau), [Onboarding.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Onboarding.luau), [Intro.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Intro.luau)
