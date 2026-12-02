---
area: vision
status: planned
updated: 2026-12-01
---
# Development Priorities

The current phase is a **comprehensive animation and visual-quality overhaul**. Andrew revised the order on 2026-11-23, after reviewing phase 1 ([[Decision Log]]): the goal is that *"the first 30 seconds of HUSS HUSS HUSS feel polished, engaging, and entertaining."* When two pieces of work compete, the higher one wins.

| # | Priority | Why it is here | Where it is worked out |
| --- | --- | --- | --- |
| 1 | **Core HUSSING animations** | The most repeated thing in the game: it has to be enjoyable hundreds of times | [[HUSS Animation]], [[Performed Animation]] |
| 2 | **The earliest SHOW OFF moves** | Every new player sees them; they must read as real, satisfying basketball | [[SHOW OFF Moves]] |
| 3 | **Early crowd reactions** | The reward for a show-off is the crowd changing | [[Crowd Choreography]], [[Crowd System]] |
| 4 | **Higher-tier SHOW OFF moves** | Only once there is a standard worth copying | [[SHOW OFF Moves]], [[Show-Off Cinematics]] |
| 5 | **Supporting VFX, SFX and camera work** | In support of the motion, never instead of it | [[VFX]], [[SFX and Music]], [[Camera Feedback]], [[Polish Backlog]] |

The order he set first (show-offs and cinematics, crowd, HUSSing, interface and effects, environment) is in the [[Decision Log]] and in [[Visual Overhaul Roadmap.canvas]], which still draws it. Interface and environment work were not in the revised list; the interface came back as a pass of its own on 2026-11-24 (below).

## The UI overhaul (Andrew, 2026-11-24)

A major overhaul of the interface, worked on the `ui-overhaul` branch (from `visual-overhaul`) while the animation work waited for review. All of it is on `main` since 2026-11-29 (below). Its own order:

| # | Priority | Where |
| --- | --- | --- |
| 1 | **The main HUD:** energy, power, training zone and focus, HUSS, SHOW OFF, navigation, progression, multipliers | [[HUD and Panels]] |
| 2 | **Shops, upgrades and progression panels**, on one component library | [[UI Design System]] |
| 3 | **Rewards and announcements:** celebratory, never stacked into an unreadable pile | [[UI Design System]] |
| 4 | **Supporting screens** | [[HUD and Panels]] |

Its rules: functionality, progression, currencies, purchases and unlock rules stay as they are; no new venues, no economy changes, no separate animation overhaul; the game uses the same components as the [[UI Lab]]; mobile performance matters; nothing is bought and no untrusted plugin is installed ([[UI Store Research]]).

Andrew approved the look and asked for a second pass on layout, hierarchy, responsiveness and interaction, worked on the `ui-layout` branch: [[UI Layout]].

After reviewing that pass's layouts he asked for a final hybrid layout, worked on the `ui-hybrid` branch (from `ui-layout`). His hierarchy for it, by importance: HUSS; SHOW OFF; core progression (UPGRADES, BALLS, MOVES); essential status (HUSS Power, energy, rank, the training multiplier); secondary navigation (VENUES, LOCK IN, REWARDS, SHOP, SETTINGS); context (objectives, boosts, notifications, tutorials). Screen space goes by that order, not by covering as little as possible, and the early game stays uncluttered while the top right fills as players progress. The candidates and the choice are in [[UI Layout]].

He kept H1 Split after playing it and asked for one focused polish pass before the VFX, SFX and camera overhaul, worked on the `ui-polish` branch (from `ui-hybrid`): routine actions get light, satisfying feedback and major accomplishments a memorable celebration ([[Reward Feedback]]); the goal card goes to the very top-right corner with the boosts under it, never overlapping UPGRADES, BALLS and MOVES; the left menu gets bigger while staying below the progression buttons ([[UI Layout]]).

After seeing it he asked for one more targeted correction, not a redesign, on `ui-proportions` (from `ui-polish`): a bigger, better-padded menu; UPGRADES, BALLS and MOVES large and horizontal; a longer, thicker, more readable energy bar; spacing and sizes by his order of importance (HUSS and SHOW OFF, then progression, then energy and status, then the menus), judged from screenshots ([[UI Layout]]).

He then settled the proportions (set B, the progression stack a little higher) and closed the UI work: next is the VFX, SFX and cinematic camera overhaul. The UI branches waited for his approval to merge; he gave it on 2026-11-29, for `ui-overhaul-2` and everything built under it ([[Decision Log]]).

**Since 2026-11-29 the current pass is the advanced show-offs:** moves 5 to 8 redone from concrete references, a pilot move first, on the `showoff-advanced` branch. On 2026-11-30 Andrew played the pilot, the Meteor Dunk, and approved it as the production move; it is now move 6 on the branch, with the old move as a rollback. A temporary stopgap keeps the shared camera of the remaining moves out of the party's gate. Next are Tornado Handles, Galaxy Dribble and ASCENSION, each with its own choreography and camera: directions for them are proposed and wait for his choice. `main` is untouched until he approves the next merge. Its rules and where it stands: [[Advanced Show-Offs]].

**The UI polish list** (Andrew, 2026-11-30, to follow the advanced show-off pass: the SHOP and REWARDS buttons, CLAIM!, a launch sale, the desktop HUSS Power's place, the close button's X, Auto HUSS feedback, an effects and pop-ups switch, the SHOW OFF pad) is built on `ui-polish-2`, from `showoff-advanced`. He answered its five questions on 2026-12-01 (the sale stays off until real products exist; on a desktop HUSS Power goes above UPGRADES; one pop-ups switch with a cap on the floating words; the menu's order and the pad's clean ring as built) and approved it the same day. It goes into `showoff-advanced`, where the other workstreams meet, and reaches `main` with the advanced show-offs when he approves those ([[Decision Log]], [[HUD and Panels]]).

**The first-time tutorial** is next in line with the UI polish and progression fixes that follow the advanced show-offs: on 2026-11-30 Andrew said its overhaul *"we cannot keep pushing back indefinitely"* ([[Decision Log]]). He approved a learn-by-doing design on 2026-12-01; the same day it was built as a prototype on `tutorial-overhaul` and run by script in Studio. It is not on `main`, and it waits for his review, then a watched test with three to five new players ([[First-Time Tutorial]]).

The VFX and SFX overhaul is worked on `vfx-sfx` (from `ui-proportions`). His order: the core HUSS first (the ball, the breath, a stronger third beat, sustained HUSSing as rhythm, an original vocal HUSS to try), then energy feedback without intrusive messages, SHOW OFF effects with each move's own personality, a crowd that chants together, music that steps back and builds, payout and milestone sound, and settings for volume and Reduce Effects; a lab to audition it all live, since sound cannot be recorded here ([[Sound System]]). Reactive music comes later.

After the venue audio pass (`venue-audio`), Andrew reopened the interface on 2026-11-25 with **UI Overhaul 2.0**, worked on `ui-overhaul-2` (from `venue-audio`): Glaze for the gameplay HUD, Foil for the Basketballs collection, each major menu its own interface, original illustrations for the balls and moves; gameplay, economy, audio, VFX and animations unchanged; the current UI kept as the fallback and compared in the [[UI Lab]]. The plan and what is open: [[UI Overhaul 2]].

## What the phase is allowed to use

> [!todo] Planned
> Named by Andrew for this phase; none of it is set up yet.

- **Blender, driven through Blender MCP**, for original models, rigs and animation. See [[Blender Asset Pipeline]].
- **Original animations and custom assets** in place of the procedural ones. See the [[Animation Bible]].
- **Substantial UI, VFX and SFX improvements**, following the references in [[UI References]].

## Where each priority stands today

> [!success] Implemented (on `main`; the overhaul's branches were merged on 2026-11-29)
> Almost everything visible in the game is generated by code. Details are in the notes linked above. The merge put each piece on `main`; it was not a review of each. What Andrew has not yet looked at or heard is listed in [[Verification Status]].

1. **SHOW OFF:** eight moves. Seven are hand-written functions of time that pose an R15 avatar and fly the ball, with a shared scripted camera path. **One, the Windmill Dunk, is animated in Blender** with its own camera, effects and sounds on its own timeline: phase 1 of the overhaul, built on `visual-overhaul` on 2026-11-23, reviewed by Andrew that day ([[Decision Log]]) and on `main` since 2026-11-29. Letterbox and a payout card for all. (On `showoff-advanced`, not merged, move 6 is also a Blender clip: [[Advanced Show-Offs]].)
2. **Crowd:** blocky figures made of anchored parts, posed by code. Since phase 1 they watch a show-off, react to it in five different ways as its shockwave reaches them, and HUSS on the performer's beats. The figures themselves are unchanged.
3. **HUSSING:** a stance and a pump layered over Roblox's default animations, a dribble, breath puffs. **Since 2026-11-24 (built on `visual-overhaul`, on `main` since 2026-11-29):** a whole-body crossover per tap, and moves 1 to 3 as choreography performed at run time ([[Performed Animation]]).
4. **UI, VFX, SFX:** a code-built HUD in a consistent style, one-shot effects from built-in particle textures, licensed library audio. **Since 2026-11-24 (built on `ui-overhaul`, then UI Overhaul 2.0 on `ui-overhaul-2`; on `main` since 2026-11-29):** a design system, an original icon atlas, a rebuilt HUD, restyled panels and announcement cards, and a UI lab ([[UI Design System]], [[UI Lab]], [[UI Overhaul 2]]). **Built on `vfx-sfx` and `venue-audio`, on `main` since 2026-11-29, and still waiting for Andrew's ear ([[Verification Status]]):** a sound system of layered cues, three buses and a replaceable voice; a HUSS that builds with momentum; the crowd's chant; each move's own sounds; volume and Reduce Effects settings; a sound lab ([[Sound System]]).
5. **Environment:** a town of about three thousand parts built from primitives at server start.

## Rules for the phase

- The first pass set up documentation. Phase 1 (Andrew's brief of 2026-11-23, in [[Decision Log]]) replaced one move and what surrounds it, and nothing else.
- Keep the working game working. Replace one thing at a time and keep the old path until the new one is verified in Studio. See [[Evaluation Criteria]].
- Gameplay numbers do not change as a side effect of visual work. If timing changes (a longer move, for example), check [[Balancing]].
- Record every decision in [[Decision Log]] and every test in [[Playtest Log]].
- **Since Andrew's review:** animation work is done in the [[Animation Lab]], in short iterations judged from full-speed recordings with a fixed camera and the effects off. No full regression runs unless progression, saving or the economy could be affected. Old versions stay as fallbacks. A branch is merged into `main` only when he says so: he did for `visual-overhaul` and everything built on it on 2026-11-29; `showoff-advanced` waits for his next approval.

## Not in this phase

New venues, new progression systems, fast travel, and monetization changes. They are noted where relevant but are not being worked on.
