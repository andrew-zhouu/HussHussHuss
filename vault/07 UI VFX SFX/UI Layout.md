---
area: ui-vfx-sfx
status: implemented
updated: 2026-11-24
sources:
  - StarterPlayerScripts/Client/UI/Layout.luau
  - StarterPlayerScripts/Client/UI/Actions.luau
  - StarterPlayerScripts/Client/UI/Hud.luau
---
# UI Layout

How the HUD is arranged, and the rules for adding to it. The look is [[UI Design System]]; what each piece shows is [[HUD and Panels]]; the research behind the proportions is [[UI Layout Research]].

> [!warning] Built, not yet accepted
> The layout pass of 2026-11-24 is on the `ui-layout` branch (from `ui-overhaul`), seen in Studio on five emulated screens and waiting for Andrew's review. Nothing has been seen on a real phone, tablet or console. See [[Verification Status]].

![[32-ui-layout-before-after.jpg]]

## Hierarchy

1. **HUSS**, the action repeated thousands of times: the largest control, bottom right on every device.
2. **SHOW OFF**, the payoff: about three quarters of HUSS, beside it, always in the same place. Its state says whether it can be used and how close you are.
3. **Status**: HUSS Power and rank top centre; the next goal; HUSS Energy and the training strip bottom centre.
4. **Navigation**: one compact button per panel, blue, in groups (getting stronger; going places; free stuff). Colour is kept for the two actions; the icons carry the personality.
5. **Boosts**, then **tertiary notes** (the test-session tag) in a corner.

## How it is built

- **Tokens.** Spacing (`Layout.space`), the type scale (`Layout.type`) and every size come from `Layout.luau`. No size is typed into a screen's code.
- **Device classes.** Desktop, tablet, phone and console, worked out from the screen and the input (`Layout.classify`). Each class (`Layout.CLASSES`) sets the scale, the margin and the button sizes, so a phone and a TV get larger controls than a desktop.
- **Regions.** Nine anchors (corners, edge middles, centre) inside the safe area less the margin. Each is a list that stacks what is put in it, from its anchor inwards.
- **Groups.** Status, goal, toasts, menu, boosts, hint, energy, actions and tag. Each sizes itself to what it holds.
- **Arrangements.** Data: for each group, its region, order and form, for all devices and per class (`Layout.ARRANGEMENTS`). Forms include the menu as a column, a row or a grid, and the actions as a pair, a stack or a thumb row.
- **Roblox's controls are obstacles with known sizes** (`Layout.ROBLOX`). The top-left region starts under the top bar. On desktop and console the top-right region starts under the player list (the game has leaderstats). On touch screens the actions keep a gap exactly as wide as the jump button, and nothing pressable goes bottom left, where the thumbstick is.

## The candidates

Three arrangements were built and captured on five devices; the stills are in `review/ui-layout/01_candidates/`.

- **A, Rail (chosen).** A slim menu column down the left edge, the goal card above it, status top centre, boosts on the right edge, HUSS and SHOW OFF as a pair bottom right, energy bottom centre. On touch the menu is a 3 by 2 grid under the top bar.
- **B, Dock.** The menu as a row bottom left; the energy bar docked over the action pair. It clears the bottom centre, but the menu reads like an inventory hotbar. Same as A on touch.
- **C, Band.** Menu, status and goal across the top; actions stacked. The top edge is crowded, and on phones the boosts end up next to SHOW OFF.

| Desktop | Phone |
| --- | --- |
| ![[33-ui-layout-candidates-desktop.jpg]] | ![[34-ui-layout-candidates-phone.jpg]] |

All three remain in `Layout.ARRANGEMENTS`. In the [[UI Lab]], `client layout dock` (or `band`, `rail`) switches; `Layout.DEFAULT` decides what players get.

## States

![[35-ui-layout-states.jpg]]

- **SHOW OFF** uses the game's own rules: the stage you stand on (`Venues.at`), whether it is yours (`Venues.unlocked`) and the energy a show-off needs (`Config.SHOWOFF_MIN_FRACTION`). It is *away* (dimmer, still filling; pressing it guides you to a stage), *charging* (pink rising from the bottom, the percentage on its tab), *ready* (pink, with a pop and a ring as it becomes possible, then a gentle breath and a sweep of light; the tab shows the payout, gold for a full send) or *closed* (a lock, GUEST LIST).
- **HUSS** compresses when pressed and springs back. Every HUSS sends a sweep of light and a ring; every third, a gold ring and a bigger bounce of the word. It shakes when the tank is full and wears a FULL tab.
- **Key caps** show F and E on a keyboard, RT and Y on a gamepad, nothing on touch.
- **Buy buttons** hop once when they become affordable. Panels shrink away when closed; with a gamepad the first button is selected, and B closes.

## Rules for adding to the HUD

- **A new panel button:** one entry in `MENU` (in `Hud.luau`) with its group, or `Hud.addMenuButton` at run time. Nothing else moves; tested with a seventh button (`stress on`).
- **A new HUD element:** put it in an existing group, or build a group with `Layout.group` and give it a placement in every arrangement's `all` table, with per-class overrides where needed.
- **Sizes and text** come from the tokens. If text does not fit, shorten the copy or move detail elsewhere; do not shrink it below the type scale.
- **Keep the obstacles clear:** the top right on desktop and console, bottom left on touch, the jump button's corner.
- **Check it** on phone, tablet, desktop and console with `guides on` and `overlaps` in the [[UI Lab]].

![[36-ui-layout-guides.jpg]]

> [!question] Open questions
> - Should the jump button hide during play so HUSS can take its corner on phones? A gameplay decision ([[UI Layout Research]]).
> - TV detection: the research says to use `GuiService.ViewportDisplaySize`; the HUD still uses `IsTenFootInterface`. Not tested on a console either way.

## Related

- [[UI Design System]] · [[UI System]] · [[HUD and Panels]] · [[UI Lab]]
- [[UI Layout Research]] · [[UI Store Research]]
