---
area: ui-vfx-sfx
status: mixed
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
  - StarterPlayerScripts/Client/UI/Theme.luau
  - StarterPlayerScripts/Client/UI/Motion.luau
  - StarterPlayerScripts/Client/UI/Kit.luau
  - StarterPlayerScripts/Client/UI/Layout.luau
  - StarterPlayerScripts/Client/UI/Hud.luau
---
# UI Overhaul 2

The second redesign of the interface, approved by Andrew on 2026-11-25 and worked on the `ui-overhaul-2` branch. It changes how the game looks and how its menus present things; it does not change what they do. The interface as it was before this branch is the **classic look**, described in [[UI System]], [[UI Design System]], [[UI Layout]] and [[HUD and Panels]]; it stays in the game as the fallback.

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25: Stage 1
> The look switch and the Glaze HUD (Stage 1, below). Checked in Studio at every UI lab device preset in both looks ([[Playtest Log]], 2026-11-25); not seen by Andrew yet, not on a real device. Approved by the lead with five corrections the same day, all built ("After the lead's review", below). Stages 2 and 3 (the Foil Basketballs, the other windows) are not started.

## The idea: two modes, one game

Andrew's philosophy for it: *"HUSS HUSS HUSS should combine the exaggerated, tactile fun of a great Roblox simulator with the production quality and item presentation of a premium game."*

The interface has two complementary modes, *"with shared design tokens and a consistent motion language"*:

- **Glaze**, *"Gameplay and everyday interactions"*: bright, glossy, chunky and dimensional. The HUD, Upgrades, Shop, Settings with Codes, Rewards and Venues.
- **Foil**, *"Collectibles and meaningful progression"*: a dark indigo showcase where each item is presented as a collectible. Basketballs, Moves and LOCK IN.

Both share the ink outline, typefaces, icons, candy buttons, text outlines and motion. In Andrew's words, *"I don't want to make every interface dark and gold."* Andrew chose Glaze for the HUD and Foil for Basketballs; the lead assigned the other menus under his delegation (below).

## What is approved

Decided by Andrew on 2026-11-25 unless marked as the lead's ([[Decision Log]]).

> [!success] Built in Stage 1 (below): the HUD (Glaze)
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
> The sizes per device class are in `tokens.json` (`hud`), the record of what was asked; the built ones are `Layout.GLAZE_SIZES` in `Layout.luau`.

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
| Draw | [assets/ui/art/make_art.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/ui/art/make_art.py) | Writes one SVG per ball (`assets/ui/art/balls/`), per move (`assets/ui/art/moves/`) and per LOCK IN form (`assets/ui/art/forms/`), and `sheet.html`, a contact sheet. Each ball follows the game's own ball looks and names (`CharacterFX`, `Config.Balls`); each move is the instant a poster would use from its real choreography; each form wears exactly what the server's `Cosmetics` puts on a character at that level, and nothing else. |
| Pack | [tools/ui/art_atlas.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/ui/art_atlas.py) | Runs `make_art.py`, renders each SVG with Edge headless, downsamples with ffmpeg and packs six atlases in `assets/ui/build/`: `art_balls_a.png`, `art_balls_b.png`, `art_balls_c.png`, `art_moves_a.png`, `art_moves_b.png` and `art_forms.png` (the picture and cell sizes are a table at the top of the tool; the reason for them is in `tokens.json`, `assets.atlases`); writes `art.json` (where each picture is) and `art_sheet.png`; adds an empty id for each atlas to `uploads.json`. |
| Wire | [tools/ui/art_module.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/ui/art_module.py) | Writes [UI/Art.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Art.luau) from `art.json` and the ids in `uploads.json`. |

> [!warning] Unverified: not uploaded, not used
> `Art.luau` lists all twenty-seven pictures (balls, moves and forms), but none of the six art atlases is uploaded: every `art_*` id in `assets/ui/build/uploads.json` is empty, so `Art.apply` returns false everywhere and a caller keeps its icon. No screen requires `Art.luau` yet. Nobody has seen the art in the game.

### The Glaze icon atlas

A second icon atlas beside the classic one: every icon with a white sticker edge baked in, plus the new `shopbag` icon for SHOP. [tools/ui/glaze_atlas.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/ui/glaze_atlas.py) builds it from the icons of `make_icons.py` (the classic atlas is untouched), and [tools/ui/icons_module.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/ui/icons_module.py) writes both atlases into `Icons.luau`. A call site asks for it with a third argument, `Icons.apply(image, name, "glaze")`. The pipeline is in [[UI Design System]].

> [!warning] Unverified: built, not uploaded, not used
> `atlas_glaze` in `uploads.json` is empty, so a `"glaze"` request falls back to the classic atlas, and `shopbag` shows the classic `moneybag`. Since Stage 1 every Glaze button and HUD icon asks for `"glaze"` (through `Kit.icon` with `Look = "glaze"`, which also makes the label `Icons.GLAZE_SCALE` bigger once the atlas has an id, `Kit.iconSize`), so the sticker icons will appear without a code change; nobody has seen that, and the size rule is untested. Two icons need a look once it is in use ([[Known Issues]]): `ballwhite` is tinted in the game, and `hoop`'s net reads busy with the edge.

## How it will be built

> [!todo] Planned
> The working rules Andrew set for this pass:
> - **On `ui-overhaul-2`**, created from the latest validated `venue-audio` branch. `main` is untouched. *"Do not merge into `main` without my approval."*
> - **The current UI is the fallback.** One setting, the **look** (`classic` or `glaze`), chooses between the two, and a [[UI Lab]] command, `look`, flips it live so they can be compared on any device. `classic` is exactly the interface before this branch. The old path stays until the new one is verified in Studio. (The switch is the lead's design; built in Stage 1.)
> - **One piece at a time**, in three stages ([HANDOFF.md](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/ui/reference/ui2/HANDOFF.md)): the look switch and the Glaze HUD; the Foil Basketballs collection; the other windows.
> - **Roles:** the lead designer session (Fable) does creative direction, artwork and visual review; implementation is delegated to Opus agents, and the lead reviews their renders.
> - **Checks:** *"Use targeted Studio checks and rapid iteration rather than lengthy full-game regression runs."*
> - **Detailed design decisions:** *"You can make the remaining detailed design decisions autonomously within this approved direction"* (Andrew to the lead, 2026-11-25).

## Stage 1: the look switch and the Glaze HUD

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25
> The nine items of HANDOFF.md Stage 1. Numbers live in the code: the material in `Theme.glaze`, the motion in [UI/Motion.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Motion.luau), the sizes in `Layout.GLAZE_SIZES` and the HUD's own proportions in the `GLAZE` table of `Hud.luau`; `tokens.json` stays as the record of what was asked.
>
> | # | Item | Where | State |
> | --- | --- | --- | --- |
> | 1 | **Look switch.** `Theme.look` (`"glaze"` on this branch), `Theme.setLook`, `Theme.lookChanged`; [[UI Lab]] `look classic\|glaze`. The HUD, the goal card (VenueUI) and the window (Panels, reopened on the same panel and tab) build themselves again in the new look. | `Theme.luau`, `Hud.luau`, `Panels.luau`, `VenueUI.luau`, `DevTools.luau` | Built, checked live both ways |
> | 2 | **Glaze material.** `Kit.chunky` draws it when the look is `glaze` (`glazeChunky`): shadow slab, lip, face gradient, bottom shade, gloss band, rim line. New parts for the HUD: `Kit.capsule` (a plate with no button), `Kit.tag` (the small tabs), `Kit.tube` (the energy bar), a Glaze `Kit.dot`. The classic drawing is untouched. | `Kit.luau` | Built |
> | 3 | **Motion.** Press, release, hover (mouse only), window open and close, and the reduced variant, from `Motion.luau`; REDUCE EFFECTS or Roblox's Reduce Motion give the reduced one. Under Glaze, REDUCE EFFECTS also stops the HUD's "look here" decoration (light sweeps, SHOW OFF's breathing, the full tank's pulse). | `Motion.luau`, `Kit.luau`, `Actions.luau`, `Panels.luau`, `Hud.luau` | Built, measured frame by frame |
> | 4 | **Icons.** Glaze buttons ask for the Glaze atlas and fall back to the classic one; SHOP asks for `shopbag` and shows `moneybag`. Icons break out of the top of a button by `Theme.glaze.icons.maxOverflow`, tilted. | `Kit.luau`, `Hud.luau` | Built; the Glaze atlas itself is still not uploaded |
> | 5 | **Layout.** `Layout.GLAZE_SIZES` per device class; the menu `Layout.GLAZE_MENU` (five buttons, REWARDS two cells wide, no CODES) placed by `Layout.cellGrid` (not a UIGridLayout); console: shorter progression tiles (the lead's correction, below), and the boost fit always counts the bubble on the top tile and the badges' hanging timers; touch screens: the energy bar gives up length until what is drawn of it clears SHOW OFF by `Layout.CLEARANCE`. HUSS and SHOW OFF keep their sizes. | `Layout.luau`, `Hud.luau` | Built, no overlaps at any preset |
> | 6 | **REWARDS note.** A gold tab under the label: GIFT READY!, DAILY READY! or DRILL DONE! when something can be claimed, else the next playtime gift's countdown, else the streak day, else none; hidden during the tutorial. From what the client already knows; no server change. | `Rewards.luau`, `Hud.setMenuNote` | Built; seen showing DAILY READY! and GIFT READY! |
> | 7 | **Codes.** Under Glaze a GOT A CODE? card in the SETTINGS window (`Panels.registerSettingsSection`) that answers in place (below); under classic the CODES tab and button as before (`registerRewardsTab` takes the looks a tab shows in). | `Rewards.luau`, `Panels.luau` | Built; all three answers seen on the card |
> | 8 | **The rest of the HUD.** Power capsule with the gold inner ring, rank pill, goal card, boost badges, energy bar, the tabs on HUSS and SHOW OFF, the HYPE button. The training tray, hint, toasts and test-session tag keep the classic drawing (not in the list). | `Hud.luau`, `Actions.luau`, `VenueUI.luau` | Built |
> | 9 | **Check.** Every preset in both looks, press and window recordings, codes, REDUCE EFFECTS, classic against the pre-branch capture. | [[Playtest Log]] 2026-11-25 | Done in Studio; not on a real device |

> [!warning] Unverified
> - The Glaze atlas (`shopbag`, the sticker edges) and the size rule for it: no id yet.
> - Touch and gamepad behaviour beyond layout: the device presets emulate size and input class, not a real phone, tablet or console.
> - How the press and the hover *feel* at full speed: the Studio window recorded at about 15 to 30 frames a second.

### After the lead's review (2026-11-25)

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25
> The lead approved the Glaze HUD and asked for five corrections ([[Decision Log]]):
> - **The TV's progression tiles are shorter** (`Layout.GLAZE_SIZES.console`), so four boosts with their timers fit under the goal card; the bubble is back on the tile's top-right corner on every class; the fit counts it and the timers whether or not they show. Four boosts were running their timers under UPGRADES with the earlier tile.
> - **The codes card answers in place:** CODE REDEEMED with what the code gave (the line of the server's own notice, which the client already received for the banner), ALREADY USED, or NOT A CODE, each in its colour under the field. The banner is unchanged and is still drawn under the window.
> - **One window per entry:** REWARDS opens a REWARDS window with DAILY, DRILLS and GIFTS; SHOP a SHOP window with the store alone; SETTINGS a SETTINGS window with the settings and the codes card. The same panel (`more`) shows the entry's view (`GLAZE_VIEWS` in `Panels.luau`); the lab's `open more <tab>` reaches each (`codes` opens SETTINGS). Their contents are unchanged in this stage. The classic look keeps one window with every tab.
> - **The settings fit:** the SETTINGS body's cards are taller cells, each card's line fits (REDUCE EFFECTS's line over its switch, not cut off), and the body scrolls on a short screen.
> - **F6 flips the look** in a Studio playtest, with a toast naming the look ([[UI Lab]]).

> [!warning] Unverified
> At the TV preset with four boosts the timers end 2 design pixels above the top of the bubble on UPGRADES (16 above the tile itself): nothing overlaps or is hidden, but the gap is under `Layout.CLEARANCE` (16). Reported to the lead with the numbers; no other rule invented ([[Known Issues]]).

### Decided while building

The lead's or the implementer's calls where the design left a gap; each is in [[Decision Log]] and open to Andrew's review.

- **HUSS's press comes after the HUSS.** The HUD calls `HussController.holdBegin` and only then the button's press (`ManualPress`, `Kit.press`); measured on the same frame as the input.
- **The squash is the shapes, not the words.** The design's press squashes the button to 1.05 x 0.88; the engine's UIScale is uniform, so the lip and the face squash (their size and place) and the icon and label ride down with the face at their own size.
- **The spring is Back Out.** The design asks for an overshoot of about 1.9; the engine's Back ease has one fixed overshoot (about 1.7).
- **Reduced windows don't cross-fade.** The design asks for a 0.12 cross-fade; a whole window can only fade as a CanvasGroup, which would clip its title tab and close button. With REDUCE EFFECTS the window appears at its size and only the dim fades.
- **The REWARDS note's words** (GIFT READY!, DAILY READY!, DRILL DONE!, GIFT IN m:ss, DAY n STREAK): only GIFT READY! is drawn on the boards.
- **Badges' timers hang under the badge** as on the boards, and the fit counts them.
- **One lip per action across classes**: HUSS and SHOW OFF keep the desktop lip on every class (a lip that follows the size would need the button rebuilt on every resize).
- **SHOW OFF's tab colour** keeps its meaning from the classic look (gold for a full send, green for a payout, navy while charging).

## What is open

> [!question] Open questions, for Andrew
> - **Uploads.** Seven images wait in `assets/ui/build/`: the six art atlases (`art_balls_a.png`, `art_balls_b.png`, `art_balls_c.png`, `art_moves_a.png`, `art_moves_b.png` and `art_forms.png`) and `atlas_glaze.png`. Does he upload them, or approve an upload through Studio? Their ids then go in `uploads.json`, and `art_module.py` and `icons_module.py` are run again.
> - **The art itself.** His review of the ball, move and form illustrations, including whether the moves meet *"eight distinct visual identities based on their actual animations"*.
> - **LOCK IN's wording.** The copy lists what a LOCK IN resets, but the code also resets Energy and Focus, and the player's form does not change at every level (`ShopService.luau`, `Config`; found while drawing the board). Should the copy say so, and what should NOW and NEXT show when the form does not change?
> - **3D previews.** Whether any screen uses one. LOCK IN's now and next panels are designed to hold the player's own character.
> - **Real devices.** Like the current UI, nothing of this has been seen on a phone, tablet or console ([[Verification Status]]).

> [!question] Open questions, for the design
> - **References still to draw:** tablet and console boards for the collection, and the states the boards leave out (HANDOFF.md lists them).
> - **The two layout notes** from the prototype check (the console's dot against a boost's timer, the small phone's energy bar near SHOW OFF) are built in Stage 1 (below); Andrew has not seen them.
> - **Stage 1's own choices** (below, "Decided while building"): his review may change any of them.

## Related

- [[UI System]] · [[UI Design System]] · [[UI Layout]] · [[HUD and Panels]] · [[UI Lab]]
- [[Decision Log]] · [[Playtest Log]] · [[Verification Status]] · [[Known Issues]]
