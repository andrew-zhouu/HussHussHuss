---
area: ui-vfx-sfx
status: implemented
updated: 2026-12-01
sources:
  - StarterPlayerScripts/Client/UI/BallCollection.luau
  - StarterPlayerScripts/Client/UI/Hud.luau
  - StarterPlayerScripts/Client/UI/Panels.luau
  - StarterPlayerScripts/Client/UI/CinematicSkip.luau
  - StarterPlayerScripts/Client/UI/SettingsWindow.luau
  - StarterPlayerScripts/Client/UI/VenueUI.luau
  - StarterPlayerScripts/Client/UI/Results.luau
  - StarterPlayerScripts/Client/UI/Payout.luau
  - StarterPlayerScripts/Client/UI/Rewards.luau
  - StarterPlayerScripts/Client/UI/Onboarding.luau
  - StarterPlayerScripts/Client/UI/Intro.luau
  - StarterPlayerScripts/Client/UI/Reveal.luau
  - StarterPlayerScripts/Client/UI/Guide.luau
  - StarterPlayerScripts/Client/UI/TutorialSkip.luau
  - StarterPlayerScripts/Client/UI/HowToPlay.luau
  - StarterPlayerScripts/Client/Notifications.luau
---
# HUD and Panels

An inventory of everything on screen. How it is built is in [[UI System]]; the look is in [[UI Design System]]; where it goes and why is in [[UI Layout]].

> [!success] Implemented: on `main` since the merge of 2026-11-29
> This is the hybrid layout of 2026-11-24, H1 Split, with the polish and proportions passes that followed Andrew's reviews of it (built on `ui-proportions`, on top of `ui-polish`, `ui-hybrid`, the layout pass on `ui-layout` and the UI overhaul on `ui-overhaul`). What has not been seen by him or on a real device is in [[Verification Status]]. The other layouts can be switched on in the [[UI Lab]]; earlier ones are in [[Baseline Screenshots]].

> [!success] UI Overhaul 2.0 (merged into `main` on 2026-11-29)
> Approved 2026-11-25: the Basketballs panel became a Foil showcase (Stage 2) and the other windows were redrawn (Stages 3A and 3B); all are built. See [[UI Overhaul 2]]. The table below is the **classic look**.

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29): the Glaze HUD (Stage 1)
> In the Glaze look (the branch's default; the [[UI Lab]]'s `look classic` brings back the table below) the same elements stand in the same places, in the Glaze material ([[UI Design System]]), with these differences:
> - **Other menus:** five buttons, VENUES, LOCK IN, REWARDS (two cells wide), SETTINGS, SHOP; no CODES button. Desktop: rows of two (REWARDS alone in the middle row); touch: VENUES, LOCK IN, SETTINGS over REWARDS and SHOP. SHOP asks for a shopping-bag icon (the money bag stands in until the Glaze atlas is uploaded). *On `ui-polish-2` SHOP is the wide button and REWARDS one cell: the polish list, below.*
> - **REWARDS** carries a gold note under its name: what can be claimed (GIFT READY!, 2 GIFTS READY!, DAILY READY!, DRILL DONE!, or 4 TO CLAIM! for more than one kind), else the countdown to the next playtime gift, else the streak day; nothing during the tutorial. *On `ui-polish-2` the wide note says CLAIM! for more than one kind, and players get the one-cell button's hanging tab instead: the polish list, below.*
> - **REWARDS, SHOP and SETTINGS each open their own window:** REWARDS with GIFTS, DRILLS and DAILY; SHOP with the store alone; SETTINGS with the settings and a GOT A CODE? card (field, REDEEM, and the answer in place: CODE REDEEMED with what it gave, ALREADY USED, NOT A CODE). Their contents are the classic ones; there is no CODES tab in this look.
> - **SETTINGS** gives its four cards taller cells so each line fits, and scrolls on a short screen. (Five since SHOW-OFF CINEMATICS, on `showoff-advanced`: below.)
> - **UPGRADES, BALLS, MOVES:** smaller wide tiles on a desktop, name set against the right; shorter tiles on a TV, so four boosts fit under the goal.
> - **HUSS Power** in a navy capsule with a thin gold ring inside, its caption on a gold tab; **rank** on a navy pill (since the polish pass the title plate, below); **next goal** a navy plate with the venue's icon breaking out of it; **boosts** badges with the value on a tab above and the time on a tab hanging under; **energy tank** a tube on its own lip with a striped fill. On touch screens the tank gives up length until it clears SHOW OFF.
> - **Windows** open from 90% with a spring and close to 94%; their buttons are Glaze buttons. Their layouts are unchanged (stage 3).
> - **MOVES** and **LOCK IN** open Foil windows too (stage 3A, 2026-11-25): MOVES a stage for one move and a programme of all eight, LOCK IN the ladder of forms, NOW and NEXT, and the two-step button. See [[UI Overhaul 2]].
> - **BALLS** opens the Foil collection (stage 2, 2026-11-25): a showcase of one ball on a big card between its neighbours, with the one button that says what you can do with it (BUY with the price, the price still to earn, OWNED, IN YOUR HANDS, or which ball to buy first), and a grid of all twelve behind the key at the top right; a meter of twelve slots over both. Buying is the same action as before. See [[UI Overhaul 2]].

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29): the polish pass
> After Andrew played the Glaze HUD, the important things were made larger and louder ([[UI Overhaul 2]], the polish pass):
> - **HUSS Power and the title** are one button at the top centre: the counter larger, and under it the title plate (the title you hold in its colour, how far you are, a bar with the next title's name in it, a gold knob with an arrow). It opens **TITLES**: every title on a path, only the next one revealed. Titles are the ranks.
> - **The energy bar** is thicker, HUSS ENERGY stands on its own tab on the bar's top edge, the numbers and FULL! are larger; charging, the bar's body is a little see-through, and full it is solid.
> - **HUSS** sends a visible ring with every HUSS while charging; full, it grows, turns a hotter gold with a glow and rays behind it, wears FULL!, and rattles every few seconds while SHOW OFF answers.
> - **Tabs and bubbles:** FULL!, GO TO A STAGE and the payout are sized from their button; the bubbles are larger, with a count, and those for something to claim ping now and then.
> - **REWARDS** opens on what can be claimed, else GIFTS; its tabs run GIFTS, DRILLS, DAILY, each with its own bubble.

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29): the mobile pass
> Phones in the Glaze look have a layout of their own ([[UI Layout]], the mobile pass; [[UI Overhaul 2]]):
> - **The power and title module** stays at the top centre as a narrower crest: the counter over a title plate with the per cent in its bar, about 30% of a phone's width (was 40%), every word at its size. It still opens TITLES.
> - **The energy bar** runs from the left thumb's reach to SHOW OFF, a little thicker; HUSS ENERGY on its tab at the left end, the numbers at the right end beside SHOW OFF, FULL! in the middle when full. The training tray stands over it on two lines, as wide as it, its words a size up.
> - Desktop, laptop, tablet and console, and the classic look, are unchanged. Two other phone designs and the original stay in the [[UI Lab]] for comparison.
>
> **Since 2026-11-29, B Rail V2** (Andrew's choice): on a phone the title is a bar of its own in Roblox's top bar band, HUSS Power stands on its own at the right edge above UPGRADES with the boosts beside it, and a show-off's payout flies there ([[UI Layout]]).

> [!todo] Built on `ui-polish-2`, not on `main` (2026-11-30, from `showoff-advanced`): the UI polish list
> Andrew's eight items of 2026-11-30, and what each was taken to mean ([[Decision Log]]). He approved it on 2026-12-01; it goes into `showoff-advanced` and reaches `main` with the advanced show-offs. In the Glaze look unless it says otherwise:
> - **Other menus:** SHOP is the button two cells wide, its name large, with a gold note under it while a real sale is on; REWARDS is one cell, in the last row. Desktop: VENUES, LOCK IN; SHOP; SETTINGS, REWARDS. Touch: VENUES, LOCK IN, SETTINGS over SHOP and REWARDS. The menu before it stays in the [[UI Lab]] (`menu rewards`). The classic look's six equal buttons are unchanged.
> - **REWARDS** wears what waits on a tab hanging from the middle of its bottom edge: CLAIM! in gold for anything that can be claimed (the count is on its bubble), else the time to the next playtime gift in navy; nothing during the tutorial. The tab's words were made a size larger on 2026-12-01 (Andrew: CLAIM! must stay large and readable). On a smaller button (tablet, phone) the tab keeps that size and hangs lower, so it covers no more of the button than on a desktop: the lip, not the REWARDS label (`mobile.noteHang`; `rc-fixes`, 2026-12-01, from the release test's tablet still).
> - **HUSS Power on a desktop** stands on its own above UPGRADES, at the right edge, with the boosts beside it, and the title plate is alone at the top centre: the phone's arrangement, chosen on 2026-12-01 after the two places were compared in Studio ([[Decision Log]], [[UI Layout]]). A show-off's payout flies to it there and the receipt stands beside UPGRADES. A tablet and a TV keep the counter over the title at the top centre; there the module keeps room over the counter, so the bolt breaking out of its top is whole (on a desktop and a tablet the top of the screen cut it).
> - **Auto HUSS:** while it is filling the tank, AUTO and what it adds a second stand on a purple tab on the energy bar's right end, opposite HUSS ENERGY, in both looks; each automatic HUSS plays on your own character (other players always saw it; you did not), swells the tab and floats a small number by the character. Not while you HUSS by hand, during a show-off, or with a full tank.
> - **Windows:** the X on a Glaze or Foil window's red close button is drawn by the game (two crossed bars with one outline), no longer the icon atlas's sticker-edged `close` ([[UI Design System]]).
> - **Floating HUSS words:** never more than four of the player's own words and numbers on screen at once, however fast the HUSSes come (2026-12-01): each HUSS still shows its own, and the oldest go as a fifth would arrive.
> - **SETTINGS:** a sixth switch, HUSS POP-UPS; **SHOP:** a sale's presentation, off until one is configured (both under Panels, below).
> - **In the world:** SHOW OFF on both stages reads left to right for whoever walks on, and the party stage's orange edge is a clean ring ([[The Party]], [[OVERTIME]]).

![[37-ui-hybrid-before-after.jpg]]

## Always on screen

| Element | Desktop and console | Phone and tablet | Shows |
| --- | --- | --- | --- |
| HUSS Power | Top centre | Tablet: top centre. Phone (Glaze, B Rail V2): on its own at the right edge, above UPGRADES | Spendable power, counting up; after a show-off it counts up as the payout lands ([[Reward Feedback]]) |
| Rank | Under HUSS Power | Tablet: the same. Phone (Glaze): the title bar in Roblox's top bar band | Current rank and progress to the next |
| Next goal | The very top-right corner | Same | The next venue with progress, or the best venue you can play. Opens VENUES. Appears after the tutorial; takes no room until then |
| Boosts | A row of badges right under the goal (in the corner without it) | Tablet: the same. Phone (Glaze): a row beside HUSS Power | Timed boosts, venue lock-in or server hype, the LOCK IN multiplier: value on a tab, time under the icon, the full line on hover or tap. Smaller, or beside the goal, if the right edge ever lacks the room ([[UI Layout]]) |
| UPGRADES, BALLS, MOVES | A stack of large wide green buttons (icon left, name beside it) standing on SHOW OFF and HUSS | A column of green squares at the right edge, over the jump button | Opens each panel; a red bubble when something is affordable (UPGRADES counts them), and now and then a sweep of light |
| Other menus | A 2 by 3 grid of blue buttons, left edge, smaller and lighter than the green ones | A 3 by 2 grid under the top bar | VENUES, LOCK IN, REWARDS, SHOP, SETTINGS, CODES; SHOP, SETTINGS and CODES open those tabs of the REWARDS panel |
| HUSS Energy tank | Bottom centre: long and thick, ending before SHOW OFF | Tablet: the same. Phone (Glaze): from the left thumb's reach to SHOW OFF, the numbers at its right end. Classic phone: on a narrow one a little left, clear of the thumb's buttons | Energy against capacity, the amount in large type and the capacity smaller; gold and pulsing when full. On `ui-polish-2`: AUTO and its rate on a tab at the right end while Auto HUSS fills it |
| Training tray | Over the tank, exactly as wide | Same; on two lines on tablets, narrow phones and (Glaze) every phone | The zone, the lock-in meter with what to do written in it, what a HUSS is worth now; for a zone not yet earned, what it takes ([[Training Zones]]) |
| HUSS | Bottom right, the largest control | Bottom right, beside the jump button | Click, tap or hold; key cap F (keyboard) or RT (gamepad); FULL when the tank is |
| SHOW OFF | Left of HUSS with a gap, always | Same | Away, charging, ready or closed, with a tab: how close you are, the payout, or GUEST LIST ([[UI Layout]]) |
| Hint line | Bottom centre, over the tray | Same | Tutorial prompts (on `main`; the tutorial on `tutorial-overhaul` no longer uses it) |
| Test-session tag | Bottom left | Under the menu | Only while saving is off |

## Moments

- **Floating pops** beside the character on each HUSS. Held or tapped fast (on the `vfx-sfx` branch since 2026-11-24) they go sooner and the first two of each three are a little smaller, so a run of them is a rhythm rather than a pile: about two on screen instead of four. Seen in Studio recordings.
- **Toasts** for short messages, in the colour of what they are about; **banners** for big ones (a major rank-up, new ball or move, venue discovered or locked in): the title over turning rays, the detail in a pill. The first rank-ups are told on the rank pill instead, and a full tank by the energy bar itself ([[Reward Feedback]]).
- **One at a time:** while a card is open or a payout is landing, banners wait for it, and toasts wait for a card ([[UI Design System]]). A new banner sends the one on screen off at once. On `rc-fixes` (2026-12-01, from the release test's banner over the OVERTIME card): the announcement queue in [Notifications.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Notifications.luau) asks again before every announcement whether a cinematic, the payout, a card or a Glaze window holds the screen, not only before the first; a banner `Hud.banner` holds for an open window waits in that same queue (`Hud.queueBanner`); a card that takes the centre sends the banner on screen off first (`Hud.clearBanner`); the queue waits up to 10 seconds for a card, longer than the venue card's own 9.
- **LOCK IN READY!** (on `rc-fixes` since 2026-12-01): the first time in a session the run's HUSS Power reaches the LOCK IN requirement, one banner in LOCK IN's red says so, with the next level's HUSS multiplier ("for good · open LOCK IN"), in the announcement queue: after the show-off that earned it and its payout, never over a window or a card. Not at joining with it already reached; then, as always, the red ! and the tutorial's NEXT GOAL: LOCK IN say it ([[First-Time Tutorial]]).
- **The cheer toast** (on `rc-fixes` since 2026-12-01): "You caught the hype!" says +HUSS Energy only when the cheer refilled some (the server's `energy` in the notice; one refill between two of your own show-offs).
- **Edge glow:** an orange vignette while the lock-in meter is high.
- **Show-off overlay:** letterbox bars, the move's name, the inspired counter, and for spectators a hype button. On `showoff-advanced` the counter sits in the top letterbox bar while the bars are up. See [[Show-Off Cinematics]].
- **SKIP** (on `showoff-advanced` since 2026-11-30): in the performer's own cinematic, a small pill at the bottom centre of the lower letterbox bar, with a Q keycap or the gamepad's B glyph, armed a moment after the cinematic starts ([CinematicSkip.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/CinematicSkip.luau)). A skip closes the letterbox and brings the HUD back while the move plays on; SHOW OFF stays hidden and the menus do not open until the move ends. The HUD keeps two flags: `Hud.cinematic` (the performance is on) and `Hud.cinematicOverlay` (the presentation is on screen). Without the presentation (after a skip, or with SHOW-OFF CINEMATICS off) the move's name and the INSPIRED counter stand over the HUD, centred in the upper middle of the screen where no HUD piece stands (`Hud.placeCinematicText`). See [[Show-Off Cinematics]]. Laid out on the UI lab's device presets with no overlap of HUSS, SHOW OFF, the jump button or the thumbstick; on the phone presets with a home indicator the lowest points of its touch target reach into the indicator's band ([[Known Issues]]).
- **The payout** after your own show-off: for an ordinary one, the amount over your head flies into the HUSS Power counter, with a receipt under the counter whose plus opens the full breakdown; for a milestone (the first show-off, the first whole crowd, a record in a new unit: 1M, 1B, ...), the celebration card with every multiplier in turn. On `tutorial-overhaul` (2026-12-01, not on `main`) the first show-off has no card: it gets the fly-in with a first-time accent. See [[Reward Feedback]].
- **Unlock card** when you get on a venue's list, naming the training zone that comes with it.
- **Objective marker** in the world: where to show off, where to train, or where you asked to be guided. On `tutorial-overhaul` it is no longer a BillboardGui: the tutorial's guide chip draws these reminders in its quiet form, in the HUD's layer ([[First-Time Tutorial]]).
- **Intro card** for brand-new players: "IN THIS TOWN... EVERYONE'S OUT PARTYING. EXCEPT ME." On `tutorial-overhaul` there is no card: the three lines stand in the sky over the live game while the camera eases into the play camera, and the player has control throughout ([[First-Time Tutorial]]).

## Panels

One window whose content is swapped: a striped blue body, a title tab in the panel's colour with its icon, a red close button.

![[29-ui-upgrades-panel.jpg]]

| Panel | Contents |
| --- | --- |
| UPGRADES | Six cards, two columns: icon, level, current and next effect; buy one, ten or as many as affordable |
| BASKETBALLS | The ball ladder as tall cards, three columns: the ball in its colours, its bonus, IN HAND, OWNED, a price or locked |
| SHOW-OFF MOVES | Numbered cards: owned, equipped, the next to buy. At a complete collection the meter steps left so COMPLETE clears the wallet's bolt (wide layout, `completeShift`, as in BALLS); in the compact layout there is no room to step, and the wallet makes way instead (`rc-fixes`, 2026-12-01) |
| VENUES | A card per venue and per training zone: what it gives, what it takes, a guide button. See [[Venue Unlocks]]. A venue's state plate (OPEN TO EVERYONE, ON THE LIST) sets its words a size or two smaller when YOU ARE HERE beside it leaves them too little room, measured on screen (`rc-fixes`, 2026-12-01: a phone's OPEN TO EVERYONE ran past the edge) |
| LOCK IN | What it gives, resets and keeps; progress; a two-step confirm. At level 0 the headline asks READY TO REALLY LOCK IN? only when the requirement is met; short of it, YOUR FIRST LOCK IN (both looks; `rc-fixes`, 2026-12-01) |
| REWARDS | Tabs for the playtime gifts, daily drills and daily streak (in that order since 2026-11-25), the store and codes, and settings; the HUD's SHOP, SETTINGS and CODES buttons open their tab directly, REWARDS opens the first tab |

**Settings** (on the `vfx-sfx` branch since 2026-11-24): MUSIC, EFFECTS and CROWD, each a meter in tenths with a minus and a plus (EFFECTS and CROWD play a sample at the new level), and REDUCE EFFECTS on or off. They replace the two ON/OFF cards; the old switches still count ([[Sound System]]). Seen in Studio; the server saves each change.

**SHOW-OFF CINEMATICS** (on `showoff-advanced` since 2026-11-30): a fifth setting, on or off, with the line "Off: your camera stays yours. A new move still plays once." In the Glaze SETTINGS window it is a fifth row (`Setting_cinematics`; the rows were made a little shorter and the window a little taller, so the wide window still fits a desktop unscrolled); in the classic settings a card the width of the panel, with the credit line under it. The server accepts it as a switch (`ShopService`'s `SWITCH_SETTINGS`). What it does is in [[Show-Off Cinematics]]. Both switches were pressed in a Studio playtest and changed the saved setting.

**HUSS POP-UPS** (on `ui-polish-2` since 2026-11-30): a sixth setting, on or off, with the line "The floating words, numbers and sparks when you HUSS." Off, HUSSing shows no floating HUSS words, no numbers rising with them (Auto HUSS's included) and no rings or sparks where the ball meets the floor; the sound, the breath, the buttons' own feedback, show-offs, the crowd and announcements are untouched, and REDUCE EFFECTS is a separate switch ([[VFX]]). In the Glaze SETTINGS window it is a sixth row (`Setting_popups`; the rows a little shorter and the window a little taller again: as tall as a window stands unscrolled on a desktop); in the classic settings it shares the third row with SHOW-OFF CINEMATICS, each line over its switch. The server accepts it as a switch like the others. What it covers is Claude's default and one of the questions open with Andrew ([[Decision Log]]).

**A sale in the SHOP** (on `ui-polish-2` since 2026-11-30; off and empty until Andrew configures one). `Config.Sale` holds a sale: its name, its start and end, and each item's regular price. [Sale.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Sale.luau) decides whether an item may be shown as on sale, and [Store.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Store.luau) asks Roblox what each item costs. While a sale is truly on, the sign under the awning names it with the most it takes off and the time left, counting by the second; each item on offer wears its percentage off on a red flag and its regular price struck through before the price on its button; and the HUD's SHOP button says the sale's name under SHOP. The classic store says the same with a line over the list, a red pill and the struck price. An item is on offer only while the sale has an end that has not passed, the item can be bought, it has a regular price in the config, and the price Roblox reports for it is lower; the percentage is worked out from those two prices, rounded down. Nothing in it sets a price: prices are the Creator Dashboard's.

> [!warning] Unverified
> The sale has been seen only with the [[UI Lab]]'s stand-in ids and prices (`sale test on`). No pass or product exists yet (every id is 0), so Roblox has never been asked for a real price, and the prices, dates and wording are Andrew's to give.

**HOW TO PLAY** (on `tutorial-overhaul` since 2026-12-01, not on `main`): a button in SETTINGS in both looks, under the code card in the Glaze window (`SettingsWindow.addFooter`) and at the right end of the credit line in the classic settings. It opens a small card: four lines with icons and the keys or glyphs of the input in use, and GOT IT ([HowToPlay.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/HowToPlay.luau)). Seen in Studio; in the classic look the button overlaps a neighbour by a few pixels ([[Known Issues]]).

## First session

On `main`, `Onboarding.luau` points at one thing at a time: HUSS until full, walk to the party (said for a few seconds, then left to the marker over the party), press SHOW OFF, buy an upgrade. The server owns the step; the client only draws the hand, the hint and the marker. The HUD says where the hand goes (`Hud.actionPointer`, `Hud.menuPointer`): beside a button on the side its group leaves free, or on it when every side is taken. The first session was timed and looked at step by step on 2026-11-30 ([[Playtest Log]]); what is wrong with it is in [[Known Issues]].

> [!todo] Built on `tutorial-overhaul`, not on `main` (2026-12-01): the redesigned tutorial, a prototype
> The design Andrew approved on 2026-12-01 is built on the branch; he has not seen it and no person has played it. In short: the HUD arrives piece by piece in its final places ([Reveal.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Reveal.luau)), HUSS, SHOW OFF and the energy bar always there; one chip drawn in the HUD's layer guides to the pad ([Guide.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Guide.luau)); the words are tags docked beside their control; a SKIP TUTORIAL pill ([TutorialSkip.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/TutorialSkip.luau)) and HOW TO PLAY in SETTINGS. The hint line is no longer used. Two small HUD flags serve it: `Hud.quietTraining` (the training tray and edge glow say nothing during the first fill and walk) and `Hud.quietAwayTab` (SHOW OFF's away tab is silent while the chip says GO SHOW OFF!). The whole design and how each piece works are in [[First-Time Tutorial]].

## Known gaps

> [!warning] Unverified
> - Everything on a real phone and tablet, including where Roblox's own top bar, thumbstick and jump button land against ours. The [[UI Lab]] overlay marks them from Roblox's published sizes, approximately.
> - Whether the uploaded icon atlas shows for other players (moderation).
>
> Not yet restyled beyond fonts and colours: the onboarding hand and the intro card. The other layout candidates (H2 Shelf, H3 Inset, A Rail, B Dock, C Band) can be switched on in the [[UI Lab]]. The VENUES panel's cards keep their earlier layout, drawn by the new kit. See [[Known Issues]] and [[Verification Status]].

## Source

- [Hud.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Hud.luau), [Panels.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Panels.luau), [VenueUI.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/VenueUI.luau)
- [Results.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Results.luau), [Payout.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Payout.luau), [Rewards.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Rewards.luau), [Onboarding.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Onboarding.luau), [Intro.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Intro.luau)
