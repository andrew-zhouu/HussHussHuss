---
area: animation
status: mixed
updated: 2026-11-23
sources:
  - StarterPlayerScripts/Client/CharacterFX.luau
  - StarterPlayerScripts/Client/HussController.luau
  - StarterPlayerScripts/Client/ShowOffController.luau
---
# HUSS Animation

What the player's character does when they HUSS. This is priority 3 in [[Development Priorities]], but it is what a player watches most: the camera sits behind this animation for most of a session.

![[02-huss-stance.jpg]]

## What exists

> [!success] Implemented
> All in [StarterPlayerScripts/Client/CharacterFX.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/CharacterFX.luau).

**The stance.** While the player is HUSSing, the avatar sinks into a training stance: knees bent, torso leaning forward, head up, the right arm over the ball and the left arm bent. It blends in quickly on the first HUSS and eases out a little over a second after the last one.

**The pump.** Each HUSS fires one pulse: a fast attack and an exponential decay. The pulse deepens the crouch and the lean and drives the right arm down, like a hard dribble. The third HUSS of the rhythm is a stronger pulse.

**The dribble.** The ball drops from the hand to the floor and back once per HUSS. The bounce speeds up with the player's tapping, within limits. The moment it touches the floor fires a signal that plays the bounce sound and, on the third HUSS, a small ring on the ground.

**The breath.** A puff of particles from the mouth on every HUSS, larger on the third.

**On screen.** Three escalating "HUSS" pops beside the character and the energy gained, drawn by the HUD. See [[HUD and Panels]].

**The ball itself.** Twelve looks, one per ball tier: colour and material first, then a light, a particle trail, and for the last one a cycling rainbow.

**Progress on the body.** A rank aura (steam, then flames, then sparks, with a light) and LOCK IN transformations. See [[LOCK IN]].

**Other players** see the stance, the pump, the dribble and the breath: the server replicates a beat counter and each client plays the pump locally. The counter is rate-limited and does not carry the third-HUSS accent, so other players' HUSSing looks more even than your own.

> [!warning] Built but not connected
> The rig also has an emitter for streaks of sparks meant to follow the lock-in meter, but nothing calls the function that drives it (`CharacterFX.setLocalFocus`), so the streaks never appear. Logged in [[Known Issues]].

## How it is built

- The stance is a pose computed from two numbers: how far into the stance the character is, and the current pump value.
- It is multiplied onto the joints after Roblox's default animations, every frame, before physics.
- The ball is positioned separately, after the character has moved, by easing towards a target point.

## Limitations

> [!success] Observed

- It is one pose with one moving parameter. There is no variation between HUSSes and nothing changes as the player gets stronger except effects around the character.
- The breath is a particle puff. The chest, shoulders and face do not move.
- The hand does not follow the ball; the ball returns to a point near the hand.
- The feet never move. It reads as a statue pumping one arm.
- Because it layers on the default animation, HUSSing while walking blends the stance with the walk cycle.

## What it should become

> [!todo] Planned
> Direction from the founding brief: *"exaggerated breathing, basketball training animations"* that become *"increasingly powerful and visually ridiculous."* Nothing is designed yet.

> [!tip] Ideas to evaluate (not agreed)
> - A short authored loop for the stance with a distinct HUSS, HUSS, **HUSS** accent, instead of one pose.
> - Visible breathing: chest and shoulders, not only particles.
> - A real dribble where the hand meets the ball.
> - Tiers of intensity tied to progress (ball tier, rank or LOCK IN level), so getting stronger changes the motion and not just the particles.
> - A stronger "locked in" state when the meter is full.

> [!question] Open questions
> - HUSSing happens thousands of times and at any tap speed. How does an authored animation stay in step with input that can be anywhere from one to a dozen taps a second?
> - Does HUSSing while walking get its own upper-body animation, or does the stance stay stationary-only?
> - How much can change per ball tier before twelve variations becomes too much work?

Write the answers into an [[Animation Spec]] before building anything.

## Related

- [[Animation Bible]]
- [[HUSS Energy]] for the rules behind the taps
- [[SFX and Music]] and [[VFX]] for the sounds and effects on each HUSS
