---
area: animation
status: mixed
updated: 2026-11-23
sources:
  - StarterPlayerScripts/Client/ShowOffController.luau
  - StarterPlayerScripts/Client/UI/Hud.luau
  - StarterPlayerScripts/Client/UI/Results.luau
  - StarterPlayerScripts/Client/VenueScene.luau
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
| During the move | Camera shot 1 | Cue effects from the move |
| Impact | Impact effects, shake, flash, field-of-view punch. A punch or impact sound, a boom for the biggest moves, CO2 at the club | The venue's lights burst. If anyone was inspired: a record scratch, a gasp, and the music cuts out for a beat |
| After impact | Camera shot 2. An "INSPIRED n / total" counter ticks up with a rising chime as the wave reaches each person | The crowd wave. See [[Crowd Choreography]] |
| Finisher | Camera shot 3. HUSS. HUSS. **HUSS.** with sounds and pops | Crowd cheers or roars if enough were inspired; the payout pops over the performer's head |
| End | Camera returns, HUD returns, the payout card opens | |

## The camera

One plan, used for every move at every venue. Three shots in the performer's own space, with hard cuts between them:

1. **Front three-quarter, low,** tracking across. Shows the move with the street and court behind.
2. **Behind and above,** rising. Shows the reaction rolling through the crowd. It lifts further for moves that leave the ground.
3. **Over the shoulder.** The performer HUSSing and everyone HUSSing back.

Each shot has its own field of view. Indoors the camera position is clamped to stay inside the club.

## The overlay

- Letterbox bars and a title with the move's name.
- The inspired counter.
- For spectators: a **HYPE THEM UP** button for most of the show.

## The venue joins in

- **Lights:** the venue's effects group bursts at impact, scaled by how much of the crowd was reached. See [[VFX]].
- **At OVERTIME:** CO2 jets around the stage, and the LED wall and marquee show the performer's name, move, how many they inspired and what they earned. See [[OVERTIME]].

## The payout card

After the performer's own show-off, `Results.luau` shows each multiplier landing one by one, then the total counting up. Converting a whole venue or performing somewhere for the first time changes the headline.

![[04-payout.jpg]]

## Limitations

> [!success] Observed

- The same three shots regardless of the move. A crossover and a dive from orbit are framed alike.
- Cuts land at fixed fractions, not on the move's own beats.
- No slow motion, no hold on the final pose, no camera move tied to the ball.
- No close-ups. Neither the performer's face nor anyone in the crowd is ever the subject of a shot.
- Spectators keep their normal camera; only the performer gets the cinematic.
- The reaction is told mostly by a counter and sound.

## What it should become

> [!todo] Planned
> Direction: make the show-off *"worth recording."* Camera and feedback are also priority 4. Nothing is designed.

> [!tip] Ideas to evaluate (not agreed)
> - A camera plan per move, authored alongside the animation.
> - A beat of slow motion or a freeze on impact.
> - A reaction shot of the crowd, especially the first person to convert and the last hold-out.
> - A stronger ending when a whole venue locks in.
> - A light version for spectators, so a show-off is an event for everyone present.
> - Framing that works for vertical clips.

> [!question] Open questions
> - Can the cinematic be skipped or shortened after the hundredth time? A session contains well over a hundred show-offs.
> - How does a longer or slower sequence affect pacing? See [[Balancing]].
> - Is the camera authored in Blender with the animation, or scripted in Luau as today?

## Related

- [[SHOW OFF Moves]]
- [[Camera Feedback]]
- [[SFX and Music]]
- [[HUD and Panels]]
