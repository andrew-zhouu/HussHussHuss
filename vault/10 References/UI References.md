---
area: references
status: reference
updated: 2026-11-30
---
# UI References

References for the interface, with what we take from them. How our UI is built today is in [[UI System]].

> [!warning] The images are not in this vault
> All four are other people's work. They were shared in a development conversation and are described here in words only. See the rule in [[Visual References]]. If Andrew has links to their sources, they belong in the entries below.

## What Andrew asked for

When he supplied them (2026-11-23) he pointed at: *"colorful illustrated icons, bold outlined typography, dimensional buttons, gradients, borders, shadows, and polished shop interfaces."* He described them as style and quality references, to guide new UI and establish reusable foundations, with the comprehensive overhaul saved for its own pass.

## The four references

### 1. A simulator shop screen

**Source:** not recorded. **Added by:** Andrew, 2026-11-23. **Rights:** link only (no link yet).

A shop panel over a plain test world, with a HUD around it.

- A coloured title bar with a white close button; the panel has a thick dark outline and rounded corners.
- **Cards with patterned fills** (a subtle checkerboard) in saturated colours, one colour per kind of item.
- **Illustrated icons** for every item: a star, eggs, stacks of ingots, cash.
- **Prices in a pill** with the currency's icon, sitting at the bottom of each card.
- A featured offer at the top, wider than the rest, with a one-line pitch.
- Outside the panel: a column of square illustrated icon buttons on the left, and a bottom bar with level progress and a large money readout.

### 2. A simulator UI pack's title image

**Source:** not recorded; the image is labelled as a UI pack. **Added by:** Andrew, 2026-11-23. **Rights:** link only. It appears to be a commercial or community asset pack: we take the style lesson, not the assets.

- One large rounded panel with a thick dark outline and a soft vertical gradient.
- **Heavy rounded lettering in white with a dark outline** and an inner shade.
- A row of **square buttons**, each a saturated colour with a lighter inner highlight, a darker bottom edge that reads as depth, and a white pictogram outlined in dark.

### 3. A game-pass store example

**Source:** not recorded. **Added by:** Andrew, 2026-11-23. **Rights:** link only.

- A slanted **ribbon header** with the store's name, and a red, raised close button breaking the panel's corner.
- **Tabs down the left side**, each an illustrated icon with an outlined label.
- A **featured card** with a rainbow gradient, a coin-like badge, the benefit in one sentence, the price in a contrasting colour and a Buy button.
- A **grid of cards**, each a single strong colour with a circular sunburst badge behind its icon and an outlined name.
- The whole panel sits at a slight tilt.

### 4. A sheet of buttons in many colours

**Source:** not recorded. **Added by:** Andrew, 2026-11-23. **Rights:** link only.

- The same square and round button drawn in about ten colours, each in two states.
- A white icon with a dark outline, a darker rim, and a lighter band across the upper half.
- Small close buttons in every colour.
- The lesson is the **system**: one shape, one construction, many colours.

## What they have in common

1. **Thick dark outlines** on panels, buttons, icons and text.
2. **Depth from a darker bottom edge** and a light band on top, not from realistic shading.
3. **Saturated flat colour**, one colour per meaning, with gradients kept subtle.
4. **Illustrated icons** carry the personality. None of them uses emoji.
5. **Heavy rounded type**, white with a dark outline.
6. **Prices and currencies have their own treatment.**
7. **Featured offers are visibly different** from the rest of a list.

## Where we stand against them

> [!success] Implemented on the `ui-overhaul` branch, 2026-11-24 (merged into `main` on 2026-11-29; Andrew approved the look on 2026-11-24)
> Points 1 to 6: ink outlines, lips and gloss, one colour per meaning, our own illustrated icons in place of emoji, heavy rounded type with outlines, prices on their own buttons with the power icon. Point 7 only in the store tab, where game passes are gold and products cream. See [[UI Design System]]; what the Creator Store offers is in [[UI Store Research]].

## What we are not taking

- Any artwork, icon or layout as drawn. Ours will be original.
- The pet, egg and hatching content: those are the references' game systems, not ours.
- A shop-first HUD. Our screen is led by the HUSS and SHOW OFF actions.

## Adding more

Use the [[Reference Entry]] template and keep the "what we take" list specific.
