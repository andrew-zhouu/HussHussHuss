---
area: animation
status: idea
updated: 2026-11-23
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

## How a standard gets confirmed

Andrew reviews this note. What he accepts moves into a section marked Planned; what he changes is recorded in [[Decision Log]]. A reference in [[Animation References]] that shows the quality we mean is worth more than another bullet here.
