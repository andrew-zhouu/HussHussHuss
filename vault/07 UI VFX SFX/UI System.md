---
area: ui-vfx-sfx
status: mixed
updated: 2026-11-23
sources:
  - StarterPlayerScripts/Client/UI/Kit.luau
  - StarterPlayerScripts/Client/UI/Theme.luau
  - StarterPlayerScripts/Client/UI/Hud.luau
---
# UI System

How the interface is built, the reusable pieces, and the style new UI should follow. Part of priority 4 in [[Development Priorities]]. What is on screen is listed in [[HUD and Panels]].

## How it is built

> [!success] Implemented

- **All UI is created from code.** There are no image assets: every panel, button and icon is a frame, a gradient, a stroke or a piece of text. Icons are emoji.
- **One design space.** The HUD is laid out for 1280 by 720 and scaled as a whole to the screen, within limits, so proportions hold from phone to desktop.
- **Touch layout.** On touch screens the HUSS button moves up clear of Roblox's jump button and the two-column menu moves to the top right.
- **Helpers** are in [StarterPlayerScripts/Client/UI/Kit.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Kit.luau); fonts and colours in [Theme.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Theme.luau).

## The visual language

From `Theme.luau`: night-court navy panels, basketball orange, electric cyan for HUSS Energy, gold for HUSS Power, party pink for the loud things. Four fonts: a rounded display face for general UI, a heavy one for numbers, a comic one for shouting, and a bold body face.

Colour has meaning and should keep it:

| Colour | Means |
| --- | --- |
| Cyan | HUSS Energy, training |
| Gold | HUSS Power, OVERTIME |
| Orange | HUSSing, "locked in" |
| Pink | The party, show-off |
| Green | Buy, confirm, yours |
| Red | LOCK IN, locked, warnings |

## Reusable components

> [!success] Implemented
> The "design foundations" section of `Kit.luau`, added with the venue work and used by the newer UI. In the file's words: chunky and toy-like, a saturated face that is lighter at the top, a darker lip underneath, a thick navy outline, a soft shine and outlined text.

| Component | What it is | Used by |
| --- | --- | --- |
| `Kit.button3d` | A raised button whose face sinks into its lip when pressed | Guide buttons, the unlock card |
| `Kit.card` | A panel with a thick outline and a drop shadow | Venue and zone cards, the tracker, the unlock card |
| `Kit.badge` | A square, glossy badge holding an icon | Venue and zone icons |
| `Kit.pill` | A small rounded label for a stat or price | Multipliers, status, the training caption |
| `Kit.progress` | A chunky progress bar with a label | Venue requirements |
| `Kit.ribbon` | A header ribbon across the top of a card | "You're on the list!" |

Older building blocks in the same file: `Kit.button` (flat), `frame`, `text`, `stroke`, `textStroke`, `gradient`, `corner`, `list`, `padding`, `tween`, `pop`.

## Two generations of UI

> [!warning] Inconsistent on purpose, for now
> The newer screens (VENUES panel, venue tracker, unlock card, training strip) use the design foundations. The older ones (upgrade, ball and move lists, LOCK IN, rewards, the menu buttons, the HUSS and SHOW OFF buttons) use the flat `Kit.button` and plain frames. Andrew asked for the full redesign to be its own pass rather than done piecemeal.

## The target style

> [!todo] Planned
> A dedicated UI overhaul following the references Andrew supplied. Observations from them are in [[UI References]].

The short version of what those references have that we lack: **illustrated icons** in place of emoji, **patterned and gradient backgrounds** on cards, **bolder outlined type**, a clear **currency and price treatment**, and a **shop that looks like a shop**.

> [!question] Open questions
> - Do we stay code-only, or bring in image assets for icons and backgrounds? Illustrated icons cannot be drawn with frames. Images would be original art, made and logged through the [[Blender Asset Pipeline]] or a 2D equivalent.
> - Which font family, if the current four change?
> - Does the HUD keep its layout and get re-skinned, or is the layout redesigned too?

## Rules for new UI until the overhaul

- Build from the design foundations, not from bare frames.
- Keep it usable with a thumb at the smallest scale; check with the touch layout.
- Text placed over the bright skyline needs a backing. This was learned the hard way with the training caption.
- Check against Roblox's own interface (player list, chat, mobile controls), which our captures cannot show. See [[Visual Verification]].

## Related

- [[HUD and Panels]]
- [[UI References]]
- [[Polish Backlog]]
