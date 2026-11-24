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
| `client device <phone\|phoneSmall\|tablet\|laptop\|desktop\|off>` | Lays the UI out as that screen inside the viewport, at its own size in points, with its safe areas |
| `client overlay on\|off` | Marks where Roblox's own controls sit (top bar, thumbstick, jump button, notch): captures cannot show them |
| `client gallery on\|off` | Every component, colour, state and icon on one screen ([[UI Design System]]) |
| `client open <panel> [tab]`, `close`, `results`, `hud off` | A panel, the payout card, the HUD hidden |
| `client uisync` | Flashes the corner square: "capture this" |

## Capturing

1. Start a Studio recording (`video_capture`; it stops at thirty seconds).
2. `bash tools/uilab/shots.sh "<name>|<commands>|<settle seconds>" ...` runs the states one after another and flashes once per shot.
3. `python tools/uilab/stills.py <recording> <dir> --rect x:y:w:h <names...>` cuts one still per flash, cropped to the device (`device` prints the rectangle); `--sheet` lays them out together.
4. `python tools/uilab/compare.py <before dir> <after dir> <out dir>` pairs stills of the same name, labelled.

Stills and comparisons for review go in `review/ui/` (local, not in Git).

## Designing before building

`python tools/ui/serve.py` serves `assets/ui` on `http://127.0.0.1:38921/` for the browser pane: the direction mockups (`prototypes/directions.html`) and the icon atlas (`atlas.html`, which saves the atlas back through the same server). Mocking in HTML first is minutes per round; a change in Luau needs a rebuild.

## Limits

- **Code changes need a rebuild** (about a minute); state, devices and screens switch instantly.
- **Captures are the Studio viewport's size** (about 1420 x 614 here): a desktop screen is drawn small. They also miss Roblox's own interface: the overlay marks where it is, from Roblox's published sizes, approximately.
- **An unfocused Studio window runs at 15 frames a second**: fine for stills, not for judging animation.
- Do not use `uisync` as a shot's own command in `shots.sh`: it flashes twice and every still after it is cut from the wrong moment.
- Emulating a device changes only the UI's layout. The 3D view keeps the viewport's shape, so the world in a phone capture is cropped, not reframed.

## Related

- [[UI Design System]] · [[UI System]] · [[HUD and Panels]]
- [[Animation Lab]] · [[Visual Verification]] · [[Build and Tooling]]
