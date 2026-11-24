---
area: ui-vfx-sfx
status: mixed
updated: 2026-11-23
sources:
  - StarterPlayerScripts/Client/Audio.luau
  - StarterPlayerScripts/Client/Moves.luau
  - StarterPlayerScripts/Client/ShowOffController.luau
  - ReplicatedStorage/Shared/WorldSpec.luau
---
# SFX and Music

Part of priority 4 in [[Development Priorities]].

## Where the audio comes from

> [!success] Implemented
> Every sound and track is a **Roblox-hosted asset from Roblox's licensed libraries** (Pro Sound Effects, APM Music, DistroKid, Roblox's own), found by searching the audio library and filtered to those official accounts. **Nothing is taken from the original meme video.** Each id is listed with its title and source in [StarterPlayerScripts/Client/Audio.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Audio.luau).

There are no audio files in the repository.

> [!warning] Unverified
> Tracks and effects were chosen from their titles and library descriptions. Nobody has yet judged them by ear in the game, and a spare club track is listed in the file in case the first choice does not fit. See [[Verification Status]].

## Sound effects by job

| Job | Sounds (names in `Audio.luau`) |
| --- | --- |
| HUSSing | `huss`, `hussBig` for the third one, `bounce` when the ball hits the floor |
| Show-off start | `whistle`, `rise` (pitched so it peaks at the impact) |
| Impact | `punch` for the early moves or `impact` for the later ones, `boom` for the biggest, `co2` at the club |
| Crowd | `scratch` and `gasp` when people are inspired, `cheer` or `roar` near the end |
| Progress and events | `ding` (also the inspired counter, rising in pitch), `chime`, `shimmer`, `stinger`, `fanfare`, `boom` for a venue lock-in and for LOCK IN |
| Interface | `click`, `open`, `buy` |
| Ambient | `shutter` for the paparazzi |
| The Windmill Dunk's own (clip events) | `bounce` on the pound dribble and, pitched up, when the ball lands in the hand; `punch`, low, on the hop's landing and on the final step; `whoosh` at take-off and, pitched up, as the arm comes over; `sub` on the impact |
| Defined but not played anywhere | `buzzer`, `zap` |

Volumes fall off with distance for other players' actions. Pitch is varied slightly on repeated sounds.

A clip's sounds are fired by the same timeline markers as its effects ([[Animation Clip Pipeline]]), so a sound sits on the frame of the contact it belongs to. The shared whistle, rising tone and impact sound still play around them, timed from the clip's own impact.

> [!warning] Unverified
> The Windmill Dunk's sounds were placed by frame and chosen by name, like every other sound in the game. Nobody has heard the sequence.

## Music tells the story

> [!success] Implemented

- **On the court:** a lonely lo-fi loop.
- **From each venue:** its own track, playing in 3D from the DJ booth. From outside you hear only muffled bass; it opens up as you walk in. At the club the wall does the muffling.
- The lonely loop fades in wherever no party reaches, and fades out as you approach one.
- **A show-off that inspires people** cuts the venue's music for a beat: the record scratch.
- **A whole-venue lock-in** swaps that venue's track for the lock-in track until the event ends.

Each venue's tempo (`bpm` in `Config.Venues`) drives its crowd and lights, so what you see is in time with what you hear.

## Limitations

> [!success] Observed

- Library sounds, chosen by description. Nothing was designed for this game.
- The HUSS itself, the game's signature sound, is a stock breath effect.
- No voice of any kind, for the player or the crowd beyond a gasp and a cheer.
- One sound per job with pitch variation; no layering or round-robin sets.
- No mixing pass: levels were set one sound at a time.

## What it should become

> [!todo] Planned
> Part of the dedicated SFX work. Nothing is designed.

> [!tip] Ideas to evaluate (not agreed)
> - An **original HUSS sound**, recorded or commissioned, with variations and a distinct third beat. It is the one sound the game is named after.
> - A crowd that can be heard converting: the party noise thinning as HUSSing takes over.
> - Stingers that are ours for the big moments (venue unlocked, whole venue locked in, LOCK IN).

> [!question] Open questions
> - Do we record our own HUSS, commission one, or keep searching the licensed libraries? Original audio would be the first audio file in the repository and needs a line in `assets/SOURCES.md`.
> - Is any of the current music final?

## The rule that does not change

*"Use original or appropriately licensed assets and audio. Do not assume a viral meme's original sound recording is free to use commercially."* Every sound must have a known source and licence before it ships. See [[Visual References]] for the same rule applied to images.

## Related

- [[Show-Off Cinematics]] for when each sound plays during a show-off
- [[VFX]] and [[Camera Feedback]]
