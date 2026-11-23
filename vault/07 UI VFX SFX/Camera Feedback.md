---
area: ui-vfx-sfx
status: mixed
updated: 2026-11-23
sources:
  - StarterPlayerScripts/Client/VFX.luau
  - StarterPlayerScripts/Client/ShowOffController.luau
  - StarterPlayerScripts/Client/UI/Hud.luau
---
# Camera Feedback

How the camera and the screen respond to what the player does. Part of priority 4 in [[Development Priorities]].

## What exists

> [!success] Implemented

| Feedback | How it works | Fires on |
| --- | --- | --- |
| **Shake** | A decaying random offset and roll applied to the camera each frame | Move cues and impacts, stronger for bigger moves and weaker with distance for spectators |
| **Field-of-view punch** | A kick added to the field of view that decays by itself | Impacts for the performer; a small one on the third HUSS |
| **Screen flash** | A brightness and tint pulse | Impacts, rank-ups, venue events, LOCK IN |
| **Edge glow** | An orange vignette at the screen edges | While the lock-in meter is more than about half full |
| **Cinematic camera** | A scripted three-shot path with its own field of view per shot | The performer's show-off. See [[Show-Off Cinematics]] |
| **Depth haze** | A light depth-of-field effect | Always |

Shake and the field-of-view punch live in [StarterPlayerScripts/Client/VFX.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/VFX.luau), applied after the camera has been placed each frame. Outside a show-off the camera is Roblox's default follow camera, untouched.

## Limitations

> [!success] Observed

- Shake is noise. It has no direction: an impact on the left shakes the same as one on the right.
- No slow motion, hit-stop or time effects anywhere.
- No camera response to HUSSing beyond the small punch on the third beat.
- No camera work for spectators.
- Nothing changes with the device: a phone gets the same shake as a desktop.

## What it should become

> [!todo] Planned
> Camera feedback is named in priority 4. Nothing is designed.

> [!tip] Ideas to evaluate (not agreed)
> - Hit-stop or a brief slow-down on the impact of a show-off.
> - Directional kick away from an impact.
> - A gentle push-in while the lock-in meter fills.
> - A setting to reduce shake and flashes, for comfort and accessibility.

> [!question] Open question
> How much camera motion is comfortable on a phone held in the hand? Needs testing on a real device.

## Related

- [[Show-Off Cinematics]]
- [[VFX]]
- [[Polish Backlog]]
