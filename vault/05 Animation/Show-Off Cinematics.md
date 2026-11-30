---
area: animation
status: mixed
updated: 2026-11-30
sources:
  - StarterPlayerScripts/Client/ShowOffController.luau
  - StarterPlayerScripts/Client/CharacterFX.luau
  - StarterPlayerScripts/Client/Notifications.luau
  - StarterPlayerScripts/Client/UI/Hud.luau
  - StarterPlayerScripts/Client/UI/Results.luau
  - StarterPlayerScripts/Client/VenueScene.luau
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
- The inspired counter.
- For spectators: a **HYPE THEM UP** button for most of the show.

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
- A cinematic cannot be skipped.

## What it should become

> [!todo] Planned
> Direction: make the show-off *"worth recording."* Each move that is re-animated gets a camera of its own, made with it.

> [!tip] Ideas to evaluate (not agreed)
> - A close-up: the performer's face, or the first person in the crowd to convert and the last hold-out.
> - A stronger ending when a whole venue locks in.
> - A light version for spectators, so a show-off is an event for everyone present.
> - Framing that works for vertical clips.

> [!question] Open questions
> - Can the cinematic be skipped or shortened after the hundredth time? A session contains well over a hundred show-offs. (Put to Andrew for the advanced show-offs on 2026-11-30; not answered.)
> - How does a longer or slower sequence affect pacing? See [[Balancing]].
> - Five shots in under five seconds is fast cutting. Is it exciting or tiring on the hundredth viewing, and on a phone?

## Related

- [[SHOW OFF Moves]]
- [[Camera Feedback]]
- [[SFX and Music]]
- [[HUD and Panels]]
