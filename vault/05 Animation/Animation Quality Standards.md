---
area: animation
status: idea
updated: 2026-11-24
---
# Animation Quality Standards

> [!tip] Proposal, not yet agreed
> Andrew has set the direction in words (quoted below). The checklists are a first draft that turns those words into things we can check. They need his confirmation before they are treated as the bar. Until then this note's status stays `idea`.

## What has been said

From the founding brief and the brief for this phase:

- HUSSing: *"exaggerated breathing, basketball training animations, and satisfying visual and audio feedback."*
- Progress: *"HUSSING becomes increasingly powerful and visually ridiculous."*
- Show-offs: *"increasingly spectacular basketball moves, causing partygoers to react dramatically."*
- The whole moment: *"funny, satisfying, and worth recording."*
- Investment: *"Invest heavily in the quality of animations, NPC reactions, sound effects, camera effects, and visual presentation."*
- This phase: *"a comprehensive animation and visual-quality overhaul"* with *"original animations"* and *"custom assets."*
- Always: *"Use original or appropriately licensed assets and audio."*

From his review of phase 1, 2026-11-23:

- What fell short: *"relatively basic, mechanically constructed Roblox animations rather than professionally choreographed character performances."*
- What he wants: *"convincing body mechanics, movement flow, expressive poses, weight, timing."* And: *"I don't want technical precision to be confused with good animation."*
- The HUSS: *"exaggerated breathing, rhythmic physical exertion,"* a *"sense of intense, almost absurd dedication."* *"It should immediately read as HUSSING."*
- Style: *"Stylized, exaggerated, and energetic,"* the first moves closer to real basketball, later ones less so. Squash, stretch and held poses are welcome.
- The test: *"The movement itself should look excellent with the camera stationary."*

## Draft checklist: any animation

- [ ] **Original.** Made by us, with its `.blend` source in the repository and a line in `assets/SOURCES.md`.
- [ ] **Reads in silhouette.** The key pose is recognisable with the character filled in black.
- [ ] **Reads small.** Still clear on a phone, at the distance the game camera actually sits.
- [ ] **Has weight.** Anticipation before a big action, a settle after it.
- [ ] **Contact is honest.** Feet that are planted stay planted; a hand that holds the ball touches it.
- [ ] **Loops cleanly** if it loops, with no visible pop.
- [ ] **Survives real avatars.** Checked on at least a default blocky avatar, a slim one and a bulky one, and on a character scaled up by LOCK IN.
- [ ] **In step with the game.** Effects, sounds and crowd reactions land on the frames they belong to, on every client.
- [ ] **Costs what we can afford.** No measurable frame-time regression in the crowd and effects probes. See [[Evaluation Criteria]].

## Draft checklist: a show-off move

- [ ] One idea, readable in a single viewing.
- [ ] A clear build-up, one unmistakable impact, and a final pose held long enough to register.
- [ ] Funnier or more impressive than the move before it in the list.
- [ ] The camera plan is designed with it. See [[Show-Off Cinematics]].
- [ ] Still enjoyable the fiftieth time, or short enough not to matter.
- [ ] Its length is agreed with [[Balancing]] before it is animated.

## Draft checklist: crowd animation

- [ ] The change from partying to HUSSing is visible from the stage for the whole crowd at once, not only for the nearest people.
- [ ] Individuals differ enough that the crowd does not look copied.
- [ ] A whole-venue lock-in looks different from "most of them are HUSSing": unmistakably in unison.
- [ ] Stays inside the frame-time budget measured for the current crowds. See [[Crowd System]].

## Draft checklist: HUSSing

- [ ] Comfortable to watch for minutes on end.
- [ ] The third HUSS is clearly the big one without looking at the HUD.
- [ ] Responds to every tap, at any tapping speed.
- [ ] A stronger player visibly HUSSes differently from a new one.

## The first move, held against the draft

The Windmill Dunk ([[SHOW OFF Moves]]) is the first animation these lists could be tried on. This is Claude's own reading on 2026-11-23, from frames and measurements; it is not a sign-off, and where it says "unknown" nobody has looked.

| Draft standard | The Windmill Dunk |
| --- | --- |
| Original | Yes. Keyed by a script of ours on a rig generated from measurements; the `.blend` and the script are in the repository |
| Reads in silhouette | The flight does: it is shown as a silhouette against a disc of light. The landing does not on a dark avatar in a dark venue |
| Reads small | From a spectator's distance the events read (the jump, the disc, the pillar of light, the catch); the poses do not. Not seen on a phone |
| Has weight | Measured: the launch reaches flight speed before the feet leave, the fall is a parabola, the landing takes two frames to stop and then sinks. Judged from frames, not by eye at speed |
| Contact is honest | Planted feet drift less than a tenth of a stud; the held ball follows the real hand; the ball is on the floor at the impact. On other arm lengths the hand may be slightly off the ball |
| Loops cleanly | Does not loop. The hand-back into the HUSS stance showed no pop in frames |
| Survives real avatars | **Not met.** Seen on Andrew's avatar; an early version also on the default one. Not on slim, bulky or LOCK IN-scaled characters |
| In step with the game | Effects, sounds and the crowd hang off the clip's own events on the server's clock. Not seen with two players |
| Costs what we can afford | The crowd's script cost is about the same during the show as while partying. See [[Crowd System]] |
| One idea, readable in one viewing | Believed so (jump, wind up, drive it into the floor); unknown until someone watches it cold |
| Build-up, impact, held final pose | Yes: the last pose is held for about four tenths of a second and the camera stays on it |
| Funnier or more impressive than the move before | Yes, and now also more than the four moves *after* it, which are supposed to be bigger. Until they are redone the escalation is out of order |
| Camera designed with it | Yes: five shots made alongside the poses |
| Enjoyable the fiftieth time | Unknown. It cuts four times and cannot be skipped |
| Length agreed with balancing | Unchanged from `Config` |
| Crowd: the change is visible for the whole crowd | In the crowd's own shot, for the rows the lens can see; the back rows are small |
| Crowd: individuals differ | Five reactions, mirrored for half, scaled by distance, and four ways of watching |
| Crowd: a lock-in is unmistakably in unison | Unchanged, and not looked at again in this pass |

## How a standard gets confirmed

Andrew reviews this note. What he accepts moves into a section marked Planned; what he changes is recorded in [[Decision Log]]. A reference in [[Animation References]] that shows the quality we mean is worth more than another bullet here.
