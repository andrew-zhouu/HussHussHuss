# UI Overhaul 2.0: implementation handoff

For whoever builds this in Roblox. The design is approved (see `vault/07 UI VFX SFX/UI Overhaul 2.md` and the Decision Log, 2026-11-25). This file says what to build, in what order, and how it is judged. `tokens.json` beside it holds the numbers; `boards/` holds the pictures to match.

## Ground rules

- Branch `ui-overhaul-2`. `main` is not touched. Nothing is merged without Andrew.
- The current interface stays as a working fallback. A single switch, the **look** (`classic` or `glaze`), chooses between them; the UI lab can flip it live (`look classic`, `look glaze`) so the two can be compared at any device preset. With `look classic` the game is exactly what it is today.
- One piece at a time, each one checked in Studio before the next (`CLAUDE.md`: keep the old path until the new one is verified).
- No change to gameplay numbers, prices, unlock rules, LOCK IN, HUSS and SHOW OFF behaviour, animations, VFX, SFX, music or crowd. If a design cannot be built without one, stop and ask.
- HUSS answers on the frame of the input. No tween, yield or effect may sit in front of that.
- UI motion obeys REDUCE EFFECTS and the system's reduced-motion setting (`tokens.json`, `motion.reduced`).
- Popup policy unchanged: routine things stay light, only major moments are loud.
- Build from the kit. No one-off styling in a screen's code; if a screen needs a new part, it goes in the kit with the tokens.
- No emoji. White text on colour is outlined; dark ink text on light plates is not.
- Targeted Studio checks with the UI lab's device presets, not full-game regression runs.
- The vault is updated in the same change as what it describes (`CLAUDE.md`), and `python tools\check_vault.py` passes.

## What "matches the reference" means

At the desktop preset the built screen and its board in `boards/` agree on: what is there, where it is, how big it is (within a couple of design pixels), which thing is loudest, the colours of the tokens, the outline and lip of every button, and that nothing overlaps or is clipped at any device preset. The boards are drawings, so exact gradient curves, the round highlight on HUSS and animated stripes are not the test. Where the engine cannot do what a board shows, say so rather than approximating silently.

`boards/hud-engine-prototype-*.jpg` are captures of a throwaway prototype of the HUD made of real engine objects. They show the HUD's target look in the engine at six screen sizes and are the best guide to how the Glaze material translates. The prototype's source is `review/ui2/round2/studio/glaze_hud.luau` (git-ignored, on the lead's machine).

## Stage 1: the look switch and the Glaze HUD

1. **Look switch.** `Theme.look`, default `glaze` on this branch. Lab command `look`. Changing it rebuilds the HUD and any open window.
2. **Kit, Glaze material.** `Kit.chunky` and the parts built on it draw the Glaze material when the look is `glaze`: face gradient, gloss band, rim line, bottom shade, lip, optional shadow slab (`tokens.json`, `material`). The classic drawing is untouched.
3. **Motion.** One small module with the timings in `tokens.json`, `motion`: press, release, hover (mouse only), window open and close, and the reduced variant. Kit buttons use it under `glaze`.
4. **Icons.** Use the Glaze icon atlas when it has an asset id (`Icons` knows both atlases); until then the classic atlas, and `moneybag` in place of `shopbag`. Icons are larger and may leave their button by at most 6.
5. **Layout.** Glaze sizes per device class (`tokens.json`, `hud`). HUSS and SHOW OFF keep their sizes. The secondary menu becomes five buttons with REWARDS two cells wide; CODES has no button. Console: the dot on a progression tile sits top-left and the boost fit counts it. Small phone: the energy bar clears SHOW OFF by 16.
6. **REWARDS button.** Icon left, label, and under it a gold pill that reports what the game already knows (something to claim, else the next gift's countdown, else the streak day, else no pill). No new server data.
7. **Codes.** Under `glaze`, the code field lives in the Settings tab of the existing window (the full Settings window is stage 3). Redemption, validation and feedback are the existing ones.
8. **The rest of the HUD** in the Glaze material: power capsule (thin gold inner ring), rank pill, goal card, boost badges, energy bar, the tabs over HUSS and SHOW OFF.
9. **Check** at desktop, laptop, the Studio window, console, tablet, phone and small phone, in both looks: captures of each; nothing overlaps or clips; pressing feels right; every menu still opens; a code redeems from Settings; REDUCE EFFECTS stills the motion; `look classic` is unchanged from before the branch.

## Stage 2: the Foil collection (Basketballs)

The showcase, the grid behind its key, the meter, the states, buying, finishing the set, and the compact layout, from `boards/basketballs-*.jpg` and `tokens.json` (`collection`, and `windows` for how any large window fits a screen and which layout a device gets). Art through `UI/Art.luau` (`Art.apply`); while an atlas has no id the card falls back to today's tinted icon so nothing breaks, and in Studio a dev-only preview feeds the real pictures through `Art.override` so the screen can be judged before anything is uploaded. The Foil parts (window, card, meter, key, strips, the big button's forms) go in the kit so Moves and LOCK IN can reuse them.

## Stage 3: the other windows

Moves and LOCK IN in Foil; Upgrades, Shop (honest coming-soon), Settings with Codes, Rewards (three tabs) and Venues in Glaze, from their boards. Each window is its own size and layout. Tablet and console references for the collection are still to be drawn.

## Open, and who it waits on

- Art and icon atlases are not uploaded (the art atlases listed in `tokens.json`, `assets.atlases`, and `atlas_glaze.png`). Andrew uploads them, or approves an upload through Studio; ids go in `assets/ui/build/uploads.json`, then `python tools/ui/art_module.py` and `python tools/ui/icons_module.py`.
- A selected tab in a Glaze window is a white plate with ink text (the Rewards board shows gold; build white).
- Anything the boards leave undrawn (x10 and MAX quotes, "GUIDING", an already-claimed day, a gift ready to open, phone layouts of the Glaze windows) follows the nearest drawn state and is shown to the lead before it is called done.
