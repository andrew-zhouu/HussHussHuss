---
area: ui-vfx-sfx
status: implemented
updated: 2026-11-24
sources:
  - StarterPlayerScripts/Client/UI/Theme.luau
  - StarterPlayerScripts/Client/UI/Kit.luau
  - StarterPlayerScripts/Client/UI/Icons.luau
  - StarterPlayerScripts/Client/UI/Screen.luau
  - assets/ui/icons/make_icons.py
  - assets/ui/atlas.html
  - assets/ui/prototypes/directions.html
---
# UI Design System

The look every screen is built in since the UI overhaul of 2026-11-24, and the rules for adding to it. The parts themselves are in [[UI System]]; what is on screen is in [[HUD and Panels]]; how to look at it is the [[UI Lab]].

> [!warning] Built and seen in Studio only
> Not yet reviewed by Andrew, not seen on a real phone, and the uploaded icon atlas has not been checked from a second account (moderation). See [[Verification Status]].

![[30-ui-design-system.jpg]]

## The direction: "Courtside Candy"

Three directions were mocked in HTML over a real frame of the night court (`assets/ui/prototypes/directions.html`, `?d=a|b|c`): **A, Courtside Candy** (royal-blue panels, cream cards, basketball-orange headers), **B, Neon Night** (violet glass and neon edges) and **C, Sticker Montage** (cream paper, hard sticker shadows, tape labels). A won: it is the most readable against a dark town, the blue and orange say basketball at once, and the light cards give prices and names the contrast that B's dark-on-dark lacked. C was the funniest but the least like a premium simulator. A keeps one thing from C: hard shadows.

## Construction

One recipe for everything, so the screens read as one game:

- **An ink outline** around every shape, word and icon, in one near-black violet (`Theme.ink`).
- **A face that runs light → colour → dark**, top to bottom (`Kit.shade`), usually on **a darker lip** that reads as thickness, and **a white gloss band** across the top.
- **A hard shadow** under windows and cards, offset down and right.
- **Colour means something** (`Theme.palette`): cyan HUSS Energy, gold HUSS Power, orange HUSSing, pink the party and showing off, green buy / yours, red LOCK IN and warnings, purple moves, blue navigation, navy for HUD readouts, grey for "not now".
- **Type:** Luckiest Guy for titles, banners and the HUSS itself; Fredoka One for numbers, buttons and labels; Montserrat Bold for sentences. All three are built into Roblox; nothing is bought.
- **Sizes** are in a 1280 x 720 design space scaled to the screen; a phone shows it about a fifth larger (`Hud.luau`).

## Components

All in `Kit.luau`, each one function. The older names (`button`, `button3d`, `badge`, `progress`) build the new parts, so screens not yet rewritten still look right.

| Component | What it is |
| --- | --- |
| `chunky` | The 3D button: face on a lip, sinks when pressed; icon left, on top, or alone; optional second line |
| `window` | A menu's window: striped royal-blue body, title tab with an icon over its end, red close button on the corner |
| `item` | A cream card on a tan lip for things to buy or own, in four tones: cream, owned, equipped, locked |
| `card` | A coloured card with a hard shadow |
| `tile` | An icon on a glossy square (an item's badge) |
| `counter` / `chip` / `pill` | HUD readouts: an icon breaking out of a glossy pill, a value and a note |
| `meter` | A dark trough, a glossy fill, a label, an icon over its end |
| `dot` | The red "something is waiting" bubble |
| `price`, `icon`, `label`, `ribbon` | The small pieces |

## Icons

Forty original icons and two effect sprites (rays and a glow), drawn as SVG by `assets/ui/icons/make_icons.py` in one style: a chunky shape, a thick ink outline outside it, a two- or three-stop gradient, a white highlight, a short shadow. `assets/ui/atlas.html` renders them into one 1024 x 1024 atlas, which was uploaded once; `Icons.luau` maps names (and the emoji the older code still writes) to it. Ids are in `assets/ui/build/uploads.json` and `assets/SOURCES.md`.

To add or change an icon: edit `make_icons.py`, run it, open `atlas.html?save=1` through `tools/ui/serve.py`, upload `build/atlas.png` (Studio's `upload_image`), run `tools/ui/icons_module.py <atlas id> <stripes id>`, rebuild. A new upload is a new id: the old one keeps working.

## Layout

| Desktop and tablet | Phone |
| --- | --- |
| ![[27-ui-hud-desktop.jpg]] | ![[28-ui-hud-phone.jpg]] |

- **Top centre:** HUSS Power, the loudest number, with the rank and its progress under it.
- **Top right:** the venue tracker, then boost and multiplier chips.
- **Left:** the menu, two columns at mid height; on phones three columns at the top left, out of the thumbstick's way.
- **Bottom centre:** the HUSS Energy tank, with the training strip on top of it.
- **Bottom right:** HUSS, with SHOW OFF above it (desktop) or beside it (touch, where Roblox's jump button owns the corner).
- Controls stay inside the device's safe area; banners, popups and the letterbox use the whole screen.

## Announcements

One at a time. A card that holds the centre (the payout, a venue unlock) holds the queue until it closes; toasts wait for it too, except warnings, which answer something just pressed. Big moments are a banner: the title slams in over turning rays in its colour, the detail in a pill under it.

## Rules

- Build from `Kit`, never from bare frames; if a part is missing, add it to `Kit` and the [[UI Lab]] gallery.
- No emoji in new UI: use an icon (or add one).
- Light cards carry dark ink text without an outline; anything on a colour carries white text with an ink outline.
- Text over the world needs a backing: the skyline is bright in places (learned with the training caption).
- Check every new screen on the phone and the desktop device in the [[UI Lab]], with the overlay on: captures cannot show Roblox's own controls.

## Related

- [[UI System]] · [[HUD and Panels]] · [[UI Lab]]
- [[UI References]] · [[UI Store Research]]
