---
area: animation
status: mixed
updated: 2026-12-01
sources:
  - StarterPlayerScripts/Client/ShowOffController.luau
  - StarterPlayerScripts/Client/CharacterFX.luau
  - StarterPlayerScripts/Client/Notifications.luau
  - StarterPlayerScripts/Client/UI/Hud.luau
  - StarterPlayerScripts/Client/UI/Results.luau
  - StarterPlayerScripts/Client/VenueScene.luau
  - StarterPlayerScripts/Client/UI/CinematicSkip.luau
  - StarterPlayerScripts/Client/VFX.luau
  - ServerScriptService/Server/PartyService.luau
  - assets/blender/animations/windmill_dunk.py
---
# Show-Off Cinematics

Everything around a show-off move that turns it into a moment: the camera, the overlay, the sound, the venue's reaction and the payout. Part of **priority 1** in [[Development Priorities]].

![[11-overtime-show-off.jpg]]

## The sequence today

> [!success] Implemented
> In [StarterPlayerScripts/Client/ShowOffController.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/ShowOffController.luau). Verified in Studio at both venues.

Times are fractions of the move's length. The server sends the start time and the length, so every client is in step.

| When | Performer sees and hears | Everyone nearby |
| --- | --- | --- |
| Start | Character turns to face the dance floor. HUD hides, letterbox bars slide in, the move's name slams onto the screen. A whistle and a rising tone timed to reach the impact | The move starts playing on the performer |
| During the move | The move's camera | Cue effects from the move |
| Impact | Impact effects, camera knock, flash, field-of-view punch. A punch or impact sound, a boom for the biggest moves, CO2 at the club | The venue's lights burst. If anyone was inspired: a record scratch, a gasp, and the music cuts out for a beat |
| After impact | An "INSPIRED n / total" counter ticks up with a rising chime as the wave reaches each person | The crowd wave. See [[Crowd Choreography]] |
| Finisher | HUSS. HUSS. **HUSS.** with sounds and pops | Crowd cheers or roars if enough were inspired; the payout pops over the performer's head |
| End | Control and the HUD return, the camera glides home, the payout card opens | |
| After the card | Whatever the payout earned: a rank, a move, a venue. One at a time | |

## The camera

There are two kinds, and the move decides which.

### The shared plan (procedural moves)

Three shots in the performer's own space, with hard cuts between them at fixed fractions of the move:

1. **Front three-quarter, low,** tracking across. Shows the move with the street and court behind.
2. **Behind and above,** rising. Shows the reaction rolling through the crowd. It lifts further for moves that leave the ground.
3. **Over the shoulder.** The performer HUSSing and everyone HUSSing back.

Each shot has its own field of view. Indoors the camera position is clamped to stay inside the club.

> [!todo] Built on `showoff-advanced`, not on `main` (2026-11-30): a stopgap
> At the party the camera is also kept on the stage's side of the gate (`WorldSpec.clampCamera`), and the second shot aims nearer the stage, so THE PARTY sign no longer fills it for grown characters. A temporary safety fix allowed by Andrew; each advanced move is to get its own camera instead ([[Advanced Show-Offs]]).

> [!todo] Built on `tutorial-overhaul`, not on `main` (2026-12-01): the player's first show-off
> For the redesigned tutorial ([[First-Time Tutorial]]), the performer's own first show-off (`result.firstShow`) takes the shared plan's cuts from the move's beats instead of fixed fractions: each cut is a time from one of the choreography's own beats (`impact`, `handover` or the first `huss`), so a timing holds for any move performed from choreography (`ShowOffController.FIRST_CUTS`, chosen by `ShowOffController.firstCuts`). The default, `two`, holds the front shot until he has stood up and makes one cut to the close over-the-shoulder shot, which then holds his three HUSSes and the crowd HUSSing back: there is no far shot. `beats` keeps the three shots, re-timed, to compare; `off` gives the first show-off the ordinary cuts. After a first show-off the shared camera eases home over the same hand-back time a clip uses, instead of cutting. Every other show-off is unchanged. Measured in scripted Studio runs on the Basic Crossover ([[Playtest Log]], 2026-12-01); not judged at full speed by a person.

### A move's own camera (clips)

> [!success] Implemented on the `visual-overhaul` branch, 2026-11-23 (merged into `main` on 2026-11-29)
> A clip carries a camera animated in Blender alongside the body: position, aim and field of view on every frame, and its cuts. `ShowOffController` plays it in the stage's own space, scaled to the avatar and clamped by `WorldSpec.clampCamera`. Seen in Studio recordings at both venues. On `main` the Windmill Dunk is the only move with one; on `showoff-advanced` the Meteor Dunk has one too, with a track per venue ([[Advanced Show-Offs]]).

The Windmill Dunk has five shots, each for what that part of the move has to show:

| Shot | Where the lens is | What it is for |
| --- | --- | --- |
| **The call** | Low, in front on the ball side, pushing in | The dribble and the gather. His head stays below the title |
| **The flight** | Square on his right, craning up with him | The windmill is a full circle in profile, and the arch at the top is a clean silhouette |
| **The drop** | On the floor in front, drifting to one side; the lens opens as he comes | He falls at the camera with the ball over his head. Off to the side, the landing is a line from his back foot through the straight arm to the ball; it holds until his eyes come up |
| **The wave** | On the stage at his shoulder, looking out | The crowd. The shockwave arrives and the rows go off one after another; he stands up into the edge of the frame and the hand that goes up for the blind catch is the top of the picture |
| **The tableau** | Among the front of the crowd on his other side, pushing in | The finishing pose in profile: him presenting the ball on one side, the crowd answering on the other |

Rules these shots follow, which a new move's camera should follow too:

- **The middle three quarters.** The letterbox hides about a tenth of the picture at the top and again at the bottom, and the title sits under the top bar for the first second and a half. A head that looks fine at the edge of the full frame is behind a bar in the game. The Blender preview (`huss_review.film`) draws the bars.
- **Cut on a reason.** Each cut here is on an action: leaving the floor, starting down, lifting the eyes, the wind-up for the last pose.
- **Where the body is seen from decides the pose.** See [[SHOW OFF Moves]].
- **Never in the floor, never behind the scenery.** The lens stays above a stud and a half and in front of the performer, so whatever stands behind a stage is background.
- **The last pose keeps the screen to the end.** The clip's camera holds its last frame; only after the move is over does the camera glide back to where the player's camera was, while control has already returned.

While a clip's camera is running, crowd figures standing close to the lens are hidden for that client, so nobody blocks the shot.

### Light on the performer

> [!success] Implemented on the `visual-overhaul` branch, 2026-11-23 (merged into `main` on 2026-11-29)
> In `CharacterFX`, placed for each client's own camera. Seen in Studio recordings.

- **A key light** floats between the performer and whoever is watching while a clip plays, so the side they see is lit even many studs up in a night sky.
- **A backlight:** a large disc of light behind the performer, as seen from the camera, from the moment he leaves the floor until the smash. It turns the flight into a silhouette that reads on any avatar against any background; the key light dims while it is up. Outdoors it passes for a moon. Indoors it is plainly a disc of light.

## The overlay

- Letterbox bars and a title with the move's name.
- The inspired counter. On `showoff-advanced`, while the letterbox is up it sits in the middle of the top bar, out of the picture (`Hud.placeCinematicText`).
- For spectators: a **HYPE THEM UP** button for most of the show.
- On `showoff-advanced`, for the performer: the SKIP pill (below).

## Skipping, and SHOW-OFF CINEMATICS

> [!todo] Built on `showoff-advanced`, not on `main` (2026-11-30)
> Andrew asked for it on 2026-11-30: players skip their own cinematic, a setting turns personal cinematics off after they have seen them, and nothing about the payout, the cooldown or what others see changes. His words and the lead's calls are in [[Decision Log]] ("The three directions are approved; cinematics become skippable; one move at a time, the Tornado first"). Tested in a Studio playtest of the game place, driven by script; not on a real phone or gamepad, not with two players, not against a published DataStore ([[Playtest Log]], [[Verification Status]]).

**What is skipped and what is not.** The code uses two words. The **presentation** is the scripted camera, the letterbox and the screen-only treatment (shake, jolt, field-of-view punch, flash, colour grade). The **performance** is the move on the character, its effects in the world, the crowd, the sound, the server's timing and the payout. A skip, and the setting, take away only the presentation. Nothing is sent to the server for a skip: it is all on the performer's client, in [ShowOffController.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/ShowOffController.luau) (`run.skip`) and [CinematicSkip.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/CinematicSkip.luau).

**The control.** A small SKIP pill at the bottom centre, inside the lower letterbox bar, with a Q keycap when the player uses a keyboard, the platform's B glyph with a gamepad, and nothing more on touch. It is quiet at rest and full on hover or gamepad selection, and its touch target is at least `CinematicSkip.TOUCH` points each way. It appears and arms `CinematicSkip.ARM` after the cinematic starts, so the press that started the show-off cannot skip it. One press skips: a click or tap on the pill (a click anywhere else is still HUSS), Q, or the gamepad's B. Q and B are refused while Roblox's menu is open, a text box has focus, a window has taken the gamepad, or a classic panel is open or was closed by that same press; Q is also ignored when Roblox marked it processed. The pill is rebuilt, keeping its state, when the look changes (F6). It shows only when the presentation is on screen.

**What a skip does.** The scripted camera stops, the letterbox closes, the HUD comes back (`Hud.releaseCinematic`) and the screen is held (`VFX.holdScreen`: no shake, jolt, punch, flash or non-neutral grade on this player's camera until the move ends; effects in the world are untouched). The camera glides, over the same hand-back time a clip's camera uses, to where the player's own camera would stand, at the zoom and angle it had when the show-off began (where the straight line would come close to his body, the glide goes round him at a distance that grows with his size), and then becomes the player's camera, following the **body**: an invisible client-only part (`HussCameraFollow`) that rides the Humanoid's focus point plus the chest's travel since the move began. That is what keeps a flying move such as the Meteor Dunk in view; the root part stays on the stage. Until the move's own end, the player still cannot HUSS, SHOW OFF is hidden, menus do not open and the character does not turn by itself (`Hud.cinematic` stays true: it means "the performance is on"; `Hud.cinematicOverlay` is the presentation).

**At the end of the move,** skipped or not, everything returns on the move's own clock, as before: control, HUSS, the HUD and the payout card. After a skip the followed point eases back onto the Humanoid's focus over `FOLLOW_SETTLE` and the Humanoid takes the camera from the same point, so the hand-over does not jump. The end is scheduled before anything else in `runCinematic`, with a fallback that puts the essentials back if something fails. A new show-off of the player's own before the old one is over disposes of the old run's camera steps, follow, pill and screen hold.

**SHOW-OFF CINEMATICS** (SETTINGS; `settings.cinematics`, on by default, saved with the profile). Off, the show-off plays with no presentation from the start: the camera stays the player's and follows the body, the screen is held, the HUD stays up and the move's name and the INSPIRED counter show over it. One exception: a move's first performance still plays its cinematic, and it can be skipped. The server decides it, not the client: `PartyService.tryShowOff` counts each move's show-offs in the profile (`moveShows`, keyed by the move's id as text) and tells the performer `firstOfMove` in the show-off's result. Every show-off is counted whatever the setting, so turning it off later does not replay moves already performed. The setting is read when a show-off starts. The switch is in the Glaze SETTINGS window and in the classic settings ([[HUD and Panels]]).

**For other players** (from the code; not run with two players): nothing of the skip or the setting reaches them. They receive the same show-off event as before; what they see of the performer comes from the move, the crowd, the venue and the sounds, which the skip does not touch.

## The venue joins in

- **Lights:** the venue's effects group bursts at impact, scaled by how much of the crowd was reached. See [[VFX]].
- **At OVERTIME:** CO2 jets around the stage, and the LED wall and marquee show the performer's name, move, how many they inspired and what they earned. See [[OVERTIME]].

![[24-windmill-dunk-overtime.jpg]]

## The payout card, and what comes after it

After the performer's own show-off, `Results.luau` shows each multiplier landing one by one, then the total counting up. Converting a whole venue or performing somewhere for the first time changes the headline.

![[04-payout.jpg]]

> [!success] Implemented on the `visual-overhaul` branch, 2026-11-23 (merged into `main` on 2026-11-29)
> In [StarterPlayerScripts/Client/Notifications.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Notifications.luau). Seen in a Studio recording: payout card, then RANK UP, then the venue card.

The server pays for a show-off the moment it starts, so everything the payout earns used to be announced while the cinematic was still running: the rank-up banner landed on the move's title, and the "you're on the list" card covered the whole move. Those announcements (a rank, a new move or ball, a venue or training zone, a venue lock-in, a reward) now wait for the player's own cinematic and its payout card, and then play one after another. A player who is not in a cinematic sees them at once.

## Limitations

> [!success] Observed

- Seven of the eight moves still share the three-shot plan on `main` (six on `showoff-advanced`, where the Meteor Dunk has its own): a crossover and a flight are framed alike, and their cuts land at fixed fractions.
- No slow motion. The Windmill Dunk freezes for a single frame on its impact and nothing else slows down.
- Spectators keep their normal camera; only the performer gets the cinematic.
- The crowd shot and the tableau assume a stage with clear floor around it. That holds at both venues today.
- On `main` a cinematic cannot be skipped. On `showoff-advanced` it can (above).
- On `showoff-advanced`, the shared camera's end (moves 1 to 3, 5, 7 and 8) is still a cut back to the player's camera; only clips glide home. On `tutorial-overhaul` a player's first show-off glides home too (above).

## What it should become

> [!todo] Planned
> Direction: make the show-off *"worth recording."* Each move that is re-animated gets a camera of its own, made with it.

> [!tip] Ideas to evaluate (not agreed)
> - A close-up: the performer's face, or the first person in the crowd to convert and the last hold-out.
> - A stronger ending when a whole venue locks in.
> - A light version for spectators, so a show-off is an event for everyone present.
> - Framing that works for vertical clips.

> [!question] Open questions
> - Can the cinematic be skipped or shortened after the hundredth time? A session contains well over a hundred show-offs. (Answered by Andrew on 2026-11-30: players can skip their own, and a setting turns them off after a move's first time. Built on `showoff-advanced`, above.)
> - How does a longer or slower sequence affect pacing? See [[Balancing]].
> - Five shots in under five seconds is fast cutting. Is it exciting or tiring on the hundredth viewing, and on a phone?

## Related

- [[SHOW OFF Moves]]
- [[Camera Feedback]]
- [[SFX and Music]]
- [[HUD and Panels]]
