# Mockup sources

The HTML/CSS generators the reference boards in `../boards/` were rendered from. They are kept so a board can be redrawn; they are not part of the game.

- `mockups/`: shared board styles, the round 1 Glaze and Foil styles some boards reuse, and the icon loader (`build.mjs`).
- `round2/`: the revised Glaze HUD (`build2.mjs`, `r2.css`: the candy button material in the engine's geometry) and the shopping bag drawing.
- `round3/`: the Foil Basketballs collection (`foil2.*`), the Foil Moves and LOCK IN boards (`foilmenus.*`), the Glaze menus (`menus.*`) and the renderer (`render3.mjs`).
- `art/render_png.py`: renders the collection art (`assets/ui/art/`) to the transparent PNGs the boards show. Run it first: `python art/render_png.py balls` and `python art/render_png.py moves`.

To redraw a board: Node 20+, Microsoft Edge, then `cd round3 && node render3.mjs <board>` (for example `foil-show`, `moves`, `upgrades`). Output goes to `round3/out/`, which Git ignores. Fonts load from Google Fonts.
