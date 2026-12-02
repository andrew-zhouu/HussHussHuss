---
area: ui-vfx-sfx
status: implemented
updated: 2026-12-01
sources:
  - StarterPlayerScripts/Client/UI/Layout.luau
  - StarterPlayerScripts/Client/UI/Actions.luau
  - StarterPlayerScripts/Client/UI/Hud.luau
  - tools/uilab/matrix.sh
---
# UI Layout

How the HUD is arranged, and the rules for adding to it. The look is [[UI Design System]]; what each piece shows is [[HUD and Panels]]; the research behind the proportions is [[UI Layout Research]].

> [!success] Implemented: four passes of 2026-11-24, on `main` since the merge of 2026-11-29
> The layout pass was built on `ui-layout` (from `ui-overhaul`); the hybrid pass on `ui-hybrid` (from `ui-layout`); the polish pass that followed his review of it (the corner, the boosts, a bigger menu) on `ui-polish` (from `ui-hybrid`); the proportions pass (sizes and padding of the menu, the progression tiles and the energy bar) on `ui-proportions` (from `ui-polish`). He kept H1 Split after playing it and settled the proportions ([[Development Priorities]], [[Decision Log]]). All were seen in Studio on emulated screens. Nothing has been seen on a real phone, tablet or console. See [[Verification Status]].

![[48-ui-proportions-before-after.jpg]]

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29): the Glaze look's layout (UI Overhaul 2 Stage 1)
> H1 Split and its positions stay. In the Glaze look ([[UI Overhaul 2]]):
> - **Sizes:** `Layout.GLAZE_SIZES` goes over the arrangement's sizes per device class (`Layout.tokens` takes the look); a lab `sizes` override still wins. HUSS and SHOW OFF are not in it.
> - **The menu:** `Layout.GLAZE_MENU` (five buttons, REWARDS spanning two cells, the rows each grid form shows). A UIGridLayout has equal cells, so `Layout.cellGrid` places each button by hand; buttons added at run time join the last row and wrap.
> - **The right edge's fit** (`fitBoosts`) also counts the red bubble standing out of the top of the progression stack and the timer tab hanging under each badge, always, shown or not (so nothing moves when one appears). The TV's progression tiles are shorter in this look (`GLAZE_SIZES.console`, the lead's call of 2026-11-25), so four boosts fit under the goal card there.
> - **The energy bar** gives up length on touch screens until its outline clears SHOW OFF's by `Layout.CLEARANCE` (the classic rule measured rectangles, and outlines stand outside them); on a desktop or TV the clearance counts both outlines too.
> - Checked with `overlaps` at every preset in both looks, with no boosts, two and four: no overlaps ([[Playtest Log]], 2026-11-25). (`overlaps` does not see the timers hanging under the badges or a button's bubble: at the TV preset with four boosts they were measured separately, 2 design pixels apart.)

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
- **Regions.** Nine anchors (corners, edge middles, centre) inside the safe area less the margin. Each is a list that stacks what is put in it, from its anchor inwards, with a gap the arrangement can set per region and, where a device class needs its own, per class (`gaps`, `Layout.gap`).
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
- **Components lay out their insides from their size.** A menu button, a progression button and the energy bar are given a size (tokens) and work out the rest in proportion (`stackedInsides` and `wideInsides` in `Hud.luau`, `meter.resize` and `Kit.resizePill` in `Kit.luau`): the lip, corners and outline follow the height; the padding is a share of the face; an icon over its label is centred in what the label leaves; a wide tile's icon sits a padding in from the left with its name centred in the rest; the energy icon, its numbers and its caption tab follow the bar's thickness. A bigger button is a better-proportioned one, not the same drawing scaled up.
- **The energy bar gives way to the actions.** On a desktop or a TV it ends where SHOW OFF begins, less the clearance (`Hud.rescale`): a TV's bar is shorter than its token, a 16:9 desktop's a little, a wider screen's not at all. The training tray over it is exactly as wide, its meter taking what the zone's name and the multiplier leave (`fitTray`), so the two read as one piece with the same ends. Touch screens keep their narrow-screen rule (above).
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

### Proportions pass

Andrew found the menu still too small, the energy bar too short and thin, and the progression buttons "narrow, almost square vertical tiles". The last was not Split: his screenshot shows H3 Inset, which the lab's overlap check (`matrix.sh split inset`) had left switched on in the running playtest; a new session starts on Split, whose desktop stack never changes form. The lab now puts the layout back after the check, and the screen says so while a candidate layout or trial sizes are on ("LAB LAYOUT · H3 INSET", "LAB SIZES"). The stills are in `review/ui-proportions/`.

Three sets of sizes were compared with the previous ones, in his Studio viewport and on 16:9 desktop and laptop screens:

| | Menu button | Progression tile | Energy bar |
| --- | --- | --- | --- |
| Previous | 88 by 80, icon 46, label 15, gap 8 | 204 by 74, icon 52, label 24 | 420 by 32, numbers 18 |
| A | 96 by 88, icon 50, label 16, gap 10 | 220 by 80, icon 58, label 26 | 520 by 40, numbers 22 |
| **B (what players get)** | **104 by 96, icon 56, label 17, gap 12** | **236 by 86, icon 64, label 28** | **580 by 44, numbers 24** |
| C | 112 by 104, icon 62, label 18, gap 14 | 252 by 92, icon 70, label 30 | 640 by 48, numbers 26 |

B: the menu reads as substantial without taking over the left side, the tiles stay clearly the heavier buttons, and the bar keeps more air before SHOW OFF on 16:9. Andrew tried C in play and chose B as final: C's bigger buttons took too much of the screen ([[Decision Log]]). C's values are kept in a comment by `HYBRID_SIZES`, and `sizes` in the [[UI Lab]] shows any set without a rebuild. The values live in `HYBRID_SIZES`; these are a record of the comparison.

![[52-ui-proportions-set-c.jpg]]

**The stack's breathing room.** On a desktop UPGRADES, BALLS and MOVES stand 40 design pixels above SHOW OFF and HUSS, from 24, which stays on other devices: the gap between groups in the bottom-right region, a class override in the arrangement's `gaps` (`Layout.gap`). At 24 MOVES almost met what stands up from the actions (SHOW OFF's state tab, HUSS's key cap); 32, 40 and 48 were compared in the lab (`client gap BottomRight <px>`). 40 opens clear air and still reads as one group with the actions; 48 starts to drift toward the boosts. With every boost active the boosts keep 90 design pixels above the stack on desktop and laptop.

| The stack at 24, 32, 40 and 48: Andrew's viewport, then 16:9 | Final |
| --- | --- |
| ![[53-ui-proportions-stack-gap.jpg]] | ![[54-ui-proportions-final.jpg]] | On a console the menu is 84 by 76 and the tiles grew to 176 by 66, as far as the right edge's clearance allows, so the tiles stay the bigger buttons there too; its bar is thicker and as long as before. Touch screens keep their designed compact forms (a column of square progression buttons over the thumb's row), with a slightly thicker bar.

| The three sets and the previous sizes, 16:9 desktop | The pieces, close up |
| --- | --- |
| ![[49-ui-proportions-presets.jpg]] | ![[50-ui-proportions-details.jpg]] |

![[51-ui-proportions-devices.jpg]]

### Mobile pass (phones, Glaze)

Andrew, 2026-11-25: the phone HUD should be designed for phones, not scaled down from the desktop; the power and title module took too much of the width, the numbers crowded the middle, and the energy bar could reach further left. Desktop stays as it was. Three designs were built as live layouts and compared with the original in one scene and progression state (the party stage, early game, two gifts, a drill and the daily ready), charging and full, then in the late game with the longest titles and four boosts, and in a training zone off the stage. The review set, with every capture and a page to open: `review/mobile-hud/` (local).

**How a phone design is built.** `Layout.PHONE_DESIGNS` holds each design as data over the arrangement's phone placements: groups placed elsewhere (`place`), where the energy numbers go (`readout`) and sizes (`sizes`). `Layout.PHONE_DEFAULT` is the one players get; the [[UI Lab]]'s `mobile <name>` switches. The module's forms are `Theme.glaze.hud.forms` (crest, rail, profile: what each changes of the counter and the plate). Two pieces of layout came with them:
- **The long bar** (energy form `span`, `Hud.rescale`): from the left thumb's reach to SHOW OFF, both by the clearance, the cloud breaking out of its left end included. The reach is `Layout.ROBLOX.thumb`: Roblox's dynamic thumbstick takes a touch anywhere in the left 40% of the screen under the first third below its top bar, its ring resting at the bottom left (measured in Studio's device emulator).
- **The top bar band** (region `TopBar`): Roblox's top bar is a band across the whole top (`GuiService.TopbarInset`); its own buttons end partway and the rest of the band is the game's. Rail and Profile put things there; Crest does not.

| | Where the module is | Energy numbers | On the phone (844 by 390) | On a small phone (667 by 375) |
| --- | --- | --- | --- | --- |
| Original | Top centre, the counter over a 470-wide plate | In the bar's middle | 40% of the width, 28% of the height; bar 360 | 49%, 28%; bar 284 |
| **A Crest (built)** | **Top centre, the counter over a 340-wide plate, the per cent in its bar** | **At the bar's right end** | **30%, 25%; bar 499** | **36%, 25%; bar 328** |
| B Rail | One row in the top bar band, from where Roblox's buttons end | On a tab of their own at the bar's right end | 43%, 13%; bar 502 | 46%, 13%; bar 331 |
| C Profile | Top-left corner under Roblox's buttons; the menus in one row in the band | Written in the bar with HUSS ENERGY, no tab | 29% (in the corner), 25%; bar 497 | 36%, 25%; bar 326 |
| **B Rail V2 (built, 2026-11-29)** | **The title alone in the band; HUSS Power above UPGRADES, the boosts beside it** | **At the bar's right end** | **title bar in the band; counter 140 wide at the right edge; bar 499** | **the same; bar 328** |

Measured 2026-11-25 in the UI lab (module as a share of the screen; bar length in design pixels; Crest as first built had a 310 plate, the numbers in the middle and a 50 bar). The values live in the code; this is a record of the comparison.

**Why Crest.** Scored against Andrew's nine criteria (the review page has the table): Crest keeps every word at its size and the module where players look for it, gives back a quarter of the width and a third of the area, fits every phone with room to the menus and the goal card, keeps its tap target out of the thumbstick's area, and uses only regions the HUD already had. Rail clears the most of the screen but spans about half the width with smaller words, runs edge to edge with the goal card and boosts on a small phone, and depends on how wide Roblox's own buttons are. Profile clears the top centre completely but moves menus players know into the band, crowds it on a small phone, sits just above where the thumbstick starts, and also depends on Roblox's buttons. From Profile, Crest took the energy numbers' move out of the bar's middle (but keeps the HUSS ENERGY tab). Andrew may choose another; the three stay in the lab. He did: B Rail V2 (below).

**B Rail V2: what players get on phones** (Andrew, 2026-11-29: *"I actually prefer B Rail over A Crest, with one important modification"*, the HUSS Power counter apart from the title). Built as `rail2` in `Layout.PHONE_DESIGNS` and made the default; Crest, Rail, Profile and the original stay in the lab.
- **The title bar** (status form `titlebar`, `Theme.glaze.hud.forms`): the title plate alone, in Roblox's top bar band from where its buttons end, a size up from B Rail's on every line now that the counter is not beside it. It is as wide as the band's room up to the goal card, at most its own width (`Hud.railWidth`), and still opens TITLES with the same hover, press and spring.
- **HUSS Power above UPGRADES** (group `power`, `Theme.glaze.hud.counter`): the counter's capsule on its own at the right edge, level with UPGRADES' right side, a set height of room under it so it clears the bubble standing out of UPGRADES and its HUSS POWER tab. Its number counts, pops on a gain and bursts gold when a payout lands, as before.
- **The boosts beside the counter**, in its row: the right edge has room for one row under the goal card, not two, and the boosts are what multiply the number beside them. The top band keeps the title bar and the goal card only.
- **The right edge, tighter** (`gaps`, `bandTop`): the band's pieces start 8 design pixels from the top (level with Roblox's own buttons), and the gaps between the counter, the progression column and the actions are 12. On the 844 by 390 phone, with its home bar, the counter stands about 15 pixels under the goal card and its tab 8 above UPGRADES' bubble (measured 2026-11-29).
- **The payout** ([[Reward Feedback]]): it flies to wherever the counter is drawn (`Hud.elements().power`). To a counter off to the side it shows the amount clear of it (left of it and lower, whatever angle the show-off's camera left the player at), goes out and a little down, then up into the counter from under its open side, so it passes under the goal card and the boosts and stays clear of UPGRADES; the sparks pop out to full size first. The receipt shows under the counter's row, against UPGRADES' left side, over the HUD (`Hud.receiptPlace`), so nothing moves to make room. The desktop's flight to the top centre is unchanged.

### Polish list (2026-11-30, on `ui-polish-2`)

Andrew's list of 2026-11-30 ([[Decision Log]]) changed three things in the layout; none moved a region or a size he had settled.

- **The Glaze menu is a choice of data** (`Layout.GLAZE_MENUS`, `GLAZE_MENU_DEFAULT`): `shop`, what players get, has SHOP two cells wide and REWARDS one cell in the last row; `rewards` is the menu before it. The wide button lays itself out as the wide REWARDS did, and while it has no note its name is larger (`wideAlone`). A one-cell button with a note wears it on a tab hanging from its bottom edge (`Theme.glaze.hud.noteTab`), which is why it stands in the last row; the menu's grid always counts that tab's room, shown or not, so nothing under it moves when the tab appears, and the overlap check sees it.
- **The power and title module keeps room over its counter** (`mobile.topRoom` in `Hud.luau`, `Theme.glaze.hud.boltClear`): the bolt breaks out of the counter's top by more than a desktop's or a tablet's margin, so the screen's edge cut it. The room is what keeps the bolt's box a few design pixels inside the screen; where the margin is already enough (a TV) it is none. The module is built again when the margin changes.
- **The counter's place off a phone is a choice of data too** (`Layout.POWER_PLACES`, `POWER_DEFAULT`). `side`, what a desktop gets since 2026-12-01, is the phone's B Rail V2: the title plate alone at the top centre (status form `plate`, with room over it for its trophy), the counter on its own above UPGRADES at a desktop's size (`Theme.glaze.hud.counterWide`), the boosts in its row. `top` is the module as it was, with the bolt's room: what a tablet and a TV keep (`side` applies to the desktop class only: a TV's right edge has no room for it), and the lab's `power top` on a desktop. Andrew asked for the two to be compared in Studio and the stronger chosen ([[Decision Log]], 2026-12-01): above UPGRADES the top centre is half as tall, a payout's flight crosses nothing and its receipt leaves the middle of the screen, and the right edge keeps 33 to 35 design pixels between its top and bottom with four boosts and the LOCK IN badge, where the other place kept 63 to 65 ([[Playtest Log]]).

The energy bar's AUTO tab (Auto HUSS: [[HUD and Panels]]) stands on the bar's top edge at its right end, inside the bar's own width, and gives way on a short bar: the rate is dropped, then the tab, if HUSS ENERGY leaves it no room.

## States

![[35-ui-layout-states.jpg]]

- **SHOW OFF** uses the game's own rules: the stage you stand on (`Venues.at`), whether it is yours (`Venues.unlocked`) and the energy a show-off needs (`Config.SHOWOFF_MIN_FRACTION` of capacity; on `progression-fixes` the server's `derived.showMin`, [[HUSS Energy]]). It is *away* (dimmer, still filling; pressing it guides you to a stage), *charging* (pink rising from the bottom, the percentage on its tab), *ready* (pink, with a pop and a ring as it becomes possible, then a gentle breath and a sweep of light; the tab shows the payout, gold for a full send) or *closed* (a lock, GUEST LIST). Its label grows with the button.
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
- **Sizes and text** come from the tokens. If text does not fit, shorten the copy or move detail elsewhere; do not shrink it below the type scale. A new kind of button lays its insides out from its size, as the menu and progression buttons do.
- **Keep the obstacles clear:** the top bar, bottom left on touch, the jump button's corner. On a phone no button goes in the thumbstick's area (the left 40% under the first third below the top bar: a touch there must start moving), and a long piece stops at the thumb's reach (`Layout.ROBLOX.thumb`).
- **On a phone in the Glaze look** a phone design may place a group elsewhere (`Layout.PHONE_DESIGNS`): a new group needs an entry there only where it should differ.
- **A note on a menu button:** give its `MENU` entry a `note` key and call `Hud.setMenuNote(key, text, short, tone)`: a wide button shows `text` under its name, a one-cell button `short` on its hanging tab in the colour `tone`.
- **Check it** with `bash tools/uilab/matrix.sh` (the overlap check for every layout on seven emulated screens: the small 16:9 phone, and a wide, short one like Andrew's Studio window) in a fresh profile and in a late one with `client boosts on`, and look at it with `guides on` in the [[UI Lab]]. The check also prints the room left between the top and the bottom of the right edge.

![[36-ui-layout-guides.jpg]]

> [!question] Open questions
> - Does Roblox open the player list at the top right in a live server, with other players in it, on desktop or console? It is closed in Andrew's Studio sessions. If it opens by itself, it covers the goal card until the player closes it.
> - Should the jump button hide during play so HUSS can take its corner on phones? A gameplay decision ([[UI Layout Research]]).
> - TV detection: the research says to use `GuiService.ViewportDisplaySize`; the HUD still uses `IsTenFootInterface`. Not tested on a console either way.
> - Do the gamepad's selection outlines (`SelectionImageObject`) show as intended? Not seen with a gamepad.
> - B (Dock) and C (Band) overlap other pieces when five boosts show: their boosts sit mid-right where the actions or the dock are. They are kept as references, not maintained.
> - Is the left thumb's reach (`Layout.ROBLOX.thumb`) right on real phones, for the long energy bar's left end? Judged from Roblox's thumbstick in Studio, not from thumbs.

## Related

- [[UI Design System]] · [[UI System]] · [[HUD and Panels]] · [[UI Lab]] · [[Reward Feedback]]
- [[UI Layout Research]] · [[UI Store Research]]
