---
area: ui-vfx-sfx
status: mixed
updated: 2026-11-30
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
| **Jolt** | One knock in a chosen direction (and a little roll) that swings back and settles | The Windmill Dunk: take-off, the impact, the final step. Added on the `visual-overhaul` branch |
| **Field-of-view punch** | A kick added to the field of view that decays by itself | Impacts for the performer; a small one on the third HUSS |
| **Screen flash** | A brightness and tint pulse | Impacts, rank-ups, venue events, LOCK IN |
| **Edge glow** | An orange vignette at the screen edges | While the lock-in meter is more than about half full |
| **Colour grade** | The picture's contrast, saturation and brightness eased to a value and released | The hang and the hit of the Windmill Dunk. Added on the `visual-overhaul` branch |
| **Cinematic camera** | A scripted three-shot path, or the camera a clip brings with it, with its own field of view per shot | The performer's show-off. See [[Show-Off Cinematics]] |
| **Depth haze** | A light depth-of-field effect | Always |

Shake, the jolt and the field-of-view punch live in [StarterPlayerScripts/Client/VFX.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/VFX.luau), applied after the camera has been placed each frame. Outside a show-off the camera is Roblox's default follow camera, untouched.

A knock is felt fully by the performer, at half strength by someone standing close, and not at all from across the venue.

## Comfort

> [!success] Implemented on the `visual-overhaul` branch, 2026-11-23 (merged into `main` on 2026-11-29)
> Roblox has a **Reduce Motion** setting of its own in the player's menu. For anyone who has it on, shake, jolt, the field-of-view punch and the screen flash are cut to a fraction (`VFX.REDUCED_MOTION`). The moves, the camera's cuts and the effects in the world are unchanged. The `calm` dev command forces it on or off for testing.

> [!warning] Unverified
> The reduced values were run with the dev command and nothing broke. Nobody has judged whether they are comfortable, and the real setting has not been toggled in a published game.

## Limitations

> [!success] Observed

- Shake is noise. It has no direction: an impact on the left shakes the same as one on the right. Only the Windmill Dunk uses the directional jolt instead.
- No slow motion or time effects anywhere. The Windmill Dunk holds one frame on its impact, in the animation itself.
- No camera response to HUSSing beyond the small punch on the third beat.
- No camera work for spectators.
- Nothing changes with the device: a phone gets the same shake as a desktop.

## What it should become

> [!todo] Planned
> Camera feedback is named in priority 4. Nothing is designed.

> [!tip] Ideas to evaluate (not agreed)
> - A brief slow-down around the impact of a show-off.
> - A gentle push-in while the lock-in meter fills.
> - A switch of our own for reduced motion, in our settings, for players who do not know about Roblox's.

> [!question] Open question
> How much camera motion is comfortable on a phone held in the hand? Needs testing on a real device.

## Related

- [[Show-Off Cinematics]]
- [[VFX]]
- [[Polish Backlog]]
