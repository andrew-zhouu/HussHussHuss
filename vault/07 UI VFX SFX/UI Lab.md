---
area: ui-vfx-sfx
status: implemented
updated: 2026-11-24
sources:
  - StarterPlayerScripts/Client/DevTools.luau
  - ServerScriptService/Server/DevService.luau
  - StarterPlayerScripts/Client/UI/Screen.luau
  - tools/uilab/shots.sh
  - tools/uilab/stills.py
  - tools/uilab/compare.py
  - tools/uilab/matrix.sh
  - tools/ui/serve.py
---
# UI Lab

How the interface is looked at while it is being made: any screen, any progression state, any device, captured cleanly, without playing to it. Built 2026-11-24 for the UI overhaul, on the model of the [[Animation Lab]].

## What it is

The game itself, in a Studio playtest (`tools\dev.ps1 cycle`, then Play), with Studio-only commands sent through the dev link. Nothing is mocked: the HUD, the panels, purchases, unlock rules and announcements are the real ones, so what the lab shows is what players get.

| Command | Does |
| --- | --- |
| `server scenario <fresh\|starter\|early\|mid\|late\|broke\|max>` | Puts the profile in that state: power, rank, upgrades, balls, moves, venues and zones, boosts |
| `server notify <kind>` | Sends a real announcement with sample contents: `rank`, `ball`, `move`, `venue`, `zone`, `discovered`, `lockin`, `hype`, `reward`, `cheer`, `townlock`, `toast`, or `burst` (four at once) |
| `client device <phone\|phoneSmall\|tablet\|laptop\|desktop\|wide\|console\|off>` | Lays the UI out as that screen inside the viewport, at its own size in points, with its safe areas. `wide` is a wide, short window: Andrew's Studio play window, 1421 by 609 |
| `client overlay on\|off` | Marks where Roblox's own controls sit (top bar, thumbstick, jump button, notch): captures cannot show them |
| `client gallery on\|off` | Every component, colour, state and icon on one screen ([[UI Design System]]) |
| `client layout <split\|shelf\|inset\|rail\|dock\|band>` | Switches the HUD arrangement ([[UI Layout]]). Any but the default puts LAB LAYOUT and its name over the test-session tag, so a candidate left on is not taken for the game |
| `client sizes <huss> <show> [gap]`, `sizes key=value ...`, `sizes off` | Tries other sizes: HUSS, SHOW OFF and the gap between them, or any size token (`sizes navCell=112x104 navIcon=62 navText=18 navGap=14 tile=252x92 energy=640x48 energyText=26`); prints the sizes in use. While trial sizes are on, the screen says LAB SIZES |
| `client gap <region> <px>`, `gap off` | Tries another space between the groups in a region (`BottomRight`: between the progression stack and the actions it stands on); prints every region's gap. While one is on, the screen says LAB SIZES |
| `client boosts on\|some\|off` | Every kind of boost at once (energy, power, server hype, a venue event), two of them, or none, on this client only, for the top right as a player progresses; the LOCK IN multiplier comes with a scenario |
| `client reward fly\|ticker\|stamp\|card` | How an ordinary show-off pays out ([[Reward Feedback]]); `card` is the old payout card after every show-off |
| `client popups on\|show\|off` | Records everything that takes the screen while you play (banners, cards, hints, toasts, rank-ups on the rank pill), each payout's presentation and why (CARD and its milestone, or light), and each full tank; `show` prints it. For finding the source of an unwanted popup in a run of real play |
| `client reward play [ordinary\|full\|record\|debut\|lockin\|first]` | That payout with sample numbers, the HUSS Power counter held back and counted up as for a real one; `click PayoutReceipt` presses the receipt |
| `client guides on\|off` | Outlines the safe area less the margin, each region and each group, over a 40 px grid |
| `client overlaps` | Lists, and marks in red, HUD pieces that overlap each other or Roblox's controls; prints the room left between the top and the bottom of the right edge |
| `client stress on\|off` | An extra menu button, a long hint and a long toast; with `server power 9e20` for long numbers |
| `client states on\|off` | Every state of SHOW OFF, HUSS, a menu button and a buy button on one screen |
| `client open <panel> [tab]`, `close`, `results`, `hud off` | A panel, the payout card, the HUD hidden |
| `client uisync` | Flashes the corner square: "capture this" |

## Capturing

1. Start a Studio recording (`video_capture`; it stops at thirty seconds).
2. `bash tools/uilab/shots.sh "<name>|<commands>|<settle seconds>" ...` runs the states one after another and flashes once per shot.
3. `python tools/uilab/stills.py <recording> <dir> --rect x:y:w:h <names...>` cuts one still per flash, cropped to the device (`device` prints the rectangle); `--sheet` lays them out together.
4. `python tools/uilab/compare.py <before dir> <after dir> <out dir>` pairs stills of the same name, labelled.

A shot's name can carry a folder and its own rectangle (`phone/court@46:0:1328:614`), so one recording can hold several devices; `w <seconds>` in a shot's commands waits. `python tools/uilab/grid.py <out.png> <label>=<still> ...` lays stills side by side with labels.

`bash tools/uilab/matrix.sh [layouts...]` runs `overlaps` for each layout on seven screens (desktop, laptop, wide, console, tablet, phone, small phone) and prints one line each: the check to run after any layout change, in a fresh profile and in a late one (`server scenario late`, `client boosts on`). It puts back the layout it found; do not cut it short (piping it into `head` stops it before that).

A recording is the whole viewport scaled a little smaller, by different amounts across and down (1408 by 560 for 1421 by 574): `stills.py` scales a rectangle's x and y separately. Stills cut before 2026-11-24's proportions pass used one factor for both and lose a few pixels at the right edge.

Motion (a reward, a card) is judged from recordings of real show-offs at full speed: `server energy 1`, then `server show party` (or a venue's id) inside a recording. A recording that runs past about thirty seconds is cut off there, so keep one sequence per recording. Studio clears its own recordings when it restarts: copy what you keep into `review/` first.

Stills and comparisons for review go in `review/` (local, not in Git): `review/ui/` for the first overhaul, `review/ui-layout/` for the layout pass, `review/ui-hybrid/` for the hybrid pass, `review/ui-polish/` for the polish pass (with real show-offs in `motion/`), `review/ui-proportions/` for the proportions pass.

## Designing before building

`python tools/ui/serve.py` serves `assets/ui` on `http://127.0.0.1:38921/` for the browser pane: the direction mockups (`prototypes/directions.html`) and the icon atlas (`atlas.html`, which saves the atlas back through the same server). Mocking in HTML first is minutes per round; a change in Luau needs a rebuild.

## Limits

- **Code changes need a rebuild** (about a minute); state, devices and screens switch instantly.
- **Captures are the Studio viewport's size** (about 1420 x 614 here): a desktop screen is drawn small. They also miss Roblox's own interface: the overlay marks where it is, from Roblox's published sizes, approximately.
- **An unfocused Studio window runs at 15 frames a second**: fine for stills, not for judging animation.
- Do not use `uisync` as a shot's own command in `shots.sh`: it flashes twice and every still after it is cut from the wrong moment.
- Roblox leaves its top-bar inset out of `AbsolutePosition`, even in a ScreenGui that ignores the inset: the lab adds `GuiService:GetGuiInset()` back before it compares positions.
- Emulating a device changes only the UI's layout. The 3D view keeps the viewport's shape, so the world in a phone capture is cropped, not reframed.

## Related

- [[UI Design System]] · [[UI Layout]] · [[UI System]] · [[HUD and Panels]]
- [[Animation Lab]] · [[Visual Verification]] · [[Build and Tooling]]
