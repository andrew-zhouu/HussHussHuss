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
> Two passes, both on 2026-11-24 and both waiting for Andrew's review. The layout pass is on `ui-layout` (from `ui-overhaul`); the hybrid pass, which players now get, is on `ui-hybrid` (from `ui-layout`). Both were seen in Studio on five emulated screens. Nothing has been seen on a real phone, tablet or console. See [[Verification Status]].

![[37-ui-hybrid-before-after.jpg]]

## Hierarchy

Screen space follows importance, not only size (Andrew's order, hybrid brief):

1. **HUSS**, the action repeated thousands of times: the largest control, an orange circle bottom right on every device.
2. **SHOW OFF**, the payoff: about three quarters of HUSS, beside it with a visible gap. Its state says whether it can be used and how close you are.
3. **Core progression**, what HUSS Power buys: UPGRADES, BALLS, MOVES. Larger than the other menus and green (the design system's colour for buying), apart from them, on the right.
4. **Status**: HUSS Power and rank top centre; HUSS Energy with the training tray bottom centre.
5. **Secondary navigation**, opened now and then: VENUES, LOCK IN, REWARDS, SHOP, SETTINGS, CODES. Compact, blue, in a grid on the left.
6. **Context**: the next goal, the boosts under it, toasts, hints, the tutorial, the test-session tag. The goal card and boosts arrive as the player progresses, so a new player's top right is empty.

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
- **Roblox's controls are obstacles with known sizes** (`Layout.ROBLOX`). The top-left region starts under the top bar. On desktop the top-right region starts under the player list, because the game has leaderstats. On a console it does not: there the list is assumed to be reached from Roblox's menu, which has not been checked on a console. On touch screens the thumb row keeps a block exactly as wide, and as tall, as the jump button reaches, so whatever stands on the row clears the jump button too. Nothing pressable goes bottom left, where the thumbstick is.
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
- **A new boost:** an entry in `BOOSTS` (in `Hud.luau`: icon, colour, place in the row) and a `setChip` call. Five fit in one row; a sixth would need a check at 1280 by 720.
- **A new HUD element:** put it in an existing group, or build a group with `Layout.group`, add it to `Layout.GROUPS` and give it a placement in every arrangement's `all` table, with per-class overrides where needed.
- **Sizes and text** come from the tokens. If text does not fit, shorten the copy or move detail elsewhere; do not shrink it below the type scale.
- **Keep the obstacles clear:** the top right on desktop, bottom left on touch, the jump button's corner.
- **Check it** with `bash tools/uilab/matrix.sh` (the overlap check for every layout on six emulated screens, the small 16:9 phone included) in a fresh profile and in a late one with `client boosts on`, and look at it with `guides on` in the [[UI Lab]].

![[36-ui-layout-guides.jpg]]

> [!question] Open questions
> - Is the player list really off the top right on a console? The hybrid layouts assume so and put the goal card in that corner.
> - Should the jump button hide during play so HUSS can take its corner on phones? A gameplay decision ([[UI Layout Research]]).
> - TV detection: the research says to use `GuiService.ViewportDisplaySize`; the HUD still uses `IsTenFootInterface`. Not tested on a console either way.
> - Do the gamepad's selection outlines (`SelectionImageObject`) show as intended? Not seen with a gamepad.
> - B (Dock) and C (Band) overlap other pieces when five boosts show: their boosts sit mid-right where the actions or the dock are. They are kept as references, not maintained.

## Related

- [[UI Design System]] · [[UI System]] · [[HUD and Panels]] · [[UI Lab]]
- [[UI Layout Research]] · [[UI Store Research]]
