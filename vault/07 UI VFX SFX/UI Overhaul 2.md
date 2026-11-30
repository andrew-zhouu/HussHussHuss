---
area: ui-vfx-sfx
status: mixed
updated: 2026-11-30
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
  - StarterPlayerScripts/Client/UI/Foil.luau
  - StarterPlayerScripts/Client/UI/BallCollection.luau
  - StarterPlayerScripts/Client/DevArtPreview.luau
  - tools/ui/art_preview.py
  - StarterPlayerScripts/Client/UI/Windows.luau
  - StarterPlayerScripts/Client/UI/MovesWindow.luau
  - StarterPlayerScripts/Client/UI/LockInWindow.luau
  - StarterPlayerScripts/Client/UI/Glaze.luau
  - StarterPlayerScripts/Client/UI/GlazeScreen.luau
  - StarterPlayerScripts/Client/UI/UpgradesWindow.luau
  - StarterPlayerScripts/Client/UI/ShopWindow.luau
  - StarterPlayerScripts/Client/UI/SettingsWindow.luau
  - StarterPlayerScripts/Client/UI/RewardsWindow.luau
  - StarterPlayerScripts/Client/UI/VenuesWindow.luau
  - StarterPlayerScripts/Client/UI/TitlesWindow.luau
  - StarterPlayerScripts/Client/UI/LockInConfirm.luau
  - StarterPlayerScripts/Client/UI/Actions.luau
  - StarterPlayerScripts/Client/UI/Rewards.luau
---
# UI Overhaul 2

The second redesign of the interface, approved by Andrew on 2026-11-25 and worked on the `ui-overhaul-2` branch. It changes how the game looks and how its menus present things; it does not change what they do. The interface as it was before this branch is the **classic look**, described in [[UI System]], [[UI Design System]], [[UI Layout]] and [[HUD and Panels]]; it stays in the game as the fallback.

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29): Stages 1, 2, 3A and 3B
> The look switch and the Glaze HUD (Stage 1, below), approved by the lead with five corrections, all built. The Foil Basketballs collection (Stage 2, below), with the fixes from the review of Stage 1's code. Both checked in Studio at every UI lab device preset ([[Playtest Log]], 2026-11-25); Stage 2 not reviewed by the lead or Andrew yet; nothing on a real device. Stage 3A (Moves and LOCK IN in Foil) is built and checked in Studio, then corrected after the lead's review. Stage 3B (the Glaze everyday windows) is built, accepted by the lead and committed. The finishing round (below) is built and checked in Studio: the overhaul is complete in code. The seven images are uploaded, and the final round (below) settled LOCK IN's wording and confirmation. After Andrew played it, the polish pass (below) made the power and the title, the energy bar, HUSS's full state, the labels and the badges larger and louder, added TITLES, put GIFTS first in REWARDS and made LOCK IN safe in both looks. What waits is outside the code: Andrew's play-through and review, real devices, and the merge (below, under What is open).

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

> [!success] Built in Stage 2 (below): the Basketballs collection (Foil)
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

> [!warning] Unverified on a real device
> Uploaded through Studio on 2026-11-25 (Andrew: *"Upload via Studio"*): the six art atlases (`art_balls_a`, `art_balls_b`, `art_balls_c`, `art_moves_a`, `art_moves_b`, `art_forms`) and `atlas_glaze` have their ids in `assets/ui/build/uploads.json`, and `Art.luau` and `Icons.luau` were regenerated from it. In a rebuilt Studio playtest with the preview off every picture and sticker icon on Basketballs, Moves and LOCK IN came from the uploaded atlases ([[Playtest Log]]). Not seen on a phone, a tablet or a console.

### The Glaze icon atlas

A second icon atlas beside the classic one: every icon with a white sticker edge baked in, plus the new `shopbag` icon for SHOP. [tools/ui/glaze_atlas.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/ui/glaze_atlas.py) builds it from the icons of `make_icons.py` (the classic atlas is untouched), and [tools/ui/icons_module.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/ui/icons_module.py) writes both atlases into `Icons.luau`. A call site asks for it with a third argument, `Icons.apply(image, name, "glaze")`. The pipeline is in [[UI Design System]].

> [!warning] Unverified on a real device
> Uploaded with the art on 2026-11-25. Every Glaze button and HUD icon asks for `"glaze"` (through `Kit.icon`, which makes the label `Icons.GLAZE_SCALE` bigger, `Kit.iconSize`), and SHOP shows the shopping bag. Seen only in Studio. `hoop`, the effect sprites and tinted icons keep their classic drawing ([[Decision Log]]).

## How it will be built

> [!todo] Planned
> The working rules Andrew set for this pass:
> - **On `ui-overhaul-2`**, created from the latest validated `venue-audio` branch. `main` is untouched. *"Do not merge into `main` without my approval."* (He approved the merge on 2026-11-29: [[Decision Log]].)
> - **The current UI is the fallback.** One setting, the **look** (`classic` or `glaze`), chooses between the two, and a [[UI Lab]] command, `look`, flips it live so they can be compared on any device. `classic` is exactly the interface before this branch. The old path stays until the new one is verified in Studio. (The switch is the lead's design; built in Stage 1.)
> - **One piece at a time**, in three stages ([HANDOFF.md](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/ui/reference/ui2/HANDOFF.md)): the look switch and the Glaze HUD; the Foil Basketballs collection; the other windows.
> - **Roles:** the lead designer session (Fable) does creative direction, artwork and visual review; implementation is delegated to Opus agents, and the lead reviews their renders.
> - **Checks:** *"Use targeted Studio checks and rapid iteration rather than lengthy full-game regression runs."*
> - **Detailed design decisions:** *"You can make the remaining detailed design decisions autonomously within this approved direction"* (Andrew to the lead, 2026-11-25).

## Stage 1: the look switch and the Glaze HUD

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29)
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

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29)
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

## Stage 2: the Foil Basketballs collection

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29)
> Under the `glaze` look the BALLS button opens the Foil collection; under `classic` the BASKETBALLS panel is unchanged. The numbers live in the code: colours and each ball's card frame in `Theme.foil`, the parts' sizes in [UI/Foil.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Foil.luau) (written as the board's CSS writes them, a box including its border), the two layouts and the fit rule in [UI/BallCollection.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/BallCollection.luau), the timings in `Motion.luau`.
>
> | # | Item | Where | State |
> | --- | --- | --- | --- |
> | 1 | **Foil parts in the kit:** the window (indigo light, spotlight, crossed hairlines, gold hairline, the orange title tab and the round red close), the collectible card at two sizes in its item's frame colours (strip, seal, padlock, NEXT flag, gold ring with its halo, in-hand ring, focus ring), the meter and count, the grid key, the wallet, the dark plate, the ledge and floor light, the sweep, the seal stamp, the confetti. The big button's five forms are made by the screen from a Glaze button and a plate | `Foil.luau`, `BallCollection.luau` | Built |
> | 2 | **The showcase:** the featured card in the gold ring, two neighbours each side (one on the compact layout) at the token scales and brightness, the picture breaking out of its window, ledge and floor light, arrows, the comparison line, the button, the hint; stepping springs; opens on the next ball (the ball in hand when all are owned) | `BallCollection.luau` | Built; within 1 design pixel of the board at desktop |
> | 3 | **The grid** behind the key: all twelve, no scrolling; a pick returns to the showcase on that ball; the key shows the view it goes to; a cross-fade | `BallCollection.luau` | Built |
> | 4 | **States and the button** as `collection.states` and `stateStrip` say; locked cards keep their colours, dimmed, with a padlock | `Foil.luau`, `BallCollection.luau` | Built; seen in `fresh`, `mid`, `broke`, `max` |
> | 5 | **Buying:** the existing action and sound, then the card's pop, the seal on the ball it replaces, IN HAND moving, the slot and count, the multiplier flying up, the showcase moving on. A refusal shows the server's own words (on the comparison line) and changes nothing | `BallCollection.luau` | Built; a real purchase recorded |
> | 6 | **Finishing the set:** COMPLETE with a crown, the hairline to full gold, one burst of gold confetti in the window; no popup | `Foil.luau`, `BallCollection.luau` | Built; seen at `max` (the burst through the lab's `celebrate`: a real twelfth purchase was not made) |
> | 7 | **Art** through `Art.apply`, today's tinted ball icon where there is none; a Studio-only preview from the atlases (`art_preview.py` writes the data into the git-ignored `devart/`, only the dev build carries it, `DevArtPreview.luau` decodes it into EditableImages for `Art.override`) | `DevArtPreview.luau`, `tools/ui/art_preview.py`, `dev.project.json` | Built; the preview at the atlases' 511 px loads in 1 to 2.5 s |
> | 8 | **Fitting the screen:** the wide layout from a 1180 by 640 canvas, the compact one below it (phones, a TV); scaled down to fit inside a margin (36 on a TV), counting what stands out of the window; touch controls at 66, sized back up after a fit (at most 1.15) | `BallCollection.place` | Built; checked at all eight presets |
> | 9 | **Input:** hover, click, Left and Right keys; swipe on touch; gamepad (D-pad, bumpers, left stick, A, Y, B, the white ring, glyphs); bound only while open | `BallCollection.luau`, `ShowOffController.luau` (Y is ignored while the window has the gamepad) | Built; gamepad by simulated buttons; swipe not driven |
> | 10 | **Motion:** deal-in, carousel step, the picture arriving, card hover, the idle rule, the buy sequence; REDUCE EFFECTS and reduced motion still them | `Motion.luau`, `BallCollection.luau`, `Foil.luau` | Built; recorded both ways |
> | 11 | **The lab:** `balls show\|grid\|select <n>\|buy\|celebrate\|info`, `art preview`; `open balls`, `click PanelClose` and `click BuyBall_<n>` work in both looks; Onboarding points at nothing inside the panel | `DevTools.luau` | Built |

> [!warning] Unverified
> - Not seen by the lead or Andrew; nothing on a real phone, tablet or console; a real swipe and a real gamepad were not driven (simulated buttons only); Roblox's own reduced-motion setting was not tried (REDUCE EFFECTS was).
> - The pictures seen are the dev preview's: the atlases are not uploaded.

### Where it differs from the boards

The light and the glows are built from what the atlas has ([[Decision Log]], 2026-11-25): the spotlight is an ellipse rather than a trapezoid, the crossed hairlines are wider and fainter, the gold ring's glow is stacked outlines, a picture's shadow is not blurred and a locked picture is tinted rather than desaturated. The game's formatter writes x1K where the board drew x1000. The compact grid's rows are closer than the board's so that the cards stay inside the window, and the phone grid hides the wallet. The board's 10-point labels are 11. The spring's overshoot is Back's (as in Stage 1).

### After the review of Stage 1's code (2026-11-25)

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29)
> A review of the Stage 1 commit found defects; fixed in this stage:
> - **A look switch during a hold on the HUSS button** left HUSS tapping by itself: the old button was destroyed before its release arrived. A hold now ends when the button is built again (`Hud.luau`).
> - **The press flag before the HUSS:** the HUSS still comes first on the frame, but the button counts as pressed before it, so the third HUSS no longer pops a pressed button (this had changed the classic look).
> - **REDEEM once at a time,** and a second redemption's line is no longer cleared by the first one's timer (`Rewards.luau`).
> - **REDUCE EFFECTS under Glaze** now also stills the HUSS feedback (punch, rings, light), the full tank's head-shake (a red word instead), SHOW OFF's arrival, the full tank's sweep and every `Kit.pop` (`Kit.still`); the classic look keeps all of it.
> - **The HUD's own numbers** moved from `Hud.luau` into `Theme.glaze.hud`; the gold ring is a `Kit.capsule` option and the boost badge is `Kit.boostBadge`; no visual change (a fingerprint of the HUD's drawing before and after).
> - **After a HUD rebuild** the tutorial's hand points at the new button at once, and a gamepad's selection moves to the new button of the same name.

### After the creative director's review of Stage 2, and the review of its code (2026-11-25)

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29)
> - **The room's light:** dark bands of the edge colour along each side of the window and a stronger spotlight over the featured card; the gold halo reaches about 30 design pixels in ten fainter steps; a Foil window dims the room more than the others (`Theme.foil.backdrop`).
> - **Type on the compact layout** is never under 15 (the meter's caption apart); the multipliers on the cards, the stage and the fly-up use the real multiplication sign (display only).
> - **Cost:** the showcase builds only the cards that can be seen, and only the view on screen keeps its cards (counts in [[Playtest Log]]); the gold ring and the focus ring are built the first time they are needed.
> - **One request at a time** across every Foil window and every opening of one (`FoilScreen.request`): a press while one is out does nothing, the lock holds until the result has reached the client, and a reopened window never plays an old press's sequence. A swipe counts only a touch that begins on the stage, and a card it ends on is not picked. The meter's breath and the idle motion restart only when what moves changes; one subscription renders; Roblox's reduced-motion setting is listened to while a window is open; the confetti covers the whole window at any fit; the art preview reports a bad data module instead of hanging; REDEEM's guard is module-level; the HUD's reselect runs under Glaze only.

## Stage 3A: SHOW-OFF MOVES and LOCK IN in Foil

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29)
> Under the `glaze` look MOVES and LOCK IN open Foil windows; under `classic` the panels are unchanged. What the three Foil windows share moved into `UI/FoilScreen.luau` (now [UI/Windows.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Windows.luau)) (fit and layouts, shell, the action button's forms, arrows, input, the one-request rule, the moments); the new parts are in `Foil.luau`; the colours in `Theme.foil` (each move's card frame, LOCK IN's red and gold); each move's stage light is the game's own move colour (`Moves.COLORS`).
>
> | # | Item | Where | State |
> | --- | --- | --- | --- |
> | 1 | **Moves:** the purple title tab; the stage lit in the move's colour with its picture, MOVE n OF 8, name, line and the POWER and CROWD REACH chips; the button in its five forms (BUY, the price still to earn, EQUIP, the EQUIPPED plate, BUY <the move before> FIRST); the programme of eight compact cards, the staged one in the gold ring and the equipped one in the cyan ring; the MOVES n/8 meter. Buying: the existing action and sound, the card's pop, the meter's tick, the power flying up, then the next move. Equipping: the existing action. Opens on the next move to buy | `MovesWindow.luau`, `Foil.luau` | Built; buy and equip done for real |
> | 2 | **LOCK IN:** the red title tab; the ladder of forms as round crops of the form pictures, the count; NOW and NEXT at one zoom (the final form's body scale over the next level's, about the feet); the same-form and last-form captions and the LEVEL n tag; the multiplier as the hero; RESETS and KEEPS chips; the run's bar; the button's three states with the existing two-step confirmation and action | `LockInWindow.luau`, `Foil.luau`, `Panels.luau` (`LOCKIN_CONFIRM`, the classic panel's own timing, now shared) | Built; a real LOCK IN done in a test session |
> | 3 | **Art:** moves and forms through `Art.apply`; the preview covers every kind (`art_preview.py ball move form`); without a picture a move shows the moves icon and a form a numbered medallion | `Foil.luau`, `tools/ui/art_preview.py` | Built; the stand-ins not seen (the preview was on) |
> | 4 | **Fitting, input, motion** as the collection's (FoilScreen); arrows, D-pad and bumpers browse, A presses (once per press: a held A does not repeat), B closes; deal-in, the picture's arrival, idle motion only on what can be bought (Moves) or while LOCK IN is ready | `FoilScreen.luau` | Built; gamepad by simulated buttons |
> | 5 | **The lab:** `moves`, `lockin`, `server lockin <level> [share]`, `foil delay`; `click Move_<n>`, `LockInButton`, `PanelClose` in both looks | `DevTools.luau`, `DevService.luau` | Built |

> [!warning] Unverified
> - Not seen by the lead or Andrew; nothing on a real device; a real swipe and a real gamepad were not driven.
> - The stand-ins for missing art were not looked at (the preview was on throughout).

### Where it differs from the boards

As for the collection, the lights and glows are the atlas's soft glow, not radial gradients or blurs: the stage's beam is an ellipse, not a trapezoid; the cones in the pedestals are glows. The big multiplier is a gold gradient on outlined text, without the board's outer glow beyond a soft halo behind it. The chevrons between the multipliers are the arrow icon three times. The medallion names are in the UI face, not Montserrat. The programme cards keep the board's sizes; long names shrink to fit.

## Stage 3B: the everyday windows in Glaze

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29)
> Under the `glaze` look UPGRADES, SHOP, SETTINGS, REWARDS and VENUES open Glaze windows; under `classic` the panels are unchanged. What the Foil and Glaze windows share is in `Windows.luau` (renamed from FoilScreen: fit and layouts, the shell, one request at a time with a parallel form for an action that names its item, input and the swipe guard); a Glaze window's life is `GlazeScreen.luau`; its parts are `Glaze.luau`, its colours `Theme.glazeWindow`.
>
> | # | Item | Where | State |
> | --- | --- | --- | --- |
> | 1 | **Upgrades:** six cards 3 x 2, each with its tile, level and bar, its line, the change with the NEW value loud, BUY with the price (grey with what is still needed; a dashed MAXED plate at the cap); the wallet; x1 / x10 / MAX. Buying is the existing action and sounds, with the card's pop, the bar's bounce and a rising +1; a refusal shows on the card's line | `UpgradesWindow.luau` | Built; bought for real, fast presses too |
> | 2 | **Shop:** the awning and scallops, NOT OPEN YET while anything is coming, passes and boosts with COMING SOON; a product with an id shows its price on a green button that opens the existing Robux prompt; an owned pass says OWNED | `ShopWindow.luau` | Built; the on-sale branch seen with stand-in ids, no real prompt |
> | 3 | **Settings:** three volume sliders (drag, tap, D-pad; the existing ten steps and setter, turning an old off switch back on), REDUCE EFFECTS as a switch, GOT A CODE? with the answer in place, the credit | `SettingsWindow.luau`, `Rewards.luau` (`Rewards.redeem`) | Built; codes redeemed with all three answers |
> | 4 | **Rewards:** DAILY, DRILLS and GIFTS as tabs with the white selected plate, each its own window height; the claims are the existing actions | `RewardsWindow.luau` | Built; each claimed for real |
> | 5 | **Venues:** banners from the venue's colour and icon, the multiplier, the chips, each state with GUIDE ME and the requirement's bar; training zones; MORE ON THE WAY | `VenuesWindow.luau`, `VenueUI.luau` | Built |
> | 6 | **Fitting, input, motion:** the windows rule; a short screen scrolls the body; white focus ring; bumpers switch tabs, the D-pad steps a selected slider; a drag that ends on a button is not a press; looping animations and timers belong to the window | `Windows.luau`, `GlazeScreen.luau` | Built; touch not driven |
> | 7 | **The lab:** `glaze info\|tab\|shop test`; the old `open` and `click` names work in both looks ([[UI Lab]]) | `DevTools.luau` | Built |
> | 8 | **Leftovers:** the training tray, its zone pill, the hint and the toasts wear the Glaze material in Glaze; banners draw above an open window; a pop settles back to the hover's size | `Hud.luau`, `Kit.luau` | Built |

> [!warning] Unverified
> - Not seen by the lead or Andrew; nothing on a real device; a real finger, a real gamepad and a real Robux prompt were not driven.

### Where it differs from the boards

The engine has no radial masks, clip paths or ellipses: the banners' rays and the today tile's rays are the kit's ray image, the floor is a rounded band, the ribbon's ends are square, the venue multiplier is flat (the board gives it a lip). A ready gift and a claimed day are not drawn on the boards; they follow the nearest drawn state ([[Decision Log]]). The compact daily tiles are a little wider. Sizes otherwise follow `menus.css`.

## The finishing round

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29)
> - **The sticker icons, previewed:** `art_preview.py ... icons` puts the Glaze icon atlas into the Studio-only preview; `Icons.override` (written by `icons_module.py`) shows it while the atlas has no id. In the Glaze look every icon `Kit.icon` makes is the sticker one, sized by `Icons.GLAZE_SCALE`, unless it is tinted (the tint would colour its white edge), sized by scale, or listed in `Icons.CLASSIC_ONLY` (the glow, the ray burst, and `hoop`, whose net reads busy with the edge). The tinted `ballwhite` is now only the collection's stand-in when a ball has no picture, so it stays classic.
> - **Banners and open windows** (the lead's rule, [[Decision Log]]): a banner that repeats what the open window shows is dropped; any other waits in the announcement queue until the window closes, the newest three; toasts still show, above the window. Banners and toasts are stilled by REDUCE EFFECTS under Glaze.
> - **Upgrades on the compact layout:** all six cards and their BUY buttons without scrolling (no description line; a refusal takes the change's place for a moment; BUY 56 tall). **Settings on the compact layout:** the field, REDEEM and the answer together (no key picture or helper line there).
> - **No list is capped:** the venue and zone rows scroll sideways when they do not fit (MORE ON THE WAY takes a slot left over, or none); the shop's rows follow the counts.
> - **The fourth review's fixes:** a slider owns its value while dragged and until the sent value comes back; a finger drags it only after sideways movement (a vertical scroll changes nothing); the switch ignores a drag's end; the drag guard learns which touches begin on the window from the engine's own hit test (an invisible catcher), drops a touch the system took, and expires; a refused claim shows the server's words in the window; after a redraw the gamepad's selection moves to the nearest button with its ring; one ding on a refused code and its own answer when the server cannot be reached; a switch back to classic restores the training pill exactly.

> [!warning] Unverified
> - The touch paths (the drag guard, the slider's touch gesture) are code read and mouse-tested only: no touch input could be simulated in Studio.

## The final round

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29)
> - **LOCK IN says what it resets** (Andrew: *"explicitly explain that LOCK IN resets HUSS Energy and Lock-In Focus"*, [[Decision Log]]). RESETS and KEEPS, checked against `ShopService`'s `rebirth` ([[LOCK IN]]), are six chips each, three to a row (`Foil.chipPanel`, a grid sized in whole design pixels): HUSS POWER, HUSS ENERGY, BASKETBALLS, UPGRADES, LOCK-IN FOCUS, MOVES; RANK, VENUES, TRAINING ZONES, STATS, GAME PASSES, BOOSTS. The window grew to hold the second row (34 design pixels in the wide layout, 32 in the compact one; the bar and the button moved down). A chip's words are set two spaces apart (FredokaOne's space is narrow, and "TRAINING ZONES" read as one word), and the ladder's names have a thin ink edge.
> - **The confirmation answers every press.** The first press says TAP AGAIN!, lights RESETS (its rim, a light round it, a small pop) and turns the run's bar red with *TAP AGAIN TO LOCK IN: YOUR RUN STARTS OVER*. The button's bar fills in gold through the arming moment (`Motion.lockInArming`; a press while it fills does nothing), the button flashes, and the bar runs down through `Panels.LOCKIN_CONFIRM`, behind the button's icon. The second press says LOCKING IN! until the server answers, then the window closes as before. `lockin info` names the stage (idle, arming, armed, sending).
> - **The final visual check** with the uploaded art: the HUD and every window at the Studio window and the phone preset, the pictures crisp, nothing clipped or overlapping; a ball purchase and LOCK IN's two presses recorded ([[Playtest Log]]).

> [!warning] Unverified
> - On a 19.5:9 phone the LOCK IN window is drawn about 5% smaller than before (fit 0.856 at the phone preset, from 0.901); the desktop, the Studio window and the tablet preset keep fit 1.
> - **No real touch or gamepad input.** This PC has neither, and Studio's `VirtualInputManager` refuses touch and gamepad events from the MCP's scripts. The windows were driven by mouse, keyboard, the lab and the MCP's ButtonA and DPad key events, which reach a window's bindings but are not a gamepad to Roblox ([[Verification Status]]).

## The polish pass: progression, exaggeration, energy and rewards

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29)
> Andrew, after playing the Glaze HUD: *"Players should not have to squint to understand our game."* Too many important things were small and quiet, and exaggeration is part of the design language. Built, in the Glaze look:
> - **Power and title, one button** (`Hud.luau`; `Theme.glaze.hud.power` and `.title`): the counter larger; under it the title plate, with the title you hold in its colour, how far you are in per cent, a bar with the next title's name in it, the trophy breaking out of its left end and a gold knob with an arrow on its right. It lifts and grows under the pointer, squashes when pressed, springs back and opens TITLES. A new title lights it in its colour: the early ones hang NEW TITLE! with the bonus under it, the major ones keep the centre banner, which says NEW TITLE! in this look. While a show-off's payout is held back, the plate waits with the counter.
> - **TITLES** (`TitlesWindow.luau`, in Foil): YOUR TITLE; the progress to the next (per cent, and all-time HUSS Power out of what it needs); NEXT TITLE fully revealed with what it needs and gives; every title on a path of cards with a track under them: the earned ones in their colours with a check, yours raised with YOU, the next with its gold ring and NEXT, the rest mystery cards with no name and no requirement. The path slides to your card and the cards rise in; its arrows, the wheel, a drag and a gamepad's bumpers move it. The rules are read, not changed: titles are `Config.Ranks`, earned with all-time HUSS Power (spending never lowers it and LOCK IN never resets it), each adding `RANK_POWER_BONUS`; the auras named on the cards are CharacterFX's.
> - **The energy bar** (`Layout.GLAZE_SIZES`, `Theme.glaze.hud.energy`): thicker on every device class, HUSS ENERGY on a cyan tab standing on its top edge, larger numbers, FULL! larger and landing with a pop; the swell while full is kept, never under the bar's size, and the light runs along it now and then. Charging, its body (trough, lip and shadow, drawn as one group) is a little see-through and its fill a touch lighter; full, both are solid. The cloud, the words, the numbers and the outline never change.
> - **HUSS** (`Actions.luau`): while charging, every HUSS sends a ring from just outside its edge that stays strong most of its way out (they used to start under the face and had faded by the time they showed, which is why they seemed not to play); the third, a gold ring and a white one after it. Full: bigger (in a slot of its own, so SHOW OFF does not move), a saturated gold with a white line inside the edge, a breathing glow and turning rays behind it, a burst when it fills, a FULL! tab, a light sweep, and a rattle every few seconds that SHOW OFF answers with a pop, so the eye goes on to what spends the energy. With REDUCE EFFECTS: the colours, the size, a still glow and the tab.
> - **Labels and badges:** the tabs on HUSS and SHOW OFF (FULL!, GO TO A STAGE, the payout) are sized from the button; the key caps, the boost badges' tabs, the REWARDS note, the goal card's lines and the DAILY tab's small lines are a size up. Notification bubbles (`Theme.glaze.dot`) are larger, with a highlight, a drop, a count (9+ past nine) and a pop when they appear; a claim (REWARDS, LOCK IN ready, a new venue to try) pings now and then, a count of things to buy keeps still.
> - **REWARDS:** GIFTS, DRILLS, DAILY, in both looks; the HUD button opens the first tab with something to claim, else GIFTS (the nudge on joining still opens DAILY); each tab wears a bubble with its count (DAILY: !) and the HUD button the total, from the game's own claim rules (`Rewards.claims`), updated on every change and once a second for a gift's time and a new day. Gifts that are ready and wait their turn say READY (they showed 0:00).
> - **LOCK IN:** RESETS HUSS POWER, HUSS ENERGY, BALLS & MOVES, LOCK-IN FOCUS, OTHER UPGRADES, TRAINING METER; KEEPS TITLE, VENUES, ZONES UNLOCKED, STATS, GAME PASSES, BOOSTS ([[LOCK IN]]). On a phone the chips are 21 (were 15), two to a row, and the line under the headline and the captions under the pedestals are left out for the room. Both looks confirm through one shared two-step (`LockInConfirm.luau`): the classic panel now ignores a fast double click as well, and sends once.

> [!warning] Unverified
> Seen only in Studio: no real phone, tablet, console, finger or gamepad. The status button's gamepad selection was not driven. The hover, the press and the motion were judged from 60 fps recordings and stills, not at full speed by a person. That GIFTS first brings players back more is a hypothesis, not measured.

## The mobile pass: a phone HUD of its own

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29)
> Andrew, after looking at the phone HUD: *"Mobile deserves an intentionally designed layout, not a uniformly scaled-down desktop layout."* The power and title module took 40 to 49% of a phone's width, the numbers crowded the middle of the screen, and the energy bar could reach further left. He asked for at least three genuinely different phone designs, compared in the same scene, the strongest chosen and built without waiting for him, and every alternative kept for his review.
> - **Three designs, built as live layouts** (`Layout.PHONE_DESIGNS`, data over the arrangement's phone placements): **A Crest** (the module stays at the top centre as a phone-sized object, the counter over a narrower title plate with the per cent in its bar), **B Rail** (the module flattened into one row in the band Roblox keeps for its top bar, starting where Roblox's buttons end), **C Profile** (the module as a card in the top-left corner, the occasional menus moved up into the top bar band as one row). Each tried a different place for the energy numbers. How they compared, the scores and the measurements: [[UI Layout]] (the mobile pass).
> - **Built: A Crest, refined.** The module is about 30% of a phone's width instead of 40% (36% instead of 49% on a small phone), every word at its size. The energy bar runs from the left thumb's reach to SHOW OFF, a little thicker; HUSS ENERGY stays on its tab at the left end, the numbers moved to the right end beside SHOW OFF, and FULL! lands in the middle of the gold bar. From C came the numbers' move out of the middle; after the first captures the plate was widened so long next titles keep their size, and the training tray went back to two lines over the long bar, its words a size up.
> - **Only phones in the Glaze look change.** Desktop, laptop, tablet and console keep the polish pass's HUD, and the classic look is untouched. The original phone layout, Rail and Profile stay in the [[UI Lab]] (`mobile original|crest|rail|profile`); the screen says LAB PHONE while one of them is on.

> [!warning] Unverified
> Seen only in Studio: in Andrew's device emulator (a 750 by 381 touch screen with Roblox's own thumbstick, jump button and top bar) and in the UI lab's phone, small phone, large phone and Android presets. Not on a real phone, not with a real finger. The left thumb's reach that the bar keeps clear of (`Layout.ROBLOX.thumb`) is a judgment from Roblox's measured thumbstick, not a measurement of thumbs.

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-29 (merged into `main` on 2026-11-29): B Rail V2
> Andrew compared the four and chose B Rail with the HUSS Power counter apart from the title: the title alone across the top in Roblox's top bar band, HUSS Power on its own at the right above UPGRADES with the boosts beside it, the long energy bar kept, and the payout flying to the counter's new place. It is the default on phones now; A Crest, B Rail, C Profile and the original stay in the lab. How it is laid out and measured: [[UI Layout]] (B Rail V2); the payout: [[Reward Feedback]].

## What is open

> [!question] Open questions, for Andrew
> - **The art itself.** His review of the ball, move and form illustrations, including whether the moves meet *"eight distinct visual identities based on their actual animations"*.
> - **3D previews.** Whether any screen uses one. LOCK IN's now and next panels are designed to hold the player's own character.
> - **Real devices.** Like the current UI, nothing of this has been seen on a phone, tablet or console, and no real touch or gamepad input could be made in Studio on this PC ([[Verification Status]]).
> - **The phone design.** Answered by Andrew on 2026-11-29: B Rail V2 (built); the others stay in the lab.

> [!question] Open questions, for the design
> - **References still to draw:** tablet and console boards for the collection (Stage 2 uses the wide layout on a tablet and the compact one on a TV, by the `windows` rule), and the states the boards leave out (HANDOFF.md lists them).
> - **Stage 2's own choices** ([[Decision Log]], 2026-11-25): his or the lead's review may change any of them.
> - **The two layout notes** from the prototype check (the console's dot against a boost's timer, the small phone's energy bar near SHOW OFF) are built in Stage 1 (below); Andrew has not seen them.
> - **Stage 1's own choices** (below, "Decided while building"): his review may change any of them.

## Related

- [[UI System]] · [[UI Design System]] · [[UI Layout]] · [[HUD and Panels]] · [[UI Lab]]
- [[Decision Log]] · [[Playtest Log]] · [[Verification Status]] · [[Known Issues]]
