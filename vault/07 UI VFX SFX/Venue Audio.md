---
area: ui-vfx-sfx
status: mixed
updated: 2026-11-30
sources:
  - StarterPlayerScripts/Client/VenueMusic.luau
  - StarterPlayerScripts/Client/MusicBank.luau
  - StarterPlayerScripts/Client/Soundscape.luau
  - StarterPlayerScripts/Client/Audio.luau
  - StarterPlayerScripts/Client/Crowd.luau
  - StarterPlayerScripts/Client/WorldFX.luau
  - StarterPlayerScripts/Client/Notifications.luau
  - StarterPlayerScripts/Client/DevTools.luau
  - ReplicatedStorage/Shared/WorldSpec.luau
---
# Venue Audio

The venues' music and what each place sounds like: the venue audio pass of 2026-11-25, on the `venue-audio` branch. Part of priority 4 in [[Development Priorities]]. The sounds of the HUSS, the chant and the crowd's reactions are in [[Sound System]]; this pass leaves them as they were.

## What Andrew asked for

Each location identifiable by audio alone, with spatial transitions between them (the club's bass muffled from the alley, opening up as you walk in). The party: a casual house party, looser than the club. OVERTIME: *"mainstream dance-pop with a strong house/club influence"*, not cinematic EDM, phonk or nonstop festival drops; phonk stays for LOCK IN (`AURA = ∞`). Only music we may use; quality over quantity, one strong default per venue until he approves a rotation; he picks by ear in the sound lab. *"Do not significantly slow down HUSSING just to match the background track"*: the HUSS, its voice and the chant keep their cadence; dancers, lights and the DJ may follow the music. The DJ at OVERTIME reacts visibly, in proportion. When a crowd converts, *"the HUSS chant should become the central musical and comedic event."* The full brief and his answers: [[Decision Log]], 2026-11-25.

## The music engine

> [!success] Implemented on the `venue-audio` branch, 2026-11-25 (merged into `main` on 2026-11-29)
> Measured in Studio (see [[Playtest Log]]). **Nobody has listened to it yet**: the assistant cannot hear, and Studio cannot record sound on this PC.

[VenueMusic.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/VenueMusic.luau) plays each venue's track through Roblox's audio graph (`AudioPlayer` and effects), in place of the venue music in `Audio.luau`:

- **Two decks and a lock-in deck per venue.** A change of track loads on the other deck and crossfades. `AURA = ∞` waits, loaded, on its own deck.
- **Every client hears the same bar.** A track's position is the server's clock round its loop, so players in one venue hear the same drop and the same breakdown. A deck that slips is put right; the drift is averaged first, because a player reports its position a steady few tens of milliseconds late and each correction is an audible skip (the lab shows the drift and the count of `resyncs`).
- **Loops are whole bars.** Each track loops between two bar lines measured from its waveform, leaving out its intro and outro, so the music never stops.
- **The DJ's chain:** an echo, a high-pass and a low-pass the DJ moves, then a cut in the voices' range while the crowd chants (`Audio.carve`, as before), then the level: the Music volume, the show-off dips, the impact's duck and the duck under each chant word ([[Sound System]]). Nodes not in use are bypassed.
- **Two ways out, crossfaded by where you are** (smoothed, so a camera on a threshold glides instead of flickering):
  - **in the room:** plain stereo, the track as it was made, with more low end on the dance floor;
  - **outside:** a 3D sound from where the venue is, through a low-pass. At the club it comes from the nearest wall, through which only the bass passes, or from the entrance or the stage door when one is near, which let more through. From the party it comes from the DJ, the highs fading gently with distance across the night.
- **Tempo:** at OVERTIME a track within a few percent of the chant's tempo plays at the chant's tempo, its beat where the chant's words land (`tempoLock`), so the chant becomes part of the track. The chant's tempo never changes. Further away (the party's 140 against its tracks), the music runs at its own tempo.
- **Dancers and lights follow the music's beat** (`Crowd.danceBeatOf`, `WorldFX.beatOf`, the LED wall). Converted guests HUSS on the venue's own beat. Through a breakdown the lights stop pulsing with the kick that has dropped out (`WorldFX.pulseOf`).
- **Out of earshot, a venue's decks stop**, and restart in time when you come back. Inside one venue, the other's are out of earshot.
- **The previous soundscape stays one switch away** (`VenueMusic.setMode("previous")`, the lab's SOUNDSCAPE row): Audio's own venue music and the lonely court loop, exactly as before. It also takes over by itself for a venue whose track does not load.

## The tracks

> [!success] Implemented: candidates, one default each
> Data in [MusicBank.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/MusicBank.luau), with each track's tempo, beat, loop, drops and loudness, all measured, none judged by ear. Provenance: `assets/SOURCES.md`.

| Venue | Track | Artist, library | Asset id | Style | Why it is on the list |
| --- | --- | --- | --- | --- | --- |
| OVERTIME (default) | I Can't | Tony Romera, Monstercat | 5410082805 | House, vocal hook | A commercial house release with two drops and a breakdown between: a club arc with room for the chant. Its vocal is a hook; whether it sings too much over the chant is for Andrew's ear |
| OVERTIME | You Got It | Keith Goodey, APM Music | 1842830516 | Driving house | Keeps its groove from the first bar, one breakdown, the longest high-energy stretch |
| OVERTIME | Crab Rave | Noisestorm, Monstercat | 5410086218 | Instrumental house | The catchiest instrumental house track found; famous as a meme of its own |
| OVERTIME (old) | Edm Party Time | Sonoton Vanguard, APM Music | 1847692770 | EDM | The track before this pass, for comparison |
| The party (default) | Pool Party (a) | Juice on Demand, APM Music | 1840134072 | Disco-house groove | "Sun-kissed groove with a pulsing disco feel": easy-going, lighter bass, no big drops, and the mansion has a pool |
| The party | Playful Electro Funk | AXS, APM Music | 1836160504 | Electro funk | The loosest and slowest: funk, clearly apart from the club |
| The party | Frat Party Frontin (c) | Jump, APM Music | 1838028790 | Party pop | "College dance party fun pop vibes" |
| The party | Disco Sapiens | Eddy David Abidi, APM Music | 1835725225 | Disco funk | A playful disco groove |
| The party (old) | Party Hype A | Sonoton Vanguard, APM Music | 1847444965 | Four-on-the-floor pop | The track before this pass |
| LOCK IN | AURA = ∞ | AURA x PHONK, DistroKid | 95131770144654 | Phonk | Kept for every venue (Andrew) |

Searched and left out: Monstercat's "Clarity" (Bad Computer), whose beat the analysis could not place reliably, so its loop could jump; tracks credited "feat." a singer; covers of famous songs; hip-hop from APM with rap or crowd shouts on it. The library had enough real club music for OVERTIME, so nothing was synthesized.

## What the DJs do

> [!success] Implemented on the `venue-audio` branch, 2026-11-25 (merged into `main` on 2026-11-29)
> Each sequence below was triggered in Studio and traced setting by setting.

**A show-off at the party:** the music dips for the move (as before) and loses its highs. At the impact the DJ grabs the record as it scratches. If a few or more turned, the music stays down for the crowd's reaction, then the chant. (The "clear" crowd mix of 2026-11-25 had lost this hold: it now comes from here.)

**A show-off at OVERTIME:** during the move the DJ thins the track out, a high-pass rising under it, and raises a hand as the impact nears. At the impact the beat drops out and the chant has the room. The breakdown is one of four, chosen by chance and never the same twice running:

| Breakdown | What happens |
| --- | --- |
| filter | the kick and bass are filtered away |
| cut | a bar of silence (the chant alone), then the thinned beat |
| echo | the last beat echoes away, then the thinned beat |
| lowpass | everything but a muffled thump falls away |

A few bars later (more for a bigger crowd: `MusicBank.breakdownBars`), the DJ builds it back for one bar (a hand up, the filter rising, a riser) and drops the beat back **on the bar**. The floor cheers.

**A whole crowd:** the beat drops out at the impact; as the last guest turns the record stops like a tape (as before) and the chant has the room alone. The lock-in track then drops in on its own drop, with the lock-in's banner or when the show ends, whichever is first. (Before, the lock-in track started the moment the server reported the lock-in, over the impact.)

**Between show-offs:** at each of the track's own drops the DJ throws his hands up and the floor cheers; on its builds he raises a hand. Now and then (by chance, with a long cooldown) the OVERTIME DJ does a filter build into a new phrase. While a crowd chants he pumps a fist with its big HUSS.

**The DJ's gestures** ([Crowd.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Crowd.luau), `Crowd.setDjGesture`): raise, reach for the decks, a cup to his ear, hands up, point at the crowd, a fist. They blend over his usual dancing. DJ LUNGS now wears glowing gloves so his hands read in the club's dark.

> [!warning] Unverified: how the DJ reads from the floor
> From the dance floor the booth hides most of the club's DJ, and his raised hands barely clear his head. The gestures are there; making them read is for the cinematic pass ([[Known Issues]]).

## What each place sounds like

> [!success] Implemented on the `venue-audio` branch, 2026-11-25 (merged into `main` on 2026-11-29)
> [Soundscape.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Soundscape.luau). Triggered and measured in Studio; not heard.

| Place | What you hear besides the music |
| --- | --- |
| The court | Insects in the night, faint. Sneakers squeaking when you cut hard or stop dead on the boards. The ball dry. The party across the street, muffled |
| The alley | An air-conditioning unit humming on the wall; now and then a dumpster lid or the fence. The ball with the walls' slap and a short room (`Audio.ballRoom`, a group of its own, so the HUSS's voice stays dry). The club's bass through the wall, clearer at the stage door |
| The party | Guests talking round the pool and the bar; laughter at a guest and splashes in the pool, now and then |
| OVERTIME | The line outside the door; inside, the floor whooping now and then, and cheering the drops |

A **bed** is a short library recording played as one continuous sound: chunks from random points, each crossfaded into the next, so it never loops audibly. The **one-shots** come by chance through the same dice as the crowd's extras (`Moments.rollWith`), at the lowest priority: they wait while a crowd celebrates and never take a celebration's place.

## In the sound lab

> [!success] Implemented on the `venue-audio` branch, 2026-11-25 (merged into `main` on 2026-11-29)

F7 now has two pages; **VENUE AUDIO** is the second ([[Sound System]] has the first). Opening it loads every candidate track ahead, so switching between them is quick; its status line counts how many are loaded.

- **SOUNDSCAPE (A/B):** this pass or the one before; ambience on or off; the lonely court loop.
- **GO TO** a place, or **WALK** a way in or out at walking pace (into and out of the club, from the alley through the stage door, from the court to the party).
- **OVERTIME TRACK** and **PARTY TRACK:** each candidate as a **preview** (`VenueMusic.auditionTrack`): heard at once wherever you are, its venue as if you stood on its dance floor and the other venue silent. Nothing holds it down: the DJ's moves, a stopped record and the lock-in track are cleared, though a lock-in's lights and crowd stay. The new track replaces the old in a quarter of a second, on the deck not being heard. **END PREVIEW** (or GO TO, WALK, the A/B row) gives the music back to where you stand. The game's own changes of track are not previews.
- **DJ AT OVERTIME:** breakdowns as if a few, half or most turned; stop and resume the record; the lock-in (a real one, or just AURA on and off). **BREAKDOWN** forces one style.
- **DJ AT THE PARTY:** the reaction hold, stop, resume, lock-in.
- **TEMPO AND VARIETY:** tempo lock, rotation, the DJ's own moves, squeaks.
- **VOLUME:** Music, Crowd and Effects as in SETTINGS, and the music's off switch.
- The status lines: what each venue's live deck really plays (asset id, loading or playing, position, the volume it is heard at, PREVIEW, a load failure, two decks only while crossfading), a warning when the Music volume or switch silences everything; each venue's track, tempo, where you are (in the room, the cutoff, outside), its bar, a breakdown, its level; the places; the DJs' last moves; and the chosen tracks' notes.

From the dev link: `client fx venue` and its subcommands `mode`, `track` (the game's own change of track), `audition` (a lab button's preview), `endpreview`, `now` (each venue's live deck), `clicktest <venue> <key,key,...>` (previews in a row, each checked: the asset, playing, the position moving, the volume, how many decks sound, the room's level, the other venue), `break`, `style`, `stop`, `resume`, `lock`, `meter` (each path's level and its low, mid and high bands), `trace` and `breaktrace` (the chain, a row every 0.4 s), `walk`, `tempo`, `ambience`, `court`. `fx mask` and `fx watch` read the new music's meters when it plays a venue.

Fixed on the way: the sound lab's highlights and status lines never refreshed. The loop that updates them started before the panel was on the screen, found no parent and stopped at once.

## Open questions

> [!question] For Andrew
> - Which track at each venue, by ear (the defaults are provisional), and whether to turn on a rotation once he has approved two or three.
> - Is the chant better with the club's beat locked to it, or running free (`tempoLock`)?
> - `AURA = ∞` runs at its own tempo, a little faster than both venues' chants: does the clash bother him during a lock-in?
> - Should the court keep any music? This pass leaves it to the ball and the night; the lonely loop is one button away.

## Related

- [[Sound System]] for the HUSS, the chant, the crowd's reactions and the first sound lab page
- [[SFX and Music]] for the sounds by job and the previous soundscape
- [[Reward Feedback]] and [[Crowd System]]
