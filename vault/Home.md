---
area: meta
status: reference
updated: 2026-11-29
---
# HUSS HUSS HUSS Simulator

> In this town, everyone's out partying except me.

The knowledge base for the first Roblox game from Genko Studios: what the game is, how it works today, what we are building next, and what we actually know. New here? Read [[Game Vision]], then [[Core Loop]], then [[Development Priorities]].

How this vault is organised and the rules for writing in it: [[About This Vault]].

> [!success] On `main` since 2026-11-29
> Andrew approved merging `ui-overhaul-2` into `main` on 2026-11-29. That branch carried every pass since 2026-11-23, so everything this page describes as being on a branch (`visual-overhaul`, the `ui-...` branches, `vfx-sfx`, `venue-audio`, `ui-overhaul-2`) is on `main` now. Where a note says something waits for his review, that still stands: see [[Verification Status]] and the [[Decision Log]].

## Now: the visual overhaul

A comprehensive animation and visual-quality overhaul. In order:

1. **Core HUSSING animations** → [[HUSS Animation]]
2. **The earliest SHOW OFF moves** → [[SHOW OFF Moves]]
3. **Early crowd reactions** → [[Crowd Choreography]]
4. **Higher-tier SHOW OFF moves** → [[SHOW OFF Moves]], [[Show-Off Cinematics]]
5. **Supporting VFX, SFX and camera work** → [[VFX]], [[SFX and Music]], [[Camera Feedback]]

Andrew revised this order on 2026-11-23 after reviewing phase 1. Interface and environment work ([[UI System]], [[Town Overview]]) are not in the revised list.

The plan and its rules: [[Development Priorities]]. The picture: [[Visual Overhaul Roadmap.canvas]].

> [!todo] Where the phase stands
> The animation pipeline works: Blender to the running game, proven by measurement ([[Animation Clip Pipeline]]). The first sequence made with it is finished on the `visual-overhaul` branch and waiting for Andrew's review: the Windmill Dunk as an authored move ([[SHOW OFF Moves]]), with its own five-shot camera ([[Show-Off Cinematics]]) and a crowd that watches, reacts as the shockwave reaches it and HUSSes on the performer's beats ([[Crowd Choreography]]). The old version is kept as a fallback. Andrew reviewed that work and asked for a higher standard of motion, starting with the HUSS and the first moves ([[Decision Log]]). In answer, also on the branch and waiting for his review: an animation lab ([[Animation Lab]]), a whole-body HUSS, and moves 1 to 3 rebuilt as choreography performed at run time ([[Performed Animation]]). Moves 5 to 8 are unchanged. What has and has not been checked is in [[Verification Status]].

## Now: the UI overhaul

Andrew's brief of 2026-11-24 made a major UI overhaul the current pass ([[Development Priorities]]). On the `ui-overhaul` branch and waiting for his review: a visual identity and component kit ([[UI Design System]]), original icons, a rebuilt HUD for desktop and phone, restyled panels, payout and unlock cards and announcements ([[HUD and Panels]]), and a [[UI Lab]] for looking at any screen in any state on any device. The Creator Store research is in [[UI Store Research]].

Andrew approved the look and asked for a layout, responsiveness and interaction pass. On the `ui-layout` branch, also waiting for his review: the HUD laid out as data by importance, three candidate arrangements with one chosen, state-driven HUSS and SHOW OFF buttons, and layout tools in the lab ([[UI Layout]], [[UI Layout Research]]).

He then asked for a hybrid layout (`ui-hybrid`, H1 Split chosen) and, after playing it, a polish pass (`ui-polish`, waiting for his review): an ordinary SHOW OFF now pays out without a card, milestones get a celebration ([[Reward Feedback]]); the goal card has the top-right corner with the boosts under it; the left menu is bigger. A proportions pass (`ui-proportions`) then set the sizes and padding of the menu, the progression tiles and the energy bar ([[UI Layout]]).

> [!todo] Next: UI Overhaul 2.0
> On 2026-11-25 Andrew approved a second redesign, worked on `ui-overhaul-2`: **Glaze** for the gameplay HUD and everyday menus, **Foil** for the Basketballs collection, with original art for every ball and move. It is designed, not built; the current UI stays as the fallback. See [[UI Overhaul 2]].

## Map of the vault

### 1. Vision
- [[Game Vision]]: the joke, the player fantasy, the design pillars
- [[Core Loop]]: HUSS → SHOW OFF → UPGRADE, step by step
- [[Development Priorities]]: what we are working on and in what order

### 2. Architecture
- [[Architecture Overview]]: how the code is organised and why
- [[Source Map]]: every source file and what it does
- [[Data and Networking]]: remotes, the profile, replication
- [[Build and Tooling]]: Rojo, the dev scripts, test tools, dependencies

### 3. Progression
- [[Progression Overview]]: the layers and what survives a LOCK IN
- [[HUSS Energy]] · [[HUSS Power and Upgrades]]
- [[Venue Unlocks]] · [[Training Zones]] · [[LOCK IN]]
- [[Balancing]]: how the economy is tuned and tested

### 4. World and venues
- [[Town Overview]]: the layout and the principles behind it
- [[Lonely Court]] · [[The Party]] · [[OVERTIME]] · [[Main Street and Buzzer Boulevard]]
- [[World Building System]]: how the town is generated, and the tag convention

### 5. Animation
- [[Animation Bible]]: every animation, how it is made, where it falls short
- [[SHOW OFF Moves]] · [[Show-Off Cinematics]] · [[HUSS Animation]]
- [[Performed Animation]]: how the HUSS and the first moves are animated now · [[Animation Lab]]: where animation is looked at
- [[Advanced Show-Offs]]: the overhaul of moves 5 to 8, its rules, what they are today, what is proposed
- [[Animation Quality Standards]]: the bar, in draft

### 6. Crowd
- [[Crowd Choreography]]: dances, reactions, the wave, turning into HUSSers
- [[Crowd System]]: how crowds are built and driven

### 7. UI, VFX, SFX
- [[UI System]]: how the UI is built · [[HUD and Panels]]: what is on screen
- [[UI Design System]]: the look and its rules · [[UI Lab]]: where UI is looked at
- [[UI Layout]]: where everything goes, by importance, on every device
- [[UI Overhaul 2]]: the approved Glaze and Foil redesign, not yet built
- [[Reward Feedback]]: what a show-off pays, light for an ordinary one, a celebration for a milestone
- [[VFX]] · [[SFX and Music]] · [[Sound System]] · [[Camera Feedback]]
- [[Venue Audio]]: the venues' music and DJs, and what each place sounds like
- [[Polish Backlog]]: ideas, not commitments

### 8. Blender pipeline
- [[Blender Asset Pipeline]]: what works and what is still a plan
- [[Animation Clip Pipeline]]: how to make a move in Blender and get it into the game
- [[Rigging and Animation Export]]: why a pose in Blender is the same pose in Roblox
- [[Visual Verification]]: how we check visuals, and the blind spots

### 9. Playtesting and decisions
- [[Playtest Log]]: dated results
- [[Verification Status]]: verified and not verified
- [[Known Issues]]
- [[Decision Log]]: what was decided, by whom, and why
- [[Evaluation Criteria]]: how visual work gets judged, in draft

### 10. References
- [[Visual References]]: the rules and the index
- [[UI References]] · [[Animation References]]
- [[UI Store Research]]: Creator Store candidates and simulator UI principles
- [[UI Layout Research]]: how strong simulators and Roblox's docs lay out a HUD
- [[Baseline Screenshots]]: the game before the overhaul

## Diagrams

- [[Core Loop.canvas]]
- [[System Map.canvas]]
- [[Town Map.canvas]]
- [[Visual Overhaul Roadmap.canvas]]

## Reading the notes

Every note has a `status`. **Implemented** means it is in the code and was run. **Planned** means agreed and not built. **Idea** means proposed and not agreed. Mixed notes label each section. Details in [[About This Vault]].

## Outside the vault

- `README.md` at the repository root: setting up and running the game on a new computer.
- `CLAUDE.md` at the repository root: how an AI development session should use this vault.
- `assets/README.md`: the asset pipeline's rules.
- `tools/check_vault.py`: checks that the links and labels in this vault still hold. Run it before committing notes.
