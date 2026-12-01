---
area: world
status: implemented
updated: 2026-12-01
sources:
  - ServerScriptService/Server/ClubBuilder.luau
  - StarterPlayerScripts/Client/VenueScene.luau
  - ReplicatedStorage/Shared/WorldSpec.luau
---
# OVERTIME

> [!success] Implemented

Venue 2: the nightclub at the east end of Main Street, across Buzzer Boulevard. It pays more than [[The Party]], has a larger and tougher crowd, and comes with the alley court. Performing here needs the player to be on its guest list; see [[Venue Unlocks]].

![[09-overtime-exterior.jpg]]

## Outside

Built by [ServerScriptService/Server/ClubBuilder.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/ClubBuilder.luau), in the club's own coordinate frame so the whole building can be placed as one piece.

- A facade with lit fins, a **marquee** with chasing bulbs, the OVERTIME sign, a neon basketball and searchlights.
- A forecourt with a red carpet, rope stanchions, fire bowls and parked cars.
- **A line of people waiting** and a few **paparazzi**. They are ambient: they only join in when the whole club locks in.
- **Two bouncers** by the door and a **guest list board** that shows the player's own name.

## Inside

![[10-overtime-inside.jpg]]

- A lobby with a coat check, a photo wall, standing tables and a house rule in neon: "NO HUSSING INDOORS".
- **The show-off stage** under an opening in the ceiling, ringed by CO2 jets. On `ui-polish-2` (2026-11-30) SHOW OFF on it reads left to right for whoever walks in from the entrance, as at the party; since 2026-12-01 the pad is the kit's own ([[World Building System]]) and its orange ring a stud wide, as the party's.
- An **LED dance floor**, a mirror ball, haze and confetti.
- The **OXYGEN BAR** on the left, **VIP booths** on the right.
- The **DJ booth** at the far end with equaliser bars, speakers and an **LED wall**.
- A lighting rig with moving heads and lasers.

## The alley court

![[18-alley-court-training.jpg]]

Through the **stage door** in the side wall: a second, rougher court with a chain-net hoop, one lamp, fences, a dumpster and a boombox on a crate. It is the club's [[Training Zones|training zone]], earned with the guest list, and it keeps the loop at the club as short as the one at home.

## The crowd

Dancers on the floor, people at the bar and the bartender, VIPs (some seated until they lock in), the DJ, and the two bouncers, who are the very last people in town to lock in. Slots are in `WorldSpec.getNpcSlots("overtime")`. See [[Crowd System]].

## Per-player dressing

`VenueScene.luau` runs on each client, so every player sees their own version:

- The guest list shows their name in red with progress, or in green once they are on it.
- The bouncers' speech bubbles change with their status.
- A sign floats over the stage while it is closed to them, or new to them.
- During a show-off, the **LED wall and the marquee** put the performer's name, move and payout in lights.

## When the whole club locks in

Lights and lasers shift to orange, the house rule flips to "HUSS HUSS HUSS", the line outside and the paparazzi start HUSSing, the DJ plays the lock-in track, and the server gets a larger boost than the party gives. If both venues are locked in at once, the boost is larger still.

## Music

Its own track, from the DJ booth. Outside it is muffled to bass through the wall and opens up as the player walks in. See [[SFX and Music]].

> [!warning] Unverified
> The club track was chosen from its library description and has not been judged by ear. See [[Verification Status]].

## Intent to protect

OVERTIME should feel like **a step up**: darker, sleeker and more produced than the house party, and clearly somewhere you had to earn.

> [!todo] Planned
> As the most "produced" space, the club is where show-off cinematics have the most to work with: an LED wall, lasers, CO2. See [[Show-Off Cinematics]].
