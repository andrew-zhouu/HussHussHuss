---
area: ui-vfx-sfx
status: implemented
updated: 2026-11-24
sources:
  - StarterPlayerScripts/Client/UI/Kit.luau
  - StarterPlayerScripts/Client/UI/Theme.luau
  - StarterPlayerScripts/Client/UI/Icons.luau
  - StarterPlayerScripts/Client/UI/Screen.luau
  - StarterPlayerScripts/Client/UI/Hud.luau
---
# UI System

How the interface is built and the pieces it is built from. The look and its rules are in [[UI Design System]]; what is on screen is in [[HUD and Panels]]; where it is looked at is the [[UI Lab]].

> [!warning] Built, not yet accepted
> The UI overhaul of 2026-11-24 is on the `ui-overhaul` branch, seen in Studio on emulated desktop, tablet and phone screens, and waiting for Andrew's review. It is not on `main`. See [[Verification Status]].

> [!todo] Planned: UI Overhaul 2.0
> A second redesign (Glaze for gameplay, Foil for collectibles) was approved on 2026-11-25 and is not built. It will be built beside this UI, which stays as the fallback. See [[UI Overhaul 2]].

## How it is built

> [!success] Implemented

- **Built from code, with two images.** Panels, buttons, meters and type are frames, gradients, strokes and text. The icons and two effect sprites come from one original atlas image; panel backgrounds use one small stripe tile. Both were drawn for the game and uploaded once ([[UI Design System]] has the pipeline).
- **One kit.** Every screen is made from the components in [Kit.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Kit.luau); colours and fonts are in [Theme.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Theme.luau); icon names in `Icons.luau`. The kit's older function names build the new parts, so code written for the old kit draws in the new style.
- **One design space.** The HUD is laid out for 1280 by 720 and scaled as a whole to the screen; phones get it a little larger, and their own arrangement of the menu and buttons (`Hud.luau`).
- **Safe areas.** Controls are placed inside the device's safe area, measured with a probe screen that uses Roblox's `DeviceSafeInsets`; full-screen effects ignore it.
- **Emoji still work.** Older code passes emoji as icons; `Icons.EMOJI` maps each to a drawn icon, so nothing has to be rewritten at once.
- **Layout as data.** Regions, groups, device classes and arrangements are in `Layout.luau`; the two action buttons and their feedback in `Actions.luau`. See [[UI Layout]].
- **Device emulation** (`Screen.luau`) lays the UI out as a named device inside the Studio viewport, for the [[UI Lab]]. In a normal session it does nothing.

## Components

The table and the construction rules are in [[UI Design System]]. Which screens use what is in [[HUD and Panels]].

## The overhaul's open questions, answered

> [!success] Decided 2026-11-24 ([[Decision Log]])
> - **Code only, or images?** Code for everything that can be drawn with frames; one original icon atlas for the rest. No store kits.
> - **Which fonts?** Luckiest Guy, Fredoka One and Gotham (Bold and Black), all built into Roblox. *Corrected 2026-11-25: this said Montserrat; the code uses Gotham ([[Decision Log]]).*
> - **Re-skin or re-layout?** Both: the HUD was laid out again around what a player looks at most.

> [!question] Open questions
> - Are the uploaded images approved for other players? They render in Studio; moderation has not been checked from a second account.
> - Does the safe-area probe give the right insets on a real notched phone?

## Related

- [[UI Design System]] · [[UI Layout]] · [[HUD and Panels]] · [[UI Lab]]
- [[UI Overhaul 2]]: the approved redesign, not yet built
- [[UI References]] · [[UI Store Research]]
- [[Polish Backlog]] · [[Visual Verification]]
