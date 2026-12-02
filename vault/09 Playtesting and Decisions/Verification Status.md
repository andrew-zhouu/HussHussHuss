---
area: playtesting
status: reference
updated: 2026-12-01
---
# Verification Status

The running answer to "do we actually know that works?". Update it whenever something moves from one list to the other. The evidence is in [[Playtest Log]].

## Verified

| What | How it was verified | When |
| --- | --- | --- |
| The whole loop from a fresh profile to the second venue | Scripted playtest with real taps, walking and remotes | 2026-11-23 |
| Show-off gating: a closed stage refuses, an open one pays | Scripted playtest and dev-link checks | 2026-11-23 |
| Venue and zone unlocks survive a real LOCK IN and a save and reload | Scripted playtest; in-memory store | 2026-11-23 |
| Training zones: plain on the street, bonus on the court, alley locked until OVERTIME, bonus drains on leaving, Auto-HUSS alone earns none | Scripted playtest and dev-link checks | 2026-11-23 |
| Pacing of a first run and of later runs | Offline simulator and in-engine simulator agree; scripted playtest within seconds of both at the first milestone | 2026-11-23 |
| Degenerate strategies lose to normal play | Simulator, `exploits` mode | 2026-11-23 |
| On `progression-fixes`: SHOW OFF's minimum on the driven tank leaves the reference timeline unchanged to the second, opens SHOW OFF at once for a tank bought ahead of Lung Power, and makes no strategy built on the minimum or on two-player cheering better than normal play ([[Balancing]]) | Simulator: `trap`, `exploits`, `compare`; the default output compared byte for byte with the one before the change | 2026-11-30 |
| When each ball and move unlocks, run by run, for the reference player and an assumed casual one, with the current prices and with a proposed set | Simulator, `pacing` mode ([[Playtest Log]]) | 2026-11-30 |
| The revised economy proposed on 2026-12-01 (the simulator's `ECONOMY` table, not in the game), projected against the game today for three assumed players: first LOCK IN, Meteor Dunk, ASCENSION, the last ball, the first ten minutes, rewards, cheers, stage camping and a converted venue's boost | Simulator only, `economy` mode; a projection, never played ([[Playtest Log]]) | 2026-12-01 |
| Andrew's seven checks on SHOW OFF's minimum (on `progression-fixes`): the server and the HUD agree to the point (refused and charging at 11, accepted and ready at 12 of a 639K tank); SHOW OFF ready with its payout on a nearly empty bar, seen in captures; FULL SEND still pays; cheering gains nothing from the lower minimum; Giant Lungs sets no trap; ordinary profiles as before; the rollback in place | Simulator (`trap`, `exploits`), two Studio playtests of 2026-12-01, `git grep` of the other branches ([[Playtest Log]]) | 2026-12-01 |
| On `progression-fixes`, in the game: every script compiles; the trap is there with the rollback on (a show-off refused at 1,200 of a 639K tank) and gone with it off (accepted; SHOW OFF reads ready); a profile whose Lung Capacity is not ahead is refused at 19% and accepted at 20% as before; the in-engine economy simulation gives the reference timeline to the second | A Studio playtest in its own window, driven through the Dev remote; console and interface read back ([[Playtest Log]]) | 2026-12-01 |
| On `rc-economy`, the economy of 2026-12-01 as applied: every script compiles; a fresh player's full first show-off turns 23 of the party's 42 with the easier crowd (17 without), then 26, 35 and 42; Street Ball and Spin Cycle bought after the second and third show-offs; the server refuses Inferno and Tornado Handles below LOCK IN 1 and sells them after a real LOCK IN; BALLS and MOVES show "LOCK IN n" in both looks; a reward after the LOCK IN does not move the LOCK IN bar; a HUSS on the stage is a quarter of one on the court (the rule since set off for the launch, `TOWN_HUSS_MULT` 1, not re-run in Studio). The simulator's times are projections | One Studio playtest through the dev link, captures, console; simulator `economy` ([[Playtest Log]]) | 2026-12-01 |
| Whole-venue lock-in at the club: lights, crowd, extras, signs | Studio capture and dev-link | 2026-11-23 |
| Players cannot leave the playable area at the roadworks and fences | Walked into them in a playtest | 2026-11-23 |
| Touch layout: menu and HUSS button do not overlap each other | Forced touch layout in Studio | 2026-11-23 |
| A fresh clone from GitHub rebuilds the identical game and it boots | File hashes; second Studio window | 2026-11-23 |
| Script cost of crowds and venue effects | `perf` command, Studio | 2026-11-23 |
| This vault opens in Obsidian from the tracked settings: properties, links, embeds, callouts, a table, a canvas, the templates | Captures of Obsidian with part of the window hidden; `tools/check_vault.py` for every link | 2026-11-23 |
| The vault is complete in Git, and the `visual-overhaul` branch builds the same game as `main` | Fresh clone from GitHub: vault check, file hashes of both builds | 2026-11-23 |
| A pose made in Blender is the same pose on a Roblox avatar: joints, pelvis travel, ball in hand | Part positions read back in Studio and compared with Blender; the game's `pose` command | 2026-11-23 |
| The animation pipeline rebuilds a move from the repository with one headless Blender command | Ran it | 2026-11-23 |
| The Windmill Dunk sequence plays end to end at both venues: the authored move, its five-shot camera, its effects, the reward order afterwards | Real server-driven show-offs in Studio, recorded and cut into frames; single frozen frames | 2026-11-23 |
| The crowd watches a show-off, reacts in different ways as the shockwave reaches each row, and HUSSes on the performer's beats | Studio recordings from the cinematic and from a camera on the stage | 2026-11-23 |
| A spectator sees the whole Windmill Dunk in frame; old and new compared from the same camera | Studio recording with a placed camera, `clips off` for the old one | 2026-11-23 |
| All eight moves and the simulated-spectator path still run after the crowd, effects and announcement changes | Played each through the dev link; Studio console clean | 2026-11-23 |
| Files routed to Git LFS reach GitHub and come back intact | The Windmill Dunk's `.blend` and `.fbx`: same hashes in a fresh clone | 2026-11-23 |
| The Windmill Dunk commit rebuilds from GitHub: the same place file, and the same clip from Blender | Fresh clone: file hashes, a headless Blender run | 2026-11-23 |
| The whole loop from a fresh profile to the second venue and a LOCK IN still passes with the animation work in place | Scripted playtest on the final build | 2026-11-23 |
| The new HUSS and moves 1 to 3 run without script errors in the lab and in the game, keep hands on the ball and feet on the floor, play mirrored, and hand over to the HUSS | Frames from full-speed Studio recordings, read by the assistant | 2026-11-24 |
| The same on Roblox's default blocky avatar (Basic Crossover and HUSS only) | The same | 2026-11-24 |
| The UI overhaul draws every HUD element, panel, rewards tab, card and announcement without script errors, on emulated desktop and phone screens (and the HUD on a tablet) | [[UI Lab]] stills from Studio recordings, read by the assistant; before-and-after pairs | 2026-11-24 |
| Buying through the new panels: upgrades one at a time and as many as affordable, a ball, equipping moves; unaffordable items refused | Dev-link clicks on the real buttons, power and ownership read back | 2026-11-24 |
| The layout pass: no HUD piece overlaps another, or Roblox's top bar, player list, jump button, thumbstick or notches, on emulated desktop, laptop, tablet, phone and console | The lab's overlap check | 2026-11-24 |
| The menu takes a seventh button without anything else moving | `stress on` on five emulated devices | 2026-11-24 |
| After the layout pass: menu buttons, buying, SHOW OFF (a real show-off on a stage; guidance away from one), the tutorial's pointer | Dev-link presses, state read back, stills | 2026-11-24 |
| The hybrid layouts (Split, Shelf, Inset) and Rail: no HUD piece overlaps another or Roblox's controls on six emulated screens (the small 16:9 phone included), for a fresh profile and a late one with five boosts | `tools/uilab/matrix.sh` | 2026-11-24 |
| The hybrid menu: all nine buttons open their panel; SHOP, SETTINGS and CODES open their tab of REWARDS | Dev-link presses; the selected tab read back | 2026-11-24 |
| HUSS and SHOW OFF feedback keeps its proportions at the hybrid's desktop size | A recording at 15 frames a second, cut into a sheet | 2026-11-24 |
| An ordinary show-off pays out without a card: the amount flies into the counter, which counts up from the value it held through the move; the receipt opens the breakdown. Milestones (a real 1K record) get the card, the counter counting with it ([[Reward Feedback]]) | Real show-offs in Studio, recorded at full speed and read as frame sheets; sample payouts | 2026-11-24 |
| Announcements earned by a show-off wait for its payout to land, then come one at a time, without two banners drawn over each other | A recording of a show-off with a rank-up, a ball and a daily bonus sent during it | 2026-11-24 |
| The polish pass: the goal card in the top-right corner, the boosts under it, no overlaps for Split, Shelf, Inset and Rail on seven emulated screens with five boosts; the boosts give way when the right edge is made too short | `tools/uilab/matrix.sh`; stills; `sizes tile=204x130` | 2026-11-24 |
| Every menu and progression label shows at its full size on a desktop (15 and 24) | Measured in the running client | 2026-11-24 |
| The proportions pass: the bigger menu, the large horizontal progression tiles and the longer energy bar overlap nothing on seven emulated screens with five boosts, for Split, Shelf, Inset and Rail; the reward still lands in the counter | `tools/uilab/matrix.sh`; stills; a real show-off recorded | 2026-11-24 |
| The same with set C, the largest, as the desktop default; every menu and tile label at its full size | `tools/uilab/matrix.sh`; labels measured in the running client | 2026-11-24 |
| Set B as the final desktop default, with the progression stack 40 above the actions: no overlaps for Split on seven screens with every boost, 90 design pixels between the boosts and the stack on desktop | `tools/uilab/matrix.sh`; stills | 2026-11-24 |
| In a new game, refills and ordinary show-offs show no message or card (the bar's cue, the light payout); the tutorial still guides; milestones (venue unlock, major rank, a 1M record, the first whole crowd) still celebrate | The lab's popup recorder through real play in Studio, plus two sample payouts | 2026-11-24 |
| A new player's first session runs from joining through the first payout to the first upgrade, every tutorial step advancing, on a new profile at the `desktop` and `phone` presets and the real window; its steps timed ([[Playtest Log]]) | Scripted Studio playtests through the dev link, the lab's popup recorder, two recordings and stills. That it runs and how long it takes, not that a new player understands it | 2026-11-30 |
| The tutorial prototype on `tutorial-overhaul` ([[First-Time Tutorial]]; not on `main`): it compiles and runs without script errors from joining to the first upgrade for a player who goes at the show-off minimum (twice round the loop) and one who fills the tank first; GO and SHOW wait out the cooldown; the first show-off's `two` timing holds the three HUSSes in the close shot and eases home; the first payout lands with its accent, also after a skipped cinematic; the opening keeps its lines through a HUSS and a step; on the phone presets nothing of the tutorial covers the character and HUSS, SHOW OFF, the energy bar, UPGRADES and the counter never move as pieces arrive; a skip at eight moments sets the step to DONE and changes nothing else; the chip stays on screen and clear walking in from three directions; a later join gets the whole HUD; reduced effects hold everything still. That it runs, not that players understand it | Scripted Studio playtests through the dev link on new profiles, nobody at the controls; the popup recorder; the lab's read-outs; recordings read as frames ([[Playtest Log]]) | 2026-12-01 |
| The first SHOW OFF at a full bar on `rc-firstshow` ([[First-Time Tutorial]]; not merged): FILL THE BAR! from the minimum, GO SHOW OFF! and the pad's pulse at a full tank, on the Studio window and the `phone` preset; a player who presses SHOW OFF early is guided to the pad and one who walks there early can show off, and both reach the first upgrade; the first payout at a full tank lands with its larger amount and FULL SEND, START HERE and NEXT GOAL show. That it runs, not that players understand it | Scripted Studio playtests on new profiles through the dev link; two recordings at about 30 frames a second read as contact sheets ([[Playtest Log]]) | 2026-12-01 |
| The sound pass (`vfx-sfx`) runs without script errors; every layer of the HUSS, the chant and a show-off's sound fires when and as designed, and the voice starts within a frame of the bounce | The `fx` timelines, chant reads and voice-meter measurements in Studio; frame sheets of recordings ([[Sound System]]) | 2026-11-24 |
| The sound pass's script cost: about 1 to 2 ms per second of play for the HUSS's, under 0.5 for the crowd's | `fx perf`, Studio | 2026-11-24 |
| The recorded voice: both uploaded files load and play in Studio; each HUSS says the planned word of the take with its beat within a frame of the ball (first tap 1 ms off after the timing fix; held, -15 to +3 ms against the frame the bounce is seen); never two words sounding at once; the phrase-and-rest rule, mashing, interrupting and the tank filling behave as designed; without the files the HUSS stays unvoiced and the chant instrumental, with the reason in the output | `fx huss`, `sustain`, `build`, `mash`, `interrupt`, `fill`, `levels` timelines and readings in Studio at 15 fps ([[Playtest Log]]) | 2026-11-24 |
| The clear mix: the chant at +15.9 dB over the celebration at its words (+5.9 in the last pass); the moments fire at their set rates with cooldowns, priorities and the budget holding; repeated reactions vary; the fallback versions switch; under 1 ms per second for CrowdReact | `fx mask`, `fx dice`, `fx pop`, `fx listen`, `fx perf` in Studio ([[Playtest Log]]) | 2026-11-25 |
| The audience pass: the crowd answers on the impact and its voices start with the wave; the chant against the music went from about 13 dB under to about 3 to 5 dB under (before the mid cut) for a five-guest show-off; reactions follow the four tiers; the ovation fires once a streak; the previous mode turns them all off; confetti cannons, puffs and the tank-fill fountain fly as described; under 1 ms per second for CrowdReact | `fx watch`, `fx listen`, `fx perf`, Studio recordings ([[Playtest Log]]) | 2026-11-24 |
| The recorded chant: 3, 5, 7 or 8 crowd voices by crowd size, each at a different guest (31 to 87 studs from the camera), all eight locked in; one voice, speed only, drums only and the old text-to-speech chant all play; combined level grows about 3 dB from a few to everyone; ShowFeel 0.6 ms per second with a locked-in crowd chanting | `fx listen`, `fx perf` in Studio | 2026-11-24 |
| The venue audio pass (`venue-audio`) runs without script errors; each venue's new track keeps time with the server (its position reads a steady 45 to 70 ms behind, and no correction was needed once that is averaged), loops on bar lines, switches in the lab, gives way to the previous soundscape and back, and follows the Music volume | Dev link; the running client's audio nodes read in Studio ([[Playtest Log]]) | 2026-11-25 |
| How the venues' music carries: full range in the club, the highs gone through its entrance, only bass through its walls into the alley, the party faint and low from the court; walking in crossfades over the threshold without a jump | `fx venue meter`; a traced walk-in | 2026-11-25 |
| The DJs' sequences: the OVERTIME breakdown and its return on the bar; a whole crowd's breakdown, stopped record and held-back lock-in; the party's reaction hold; each with its gestures | `fx venue trace` and `breaktrace`; real show-offs | 2026-11-25 |
| The chant stays over the new music: a whole crowd at +10.8 dB at the party and +21.1 dB at OVERTIME | `fx mask` in Studio | 2026-11-25 |
| The places' ambience and the alley's walls on the ball come on where they should; squeaks on a cut and a stop on the court | Instances read in the running client; a scripted run and stop | 2026-11-25 |
| The venue audio's script cost: about 1.4 ms (music) and 1 ms (places) per second of play at 15 fps | `fx perf` in Studio | 2026-11-25 |
| A prototype of the revised Glaze HUD's proportions (UI Overhaul 2.0) fits at six screen sizes in Studio: nothing overlaps and no label is clipped, with two near-misses noted in [[Known Issues]]. This is the prototype, not the redesign | Screenshots of a throwaway runtime prototype in a Studio playtest, judged by eye ([[Playtest Log]]) | 2026-11-25 |
| UI Overhaul 2.0 Stage 1's corrections: four boosts at the TV preset sit under the goal with every timer visible; the codes card shows all three answers in place; REWARDS, SHOP and SETTINGS open their own windows; the settings' lines fit; F6 flips the look; classic unchanged | Studio captures, `overlaps` at eight presets x three boost states x two looks, positions read in the client ([[Playtest Log]]) | 2026-11-25 |
| UI Overhaul 2.0 Stage 1 on `ui-overhaul-2` ([[UI Overhaul 2]]): the look switches live both ways; the Glaze HUD lays out with no overlaps at all eight lab presets; `look classic` matches the interface before the branch at the Studio window; HUSS still answers on the input's frame; the Glaze press, hover and window motion match `Motion.luau` and REDUCE EFFECTS reduces them; a code redeems from SETTINGS with all three answers; no UI errors | Studio captures and recordings by eye, `overlaps`, per-frame values read in the client, the server's answers ([[Playtest Log]]) | 2026-11-25 |
| UI Overhaul 2.0 Stage 2 on `ui-overhaul-2` ([[UI Overhaul 2]]): under Glaze, BALLS opens the Foil collection; at the desktop preset its parts sit within 1 design pixel of the board; showcase and grid fit at all eight lab presets (wide and compact layouts, scaled to fit); every state, the button's five forms, COMPLETE; a real purchase and its sequence; a refused one shows the server's words and changes nothing; arrows, meter, grid, keyboard and simulated gamepad buttons; REDUCE EFFECTS stills it; the dev art preview shows the real pictures; classic unchanged. Also the Stage 1 review's fixes (a hold ending with a look switch, no pop on a pressed HUSS, one REDEEM at a time, the HUD unchanged after its numbers moved) | Studio captures and recordings by eye against the boards, positions and state read in the client, simulated input, a HUD fingerprint before and after ([[Playtest Log]]) | 2026-11-25 |
| UI Overhaul 2.0's finishing round ([[UI Overhaul 2]]): the previewed sticker icons on every surface at desktop and phone; banners wait for an open window (or are dropped when they repeat it); compact Upgrades and Settings fit; long venue and zone rows scroll; sliders hold their value through state changes; classic by F6 matches classic from the start | Studio captures and recordings, values read in the client, an instance-by-instance HUD comparison ([[Playtest Log]]) | 2026-11-25 |
| UI Overhaul 2.0 Stage 3B ([[UI Overhaul 2]]): under Glaze, UPGRADES, SHOP, SETTINGS, REWARDS and VENUES open Glaze windows that fit at all seven presets checked; their states; an upgrade bought (fast presses too), a daily reward, a drill and a gift claimed, codes redeemed with each answer, GUIDE ME; the slider by mouse and D-pad, the tabs by bumpers; REDUCE EFFECTS; classic unchanged. LOCK IN's arming moment: a double tap does not LOCK IN | Studio captures and recordings by eye against the boards, state read through the lab, simulated input ([[Playtest Log]]) | 2026-11-25 |
| The merge of `ui-overhaul-2` into `main` (2026-11-29): a fast-forward, so `main`'s tree is exactly the branch's; the release project (`default.project.json`) builds from it | `git` (ancestry and tree hashes), `rojo build` to a scratch file; no play session was run for the merge itself ([[Decision Log]]) | 2026-11-29 |
| A clip's shot cameras and its ball path reach the game where Blender put them, at the authored speed: on the Windmill Dunk, eight frames of a recording against Blender's renders at the same clip times ([[Advanced Show-Offs]]) | A Studio recording aligned on its four cuts, read on a grid against Blender's projections ([[Playtest Log]]) | 2026-11-29 |
| A clip's body, ball and camera in the game are the clip's data: on the Windmill Dunk frozen at ten clip times, every part within a thousandth of a stud and the camera within a thousandth of a degree; a rebuild of each frame from the clip (`huss_replay`) on Andrew's measured avatar puts the body's box where the game does ([[Advanced Show-Offs]]) | Positions and projected boxes read by script in the running game against the same computed from the clip ([[Playtest Log]]) | 2026-11-29 |
| The space above both stages: OVERTIME's ceiling is open over the stage, nothing but one truss is near the vertical line through the mark, and the Meteor Dunk's final camera positions have clear sight lines at both venues and sit inside OVERTIME's camera limit ([[Advanced Show-Offs]]) | Raycasts, and a geometric test against every visible part, on the running server ([[Playtest Log]]) | 2026-11-29 |
| The sight check offline (`tools/lab/sight.py` on a clip's data and a venue dump) and the live probe (`tools/studio/sight_probe.luau` from the game's real camera) agree on the Windmill Dunk at the party: the camera within 0.05 stud, and 1064 of 1064 hidden-or-not verdicts the same ([[Visual Verification]]) | Both run on the same show-off and compared point by point; working files in `review/showoff-advanced/venues/` ([[Playtest Log]]) | 2026-11-30 |
| With the pilot switch off (its default then; the switch was replaced the same day by the rollback `DevFlags.meteorDunkLegacy`), move 6 and the Windmill Dunk play as they did before the branch's changes to the clip player, the camera limits and the venue lights | Slowed previews in Studio compared frame by frame with recordings made before the change | 2026-11-30 |
| The Meteor Dunk pilot (on `showoff-advanced`, flag on, Studio only; [[Advanced Show-Offs]]) compiles and plays at both venues at two character sizes (a new character and the late-game profile), on its own camera track for each venue. That it runs, not that it is good | Studio playtests driven through the dev link; recordings and frozen frames read by the lead; working files in `review/showoff-advanced/meteor/roblox/` | 2026-11-30 |
| The pilot's kept altitude (`ClipPlayer:keepAltitude`): the same top height and the same ring-crossing frames at both character sizes | Data read in the running game at both sizes (frozen frames' `pose` against the clip rebuilt by `huss_replay` with and without the kept altitude) | 2026-11-30 |
| The Meteor Dunk as the default move 6 (on `showoff-advanced`, no switch set; [[Advanced Show-Offs]]): real show-offs through the SHOW OFF button at the party and OVERTIME on the late-game profile and twice in a row on the early profile play the clip, pay out, lock the crowd in and hand back the HUD, control and camera; moves 1 to 5, 7 and 8 still play to the end; Reduce Effects and Reduce Motion run with it; the rollback (`meteor old`, `meteor new`) switches both ways; no new errors in the output | A focused regression check by an agent in the running Studio playtest, nobody at the controls, state and output read back ([[Playtest Log]]) | 2026-11-30 |
| A performer who respawns in mid-move leaves no Meteor Dunk effects behind and the stage's light shafts come back | Respawned in mid-flight in a Studio playtest; parts and lights read back ([[Playtest Log]]) | 2026-11-30 |
| The shared camera's stopgap (on `showoff-advanced`): no gate part in the second shot and no head, torso or ball hidden or out of the picture there, for moves 1, 2, 3, 5, 7 and 8 at five character sizes up to the cap at the party; live at the late-game size for moves 2, 5, 7 and 8 at the party and move 8 at OVERTIME | `tools/lab/sight.py` offline against the real venue dumps; `sight_probe.luau` live; recordings ([[Playtest Log]]) | 2026-11-30 |
| The foundations for the advanced show-offs (on `showoff-advanced`, lab only; [[Advanced Show-Offs]]): a clip turns the whole body with the pelvis's heading within 0.25 degrees of the clip on every drawn frame; with the half-turn guard no body flips on any frame (ProtoTurn, ProtoFlip) and no guarded write fails in a unit test; a clip's ball size eases in and out with the clip and a grown ball sits on the palm; a ridden ball stays under the soles and a hung one in the hand; the Windmill Dunk and the Meteor Dunk re-export unchanged | Real-speed recordings of every drawn frame in the animation lab on the default avatar (scales 1.0, 1.48, 1.6) and Andrew's (1.0, 1.6), compared with the offline replay; a unit test in Studio; an independent code review ([[Playtest Log]]) | 2026-11-30 |
| The cinematic skip and SHOW-OFF CINEMATICS (on `showoff-advanced`; [[Show-Off Cinematics]]): a skip at any point of all eight moves hands the camera back without a jump and ends with control, HUSS, HUD and camera restored; the payout lands at the same time, skipped or not, to within a frame; the freed camera follows the Meteor Dunk's flight; with the setting off a move's first show-off still presents and later ones do not; the setting and the counts are saved and the server refuses anything but a boolean; the pill clears HUSS, SHOW OFF and Roblox's controls on every UI lab preset; mouse, Q and a simulated B skip, and the refusals hold; forced failures, overlapping show-offs and resets end clean | Scripted runs in a Studio playtest of the game place through the dev link and Studio's input tools, state and per-frame camera read back; two recordings; an independent code review; in-memory data store ([[Playtest Log]]) | 2026-11-30 |
| The three pilots on `showoff-advanced` (Tornado Handles, Galaxy Dribble, ASCENSION; [[Advanced Show-Offs]]) play to the end at the party and OVERTIME at character scale 1.0 and 1.6 with their effects (the Galaxy's and ASCENSION's payouts measured on time), and have no failing frame in the sight check (offline for all three, live for the Tornado); a skip, Reduce Effects, the camera-only switch and the switch off (the old move) end clean. That they run, not that they are good | Studio playtests driven through the dev link; `sight.py` and `sight_probe.luau`; 30 fps recordings read by the lead ([[Playtest Log]]) | 2026-11-30 |
| SOLAR and GLORY, the second-round pilots of moves 7 and 8 on `showoff-advanced` ([[Advanced Show-Offs]]), on their builds before the review fixes: they play at the party and OVERTIME (SOLAR at 1.0 and 1.6, GLORY's wings measured at both scales) with no errors from their effects; a skip, Reduce Effects, the camera-only switch, the earlier pilot behind its switch and the pilot off (the old move) end clean; GLORY's payout on time. That they run, not that they are good | Studio playtests driven through the dev link; sight checks; 30 fps recordings at Level01 and one at Level21 each, read by the lead ([[Playtest Log]]) | 2026-12-01 |
| Andrew's creative approval of the rebuilt Meteor Dunk | He played the pilot himself in Studio (F8) and approved it as the production move ([[Decision Log]]). His judgement, not a measurement | 2026-11-30 |
| B Rail V2 on phones ([[UI Layout]]): the title bar in Roblox's top bar band opens TITLES; HUSS Power above UPGRADES with the boosts beside it counts and bursts; nothing overlaps on the phone, small phone, large phone, Android, tablet, desktop and console in the worst case (the goal card, five boosts, a long title, 987T, a full tank); a real show-off's payout at the party and at OVERTIME flies to the counter and lands the right total, the receipt under the counter's row; reduced effects: no sparks | Studio's device emulator and the UI lab's presets inside it; recordings; measurements of drawn pieces; `overlaps`; one real mouse click ([[Playtest Log]]) | 2026-11-29 |
| UI Overhaul 2.0's mobile pass ([[UI Layout]]): on a phone in the Glaze look the power and title module is the crest (about 30% of the width), the energy bar runs from the left thumb's reach to SHOW OFF with its numbers at the right end and FULL! in the middle, the training tray stands over it on two lines; nothing overlaps on the phone, small phone, large phone and Android presets with four boosts or in a training zone; a click on the module opens TITLES; reduced effects hold the full state still; tablet, desktop and console unchanged; the three designs and the original switch with `mobile` | Studio's device emulator (750 by 381, Roblox's real touch controls) and the UI lab's presets inside it; recordings read as stills; `overlaps`; one real mouse click ([[Playtest Log]]) | 2026-11-25 |
| UI Overhaul 2.0's polish pass ([[UI Overhaul 2]]): the power and title module shows the title, the per cent and the next title from all-time HUSS Power at the first title, the top title and between, waits for a held payout, lights up for a new title (the early ones' tag, the major ones' banner), grows and tilts under the pointer, squashes and opens TITLES; TITLES shows earned, current, next and mystery cards correctly at titles 1, 5, 7, 8, 9 and 11 and rebuilds when the title changes while open; the energy bar is see-through while charging (the world shows through its empty part) and solid at full, and back after a show-off; HUSS's rings show with each HUSS, its full state (size, colour, glow, rays, FULL!, rattle, SHOW OFF's answer) comes and goes with the tank, and holds still with reduced motion; the bubbles' counts, tones and pings; REWARDS opens on GIFTS when gifts are ready, each tab's bubble counts its claims and every claim clears its count at once, with nothing left over after all were claimed; two ready gifts show OPEN and READY; a 60 ms double press on LOCK IN does nothing in either look and a deliberate second press sends exactly one LOCK IN in each; the HUD at the Studio window and the phone, small phone, tablet, desktop and console presets with nothing overlapping | Studio captures and 60 fps recordings read as contact sheets; state read through the lab (`status`, `titles`, `lockin double`) ([[Playtest Log]]) | 2026-11-25 |
| UI Overhaul 2.0's final round ([[UI Overhaul 2]]): LOCK IN's RESETS and KEEPS match what `ShopService`'s `rebirth` resets and keeps; the six-chip panels fit with every label whole at the Studio window, the tablet preset and the phone preset; one press arms TAP AGAIN! (gold bar, RESETS lit, the run's bar red); a second press inside the arming moment does nothing (lab presses, and two simulated A presses 150 ms apart); the confirmation times out; two mouse presses LOCK IN for real (LOCKING IN!, the window closes, the new run); a ball bought by mouse with its full sequence on the uploaded art | Code read; Studio captures and 15 fps recordings read frame by frame; state read through the lab ([[Playtest Log]]) | 2026-11-25 |
| UI Overhaul 2.0 Stage 3A ([[UI Overhaul 2]]): under Glaze, MOVES and LOCK IN open Foil windows that fit at all eight lab presets; a move bought and another equipped; a LOCK IN done with two presses (one press, a held gamepad A, and opening the window never send it; the confirmation times out); every state of both; REDUCE EFFECTS stills them; classic unchanged. Also: one Foil request at a time across a close and reopen (a slow server simulated) | Studio captures and recordings by eye, state read through the lab, simulated input ([[Playtest Log]]) | 2026-11-25 |
| The UI polish list on `ui-polish-2` ([[HUD and Panels]]): the Glaze HUD with SHOP wide and REWARDS one cell lays out with no overlaps at nine lab presets in an early and a late profile, and the classic HUD at the same nine; the power and title module's bolt is whole at the Studio viewport's size and the desktop preset; SETTINGS shows six rows unscrolled at desktop, laptop and tablet | The UI lab's overlap check, values read from the client and stills, in Studio | 2026-12-01 |
| HUSS POP-UPS hides a HUSS's floating words and numbers and changes nothing that is earned; the switch saves both ways | Nine HUSSes with it off and on, counted on the running client; the energy compared | 2026-12-01 |
| Auto HUSS is shown on the player's own client: the tab's rate matches the upgrade and the HUSS's worth, and each automatic HUSS is counted and floated once | The lab's `auto` and the floating numbers counted on the running client | 2026-12-01 |
| The sale's rules ([[Decision Log]]): an item is on offer only at a reported price under its regular price inside the sale's window; the percentage is the rounded-down difference | The UI lab's stand-in ids and prices, in both looks; no real product | 2026-12-01 |
| On a desktop the HUSS Power counter above UPGRADES lays out with no overlaps at desktop, laptop and the Studio viewport, early and late; a real show-off's payout flies into it and its receipt stands beside UPGRADES; no more than four of the player's own HUSS words and numbers are on screen at once; HUSS POP-UPS off survives a save and reload and leaves toasts and the payout alone; both venues' pads are built by one function, their top faces at five different heights with no other part's top level with any of them; SHOP is more than twice as wide as each other menu button on a desktop and on the phone preset | The UI lab's overlap check, recordings read frame by frame, counts and a save and reload read from the running game, stills, in Studio | 2026-12-01 |

## Not verified

**The release test's fixes** (on `rc-fixes`, 2026-12-01; [[HUD and Panels]])

- Seen in Studio on one client with the lab's presets ([[Playtest Log]]): LOCK IN READY! and NEXT GOAL: LOCK IN, the announcements one at a time after a window closes, CLAIM! clear of REWARDS on a tablet, VENUES on a phone, MOVES at a complete collection, the two texts, and a new profile to the first upgrade.
- Not run: the exact sequence the release test saw (a real whole-party show-off, then a reward claim that unlocks OVERTIME; the queue was fed the same notices by dev command); the cheer's toast with two players; any of it by a person or on a real device.

**The economy of 2026-12-01** (on `rc-economy`; [[Balancing]])

- The first LOCK IN in eight to ten minutes: simulated only. Nobody has played the new economy from a fresh profile to its first LOCK IN, in Studio or as a person.
- The cheer's one refill between show-offs (two players), the Power packs (not on sale), a phone.

**SHOW OFF's minimum on the driven tank** (2026-11-30, on `progression-fixes`; [[Balancing]])

- Run in Studio and checked against Andrew's seven points on 2026-12-01 (above). What is left:
- **Never with two players:** the cheer's refill.
- **Not judged by Andrew:** how SHOW OFF reads when it is ready with the energy bar nearly empty (a tank far ahead of Lung Power). Claude saw it in two captures: the button's tab carries it, the bar gives no hint ([[Known Issues]]).

> [!warning] Unverified
> Nothing below has been confirmed. Do not describe any of it as working.

**The revised economy** (proposed 2026-12-01, the simulator's `ECONOMY` table; [[Balancing]])

- **Never played:** none of it is in the game; every figure is the simulator's. The players are assumed, not measured, and other players, the finder's fee for a first visit to a venue and re-hype are not modelled.
- **The first tank:** the projections assume a full one. The tutorial prototype prompts the first show-off at SHOW OFF's minimum, which in the simulator makes it pay 6 and moves the first LOCK IN by 9 to 28 seconds ([[Playtest Log]]).

**The first session** (2026-11-30 and 2026-12-01; [[First-Time Tutorial]])

- **The prototype is not on `main`.** It is built on `tutorial-overhaul` (2026-12-01) and reaches players only when the branch is merged; Andrew has not seen it.
- **Whether a new player understands the tutorial:** nobody who has never seen the game has been watched playing it, old or new. Every time measured, on 2026-11-30 and 2026-12-01, is a scripted player's, who neither reads nor hesitates. The watched test with three to five new players is to come before Andrew's final approval.
- **A person at the controls:** the prototype was driven only by a script calling the game's own tap, walk and SHOW OFF.
- **The prototype on a real phone or tablet, with a real gamepad (the held B on the skip, the glyphs), with sound, and with two players in one server:** not run. Of the UI lab's presets only desktop, phone, phoneSmall and console were used.
- **The onboarding funnel:** it records only in a published game; in Studio only the service's own log of what would have been sent was read.
- **A player who returns half-way through the tutorial with a saved profile:** read from the code only; a Studio playtest always starts a new profile.
- **The guide's arrow angle:** judged from stills, not measured independently.

**The advanced show-offs** (2026-11-29 and 2026-11-30, on `showoff-advanced`; [[Advanced Show-Offs]])

- **The Meteor Dunk is not on `main`.** Since 2026-11-30 it is move 6 on `showoff-advanced`, approved by Andrew, with `DevFlags.meteorDunkLegacy` as the rollback; it reaches players only when the branch is merged.
- **The Meteor Dunk with two real players in one server:** not run (a multi-client test could not be started from the agent's tools). Other clients were checked by reading the code, a spectator-style preview from the player's own camera, a mid-move respawn and back-to-back show-offs.
- **The Meteor Dunk's sound:** not heard by the lead. Andrew has played the move; what he heard is his.
- **Devices:** aspect ratios were checked by projection from the real camera; nothing ran on a phone, tablet or console (Studio's emulator draws about 5% large).
- **Character sizes and body shapes:** live at two sizes; the largest size the game allows (`Formulas.characterScale`) and other body shapes only offline, on a scaled rig.
- **The stopgap at sizes other than the late-game one, live:** the other sizes are offline only. And it is a safety fix, not a designed camera: he stays small in the second shot ([[Known Issues]]).
- **The three pilots, Tornado Handles, Galaxy Dribble and ASCENSION** (behind `tornadoPilot`, `galaxyPilot`, `ascensionPilot`, Studio only; [[Advanced Show-Offs]]): they play at both venues at character scale 1.0 and 1.6 with their effects, and pass the sight check there (offline for all three, live for the Tornado) ([[Playtest Log]], 2026-11-30). That they run, not that they are good: nobody has judged any of them at full speed in person, Andrew has not played them, the sound has not been heard, and two players in one server were not tested. Each move's remaining faults are in [[Known Issues]].
- **SOLAR and GLORY** (moves 7 and 8 behind `galaxyPilot` and `ascensionPilot`, Studio only; [[Advanced Show-Offs]]): nobody has judged either at full speed in person, Andrew has not played them, the sound has not been heard, two players in one server and real devices were not tested. Their review fixes were run in Studio and in the integration check of the merged build ([[Playtest Log]], 2026-12-01); the recordings Andrew has are from before them, and a second client has never been run. Nearly every recording is at the lowest graphics quality ([[Known Issues]]).
- **The foundations** (a body turn, a ball's size, standing on the ball): measured in the lab on prototype clips, and used since by the three pilots; never judged at full speed by a person, never watched from a second client. Not tested: a clip that starts or ends turned. A ridden ball under `keepAltitude` is known to fail ([[Known Issues]]).
- **The cinematic skip and SHOW-OFF CINEMATICS:** not on real touch or a real gamepad (B was a simulated key event; the B glyph was seen only at the console preset; gamepad selection of the pill and pressing it with A were not tried), not in Studio's device emulator, not with two players in one server (what others see is unchanged by reading the code: nothing of the skip reaches the server), not against a published DataStore. The guards for Roblox's menu and a focused text box are in the code but were never reached in a test. Not run: the max profile at OVERTIME for moves 2, 3 and 7.
- **Clip playback inside its blend in and out:** the game blends its own stance in there, which the offline replay does not model.
- **The sight check's limits:** it tests named points on the body against a dump of the venue taken at one moment; effects are not in it ([[Visual Verification]]).
- **Moves 5 to 8 at the recorder's full rate:** the takes of 2026-11-29 came out at the rate of an unfocused Studio window ([[Visual Verification]]), so nothing faster than about two frames of a clip is resolved in them. The pilots' takes of 2026-11-30 are at 30 frames a second, except the Tornado's camera-only take.
- **Gemini as a reference tool:** not reached; a manual pack is prepared. **The Claude Design test canvas** was published and never seen rendered.
- **Moves 5 to 8 at full speed by a person, and their sound against the picture:** the takes are silent and were read as frame sheets.
- **Whether Studio's animation generator left one asset or two on Andrew's account** (its first call timed out before answering).
- **Whether Andrew's open Blender answers the add-on again** after the render request that hung it. Headless runs do not depend on it.

**The UI polish list** (2026-11-30, on `ui-polish-2`; [[HUD and Panels]], [[Decision Log]])

- **Not seen by Andrew, nor on a real device.** Everything was judged from stills of the UI lab's presets inside one Studio viewport and from values read out of the running client; nobody was at the controls.
- **Whether each item is what he meant:** five of the eight carry an open question ([[Decision Log]]).
- **The sale with a real product:** only the lab's stand-in ids and prices; Roblox has never been asked for a price, and no prompt was opened.
- **Auto HUSS by ear and in motion:** the automatic HUSS plays the body's own HUSS and the ball's sound; neither was heard or watched at full speed. Another player's view of it is unchanged code and was not looked at.
- **The Foil windows' close buttons** (BALLS, MOVES, LOCK IN, TITLES) are built by the same function as the Glaze windows' and were not looked at one by one.
- **A tablet with the counter above UPGRADES:** not built; a tablet keeps the counter at the top centre.

**UI Overhaul 2.0** (approved 2026-11-25, on `ui-overhaul-2`; [[UI Overhaul 2]])

- **Stage 1 (the Glaze HUD) has not been seen by Andrew or the lead**, nor on a real phone, tablet or console; gamepad selection on Glaze buttons is untried; the motion was judged from 15 to 30 fps Studio recordings and per-frame values, not at full speed by a person. A session that *starts* in `classic` was not run (classic was checked after a live switch).
- **Stage 2 (the Foil collection) has not been seen by Andrew or the lead**, nor on a real device. Not driven: a real finger's swipe (touch input could not be simulated; the swipe is code only), a real gamepad (only simulated button presses, which do not make Roblox report a gamepad, so focus and glyphs were seen at the console preset only), the left stick, hover and press at full speed by a person, Roblox's own reduced-motion setting (REDUCE EFFECTS was used). The EditableImages' memory was not measured. The real art atlases are not uploaded: the pictures seen were the dev preview.
- **Stage 3A (Moves, LOCK IN) has not been seen by the lead or Andrew**, nor on a real device; a real swipe and a real gamepad were not driven; the stand-ins shown without art (the moves icon, a numbered medallion) were not looked at.
- **The touch paths are unverified on a real touch screen:** the drag guard (which touches begin on a window, drags, a touch the system takes) and a slider's touch gesture could not be driven in Studio.
- **The uploaded art and sticker icons** have been seen only in Studio (2026-11-25), not on a real device.
- **Stage 3B (the Glaze everyday windows) has not been seen by Andrew**, nor on a real device; not driven: a real finger (drag and the touch hit-test inset), a real gamepad, a real Robux prompt (the on-sale shop branch was checked with stand-in ids).
- The prototype check was judged by eye from screenshots: no overlap check was run and nothing was measured. It did not include the collection or any menu.
- **B Rail V2 (2026-11-29) has not been seen by Andrew** after building, nor on a real phone: the counter above UPGRADES under a real thumb, the boosts beside it, the payout's flight at full speed by a person.
- **The mobile pass (2026-11-25) has not been seen by Andrew**, nor on a real phone: the crest and the long bar on a real screen, a real thumb against the bar's left end (`Layout.ROBLOX.thumb` is a judgment), and his choice among the three designs.
- **The polish pass (2026-11-25) has not been seen by Andrew**, nor on a real device: the title module's size on a real phone, a real finger on it, a gamepad selecting it (its focus ring), the energy bar's see-through body on a real screen, HUSS's full state at full speed by a person, and whether GIFTS first changes what players do.
- **No real touch or gamepad input has reached the new interface** (checked 2026-11-25). This PC has no touch screen and no gamepad (`TouchEnabled` false, `GetConnectedGamepads` empty), and Studio's `VirtualInputManager` refuses touch and gamepad events from the MCP's scripts (*"lacking capability RobloxScript"*). So taps, swipes, the drag guard, the slider's gesture and the 66-point touch controls were never touched by a finger, and gamepad selection, focus rings, glyphs, the D-pad, bumpers, a held A and the left stick were driven only by the MCP's key events (ButtonA, DPad), which reach a window's bindings but are not a gamepad to Roblox. Phones and tablets were seen only as emulated sizes in the Studio window.
- The collection art and the Glaze icon atlas: uploaded through Studio on 2026-11-25 and drawn from Roblox in a Studio playtest with the preview off (every picture and sticker icon on Basketballs, Moves and LOCK IN, and the HUD); see [[Playtest Log]]. Not seen on a phone, a tablet or a console.

**Needs Andrew's ear** (the venue audio pass of 2026-11-25, on `venue-audio`)

- The tracks: which candidate at each venue, and whether the defaults ("I Can't", "Pool Party (a)") are good enough; whether "I Can't"'s vocal hook competes with the chant; whether the party now sounds looser than the club.
- The places: whether each is recognizable with your eyes shut; whether the beds sound continuous or looped; whether the club through its walls and doors sounds real; whether the alley's walls on the ball help or muddy it; whether the squeaks fit.
- The DJs: whether the breakdowns hand the room to the chant and the beat comes back with a lift; whether four styles are variety enough; whether the held-back lock-in drop lands; the tempo lock on or off; `AURA = ∞` against the chant.
- Loudness: the tracks were matched by RMS, which is not loudness as heard.

**Needs Andrew's ear** (the sound pass of 2026-11-24, on `vfx-sfx`)

- Everything about how it sounds: the HUSS with and without the voice, the voice itself, the third beat, a held HUSS, the chant at each size, the moves' signatures, the music stepping back and stopping. Nobody has heard any of it; the review clips are silent. The sound lab (F7 in a Studio playtest) plays each part ([[Sound System]]).
- The clear mix (2026-11-25): whether HUSS HUSS HUSS is now recognizable as words; whether the duck under each word sounds natural or pumps; whether the core-and-crowd ensemble sounds like people; which ensemble size (6, 8, 10, 12) sounds best; whether the extras feel spontaneous or random; whether the drawn-out shouts and the call and response work. (The second crowd file was uploaded on 2026-11-25; 10, 12 and the shouts now run in the game, measured but not heard.)
- The audience (2026-11-24, later): whether the crowd is now heard at big moments; whether the cheers, call-outs and whistles sound like one audience; whether the contrast between a small and a whole-crowd show-off feels right; whether the tank-fill payoff stays satisfying or tires after many refills; whether the bed of whooping helps or muddies.
- The recorded voice (2026-11-24): whether the words sound like one person HUSSing or like cut samples; whether the word lands with the ball (the lab's SYNC row moves it); whether the phrase-and-rest rule feels natural when held; whether the voice sits right against the ball at volume 0.7. And the crowd: whether the eight rendered voices sound like different people or like processing, against "One voice" and "Speed only"; whether a full chant is too loud.
- Whether the momentum build looks and sounds like a build that settles, rather than a change of mode.
- Whether Reduce Effects is calm enough, and whether anything it leaves still bothers someone sensitive to motion.

**Needs Andrew's eye**

- Whether the new HUSS and moves 1 to 3 ([[Performed Animation]]) are good. They have been read from frames by the assistant and never watched by a person. The clips are in `review/`.
- Whether the HUSS is pleasant to repeat hundreds of times, and how it looks while walking.
- Whether layout A is the one Andrew wants over B and C, and whether the HUSS and SHOW OFF feedback is satisfying rather than tiring ([[UI Layout]]). Stills and two clips are in `review/ui-layout/`.
- Whether H1 Split is the hybrid layout Andrew wants over H2 Shelf and H3 Inset, and whether the bigger HUSS, SHOW OFF and progression buttons feel right ([[UI Layout]]). Stills, sheets and a clip are in `review/ui-hybrid/`.

**Not run since the UI overhaul of 2026-11-24**

- The scripted first session and LOCK IN, by the same rule: the change is presentation. LOCK IN, codes and the store's Robux prompts were not pressed through the new buttons.
- Whether the uploaded icon atlas and stripe tile show for other players. They render in Studio; moderation was not checked from a second account.

**Not run since the animation work of 2026-11-24**

- The scripted first session and LOCK IN. Deliberately not run (Andrew's rule for visual work); the changes are client-side animation, camera and effects.
- Other players' characters performing the new HUSS and moves.
- The Ankle Breaker's impact rings after they were made smaller.

**Needs more than one person**

- Chains between different players, cheering, and what a spectator really sees and hears.
- Anything about a busy server.

**Needs a real device**

- Everything on a phone or tablet: layout, thumb reach, performance, readability. For UI Overhaul 2.0: whether the small type reads (LOCK IN's chips are about 8.5 points at the 19.5:9 phone preset), whether a real swipe browses and a real drag never presses, and whether the 66-point touch controls are comfortable.
- Real frame rate. Studio caps an unfocused window at 15 frames a second.
- Whether our HUD overlaps Roblox's player list, chat or mobile controls. Captures do not include them; the [[UI Lab]] overlay marks them approximately.
- The safe-area probe on a notched phone: only emulated insets have been tried.
- The sizes of Roblox's top bar, player list, jump button and thumbstick that the layout steps around (`Layout.ROBLOX`), and `GuiService.TopbarInset` on a real device.
- A gamepad on a real console: selection starting in a panel, B closing it, the key caps, the gold selection outlines on our buttons. For UI Overhaul 2.0's windows: the white focus ring, the glyphs, the D-pad, bumpers and left stick, A held and pressed twice on LOCK IN.
- Whether a console shows Roblox's player list while you play. The hybrid layouts assume not, and put the goal card in the top right there.
- Whether a live server opens the player list at the top right by itself on desktop. Since the polish pass the goal card has that corner on every device; it is closed in Andrew's Studio sessions.

**Needs ears**

- Every sound and track. All were chosen by title and description, including the ones the Windmill Dunk fires from its own timeline, and the dings, whoosh and chime of the new show-off payout and the fanfare of its milestone card.
- The mix: relative levels, the muffling outside venues, the record scratch.

**Needs a published place**

- Saving to real DataStores, session locking between servers, leaderboards.
- Game passes and developer products. Their ids are still `0`.

**Needs a person's eyes**

- Motion. Captures are stills; no animation has been judged for timing or feel by anything but those and by speeds measured per frame. This includes the whole Windmill Dunk sequence: it has been looked at as contact sheets cut from recordings of about thirty frames a second, never by a person at full speed.
- Whether the Windmill Dunk's five shots, its disc of backlight and the order of the announcements after it are what Andrew wants. They are creative calls made without him.

**Code paths never exercised**

- Requirements based on rank, on LOCK IN level, or on power in a single run. Only all-time power and "be on another venue's list" are in use.
- A training zone unlocking by itself, apart from its venue.
- Avatars that are not R15. The code skips them, so they would get no HUSS or show-off animation.
- Very long sessions and high LOCK IN levels.
- A clip on body shapes very different from the two measured. (A clip on an avatar scaled up by rebirths has now been run: the Windmill Dunk and the Meteor Dunk on the late-game profile, 2026-11-30, [[Playtest Log]]; the largest size the game allows has not.)
- A clip's cinematic with another player standing on the stage or where one of its cameras is.
- Reduced motion through Roblox's real setting. Only the dev override was run.
- A venue lock-in, or a second show-off, arriving while the announcements from the first are still queued.
- The guard that leaves a character's pose alone on frames Roblox did not animate it (`Animator.EvaluationThrottled`). It needs a second, distant player to show up.

**Tooling**

- Installing Rojo through Rokit from `rokit.toml`. Builds were verified with a hand-installed Rojo.
- A second physical computer.
- This vault in Obsidian from a fresh clone, on a second computer, or on a phone. Most notes were checked by script and not looked at in Obsidian.
- Importing our FBX into Roblox's Animation Editor. The game does not need it; the file is kept so a move could be published as a Roblox animation later.
- Models, textures and audio through Blender. Only animation has been done.

## How something gets verified

1. Decide what evidence would settle it. A capture, a state read-out, a simulator result and a person watching are different kinds.
2. Run it and write a [[Playtest Entry]] in [[Playtest Log]].
3. Move the line here, with the date.

## Related

- [[Known Issues]]
- [[Visual Verification]]
- [[Evaluation Criteria]]
