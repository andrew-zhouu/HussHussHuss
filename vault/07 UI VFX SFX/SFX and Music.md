---
area: ui-vfx-sfx
status: mixed
updated: 2026-11-30
sources:
  - StarterPlayerScripts/Client/Audio.luau
  - StarterPlayerScripts/Client/SoundBank.luau
  - StarterPlayerScripts/Client/MusicBank.luau
  - StarterPlayerScripts/Client/VenueMusic.luau
  - StarterPlayerScripts/Client/HussFeel.luau
  - StarterPlayerScripts/Client/ShowFeel.luau
  - StarterPlayerScripts/Client/Moves.luau
  - StarterPlayerScripts/Client/ShowOffController.luau
  - ReplicatedStorage/Shared/WorldSpec.luau
---
# SFX and Music

Part of priority 4 in [[Development Priorities]].

## Where the audio comes from

> [!success] Implemented
> Every sound effect and track is a **Roblox-hosted asset from Roblox's licensed libraries** (Pro Sound Effects, APM Music, DistroKid, Roblox's own), found by searching the audio library and filtered to those official accounts. Each id is listed with its title and source in [StarterPlayerScripts/Client/Audio.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Audio.luau) and `SoundBank.luau`.

> [!warning] The exception: the HUSS's voice, temporarily
> Since 2026-11-24 the voice is a take Andrew chose from the vocals-only track of a video, and the crowd's voices are made from it. Its source and licence are not established: development and testing only, uploaded privately, **to be replaced before release** ([[Sound System]], [[Known Issues]]).

There are no audio files in Git: the take and the crowd file stay in `assets/audio/_local/`.

Since the overhaul of 2026-11-24 (on the `vfx-sfx` branch) most sounds are **cues**: several slices of library recordings that never repeat exactly, on three buses with their own volume. How that works, the voice and the sound lab are in [[Sound System]].

> [!warning] Unverified
> Tracks and effects were chosen from their titles and library descriptions. Nobody has yet judged them by ear in the game, and a spare club track is listed in the file in case the first choice does not fit. See [[Verification Status]].

## Sound effects by job

> [!success] Implemented on the `vfx-sfx` branch, 2026-11-24 (merged into `main` on 2026-11-29)
> Triggered and traced in Studio; **not heard by anyone yet**. Cue names are in `SoundBank.luau`.

| Job | Sounds |
| --- | --- |
| The HUSS | A word of the recorded take on each voiced ball contact (the big one on the third beat), or the breath out. Held, a whole HUSS HUSS HUSS! with rests that shorten as momentum builds ([[Sound System]]) |
| The ball | `ball` on every bounce; `ballBig` and `body` under the third beat; a `kick` under it once locked in. Other players' balls, softer with distance |
| A full tank | The HUD's cue ([[Reward Feedback]]) |
| Show-off start | `whistle` and `rise` as before; the venue's music steps back until the impact |
| The move | Its signature (below) |
| Impact | As before: `punch` or `impact`, `boom` for the biggest, `co2` at the club, `scratch` and the gasp when people turn |
| The wave | Rising ticks for the performer, never one per guest |
| A whole crowd | The music stops like a tape, `powerDown`; the chant carries the room until the lock-in track |
| The chant | `stomp`, `clap`, `crowdKick` and HUSS HUSS HUSS! in up to eight voices made from the take, each standing at a guest, on the venue's beat ([[Sound System]]) |
| The payout | As before, and a soft `kick` as the amount lands in the counter |
| A milestone card | As before (`fanfare`, `shimmer`), and the crowd going up with it (`erupt`) |

**Each move's signature**, in three families (a framework, not a ranking: the moves differ in character, not only in size):

| Family | Moves | Sounds |
| --- | --- | --- |
| Street | Basic Crossover, Spin Cycle, Ankle Breaker | The court: sneaker `squeak`s, the ball snapping through (`whoosh`), the Spin Cycle's turn of air (`spinWhoosh`), the Ankle Breaker's long skid and a landing with weight (`body`) |
| Power | Windmill Dunk, Tornado, Meteor Dunk | Air and force: a squeak and a whoosh at the Windmill's take-off, a spin as the arm comes over (its impact keeps `sub`); the Tornado's long wind; the Meteor's fire (`fireWhoosh`) as the ball catches alight |
| Sky | Galaxy, Ascension | The planets come out on a `shimmer`, the stars `chime`, the hit lands on an orchestra (`stab`); Ascension climbs on a `drumRoll` |

## The classic sounds

> [!success] Implemented
> The sounds from before the overhaul, still in `Audio.luau`, still used for everything above marked "as before", and one switch away for the rest (`Audio.classic`, [[Sound System]]).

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

## Music and places

> [!success] Implemented on the `venue-audio` branch, 2026-11-25 (merged into `main` on 2026-11-29)
> The venues' music, their DJs and what each place sounds like are now in [[Venue Audio]]: new tracks for both venues (candidates in the sound lab), the club heard through its walls and doors, DJ breakdowns that hand the room to the chant, and ambience for the court, the alley, the party and the club.

### The previous soundscape

> [!success] Implemented, kept as the A/B fallback
> In `Audio.luau`, one switch away (`VenueMusic.setMode("previous")`, the sound lab's VENUE AUDIO page), and what plays for a venue whose new track does not load.

- **On the court:** a lonely lo-fi loop.
- **From each venue:** its own track, playing in 3D from the DJ booth. From outside you hear only muffled bass; it opens up as you walk in. At the club the wall does the muffling.
- The lonely loop fades in wherever no party reaches, and fades out as you approach one.
- **A show-off that inspires people** cuts the venue's music for a beat: the record scratch.
- **A whole-venue lock-in** swaps that venue's track for the lock-in track until the event ends.

There, each venue's tempo (`bpm` in `Config.Venues`) drives its crowd and lights. In this pass the dancers and the lights follow the music's own beat, and the converted HUSS on the venue's tempo ([[Venue Audio]]).

## Limitations

> [!success] Observed

- **The assistant cannot hear the sound.** Levels were set from waveforms, loudness readings and reasoning. Studio cannot record sound on this PC, so the review clips are silent; Andrew judges it live in the sound lab.
- Library sounds, chosen by description and cut into variants. Nothing was recorded for this game.
- The HUSS's voice is a temporary reference take of unknown licence (above), until a recording we have the rights to replaces it (a data change, [[Sound System]]). Text-to-speech, the voice before it, is in the sound lab for comparison only.
- The classic sounds that remain (impacts, interface, announcements) are still one sound per job with pitch variation.
- No mixing pass by ear.
- The music reacts to show-offs and lock-ins ([[Venue Audio]]), not to ordinary HUSSing: Andrew put that later.

## What it should become

> [!todo] Planned
> Andrew's judgement by ear in the sound lab; before release, a recording we have the rights to in place of the temporary take.

> [!tip] Ideas to evaluate (not agreed)
> - Stingers that are ours for the big moments (venue unlocked, whole venue locked in, LOCK IN).
> - Music that follows the HUSSing (Andrew: later).

> [!question] Open questions
> - Who records the final HUSS: Andrew, a voice actor, or a commission? Whoever it is, the slot is ready: the tool measures any take of three HUSSes, and only its ids and a line in `assets/SOURCES.md` change.
> - Which of the venue track candidates is final ([[Venue Audio]])?

## The rule that does not change

*"Use original or appropriately licensed assets and audio. Do not assume a viral meme's original sound recording is free to use commercially."* Every sound must have a known source and licence before it ships. See [[Visual References]] for the same rule applied to images.

## Related

- [[Sound System]] for how the sound is built, the voice and the sound lab
- [[Venue Audio]] for the venues' music, their DJs and the places' ambience
- [[Show-Off Cinematics]] for when each sound plays during a show-off
- [[VFX]] and [[Camera Feedback]]
