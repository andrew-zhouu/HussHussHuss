---
area: ui-vfx-sfx
status: idea
updated: 2026-11-30
sources:
  - StarterPlayerScripts/Client/UI/Onboarding.luau
  - StarterPlayerScripts/Client/UI/Intro.luau
  - StarterPlayerScripts/Client/ShowOffController.luau
  - StarterPlayerScripts/Client/Shows/BasicCrossover.luau
  - StarterPlayerScripts/Client/UI/Results.luau
  - ReplicatedStorage/Shared/Config.luau
---
# First-Time Tutorial

A redesign of a new player's first half minute: the opening, HUSS, the walk, the first SHOW OFF and its payout, the first upgrade. **Nothing in this note is built.** What the game does today is in [[HUD and Panels]] (First session).

> [!tip] Idea: proposed on 2026-11-30, waiting for Andrew's decisions
> Andrew's brief: *"Fable-led, research-backed tutorial overhaul. Approximately 30 seconds, intuitive and skippable. High-quality first HUSS → SHOW OFF → reward experience. Assumptions-first design approval and carefully justified UX decisions."* This is the design phase he asked for ([[Decision Log]]). The full proposal (`PROPOSAL.md`), the audit's captures and recordings and the research notes are kept outside Git, in the `review/tutorial/` folder of the working copy the design was made in.

## What the audit found

Measured in Studio on 2026-11-30 on a new profile, with a scripted player ([[Playtest Log]]). The tutorial works and a player who never hesitates is through it in about the half minute the brief asks for. Its length is not the problem; what those seconds show and say is:

- **Everything at once.** The whole HUD is on screen from the first second, the training tray included, and the instruction is one pill among it. On a phone the hint, the tray and the energy bar cover the character.
- **Guidance that leaves, or hides.** The walk hint goes after `WALK_HINT_SECONDS` ([Onboarding.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Onboarding.luau)), and the marker's words over the stage are behind the HUD's top-centre module on a desktop.
- **The payoff is filmed from far away, then covered.** The first move's three HUSS beats ([BasicCrossover.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Shows/BasicCrossover.luau)) all fall in the shared camera's far shot, because the front view holds until the HUSS takes over (`frontUntil` in `cameraFor`, [ShowOffController.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/ShowOffController.luau)). The close shot of the crowd HUSSing back begins after the last beat, and the first show-off's card ([Results.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Results.luau)) then stands over the performer for its whole hold.
- **Words that do not fit:** see [[Known Issues]].
- **No skip,** and no way to see the instructions again.

## The proposal in brief

> [!tip] Idea
> **The first half minute is the joke, played by the player:** alone on the court, across the street into the party, and the party stops and some of them copy him. One thing is live at a time and the instruction is on that thing. Nothing is blocked, nothing is a sentence, and the celebration is the crowd.

- **Opening:** the three lines of [Intro.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Intro.luau) over the live world while the camera pulls back from the party to the court; the first input starts play.
- **HUSS:** only HUSS and the energy bar on screen, a label for the input in use (tap, click, or the trigger's glyph), the player lit and uncovered.
- **Full, and the walk:** SHOW OFF arrives when the tank fills; a trail of light on the ground leads to the stage and stays until the player is there; no words over the game.
- **The first show:** the same three shots, re-timed for a player's first show-off so the close shot covers his three HUSSes and the crowd HUSSing back.
- **The payout:** no card; the amount flies into the HUSS Power counter, which appears as it lands, with the converts still HUSSing in view ([[Reward Feedback]]'s ordinary payout). The breakdown stays behind the receipt's plus.
- **The first upgrade:** UPGRADES arrives when there is something to buy, one card is marked as the place to start, and a closing line names the next goal.
- **The rest of the HUD** arrives in steps over the next two loops, each piece when it first has a use, with a time limit so nothing stays hidden.
- **Skip:** a small pill, one press, no confirmation; the server marks the tutorial done; never shown again; a HOW TO PLAY card in SETTINGS. A skipper keeps the reminders the game already gives after the tutorial (SHOW OFF's tab, the marker, the bubbles).
- **Late hints** only for a player who stalls, once, for their input.

It changes no gameplay number, and the server's five steps (`Config.Tutorial` in [Config.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Config.luau)) keep their meaning, so saved players are untouched. New work would be on the client, plus one server request for the skip and the onboarding funnel's events.

## Open questions

> [!question] Open questions (Andrew's to decide)
> 1. **How it teaches:** learning by doing with a staged HUD (proposed), guiding by hand with blocked input, or today's full HUD tidied.
> 2. **The first payout:** without the card (proposed). This would change the rule of 2026-11-24 that the first show-off has one ([[Decision Log]]).
> 3. **The first show-off's camera:** re-timed for the first show-off (proposed, behind a switch, shown as Roblox footage first) or left as it is.
> 4. **The opening:** over the live world (proposed), the black card shortened, or none.
> 5. **Skip:** one press with HOW TO PLAY in SETTINGS (proposed), a confirmation, or SETTINGS only.
> 6. **What arrives after the tutorial:** in steps (proposed) or all at the first upgrade, as today.
> 7. **The words,** the closing line above all: LOCKED IN. already names the full training meter, a rank and the rebirth.
> 8. **Proof that it is intuitive:** a few people who have never seen the game, watched while they play the first minute, before the build is approved.
>
> Also open: whether to publish a private test build to read the onboarding funnel, which cannot be read in Studio; and which upgrade is marked as the place to start, which depends on what is decided about the capacity trap ([[Decision Log]], 2026-11-30; [[Balancing]]).

> [!warning] Unverified
> The times are a scripted player's, who neither reads nor hesitates. Nobody new to the game has been watched playing it. Nothing ran on a real phone or with a gamepad, and the sound was not heard ([[Verification Status]]).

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
