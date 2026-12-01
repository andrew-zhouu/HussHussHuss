---
area: ui-vfx-sfx
status: planned
updated: 2026-12-01
sources:
  - StarterPlayerScripts/Client/UI/Onboarding.luau
  - StarterPlayerScripts/Client/UI/Intro.luau
  - StarterPlayerScripts/Client/ShowOffController.luau
  - StarterPlayerScripts/Client/Shows/BasicCrossover.luau
  - StarterPlayerScripts/Client/UI/Results.luau
  - ServerScriptService/Server/HussService.luau
  - ReplicatedStorage/Shared/Config.luau
---
# First-Time Tutorial

A redesign of a new player's first half minute: the opening, HUSS, the way to the stage, the first SHOW OFF and its payout, the first upgrade. What the game does today is in [[HUD and Panels]] (First session).

> [!todo] Planned: approved by Andrew on 2026-12-01, being built on `tutorial-overhaul`, not built yet
> He approved the learn-by-doing direction with clarifications, and added the same day that the player is guided to the pad from the moment a show-off is possible ([[Decision Log]]). *"I want the tutorial to feel almost invisible."* A working prototype comes first; before his final approval it is watched with three to five people who have never played. Until this note says otherwise, nothing below is in the game. The proposal he read, the audit's captures and the research notes are kept outside Git, in the `review/tutorial/` folder of the working copy the design was made in.

## What the audit found

Measured in Studio on 2026-11-30 on a new profile, with a scripted player ([[Playtest Log]]). The tutorial works and a player who never hesitates is through it in about the half minute the brief asks for. Its length is not the problem; what those seconds show and say is:

- **Everything at once.** The whole HUD is on screen from the first second, the training tray included, and the instruction is one pill among it. On a phone the hint, the tray and the energy bar cover the character.
- **Guidance that leaves, or hides.** The walk hint goes after `WALK_HINT_SECONDS` ([Onboarding.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Onboarding.luau)), and the marker's words over the stage are behind the HUD's top-centre module on a desktop.
- **The payoff is filmed from far away, then covered.** The first move's three HUSS beats ([BasicCrossover.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Shows/BasicCrossover.luau)) all fall in the shared camera's far shot, because the front view holds until the HUSS takes over (`frontUntil` in `cameraFor`, [ShowOffController.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/ShowOffController.luau)). The close shot of the crowd HUSSing back begins after the last beat, and the first show-off's card ([Results.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Results.luau)) then stands over the performer for its whole hold.
- **Words that do not fit:** see [[Known Issues]].
- **No skip,** and no way to see the instructions again.

## The design as approved

> [!todo] Planned
> **The player learns the loop by playing it, with control from the first frame:** HUSS, energy ready, GO SHOW OFF!, the highlighted stage, SHOW OFF, the crowd's reaction, the HUSS Power. One action is emphasised at a time and its words stand on it. Nothing is blocked, nothing is a sentence, and the celebration is the crowd.

- **The opening:** the three lines of [Intro.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Intro.luau) over the live game while the camera eases from a wide view behind the player into the play camera. He is in the picture and can HUSS or walk throughout; the first input sends the camera home.
- **The HUD:** HUSS, SHOW OFF and the energy bar are always there. Everything else arrives in its final place when it first has a use (HUSS Power and the title as the first show-off starts, UPGRADES when something can be bought, BALLS and MOVES with the first upgrade, the menus and the goal after the second payout or when the player walks off down the street), and nothing already on screen moves.
- **HUSS:** a hand and a short label on the HUSS button, for the input in use; nothing drawn over the character.
- **GO SHOW OFF!:** from the moment the player has the game's own minimum for a show-off (the server's rule; a full tank is not waited for), one chip carries the words and an arrow. It stands over the pad while the pad is in view, holds to the screen's edge pointing at it when it is not, and is drawn in the HUD's layer so no HUD piece hides it. The pad pulses. It stays until the player is on the pad and comes back if they leave. The server's first step ends at the same minimum (`HussService.apply`).
- **On the pad:** the chip docks beside SHOW OFF.
- **The first show:** the shared camera's three shots, re-timed for a player's first show-off so the close shot holds his three HUSSes and the crowd HUSSing back; an eased return.
- **The payout:** no card. The amount flies into the HUSS Power counter with a first-time accent, the converts still HUSSing in view ([[Reward Feedback]]). The breakdown stays behind the receipt's plus.
- **Spending:** when the player can afford an upgrade, UPGRADES arrives with its words and one card is marked as the place to start. A first show-off at the minimum pays less than the cheapest upgrade, so until then the tutorial simply leads round the loop again.
- **The end:** the title plate's next title is marked as the next goal for a few seconds. The closing LOCKED IN. banner is gone.
- **Skip:** a pill, one press, no confirmation; the server marks the tutorial done and nothing else; never shown again; HOW TO PLAY in SETTINGS.
- **Late hints** only for a player who stalls, once, for their input.

It changes no gameplay number and grants nothing. The server's five steps (`Config.Tutorial` in [Config.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Config.luau)) keep their meaning, so saved players are untouched.

## Open questions

> [!question] Open questions
> - **How good is a first show-off at the minimum?** By the game's formulas a new player who goes the moment the chip appears inspires one of the party's crowd and earns less than the cheapest upgrade; with a full tank it is five, and enough for two upgrades. Andrew asked for guidance from the minimum; whether that small first show-off is what he wants as the first payoff is his to say once he has seen both in footage. A price or threshold change would belong to the progression work ([[Balancing]]).
> - **Whether a new player understands it:** to be watched with three to five people who have never played, before his final approval.
> - **The onboarding funnel** can be read only in a published game ([[Decision Log]]: publishing is his call).
> - **Words on SHOW OFF's own tab** (GO TO A STAGE) beside the chip's GO SHOW OFF!: one of the two may go once both are seen together.

> [!warning] Unverified
> The audit's times are a scripted player's, who neither reads nor hesitates. Nobody new to the game has been watched playing it. Nothing ran on a real phone or with a gamepad, and the sound was not heard ([[Verification Status]]).

## Sources

Each was read on 2026-11-30 and re-checked against its page.

- [Andersen et al., CHI 2012](https://grail.cs.washington.edu/projects/game-abtesting/chi2012/chi2012.pdf): in a randomised test on more than 45,000 players, tutorials helped only the complex game of three, and blocking other input helped none. Web games of 2010 to 2012, mostly adults.
- [Roblox: Onboarding techniques](https://create.roblox.com/docs/production/game-design/onboarding-techniques): show rather than write, keep a hint until its step is done, teach each thing at first use, time late hints from when most players finish.
- [Roblox: Onboarding](https://create.roblox.com/docs/production/game-design/onboarding), [Retention](https://create.roblox.com/docs/production/analytics/retention), [Discovery](https://create.roblox.com/docs/discovery): end on a designed joyful moment; first-session signals (play-through, first play bounce) feed discovery.
- [Roblox: Design for Roblox](https://create.roblox.com/docs/production/game-design/design-for-roblox): most users are on mobile; keep tutorials short and visual.
- [Roblox: Funnel events](https://create.roblox.com/docs/production/analytics/funnel-events): onboarding steps as a one-time funnel, from the server, in published games only.
- [Roblox: Cross-platform](https://create.roblox.com/docs/projects/cross-platform), [Accessibility](https://create.roblox.com/docs/production/publishing/accessibility): the right glyph for the input in use; honour Reduce Motion.
- [Roblox Q3 2026 shareholder letter](https://s27.q4cdn.com/984876518/files/content_files/Q3-2026-Earnings-Shareholder-Letter.pdf): the age mix of age-checked users, about seven in ten under 18.
- [George Fan at GDC 2012, as reported](https://www.gamedeveloper.com/design/gdc-2012-10-tutorial-tips-from-i-plants-vs-zombies-i-creator-george-fan): few words on screen, do it once, messages only for players doing it wrong. One designer's rules.
- [Celia Hodent, GDC 2016](https://celiahodent.com/gamers-brain-ux-onboarding/): few new things at once; no punishing states while learning.
- [NN/g on coach marks](https://www.nngroup.com/articles/mobile-instructional-overlay/), [mobile tutorials](https://www.nngroup.com/articles/mobile-tutorials/), [children](https://www.nngroup.com/articles/childrens-websites-usability-issues/), [teens](https://www.nngroup.com/articles/usability-of-websites-for-teenagers/): one hint at a time; skippers of a simple app's tutorial did as well; children and teens skip instructions. Websites and apps, not games.
- [Apple HIG: Onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding), [Onboarding for games](https://developer.apple.com/app-store/onboarding-for-games/): quick and optional; after a skip never again, but easy to find.
- [Kao et al., CHI 2024](https://spiral.imperial.ac.uk/entities/publication/253c32f5-d124-4a23-88b5-9aaaf114608d): feedback tied to the player's own success motivated; making it bigger did not. Abstract only.

Not found: Roblox guidance on skipping; measured skip rates or what skippers miss; a measured time to first reward; a primary source for Roblox's device mix. Not done: other simulators' first minutes were not watched or played.

## Related

- [[HUD and Panels]] · [[Reward Feedback]] · [[Show-Off Cinematics]] · [[Crowd Choreography]]
- [[Core Loop]] · [[Game Vision]] · [[Development Priorities]]
- [[Known Issues]] · [[Playtest Log]] · [[Decision Log]]
