---
area: ui-vfx-sfx
status: planned
updated: 2026-11-25
sources:
  - assets/ui/reference/ui2/tokens.json
  - assets/ui/reference/ui2/HANDOFF.md
  - assets/ui/reference/ui2/README.md
  - assets/ui/art/make_art.py
  - tools/ui/art_atlas.py
  - tools/ui/art_module.py
  - tools/ui/glaze_atlas.py
  - tools/ui/icons_module.py
  - StarterPlayerScripts/Client/UI/Art.luau
  - StarterPlayerScripts/Client/UI/Icons.luau
---
# UI Overhaul 2

The second redesign of the interface, approved by Andrew on 2026-11-25 and worked on the `ui-overhaul-2` branch. It changes how the game looks and how its menus present things; it does not change what they do. The interface players get today is described in [[UI System]], [[UI Design System]], [[UI Layout]] and [[HUD and Panels]], and stays as it is until a piece of this replaces it.

> [!todo] Planned
> Nothing of this redesign is in the running game. What exists is a set of design references, a design-token file, an implementation handoff, original collection art and a Glaze icon atlas that no screen uses yet and that are not uploaded, and one prototype check of the HUD's proportions ([[Playtest Log]], 2026-11-25). The redesign itself is unverified ([[Verification Status]]).

## The idea: two modes, one game

Andrew's philosophy for it: *"HUSS HUSS HUSS should combine the exaggerated, tactile fun of a great Roblox simulator with the production quality and item presentation of a premium game."*

The interface has two complementary modes, *"with shared design tokens and a consistent motion language"*:

- **Glaze**, *"Gameplay and everyday interactions"*: bright, glossy, chunky and dimensional. The HUD, Upgrades, Shop, Settings with Codes, Rewards and Venues.
- **Foil**, *"Collectibles and meaningful progression"*: a dark indigo showcase where each item is presented as a collectible. Basketballs, Moves and LOCK IN.

Both share the ink outline, typefaces, icons, candy buttons, text outlines and motion. In Andrew's words, *"I don't want to make every interface dark and gold."* Andrew chose Glaze for the HUD and Foil for Basketballs; the lead assigned the other menus under his delegation (below).

## What is approved

Decided by Andrew on 2026-11-25 unless marked as the lead's ([[Decision Log]]).

> [!todo] Planned: the HUD (Glaze)
> *"Use the revised Glaze HUD as the foundation."* The revised HUD is drawn on H1 Split ([[UI Layout]]) with set B's positions, which stay.
> - **SHOP** gets a shopping bag (storefront) icon. *"The diamond currently reads like premium currency rather than a shop."* It takes the position CODES has now.
> - **CODES** leaves the HUD and becomes a section of the Settings window.
> - **REWARDS** expands across two columns of the menu grid.
> - **The secondary navigation** (VENUES, LOCK IN, REWARDS, SETTINGS, SHOP) gets smaller, with better spacing.
> - **UPGRADES, BALLS and MOVES** get smaller.
> - **HUSS and SHOW OFF** stay *"large and visually dominant"*: *"Their prominence is intentional."*
> - **The glossy, chunky, dimensional styling** is kept.
> - *"Continue refining visual details and responsiveness, including the console overlap"*, checked *"in Studio at different resolutions, not just the mockup"*.
>
> The sizes per device class are in `tokens.json` (`hud`); `Layout.luau` holds the current ones.

> [!todo] Planned: the Basketballs collection (Foil)
> *"I've decided to use Foil as the default Basketballs interface, rather than Hybrid."*
> - **A featured showcase:** one ball at a time on a dark indigo stage, its neighbours either side.
> - **Restrained gold.** *"Gold should emphasize the selected item, important collection details, and moments of progression. Ordinary basketball cards should retain their own distinctive colors."* What gold is used for is listed in `tokens.json` (`collection.goldIsFor`); each ball's card colours are in `palettesAdded.ballFrames`.
> - **An optional collection grid** behind *"a small, intuitive collection-grid toggle in the upper-right of the Basketballs menu, near but visually separate from the close button"*. *"Selecting a basketball from the grid should bring the player back to that ball's featured showcase."*
> - **Playful interactions** without *"excessive gold, constant moving highlights, or effects that compete with the actual basketball artwork"*.
> - **Artwork is "an extremely high priority":** *"beautiful, original, distinctive illustrations for all 12 basketballs"*. *"Don't just create one basketball drawing and recolor it twelve times."* *"Don't let placeholder artwork survive into the finished interface."* Andrew handles any upload that needs his Roblox account.
> - Larger desktop menus are acceptable when they improve how items are presented.

> [!todo] Planned: the rest of the interface
> - **Each major menu gets its own appropriate interface.** Assigned by the lead: **Moves** in Foil, a stage plus a programme of all eight; **LOCK IN** in Foil, the biggest progression moment, a ladder of forms with now and next; **Upgrades, Shop, Settings with Codes, Rewards (three tabs) and Venues** in Glaze, each its own size and layout.
> - **The Shop** uses *"polished, honest Coming Soon content until real products exist"*. As designed by the lead: the game's own passes and boosts as cards with a COMING SOON ribbon, no prices and no buy buttons, under the game's own line that everything is available when the game launches. `Config` holds Robux prices; they are not shown until the products have ids (today they have none: [[Known Issues]]).
> - **A selected tab in a Glaze window** is a white plate with ink text (the lead's call; the Rewards board draws it gold).
> - **Custom illustrations are the foundation** for Balls and Moves. 3D previews may complement the artwork when they improve presentation and perform well.
> - **Moves:** *"For Moves, create eight distinct visual identities based on their actual animations."* ([[SHOW OFF Moves]])
> - **Body text** stays in the font the code uses (`Theme.fontBody`, `Theme.fontBodyHeavy`). Older notes naming Montserrat were wrong ([[Decision Log]]).
> - **Unchanged:** gameplay mechanics, the economy, audio, VFX and animations. This is presentation only; if a value has to change it is a balance change ([[Balancing]]).

## How the design is recorded

The design lives in the repository, not in the vault. The notes name the files; the numbers stay in them. Everything is in `assets/ui/reference/ui2/`:

- **[tokens.json](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/ui/reference/ui2/tokens.json)**: the design tokens for both modes: type, the candy material, the added palettes (gold, the Foil window, each ball's card frame, the state strips), the HUD's sizes per device class and its new menu, the collection showcase and grid, the motion language (including what Reduce Effects removes), input, and the art and icon asset plan. It is the source of numbers until a value is implemented; from then on `Theme.luau`, `Layout.luau` or the code that took it is the authority and the file is the record of what was asked for.
- **[HANDOFF.md](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/ui/reference/ui2/HANDOFF.md)**: the implementation handoff: the ground rules, what "matches the reference" means, the three stages, and what is open.
- **`boards/`**: the reference boards, HTML mockups rendered to images: the HUD reference and a measured version of it; the six captures of the engine prototype; Basketballs (showcase, grid, phone, phone grid); Moves with its states and a phone board; LOCK IN with its ready, confirm and phone boards; Upgrades; Shop; Settings; Rewards (three tabs); Venues (two states).
- **`src/`**: the mockup sources the boards are rendered from, with their own README on redrawing a board.
- **`art-sheet.png`**: the collection art on one sheet.
- **[README.md](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/ui/reference/ui2/README.md)**: what the folder holds and how the art and icons are rebuilt.

The boards are designs, not screenshots of the game, except the engine prototype captures, which are screenshots of a throwaway prototype, not of the game's code.

> [!warning] Lesson: draw references on the game's canvas
> The first round of mockups was drawn on a board shorter than the game's design canvas, which made every button about 18% too large for its screen. All references are now drawn at the 1280 by 720 canvas `Layout.luau` uses, so a size read off a board is a size in the game.

### The collection art

Original illustrations of the 12 basketballs and the 8 SHOW OFF moves, drawn as SVG by code, in one family: the ball is always the same circle, and what makes each its own is what it wears.

| Step | File | What it does |
| --- | --- | --- |
| Draw | [assets/ui/art/make_art.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/ui/art/make_art.py) | Writes one SVG per ball (`assets/ui/art/balls/`) and per move (`assets/ui/art/moves/`), and `sheet.html`, a contact sheet. Each ball follows the game's own ball looks and names (`CharacterFX`, `Config.Balls`). |
| Pack | [tools/ui/art_atlas.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/ui/art_atlas.py) | Runs `make_art.py`, renders each SVG with Edge headless, downsamples with ffmpeg and packs three atlases: `assets/ui/build/art_balls_a.png`, `art_balls_b.png`, `art_moves.png`; writes `art.json` (where each picture is) and `art_sheet.png`; adds an empty id for each atlas to `uploads.json`. |
| Wire | [tools/ui/art_module.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/ui/art_module.py) | Writes [UI/Art.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Art.luau) from `art.json` and the ids in `uploads.json`. |

> [!warning] Unverified: not uploaded, not used
> `Art.luau` lists all twenty pictures (balls and moves), but none of the three art atlases is uploaded: every `art_*` id in `assets/ui/build/uploads.json` is empty, so `Art.apply` returns false everywhere and a caller keeps its icon. No screen requires `Art.luau` yet. Nobody has seen the art in the game.

### The Glaze icon atlas

A second icon atlas beside the classic one: every icon with a white sticker edge baked in, plus the new `shopbag` icon for SHOP. [tools/ui/glaze_atlas.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/ui/glaze_atlas.py) builds it from the icons of `make_icons.py` (the classic atlas is untouched), and [tools/ui/icons_module.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/ui/icons_module.py) writes both atlases into `Icons.luau`. A call site asks for it with a third argument, `Icons.apply(image, name, "glaze")`. The pipeline is in [[UI Design System]].

> [!warning] Unverified: built, not uploaded, not used
> `atlas_glaze` in `uploads.json` is empty, so a `"glaze"` request falls back to the classic atlas, and `shopbag` shows the classic `moneybag`. No call site asks for `"glaze"` yet. Two icons need a look once it is in use ([[Known Issues]]): `ballwhite` is tinted in the game, and `hoop`'s net reads busy with the edge.

## How it will be built

> [!todo] Planned
> The working rules Andrew set for this pass:
> - **On `ui-overhaul-2`**, created from the latest validated `venue-audio` branch. `main` is untouched. *"Do not merge into `main` without my approval."*
> - **The current UI is the fallback.** One setting, the **look** (`classic` or `glaze`), chooses between the two, and a [[UI Lab]] command, `look`, flips it live so they can be compared on any device. `classic` is exactly today's interface. The old path stays until the new one is verified in Studio. (The switch is the lead's design; not built.)
> - **One piece at a time**, in three stages ([HANDOFF.md](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/ui/reference/ui2/HANDOFF.md)): the look switch and the Glaze HUD; the Foil Basketballs collection; the other windows.
> - **Roles:** the lead designer session (Fable) does creative direction, artwork and visual review; implementation is delegated to Opus agents, and the lead reviews their renders.
> - **Checks:** *"Use targeted Studio checks and rapid iteration rather than lengthy full-game regression runs."*
> - **Detailed design decisions:** *"You can make the remaining detailed design decisions autonomously within this approved direction"* (Andrew to the lead, 2026-11-25).

## What is open

> [!question] Open questions, for Andrew
> - **Uploads.** Four images wait: `art_balls_a.png`, `art_balls_b.png`, `art_moves.png` and `atlas_glaze.png` in `assets/ui/build/`. Does he upload them, or approve an upload through Studio? Their ids then go in `uploads.json`, and `art_module.py` and `icons_module.py` are run again.
> - **The art itself.** His review of the ball and move illustrations, including whether the moves meet *"eight distinct visual identities based on their actual animations"*.
> - **LOCK IN's wording.** The copy lists what a LOCK IN resets, but the code also resets Energy and Focus, and the player's form does not change at every level (`ShopService.luau`, `Config`; found while drawing the board). Should the copy say so, and what should NOW and NEXT show when the form does not change?
> - **3D previews.** Whether any screen uses one. LOCK IN's now and next panels are designed to hold the player's own character.
> - **Real devices.** Like the current UI, nothing of this has been seen on a phone, tablet or console ([[Verification Status]]).

> [!question] Open questions, for the design
> - **References still to draw:** tablet and console boards for the collection, and the states the boards leave out (HANDOFF.md lists them).
> - **The two layout notes** from the prototype check (the console's dot against a boost's timer, the small phone's energy bar near SHOW OFF: [[Known Issues]]). `tokens.json` and HANDOFF.md set a fix for each; neither is built.

## Related

- [[UI System]] · [[UI Design System]] · [[UI Layout]] · [[HUD and Panels]] · [[UI Lab]]
- [[Decision Log]] · [[Playtest Log]] · [[Verification Status]] · [[Known Issues]]
