---
area: ui-vfx-sfx
status: mixed
updated: 2026-11-24
sources:
  - StarterPlayerScripts/Client/Audio.luau
  - StarterPlayerScripts/Client/SoundBank.luau
  - StarterPlayerScripts/Client/HussFeel.luau
  - StarterPlayerScripts/Client/ShowFeel.luau
  - StarterPlayerScripts/Client/DevTools.luau
---
# Sound System

How the game's sound is put together since the VFX and SFX overhaul of 2026-11-24: the palette, the mixer, the voice, and the two modules that give the HUSS and the crowd their sound and look. What each sound is *for* is in [[SFX and Music]]; the effects in [[VFX]].

> [!success] Implemented on the `vfx-sfx` branch, 2026-11-24
> Runs in Studio without script errors, and every piece below was triggered and traced there ([[Playtest Log]]).

> [!warning] Unverified
> **Nobody has heard any of it.** Studio recordings carry no sound on this PC, and the assistant cannot listen. Levels, the voice and the chant are set by reading waveforms and by reasoning, not by ear. The sound lab (below) exists so Andrew can judge it live. See [[Verification Status]].

## The parts

| Part | File | What it does |
| --- | --- | --- |
| The palette | [SoundBank.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/SoundBank.luau) | Every designed sound as data: cues and voices. Nothing plays from here. |
| The mixer | [Audio.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Audio.luau) | Plays cues and voices, the three buses, the music's dips and tape stop, the settings. The older named sounds (`Audio.play`) are still here and still used. |
| The HUSS | [HussFeel.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/HussFeel.luau) | What one HUSS sounds and looks like, and how that builds with momentum. |
| Show-offs and crowds | [ShowFeel.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/ShowFeel.luau) | The music stepping back for a move, the conversion wave, the whole-crowd moment, the chant. |
| Each move's own sounds | [Moves.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Moves.luau) | A move's signature: see [[SFX and Music]]. |
| The sound lab | [DevTools.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/DevTools.luau) | Studio only: every sound and treatment on buttons, and the `fx` commands. |

## Cues: a sound that never repeats exactly

A **cue** is one sound event made of several **variants**. Each variant is a slice of a library recording: where its hit starts (measured from the waveform when the cue was made), how much of it to keep, and a gain that evens the takes out. Variants play round-robin and never the same one twice running, with a little drift in pitch and level. The ball on the floor, for example, is a dozen slices of different dribble recordings, cut on the hit.

Each cue has a **gap**: the least time between two plays. A burst of triggers becomes one sound, not a wall of them. Cues are loaded before they are needed.

To add or change a sound, edit its cue in `SoundBank.luau`. Nothing else needs to know.

## Buses and volume

Three buses, one volume control each in SETTINGS ([[HUD and Panels]]):

- **Music**: the venues' tracks and the lonely court.
- **Effects**: the player's own sounds, the moves and the interface.
- **Crowd**: the crowd's chant, feet, hands and reactions. Its voices go through a small room reverb.

Volumes are saved with the player in tenths. The older on/off switches for music and effects still count: an "off" bus shows as OFF, and turning it up turns it back on.

## Voices: the word "HUSS"

The player's HUSS and the crowd's chant can be **said**. A voice is a set of **takes**. A take is either Roblox's text-to-speech (words and a voice) or a **recording** (an asset id). Today every take is text-to-speech, as a placeholder: Andrew asked to experiment with an original vocal HUSS without waiting for a recording.

**Replacing the voice with a recording** is a data change: give the take an `id` instead of words in `SoundBank.luau`. When a take loads, the mixer measures it from its waveform: where the word starts, and its **beat**, how long after that it gets loud (the vowel, where a listener hears a word land). A recording is measured the same way, so it lines up with the ball without anyone timing it by hand.

**Timing.** A HUSS is asked to *land* at a moment (`Audio.voice(..., { at = ... })`): the mixer starts each take early by its own beat. For the player's HUSS that moment is the ball meeting the floor, which [[HUSS Animation]]'s timing puts a fixed share of the way into the push. Measured in Studio: the word's start and the ball's bounce fall within one frame of each other.

Voices play through Roblox's newer audio graph (text-to-speech only plays there): each take, then its bus's fader, then the speakers. Text-to-speech is made when the game starts, one take at a time (the service refuses many at once); until the takes are ready, or if they fail, the breath plays instead and the game says nothing.

> [!question] Open questions
> - The voice. Roblox's text-to-speech is an engine feature for use in experiences; whether one of its voices is acceptable as the game's signature sound for release, or only as a placeholder until an original recording, is Andrew's call. The lab cycles through all of them.
> - The same text-to-speech can come out a little differently from one session to the next (seen: the vowel 50 ms into the word in one session, 12 ms in another). The timing follows each take's own measurement; whether the character of the voice changes enough to matter has not been heard.

## The HUSS (HussFeel)

> [!success] Implemented on the `vfx-sfx` branch, 2026-11-24

One HUSS, in time: the tap starts the push and the floating word; the breath goes out (or, voiced, the word "HUSS", timed to land with the ball); the ball meets the floor (a dribble cue, a ring and a puff of dust where it hit). The **third beat** adds the hard bounce, the body's weight, a gold ring and, as momentum builds, sparks.

**Momentum** (`drive`, 0 to 1) is how into it the player is: in an unlocked training zone it follows the zone's lock-in meter; elsewhere a steady streak builds it a little, never past the middle. It rises and falls smoothly and resets when the streak does. The feel grows with it in three steps and then holds (Andrew's choice: a gradual build that stabilizes):

| Stage | What is added |
| --- | --- |
| Grounded | Ball and breath; the word on the third beat only |
| Charging | A glow builds around the player; the first beat is said too; the third throws sparks |
| Locked in | The word on every beat; a kick under the third; a star where it lands; the glow turns orange |

**Held or tapped fast** the word is said on the third beat only, whatever the momentum: the first and third together came to four words a second at the hold rate, a stammer. There the build is carried by the kick, the light and the sparks. Every layer belongs to a beat: momentum never adds sounds faster than the taps.

Other players' balls are heard, softer with distance; their HUSSes add nothing to look at. A show-off that ends in HUSSes says them aloud. When the tank fills, a gold ring at the player's feet and a flare of the glow go with the HUD's own cue ([[Reward Feedback]]).

All of it is pooled: a handful of emitters that move to where the ball lands, and one light. `fx perf` measured about 1 to 2 ms of script time per second of play, holding HUSS at full momentum.

## Show-offs and the crowd (ShowFeel)

> [!success] Implemented on the `vfx-sfx` branch, 2026-11-24

- **The move gets the room:** the venue's music steps back from the show-off's start until its impact (further for the performer than for anyone watching). Music dips from different sources combine: the deepest one going wins, so a chanting crowd cannot undo a show-off's dip.
- **The wave:** each guest the move converts throws a few sparks where they stand. The performer hears a run of rising ticks that keeps pace with the INSPIRED counter, never closer together than a sixteenth note, instead of one ding per guest.
- **The whole crowd:** as the last guest turns, the venue's music winds down like a stopped tape with a power-down under it, and the crowd's chant carries the room until the lock-in track comes in (the whole-venue lock-in, [[Core Loop]]). If the lock-in never comes, the venue's own track comes back.

**The chant** is one event per beat of the venue's tempo, however many are chanting, from the nearest chanting crowd only. It fills in as the crowd converts: feet first; hands from about a quarter of the crowd; a voiced "HUSS!" on the third beat, more voices (up to five) the more of them there are; a kick under the third from well over half. A locked-in venue chants every beat. With no voice (it failed to load, or the lab's "Drums only") it is the same rhythm on feet, hands and the kick: the **instrumental fallback**. While a crowd chants near you, its venue's music steps back a little. The converted guests now pump roughly together (`Crowd.HUSS_LOOSENESS`) so the chant looks like one; a locked-in venue is exact, as before ([[Crowd System]]).

## The classic switch

`Audio.classic` gives back the sounds the game had before this pass: the exhale HUSS, the old ball bounce and third-beat ring, the old chant, a ding for every converted guest, the moves' old sounds. It is on until HussFeel starts, so if the new modules ever fail to load the game still sounds as it did. The lab's COMPARE row flips it.

## Settings and comfort

**Reduce Effects** (saved with the player, SETTINGS) cuts camera shake, jolts, punches and screen flashes to the same comfort level Roblox's own Reduce Motion uses, and makes every particle burst smaller (`VFX.density`). Roblox's Reduce Motion is still followed on its own. See [[VFX]].

## The sound lab

> [!success] Implemented on the `vfx-sfx` branch, 2026-11-24

**F7** in a Studio playtest shows a panel on the right of the screen (or `client fx panel`). Studio only, like all the dev tools. Its rows:

- **THE HUSS:** three HUSSes, a 6-second hold, a 12-second hold that builds from grounded to locked in, stop. These are *rehearsed* HUSSes (`HussController.rehearse`): the real rhythm, body and sound, but they earn nothing, so the tank never stops them.
- **MOMENTUM:** auto, or pinned at grounded, charging or locked in.
- **THE WORD "HUSS":** builds (the game's rule), no voice, third beat only, every beat.
- **WHOSE VOICE:** cycles through Roblox's text-to-speech voices; says one; plays the breath.
- **COMPARE:** the new sound or the one before; effects off; Reduce Effects.
- **THE CROWD:** go to the party; a few, half or all of its guests chanting; calm; a real venue lock-in; voiced or drums only.
- **SHOW OFF:** any of the eight moves as a real show-off on the stage you are on; **WHO PERFORMS** sets a new, mid or maxed player (it resets the profile), which decides how much of the crowd turns.
- **PAYOUT:** an ordinary payout, a record, a first show-off.

Its bottom line shows the mode, the momentum, the last few sounds played and what the chant's last beat was made of.

The same from the dev link: `client fx` with `mode`, `voice`, `actor`, `drive`, `huss`, `sustain`, `build`, `sync`, `cue`, `say`, `crowd`, `chant`, `reduce`, `quiet`, `panel` and `perf`. `fx huss` and `fx sustain` print a timeline of every tap, bounce, cue and voice; `fx sync` measures when the ball and the voice are actually heard against the bounce, from the voice bus's meter and the ball's loudness.

## Where the sounds come from

> [!success] Implemented
> Every cue is a slice of a recording in Roblox's licensed libraries, found with the audio search and kept to the official accounts. **Nothing is taken from the original meme.** Each id is in `SoundBank.luau` with its title.

| Cue | Recordings | Library |
| --- | --- | --- |
| `ball` | "Basketball Dribble" (many takes, cut on the hit) | Pro Sound Effects |
| `ballBig` | "Basketball 3" | Pro Sound Effects |
| `body` | "Body Hits Thuds" | Pro Sound Effects |
| `breath`, `breathBig` | "Magic Poofs" exhales (the classic HUSS's own) | Pro Sound Effects |
| `kick`, `crowdKick` | "PERCUSSIVE NOISE" kicks | APM Music |
| `stomp` | "Foot Stomp" | Pro Sound Effects |
| `clap` | "Group Clapping Rhythmic Constant Hits" | Pro Sound Effects |
| `notice`, `erupt` | "Crowd Reaction", "Wrestling Crowd" | Pro Sound Effects |
| `whoosh`, `spinWhoosh`, `fireWhoosh` | whooshes, spins, fire whooshes | Pro Sound Effects |
| `squeak` | sneaker squeaks | Pro Sound Effects |
| `powerDown` | "Power Down" | Pro Sound Effects |
| `drumRoll` | "Snare Drum Roll" | APM Music |
| `stab` | "Orchestra Hit D (No Choir)" | APM Music |
| voices `huss`, `hussBig`, `chant` | Roblox text-to-speech, five voices for the crowd | Roblox (engine feature) |

## Limitations

> [!success] Observed

- Not heard by anyone (above). Studio cannot record sound on this PC, so the review clips are silent.
- Library recordings, sliced and layered: designed from parts, not recorded for the game.
- The voice is a computer voice until a recording replaces it.
- No reactive music: the music steps back, stops and swaps, but does not follow the HUSSing. Andrew put that later.
- Mobile not tested: cost was measured in Studio on a desktop.

## Related

- [[SFX and Music]], [[VFX]], [[Reward Feedback]]
- [[Crowd System]], [[HUSS Animation]]
- [[Decision Log]] for why it is built this way
