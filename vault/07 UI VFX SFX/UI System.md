---
area: ui-vfx-sfx
status: implemented
updated: 2026-11-30
sources:
  - StarterPlayerScripts/Client/UI/BallCollection.luau
  - StarterPlayerScripts/Client/UI/Motion.luau
  - StarterPlayerScripts/Client/UI/Kit.luau
  - StarterPlayerScripts/Client/UI/Theme.luau
  - StarterPlayerScripts/Client/UI/Icons.luau
  - StarterPlayerScripts/Client/UI/Screen.luau
  - StarterPlayerScripts/Client/UI/Hud.luau
---
# UI System

How the interface is built and the pieces it is built from. The look and its rules are in [[UI Design System]]; what is on screen is in [[HUD and Panels]]; where it is looked at is the [[UI Lab]].

> [!success] Implemented: on `main` since the merge of 2026-11-29
> The UI overhaul of 2026-11-24 was built on the `ui-overhaul` branch, seen in Studio on emulated desktop, tablet and phone screens, and was waiting for Andrew's review. He approved the look on 2026-11-24 ([[Decision Log]]); it is on `main` since 2026-11-29, merged with `ui-overhaul-2`, which was built on it. See [[Verification Status]].

> [!success] UI Overhaul 2.0 (merged into `main` on 2026-11-29)
> A second redesign (Glaze for gameplay, Foil for collectibles) was approved on 2026-11-25. It was built beside this UI, which stays as the fallback: the **look** chooses between them. See [[UI Overhaul 2]].

> [!success] Implemented on the `ui-overhaul-2` branch, 2026-11-25 (merged into `main` on 2026-11-29): the look switch (Stage 1)
> - **The look** is `Theme.look` (`"classic"` or `"glaze"`, `"glaze"` on that branch). Components read it when they are built; `Theme.setLook` fires `Theme.lookChanged`, and the HUD (`Hud.luau`), the goal card (`VenueUI.luau`) and the window (`Panels.luau`: built again and reopened on the same panel and tab) build what they draw again in the new look. The [[UI Lab]] switches it with `look`.
> - **Motion** for the Glaze look has one module, [UI/Motion.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Motion.luau): press, release, hover, window open and close, and the reduced variant (REDUCE EFFECTS, or Roblox's Reduce Motion).
> - **Panels can be look-aware:** `Panels.registerRewardsTab` takes the looks a tab shows in, and `Panels.registerSettingsSection` adds a card to SETTINGS (the Glaze look's CODES). In the Glaze look the REWARDS panel shows one entry's view (REWARDS, SHOP or SETTINGS, each with its own title and icon); `Panels.request` calls the server and returns its answer without a toast, for a card that answers in place. `Panels.registerWindow(name, controller)` lets a panel open a window of its own in some looks: under Glaze, BALLS opens the Foil collection ([[UI Overhaul 2]], Stage 2), while open, close, the dim, B and the announcement queue stay Panels'.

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
- [[UI Overhaul 2]]: the approved redesign; Stage 1 (the look switch and the Glaze HUD) and Stage 2 (the Foil Basketballs collection) built
- [[UI References]] · [[UI Store Research]]
- [[Polish Backlog]] · [[Visual Verification]]
