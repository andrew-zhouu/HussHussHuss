---
area: ui-vfx-sfx
status: implemented
updated: 2026-12-01
sources:
  - StarterPlayerScripts/Client/DevTools.luau
  - StarterPlayerScripts/Client/UI/Onboarding.luau
  - StarterPlayerScripts/Client/UI/CinematicSkip.luau
  - ServerScriptService/Server/DevService.luau
  - StarterPlayerScripts/Client/UI/Screen.luau
  - tools/uilab/shots.sh
  - tools/uilab/stills.py
  - tools/uilab/compare.py
  - tools/uilab/matrix.sh
  - tools/ui/serve.py
  - tools/ui/art_preview.py
  - StarterPlayerScripts/Client/DevArtPreview.luau
  - StarterPlayerScripts/Client/UI/BallCollection.luau
---
# UI Lab

How the interface is looked at while it is being made: any screen, any progression state, any device, captured cleanly, without playing to it. Built 2026-11-24 for the UI overhaul, on the model of the [[Animation Lab]].

## What it is

The game itself, in a Studio playtest (`tools\dev.ps1 cycle`, then Play), with Studio-only commands sent through the dev link. Nothing is mocked: the HUD, the panels, purchases, unlock rules and announcements are the real ones, so what the lab shows is what players get. A second build can run in its own Studio window with a dev link of its own port, so a playtest left running is never stopped ([[Build and Tooling]]).

| Command | Does |
| --- | --- |
| `server scenario <fresh\|starter\|early\|mid\|late\|broke\|max>` | Puts the profile in that state: power, rank, upgrades, balls, moves, venues and zones, boosts |
| `server notify <kind>` | Sends a real announcement with sample contents: `rank`, `ball`, `move`, `venue`, `zone`, `discovered`, `lockin`, `hype`, `reward`, `cheer`, `townlock`, `toast`, or `burst` (four at once) |
| `client device <phone\|phoneSmall\|phoneLarge\|phoneAndroid\|tablet\|laptop\|desktop\|wide\|console\|off>` | Lays the UI out as that screen inside the viewport, at its own size in points, with its safe areas. `wide` is a wide, short window: Andrew's Studio play window, 1421 by 609. `phoneLarge` (932 by 430) and `phoneAndroid` (800 by 360, the shortest) since 2026-11-25 |
| `client mobile [original\|crest\|rail\|rail2\|profile\|default] [clean]` | The phone design the Glaze HUD uses on a phone ([[UI Layout]], the mobile pass): `default` is what players get (B Rail V2 since 2026-11-29; it was Crest). It also prints where the HUSS Power counter is and whether it stands on its own. Any other puts LAB PHONE and its name over the test-session tag, unless `clean` (a capture that labels its own pictures). Alone, it prints the design, the module's form, place and size and the energy bar's. Since 2026-11-25 |
| `client menu [shop\|rewards\|default]` | The Glaze menu the HUD shows (`Layout.GLAZE_MENUS`): `shop` is what players get (SHOP two cells wide, REWARDS one cell with its hanging tab), `rewards` the menu before 2026-11-30. Alone, it prints each button's size and note. The screen says LAB MENU off the default. On `ui-polish-2` |
| `client power [top\|side\|default]` | Where the HUSS Power counter stands off a phone in the Glaze look (`Layout.POWER_PLACES`): `side` is what a desktop gets since 2026-12-01 (the phone's arrangement: the title alone at the top centre, the counter above UPGRADES with the boosts beside it); `top` is the counter over the title at the top centre, the desktop's fallback and what a tablet and a TV keep. It prints where the module and the counter are and how far the bolt's top is from the screen's. The screen says LAB POWER off the default. On `ui-polish-2` |
| `client sale [test on\|off]` | The shop's sale with stand-in ids and prices, since nothing is for sale yet: every item gets a regular price (the one in `Config`), about two in three a lower price "from Roblox", in a sale ending in a little over two days. The sign, the flags, the struck prices and the SHOP button's note then show as a real sale's would; a press is logged, no prompt opens. The screen says LAB SALE. Alone, it prints what each item shows and why not. On `ui-polish-2` |
| `client auto` | What the HUD says about Auto HUSS: the upgrade's rate, what it adds a second, the tab's words, how many automatic HUSSes it has shown (`server upgrade auto <level>` sets the upgrade; the `early` scenario has it). On `ui-polish-2` |
| `client hpop [on\|off]` | HUSS POP-UPS as the player's saved setting. On `ui-polish-2` |
| `client touch on\|off\|auto` | Lays the HUD out as a touch screen, or not, whatever the input says. Studio's device emulator can report a mouse as well as touch, which lays the HUD out as a desktop: `touch on` shows the phone layout there |
| `client look <classic\|glaze>` | Switches the interface's look live ([[UI Overhaul 2]]): the HUD, the goal card and an open window build themselves again in it. Without an argument it says which look is on, whether the Glaze icon atlas is uploaded, and whether the reduced motion is in force. On the `ui-overhaul-2` branch since 2026-11-25; the branch's default is `glaze`, so leave it there |
| **F6** (key) | In a Studio playtest, flips the look between `classic` and `glaze` and says which is on in a toast: for comparing the two while playing, with no command line. Taken whatever Roblox's "processed" flag says (in a Studio playtest function keys arrive already processed, as F7 showed). Since 2026-11-25 |
| `client fx reduce on\|off` | REDUCE EFFECTS, as the player's setting (it is saved like one): stills the Glaze motion as well as the effects ([[Sound System]]) |
| `client overlay on\|ghost\|off` | Marks where Roblox's own controls sit (top bar, thumbstick, jump button, notch): captures cannot show them. `ghost` draws them as they look instead (a dark pill for the top bar's buttons, the thumbstick's ring at rest, the jump button with its arrow), translucent, at the sizes measured in Studio's device emulator: for judging a composition |
| `client gallery on\|off` | Every component, colour, state and icon on one screen ([[UI Design System]]) |
| `client layout <split\|shelf\|inset\|rail\|dock\|band>` | Switches the HUD arrangement ([[UI Layout]]). Any but the default puts LAB LAYOUT and its name over the test-session tag, so a candidate left on is not taken for the game |
| `client sizes <huss> <show> [gap]`, `sizes key=value ...`, `sizes off` | Tries other sizes: HUSS, SHOW OFF and the gap between them, or any size token (`sizes navCell=112x104 navIcon=62 navText=18 navGap=14 tile=252x92 energy=640x48 energyText=26`); prints the sizes in use. While trial sizes are on, the screen says LAB SIZES |
| `client gap <region> <px>`, `gap off` | Tries another space between the groups in a region (`BottomRight`: between the progression stack and the actions it stands on); prints every region's gap. While one is on, the screen says LAB SIZES |
| `client boosts on\|some\|off` | Every kind of boost at once (energy, power, server hype, a venue event), two of them, or none, on this client only, for the top right as a player progresses; the LOCK IN multiplier comes with a scenario |
| `client reward fly\|ticker\|stamp\|card` | How an ordinary show-off pays out ([[Reward Feedback]]); `card` is the old payout card after every show-off |
| `client popups on\|show\|off` | Records everything that takes the screen while you play (banners, cards, hints, toasts, rank-ups on the rank pill), each payout's presentation and why (CARD and its milestone, or light), and each full tank; `show` prints it. On `tutorial-overhaul` also the tutorial's phases, words, arrivals and skips. For finding the source of an unwanted popup in a run of real play |
| `client reward play [ordinary\|full\|record\|debut\|lockin\|first]` | That payout with sample numbers, the HUSS Power counter held back and counted up as for a real one; `click PayoutReceipt` presses the receipt |
| `client guides on\|off` | Outlines the safe area less the margin, each region and each group, over a 40 px grid |
| `client overlaps` | Lists, and marks in red, HUD pieces that overlap each other or Roblox's controls; prints the room left between the top and the bottom of the right edge |
| `client stress on\|off` | An extra menu button, a long hint and a long toast; with `server power 9e20` for long numbers |
| `client states on\|off` | Every state of SHOW OFF, HUSS, a menu button and a buy button on one screen |
| `client open <panel> [tab]`, `close`, `results`, `hud off` | A panel, the payout card, the HUD hidden. In the Glaze look `open more daily\|drills\|gifts` opens REWARDS, `open more store` SHOP and `open more settings\|codes` SETTINGS (each entry's own window) |
| `client uisync` | Flashes the corner square: "capture this" |
| `client balls show\|grid\|select <n>\|buy\|celebrate\|info` | Drives the Foil collection, the Glaze look's BALLS window (`open balls` opens it): its view, the ball in the middle, a press of its big button (the real purchase, with its sequence; refused with the server's own words when it is not affordable), the set-complete moment without a purchase (for a capture), and `info`: the layout it chose, how far it is scaled to fit, touch sizes, the view, the ball and its state, the button's form. `click BuyBall_<n>` (the classic panel's names) shows ball n and presses the button; `click BallsPrev`, `BallsNext`, `BallsView`, `BallsAction` and `PanelClose` press its controls. Since 2026-11-25 ([[UI Overhaul 2]]) |
| `client moves select <n>\|press\|info` | Drives the Foil MOVES window (`open moves`): the move on the stage, a press of its button (a real buy or equip). `click Move_<n>` (the classic names) stages move n and presses. Since 2026-11-25 |
| `client lockin press\|info` | The Foil LOCK IN window (`open lockin`): `press` is one press, so the first only arms TAP AGAIN!; a second within the window LOCKS IN for real. `info` names the confirmation's stage: idle, arming (the gold bar filling: a press does nothing), armed, sending. `click LockInButton` is the same one press |
| `client lockin double <ms>`, `lockin confirm` | Two presses that many ms apart on the open LOCK IN window's button, in either look, as a fast double click makes them: what each did and the LOCK IN level before and after; `confirm` names the stage of the confirmation both looks share (`LockInConfirm`). Since 2026-11-25 |
| `server titles <index> [share]` | A test session's all-time HUSS Power set to where title `index` starts plus `share` (0 to 1) of the way to the next, for the title plate and TITLES (`open titles`); going up announces the new title as the game does. Dev only, since 2026-11-25 |
| `client titles`, `client status` | What the HUD's title plate and the open TITLES window show; the Glaze HUD's energy bar (its size, words, tab and how see-through it is), HUSS's full state, SHOW OFF's tab, every menu bubble (shown, text, tone, size) and the claims. Since 2026-11-25 |
| `server rewards <gifts> <drills> <daily>` | A test session's claims: today's playtime set so that many gifts are ready, that many drills done and not claimed, and today's daily reward ready (1) or taken (0). Nothing is granted. Dev only, since 2026-11-25 |
| `server lockin <level> [share\|ready]` | A test session's LOCK IN level and the HUSS Power earned this run, as a share of that level's requirement (`ready` = exactly enough), for LOCK IN's states. Dev only |
| `client glaze info\|tab <daily\|drills\|gifts>\|shop test on\|off` | The Glaze everyday windows (`open upgrades`, `open venues`, `open more <daily\|store\|settings>`): what the open one shows; REWARDS' tab; `shop test on` shows every shop product on sale with a stand-in id and logs a press instead of opening the Robux prompt (`off` restores the real ids). `click Buy_<id>`, `Amount_<1\|10\|max>`, `Tab_<tab>`, `ClaimDaily`, `ClaimDrill_<n>`, `ClaimGift`, `RedeemCode`, `Setting_<key>_down\|up`, `Venue_<id>_Guide`, `Zone_<id>_Guide` press their buttons in either look |
| `client glaze fake venue\|zone [n]`, `glaze fake off` | Adds n stand-in copies of the last venue or training zone on this client only, to see a longer row (nothing reaches the server) |
| `client foil delay <seconds>` | Every Foil window's request (buy, equip, LOCK IN) waits that long before it goes: a slow server, to try a press, a close and reopen and a second press. `foil` alone says whether a request is out |
| `client skip`, `client skipat <s> [end]` | Skips the running SHOW OFF cinematic by the SKIP pill's own path, now, or `s` seconds after the next one starts (`end`: before its end); says whether it happened and why not ([[Show-Off Cinematics]]). On `showoff-advanced` since 2026-11-30 |
| `client cinematics on\|off\|status\|timings` | SHOW-OFF CINEMATICS as the player's saved setting; `status` the show-off's state (presented, skipped, camera, subject, HUD, screen held, HUSS); `timings` the payout time of the last show-offs, skipped or not. `client state` appends the same status. On `showoff-advanced` |
| `client camlog <s> [next]` | The camera frame by frame for that long (now, or from the next show-off): steps, subject changes, distance to the chest. On `showoff-advanced` |
| `client skippill show\|hide\|check` | The SKIP pill and the letterbox without a show-off, for captures; `check` measures the pill and its touch target against HUSS, SHOW OFF and Roblox's controls on the current device. On `showoff-advanced` |
| `client skipfail pill\|follow\|off` | The next show-off's pill, or its camera's body follow, fails once on purpose, to prove the move still ends cleanly. On `showoff-advanced` |
| `server moveshows [clear [id]]` | The show-offs performed with each move (the first of each plays its cinematic with SHOW-OFF CINEMATICS off); `clear` forgets them, all or one move's. `server roundtrip` also prints them and the setting. On `showoff-advanced` |
| `client tutorial <action>` | The first-time tutorial ([[First-Time Tutorial]]), on `tutorial-overhaul` since 2026-12-01: `status` (the default: the phase and how long it has run, the server's step, the words on screen, the hand, the guide and the pad, what of the HUD has arrived and when, the pill, the input, the timeline of phases), `skip` (the pill's own path), `howto` (opens HOW TO PLAY), `rects` (HUSS, SHOW OFF, the energy bar, UPGRADES, the counter and the title, held or shown, to prove nothing moved), `again` (a first session over again, the opening included), `rejoin` (the join path a later join takes), `guide` (the chip's arrow against the true direction, and whether it is on screen, clear of the HUD and of the character), `check` (every tutorial piece against the character's box, the HUD and Roblox's controls, with the words' and the chip's size in points), `motion` (three samples of each piece's place, to see whether anything moves), `reduce on\|off` (REDUCE EFFECTS as the setting reads it), `stall <s>` (the late hints' wait) |
| `client firstshow [two\|beats\|off]` | The first show-off's cut timing (`ShowOffController.FIRST_CUTS`; `off`: the ordinary cuts); with no timing it only reports. Each call prints the timing in use and how the last show-off and its payout went: its cuts as filmed, when the amount showed and landed, how long `Results.busy()` held after the move. On `tutorial-overhaul` |
| `client intro [status\|finish]` | Plays the opening again as on a first join (`Intro.replay`); `status`: when the first HUSS and the first step came, when the camera was home and the lines gone; `finish`: `Intro.finish()`. On `tutorial-overhaul` |
| `client art preview [on\|force\|off\|status]` | The collection art and the Glaze icons for whatever is not uploaded yet (below); `force` shows every picture in the data, uploaded or not, for art changed since its upload. `status` also prints the Lua heap |

## Capturing

1. Start a Studio recording (`video_capture`; it stops at thirty seconds).
2. `bash tools/uilab/shots.sh "<name>|<commands>|<settle seconds>" ...` runs the states one after another and flashes once per shot.
3. `python tools/uilab/stills.py <recording> <dir> --rect x:y:w:h <names...>` cuts one still per flash, cropped to the device (`device` prints the rectangle); `--sheet` lays them out together.
4. `python tools/uilab/compare.py <before dir> <after dir> <out dir>` pairs stills of the same name, labelled.

A shot's name can carry a folder and its own rectangle (`phone/court@46:0:1328:614`), so one recording can hold several devices; `w <seconds>` in a shot's commands waits. `python tools/uilab/grid.py <out.png> <label>=<still> ...` lays stills side by side with labels.

`bash tools/uilab/matrix.sh [layouts...]` runs `overlaps` for each layout on seven screens (desktop, laptop, wide, console, tablet, phone, small phone) and prints one line each: the check to run after any layout change, in a fresh profile and in a late one (`server scenario late`, `client boosts on`). It puts back the layout it found; do not cut it short (piping it into `head` stops it before that).

A recording is the whole viewport scaled a little smaller, by different amounts across and down (1408 by 560 for 1421 by 574): `stills.py` scales a rectangle's x and y separately. Stills cut before 2026-11-24's proportions pass used one factor for both and lose a few pixels at the right edge. On 2026-11-25 (UI Overhaul 2 Stage 1) stills cut with `--viewport 1421:574` and a device rectangle still lost about 10 pixels on the right, and full frames of the `wide` and `off` presets lost the right edge's last pixels: for those two, a `screen_capture` (its file is the newest `mcp-Roblox_Studio-blob-*.jpg` in the session's tool-results folder) is the reliable still ([[Known Issues]]).

Pressing and hovering for a recording: the Studio MCP `user_mouse_input` also takes an `instance_path` (`LocalPlayer.PlayerGui.HussHud.Root.PanelBackdrop.BallCollectionFit.BallCollection.Face.Meter.Well.Slot_10`), which needs no coordinates; `user_keyboard_input` sends gamepad buttons too (`ButtonA`, `ButtonY`, `ButtonL1`, `DPadLeft`...), but they do not make Roblox report a gamepad as the last input, so focus rings and button glyphs show only at the `console` preset. With coordinates, it takes viewport coordinates *without* the top-bar inset, while the lab's positions (`AbsolutePosition` plus `GetGuiInset()`) include it: subtract the inset (58 here) or the pointer lands one button lower. To measure motion rather than watch it, log a property per `RenderStepped` from `execute_luau` (Client) while the input arrives (a delayed devlink command in the background, or `user_mouse_input`).

Motion (a reward, a card) is judged from recordings of real show-offs at full speed: `server energy 1`, then `server show party` (or a venue's id) inside a recording. A recording that runs past about thirty seconds is cut off there, so keep one sequence per recording. Studio clears its own recordings when it restarts: copy what you keep into `review/` first.

**In Studio's device emulator** (Andrew turned it on to look at the phone HUD, 2026-11-25; it stays on across restarts and new windows): the viewport is the emulated screen (750 by 381) with Roblox's real thumbstick, jump button and top bar, and recordings are 624 by 288, scaled unevenly. Roblox's top bar covers the screen's top-left corner, so the capture flash there never shows: move the lab's `PlayerGui.UILab.Sync` square to the bottom edge's middle for the session (`execute_luau`, Client) and cut stills with `review/mobile-hud/work/grab.py`, which looks for it there and stretches each still back to the screen's proportions. The UI lab's own devices are then drawn inside that screen: hide `PlayerGui.TouchGui` (its controls stand where the real screen's are) and use `overlay ghost`.

Stills and comparisons for review go in `review/` (local, not in Git): `review/mobile-hud/` for the mobile pass (open `index.html`), `review/ui/` for the first overhaul, `review/ui-layout/` for the layout pass, `review/ui-hybrid/` for the hybrid pass, `review/ui-polish/` for the polish pass (with real show-offs in `motion/`), `review/ui-proportions/` for the proportions pass, `review/ui2/stage1/` for UI Overhaul 2's Stage 1 (`glaze-<preset>.jpg`, `classic-<preset>.jpg`, `press.mp4`, `window.mp4`), `review/ui2/stage3a/` for its Stage 3A (`moves-<preset>.jpg`, `lockin-<preset>.jpg`, `moves-state-*.jpg`, `lockin-state-*.jpg`, `moves-buy.mp4`, `lockin.mp4`, `reduced.mp4`, `classic-moves.jpg`, `classic-lockin.jpg`), `review/ui2/stage2/` for its Stage 2 (`show-<preset>.jpg`, `grid-<preset>.jpg`, `state-<scenario>-<which>.jpg`, `buy.mp4`, `browse.mp4`, `reduced.mp4`, `classic-balls.jpg`).

## The art preview

**The Glaze icons too:** `python tools/ui/art_preview.py ball move form icons` adds the Glaze icon atlas (`atlas_glaze.png`, the kind `icons`); the client hands it to `Icons.override`, so every Glaze and Foil surface shows the sticker icons as they will look once the atlas is uploaded. `look` reports which icons are in use. A playtest can start in the classic look with the Workspace attribute `LabStartLook = "classic"` set before Play (never saved), to compare it with a switch back to classic.

The collection art ([[UI Overhaul 2]]) shows through `Art.apply`, which has nothing to show until its atlases are uploaded. So that the pictures can be judged in Studio before that, `python tools/ui/art_preview.py` (balls by default; `ball move form` for every kind; `--size N`; `--clean`) cuts each picture from its atlas in `assets/ui/build/`, deflates it and writes it, base64-encoded, into small ModuleScripts in `devart/` at the repository's root, each under about 190,000 characters. `devart/` is git-ignored and only `dev.project.json` maps it (as `StarterPlayerScripts.DevArt`, an optional path: the build works without it); a release build (`default.project.json`) never carries it. In a Studio playtest `DevArtPreview.luau` decodes it into EditableImages a few milliseconds a frame, three seconds after the client starts, and hands each to `Art.override`; an open collection shows them at once. Since the upload of 2026-11-25 it skips every picture whose atlas has an id, so a playtest draws what players will see, and when everything is uploaded it does not load at all (`status` says `not needed`); `art preview force` brings it back for art changed since its upload. Measured 2026-11-25: the twelve balls at the atlases' own 511 pixels in about 1 to 2.5 seconds (focused or not), no hitch seen; see [[Playtest Log]].

## A second build beside the main one

Since 2026-11-30 (`ui-polish-2`) a build can be tested in its own Studio window without stopping a playtest that is already running: the dev link's port is 38917 unless the place's Workspace has the attribute `DevLinkPort`, and `tools/devlink.js` listens and sends on `DEVLINK_PORT` when it is set. A copy of `dev.project.json` with `"$attributes": { "DevLinkPort": 38927 }` on Workspace, built to its own file name and opened beside the main place, talks only to `DEVLINK_PORT=38927 node tools/devlink.js serve`; commands for one playtest never reach the other. The copy of the project file is not tracked ([[Build and Tooling]]).

## Designing before building

`python tools/ui/serve.py` serves `assets/ui` on `http://127.0.0.1:38921/` for the browser pane: the direction mockups (`prototypes/directions.html`) and the icon atlas (`atlas.html`, which saves the atlas back through the same server). Mocking in HTML first is minutes per round; a change in Luau needs a rebuild.

## Limits

- **Code changes need a rebuild** (about a minute); state, devices and screens switch instantly.
- **Captures are the Studio viewport's size** (about 1420 x 614 here): a desktop screen is drawn small. They also miss Roblox's own interface: the overlay marks where it is, from Roblox's published sizes, approximately.
- **An unfocused Studio window runs at 15 frames a second**: fine for stills, not for judging animation.
- Do not use `uisync` as a shot's own command in `shots.sh`: it flashes twice and every still after it is cut from the wrong moment.
- Roblox leaves its top-bar inset out of `AbsolutePosition`, even in a ScreenGui that ignores the inset: the lab adds `GuiService:GetGuiInset()` back before it compares positions.
- Emulating a device changes only the UI's layout. The 3D view keeps the viewport's shape, so the world in a phone capture is cropped, not reframed.
- A device emulated inside a smaller viewport is drawn smaller than the real screen, and text sized to fit (`TextScaled` with a least size) can wrap where it would not: SHOW OFF's label read SHOW at the `phone` preset inside Studio's 750 by 381 emulator, and SHOW OFF on the emulator's own screen (2026-11-25). Judge small text on a screen drawn at its own size.

## Related

- [[UI Design System]] · [[UI Layout]] · [[UI System]] · [[HUD and Panels]]
- [[Animation Lab]] · [[Visual Verification]] · [[Build and Tooling]]
