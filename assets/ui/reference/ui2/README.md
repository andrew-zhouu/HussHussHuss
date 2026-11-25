# UI Overhaul 2.0: design references

The design for the second UI redesign, approved by Andrew on 2026-11-25: **Glaze** for the
gameplay HUD and everyday menus, **Foil** for the collectibles (Basketballs, Moves, LOCK IN), with
shared tokens and one motion language. What was decided and what is still open is in the vault:
`vault/07 UI VFX SFX/UI Overhaul 2.md`.

Everything here is a **design, not a screenshot of the game**. None of it is implemented yet; the
interface players get is the one in `StarterPlayerScripts/Client/UI/`.

## What is in this folder

| Path | What it is for |
| --- | --- |
| `HANDOFF.md` | The implementation handoff: ground rules, what "matches the reference" means, the three stages (the look switch and the Glaze HUD; the Foil Basketballs collection; the other windows), and what is open. Start here to build it. |
| `tokens.json` | The design tokens for both modes: type, the candy material, the added palettes, the HUD's sizes per device class and its new menu, the collection showcase and grid, motion, input, and the asset plan. Read numbers from here, not from the boards. Once a value is implemented, the code (`Theme.luau`, `Layout.luau`, ...) is the authority and this file is the record of what was asked for. |
| `boards/` | The reference boards, HTML mockups rendered to images: the HUD reference and a measured version of it; six captures of the HUD's engine prototype (desktop, the Studio window, console, tablet, phone, small phone); Basketballs (showcase, grid, phone, phone grid); Moves, its states and its phone board; LOCK IN, ready, confirm and phone; Upgrades; Shop; Settings; Rewards (three tabs); Venues (two states). |
| `src/` | The sources the boards are rendered from. Its own `README.md` says how to redraw a board. Change a design there and render it again; do not edit a board image by hand. |
| `art-sheet.png` | The collection art (12 balls, 8 moves) on one sheet. |

The `hud-engine-prototype-*` boards are the exception to "designs, not screenshots": they are
captures of a throwaway prototype made of real engine UI objects in a Studio playtest, drawn over
the live HUD. They are not the game's code; the prototype's scripts stay on the lead's machine
(`review/ui2/round2/studio/`, ignored by Git).

Every board is drawn on the game's design canvas, 1280 x 720 (the one `Layout.luau` uses), so a
size read off a board is a size in the game. The first round was drawn on a shorter board and
made every button about 18% too large; do not repeat that.

Boards are our own work. Third-party artwork never goes in Git: link it and describe it in the
vault, and keep any local copy in a folder named `_local`.

## The collection art

The pictures of the 12 basketballs and the 8 SHOW OFF moves are drawn by code, not here:

```
python assets/ui/art/make_art.py     # writes the SVGs (assets/ui/art/balls/, moves/, forms/) and sheet.html
python tools/ui/art_atlas.py         # runs make_art.py, then renders and packs the atlases
python tools/ui/art_module.py        # writes StarterPlayerScripts/Client/UI/Art.luau
```

`art_atlas.py` needs Microsoft Edge (its usual Windows path) and `ffmpeg` on `PATH`. It writes
the six art atlases in `assets/ui/build/` (`art_balls_a.png` to `_c.png`, `art_moves_a.png` and
`_b.png`, `art_forms.png`), `art.json` (where each picture is) and `art_sheet.png` (a contact sheet), and adds an empty id for each atlas to
`assets/ui/build/uploads.json`.

## The Glaze icon atlas

The icons with a white sticker edge, and the new `shopbag`, in a second atlas beside the classic
one (which is not touched):

```
python tools/ui/glaze_atlas.py       # runs assets/ui/icons/make_icons.py, then renders and packs
python tools/ui/icons_module.py      # writes StarterPlayerScripts/Client/UI/Icons.luau (both atlases)
```

`glaze_atlas.py` needs Edge and `ffmpeg` too. It writes `assets/ui/build/atlas_glaze.png`,
`atlas_glaze.json` and `atlas_glaze_sheet.png` (every icon at button size on two backgrounds, to
judge the edge), and adds an empty `atlas_glaze` id to `uploads.json`. A screen asks for a Glaze
icon with `Icons.apply(image, name, "glaze")`; until the atlas has an id it gets the classic icon.

## After an upload

Andrew uploads an atlas, or approves an upload through Studio. Put its id in `uploads.json`, run
`art_module.py` or `icons_module.py` again and rebuild. A new upload is a new id; the old one keeps
working. Until an atlas has an id, `Art.apply` returns false and the screen keeps its icon, and a
Glaze icon falls back to the classic atlas.
