---
area: ui-vfx-sfx
status: implemented
updated: 2026-11-24
sources:
  - StarterPlayerScripts/Client/UI/Layout.luau
  - StarterPlayerScripts/Client/UI/Actions.luau
  - StarterPlayerScripts/Client/UI/Hud.luau
  - tools/uilab/matrix.sh
---
# UI Layout

How the HUD is arranged, and the rules for adding to it. The look is [[UI Design System]]; what each piece shows is [[HUD and Panels]]; the research behind the proportions is [[UI Layout Research]].

> [!warning] Built, not yet accepted
> Three passes, all on 2026-11-24 and all waiting for Andrew's review. The layout pass is on `ui-layout` (from `ui-overhaul`); the hybrid pass, which players now get, is on `ui-hybrid` (from `ui-layout`); the polish pass that follows his review of it (the corner, the boosts, a bigger menu) is on `ui-polish` (from `ui-hybrid`). All were seen in Studio on emulated screens. Nothing has been seen on a real phone, tablet or console. See [[Verification Status]].

![[47-ui-polish-devices.jpg]]

## Hierarchy

Screen space follows importance, not only size (Andrew's order, hybrid brief):

1. **HUSS**, the action repeated thousands of times: the largest control, an orange circle bottom right on every device.
2. **SHOW OFF**, the payoff: about three quarters of HUSS, beside it with a visible gap. Its state says whether it can be used and how close you are.
3. **Core progression**, what HUSS Power buys: UPGRADES, BALLS, MOVES. Larger than the other menus and green (the design system's colour for buying), apart from them, on the right.
4. **Status**: HUSS Power and rank top centre; HUSS Energy with the training tray bottom centre.
5. **Secondary navigation**, opened now and then: VENUES, LOCK IN, REWARDS, SHOP, SETTINGS, CODES. Blue, in a grid on the left; big enough to read at a glance, still clearly smaller and lighter than the progression buttons.
6. **Context**: the next goal in the very top-right corner, the boosts under it, toasts, hints, the tutorial, the test-session tag. The goal card and boosts arrive as the player progresses, so a new player's top right is empty.

## How it is built

- **Tokens.** Spacing (`Layout.space`), the type scale (`Layout.type`) and every size come from `Layout.luau`. No size is typed into a screen's code.
- **Device classes.** Desktop, tablet, phone and console, worked out from the screen and the input (`Layout.classify`). Each class (`Layout.CLASSES`) sets the scale, the margin and the sizes, so a phone and a TV get larger controls than a desktop.
- **Sizes per arrangement.** `Layout.tokens(arrangement, class)` is the class's sizes, then the arrangement's own (`sizes`), then any the [[UI Lab]] is trying. The hybrid layouts make HUSS and SHOW OFF bigger this way; the first pass's layouts keep their sizes.
- **Regions.** Nine anchors (corners, edge middles, centre) inside the safe area less the margin. Each is a list that stacks what is put in it, from its anchor inwards, with a gap the arrangement can set per region (`gaps`).
- **Groups.** Status, goal, toasts, secondary menu (`nav`), core progression (`prog`), boosts, hint, energy, actions and tag. Each sizes itself to what it holds. A group can also go inside another (`"@actions"`).
- **Arrangements.** Data: for each group its region, order and form, for all devices and per class (`Layout.ARRANGEMENTS`), plus which menu it shows (`Layout.MENUS`). Forms:
  - the secondary menu as a column, a row, or a grid of 2 or 3 columns;
  - progression as a stack of wide buttons, a row of squares, or a column of squares;
  - boosts as chips, a row of badges, or a column of badges;
  - the actions as a pair, a stack, a thumb row, or the inset columns;
  - the training tray on one line, or on two where the screen is narrow (`train`).
- **Roblox's controls are obstacles with known sizes** (`Layout.ROBLOX`). The top-left region starts under the top bar. The top right is the goal card's, on every device, at the margin: Andrew asked for the very corner, and Roblox's player list is closed there in his sessions. A player who opens the list (Tab) sees it over the card; `Layout.ROBLOX.playerList.classes` brings back the reserve the earlier passes kept for it on desktop. On touch screens the thumb row keeps a block exactly as wide, and as tall, as the jump button reaches, so whatever stands on the row clears the jump button too. Nothing pressable goes bottom left, where the thumbstick is.
- **The right edge fits.** It is read as one column (the goal and the boosts at the top, then UPGRADES, BALLS and MOVES, then the actions), but its top and bottom are separate regions that could grow into each other, which happened on Andrew's short Studio window when the corner was reserved. After every layout change, and whenever a boost comes or goes, the HUD measures the room between them (`fitBoosts` in `Hud.luau`) and gives the boosts the first form in `Layout.BOOST_FIT` that leaves `Layout.CLEARANCE` free: badges at their size under the goal, smaller badges, then the badges beside the goal where the top centre leaves room. At the real sizes the first always fits; the others are the safety net (seen working with the stack made deliberately too tall).
- **An empty goal takes no room.** While the goal slot shows nothing, it is hidden, gap included, so the first boosts stand in the corner.
- **Narrow touch screens.** Where the bottom centre (hint, training tray, energy) would reach the thumb's row, as on a 16:9 phone, it takes the narrow sizes (`Layout.NARROW`: a shorter energy bar and the training tray on two lines as wide as it) and then moves left only as far as it still must (`Hud.rescale`). Nothing moves on screens that do not need it.

## The candidates

### Layout pass

Three arrangements were built and captured on five devices; the stills are in `review/ui-layout/01_candidates/`.

- **A, Rail.** A slim menu column down the left edge, the goal card above it, boosts on the right edge, HUSS and SHOW OFF bottom right. Chosen then.
- **B, Dock.** The menu as a row bottom left; the energy bar docked over the action pair.
- **C, Band.** Menu, status and goal across the top; actions stacked.

| Desktop | Phone |
| --- | --- |
| ![[33-ui-layout-candidates-desktop.jpg]] | ![[34-ui-layout-candidates-phone.jpg]] |

### Hybrid pass

Andrew's brief: secondary menus in a 2 by 3 grid on the left; UPGRADES, BALLS and MOVES larger, on the right; bigger HUSS and SHOW OFF; the goal card and the boosts as one group at the top right. Three ways to place the right-hand side were built, captured in a fresh profile and a late one on five devices, and compared with Rail. The stills are in `review/ui-hybrid/`.

- **H1, Split (chosen).** The right edge reads top to bottom as where you are going (the goal, the boosts under it as one row of badges), what you can buy (a stack of three wide green buttons) and what you do (SHOW OFF, HUSS). The stack stands on the actions, so its place never moves when boosts come and go. A row of five badges fits between the player list and the stack on the lab's laptop screen (1366 by 768, which draws the 1280 by 720 design exactly), where five chips would not.
- **H2, Shelf.** UPGRADES, BALLS and MOVES as a row of squares standing on the action pair; the right edge above is left to the goal and the boosts, which keep their full-label chips. The strongest alternative: everything pressed sits in one block. Against it, the squares' labels are 14 px against Split's 22, and the block bottom right is dense.
- **H3, Inset.** Two columns: the goal, a column of badges and HUSS on the edge; UPGRADES, BALLS and MOVES standing on SHOW OFF beside them. Nothing can grow into anything else, but the right third is crowded and SHOW OFF reads as the fourth progression button.

On touch screens H1 and H3 are the same: the secondary menu as a 3 by 2 grid top left, the goal and a row of badges top right, the progression buttons as a column at the right edge over the jump button. H2 keeps its row on the thumb row.

| Desktop, late game | Phone, late game |
| --- | --- |
| ![[38-ui-hybrid-candidates-desktop.jpg]] | ![[39-ui-hybrid-candidates-phone.jpg]] |

Split on each device, and a fresh profile against a late one:

![[41-ui-hybrid-devices.jpg]]

![[40-ui-hybrid-fresh-and-late.jpg]]

Every candidate stays in `Layout.ARRANGEMENTS`. In the [[UI Lab]], `client layout shelf` (or `inset`, `rail`, `dock`, `band`, `split`) switches; `Layout.DEFAULT` decides what players get.

### Polish pass

Andrew kept H1 Split after playing it, with three corrections: the goal card was too low; a boost badge slid behind UPGRADES; the left menu was too small, especially on a desktop. The stills are in `review/ui-polish/`.

- **The corner.** The goal card now sits in the very top-right corner at the margin, the boosts directly under it, and the right edge fits (above). On his 1421 by 609 Studio window the room between the boosts and UPGRADES went from none to 144 design pixels.
- **The left menu** is 88 by 80 on a desktop (icon 46, label 15), from 68 by 68 (40, 13); 78 by 72 on a console. Compared with the old size and with 96 by 88 at desktop and laptop sizes: 88 by 80 reads at a glance and keeps the grid at the left edge. UPGRADES, BALLS and MOVES grew with it (204 by 74, icon 52, label 24) so they stay clearly the bigger buttons; the TV keeps its tiles, having the least height to spare. Every label shows at its full size: none is shrunk to fit.
- **Touch screens** keep their sizes; checked for regressions.

| The top right as a player progresses | The left menu: old, now, bigger |
| --- | --- |
| ![[42-ui-polish-top-right.jpg]] | ![[43-ui-polish-nav-sizes.jpg]] |

## States

![[35-ui-layout-states.jpg]]

- **SHOW OFF** uses the game's own rules: the stage you stand on (`Venues.at`), whether it is yours (`Venues.unlocked`) and the energy a show-off needs (`Config.SHOWOFF_MIN_FRACTION`). It is *away* (dimmer, still filling; pressing it guides you to a stage), *charging* (pink rising from the bottom, the percentage on its tab), *ready* (pink, with a pop and a ring as it becomes possible, then a gentle breath and a sweep of light; the tab shows the payout, gold for a full send) or *closed* (a lock, GUEST LIST). Its label grows with the button.
- **HUSS** compresses when pressed and springs back. Every HUSS sends a sweep of light and a ring; every third, a gold ring and a bigger bounce of the word. It shakes when the tank is full and wears a FULL tab. Rings and sweeps are sized from the button, so they scale with it (checked in a clip at the hybrid's desktop size).
- **Progression buttons** grow on hover and sink on press like every chunky button. When something is affordable they carry a red bubble (UPGRADES shows how many upgrades you could buy) and, every five seconds, one of them catches the light.
- **Boost badges** show the value on a tab and the time left under the icon; the whole line appears beside the badge on hover, or after a tap.
- **Training tray**: the zone, its meter with the instruction written inside, and the multiplier, as one piece above the energy bar. Where the meter is short (phone, console) the words are shorter, not smaller. In a zone that is not yours yet the meter says what it takes.
- **Key caps** show F and E on a keyboard, RT and Y on a gamepad, nothing on touch. With a gamepad the selected button wears a gold outline that follows its shape.
- **The tutorial's hand** points from the side a button's group leaves free (`Hud.menuPointer`, `Hud.actionPointer`); where the progression buttons stand on the actions, it goes on HUSS itself.
- **Buy buttons** hop once when they become affordable. Panels shrink away when closed; with a gamepad the first button is selected, and B closes.

## Rules for adding to the HUD

- **A new panel button:** one entry in `MENU` (in `Hud.luau`: icon, label, the panel and tab it opens) and its name in a group of `Layout.MENUS`. At run time `Hud.addMenuButton` adds one to the end of the secondary menu. Nothing else moves: tested with a seventh secondary button (`stress on`) on every device.
- **A new boost:** an entry in `BOOSTS` (in `Hud.luau`: icon, colour, place in the row) and a `setChip` call. Five fit in one row at full size on every screen checked; if a row would not fit, the right edge's fit makes the badges smaller or moves them beside the goal (`Layout.BOOST_FIT`).
- **A new HUD element:** put it in an existing group, or build a group with `Layout.group`, add it to `Layout.GROUPS` and give it a placement in every arrangement's `all` table, with per-class overrides where needed.
- **Sizes and text** come from the tokens. If text does not fit, shorten the copy or move detail elsewhere; do not shrink it below the type scale.
- **Keep the obstacles clear:** the top bar, bottom left on touch, the jump button's corner.
- **Check it** with `bash tools/uilab/matrix.sh` (the overlap check for every layout on seven emulated screens: the small 16:9 phone, and a wide, short one like Andrew's Studio window) in a fresh profile and in a late one with `client boosts on`, and look at it with `guides on` in the [[UI Lab]]. The check also prints the room left between the top and the bottom of the right edge.

![[36-ui-layout-guides.jpg]]

> [!question] Open questions
> - Does Roblox open the player list at the top right in a live server, with other players in it, on desktop or console? It is closed in Andrew's Studio sessions. If it opens by itself, it covers the goal card until the player closes it.
> - Should the jump button hide during play so HUSS can take its corner on phones? A gameplay decision ([[UI Layout Research]]).
> - TV detection: the research says to use `GuiService.ViewportDisplaySize`; the HUD still uses `IsTenFootInterface`. Not tested on a console either way.
> - Do the gamepad's selection outlines (`SelectionImageObject`) show as intended? Not seen with a gamepad.
> - B (Dock) and C (Band) overlap other pieces when five boosts show: their boosts sit mid-right where the actions or the dock are. They are kept as references, not maintained.

## Related

- [[UI Design System]] · [[UI System]] · [[HUD and Panels]] · [[UI Lab]] · [[Reward Feedback]]
- [[UI Layout Research]] · [[UI Store Research]]
