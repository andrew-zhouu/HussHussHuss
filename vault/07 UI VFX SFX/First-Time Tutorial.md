---
area: ui-vfx-sfx
status: mixed
updated: 2026-12-01
sources:
  - StarterPlayerScripts/Client/UI/Onboarding.luau
  - StarterPlayerScripts/Client/UI/Reveal.luau
  - StarterPlayerScripts/Client/UI/Guide.luau
  - StarterPlayerScripts/Client/UI/TutorialSkip.luau
  - StarterPlayerScripts/Client/UI/HowToPlay.luau
  - StarterPlayerScripts/Client/UI/Intro.luau
  - StarterPlayerScripts/Client/UI/Hud.luau
  - StarterPlayerScripts/Client/UI/Payout.luau
  - StarterPlayerScripts/Client/UI/Results.luau
  - StarterPlayerScripts/Client/ShowOffController.luau
  - StarterPlayerScripts/Client/Shows/BasicCrossover.luau
  - ServerScriptService/Server/TutorialService.luau
  - ServerScriptService/Server/HussService.luau
  - ReplicatedStorage/Shared/Config.luau
---
# First-Time Tutorial

A redesign of a new player's first half minute: the opening, HUSS, the way to the stage, the first SHOW OFF and its payout, the first upgrade. What the game on `main` does is in [[HUD and Panels]] (First session).

> [!todo] Built on `tutorial-overhaul`, not on `main` (2026-12-01): a prototype
> Andrew approved the learn-by-doing direction on 2026-12-01, and added the same day that the player is guided to the pad from the moment a show-off is possible ([[Decision Log]]). *"I want the tutorial to feel almost invisible."* The prototype below is built on the branch `tutorial-overhaul` (from `showoff-advanced` at bb6a879). It is not merged, Andrew has not seen it, and no person has played it: it was run by a script in Studio ([[Playtest Log]], [[Verification Status]]). He reviews it next; before his final approval three to five people who have never played are to be watched playing it. The proposal he read, the audit's captures, the build spec and the research notes are kept outside Git, in the `review/tutorial/` folder of the working copy it was made in.

> [!todo] Release change on `rc-firstshow` (from `release-candidate`, 2026-12-01): the first show-off waits for a full bar
> Andrew's final direction for the first SHOW OFF ([[Decision Log]], 2026-12-01): a spectacular first payout; encourage a full Energy bar, allow an earlier SHOW OFF. The guidance now asks for a full tank (the FILL phase below) and the first payout's accent is stronger. Tested by a script in Studio only ([[Playtest Log]], 2026-12-01); not merged into `release-candidate`.

## What the audit found

Measured in Studio on 2026-11-30 on a new profile, with a scripted player ([[Playtest Log]]), on the tutorial that `main` and `showoff-advanced` still have. The tutorial works and a player who never hesitates is through it in about the half minute the brief asks for. Its length is not the problem; what those seconds show and say is:

- **Everything at once.** The whole HUD is on screen from the first second, the training tray included, and the instruction is one pill among it. On a phone the hint, the tray and the energy bar cover the character.
- **Guidance that leaves, or hides.** The walk hint goes after `WALK_HINT_SECONDS` ([Onboarding.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Onboarding.luau)), and the marker's words over the stage are behind the HUD's top-centre module on a desktop.
- **The payoff is filmed from far away, then covered.** The first move's three HUSS beats ([BasicCrossover.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Shows/BasicCrossover.luau)) all fall in the shared camera's far shot, because the front view holds until the HUSS takes over (`frontUntil` in `cameraFor`, [ShowOffController.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/ShowOffController.luau)). The close shot of the crowd HUSSing back begins after the last beat, and the first show-off's card ([Results.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Results.luau)) then stands over the performer for its whole hold.
- **Words that do not fit:** see [[Known Issues]].
- **No skip,** and no way to see the instructions again.

## What is built

> [!todo] Built on `tutorial-overhaul`, not on `main` (2026-12-01)
> **The player learns the loop by playing it, with control from the first frame:** HUSS, energy ready, GO SHOW OFF!, the highlighted stage, SHOW OFF, the crowd's reaction, the HUSS Power. One action is emphasised at a time and its words stand on it. Nothing is blocked, nothing is a sentence, and the celebration is the crowd. Everything in this section is on the branch only; how it was tested is in [[Playtest Log]] (2026-12-01).

It changes no gameplay number and grants nothing. The server's five steps (`Config.Tutorial` in [Config.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Config.luau)) keep their meaning, so saved players are untouched; only the moment the first step ends has moved (the server, below). Links to files new on the branch resolve on GitHub only once it is merged.

### The opening

[Intro.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Intro.luau), on a first join only. There is no black card: the three lines (IN THIS TOWN... / EVERYONE'S OUT PARTYING. / EXCEPT ME.) come one at a time in the sky band at the top of the screen, over the live game, while the camera eases from a wide, nearly level view behind the player into the play camera. A pool of light on the court and a light on him keep him readable from the wide view until his first HUSS turns the HUSS light on. Nothing in it takes or blocks input:

- a HUSS does not cancel it; the ease runs on and the camera is home sooner;
- a step, or a turn of the camera, brings the camera home quickly;
- the lines keep their own schedule either way, and `Intro.finish()` ends them at once (the tutorial calls it as the guide's chip arrives);
- with REDUCE EFFECTS or Roblox's Reduce Motion there is no camera move: the lines fade in and out over the play camera.

`Intro.replay()` plays it again for the lab.

### The HUD's arrival

[Reveal.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Reveal.luau) decides what of the HUD is on screen; [Onboarding.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Onboarding.luau) decides when (`arrivals`). HUSS, SHOW OFF and the energy bar are never hidden. A hidden piece is made invisible and a transparent placeholder of the same size, order and place stands in its cell, so nothing already on screen moves when it arrives. The HUD builds its buttons again when the look, device or layout changes, so the pieces are found again every frame.

| Piece | Arrives |
| --- | --- |
| HUSS Power and the title | As the first show-off starts, so the payout has somewhere to fly |
| The training tray and the edge glow | After the first show-off; until then the tray says nothing (`Hud.quietTraining`) |
| UPGRADES | The first time something can be bought after a show-off, when no cinematic or payout is on |
| BALLS and MOVES | With the first upgrade (the tutorial's DONE), one after the other |
| The other menu buttons, the goal card, REWARDS' bubble and note | With the first payout that lands after the tutorial is done, or as soon as the player is out on the street; at once on a later join or a skip (`Reveal.menuShown()`, which `VenueUI` and `Rewards` now ask) |

What arrived when is not saved: a returning player whose tutorial is done sees the whole HUD.

### The phases and the words

`Onboarding.luau` works out a phase from the game's state on every refresh, each with exactly one emphasised action:

| Phase | When | What says so |
| --- | --- | --- |
| HUSS | Below the show-off minimum, no show-off yet | A hand and a soft ring on HUSS (on a gamepad the button pulses instead), and the words for the input in use |
| FILL | From the minimum until the tank is full, no show-off yet | The same hand and ring, and FILL THE BAR! (`rc-firstshow`) |
| GO | Full, not on a stage | The guide's chip, GO SHOW OFF!, and the pad's pulse |
| SHOW | Full, on a stage | The chip docks beside SHOW OFF |
| show, reward | The cinematic, then the payout landing | Nothing |
| SPEND | After a show-off, something affordable | UPGRADES, just arrived, with its words; START HERE on one card in its window, in both looks |
| REFILL | After a show-off, nothing affordable, not full | HUSS again, FILL THE BAR!: the tutorial leads round the loop until something can be bought |
| END | The first upgrade bought | NEXT GOAL: and the next title's name near the title plate, for a few seconds, once, kept clear of the payout's receipt |

"The minimum" is the server's own rule: `derived.showMin` where the game provides it, else the capacity times `Config.SHOWOFF_MIN_FRACTION`. "Full" is the energy bar's own FULL! (`Onboarding.FULL` of the capacity). On `rc-firstshow` GO waits for a full tank, but SHOW OFF works from the minimum as always and nothing is blocked: a player who presses SHOW OFF away from a stage while eligible is given GO at once (the press tracks the best stage, `Hud.onGuideToStage`; a press below the minimum, a stray tap beside HUSS, is let go and changes nothing), and one who walks onto the pad early sees FILL THE BAR! while SHOW OFF itself shows its payout and can be pressed. The tutorial carries on from either. GO and SHOW also wait out `Config.SHOWOFF_COOLDOWN` after a show-off, so the player is never told to press while the server would refuse.

The words are Glaze tags docked beside the control they are about, never drawn over the character. A player who stalls gets one late hint per phase for their input (`Onboarding.STALL`); the wait counts from the last HUSS or step, so a player who is HUSSing never gets the move hint. While the chip says GO SHOW OFF!, or the words FILL THE BAR!, SHOW OFF's own away tab says nothing (`Hud.quietAwayTab`), so the instruction is not said twice or contradicted by GO TO A STAGE. Nothing of the tutorial shows during a show-off, a payout, or while a window is open (except START HERE).

Gone from the old tutorial: the hint line, the walk hint that expired, the closing LOCKED IN. banner, the BillboardGui marker and the emoji arrow.

### The guide

[Guide.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Guide.luau): one chip and one pulse, as Andrew asked for the simplest combination. The chip is drawn in the HUD's own layer, placed every frame from the target's place on screen, so no HUD piece hides its words. It has three states:

- **over:** the target is in view and in free space; the chip stands over it, its arrow down;
- **edge:** the target is off screen, behind the camera or under a HUD piece; the chip holds to the nearest free point inside the screen's margin, its arrow turned to the target;
- **dock:** beside a button (SHOW OFF, once the player is on the pad).

"Free" is read live: inside the safe area less a margin, outside every visible HUD piece, Roblox's own controls (`Layout.ROBLOX`) and the character's box on screen. From beside or behind the party's lot the chip aims at the gate, because the lot's walls block a straight walk. The pad's pulse is a ring of client-side parts in `ClientFX` that swells from the stage's rim; it holds still with REDUCE EFFECTS, and it cannot be seen from the court, where the front wall and gate hide the pad.

After the tutorial the game's existing reminders (the best stage with a full tank, TRAIN, a tracked venue or zone) are drawn by the same chip in a quieter, smaller form that never pulses, in place of the old BillboardGui marker.

**NEXT GOAL: LOCK IN** (on `rc-fixes` since 2026-12-01, after the release test found the red ! the only cue): after the tutorial, while a LOCK IN is ready and not taken, the END tag's kind of words say NEXT GOAL: LOCK IN beside the LOCK IN button (toward the middle of the screen first; on a tablet, where the menu grid leaves no room beside the button, beside the whole menu; nowhere if neither is free of the HUD). Not during a show-off, the payout, a card that holds the centre or an open window (`lockInGoal` in [Onboarding.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Onboarding.luau)). The LOCK IN READY! banner that goes with it is in [[HUD and Panels]]. Seen in Studio on the desktop, phone and tablet presets ([[Playtest Log]]).

### The first show-off and its payout

- **The camera** ([ShowOffController.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/ShowOffController.luau)): for the performer's own first show-off (`result.firstShow`, from the server) the shared camera's cuts are taken from the move's beats (`ShowOffController.FIRST_CUTS`, chosen by `firstCuts`). The default, `two`, holds the front shot until he has stood up and makes one cut to the close over-the-shoulder shot, which then holds his three HUSSes and the crowd HUSSing back. `beats`, the three-shot timing, is kept to compare. After a first show-off the camera eases home instead of cutting. Every other show-off is unchanged. See [[Show-Off Cinematics]].
- **The payout** ([Payout.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Payout.luau), [Results.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Results.luau)): no card. The ordinary fly-in with a first-time accent: a FIRST SHOW OFF! tag over the amount, the new hussers as its one part, the fanfare and the crowd's erupt cue, more sparks and a larger burst on the counter. `Results.busy()` stays true until the amount has landed, so the tutorial and the announcements wait for it. The breakdown stays behind the receipt's plus. On `rc-firstshow` the accent is stronger: the amount is drawn larger (`FIRST_SIZE`, with its parts lower under it, `FIRST_PARTS_ROOM`), a full tank adds FULL SEND as a second part beside the new hussers (the reward for FILL THE BAR!), and the counter counts up for twice as long. See [[Reward Feedback]].

### Skip and HOW TO PLAY

- **SKIP TUTORIAL** ([TutorialSkip.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/TutorialSkip.luau)): a pill with a small gear beside it, standing where the menu buttons will later stand, away from HUSS, SHOW OFF, the screen's centre and the thumbstick. The gear opens SETTINGS before the menu has arrived. One press, no confirmation: a click or tap on the pill, or B held on a gamepad (a tap anywhere else still HUSSes). It hides during a cinematic and while a window is open. A skip clears every tutorial element and shows the whole HUD at once; after the tutorial is done only the gear stays, until the menu arrives.
- **HOW TO PLAY** ([HowToPlay.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/HowToPlay.luau)): a button in SETTINGS in both looks (under the code card in the Glaze window through `SettingsWindow.addFooter`; at the right end of the credit line in the classic settings, which have no room for another card) that opens a card of four short lines with icons and the keys or glyphs of the input in use, and GOT IT. It changes nothing in the profile.

### The server

- **[TutorialService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/TutorialService.luau)**, booted from `Main.server.luau`: the `skipTutorial` action (the profile's step becomes DONE if it is lower; nothing else changes, nothing is granted or taken) and the onboarding funnel: `AnalyticsService:LogOnboardingFunnelStepEvent` once per new player per step, six steps from joining to the first upgrade, read from the profile a few times a second, plus a custom event for a skip with the step it came at. It records only in a published game; in Studio it keeps a log of what would have been sent. See [[Data and Networking]].
- **[HussService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/HussService.luau):** the first step (HUSS to WALK) ended at the show-off minimum on `tutorial-overhaul`; on `rc-firstshow` it ends at a full tank again, with the guidance. A show-off from the HUSS step still moves the tutorial on to UPGRADE (`PartyService`), so a player who goes early skips nothing. The funnel's "Energy ready" step then means a full tank.

## Open questions

> [!question] Open questions
> - **Answered on 2026-12-01 ([[Decision Log]]):** the guidance asks for a full tank on `rc-firstshow`. **Still open:** how many new players fill the bar and how many go early; nobody new has been watched. The question as it stood: **How good is a first show-off at the minimum?** A new player who goes the moment the chip appears inspires one of the party's crowd and earns less than the cheapest upgrade, so the tutorial leads round the loop twice before anything can be bought ([[Playtest Log]], 2026-12-01). Guiding from the minimum was Andrew's instruction; whether that small first show-off is what he wants as the first payoff is his to say, with the progression work ([[Balancing]]). Two remedies were put to him on 2026-12-01; neither is built and they do not compete. From this work: GO SHOW OFF! waits until the show-off would pay for the cheapest upgrade, a rule on the client read from `Formulas.previewShow` ([Formulas.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Formulas.luau)), a few HUSSes later and with no game number changed. From the progression work: an easier first guest at the party (its `thresholdBase` in `Config.Venues`), so that more of the crowd answers a small show-off. Worked out from the game's formulas, not run: the first makes one loop of the two, the second makes the crowd answer, and together they do both.
> - **Whether a new player understands it:** to be watched with three to five people who have never played, before his final approval.
> - **The onboarding funnel** records only in a published game ([[Decision Log]]: publishing is his call).
> - **BALLS and MOVES together, or in the order of purchases:** they arrive together with the first upgrade; the progression session suggested following the purchases instead. His to choose once the new prices are decided.
> - **Whether the pad should be marked from the court:** its pulse cannot be seen from there; the chip carries GO SHOW OFF! until the pad comes into view ([[Known Issues]]).
> - **Integration with `ui-polish-2` and `progression-fixes`:** a trial merge on a throwaway branch built and ran ([[Playtest Log]]); the real integration waits for Andrew to tell the integration owner.

> [!warning] Unverified
> Every time measured is a scripted player's, who neither reads nor hesitates. Nobody new to the game has been watched playing it, and Andrew has not seen it. Nothing ran on a real phone, tablet or gamepad, the sound was not heard, and two players were never in one server ([[Verification Status]]).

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
