---
area: ui-vfx-sfx
status: implemented
updated: 2026-11-30
sources:
  - StarterPlayerScripts/Client/UI/Foil.luau
  - StarterPlayerScripts/Client/UI/Theme.luau
  - StarterPlayerScripts/Client/UI/Kit.luau
  - StarterPlayerScripts/Client/UI/Icons.luau
  - StarterPlayerScripts/Client/UI/Screen.luau
  - assets/ui/icons/make_icons.py
  - assets/ui/atlas.html
  - assets/ui/prototypes/directions.html
  - assets/ui/art/make_art.py
  - tools/ui/art_atlas.py
  - tools/ui/art_module.py
  - tools/ui/glaze_atlas.py
  - tools/ui/icons_module.py
---
# UI Design System

The look every screen is built in since the UI overhaul of 2026-11-24, and the rules for adding to it. The parts themselves are in [[UI System]]; what is on screen is in [[HUD and Panels]]; how to look at it is the [[UI Lab]].

> [!warning] Built and seen in Studio only
> Not yet reviewed by Andrew, not seen on a real phone, and the uploaded icon atlas has not been checked from a second account (moderation). See [[Verification Status]].

> [!success] UI Overhaul 2.0 (merged into `main` on 2026-11-29)
> On 2026-11-25 Andrew approved a redesign in two modes, Glaze for gameplay and Foil for collectibles, with shared tokens. See [[UI Overhaul 2]]. This note describes the **classic look** (the interface before that branch, kept as the fallback); the Glaze look's parts are under "The Glaze look" below.

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29): the Glaze look (Stage 1)
> `Theme.look` chooses the look a component is built in (`"glaze"` on that branch; the [[UI Lab]]'s `look` switches it live). The Glaze material's numbers are `Theme.glaze` (and `Theme.glazePalette`: the design's gold); the motion's are `UI/Motion.luau`.
> - **`chunky`** in the Glaze look (`glazeChunky` in `Kit.luau`) adds a dark shadow slab under the lip, a dark band along the bottom of the face, a gloss band that fades downwards, and a light rim line inside the top edge; its face gradient reaches the base colour at `Theme.glaze.faceMid`. Its press drops the face onto the lip and squashes the lip and the face; the hover lifts, grows, tilts and brightens it (mouse only); REDUCE EFFECTS or Roblox's Reduce Motion keep only the drop and the brightening. `ManualPress` and `Kit.press` let a caller play the press after its own input (HUSS). `Kit.setRest` moves a piece that rides the face; `Kit.setRadius` rounds every layer.
> - **New parts:** `capsule` (a Glaze plate with no button: the power capsule, rank pill, goal card, boost badges), `tag` (a small Glaze tab: ink text on light plates, outlined white on the others; `setTag`, `resizeTag`), `tube` (the Glaze energy bar: a tube on its own lip, striped glossy fill; the same controller as `meter`), the Glaze `dot` (white ring, tilted), `fitWidth` (a plate as wide as its content: a plate cannot use AutomaticSize, its layers are sized as a share of it).
> - **Icons** in Glaze parts ask for the Glaze atlas (`Kit.icon` with `Look = "glaze"`), with the classic icons standing in until it is uploaded.
> - The classic drawing is unchanged: every Glaze branch is taken only when the look is `glaze`.
> - **On `ui-polish-2` (2026-11-30):** `cross` draws an X in the engine, two crossed bars with one ink outline round the whole shape, sharp at any size; `closeButton` is a window's red round button with that X on it. The Glaze and Foil windows use it: the atlas's `close` icon wears a white sticker edge, which on a button this small read as a thin X inside a pale ring (Andrew's capture of 2026-11-30). Icons on plates keep the atlas's `close`. A one-cell menu button's note is a `tag` hanging from its bottom edge (`Theme.glaze.hud.noteTab`).
> - **Stilled motion:** `Kit.still()` is true under Glaze when REDUCE EFFECTS or reduced motion is on; then `Kit.pop` does nothing and the HUSS and SHOW OFF feedback that only moves is left out (since the Stage 1 review, 2026-11-25). The HUD's own proportions are `Theme.glaze.hud`; `capsule` takes a `Ring` (the power capsule's gold ring) and `Kit.boostBadge` is the boost badge.

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29): the Foil parts (Stage 2)
> The Foil mode's parts are in [UI/Foil.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Foil.luau), its colours and each ball's card frame in `Theme.foil`. Sizes are written as the reference CSS writes them (a box including its border; `Foil.box` turns one into an engine frame, whose outline is drawn outside it). Parts: `window`, `card` (featured and grid sizes, each with a compact variant; `setState`, `setPicked`, `setFocus`, `refreshArt`), `strip`, `meter`, `key`, `wallet`, `plate`, `ledge`, `floorGlow`, `halo`, `sweep`, `glyph`, `focusRing`, `separator`, `stampSeal`, `confetti`, `lockedColours`. The engine has no radial gradient, blur or blend modes, so the light and the glows are the atlas's `fx_glow` and `fx_rays`, the stripes tile and UIGradients; a card is a CanvasGroup for its brightness and fade (nested groups do not fade together: [[Known Issues]]). Used by the Basketballs collection ([[UI Overhaul 2]], Stage 2).

![[30-ui-design-system.jpg]]

## The direction: "Courtside Candy"

Three directions were mocked in HTML over a real frame of the night court (`assets/ui/prototypes/directions.html`, `?d=a|b|c`): **A, Courtside Candy** (royal-blue panels, cream cards, basketball-orange headers), **B, Neon Night** (violet glass and neon edges) and **C, Sticker Montage** (cream paper, hard sticker shadows, tape labels). A won: it is the most readable against a dark town, the blue and orange say basketball at once, and the light cards give prices and names the contrast that B's dark-on-dark lacked. C was the funniest but the least like a premium simulator. A keeps one thing from C: hard shadows.

## Construction

One recipe for everything, so the screens read as one game:

- **An ink outline** around every shape, word and icon, in one near-black violet (`Theme.ink`).
- **A face that runs light → colour → dark**, top to bottom (`Kit.shade`), usually on **a darker lip** that reads as thickness, and **a white gloss band** across the top.
- **A hard shadow** under windows and cards, offset down and right.
- **Colour means something** (`Theme.palette`): cyan HUSS Energy, gold HUSS Power, orange HUSSing, pink the party and showing off, green buy / yours, red LOCK IN and warnings, purple moves, blue navigation, navy for HUD readouts, grey for "not now".
- **Type:** Luckiest Guy for titles, banners and the HUSS itself; Fredoka One for numbers, buttons and labels; Gotham Bold and Gotham Black for sentences (`Theme.fontBody`, `Theme.fontBodyHeavy`). All are built into Roblox; nothing is bought. *Corrected 2026-11-25: this line said Montserrat Bold, but the code has used Gotham since the first build ([[Decision Log]]).*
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

Forty original icons and two effect sprites in the classic atlas (rays and a glow), drawn as SVG by `assets/ui/icons/make_icons.py` in one style: a chunky shape, a thick ink outline outside it, a two- or three-stop gradient, a white highlight, a short shadow. `assets/ui/atlas.html` renders them into one 1024 x 1024 atlas, which was uploaded once; `Icons.luau` maps names (and the emoji the older code still writes) to it. Ids are in `assets/ui/build/uploads.json` and `assets/SOURCES.md`.

To add or change an icon: edit `make_icons.py`, run it, open `atlas.html?save=1` through `tools/ui/serve.py`, upload `build/atlas.png` (Studio's `upload_image`), run `tools/ui/icons_module.py <atlas id> <stripes id>`, rebuild. A new upload is a new id: the old one keeps working.

### The Glaze icon atlas

> [!warning] Unverified on a real device
> Built for UI Overhaul 2.0 on the `ui-overhaul-2` branch (merged into `main` on 2026-11-29). Uploaded through Studio on 2026-11-25; its id is in `assets/ui/build/uploads.json`, and every Glaze surface draws it. Seen only in Studio. See [[UI Overhaul 2]].

A second atlas for the Glaze look: every icon with a white sticker edge baked in, under its own short shadow, plus `shopbag`, the shopping bag for SHOP, which only this atlas has. The classic atlas is not touched.

1. `assets/ui/icons/make_icons.py` draws the icons, `shopbag` included.
2. `tools/ui/glaze_atlas.py` runs it, wraps each drawing in the sticker edge (its width is in `assets/ui/reference/ui2/tokens.json`, `material.icons`), renders with Edge headless, and packs `assets/ui/build/atlas_glaze.png` on the classic atlas's grid, with its layout (`atlas_glaze.json`) and a sheet for judging the edge (`atlas_glaze_sheet.png`). It needs Edge and ffmpeg. The effect sprites get no edge.
3. `tools/ui/icons_module.py` writes both atlases into `Icons.luau`, taking the ids from `uploads.json`.

In `Icons.luau`: `Icons.apply(image, name, "glaze")` asks for the Glaze icon; a Glaze cell has room round the drawing for the edge, so the label is made `Icons.GLAZE_SCALE` times bigger to keep the drawing's size. `Icons.hasGlaze()` says whether the atlas has an id, and `Icons.isGlaze(image)` whether an image got a Glaze icon. Without the id it falls back to the classic atlas, and an icon only Glaze has shows its stand-in from `Icons.FALLBACK` (`shopbag` shows `moneybag`). Every Glaze and Foil surface asks for `"glaze"`; the classic look never does. `hoop`, the effect sprites and any tinted icon keep the classic drawing ([[Decision Log]]).

## Collection art

> [!warning] Unverified on a real device
> Built for UI Overhaul 2.0 on the `ui-overhaul-2` branch (merged into `main` on 2026-11-29). The atlases were uploaded through Studio on 2026-11-25 and the Foil windows draw them; seen only in Studio. See [[UI Overhaul 2]].

Beside the icons, a second pipeline makes the pictures of the 12 basketballs, the 8 SHOW OFF moves and the 7 LOCK IN forms: original illustrations, one family, each drawn from what the game itself shows (a ball's look in `CharacterFX`, a move's choreography, a form's cosmetics in the server's `Cosmetics`). Unlike the icons they have no sticker edge and no shadow: the interface puts each one on its own stage.

1. `assets/ui/art/make_art.py` draws them as SVG (and `sheet.html`, a contact sheet).
2. `tools/ui/art_atlas.py` runs it, renders each SVG with Edge headless, and packs the atlases in `assets/ui/build/` (`art_balls_a.png`, `art_balls_b.png`, `art_balls_c.png`, `art_moves_a.png`, `art_moves_b.png` and `art_forms.png`), with their layout in `art.json`. Balls and moves are packed four to an atlas so the featured picture stays sharp on a phone; the forms, shown smaller, nine to one. It needs Edge and ffmpeg.
3. After an upload (Andrew's), the id goes in `assets/ui/build/uploads.json`, and `tools/ui/art_module.py` writes `UI/Art.luau`. Until then `Art.apply` returns false and a screen keeps its icon.

The commands are in `assets/ui/reference/ui2/README.md`.

## Layout

Where everything goes, and the rules for adding to the HUD, are in [[UI Layout]] (the layout pass of 2026-11-24). The first overhaul's arrangement, which that pass replaced:

| Desktop and tablet | Phone |
| --- | --- |
| ![[27-ui-hud-desktop.jpg]] | ![[28-ui-hud-phone.jpg]] |

## Announcements

One at a time. A card that holds the centre (the payout, a venue unlock) holds the queue until it closes; toasts wait for it too, except warnings, which answer something just pressed. Big moments are a banner: the title slams in over turning rays in its colour, the detail in a pill under it.

## Rules

- Build from `Kit`, never from bare frames; if a part is missing, add it to `Kit` and the [[UI Lab]] gallery.
- No emoji in new UI: use an icon (or add one).
- Light cards carry dark ink text without an outline; anything on a colour carries white text with an ink outline.
- Text over the world needs a backing: the skyline is bright in places (learned with the training caption).
- Check every new screen on the phone and the desktop device in the [[UI Lab]], with the overlay on: captures cannot show Roblox's own controls.

## Related

- [[UI System]] · [[UI Layout]] · [[HUD and Panels]] · [[UI Lab]]
- [[UI Overhaul 2]]: the approved redesign, not yet built
- [[UI References]] · [[UI Store Research]] · [[UI Layout Research]]
