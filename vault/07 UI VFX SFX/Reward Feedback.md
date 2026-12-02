---
area: ui-vfx-sfx
status: implemented
updated: 2026-12-01
sources:
  - StarterPlayerScripts/Client/UI/Payout.luau
  - StarterPlayerScripts/Client/UI/Results.luau
  - StarterPlayerScripts/Client/Notifications.luau
  - StarterPlayerScripts/Client/UI/Onboarding.luau
  - StarterPlayerScripts/Client/UI/Hud.luau
  - StarterPlayerScripts/Client/ShowOffController.luau
  - ServerScriptService/Server/PartyService.luau
---
# Reward Feedback

How the game tells you what you earned: lightly, for what you do all the time, and with a celebration for what happens rarely. Andrew's brief of 2026-11-24: the big payout card after every SHOW OFF interrupted the loop it rewards ([[Decision Log]]). What a show-off pays is the server's (`PartyService.luau`); none of this changes it.

> [!success] Implemented: built on `ui-polish` (from `ui-hybrid`), on `main` since the merge of 2026-11-29
> Andrew saw the polish pass and asked for the proportions pass that followed ([[Development Priorities]]); the merge was not a review of each piece. Seen in Studio with real show-offs on the party stage and with sample payouts, at full speed; not on a real device, and the sounds were not heard (the recordings are silent). See [[Verification Status]].

![[44-ui-polish-reward-fly.jpg]]

## Two sizes

| | When | What the player sees |
| --- | --- | --- |
| **An ordinary show-off** | Almost every one | The amount appears over the player, flies into the HUSS Power counter, the counter counts up. A receipt under the counter for a few seconds. Nothing to dismiss, and SHOW OFF stays on screen (`Payout.luau`) |
| **A show-off milestone** | A handful of times in a whole game | The celebration card: a gold flash, a fanfare, the milestone's title and what it means, every multiplier in turn, the total counting up (`Results.luau`) |

A show-off is a milestone (`Results.milestone`) when it is:

- the player's **first** show-off: the tutorial's, and the card teaches what a payout is made of;
- the **first whole crowd**: the first time the player inspires everyone in a venue;
- a **record in a new unit**: the first show-off to pay 1M, then 1B, 1T, and so on.

The server sends what this needs with the show-off's result (the best payout before it, `bestBefore`, and how many whole crowds before it, `lockInsBefore`); nothing else uses them.

> [!todo] Built on `tutorial-overhaul`, not on `main` (2026-12-01): the first show-off is not a card
> For the redesigned tutorial ([[First-Time Tutorial]]) the player's first show-off (`result.firstShow`) no longer gets the celebration card, which stood over the performer for its whole hold. It gets the ordinary fly-in with a first-time accent: a FIRST SHOW OFF! tag over the amount, the new hussers (N NEW HUSSERS!) as its one part, the fanfare and the crowd's erupt cue, more sparks and a larger burst on the counter ([Payout.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Payout.luau)). `Results.busy()` stays true until the amount has landed, so what waits for the payout still waits. The first whole crowd and a record in a new unit keep their card. In scripted Studio runs the first payout took a little longer to land than an ordinary one and arrived on time after a skipped cinematic ([[Playtest Log]], 2026-12-01); nobody has seen it at full speed in person and the sound was not heard. On `rc-firstshow` (2026-12-01) the accent is stronger: a larger amount, FULL SEND as a second part after a full tank, and a count-up twice as long ([[First-Time Tutorial]]).

Not milestones (Andrew, 2026-11-24: no big popup every few show-offs), shown as a part of the ordinary payout instead: a **debut** on a new stage ("OVERTIME DEBUT": getting on that venue's list already had its card), **later whole crowds** ("WHOLE CROWD x…"), and smaller records (records of 1K, 10K and 100K came every few show-offs in a new game). Nor an ordinary new best, nor inspiring ten or more.

The other big moments keep a celebration: the card for getting on a venue's list (`VenueUI.luau`), and the banners for a major rank-up, LOCK IN, a new ball or move, a new training zone, a venue discovered, server hype and rewards (`Notifications.luau`).

## Other routine moments

The same rule for what happens all the time (Andrew, 2026-11-24): quick, satisfying, nothing over the game.

- **The tank fills:** a sweep of light along the energy bar, a chime, SHOW OFF answering with a punch; its tab already says where to go (GO TO A STAGE) or what a show-off would pay. No message (`fullCue` in `Hud.luau`). In the world since 2026-11-24 (on `vfx-sfx`): the HUSS that fills it says the big word, and as it lands a fountain of gold confetti rises at the player's feet with a power hit; a turned crowd nearby applauds ([[Sound System]], [[VFX]]).
- **Early rank-ups:** Rookie and Hooper come minutes into a new game, a few show-offs apart. They are told on the rank pill under the counter (it punches and glows in the rank's colour, with a RANK UP tag and the bonus beside it, `Hud.rankUp`). From Locked In on, each rank is a long way from the last and keeps the banner (`MAJOR_RANK` in `Notifications.luau`).
- **The tutorial's "walk to the party":** said briefly as a new player's tank first fills ("YOU'RE FULL! WALK TO THE PARTY", a few seconds), then left to the marker over the party and SHOW OFF's tab (`Onboarding.luau`). The tutorial's other instructions stay as they were: that is first-time guidance. A Studio playtest starts a new profile every time, so it shows the whole tutorial every time. (On `tutorial-overhaul` the walk hint is gone: a guide chip says GO SHOW OFF! from the show-off minimum until the player is on the pad; [[First-Time Tutorial]].)

## The ordinary reward

1. **As the move ends** the amount appears over the player's head, clear of it however close the camera is: gold, with the power glyph, in a burst of light. Under it, one at a time, the parts worth naming: the crowd (how many were inspired and what that multiplied), a FULL SEND, a chain. Everything else (the move, the stage, rank and boosts) is in the breakdown.
2. **About a beat later it flies into the HUSS Power counter**, on an arc, with a few power sparks behind it. The counter has held its old value since the move began (the server pays as the move starts, `Hud.holdPower`), and counts up as the amount lands, in a ring of light, its number gold for a moment (`Hud.releasePower`, `Hud.powerBurst`).
On a phone since 2026-11-29 (B Rail V2, [[UI Layout]]) the counter stands at the right edge above UPGRADES: the flight goes wherever the counter is drawn. The amount shows clear of it (left of it and lower), goes out and a little down, then up into it from under its open side, passing under the goal card and the boosts beside the counter and clear of UPGRADES; the sparks pop out to full size before they shrink in. With REDUCE EFFECTS there are no sparks; the amount still flies. On a desktop nothing changed.
3. **A receipt** stays under the counter for a few seconds (on a phone with B Rail V2, under the counter's row against UPGRADES' left side, over the HUD, so nothing moves): the amount, the parts, a plus. Pressing the plus opens the full breakdown (the card, without the fanfare); the rest of the receipt takes no clicks, since mouse players click anywhere to HUSS and must not open it by accident. It makes way for any banner.

Sounds, all from the game's existing library: a ding as the amount appears and one for each part, a whoosh as it flies, a soft tick for each spark, the chime as it lands. Since the sound pass of 2026-11-24 (`vfx-sfx`), a soft kick lands with it, for weight ([[Sound System]]). Timings and sizes are in `Payout.luau`.

### Three treatments compared

![[45-ui-polish-reward-treatments.jpg]]

- **Fly (chosen):** as above. The amount goes where it counts, so the player sees cause and effect; it is over the player for under a second, never on them.
- **Ticker:** nothing near the player; the receipt opens under the counter and the parts tick into it while the counter counts. The quietest, but easy to miss: the eye is on the player when the move ends.
- **Stamp:** the amount lands beside the player with a thump, holds, and fades as the counter counts. Punchy, but it is not seen going into the counter, and with a close camera it brushed the player's arm (moved further out since).

All three stay in the game; the [[UI Lab]]'s `reward fly|ticker|stamp` switches, and `Payout.style` decides what players get.

## The celebration card

![[46-ui-polish-milestone.jpg]]

The breakdown card with more around it: a crown and the milestone's title on the ribbon ("NEW RECORD!", "OVERTIME DEBUT!"), a line under it saying what it is ("Your first 1K HUSS Power show-off"), a gold flash across the screen as it bounces in, the fanfare and a shimmer (and, since the sound pass, the crowd going up with it), a glow and slowly turning rays behind it. Every multiplier lands in turn, then the total counts up while the HUSS Power counter counts with it. It closes on a tap or by itself.

## In order with everything else

- **Announcements wait for the payout.** What the payout earns (a rank, a ball, a venue) used to wait for the cinematic and then the card. It now waits for the card or for the amount to land, whichever this show-off has (`Results.busy`), then comes one at a time (`Notifications.luau`).
- **One banner at a time.** The queue starts the next announcement before the last has faded; a new banner now sends the one on screen off at once. Before, two titles were drawn over each other for a moment (seen in the lab with a rank-up, a ball and a daily bonus at once).
- **Toasts** wait only for a card, as before.

## The old card, kept

`Results.mode = "card"` gives every show-off the breakdown card, as before this pass, with one difference: the HUSS Power counter now counts up with its total. `reward card` in the [[UI Lab]].

> [!question] Open questions
> - How it sounds: chosen from existing sounds, never heard in the lab.
> - Whether a record per unit (1M, 1B, ...) comes too rarely in real play, and whether Locked In is the right first rank for a banner.
> - The receipt opens the breakdown with a mouse or a tap. A gamepad player could reach it only by moving the selection to it in its few seconds.
> - On a phone the amount's start point follows the camera; seen only on emulated screens.

## Related

- [[HUD and Panels]] · [[UI Layout]] · [[UI Lab]] · [[Show-Off Cinematics]] · [[SFX and Music]]
