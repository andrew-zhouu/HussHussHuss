---
area: playtesting
status: log
updated: 2026-12-01
---
# Playtest Log

Dated results, newest first. Entries are not rewritten; a correction is a new entry. Each says what was run, on which build, and what kind of evidence it is. Use the [[Playtest Entry]] template.

Numbers here are a record of what was true on the date. The current values live in the code.

---

## 2026-12-01: The release candidate: a fresh player to the first LOCK IN, and the regression checks

**Build:** `release-candidate` at 46ff896 (the economy, the tutorial with the full-tank first show-off, the UI polish, the Lung Capacity fix; the unapproved pilots out of the release build), then the release build of bb146d6 for a smoke test. **Kind of evidence:** Studio playtests on one PC, driven by a test agent through the game's own inputs (the HUSS button's tap at about 3.5 a second with pauses, walks, the real windows' buttons), no power or unlock commands in the fresh runs; recordings mostly at 15 frames a second (the owner's browser had the focus); everything SIMULATED: no real device, no second player, no sound heard, no real DataStore.

- **Fresh player, claiming every reward offered:** first show-off at 0:25 on a full tank, +63, 23 of 42 guests; first upgrade 0:27; the whole party 2:10; OVERTIME 2:15 (a drill's reward took the all-time total past its requirement); the first LOCK IN available at **7:16**, taken 7:25, 12 show-offs.
- **Fresh player, ignoring rewards:** the first LOCK IN available at **8:02**, taken 8:10, 14 show-offs (the simulator: 8:32).
- **Passed:** the tutorial's guidance throughout (never missing or wrong); crowd, payout and INSPIRED; rewards (daily, gift, the code RELEASE once, then refused; 20 parallel claims paid once); LOCK IN and the second run; the profile's round trip through the in-memory stand-in; the phone and tablet presets (two cosmetic defects); the camera, SKIP and cinematics off; reset mid-show-off and mid-tutorial; flooded remotes; the shop (all COMING SOON, no prompt, no sale); moves 5, 7 and 8 the original ones; the release build (101 scripts compile, HTTP off, no pilot module, a HUSS and a show-off work).
- **Sound:** 114 of 115 audio ids load; the court's music (`114213622974713`) fails in an unpublished place.
- **Found and fixed the same night (bb146d6):** the last player's save on leaving was not awaited by the server's close (up to 75 s of progress could be lost at shutdown; found by reading the code); `equipMove` and `buyUpgrade` accepted NaN; the tutorial's skip log could grow without limit.

**Not run:** a real save and rejoin (needs the published place), two players in one server, a real phone or tablet, touch input, a gamepad, sound by ear, a person who has never seen the game.

---

## 2026-12-01: The release test's six small fixes (`rc-fixes`)

**Build:** `rc-fixes` (from `release-candidate` at bb146d6) with the fixes ([[HUD and Panels]], [[First-Time Tutorial]]), built from the development project to a place file of its own with its own dev link port, in its own Studio window beside the running main playtest, three builds. **Kind of evidence:** Studio playtests driven through the dev link (scripted taps, `tp`, `show`, dev clicks on the UI's own buttons), the popup recorder, the tutorial lab's `status`, `screen_capture` stills at the Studio window and the lab's `phone` and `tablet` presets, element sizes read on the client, the console. No person, no sound, no real phone or tablet, one player only.

- **LOCK IN READY:** a run taken past the requirement while the move's cinematic played: nothing during the cinematic; the payout, then NEXT GOAL: LOCK IN beside the button and LOCK IN READY! (x2 HUSS multiplier for good · open LOCK IN) 1.6 s after the payout. With a venue card up, the banner waited for the card (first build; the tag beside it is now held for cards too). Reached with the LOCK IN window open: no banner until it closed, then after the rank banner queued with it. More HUSS Power afterwards: no second banner. On the tablet preset the tag stands beside the whole menu (no room beside the button), on the phone beside REWARDS; neither touches the HUD.
- **One announcement at a time:** with REWARDS open, a burst of server notices, THE PARTY IS LOCKED IN and the OVERTIME card queued; on closing: DAILY BONUS!, THE PARTY IS LOCKED IN 2.0 s later, the card 3.0 s after that, the banner gone as the card came (stills). Made with the dev notices, not with a real whole-party show-off and a reward claim.
- **CLAIM! on a tablet:** the tab hangs under the button, the REWARDS label clear (zoomed still); the phone's too.
- **VENUES on a phone:** OPEN TO EVERYONE beside YOU ARE HERE drawn at 13 (YOU ARE HERE at 15), inside its plate with about 4 pixels to spare at each end; on the desktop window it fits.
- **MOVES at a complete collection:** COMPLETE clear of the bolt on the desktop window and the tablet (the meter stepped left; the overlap measured before was 46 design pixels); on the phone the wallet makes way.
- **Text:** the cheer's toast reads "You caught the hype!" alone when the notice says no energy came and with +HUSS Energy when it did (notices fired from the server; the server's own refill flag only read in the code); LOCK IN short of the requirement says YOUR FIRST LOCK IN, at it READY TO REALLY LOCK IN?.
- **Regression, a new profile on the last build:** FILL THE BAR! at 1.3 s, GO at 4.3, SHOW at 11.3, the first show-off, payout +63 at 16.5, SPEND at 18.4, START HERE on Lung Power, END and NEXT GOAL: ROOKIE at 26.9, as in the release test.
- **Compile and console:** every script compiles (112) in each build; no script errors; only the two known asset warnings (`114213622974713`, `203785492`).
- **Files** (local, outside Git): `review/release/fixes/` in the main working copy.

**Not covered:** a person; a real phone or tablet; two players (the cheer); the real whole-party show-off followed by a reward claim.

---

## 2026-12-01: The first SHOW OFF at a full bar, release build (`rc-firstshow`)

**Build:** `rc-firstshow` (from `release-candidate` at b88cba5, before the new economy) with the change ([[First-Time Tutorial]]), three `dev.ps1 cycle` runs; the recordings are from the second, before the stray-press rule (the last build), which the full-bar path does not touch. **Kind of evidence:** Studio playtests on a new profile (`scenario fresh`, `tutorial again`), a scripted player through the dev link (taps 0.15 s apart, nobody at the controls); the popup recorder and the lab's `tutorial status`; two recordings at about 30 frames a second with Studio in front, read as contact sheets and stills; the console. No sound, no person, no real phone.

- **Full bar, desktop (the Studio window) and the `phone` preset:** CLICK HUSS! (TAP HUSS!) to 1.3 s, FILL THE BAR! to the full tank at 5.0 s (18 HUSSes on the court), GO at 5.0, SHOW on the pad at 10.8, the first show-off at 12.2, SPEND at 17.5, START HERE on Lung Power, END (NEXT GOAL: ROOKIE) at 20.4. The first payout paid 43 on desktop and 45 on the phone run (power 43; inspired 5 of the party's 42); the minimum's first payout in the same build paid 6.
- **Finding the pad:** at GO the chip reads GO SHOW OFF! over the party's gate, straight ahead from the court, on both layouts; the bar and HUSS read FULL!; SHOW OFF is pink with its tab silent. The chip stays over the gate on the walk; the pad's pulse shows once the gate is in view; on the pad the chip docks beside SHOW OFF.
- **Going early, desktop:** pressing SHOW OFF away from a stage at the minimum gave GO at once (and the toast to follow the marker), the pad, SHOW, a show-off paying 6, REFILL to a full tank, a second show-off paying 43, SPEND, END. Walking onto the pad at the minimum without pressing: FILL THE BAR! stayed (the stall hint came, as he was not HUSSing), SHOW OFF pressed there paid 6, and the tutorial went on the same way. The press case also ran on the phone preset, and the walk-early case on the last build. The server's tutorial step stayed at HUSS until that show-off and then moved to UPGRADE.
- **A stray press below the minimum** (the last build, desktop): SHOW OFF pressed after the first HUSS left nothing tracked; at the minimum the words said FILL THE BAR!, not GO; a deliberate press there then gave GO, and the run reached END. The full-bar run was repeated on the last build: GO at a full tank, the first payout 43, END.
- **The first payout at full speed:** the larger amount with FIRST SHOW OFF! over it and two parts under it (5 NEW HUSSERS!, FULL SEND x1.25), nothing over the character; the counter counting up for about a second and a half. On the phone run the crowd was still hyped from the run before, so only FULL SEND showed.
- **Console:** no script errors; asset warnings for two sounds (not approved for the requester, wrong asset type) that are not from this change.
- **Files** (local, outside Git): `review/release/firstshow/` in the main working copy.

**Not covered:** a new person; the sound; a real phone or gamepad; the new economy (the other release change, made at the same time).

---

## 2026-12-01: The quarter outside a training zone switched off for the launch (simulator)

**Build:** `rc-economy` 106b154. **Kind of evidence:** the offline simulator only (`economy`), the game as applied with `TOWN_HUSS_MULT` at 1. The lead asked for it because nothing on screen explains the quarter.

- First LOCK IN 5:03 (optimized), 8:32 (ordinary), 12:50 (casual); Meteor Dunk first performed 8:52, 15:49, 23:25: the same to the second as with the quarter, because the three players HUSS only in the venues' training zones.
- What it gives up: the ordinary player who never leaves the stage reaches the first LOCK IN at 5:42 (12:57 with the quarter).

**Result:** inside the lead's bounds (ordinary 7:30 or later, casual under 15 minutes), so `TOWN_HUSS_MULT` is 1 in `Config` for the launch; the rule's code stays. [[Known Issues]].

---

## 2026-12-01: The economy of 2026-12-01 applied for the release: simulator, and one Studio check of the crowd, tiers and rules

**Build:** `rc-economy` (from `release-candidate` b88cba5) with the economy applied, before its commit. **Kind of evidence:** the offline simulator (`economy`, three assumed players, no rewards, codes or other players), then one Studio playtest of the game place (21:37 to 21:40), driven through the dev link on a fresh profile, nobody at the controls; a compile check of every script; captures of the windows. Not a person, not a phone, not a second player. Console and captures: `review/release/economy/` in the main checkout (not in Git).

- **Simulator, the game as applied** (all three players fill the first tank before the first show-off, as the tutorial now asks): first LOCK IN 5:03 (optimized), 8:32 (ordinary), 12:50 (casual). Meteor Dunk first performed 8:52, 15:49, 23:25. ASCENSION 55:56, 1h38m, 2h30m; the last ball 2h20m, 3h59m, 5h59m. The ordinary player's runs: 8:32, 20:21, 25:46, 29:26, 39:42, 44:17, 48:39, 56:30, 1h23m. With the party's `thresholdBase` at 6 instead of 3 his first LOCK IN is 8:57; the proposal as written gives 9:15, and `economy` reproduces the proposal's and the old game's tables to the second.
- **Lung Power x1.10 re-fit:** nothing re-fitted, the ordinary player's runs 2 to 9 were 17:47 to 34:43; the LOCK IN requirements from the second on were fitted (`fit_time`) to the proposal's run lengths and rounded to two digits, which gives the runs above. No other value was re-fitted: the first LOCK IN stayed inside eight to ten minutes.
- **Stage camping** (never leaving the stage) with a HUSS outside a zone at a quarter: first LOCK IN 12:57 for the ordinary player and 6:44 for the optimized one, against 8:32 and 5:03 walking.
- **Studio, the easier crowd (decision 14):** on a fresh profile, a full first tank at the party with the session's `thresholdBase` at 6 paid 56 and turned 17 of the 42 guests; at 3, 23 of 42 (paying 72, re-hyped by the guests the first test had left HUSSing; 63 alone). The next three, after the ordinary player's purchases (two Lung Power, two Lung Capacity, Street Ball, Spin Cycle): 26, 35 and 42 of 42. The simulator predicted each count. The lead's measure of the game before 2026-12-01 was 5 guests. **Passed:** the base stays at 3.
- **Studio, prices and tiers:** Street Ball (86) was bought after the second show-off and Spin Cycle (170) after the third. With ball 5, move 4 and 10B HUSS Power at LOCK IN level 0, the server refused both purchases through the real action ("Inferno opens at LOCK IN 1.", "Tornado Handles opens at LOCK IN 1."). BALLS and MOVES showed them locked with "LOCK IN 1" (Plasma and Galaxy Dribble "LOCK IN 2", and so on) on the cards and the big button in the Glaze look and on the buttons in the classic look, read back and captured. After a real LOCK IN both purchases went through and Frostbite showed as the next ball to save for.
- **Studio, rules:** right after the LOCK IN the reward basis was 642 (a full tank at OVERTIME); the day-one reward paid 963 and the run's HUSS Power stayed at 0, and the basis stayed at 642. Nine HUSSes on the party's stage gained 210, on the court 1,090 (the meter at 0.60): a quarter outside a zone. Every script compiled; no script errors in the console (two asset lines that are not from this change).
- **Not checked:** the cheer's one refill (needs two players), the Power packs (not on sale), a person's play-through, a phone.

**Result:** passed. The easier crowd stays. What is left is in [[Known Issues]]; [[Verification Status]].

---

## 2026-12-01: The merged build with SOLAR and GLORY: integration check and crowd-side takes

**Build:** `showoff-advanced`, the main pass on 10ca9fc and the final re-run on eab4d44, which carries both moves' review fixes and the two fixes this check led to. **Kind of evidence:** Studio playtests of the game place built from the main checkout, driven through the dev link by a test agent, nobody at the controls; a compile check of every script; camera, HUD, `ClientFX` and Lighting compared before and after each move; takes and stills with the camera held in the crowd (the performer's own client, cinematics off); frame times sampled over each move; everything at Level01. Not a second client, not a person, no sound.

- **Compile:** 155 scripts, none failing.
- **Every pilot off:** moves 7 and 8 are the old procedural moves; real show-offs paid at 5.417 s and 6.202 s.
- **The switches:** `galaxy on` plays `GalaxySolar`, `galaxy firstlight on` plays `GalaxyDribble`; `ascension on` plays `AscensionGlory`, `ascension mirrorball on` plays `Ascension`; `tornado on` plays `TornadoHandles`. `Moves.cyclePilot`, which F8 calls, steps Tornado, Galaxy, ASCENSION, all off.
- **Real show-offs with the pilots on:** at the party SOLAR paid at 5.400 s and GLORY at 6.215 s; at OVERTIME at the size cap 5.417 s and 6.201 s. After each the camera was Custom, the HUD on, nothing of the move left in `ClientFX` or Lighting, exposure and ambient as before.
- **Skip:** SOLAR at 2.8 s and GLORY at 2.5 s: everything back half a second later, the payout on time. SOLAR's own grade stays neutral in Lighting until the move ends, then goes.
- **Back to back:** SOLAR, GLORY, the Tornado, each started as soon as the cooldown allowed: clean.
- **Frame time, Level01, in Studio:** SOLAR 59.8 frames a second on average, worst frame 26.7 ms; GLORY 60.0 and 22.0 ms.
- **From the crowd's side, SOLAR:** the first take showed the party's gate arch lit white at totality by the move's own lights. Fixed in 5df3a53 (every light of the move is a spot aimed at him that ends at the floor; the wide light at the snap is gone). Stills at totality at 1.0 and 1.6 on the final build: the arch is not lit; none of the move's lights reaches it. From the crowd the eclipse's disc sits over the top of his head at totality.
- **From the crowd's side, GLORY:** he stays visible under the winged disc and the column is behind him (the builder's take, after 9dcf938). With the HUD on, the wings at the apex pass under the viewer's own top bar.
- **GLORY's wings against the room** (the module's span log): full span at every beat at the party and OVERTIME at 1.0 and at the cap. Between beats at the party: 0.88 at the lowest at 1.0; at about 1.5 the span drops to about a quarter for a moment while he hangs (frame 74, a bulb of the front string at the wings' own height); the run at 1.63 showed no drop. A shallower beat (kept) and a turned axis (kept) did not clear it; a glide under the string was tried and reverted.

**Not covered:** a person at full speed; the sound by ear; a second client (what another player's own client draws); a real device; Level21 on the final build (the Level21 takes are from before the review fixes).

---

## 2026-12-01: SOLAR and GLORY, the second-round pilots of moves 7 and 8

**Build:** `showoff-advanced`; SOLAR's takes on 2af15a4 (clip 2e38345), GLORY's on 38ea6ab (clip 80e697b), both before their review fixes (3a559ff, 9dcf938); each behind its pilot switch ([[Advanced Show-Offs]]). **Kind of evidence:** Studio playtests of the game place on Andrew's avatar, driven through the dev link, nobody at the controls; sight checks at both venues at character scale 1.0 and 1.6 with half frames; recordings at 30 frames a second with Studio in front, at Level01 (the PC's Studio setting, see [[Known Issues]]) and one take of each at Level21, read as frame sheets by the lead; an independent code review of `SolarFX`, `GloryFX` and `GloryWings`. Not judged at full speed by a person; silent recordings. From the builders' notes.

- **SOLAR:** at the party at 1.0 and OVERTIME at 1.6 it plays with no SolarFX errors, at 30 fps with Studio in front. A skip at 2.8 s in the dark left no SolarFX folder, grade or faded part, `ShowDim` at 0 and the camera back to Custom. Reduce Effects, the camera-only switch (no picture of the move's own), *First Light* behind its switch and the pilot off (the original move) all clean. At OVERTIME the club's LEDs went dark through the dark. The orbits, checked offline over the clip's sun path at 1.0 and 1.6, keep every venue part out of a planet's reach. At Level01 the sun reads whiter than gold; at Level21 it is a gold glow and the corona bigger and greyer.
- **GLORY:** the wings' span, measured on their real volume, at full share at the party at spread, glory, landing and the HUSS beats at 1.0 and 1.6 (0.92 at the landing at 1.6), and at every beat at OVERTIME at 1.0 and 1.6. A skip at 1.6 s ends clean with `ShowDim` back to 0; Reduce Effects, the camera-only switch, the pilot off (the original move 8) and *The Mirror Ball* behind its switch play with no errors. Payout 6.20 to 6.22 s on every run. No GloryFX error in any console.

**Not covered:** a person at full speed; the sound by ear; two players in one server; a real device; either move after its review fixes (GLORY's are being checked in Studio now); GLORY at the party at 1.6 on its final clip.

---

## 2026-12-01: `ui-polish-2` with GLORY merged in: it compiles, it starts, nothing overlaps

**Build:** `ui-polish-2` at 8abb834 (the build of the entry below with `showoff-advanced` d420314 merged in: ASCENSION's GLORY), in its own Studio window. **Kind of evidence:** a compile check of every script and one short Studio playtest driven through the dev link; the UI lab's overlap check; the console read afterwards.

- **It compiles:** 107 scripts, no errors (GLORY's three are in).
- **It starts,** and the console holds no script error (the two asset warnings of the entries below).
- **Nothing overlaps** on the nine device presets: Glaze early, Glaze late with four boosts, classic late with four boosts. The right edge keeps what the entries below record.

**Not covered:** GLORY itself and SOLAR, which are not this branch's work and were not played here.

---

## 2026-12-01: The UI polish list, the merged build: the last stills, the menu's sizes, the pad's faces

**Build:** `ui-polish-2` at bf4cbc6 (316344b with `showoff-advanced` 8db1f58 merged in: SOLAR's review fixes), in its own Studio window. **Kind of evidence:** one Studio playtest of three minutes driven through the dev link, nobody at the controls; stills; sizes and positions read from the running client and server.

- **It compiles:** 104 scripts, no errors. The console after the session: no script error, and the two asset warnings of the entries below.
- **The default on a desktop** (late profile, four boosts and the LOCK IN badge): the counter above UPGRADES and no lab tag on the HUD, in his viewport and at the 16:9 preset; no overlaps, 35 design pixels kept on the right edge at both. The lab's `power top` beside it: no overlaps, 65.
- **The menu, in design pixels:** on a desktop SHOP is 208 by 88 and each of the other four 96 by 88; on the phone preset SHOP is 142 by 66 and each of the others 66 by 66. REWARDS' tab read CLAIM! at text size 18 on a desktop (the tab 73 by 28) and 15 on the phone (63 by 25).
- **The pad's faces, read from the built parts at both venues:** the same five parts from the kit's builder at each, the ring round the base 26 studs across under a stage of 24. Their top faces stand at five different heights, the nearest two 0.04 studs apart (the stage's own top and the lit ring on it). The orange ring's top is 0.08 studs under the stage's top at the party and half a stud under it at OVERTIME. No other visible part inside the pad's footprint has its top level with any of the five.
- **Stills from low on the approach at both venues:** a clean orange ring round a dark stage, SHOW OFF read left to right by whoever faces the crowd.

**Not covered:** as the entry below. A still cannot show a flicker that comes and goes as the camera moves; the heights say nothing is there to cause one.

---

## 2026-12-01: The UI polish list after Andrew's answers: the two places for a desktop's HUSS Power, the cap on HUSS words, one pad for every venue

**Build:** `ui-polish-2`, the working tree on 6e33fc0 (`showoff-advanced` with SOLAR merged in; the commit this entry is in), in its own Studio window on its own dev link port. **Kind of evidence:** Studio playtests driven through the dev link and Studio's own tools, nobody at the controls; stills; recordings read frame by frame (Studio was not in front, so 15 pictures a second); the lab's overlap check; counts and values read from the running client and server. Pictures: `review/ui-polish-2/` (local).

- **It compiles:** 104 scripts, no errors.
- **The two places for HUSS Power on a desktop** ([[Decision Log]]), in the late profile with four boosts and the LOCK IN badge, in his Studio viewport (1421 by 574) and the 16:9 desktop preset: a still of each, and a recording of a payout flying to each (the lab's `reward play ordinary`).
  - *Over the title at the top centre:* the amount goes straight up from over the head, across the title plate, into the counter; its receipt stands under the plate. Counter, plate and receipt together fill about a third of the screen's height in its middle. The module is 144 pixels tall in his viewport. The right edge keeps 63 to 65 design pixels between the goal card at its top and what stands at its bottom.
  - *Above UPGRADES:* the title plate is alone at the top centre, 76 pixels tall in his viewport. The amount travels right, under the boosts' row, and comes up into the counter from its lower left, crossing no other piece of the HUD; the receipt stands beside UPGRADES. The right edge keeps 33 to 35. The counter's number is drawn at 42 where it was 46.
  - Above UPGRADES was made the desktop's default on this evidence.
- **The overlap check with that default,** Glaze, early and late with four boosts, on all nine device presets: clean. Design pixels kept on the right edge, early then late where they differ: desktop and laptop 35, wide 33, console 51 and 10, tablet 236 and 183, phone 14, small phone 45, large phone 17, Android phone 45. The console, the tablet and the phones are arranged as they were before this change.
- **A real show-off with the default** (the party, through the server's own path, twice): the first paid a record and showed its card (+14M); the second was an ordinary payout (+18.8M), and its amount flew into the counter above UPGRADES with the receipt beside UPGRADES.
- **The cap on the player's own HUSS words and numbers:** twelve HUSSes 0.15 seconds apart in a profile with no Auto HUSS, the labels on screen counted in every rendered frame of the running client: all 24 words and numbers appeared, the most on screen in any frame was 4, and none of the 254 frames held more. Two earlier attempts, which faded the oldest out over a moment, still showed 6 or 7 at once and were replaced by taking the oldest off in the same frame.
- **HUSS POP-UPS off:** it survived a save and a reload (the server's `roundtrip`, the lab's in-memory store, printed `popups false`); with it off a toast still showed, and a show-off's payout kept its flying amount, its sparks and its receipt. In the code only four places ask the switch: the word and the number of a HUSS, Auto HUSS's number, and the floor's ring and sparks.
- **The pad from the kit's one builder,** stills from above the approach at both venues: SHOW OFF upright on one line, read left to right from the crowd's side; a clean orange ring round a dark stage, a stud wide at both (OVERTIME's was thinner).
- **CLAIM!:** the tab's words are visibly larger in his viewport (stills).

**Not covered:** the classic look and the windows, which this round did not change (the entry of 2026-12-01 below covers them); a tablet or a TV with the counter above UPGRADES (not built); real touch, a gamepad, a real phone; a live sale (none is configured); the pad looked at from low on the floor for flicker (its faces' heights are in `BuildKit.SHOW_STAGE`; a check of the built parts is in the next entry if it was run).

---

## 2026-12-01: The UI polish list, the last checks: a real show-off, the console, Auto HUSS at its fastest, the pad's words

**Build:** `ui-polish-2` at 7829bef plus the pad label's size and a lab-only refresh (the commit after it), in its own Studio window. **Kind of evidence:** one more Studio playtest driven through the dev link; values read from the running client; two stills. It completes the entry below, which had left these out for want of a turn in Studio.

- **It compiles:** 102 scripts, no errors, on this final build.
- **A real show-off** (early profile, the party, move 2, through the server's own path): the cinematic played and ended, the payout arrived 3.816 seconds after the start of a 3.8 second move, HUSS Power went from 6.4K to 7.63K, the AUTO tab was hidden for the move and Auto HUSS filled the tank again afterwards.
- **The console** after that session: no script error. Two asset warnings: `rbxassetid://203785492` as always ([[Known Issues]]), and `rbxassetid://114213622974713` (a sound) "not approved for the requester", seen in this branch's own place file; whether the main place shows it too was not checked, and its cause is not traced.
- **Auto HUSS at its fastest in the lab's scenarios** (the late profile, 4.75 a second): at most two of its numbers on screen at once and about eight shown in four seconds, where they had piled up before the pacing rule; the tab read AUTO +182B/s.
- **The pad's words:** scaled text stops at 100 pixels, so their size on the stage is set by how many pixels a stud gets. At 15 (it was 22) SHOW OFF on one line is about 16 studs wide in a stage 24 across, at both venues (stills from above the approach side). A first attempt, a scale on the label, changed nothing and was taken out.

**Not covered:** as in the entry below, except the show-off and the console.

---

## 2026-12-01: The UI polish list on `ui-polish-2`: every device preset in both looks, the windows, Auto HUSS, the pad

**Build:** `ui-polish-2`, working tree (from `showoff-advanced` bb6a879), built to its own place file and played in its own Studio window on its own dev link port ([[UI Lab]]). The "before" pictures are of the running `showoff-advanced` build, late on 2026-11-30. **Kind of evidence:** Studio playtests driven through the dev link and Studio's own tools, nobody at the controls; the UI lab's device presets drawn inside a 1421 by 574 viewport; stills; the lab's overlap check; values read from the running client. One before and one after picture per item: `review/ui-polish-2/` (local).

- **It compiles:** 102 scripts, no errors, on the branch's first build. The five scripts changed after it (`DevService`, `Hud`, `Theme`, `Rewards`, `SettingsWindow`) each loaded and ran in the later playtests: the dev link answered on its own port, the HUD drew, the classic store and the SETTINGS window opened.
- **Nothing overlaps** (`overlaps`) on nine presets (desktop, laptop, wide, console, tablet, phone, small phone, large phone, Android phone): in the Glaze look in an early profile with REWARDS' tab showing and in a late one with four boosts and the LOCK IN badge; in the classic look in the late one; and with the counter above UPGRADES (`power side`) at desktop, laptop and wide. Room left on the right edge in the Glaze look, late profile, design pixels: 65 at desktop and laptop, 63 wide, 10 on a TV, 182 on a tablet, 14 on a phone, 17 on a large one, 45 on the small and the Android one.
- **The menu:** at the desktop preset SHOP is 208 by 88 and the other four 96 by 88. With gifts, drills and the daily reward to claim, REWARDS' tab read CLAIM! and its bubble the count. SHOP had no note, and LAUNCH SALE only while the lab's stand-in sale was on.
- **HUSS Power:** before, the bolt's top was cut by the screen's edge in the Studio viewport and at the 16:9 desktop preset. After, its top is 4 pixels inside the screen at the viewport's size (`power`) and whole in the stills at desktop; the TV's module did not move.
- **Auto HUSS** (early profile, the upgrade at level 2, standing on the court): before, the energy rose 114 to 137 in three seconds with nothing on screen saying why. After, the lab counted 3 automatic HUSSes shown in about 4 seconds at 0.75 a second; the tab read AUTO +8.3/s (0.75 times the 11.1 a HUSS is worth there); one number (+11.1) on screen at a time; the tab also showed in the classic look. In the late profile (4.75 a second) the numbers piled up over the character in a still; they are now paced to one every 0.6 seconds, each carrying what arrived meanwhile. That pacing ran, but was not counted again at that rate.
- **HUSS POP-UPS:** the switch, pressed both ways, changed the saved setting. Off, nine HUSSes showed no floating word or number in 4.5 seconds, and Auto HUSS none; on, the same nine showed up to seven at once (HUSS, HUSS!, the numbers). The energy earned was the same both times (226 of 346): the switch changes nothing but the picture.
- **The sale, with the lab's stand-ins only** (`sale test on`: every item a stand-in id and its `Config` price as the regular price; two in three a lower price as if Roblox had reported it; a sale ending in two days): 8 of 11 items were on offer at 20 to 25% off, each percentage the rounded-down difference of its two prices; the three at their regular price showed no sale (*"not cheaper than its regular price"*). The sign read LAUNCH SALE, up to 25% off, ends in 2d 3h; SHOP on the HUD said LAUNCH SALE; the classic store showed the same line, struck prices and flags. `sale test off` put the shop back to NOT OPEN YET.
- **SETTINGS:** six rows with nothing scrolling at desktop, laptop, the Studio viewport and tablet (the window 624 tall, fit 1.000); on phones and a TV it scrolls as before, a row longer. In the classic look SHOW-OFF CINEMATICS and HUSS POP-UPS share the third row.
- **The close button:** a white X with one outline on the Glaze SHOP and SETTINGS windows (stills); before, the X stood inside a pale ring.
- **The pad:** from above the approach side at both venues, SHOW OFF reads left to right on one line; the party stage's rim is one orange ring with no dark wedges. The line is smaller than the two lines were: Roblox stops scaled text at 100 pixels.
- **A real show-off was not run on this branch.** The only change to the HUD's show-off code is that the AUTO tab hides during a cinematic; the console was not read for errors after the last build.

**Not covered:** a person at the controls; a real phone, tablet, console, touch or gamepad; a real product, a real price from Roblox or a real sale; a second player's view; the sound of an automatic HUSS by ear; frame rate; the Foil windows' close buttons by eye (they are built by the same function); the classic look beyond its HUD overlap check, its settings and its store.

---

## 2026-12-01: The first show-off prompted once it pays for an upgrade (simulator)

**Build:** `progression-fixes` f0344be. **Kind of evidence:** the offline simulator only, by the method of the entry below. The tutorial session proposed to Andrew (not built) that its prompt wait until the show-off would pay for the cheapest upgrade.

- Under the proposed economy that first show-off needs about 10 energy, lands at 0:24, pays 12 and turns 6 of the party's 42 guests; with the party's `thresholdBase` halved it needs about 9, pays 12 and turns 11. In both the full show-off follows at 0:54 and the first ball at 1:24 or 1:25, against 0:57 with a full tank first.
- The proposed first LOCK IN comes at 9:42, and at 9:18 with the easier crowd, against 9:15.

**Result:** a small first show-off costs about one loop however it is prompted, and the two remedies combine. Put to Andrew with the proposal. Nothing changed.

---

## 2026-12-01: A first show-off at SHOW OFF's minimum, as the tutorial prototype now prompts it (simulator)

**Build:** `progression-fixes` 185e012. **Kind of evidence:** the offline simulator only (`show_at` and `play()` in `tools/balance_sim.py`, with the ordinary player of `economy`); the tutorial prototype on `tutorial-overhaul` was not run. The tutorial session reported that, on Andrew's direction of 2026-12-01, its prototype guides a new player to the stage as soon as SHOW OFF opens and no longer waits for a full tank.

- A new profile's first show-off at the minimum pays 6 and turns 1 of the party's 42 guests, in the game today and under the proposed economy. A full first tank, about three seconds more HUSSing, pays 43 and turns 5 today, and pays 56 and turns 17 under the proposal. 6 buys nothing: the cheapest upgrade costs 12.
- The projections of the entry below assume a full first tank. With the minimum first, the ordinary player's first full show-off lands at 0:36 (refilling on the stage) or 0:54 (walking back to the court) against 0:27, and the proposed first LOCK IN at 9:24 or 9:43 against 9:15.
- With the party's `thresholdBase` halved on top of the proposal, a minimum show-off turns 7 guests and a full one 23, the whole party converts on the fourth show-off instead of the fifth, and the first LOCK IN comes at 8:50 with a full tank first.

**Result:** the proposal's timing holds. How large the first show-off should be is put to Andrew with the proposal. Nothing changed.

---

## 2026-12-01: The revised economy for a first LOCK IN in eight to ten minutes, projected (simulator)

**Build:** `progression-fixes`, working tree. **Kind of evidence:** the offline simulator only (`tools/balance_sim.py economy`; `economy all` prints every figure below). Nothing in the game changed and nothing was played: the proposed values are the simulator's `ECONOMY` table, which it puts on its own copy of the tables only while that mode runs. Three players, all assumed, not measured (`ECONOMY_PLAYERS`):

- **Optimized:** holds HUSS (5.5 taps a second), buys whatever adds most HUSS Power a second for its price, no pauses.
- **Ordinary:** 4 taps a second, a walk 15% longer than the reference player's, 4 seconds a loop on the payout and the menus, a tenth of the time looking around, the cheapest upgrade, every fifth show-off with three quarters of a tank, and a pause for the intro, each unlock card, a new venue and the LOCK IN window.
- **Casual:** 3 taps a second, a walk 30% longer, 7 seconds a loop, a fifth of the time away, never saves for a ball or move, every third show-off with 60% of a tank, longer pauses.

Each takes every LOCK IN when they get round to it; nine runs of at most 14 hours. Times since first join, the game today / the proposal:

| | Optimized | Ordinary | Casual |
| --- | --- | --- | --- |
| First LOCK IN | 45:20 / 5:45 | 1h21m / 9:15 | 2h15m / 13:16 |
| Meteor Dunk first performed | 1h03m / 9:48 | 1h56m / 16:54 | 3h15m / 24:22 |
| ASCENSION bought (fifth run in both) | 2h25m / 1h03m | 4h17m / 1h47m | 6h58m / 2h38m |
| Last ball reached | ball 10 at 23h27m (ninth run) / ball 12 at 2h35m (eighth run) | ball 9 at 13h06m (eighth run) / ball 12 at 4h13m (eighth run) | ball 9 at 19h21m (eighth run) / ball 12 at 6h22m (eighth run) |

- **The ordinary player's runs:** today 1h21m, 41:09, 36:31, 42:52, 1h02m, 1h36m, 3h42m, 7h48m, then more than 14 hours; proposed 9:15, 20:36, 25:31, 29:47, 39:05, 43:38, 48:54, 56:03, 1h13m.
- **The first ten minutes:** under the proposal the ordinary player gets 20 events (a ball, a move, a move's first performance, a title, OVERTIME, a whole crowd, Auto-HUSS, Lock-In Focus, the first LOCK IN), and the longest wait between two is 1:09; optimized 24 and 2:33, casual 17 and 1:20. Today the ordinary player gets 9, longest wait 2:09.
- **Rewards** (the ordinary player, the proposal's prices): back after a night (24 best show-offs and a daily) at the start of the third run, that run's LOCK IN comes at 8:17 under today's rule and at 25:02 under the proposed one (this run's best show-off, not counted towards LOCK IN, no flat amounts), against 25:31 with no reward.
- **Cheers:** a ring of three who stay on the stage and only cheer earns 2.96 times the ordinary player's normal play at the end of the fifth run under today's rule (0.95 times at the end of the first); under the proposed rule (one cheer refill between two of a player's own show-offs) it cannot run. On today's prices the same ring earns 2.40 times.
- **Stage camping** (never leaving the stage, full tanks), first LOCK IN normal against camping: proposed, ordinary 9:15 against 6:52 and optimized 5:45 against 3:18; today, ordinary 1h21m against 1h49m and optimized 45:20 against 1h04m. With a HUSS off a training zone worth a quarter (an option, not part of the proposal) the ordinary player's camping run takes 17:11. See [[Known Issues]].
- **A converted venue's server-wide boost** (`economy events`, new: `play(events=True)` follows `PartyService` for a player alone on a server; the show-off that converts a crowd is priced before its own event starts): proposed, the ordinary player's first LOCK IN 9:16 against 9:15 without it, ASCENSION 1h37m against 1h47m, the ninth run 1h11m against 1h13m; optimized 5:05 against 5:45 and ASCENSION 57:03 against 1h03m; casual 13:11 against 13:16 and ASCENSION 2h27m against 2h38m. Today it leaves the ordinary player's first LOCK IN at 1h21m and brings ASCENSION from 4h17m to 4h00m. Between 3% and 12% of show-offs land inside an event.

**Not modelled:** other players (except the cheer cases), the finder's fee for walking into a venue for the first time, the re-hype of a crowd that is still HUSSing, and real habits: the three players are assumptions.

**Result:** a proposal, waiting for Andrew. The values live in the simulator's `ECONOMY` table and nowhere in the game; `Config` is unchanged. [[Verification Status]] and [[Balancing]] are updated.

---

## 2026-12-01: SHOW OFF's minimum on the driven tank: the seven checks before it is final

**Build:** `progression-fixes`, working tree after 8472bc3 (the game's code unchanged since that commit; the simulator extended). **Kind of evidence:** the offline simulator (`tools/balance_sim.py trap` and `exploits`), the Studio playtest of the entry below, a second Studio playtest for checks one and two (the place built from this branch with `default.project.json`, in a window of its own, driven through the `Dev` remote; HUD texts read from `PlayerGui`, two screen captures), and the source of the other branches read with `git grep`. Andrew's seven checks, each with its answer:

1. **The server and the HUD agree on the minimum.** By construction: the server computes it once (`Formulas.derive`, `showMin`) and sends it with the derived stats; SHOW OFF's state, the stage's glow, the tutorial and the client's refusal all read that number, and the refusal's percentage comes from the same function on both sides (`Formulas.showMinPercent`). In the playtest they flipped together with the rule. At the boundary, in the second playtest, with a tank of 639,132 in which a show-off needs 12 (Lung Power 0, Lung Capacity 48, one LOCK IN): with 11 the button's tab reads `91%` and the server refuses; with 12 the tab reads `+12` and the server accepts. None of the other working branches (`ui-polish-2`, `tutorial-overhaul`, `showoff-advanced`, `showoff-galaxy`, `showoff-ascension`, as of 02:33) adds a new place that computes the old minimum: they hold the same lines this branch changes, so a merge keeps them in step.
2. **Eligibility when the bar is nearly empty.** With 1,200 of a 639K tank SHOW OFF is in its ready state and its tab shows the payout (`+1.74K`); a refused show-off names the share as a whole per cent (20% for an ordinary tank). Seen in the two captures of the second playtest, by Claude; Andrew has not judged it: the button carries it, its tab counting up to the minimum (`91%` at 11 of the 12 needed) and then showing the payout (`+12`), while the bar reads `12 / 639K` and looks empty. Two cosmetic flaws, both only with a tank far ahead of Lung Power and neither changed: nothing on the bar says why SHOW OFF is lit, and the refusal says "at least 1%" when the real share is two thousandths of a per cent, because the percentage is rounded up ([[Known Issues]]).
3. **FULL SEND keeps its incentive.** Minutes to LOCK IN in runs one, two and four for the reference player: a full tank 48, 30, 33; nine tenths of a tank (no FULL SEND) 67, 36, 40; half a tank 118, 58, 55; the moment SHOW OFF opens 312, 170, 120. A player who buys Lung Capacity first: 45, 31, 36 with full tanks.
4. **Cheering cannot easily exploit the lower minimum.** One cheer refills three quarters of the minimum whatever the levels, so one cheer never opens SHOW OFF and two players cannot feed each other without HUSSing. A ring of three could before the fix and can after it for tanks level with Lung Power (0.43, 2.06, 3.38 times normal play at the ends of runs one, five and seven); for tanks bought ahead of Lung Power it paid 0.50, 2.41 and 3.93 before and next to nothing now. The ring itself is older than the fix; a correction is proposed with the pacing work.
5. **Giant Lungs (a tank twice the size, not on sale) sets no trap.** With the pass the minimum is 10% of the bar; the longest wait for SHOW OFF in a first run falls from 0:04 to 0:02; LOCK IN in runs one, two and four is 36, 25 and 31 minutes with a full tank before and after (48, 30, 33 without the pass). A pass holder who shows off at the minimum now spends 20% of the tank the pass doubles, not 20% of the doubled one: smaller shows, no wait.
6. **Ordinary profiles behave as before:** the reference timeline is the same to the second, in the offline and the in-engine simulator; the `early` profile is refused at 19% and accepted at 20%, as before.
7. **The rollback stays:** `DevFlags.showMinLegacy`, honoured in every game, and `server showmin old|new` for a Studio session; both used in the playtest.

**Result:** passed, with the two cosmetic flaws of check two. The ring of check four is older than the fix. [[Verification Status]] is updated.

---

## 2026-12-01: SHOW OFF's minimum on the driven tank, in the game

**Build:** `progression-fixes` at 8a2ccdf, built from `default.project.json` into a place file of its own and opened in its own Studio window, so that the playtest left running for Andrew was not touched (that build has no dev link; the commands went through the game's Dev remote from the client data model). **Kind of evidence:** a Studio playtest driven by the assistant, nobody at the controls: the server's answers read from the console, the SHOW OFF button's text read from the client's interface, and the in-engine economy simulation. One slot of three and a half minutes under the Studio lock.

- **Compile:** all 100 scripts of the build compile with no errors.
- **The formulas in the engine against the simulator** (`Formulas.derive` called in the edit data model): what SHOW OFF asks for, in plain HUSSes, is 6 for a new player, 11.2 at Lung Power and Lung Capacity 10, 130.2 at 49 and 49, and still 11.2 at Lung Power 10 with Lung Capacity 20 or 30 (3% and 1% of the bar); 6 at Lung Power 0 and Lung Capacity 30 or 48. With the rollback on, Lung Power 0 and Lung Capacity 48 after one LOCK IN asks for 127,826 energy, 63,913 plain HUSSes. The `late` and `max` presets' levels ask for 32,189 and 39.5 million, as in the simulator. With the Giant Lungs pass at 10 and 10 the minimum is 10% of the doubled bar.
- **The trap, with the rollback on.** A fresh profile after one LOCK IN, given 11.25B (the first day's reward after a first run), MAX on Lung Capacity through the real purchase action: Lung Capacity 48, 2.18B left, a tank of 639,132. The server reports a minimum of 127,826 (20% of the bar). 300 HUSSes on the court bank 1,200. A show-off at the party is refused: "You need at least 20% HUSS Energy to show off. Go HUSS!"
- **The same profile with the rule on:** the minimum is 12 (1% of the bar, 6 plain HUSSes) and a cheer's refill 9; the same show-off is accepted, plays (payout 3.418 s into a 3.4 s move) and empties the tank.
- **The button.** With 1,200 of 639K energy on the party's stage SHOW OFF reads `+1.74K` (ready, with what the show would pay); with the rollback switched on for the session it reads `0%`; switched off again, `+1.74K`.
- **A profile whose Lung Capacity is not ahead** (`scenario early`, Lung Power 8 and Lung Capacity 6, Auto-HUSS set to zero for the test): the minimum is 69.2 of a 346 tank, 20% as before. With 65.7 (19%) the show-off is refused with the same words; with 69.2 it is accepted. A first attempt with Auto-HUSS left on was accepted at 19%, because an automatic HUSS landed between the two commands: the test's mistake, not the rule's.
- **The in-engine economy simulation** on this build gives the reference timeline to the second: Spin Cycle 2:51, Street Ball 5:06, OVERTIME 7:26, 9:56, 13:43, 19:14, 26:13, 34:37, 42:23, LOCK IN available at 48:04 after 134 show-offs.
- **Console:** no script error. The two asset warnings the game always prints, and Studio's notice that HTTP requests are off (this build has no dev link).

**Not covered:** two players (the cheer's refill was read from the server's report, not earned by cheering); a person judging how SHOW OFF reads when it is ready with the bar nearly empty; a phone; the dev build's extras (the dev link, the art preview), which this build leaves out.

**Result:** passed. The trap is reproduced in the game under the old rule and gone under the new one, and nothing moves for a profile that was not in it. [[Verification Status]] is updated.

---

## 2026-11-30: When each ball and move unlocks, run by run (simulator)

**Build:** `progression-fixes` (cut from `showoff-advanced` at bb6a879), with the game's current prices. **Kind of evidence:** the offline simulator only (`tools/balance_sim.py pacing`). Two players, each taking every LOCK IN the moment it is available: the reference player the prices were fitted to ("greedy"), and a casual one who is an assumption, not a measurement (3 taps a second instead of 4.5, a walk 1.3 times as long, 6 seconds a loop on the payout card and the menus, a fifth of the session spent on something else, saving for a ball or move only when it is two show-offs away). Not modelled for either, and all of it makes real play faster: daily rewards, playtime gifts, drills and codes, re-hype, a venue's lock-in boost, other players.

| First unlocked | Greedy | Casual |
| --- | --- | --- |
| Moves 2, 3, 4, 5 | 2:51, 9:56, 19:14, 34:37 of the first run | 4:52, 16:29, 35:27, 1h10m |
| Balls 2, 3, 4, 5 | 5:06, 13:43, 26:13, 42:23 of the first run | 7:48, 22:42, 52:13, 1h30m |
| First LOCK IN | 48:04 | 1h34m |
| Move 6 (Meteor Dunk), ball 6 | second run: 1h11m, 1h15m after joining | 2h12m, 2h20m |
| Move 7 (Galaxy Dribble) | third run: 1h43m | 3h05m |
| Ball 7 | fourth run: 2h13m | 3h50m |
| Move 8 (ASCENSION), ball 8 | fifth run: 2h52m, 3h06m | 4h58m; ball 8 in the sixth run, 6h27m |
| Ball 9 | seventh run: 6h28m | 11h20m |
| Balls 10, 11, 12 | never (the ninth run is not over after twelve hours) | never |

- **Runs** (greedy): 48, 30, 30, 33, 47 and 71 minutes, then 2h29m and 5h37m, and the ninth unfinished after twelve hours. Casual: 1h34m, 48, 45, 53 and 75 minutes, 1h56m, 4h18m, 9h24m.
- **After a LOCK IN everything is bought again** before anything new: in the second run the reference player is back at ball 5 by 19:40 of 29:38 and the two new things come at 23:12 and 26:57; in the fifth run ball 8 is bought 98 seconds before the LOCK IN. Where a new thing lands inside a run does not move with its price (it moves to another run).
- **Gaps in a first run** between one ball or move and the next grow from about 3 minutes to 8 and a half for the reference player, and from about 5 to 20 for the casual one. The sixth and eighth runs bring no new ball or move at all.
- **The tank** takes 11 seconds to fill at the end of the reference player's first run, 32 at the end of the fifth, 76 at the end of the seventh and 110 at the end of the eighth.
- **Against what the vault asks for** ([[Balancing]]): a first show-off inside a minute, the club a few minutes in and a first LOCK IN inside one long session all hold for the reference player; "later runs are not longer than the first until deep into the game" holds through the fifth run (about three hours in) and fails from the sixth.
- **A set of other prices, projected the same way and not applied** (moves 5 to 8 and balls 5 to 12; `pacing` with the prices written after it): first run 46:31 with the Meteor Dunk at 44:01; the Galaxy Dribble in the second run (1h09m after joining), ASCENSION in the third (1h38m); one new ball in every run from the second to the eighth, the last at 4h37m; runs of 47, 28, 26, 26, 29, 36, 47 and 54 minutes, then 1h54m. Casual: first LOCK IN at 1h26m, ASCENSION at 2h41m, the last ball at 6h50m. With those prices the four strategies that must not win still lose (never leaving the party 155, 86 and 74 minutes against 47, 28 and 26; no training zone 84, 53, 61; Auto-HUSS only 162, 104, 117; twice the taps 41, 24, 22).
- **Rewards after a LOCK IN:** the first day's daily reward (one and a half best show-offs, 11.25B after a first run) claimed at the start of the second run and spent the reference player's way brings that run's LOCK IN from 29:38 to 10:13.

**Result:** a record of what the current prices do, and of one alternative. The alternative and the questions it raises were put to Andrew the same day ([[Decision Log]]); no price was changed.

---

## 2026-11-30: The Lung Capacity trap at SHOW OFF's minimum, and the rule that removes it (simulator)

**Build:** `progression-fixes` (cut from `showoff-advanced` at bb6a879), working tree. **Kind of evidence:** the offline simulator only (`tools/balance_sim.py`: `trap`, `exploits`, `compare`). Its second player model, whose habits are arguments, gives the reference player's timeline to the second when given the reference's habits (first run 48:04 with every ball and move on the same second; runs two, four and seven 29.65, 32.97 and 149.36 minutes from both). Nothing in this entry was run in Studio.

**The trap, under the rule before** (a show-off needs 20% of the whole tank):

- What SHOW OFF asks for, in plain HUSSes' worth of energy: 6 for a new player, 11 with Lung Power and Lung Capacity both at 10, 39 at 30, 130 at 49 (the end of a first run). With Lung Capacity ahead: 78 at Lung Power 10 and Lung Capacity 20, 447 at 10 and 30; with Lung Power at zero, 85 at Lung Capacity 10, 589 at 20, 3,377 at 30 (over six minutes of HUSSing on the court).
- One press of MAX on Lung Capacity with a reward in hand and every other upgrade at zero. A new player with the RELEASE code's 800: eight levels, SHOW OFF opens after 6 seconds of HUSSing (a full first tank after about half a minute). After the first LOCK IN, with the first day's daily reward (11.25B): 48 levels, 2.18B left, SHOW OFF opens after 1h28m of HUSSing in the alley court; with the hour's playtime gift (90B): 53 levels and 3h15m; with the welcome-back bonus after a night away (180B): 55 levels and 4h27m. Putting what is left into Lung Power with MAX afterwards brings those back to 14, 19 and 23 seconds: the hole is there for the player who does not know that Lung Power is the way out, or has nothing left.
- A first run in which nothing but Lung Capacity is bought: the wait for SHOW OFF from an empty tank is 17 seconds ten minutes in, 34 at twenty, 1:24 at an hour and 3:58 at four hours, with the tank itself taking 19:48 to fill.
- In a first run played the reference's way the same rule costs 3 seconds at most, and a playtime gift spent with MAX on Lung Capacity during it (3, 8, 15 and 30 minutes in) moves the wait from 1 to 3 seconds to 2 to 3: the trap needs Lung Capacity well ahead of Lung Power.

**With the rule on this branch** (20% of the driven tank; a cheer refills 15% of it):

- The same cases: SHOW OFF asks for 11 plain HUSSes' worth at Lung Power 10 whatever Lung Capacity is, and for 6 with Lung Power at zero. After the MAX press it opens at once in every case above.
- Getting out again, with sensible play after the press (20 seconds of HUSSing a show at most, the cheapest upgrade first): the first show-off of the second run at 0:33 instead of 1h29m and its LOCK IN at 14:45 instead of 1h43m (the same reward spent the reference's way: 10:13; no reward: 29:38). With exactly the price of the 48 levels and nothing left: LOCK IN at 25:51 instead of 3h19m.
- **Nothing changes for a player whose Lung Capacity is not ahead:** the reference timeline is the same to the second (the simulator's default output is byte for byte the one from before the change), and so are the runs of a player who buys whatever earns most (44, 28 and 32 minutes to LOCK IN in runs one, two and four) and of one who buys Lung Capacity first and fills the tank (45, 31, 36).
- **What the rule must not make better than normal play** (48, 30, 33): showing off the moment SHOW OFF opens 312, 170 and 120 minutes; camping on the stage and doing that 190, 127, 132; Lung Capacity first and showing off the moment it opens 308, 169, 120 (304, 162, 110 under the rule before: the lower minimum makes that player's shows smaller, not better); Lung Capacity first with 20 seconds of HUSSing a show 45, 35, 39, the same under both rules.
- **Cheers.** One cheer is three quarters of the minimum at any levels, so two players cannot feed each other without HUSSing, before or now. Left on the whole tank while the minimum came down, a cheer would have paid for a show-off by itself for anyone with Lung Capacity two or more levels ahead: two such players, five levels ahead at the end of a first run, about 200M HUSS Power a second each with no HUSSing, against 294M for normal play there and growing with the tank. A ring of three can run without HUSSing under both rules ([[Known Issues]]): 0.43 of normal play at the end of a first run, 2.06 at the end of the fifth, 3.38 at the end of the seventh, unchanged for tanks level with Lung Power; with Lung Power's price put into Lung Capacity instead it was 0.50, 2.41 and 3.93 and is now next to nothing.

**Not covered:** the game itself (the entry for that is in [[Verification Status]] when it exists); two real players; the wording of the refusal on a phone.

**Result:** the trap is reproduced and the rule removes it in the model without moving any timeline that was not in it. [[Balancing]] has the rule; [[Decision Log]] has why this one.

---

## 2026-12-01: The first-time tutorial prototype on `tutorial-overhaul`, scripted runs

**Build:** `tutorial-overhaul` at 89f3e98 (from `showoff-advanced` at bb6a879, with both builders' branches merged in), the game place, run in the lead's own Studio window with its own dev link port. **Kind of evidence:** Studio playtests on new profiles driven through the dev link by a script with nobody at the controls, using the game's own tap, walk and SHOW OFF calls: a "player" who acts the moment each prompt appears. The lab's popup recorder for the times; recordings read as frames; the lab's `tutorial check`, `rects`, `guide` and `motion` read-outs; the two builders' own tests on their branches. The recordings are silent. These are a scripted player's shortest times, not a person's. Neither Andrew nor anyone new to the game has seen this build.

- **The build:** 105 scripts compile; no script errors in the console during the runs.
- **A player who goes to the pad the moment GO SHOW OFF! appears** (5 HUSSes, desktop): GO SHOW OFF! at 1.4 s after the first frame, on the pad at 7.3, the first show-off started at 8.2, its payout (+6, 1 of 42 inspired) had landed at 13.5; FILL YOUR ENERGY!, then SHOW OFF! again at 15.1 once the cooldown was over; the second payout (+6), SPEND at 20.5, the first upgrade and END at 22.3 s. The menu had not arrived by then.
- **A player who fills the tank first** (18 HUSSes, desktop): GO at 1.0 s, while still HUSSing (no move hint appeared: it counts from the last HUSS or step), on the pad at 10.6, show-off at 11.3, its payout (+43, 5 of 42) appeared at 14.7, SPEND at 16.6, the first upgrade and END at 18.5 s. The same run on the `phone` preset (touch layout): END at 18.4 s.
- **END** stood under the payout's receipt when one was showing.
- **The first show-off with the `two` timing:** one cut, 2.2 s into the move; the close shot runs 1.2 s and holds all three HUSSes, with the performer 0.54 of the picture's height; the eased return takes 0.38 s. The payout's amount appears at the move's end and has landed 1.9 s later (an ordinary one: 1.3 s). With the cinematic's own SKIP pressed early and late, the payout still arrived on time with its accent.
- **The opening:** with no input the lines came at 0.2, 0.9 and 1.6 s and were gone by about 3.05 s, the camera home at 3.0 s. With a HUSS at 0.2 s the camera was home about a second later and the lines kept their schedule; a step brought it home in about a third of a second.
- **Phone and small-phone presets** (touch layout, Roblox's controls drawn in as ghosts): nothing of the tutorial over the character's box on screen in any phase; the words 15 to 16 points high, the chip's 16.5 to 17. HUSS, SHOW OFF, the energy bar, UPGRADES and the counter kept identical rectangles across every arrival.
- **Skip at eight moments** (before the first HUSS, mid-fill, GO, on the pad, during the first cinematic, while the payout landed, SPEND, with UPGRADES open): each time the server's step went to DONE, energy and HUSS Power were unchanged, no tutorial element was left on screen, and one toast showed. Checked again on the merged build mid-fill: energy 4.3 before and after, the whole HUD at once, the toast HOW TO PLAY IS IN SETTINGS; the HOW TO PLAY card opened from the lab.
- **The opening replayed from the lab:** the player's light takes most of the first second to come up, so he is dim in the first frames. A real first join was not checked for it.
- **The guide walking in** from the court and from Main Street east and west: the chip on screen and clear of the HUD and the character at every sample; from the strip beside the lot it aimed at the gate. The arrow's angle was judged from stills, not measured independently.
- **A later join** (`tutorial rejoin`): the whole HUD at once, nothing of the tutorial.
- **Reduced effects:** nothing of the tutorial moves; the pad's ring holds still.
- **A trial merge with `ui-polish-2` and `progression-fixes`** on a throwaway branch (`tutorial-trial`, not for merging): 112 scripts compile; the same quick run reached END at 18.4 s; the counter stood above UPGRADES and held its place; with Lung Capacity bought ten levels ahead on a new profile (a 424 tank), GO came at 11.5 energy, the server's minimum being 6. Conflicts in code: `Rewards.luau` (one hunk: the other branch's three-value `note()` with the reveal's test) and `Onboarding.luau` (the tutorial's version stands; it reads `derived.showMin` itself).

**Not covered:** a person at the controls; anyone new to the game; a real phone or tablet; a real gamepad (the held B); the sound; two players in one server; the funnel in a published game; the presets other than desktop, phone, phoneSmall and console; a player returning half-way through the tutorial with a saved profile.

**Result:** the prototype runs from joining to the first upgrade on every path tried, and a skip at any of eight moments ends it cleanly. What it showed that is still wrong is in [[Known Issues]]; the design and its open questions are in [[First-Time Tutorial]]. Andrew reviews it next.

---

## 2026-11-30: A new player's first session, timed (the tutorial as it is)

**Build:** `showoff-advanced` at bb6a879 (the game place). **Kind of evidence:** Studio playtests on new profiles driven through the dev link with nobody at the controls, using the game's own tap, walk and SHOW OFF calls (five taps a second, a straight walk); the lab's popup recorder for the time of every hint, card and banner; two recordings of one continuous run on the real window (1421 by 574), read as frames and for their cuts; stills at each step on the `desktop` and `phone` presets and two on `console`. A scripted player neither reads nor hesitates: these are the shortest times, not a person's. The recordings are silent.

- **The steps and their lengths:** the opening card 4.65 s (from `Intro.luau`); 18 HUSSes to the first full tank on the court, 4.2 s at five taps a second; the walk to the stage's edge 5.6 s; the Basic Crossover 3.4 s; the first show-off's card 7.8 s on screen when left alone, its count finished after 1.7 s; the closing banner after the first upgrade, once the UPGRADES window is closed. The first payout had finished counting about 20 s after joining and the tutorial's last step was done at about 31 s. Every step advanced as the server intends (HUSS, WALK, SHOW, UPGRADE, DONE), on all three presets.
- **What is on screen at the first second:** ten buttons and four readouts with the one hint. From the show-off threshold SHOW OFF's tab reads GO TO A STAGE while the hint still reads FILL THE BAR. The walk hint was on screen 6.2 s and gone before the player arrived. On the walk the training tray read LEFT THE ZONE · BACK TO x1.
- **The marker over the stage:** on the `desktop` preset, from the court with the camera as the game leaves it, its words were behind the HUSS Power and title module and only its distance showed; on the `phone` preset the words fell over the court's sign and the leaderboards. (Stills with the marker's AlwaysOnTop off, since captures do not show it otherwise.)
- **On the `phone` preset** the hint, the tray and the energy bar stood over the character at the start.
- **The first show-off's cuts:** the front shot 2.37 s, the far shot 0.55 s, the close shot 0.45 s. The move's three HUSS beats (2.46, 2.68 and 2.90 s) all fall in the far shot, where the performer was about a fifth of the picture's height in the frame measured. It inspired 5 of 42 and paid 43.
- **After the first upgrade** the banner, the NEXT VENUE card, DAILY READY! on REWARDS and a TRAIN marker arrived together.
- **Seen once in three runs:** STEP ONTO THE GLOWING STAGE for 0.4 s on arriving at the stage.

**Not covered:** a person who has never seen the game; a real phone or gamepad; the sound; other players in the server; a player returning half-way through (it needs a saved profile). The `console` stills were staged on a reset profile, not played through.

**Result:** the tutorial works as built. What is wrong with it is in [[Known Issues]]; the redesign proposed from it is in [[First-Time Tutorial]]. Afterwards the playtest found running before the test was put back (the late-game profile at the party, the Galaxy Dribble's pilot on).

---

## 2026-11-30: The Tornado's camera at the party at the size cap, frame 56

**Build:** `showoff-advanced` with the Tornado's fourth export (8408399). **Kind of evidence:** the offline sight check on the exported clip (both venues, character scale 1.0, 1.48 and 1.6, whole frames and half frames 48 to 66) and one live sight probe on a real show-off at the party at 1.6.

The one failing frame of the integration check below (his head behind the string of bulbs on frame 56 at the party at 1.6) is gone: the camera's climb on frames 53 to 62 was re-solved as one smooth move that passes lower, and every line from the lens to his head, torso or ball is now at least 0.82 stud from a bulb or wire on frames 50 to 64 at 1.6. Live, frames 48 to 66 are clean and nothing is hidden anywhere in the show. With the ball now counted as something that can hide him, the offline check reports his lower torso behind his own held ball on frames 11, 12 and 41, as before the change; that is the ball in his hands, not an obstruction.

---

## 2026-11-30: The three pilots (Tornado Handles, Galaxy Dribble, ASCENSION) with their effects, at both venues

**Build:** `showoff-advanced` after the merges of `showoff-tornado`, `showoff-ascension` and `showoff-galaxy` (d3bf805); each move behind its pilot switch ([[Advanced Show-Offs]]). **Kind of evidence:** Studio playtests of the lab and the game place driven through the dev link by three agents, nobody at the controls; the sight check offline (`tools/lab/sight.py` on the exported clip against the venue dumps) for all three, and live (`sight_probe.luau` on real show-offs) for the Tornado, at the party and OVERTIME at character scale 1.0 and 1.6; recordings at 30 frames a second read as frame sheets by the lead. Not judged at full speed by a person; silent recordings.

- **Tornado Handles (third export, effects on):** live and offline, 0 failing frames at both venues at 1.0 and 1.6; head, torso and ball hidden on no drawn frame; THE PARTY sign, the gate's beam and OVERTIME's house-rule sign in no frame. The ball's disc clear of the head box during the strokes at all four. The end: no wrong-way unwind (the turn back finishes by frame 141). Sound log on the performer: the wind bed rises with the ball, falls to about a sixth under the stomp on 63 and is silent from the crack on 87. A 0.5 s freeze at the start of the eye on a session's first show-off was fixed by preloading: after it the largest frame time in frames 50 to 90 was 19.0 ms on a first show-off. One measurement before that fix: 43 fps average with the effects, worst frame 67 ms.
- **Galaxy Dribble:** offline sight 0 failing frames at both venues at 1.0 and 1.6, five screen shapes; no gate part in any frame at 21:9; at OVERTIME a club column up to 10% at the picture's edge on frame 109. On Andrew's avatar the hands sit 0.05 to 0.08 stud inside the still ball and the ball moved 0.000. In the game (party at 1.0, OVERTIME at 1.6) it plays to the end with the payout on time and no errors. FIRST LIGHT's points were drawn but too small to see in one take (155 parts); they were given a minimum size on screen and a halo.
- **ASCENSION:** offline sight passes at both venues at 1.0 and 1.6 (Andrew's rig; the default rig at the party at 1.6); the gate's sign, frame, beam and trim in no frame at 21:9; his body 0.30 to 0.71 of the picture's height. Payout 6.20 s for a 6.2 s move. At 3.0 s ShowDim read level 1.00, exposure -1.45, boost 3.03; it lets go at once on the drop.
- **All three:** a skip ends the cinematic cleanly and ShowDim lets go; Reduce Effects plays with no errors; the camera-only switch shows none of the move's own pictures; with the switch off the move is the old procedural one; play returns to the player's camera. A skip's glide home, with the camera zoomed to 2.5 studs behind him, went round him instead of through him (Tornado).
- **The merged build, one integration check** (d3bf805, the game place): 150 scripts compile with no errors. With every switch off, moves 5, 7 and 8 played the old procedural moves and moves 4 and 6 their clips, each payout landing at the move's length. With each pilot on, twelve real show-offs (three moves, two venues, character scale 1.0 and 1.6) played to the end with the payout on time, the camera back on the player's own and no console errors; the live sight probe found the signs and the gate's beam in no frame and nothing hidden, except one sampled frame: the Tornado at the party at 1.6, frame 56, his head behind the string of bulbs (being fixed in the clip's camera). Skips early and late, cinematics off, Reduce Effects and a reset in the dark passages all left the lighting exactly restored. Two different pilots back to back left nothing behind. At the party with effects on each pilot averaged 60 frames a second in Studio, worst frame 21 to 22 ms.
- **Fixed on the way:** a clip started mid-HUSS now blends in from the pose on screen: the hand's jump on the first frame went from 1.62 to 0.07 to 0.08 stud (Tornado, lab). `sight.py` now counts the performer's ball, at its size, as something that can hide him (ASCENSION's runs used it; whether the other two did is not recorded).

**Not covered:** a person watching at full speed; the sound by ear; two players in one server; real devices; OVERTIME's "NO HUSSING INDOORS" sign (not in the venue dump); the glide fix on a camera that would have crossed him in an ordinary take. The Galaxy's last change (the galaxy's arms kept inside the stage's rim) was committed a minute after its final takes were written; whether they include it is not recorded.

---

## 2026-11-30: The new Tornado Handles behind its switch: the lab and both venues (second export)

**Build:** `showoff-advanced`, working tree, the clip's second export. **Kind of evidence:** in-engine probe recordings at real speed in the animation lab (the default avatar and Andrew's, character scale 1.0, 1.48 and 1.6) and the live sight probe on real show-offs at both venues with the move's effects off; Studio recordings that hitched (a Blender render was running), so they show what happens, not how smooth it is. Nobody has judged it at full speed. The move has no effects and no sound yet.

- **The body follows the clip:** the live pelvis is within 0.05 to 0.11 degrees of the replayed clip on every fully blended drawn frame; no flip or wobble before frame 137.
- **The statue (frames 67 to 81):** the largest change of any part between drawn frames was 0.0001 stud and 0.005 degrees.
- **Planted feet** drift 0.019 to 0.044 stud, the clip's own drift. **The impact (frame 87):** the ball's bottom and both feet are on the floor on that frame on every rig. The rebound clears his head by 0.50 to 1.48 and is caught on the finger.
- **At the venues** (party and OVERTIME, scale 1.0, 1.48 and 1.6): no frame of the move has THE PARTY sign, the gate's beam or OVERTIME's house-rule sign in it; the body is at least 0.36 of the picture on every frame. One drawn frame between clip frames 86 and 87 at the party at 1.6 had the head behind the string of bulbs (a whole-frame check cannot see it).
- **Failed:** the last frames. The turn back to the crowd ran inside the clip's end blend and the body flipped 127 to 150 degrees in one drawn frame. **Also found:** on Andrew's avatar the ball covers his face through the three strokes (the clip is joint angles; the stand-in's arm put it beside the head); the camera's speed is uneven on frames 88 to 99; a free ball passes 0.14 to 0.45 stud inside the default rig's thighs on a few frames; a skip's glide home passes through his head for two drawn frames; a clip started straight after quick HUSS taps jumps the hand 1.6 to 2.6 studs on its first drawn frame (the Meteor Dunk does the same).
- **With the switch off** move 5 is today's move: checked by reading, by a fresh copy of the module in the running game and by a real show-off.

**Not covered:** the third export (in progress), effects, sound, a second player watching, real devices, Reduce Effects.

---

## 2026-11-30: Skipping a SHOW OFF cinematic, and SHOW-OFF CINEMATICS, in the game place

**Build:** `showoff-advanced`, uncommitted, with the skip and the setting ([[Show-Off Cinematics]]); two rounds, the second after the lead's review (seven fixes). **Kind of evidence:** scripted runs in a Studio playtest of the game place (not the lab), driven through the dev link and Studio's input tools (`user_mouse_input`, `user_keyboard_input`), state read back after each run (camera type and subject, field of view, HUD, busy, HUSS, screen hold, AutoRotate); per-frame camera logs; two short recordings; an independent read-only code review. By an agent from the lead's brief; nobody at the controls. In-memory data store. Working files (local): `review/showoff-advanced/production/skip/` (`logs/`, `timing_paired*.txt`, `*_camlog.txt`, `pill/`).

**Run, and the result:**
- Skips at 0.7 s, mid-move and in the last 0.2 s, for all eight moves on the early profile at the party and at OVERTIME, and on `scenario max` (character scale 1.48): every run ended with the camera Custom on the Humanoid, field of view 70, the HUD back, busy off, three HUSSes accepted, and the next show-off starting. Not run: the max profile at OVERTIME for moves 2, 3 and 7, and those three skipped at 0.7 s on max.
- Payout time from the show-off's start, with and without a skip, alternating, moves 1, 4, 6 and 8: every value the move's length plus 0.001 to 0.018 s either way, within one frame.
- Hand-backs: the camera's step on the hand-over frame 0.00 to 0.07 studs, against 0.04 to 0.11 on the frames around it. At the end of a skipped move the followed point eased back onto the Humanoid's focus and the subject switched with no step.
- Meteor Dunk skipped at take-off on max: the chest rose about 52 studs above the root and the freed camera stayed 13 to 15 studs from it through the flight, dive and landing.
- Setting off: no camera take-over, no letterbox, no pill, the title over the HUD, the payout on time. A move never performed played its cinematic (`firstOfMove` true) and could be skipped; the next one was not presented. Counts and setting survived `server roundtrip`; an old profile without them loaded with `moveShows` empty and `cinematics` on; `setSetting` refused `cinematics yes` and `moveShows yes`; the Glaze and classic switches both changed the saved setting.
- Input: a click on the world did not skip; hover took the pill to full opacity; a click on it skipped; Q before the pill armed was refused and after it skipped; ButtonB skipped. B with a classic panel open closed the panel and did not skip; a second B skipped. With Roblox's menu open neither Q nor B reached the game (Roblox's own capture; the game's `MenuIsOpen` guard was not reached).
- The pill laid out on every UI lab preset in both looks: no overlap with HUSS, SHOW OFF, the jump button or the thumbstick; touch target 44 points or more on touch devices; on `phone` and `phoneLarge` its lowest 12 to 15 px reach into the home indicator's band.
- Failures forced on purpose (`skipfail pill`, `skipfail follow`): a warning, the pill or the follow lost, the move still ended clean. Two of the player's own show-offs overlapping, in every combination of skipped, unskipped and setting off: each ended clean, nothing left under the camera. (Round 1 found one fault here: a second run with the setting off inherited the first's scripted camera and froze until its end; fixed in round 2.)
- Character reset during an unskipped cinematic, during a skipped one, and before a skip: all ended clean on the new Humanoid. A skip after a respawn cuts to the new character's camera rather than gliding.
- Reduce Effects on: the same states. A look flip during an armed cinematic: the pill was rebuilt, still armed, and the skip worked. No errors from this work in any session's output.

**Found, not fixed:** a reset during a show-off lets the new character walk and turn before the move's time ends; the shared camera's end is still a cut. Both were so before ([[Known Issues]]).

**Not covered:** real touch and a real gamepad (B was a simulated key event, so the B glyph was seen only at the console preset; gamepad selection and pressing the pill with A were not tried); Studio's device emulator; the chat box with focus; two players in one server; a published DataStore.

---

## 2026-11-30: The foundations for the advanced show-offs: a body turn, a ball's size, standing on the ball (the lab)

**Build:** `showoff-advanced`, uncommitted, the animation lab (HussLab) with the prototype clips ProtoTurn, ProtoBall, ProtoBallEnds and ProtoFlip (`lab/client/Clips/`, lab only); two rounds, the second after a review. **Kind of evidence:** in-engine recordings at real speed (`probe`: every drawn frame, about 60 a second, read after the ball is placed) on the default avatar at character scales 1.0, 1.48 and 1.6 and on Andrew's avatar at 1.0 and 1.6, compared by script with the offline replay (`huss_replay`) on the same rig; a unit test of the joint guard in Studio; short Studio recordings; an independent read-only code review. By an agent from the lead's brief; nothing judged at full speed by a person. Working files (local): `review/showoff-advanced/production/foundations/` (`probe_numbers.json`, `probe/`).

**The half-turn fault.** The engine set a joint `Transform` within a hair of an exact half turn to no turn (on `AnimationConstraint` joints): in round 1, the whole body flipped to face the front on 2 drawn frames of 300 in ProtoTurn, on the Root joint, at frames 70 to 75. The shipped clips never hit it in 25,920 sampled joint interpolations. After the guard (`CharacterFX.setTransform`): 0 wrong frames for ProtoTurn and ProtoFlip in all four configurations (each part's orientation against the replay on every drawn frame; the largest difference 0.77 to 0.96 degrees, the same small offset on every frame). Unit test on the Root joint: raw writes failed 40 of 1890 (ProtoFlip), 12 of 3150 (ProtoTurn) and 314 of 1000 (half turns about 500 random axes); with the guard, 0. The first nudge was always enough; the largest error after the guard was 0.256 degrees.

**The turn.** ProtoTurn (a quarter, a half and a spin of 50 to 90 degrees a clip frame, 1080 in all): the pelvis's heading within 0.25 degrees of the clip on every drawn frame, at every scale and on both rigs; the largest drawn-frame step in the spin 47 to 51 degrees; no backward or wobbling step. The HumanoidRootPart did not turn. The planted foot drifted at most 0.148 (default 1.0), 0.214 (1.48), 0.232 (1.6), 0.173 (Andrew 1.0) and 0.306 studs (Andrew 1.6) through the spin: mostly the pelvis interpolated on a straight line between clip frames while the body turns about the toe; on Andrew's avatar it also drifts 0.13 to 0.31 on the clip frames, because his proportions put the pivot off the pelvis. The ball hugged to the chest stayed there through the spin.

**The ball's size.** A ball grown to 3 times on one palm overhead: gap between its surface and the hand from -0.008 to +0.0002 studs across the five rigs. ProtoBallEnds (the ball at 2 times on its first and last frames): after the round-2 fix the size starts at 1.0 on the first drawn frame and eases in and out with the clip's blend; the largest step 0.20 to 0.21 of the normal size per drawn frame in, 0.12 to 0.14 out (before the fix the first frame jumped straight to 2.0).

**Standing on the ball, and hanging from it.** ProtoBall: hand to ball while hanging within -0.008 to +0.0003 studs; the foot's box to the ball's surface while riding -0.073 to +0.006 studs across the four round-2 configurations; the ball's bottom never more than 0.0001 below the floor. On Andrew's avatar the ball sits 0.07 (1.0) to 0.11 (1.6) above the floor at the landings, because it follows his soles. No lag measured between body and ball. The `under` ramp back to the floor: live and replay within 0.0003, steps of at most 0.02 per drawn frame.

**`keepAltitude` with a ridden ball:** the soles keep the clip's climb and the ball does not, so on each floor landing the floor rule pushed the ball up and the soles sank about 1.9 studs into it at scale 1.6. A hung ball is fine with it.

**Nothing changed for other clips.** The Windmill Dunk and the Meteor Dunk re-exported with no change to their generated files (`git status` clean for the clips and the exports), in both rounds.

**Found, not fixed:** in the lab, `avatar default` or `avatar mine` replaces the body without a respawn and `CharacterFX` keeps the old joints until its rig is rebuilt (the head off by up to 59 degrees in one run; clean after a rebuild). If anything in the game changed an avatar that way mid-life, the same would happen ([[Known Issues]]).

**Not covered:** a clip that starts or ends turned; a second client watching (the lab has one player); the crude climb in ProtoBall (not measured); any move in the game (none uses these yet).

---

## 2026-11-30: A concept round for moves 5, 7 and 8: key poses checked for sight lines (not the game)

**Build:** none: nothing of this is in the game. **Kind of evidence:** stills. Three agents posed the lead's key poses for Tornado Handles, Galaxy Dribble and ASCENSION on the stand-in in headless Blender (stepped poses, no in-betweens), each through a camera of its own, in sets built from the real venues' dumps, and ran `tools/lab/sight.py` on every key frame at the party and at OVERTIME, at character scales 1.0 and 1.6. The lead read every frame and the agents' reports. Working files (local): `review/showoff-advanced/directions/` (per move: `concept.py`, `frames/`, `plan.json`, `sight/`, `NOTES.md`).

**Result on the final frames** (35 poses: 10, 12 and 13): no key frame fails. Head, torso and ball are in the picture, nothing stands between the lens and him, the party's sign is in no frame, and his body is 0.34 to 0.63 of the frame's height (0.40 to 0.50 for the Tornado, 0.34 to 0.49 for the Galaxy, 0.37 to 0.63 for ASCENSION). A gate pillar or its balloons show at the edge of the widest screen on some frames: up to 8% of the picture for the Tornado at the cap, up to 17% for the Galaxy at the cap; never behind him. Effect stand-ins cover none of him in the Tornado except 0.7% on the pound.

**What it took to get there.** The first frames failed in ways the direction had not foreseen, and the directions were changed ([[Advanced Show-Offs]]): from the crowd's side the backdrop is the gate's pillars and the street; a high frontal camera looks through the party's string of bulbs (the checker reported the ball hidden by a bulb at the cap); a big ball racked in front of the performer hides him; a crouch seen from straight above and a tuck round the ball are blocks; a handstand filmed with a rolled camera reads as a fall. At the cap the cameras behind the stage sit close to the gate's keep-out, with almost no room to spare.

**Not covered:** motion (there is none), the engine's effects, any avatar but the stand-in, the crowd as it stands during a show-off, and every frame between the key poses.

---

## 2026-11-30: The Meteor Dunk as the default: a focused regression check after switching

**Build:** `showoff-advanced` with the Meteor Dunk promoted (no switch; `DevFlags.meteorDunkLegacy` off), rebuilt and run in the Studio playtest. **Kind of evidence:** real show-offs started through the SHOW OFF button and the dev link in the running playtest, driven by an agent with nobody at the controls; state, output and the camera read back; the lead read the agent's report. Not a person watching at full speed. Asked for by Andrew after his approval ([[Decision Log]]).

**Run, and the result:**
- A real move 6 show-off on the late-game profile at the party: the new move played with no switch set; the payout landed, the crowd locked in, and the HUD, control and camera came back.
- A second show-off straight after the cooldown: works. The same at OVERTIME: works.
- The early profile with move 6 selected, two real show-offs in a row at the party: both work.
- Moves 1 to 5, 7 and 8 once each at the party on the late-game profile: all played to the end, no errors.
- Reduce Effects on, then Reduce Motion on, with move 6: plays, no errors.
- The rollback: `meteor old` plays the procedural move, `meteor new` brings the clip back.
- Output clean apart from the known `rbxassetid://203785492` lines ([[Known Issues]]).

**Two faults found during the promotion, and fixed.** A move's clock (`ctx.progress` in `CharacterFX.playMove`) never ended if the performer left, reset or respawned in mid-move, so effects and the dimmed stage lights could be left behind; it now ends with the move, its replacement or the performer's rig. Tested by respawning in mid-flight: every `MeteorFX` part gone, both light shafts back. And the fire's tail and the shoulder streaks read as a flat board beside him for about five frames of the dive when the lens looked straight along them; they now stop drawing while seen end-on.

**Not covered:** two real players in one server (a multi-client test could not be started from the agent's tools; checked by reading the code, a spectator-style preview from the player's own camera, the mid-move respawn and back-to-back show-offs); a real phone; the sound, by the lead. The playtest was left as the normal game: rollback off, the early profile.

---

## 2026-11-30: The shared camera's stopgap: an offline sweep at five sizes and live probes

**Build:** `showoff-advanced` with the two-line stopgap in `WorldSpec.clampCamera` and `ShowOffController.cameraFor` ([[Advanced Show-Offs]]). **Kind of evidence:** offline, `tools/lab/sight.py` against the real party and OVERTIME dumps with the measuring agent's rebuilt camera, for moves 1, 2, 3, 5, 7 and 8 at character scales 0.8, 1.0, 1.2, 1.48 and 1.6; live, `tools/studio/sight_probe.luau` from the game's real camera on the late-game profile (scale 1.48); recordings at 30 fps read as contact sheets. By agents from the lead's briefs; the lead read the tables, reports and stills. Working files (local): `review/showoff-advanced/stopgap/` (`sweep_table.txt`, `sweep_aim.txt`, recordings, `stills_aim12/`).

**Before, at the party (offline):** from scale 1.2 up the gate filled 47 to 100% of the frame in the second shot of every one of the six moves (moves 1 to 3 too: nothing hidden there, but the picture was the gate). Head, torso or ball were hidden on frames 64 to 80 (move 5), 72 to 104 (move 7) and 82 to 127 (move 8) at 1.48, a few more at 1.6, and move 8 already from 1.2.

**Choosing the aim.** Eight candidate aim points for the second shot were swept. The first value tried cleared the gate but put frames out of the picture for big characters: the ball on one frame of move 5 at 1.48 and two at 1.6, and five frames of move 8 at 1.6. The value now in the code has no frame out of the picture at any of the five sizes, adds no hidden frame and has no gate in the shot; he is about 3% smaller in that shot offline (1 to 4% in the live medians).

**After (offline):** no gate part in the second shot at any scale; no hidden frame except one, move 8 frame 58 at 1.6 only, which was hidden before as well (in the first shot).

**Live, second shot, late-game profile:** moves 5, 8, 2 and 7 at the party and move 8 at OVERTIME: no hidden frame, no frame out of the picture, no gate part in the picture. His size in that shot: about 0.21 to 0.31 of the frame's height at the party and 0.15 to 0.19 at OVERTIME; offline, for small characters, down to about 0.10.

**Seen in the recordings, which the probe cannot see:** in move 8 the shared impact effect still whites out the frame round the impact; in move 5 he sits behind the impact's translucent dome near the bottom of the picture for a moment. Recordings: moves 5, 7 and 8 at both venues on the late-game profile, and moves 5, 7 and 8 at the party again after the final aim; the move 5 take after the final aim dropped frames because Blender was rendering at the same time (noted in its report file).

**The rule against the clips' cameras** (computed by the lead from the clip's own data, `assets/exports/animations/meteor_dunk.json`; not probed live). `limitClipCamera` passes clip cameras through `clampCamera`, so the party rule applies to them too. The Meteor Dunk's party camera is at most 8.99 studs behind the stage (frame 72, high in the dive), 14.4 at the 1.6 cap and 14.9 at the largest scale checked (1.66): under the limit at every size, so the rule moves no frame of it. Its OVERTIME track is not affected. The Windmill Dunk's camera stays far short of the limit.

**Not covered:** sizes other than 1.48 live; devices (aspect ratios by projection). Not changed by the stopgap: the first shot still has the gate's pillars and beam behind him (not in front of him), and nothing changes at OVERTIME.

---

## 2026-11-30: The Meteor Dunk pilot in Roblox: both venues, two character sizes, behind a flag

**Build:** `showoff-advanced`, the game rebuilt with `tools\dev.ps1 cycle`, `DevFlags.meteorDunkPilot` on for the session (off by default); the animation lab for the first checks. **Kind of evidence:** the game's real camera, body parts and ball read by script on every frame (`tools/studio/sight_probe.luau`) in the real party venue and in OVERTIME, on Andrew's avatar at the early profile's size and the late-game profile's; frames frozen in the game and compared by script with the clip rebuilt from the Blender data (`tools/blender/huss_replay.py`); Studio recordings at full speed with the window in front; stills. By Opus agents from the lead's briefs; the lead read the numbers, the stills and the recordings' frames. The lead does not judge motion and cannot hear the game. Working files: `review/showoff-advanced/meteor/roblox/` and `review/showoff-advanced/meteor/v4/`.

**What was run.** The clip exported from `assets/blender/animations/meteor_dunk.py` with a camera track for each venue; the pilot at the party and at OVERTIME at both sizes, with its effects and in the camera-only mode; today's move with the flag off, for comparison.

**Flag off is unchanged.** Slowed previews of move 6 and of the Windmill Dunk, compared frame by frame with recordings made before the pilot's code existed: camera positions agree to a few hundredths of a stud on average and the field of view is identical. The Windmill Dunk's clip re-exports byte for byte.

**Visibility, all 157 frames, from the real camera:**
- Head, torso or ball hidden behind a part of the venue: no frame, at either venue or size.
- The party's `GateSign` and `SignFrame`: in no frame. Any other part of the gate: none at the early size; at the late-game size on frames 0 to 2 and 22, under one percent of the picture.
- Outside the band the letterbox leaves, at six aspect ratios from 4:3 to Studio's own 2.47:1: no frame in the slowed runs, apart from one sample (OVERTIME, late-game size, frame 85) in which the body was read one frame behind the camera; and no frame at real speed after the fix described below.
- His size (the vertical extent of head, torsos and legs in the picture): 0.34 to 0.61 of the frame's height, 0.44 to 0.52 on the hit. The reference's own figure agrees to 0.01 on average.

**A defect found in the full-speed recordings, and fixed.** The lead went through the first real-speed recordings frame by frame and found the performer at the top edge of the picture for two or three frames of the tuck at OVERTIME. Cause: `CharacterFX` poses the body on `RunService.PreSimulation` and the cinematic sets the camera in a render step, so at full speed the body was one rendered frame behind the lens (over two studs during the fall). A slowed probe cannot see it. For clips that carry a camera per venue the camera now reads the clip time the body was posed at (`move.clipTime`); the shared camera and single-camera clips are untouched. Re-checked at real speed at both venues and both sizes: camera and body agree to the measuring step (0.06 of a clip frame) through the flight and the fall, and no head, torso or ball point leaves the visible band at any of the six aspect ratios. All own-camera takes were recorded again after the fix.

**Against the reference.** Frozen on 18 frames at both venues: body parts and ball within 0.08 of a stud of the rebuilt clip, the camera within 0.09 of a stud and 0.16 of a degree, the lens within 0.18 of a degree; the largest differences on the two fastest frames. The kept flight altitude (`ClipPlayer:keepAltitude`) gives the same top height above the stage at both sizes to about a stud, and the ring's plane is crossed on the same frames.

**Effects.** The Blender stand-ins cover at most 4% of his body's sample points on any frame through the final cameras and never his head (`huss_fx.covering`). The Roblox effects (`MeteorFX`) were stepped through frames 30 to 112 at both venues and sizes and corrected where they stood between lens and performer or read as solid boards; what remains is listed in `review/showoff-advanced/meteor/roblox/`. The stage's lights fade for the flight and come back; the pilot leaves no parts behind.

**Recordings** (`review/showoff-advanced/meteor/roblox/final/`): camera-only and with effects at both venues, with effects at both sizes, a fixed camera in the lab, today's move at the party on the late-game profile, and 16:9 copies made by resizing Studio's window. About 30 frames a second, no black frames. Studio's recorder is silent on this PC.

**Not covered:** motion and sound judged by a person; the look of the effects beyond stills; a real phone; the largest character size the game allows and other body shapes, live; more than one player.

---

## 2026-11-30: Why THE PARTY sign fills the show-off camera, measured in the real venue

**Build:** `showoff-advanced` at its head, the running Studio playtest (party and OVERTIME). **Kind of evidence:** the game's real camera, body parts and ball read by script on every 30 fps frame of a show-off (a slowed preview, and one show-off at full speed that agrees), each line from the lens to head, torsos, hands, feet and ball tested against every visible part's real shape; stills of the worst frames. By an Opus agent from the lead's brief; the lead read the report and the stills. Working files: `review/showoff-advanced/venues/` (`SIGHT_REPORT.md`).

**The cause.** Moves 5 to 8 have no camera of their own and run under `cameraFor` in `ShowOffController`. Its second shot stands behind the performer, and every offset is multiplied by the character's scale. The party's gate stands behind the stage (`WorldSpec.Party.gateZ`), and `WorldSpec.clampCamera` only knows OVERTIME's room, so nothing keeps a camera out of the gate. The character grows with rebirths (`Formulas.characterScale`), so the camera moves back as the player progresses.

**Measured, Meteor Dunk at the party, Andrew's late-game avatar (scale 1.48):**
- Frames 0 to 17: clear.
- Frames 18 to 68 (1.7 s): in the picture but 0.02 to 0.07 of its height, 111 studs up; 99 to 100% of the frame is sky.
- Frames 69 to 86 (0.6 s): above the top of the picture at every aspect ratio; the gate fills 66 to 87% of a 16:9 frame, the sign board alone 45 to 69%.
- Frames 87 to 90: in the picture and behind the sign or the beam.
- Frames 91 to 125 (1.2 s): seen through the arch at 0.15 to 0.17 of the frame's height; the gate still covers 62 to 68% of it.
- Frames 126 to 156: clear, 0.44 to 0.48.

**It depends on the character's size.** Rebuilt for scales 0.8, 1.0, 1.2 and 1.48 with the recorded body scaled: at 0.8 all four moves are clear; at 1.0 the Meteor Dunk's camera passes inside the gate's beam; at 1.2 the Meteor Dunk and ASCENSION are hidden; at 1.48 all four are (the Tornado and the Galaxy by the beam, ASCENSION and the Meteor Dunk by the sign). Roughly from four rebirths on. Every capture of phase one was taken on the late-game profile, which is why they all show it.

**It does not depend on** the field of view (the hidden frames are the same; the out-of-picture frames would need 104 to 161 degrees) or the aspect ratio (the same frames at 4:3, 16:10, 16:9, 19.5:9 and 21:9).

**OVERTIME.** No gate. The first shot looks up through the roof's opening with the ceiling covering up to three quarters of the picture and roof parts crossing him; in the second he is above the roof and so behind the ceiling for about half a second. The DJ booth and the signs never block. No always-on-top interface element covers him during a cinematic.

**A change that would clear the gate for the moves still on the shared camera (tested, not made):** a rule for the party in `clampCamera` that keeps a camera on the stage side of the gate, and the second shot aimed nearer the stage. With both, no head, torso or ball point is hidden in any frame of moves 5 to 8 at the four scales, and the gate is out of the second shot. It is with Andrew as a proposal; it changes how the production moves look.

**Tools this left:** dumps of both venues' real geometry, `tools/lab/sight.py` (the same test offline, for any clip or camera idea) and `tools/studio/sight_probe.luau` (live). On the Windmill Dunk the two agree with each other and with the game: camera within 0.05 stud, 1064 of 1064 hidden-or-not verdicts the same.

**Not covered:** scales other than 1.48 are the recorded body scaled, not a live avatar of that size; the cap, 1.6, was not run; aspect ratios are by projection, not on devices.

---

## 2026-11-29: The Meteor Dunk's references: blocked in Blender, reviewed in four rounds, not played in Roblox

**Build:** `showoff-advanced`; Blender 5.3 run headless from scripts. **Kind of evidence:** Blender renders read as frames by the lead (pose sheets from the side, the front three-quarter and below; frames through the move's own cameras with schematic sets of both venues; a strobe of the flight; full-speed videos made for Andrew), and the build's own numeric checks. Nothing was exported to the game and nothing was played in Roblox.

**What was made:** `assets/blender/animations/meteor_dunk.py` (body, ball, four cameras, events), `tools/blender/huss_venue.py` (the party and OVERTIME as schematic sets, with the moon and the rings), `tools/blender/huss_fx.py` (stand-ins for the effects, and a ray check of what they cover). Built by Opus agents from the lead's brief and four rounds of notes.

**Checks the build runs on every frame:** a held ball never under the floor, planted feet do not drift, nothing under the ground, no stall in anything fast; the ball's distance from its vertical line during the fall; how much of the body each effect stand-in covers from that frame's camera.

**What the reviews changed:** the first shot became one unbroken shot from the call to the top of the flight; the landing pose was restaged with the other foot forward so nothing crowds the ball arm; the spread pose at the top was swept back; the breath on the ball was stood upright so the face is clear; the fire's head was made smaller and the fall shot's camera was moved off his line of travel after the ray check showed the fire hiding his head there; the moon was moved off the ball so the fire reads.

**Not judged:** motion at full speed (the videos are for Andrew), sound, and anything in Roblox. Effects are stand-ins: shape, size, place and timing only.

---

## 2026-11-29: The picture at the top of the Meteor Dunk's flight, in the engine

**Build:** `showoff-advanced`, the running playtest. **Kind of evidence:** Studio captures of the running game, looked at. Runtime-only changes for the captures (a pinned field of view, the stage's light shaft hidden) were removed afterwards and the profile reset.

**What:** today's Meteor Dunk frozen at its top (`preview 6`, `freeze`), the camera placed on the stage on the line from the performer away from the moon, a long lens. At the party and at OVERTIME.

**Seen:**
- The moon is behind him at both venues from that line, about 12 degrees across. At OVERTIME the oculus's gold ring sits round the picture when the camera is on the stage floor.
- **The stage's light shaft stands between the lens and him** when it is on: it fills the lower half of the picture.
- From 18 studs up at OVERTIME the truss and one of its moving lights cross the picture; from the floor they do not. At the party the string of bulbs is outside the picture at this lens from the floor.
- Searchlights (party) and the club's moving lights sweep through the sky and can cross him.
- He is an unlit silhouette: the old procedural moves do not drive the performer's key light.
- **A side effect:** teleporting to OVERTIME paid the profile its first-visit fee. The profile was reset with `scenario early` afterwards.

**Not shown by this:** the proposed pose, height or lighting. It is today's move, 75 studs up.

---

## 2026-11-29: The space above both stages, measured for the Meteor Dunk

**Kind of evidence:** scripts run on the server of the running playtest (`dev.project.json` build, branch `showoff-advanced`, no code changed), read back as numbers; and the builders' source. No picture was judged.

**Why:** Andrew asked for the Meteor Dunk's height to be designed around OVERTIME's real geometry, not a guessed number ([[Decision Log]]).

**How:** upward raycasts from a polar grid over each stage; then, because decoration is built with `CanQuery` off and raycasts pass through it (`BuildKit.decor`), a geometric test of every visible part in `Workspace.World` (3,049 parts) against the vertical axis through the mark and against the sight lines of the planned cameras.

**Found:**
- **OVERTIME's ceiling is open over the stage.** `ClubBuilder` leaves a square hole 26 studs across centred on the stage (the oculus), with four corner fillers and a ring of twenty neon segments 13 studs in radius just under the ceiling. Measured from the stage top: ring 44.2 to 44.8 up, ceiling underside 44.7, top 46.7; the corner fillers come within 11.9 studs of the vertical axis, the ring 12.6, the ceiling 13.0. Nothing else is within 14 studs of the axis above 6 studs except one truss: its underside is 38.0 up and it passes 7.0 to 8.4 studs in front of the mark. Rays straight up from the mark hit nothing.
- **Phase one read this wrongly.** It reported the Meteor Dunk's top as above the club's ceiling, as if the ceiling were a limit. The number was right and the conclusion was not: over the stage there is no ceiling. What does stop at the ceiling is the camera (`WorldSpec.clampCamera` keeps it below 42.7 studs above the stage).
- **The party** has open sky over the stage. A string of bulbs crosses 9 studs in front of the mark, 16.7 studs up at its lowest and 20.7 at its ends, with two more strings running from its ends to a disco ball 34 studs in front; the gate is 18 studs behind (pillars to 17 studs, beam to 20, sign to 27). Nothing visible is within 8.6 studs of the axis.
- **The moon is nearly overhead at both venues:** 82.5 degrees up (`Lighting:GetMoonDirection()` with the clock and latitude `WorldBuilder` sets), 13 degrees across. In the performer's own space it is 6 degrees off vertical at OVERTIME and 4.5 at the party, in different directions, because the two stages face different ways.
- **Both venues have the same light shaft over the stage** (`StageBeam`: starts 16 studs up, 13 studs wide at the bottom, orange, additive). A camera looking up the axis looks through it.
- **Sight lines:** the Meteor Dunk's camera positions were tested against every visible part at both venues, to the performer at the floor, mid-flight and the top: first the positions of the first plan (one was inside the party's string of bulbs and was moved), then, at the end of the day, the final ones (the call's start, glide and resting points, the fall, the impact, and the three points of the last shot). All clear, and OVERTIME's camera limit moves none of them.

**Not checked:** how any of it looks. These are positions and intersections.

---

## 2026-11-29: Does a Blender frame predict the game? Yes; and a correction to phase one

**Build:** `showoff-advanced`, the running playtest (no game code changed). **Kind of evidence:** numbers read by script from the game with the Windmill Dunk frozen at exact clip times, compared with numbers computed from the clip's data; stills only as illustration. The files are local, in `review/showoff-advanced/validation/`.

**Why:** phase one reported a real avatar 1.2 to 1.9 times taller in the frame than Blender's stand-in, and Andrew asked for that resolved before Blender is relied on ([[Decision Log]]).

**How:** `preview 4 true` with `freeze` at ten clip times across all five shots; on the client, the camera, every body part, every accessory and the ball read as positions and as projected screen boxes. On the Blender side, `tools/blender/huss_replay.py` (new) rebuilds each frame from the clip's data the way the game plays it, on the stand-in rig and on Andrew's avatar as measured by `tools/studio/avatar_dump.luau` (new).

**Result:**
- **No transform is wrong.** Game against rebuild, worst over the ten frames: body parts and ball 0.001 stud, camera 0.0006 stud and 0.0001 degree, field of view 0.002 degree, screen positions 0.0001 of the frame.
- **Andrew's body is the stand-in's size in the frame** (0.97 to 0.99 times). His hip height and the stand-in's differ by 2%, and the camera moves out by the same ratio.
- **Correction to the entry of the same date below ("Moves 5 to 8 as they play today"):** its "1.2 to 1.9 times" was a measurement artefact. The Blender side had measured two skeleton points (inside the head, under the ankle) and not the body's outline, which alone is 1.17 to 1.54 times; the Roblox side was read by eye from a small recording and included his hair, antlers and saber (hair adds 3 to 22% to his height in the frame, every accessory together 13 to 48%).
- **Studio's device emulator draws the 3D picture larger than the emulated screen:** 5.25% at the 750 by 381 preset, and a little higher. The 3D is rendered for the whole viewport panel and the emulated screen is a rectangle inside it. So framing judged in the emulator reads about 5% large. A real phone was not measured.
- **`huss_review.film` could disagree with the exported field of view** for a camera whose sensor fit is not vertical. None of the Windmill Dunk's cameras is; the function now renders any camera with the field of view the export writes.
- **The letterbox on this screen** hides 0.108 of the height top and bottom (0.089 on a 16:9 desktop).

**Cost to Andrew:** the measurement held his playtest's camera twice, about seven minutes in all.

**Not covered:** times inside a clip's blend in and out; the camera limit inside OVERTIME; other avatars; a real phone.

---

## 2026-11-29: Correction to the entry below: why the takes were at half rate

**Evidence:** the project's own notes; no new measurement. The entry below lists the recorder's rate (about 15 frames a second for the takes of moves 5 to 8, 30 for the earlier recording) as not explained. It was already known: Studio draws, and so records, an unfocused window at about half the rate of a focused one ([[Visual Verification]], [[Animation Clip Pipeline]]). The takes' rate matches an unfocused window; whether Studio was in front during them was not read.

**Result:** not a new limit. Captures that must resolve single frames are taken with Studio's window in front.

---

## 2026-11-29: Moves 5 to 8 as they play today, and the reference tools tried

**Build:** `showoff-advanced` at 692014c (`main` as merged that day; no code changed), the playtest already running. **Evidence:** thirteen Studio recordings in the device emulator (624 by 288, about 15 frames a second with uneven gaps), cut into contact sheets and key-frame boards and read by eye; a read-only audit of the code; a headless Blender run set against an earlier recording; one design canvas published and not seen; two calls to Studio's animation generator in a scratch place. Files: `review/showoff-advanced/` (local: `current/`, `audit/`, `tools/`, `refs/_local/`, `index.html`).

- **The takes:** Tornado Handles, Meteor Dunk, Galaxy Dribble and ASCENSION, each as a real server-driven show-off at the party and at OVERTIME and as a lab preview from a fixed camera in front of the party stage with the HUD hidden; ASCENSION once more at the party with reduced effects. The profile was `scenario max`; every show-off was forced, so the venues' locks were bypassed. A marker drawn for the first 0.3 s of a move gives its start in the recording, late by up to about 0.1 s. No sound (none can be captured here).
- **Tornado Handles:** at the party the second shot (about 2.1 to 3.1 s) is behind the venue's arch and sign, which cover most of the frame; a bright wash from about 2.9 to 3.3 s. From the fixed camera the head and upper body leave the top of the frame from about 0.4 to 1.0 s and the frame is white from about 2.9 to 3.5 s.
- **Meteor Dunk:** at the party the camera follows upward: sky and the moon with a streak where the performer is from about 0.5 to 1.9 s, the venue's sign across most of the frame from 2.3 to 2.9 s, the performer not clearly seen until about 3.8 s of 5.2. At OVERTIME the camera looks up at a ring in the ceiling from about 0.5 to 2.3 s, then a wide shot with the performer small. From the fixed camera the performer is out of frame from about 0.5 to 2.9 s and the frame is white from 3.3 to 3.8 s.
- **Galaxy Dribble:** at the party the sign and arch take most of the frame from about 2.2 to 3.3 s; at OVERTIME a wide shot from 2.2 to 4.2 s with the performer small in the crowd and a purple wash from 3.3 to 3.9 s. From the fixed camera a cyan wash from about 1.1 to 1.7 s and a magenta and white one from 3.1 to 4.0 s.
- **ASCENSION:** at the party the sign fills the frame from about 2.6 to 4.4 s and the performer is not visible; at OVERTIME a wide shot from 2.7 to 4.6 s, the performer small under a large ball. From the fixed camera the performer is out of the top of the frame from about 1.8 s, the frame white from 3.6 to 4.4 s, the performer back at about 4.5 s. With reduced effects the camera plan and the shots are the same and the key frames look alike.
- **Blender, headless, on the Windmill Dunk** (the scene built in memory; nothing exported): the build took 0.51 s, eight frames through the clip's own shot cameras at 1248 by 634 took 13.4 s (1.68 s a frame), a ten-tile pose sheet 8.2 s, a strobe of 17 poses 46 s; the whole script 68 s. The first run crashed inside EEVEE with Andrew's Blender open; the same run repeated completed.
- **Those eight frames against a recording of the Windmill Dunk** (made the same day for the B Rail V2 pass; 30 frames a second): the four cuts give recording time = clip time + 0.762 s, give or take 0.016, and the clip playing at its authored speed (the cuts 2.602 s apart against 2.600). Where the ball is held, the ball and the horizontal positions sit within 0.02 to 0.03 of the frame of Blender's projections (the game's side read by eye on a 10% grid). The avatar stands 1.2 to 1.9 times as tall in the frame as the stand-in rig (head to foot 0.73 of the frame against 0.39 in the last pose); the cause was not found. In the game the bars are inset from the sides and the title hides the head at the top of the flight.
- **Blender through its add-on:** a request for a set of frames (`look`) timed out after 180 s and Andrew's open Blender did not answer afterwards. The add-on's image and video generators report that they are not in the installed version.
- **Claude Design:** a canvas with two boards for the Meteor Dunk as it is (a storyboard strip from six recorded frames with a timeline; an interactive timing view driven by the move's own numbers) was published. It was not seen rendered: the Browser pane is not signed in to claude.ai.
- **Gemini: not tested.** Signed out, its site refused to make an image. A pack of four reference captures and five prompts is in `tools/gemini-pack/`.
- **Studio's text-to-animation generator,** in a scratch place: a jump prompt timed out on the tool's side and left 0.63 s of crouch; a spin prompt returned in about 46 s with a 9 s clip of about one turn, an unwind and a drift of about five studs. Each is a `KeyframeSequence` baked at 30 keys a second with 22 poses, six of them joints an R15 avatar does not have; readable as data. **The second call uploaded its result to Andrew's Roblox account (`rbxassetid://70983271405345`) without asking, and the first may have.** The test stopped there. The scratch place was closed without saving.

**Result:** observations and tool findings only; the game is unchanged. Not checked: any of the four moves at full speed by a person, or with sound; why the recorder ran at about 15 frames a second here and 30 earlier; Gemini; the canvas as rendered; whether one asset or two were uploaded.

---

## 2026-11-29: B Rail V2 built and compared with A Crest, in Studio

**Build:** `ui-overhaul-2` at 47ea4b3 plus the changes (committed after), seven `dev.ps1 cycle` runs. **Evidence:** Studio's device emulator (Andrew's, 750 by 381, Roblox's real touch controls) and the UI lab's phone, small phone, large phone and Android presets inside it; recordings read as stills and frame sheets; measurements of the drawn pieces (`execute_luau`); the lab's `overlaps`; one real mouse click. Files: `review/mobile-hud-v2/` (local: `shots/`, `boards/`, `video/`).

- **The first build failed to compile:** `Hud.luau` passed Luau's 200 locals in one function (the file's own body). The phone designs' state and parts now live in one table (`mobile`), 189 locals left.
- **Measured on the 844 by 390 phone, before:** with the goal card and five boosts, the boosts already ended 3 pixels above UPGRADES (B Rail as compared on 2026-11-25 kept them there).
- **Iterations:** the counter first stood 9 pixels under the goal card with its bolt over the card's edge, and its group was sized by the bolt and the shadow (fixed: a set height, the counter at its top, a smaller bolt). The boosts first went in the top band beside the goal card: five of them, with their timers about 52 pixels each, ran 18 pixels into the title bar (moved beside the counter). There the last one met the bolt (fixed: room for the bolt). The receipt in the counter's row pushed the boosts across the screen for three seconds (moved under the row, over the HUD).
- **Final, worst case** (the alley: the goal card, five boosts, CERTIFIED BUCKET, 987T, a full tank) on the phone: the counter 15 under the goal card, its tab 8 above UPGRADES' bubble, 31 between the counter and UPGRADES, the boosts 13 under the card; `overlaps`: none on the phone, small phone, large phone, Android, tablet, desktop and console.
- **A real click** on the title bar opened TITLES.
- **Real show-offs** at the party and at OVERTIME: the amount flew to the counter above UPGRADES, the counter burst gold and counted up to the right total (16.4M + 18.8M = 35.2M), the receipt showed under the counter's row. At the first try the show-off's camera left the player on the right and the amount showed beside the counter, over the boosts (fixed: it shows clear of a side counter; re-recorded at the party, not at OVERTIME).
- **Reduced effects:** the payout flies without sparks.

**Result:** works as built in Studio, in emulation. Not checked: a real phone, a real finger, Andrew's own review.

---

## 2026-11-25: The mobile pass: three phone designs against the original, then the chosen one, in Studio

**Build:** `ui-overhaul-2` at b3c9832 plus the changes (committed after), five `dev.ps1 cycle` runs. **Evidence:** Studio recordings (624 by 288 from Studio's device emulator, which Andrew had turned on: a 750 by 381 touch screen with Roblox's real thumbstick, jump button and top bar) cut into stills and read as contact sheets; the lab's `overlaps` and `mobile` readouts; one real mouse click. Files: `review/mobile-hud/` (local: `shots/`, `boards/`, `index.html`).

- **Measured in the emulator** (`execute_luau`): Roblox's top bar is a band 58 tall across the top, its buttons ending 164 from the left (`TopbarInset`); the jump button 70 at 25 from the right and 20 from the bottom; the dynamic thumbstick's area the left 40% under the band's first third, its ring 74 resting at 29 from the left and 19 from the bottom. The game is landscape only (`LandscapeSensor`).
- **The comparison** (same scene and state: the party stage, early game, rewards and LOCK IN bubbles; then the late game with UNGUARDABLE and CERTIFIED BUCKET and four boosts; then the alley and the court off the stage), charging and full, on the emulator's screen and the lab's phone, small phone, large phone and Android presets with Roblox's controls drawn in. Original: the module 40% of the phone's width (49% on the small phone), the bar 360 design pixels (284 on the small phone). A Crest: 30% (36%), bar 499 (328). B Rail: 43% wide but 13% tall, in the top band; on the small phone and in the training zone it runs edge to edge with the goal card and boosts. C Profile: the top centre empty, the menus in one row in the band, which meets the goal card on the small phone. Long titles fit in all three.
- **The chosen design, refined** ([[Decision Log]]): after the first captures the plate went from 310 to 340 (NEXT MYTHIC HUSSER had shrunk), the tray from one line to two (it cut KEEP HUSSING · UP TO x2.4 short), FULL! from the right end to the middle. Final: the module 30% of the phone's width, 25% of its height (was 28%); the bar 499 on the phone, 446 on the emulator's screen (was 300), 525 on the large phone, 573 on Android, 328 on the small phone (was 284).
- **Checks:** `overlaps`: none on the four phone presets on the stage with four boosts and in the alley with the tray and the goal card (the right edge's 3 to 6 pixels between the boosts and UPGRADES there are the same in the original: [[Known Issues]]). A real mouse click on the module opened TITLES (its compact layout). Reduced effects: the full state held still. Tablet, desktop and console: the polish pass's HUD, unchanged. The tap target is 245 by 94 points on the emulator's screen.
- **Seen in the lab only:** at the `phone` preset drawn inside the emulator, SHOW OFF's label reads SHOW (it is drawn 11% small there); on the emulator's own screen it reads SHOW OFF ([[UI Lab]]).

**Result:** the chosen design works as built in Studio, in emulation. Not checked: a real phone, a real finger, Andrew's own judgement of the three designs.

---

## 2026-11-25: UI 2.0's polish pass (titles, energy, HUSS, badges, REWARDS, LOCK IN), in Studio

**Build:** `ui-overhaul-2` at 0961f6e plus the changes (committed after), four `dev.ps1 cycle` runs, Studio playtests driven by the dev link, the MCP's mouse, and recordings. **Evidence:** Studio captures; 60 fps recordings read as contact sheets; state read through the lab (`client status`, `client titles`, `client lockin double`). Files in `review/ui3/` (local): `before/`, `after/`, `deliver/`.

- **Before** (Andrew's own test session, still running): the counter and a 30-tall title pill at the top, HUSS ENERGY an 11-point caption, FULL and GO TO A STAGE 13-point tabs, bubbles 26 across, REWARDS opening on DAILY. Seen while capturing: with over an hour played, the gifts after the next showed a 0:00 timer instead of being ready.
- **Power and title:** DIALED 13% NEXT CERTIFIED BUCKET at the Studio window; title 1 (0%, NEXT ROOKIE), 11 (MAX!, EVERY TITLE EARNED, a crown), 7, 8 and 9 checked. A first build left the bar's fill at an older value when a refresh landed during its move (fixed: the move is cancelled) and wrote NEXT in gold that vanished over the gold fill (now white). Hover grew and tilted it and slid the knob; a press squashed it; the click opened TITLES (`status-press-open.mp4`). A new early title hung NEW TITLE! +20% HUSS POWER under the plate; a major one showed the NEW TITLE! banner with the plate lit under it (`title-up.mp4`).
- **TITLES:** the cards, the track and the mystery cards right at every title checked; it rebuilt itself when the title changed while it was open. Fixed during the checks: YOUR TITLE's tab under the window's own title tab, a hairline under the path (the scroll bar, drawn at thickness 0), BENCHWARMER broken in the middle of the word (names now fit whole words), a white ASCENDED card under a white name (now silver), the next card's line running out of its plate, and on a phone a fit of 0.82 (a shorter phone layout fits at 0.88).
- **Energy bar:** over the red carpet at the club's door the empty part shows the yellow post through it, and full it is solid gold with FULL! (`deliver/3-energy-before-after.png`); empty, half, nearly full and full captured; after a show-off it went back to the see-through body.
- **HUSS:** with nine taps the rings showed on each, gold on the third; at full the burst, then the rattle every 2.2 s with SHOW OFF popping after it; after the show-off it went back (`huss-cycle.mp4`). The first full colour was pale and washed out the white HUSS! (now a saturated gold). With reduced motion: the full look held still, no pings.
- **Badges and REWARDS:** with two gifts, a drill and the daily ready, REWARDS opened on GIFTS, the tabs showed 2, 1 and !, the HUD 4 and 4 TO CLAIM!; each claim lowered the counts at once and the last left no bubble; two ready gifts showed OPEN and READY.
- **LOCK IN:** the new lists at the Studio window and the phone preset (chips 21, about 11.6 points at its fit of 0.845); TAP AGAIN! with RESETS lit on the phone. A 60 ms double press did nothing in the Foil window and in the classic panel (both stayed at their level and timed out); a deliberate second press sent exactly one LOCK IN in each (level 1 to 2).
- **Devices:** the HUD at the Studio window and the phone, small phone, tablet, 1080p desktop and console presets: nothing overlapping; on the small phone the full HUSS comes within a few pixels of GO TO A STAGE ([[Known Issues]]). The classic look (F6) unchanged but for the REWARDS count.
- **Console:** only the known `rbxassetid://203785492` warning.

**Result:** the pass works as built in Studio. Not checked: a real phone, tablet or console, a real finger, a real gamepad (the status button's selection), full-speed judgement by a person.

## 2026-11-25: LOCK IN's consequences and confirmation, the final visual check, and input on this PC, in Studio

**Build:** `ui-overhaul-2` at 48bf86f plus the changes (committed after), four `dev.ps1 cycle` runs, Studio playtests driven by the dev link, the MCP's mouse and key events, and recordings. **Evidence:** the rebirth code read; Studio captures and 15 fps recordings read frame by frame; state read through the lab. Files in `review/ui2/final/` (local).

- **What a LOCK IN resets, from the code** (`ShopService.rebirth`, `DataService.newProfile`, `HussService`): spendable HUSS Power and this run's, HUSS Energy, all six upgrades (Lock-In Focus among them), the basketball and the moves back to the first ones, and the training meter. Kept: all-time HUSS Power and the rank, lifetime counters, venue lists and shows, training zones, the daily streak, drills, gifts, codes, running boosts, game passes and settings. The window's old chips left out HUSS Energy and Lock-In Focus.
- **The new chips:** three to a row in each panel at the Studio window (wide layout, fit 1), the tablet preset (wide, fit 1) and the phone preset (compact, fit 0.856; 0.901 before the second row): every label whole, nothing clipped. The first build wrapped the grid a column early (a cell a hair too wide) and the chips sat tight on the panel's edges; both fixed before the captures in this entry. "TRAINING ZONES" had read as one word (FredokaOne's narrow space).
- **The confirmation:** a press showed TAP AGAIN! with the gold bar filling, RESETS lit and the run's bar red with its line, then the white bar running down; a second simulated A 150 ms after the first did nothing; with no second press everything went back after the window (`lockin-flow/flow.mp4`). Two mouse presses 1.3 s apart showed LOCKING IN!, closed the window and started the new run (`lockin-flow/flow2.mp4`; a real LOCK IN in the test session, not saved).
- **Input on this PC:** no touch screen and no gamepad (`TouchEnabled` false, `GetConnectedGamepads` empty). `VirtualInputManager`'s `SendTouchEvent`, `HandleGamepadConnect`, `HandleGamepadButtonInput` and `SendKeyEvent` refuse the MCP's scripts (*"lacking capability RobloxScript"*), so no real touch or gamepad input could be made. The MCP's ButtonA key event reached LOCK IN's binding (it armed TAP AGAIN!).
- **Visual check with the uploaded art:** the HUD and every window at the Studio window and the phone preset (captures from earlier today and new ones): the pictures crisp at 2x, nothing clipped or overlapping. A ball bought by mouse: the press, the card's flash, ×35! flying up, IN YOUR HANDS, then the showcase moving on (`press/buy.mp4`). The Upgrades presses fell on the grey wait form (not enough HUSS Power), so no upgrade was bought in this check.

**Result:** LOCK IN says what it resets and keeps, and both of its presses answer at once. Not checked: a real phone, tablet or console, a real finger, a real gamepad.

## 2026-11-25: the uploaded art and icon atlases, in Studio

**Build:** `ui-overhaul-2` at 373b33e plus the ids (`uploads.json`, `Art.luau`, `Icons.luau` regenerated), two `dev.ps1 cycle` runs, Studio playtests driven by the dev link. **Evidence:** Studio captures judged by eye, and the image source of every visible picture read from the client.

- **Upload:** the six art atlases (`art_balls_a`, `art_balls_b`, `art_balls_c`, `art_moves_a`, `art_moves_b`, `art_forms`) and `atlas_glaze` uploaded through Studio's `upload_image` from `tools/ui/serve.py`. All seven fetched with `AssetFetchStatus.Success` and drew correctly on screen side by side (no moderation placeholder): the twelve balls, the eight moves, the seven forms, and the sticker icons with the shopping bag (`review/ui2/final/uploaded-atlases.jpg`, git-ignored).
- **In the game, preview off:** Basketballs, Moves and LOCK IN showed every picture and sticker icon from the uploaded atlases, none from the preview (captures `uploaded-balls.jpg`, `uploaded-moves.jpg`, `uploaded-lockin.jpg`).
- **The preview now stays out of the way:** after the second rebuild it did not load (`not needed: every atlas is uploaded`); the client's Lua heap after boot was 8.9 MB, against 18.9 MB when the preview had loaded.
- **Console:** only the known `rbxassetid://203785492` warning.
- **Known Issues closed:** the Glaze `ballwhite` icon tinting its own sticker edge cannot happen: the Glaze look keeps `ballwhite`'s classic drawing (finishing round), and with the art uploaded it only appears where a ball has no picture.

**Result:** the uploaded atlases are what the game draws. Not checked: a real phone, a tablet or a console.

## 2026-11-25: UI Overhaul 2.0's finishing round and the final recordings, in Studio

**Build:** `ui-overhaul-2` at 45bf9ef plus the changes (not committed), `dev.ps1 cycle` with the art and icon preview (`art_preview.py ball move form icons`), Studio playtests driven by the dev link and simulated mouse and keyboard. **Evidence:** Studio captures and recordings judged by eye; values read in the client. Files in `review/ui2/icons/` and `review/ui2/final/` (local).

- **Sticker icons:** every window and the HUD at desktop and phone with the previewed Glaze atlas: nothing clipped or misplaced; the shop bag in SHOP. Two fixes on the way: the HUD's menu was not rebuilt when the icons arrived; a window's plate icons kept the classic look.
- **Banners:** with REWARDS open, a reward notice was dropped and a zone, a hype and a town lock-in waited, then played in order once the window closed (`icons/banners-after-close.mp4`).
- **Upgrades and Settings, compact:** all six BUY buttons on screen at phone; the codes card's field, REDEEM and answer together.
- **Venues:** two stand-in venues (a row of four, scrolled to the end) and a stand-in zone, each shown in full; removed after.
- **Fourth review:** a slider dragged while the lab changed HUSS Power every 0.4 s landed where released (20%); three quick D-pad steps during changes gave +30%; a refused code gave NOT A CODE with one ding; a classic HUD reached by F6 compared instance by instance (472) with one from a session started in classic: only the energy fill's level and two live meters differed (game state, not look).
- **Final recordings** at the Studio window size, about 30 frames a second: `tour-hud`, `tour-balls`, `tour-moves`, `tour-lockin` (a real LOCK IN with the arming moment), `tour-upgrades`, `tour-rewards`, `tour-settings`; stills `final-<window>-off.jpg` and `-phone.jpg`.

**Result:** the finishing round built and checked in Studio. Not done: a real touch screen, a real gamepad, the uploads.

## 2026-11-25: UI Overhaul 2.0 Stage 3B (the Glaze everyday windows), LOCK IN's arming moment and the Stage 3A review's fixes, in Studio

**Build:** `ui-overhaul-2` at d1f24b5 plus the changes (not committed), `dev.ps1 cycle`, Studio playtests driven by the dev link, Studio's simulated mouse, keyboard and gamepad buttons. **Evidence:** Studio captures and recordings judged by eye against the boards; state read through the lab; console output. Files in `review/ui2/stage3b/` and `review/ui2/stage3a/` (local).

- **Every window at every preset:** UPGRADES, SHOP, SETTINGS, REWARDS (DAILY, DRILLS, GIFTS) and VENUES at desktop, laptop, the Studio window, console, tablet, phone and phoneSmall: nothing off the canvas; on the compact layout a window too tall for the screen scrolls its body. Fixed on the way: a dashed outline with too many points (a NumberSequence holds twenty) that stopped UPGRADES from opening; the window heights; the tab row's place; compact daily tiles too narrow for the boost chip; the codes card's footnote cut at the TV size; GUIDE ME's words.
- **States:** upgrades affordable, not affordable (grey with what is still needed), MAXED, the x10 and MAX quotes; a daily reward to claim and claimed; a drill in progress, ready and DONE; gifts waiting and ready; all three code answers; venues early (the requirement and its bar) and mid; GUIDING.
- **Actions for real in a test session:** an upgrade bought (and four fast presses: each landed, with the card's pop, the bar and the rising +1: `upgrade-buy.mp4`), the daily reward claimed (`claim.mp4`; the reward banner drew above the window), a drill claimed, a gift opened (`claim-gift.mp4`), a code redeemed (then refused as used, and a made-up one as not a code), GUIDE ME pressed and pressed again to stop. The shop's on-sale branch with stand-in ids: the press logged, no prompt opened.
- **Input:** a volume slider dragged with the mouse (after making its knob pass presses through) and stepped with the D-pad; the bumpers switch REWARDS' tabs. REDUCE EFFECTS on: the windows appear without the spring and buying has no pop or rise (`reduced.mp4`).
- **LOCK IN:** two clicks 80 ms apart did not LOCK IN; two presses 0.7 s apart did; one press timed out. With the button selected by a gamepad, one A only armed it. The compact ladder and the next form's name at phoneSmall (`stage3a/lockin-fix-phoneSmall.jpg`).
- **Stage 3A review:** with `foil delay 2`, a ball bought while the device changed mid-request landed, showed in the rebuilt window, and the next BUY worked.
- **Classic:** `look classic` shows UPGRADES, REWARDS (store, settings) and VENUES as before. No UI errors or warnings in the console (one known asset warning, [[Known Issues]]).

**Result:** Stage 3B built and checked in Studio. Not done: a real device, a real finger's drag, a real gamepad, a real Robux prompt.

## 2026-11-25: UI Overhaul 2.0 Stage 3A (Foil Moves and LOCK IN), the collection's polish and its review fixes, in Studio

**Build:** `ui-overhaul-2` at 09cd8a7 plus the changes (not committed), `dev.ps1 cycle` with the art preview for balls, moves (the repainted pictures of 8dac3f3) and forms, Studio playtests driven by the dev link and simulated input. **Evidence:** Studio captures and recordings judged by eye against the boards; state read through the lab; instance counts read in the client. Not a person at full speed, not a real device. Captures in `review/ui2/stage2/` and `review/ui2/stage3a/` (local).

- **The collection's cost while open** (instances / UIStrokes inside the window): before, 3,010 / 624 in either view on the wide layout and 3,007 / 624 on the compact one; after, 842 / 145 in the showcase and 1,319 / 229 in the grid (wide), 689 / 121 and 1,316 / 229 (compact). The showcase keeps only the cards in view; a view's cards exist only while it is on screen.
- **Light, halo, dim, type, the sign:** before and after at desktop (`light-before.jpg`, `light-after.jpg`, `times-before.jpg`, `times-after.jpg`); LuckiestGuy draws the multiplication sign at the face's weight. Compact labels raised to 15: the flavour line (13), the card number (12.5 and 15 for the grid's 14), the hint (14), the wallet's note (13), the button's "more to go" line (12), the gamepad glyphs (13), the grid card's NEXT flag (13); the comparison line no longer shrinks under 15.
- **One request at a time:** with `foil delay 2`, a press on BUY, a close and reopen at once and a second press bought exactly one ball (the reopened window showed BUY on ball 5; the second press did nothing; then IN HAND). Buying, browsing, the grid and back, the buy sequence and REDUCE EFFECTS re-recorded after the changes (`polish-browse-buy.mp4`, `polish-reduced.mp4`).
- **Moves:** all eight presets: nothing off the canvas or overlapping. A move bought for real (Tornado Handles: the card's pop, the meter, the stage moving on to Meteor Dunk, which was not affordable: the grey form) and another equipped (Spin Cycle: EQUIP, then the EQUIPPED plate and the cyan ring), a locked move (BUY METEOR DUNK FIRST) (`moves-buy.mp4`, `moves-state-*.jpg`). Simulated D-pad and L1 browse, A equips, the A glyph and B glyph show at the console preset. `click Move_2` equips in Glaze.
- **LOCK IN:** not yet (41.2B / 75B: the grey plate with EARN 33.7B MORE THIS RUN), ready, the confirmation (TAP AGAIN! with its bar) and its timeout back to LOCK IN after the window, a same-form level (3: NEXT is Flame On a little bigger, the LEVEL 5 tag on Thunder Chest), the last form (12) at desktop; all eight presets. A held A armed the confirmation once and did not send it. A real LOCK IN with two presses (`lockin.mp4`): the window closed, the game's LOCKED IN banner and everything after it as before; ball and move went back to 1.
- **REDUCE EFFECTS** (`stage3a/reduced.mp4`): both windows appear without the spring, the programme does not deal in, no bob, rays, breath or sweep.
- **Classic:** `look classic` shows the MOVES and LOCK IN panels as before (`classic-moves.jpg`, `classic-lockin.jpg`). No UI errors or warnings in the console.

**Result:** Part 1 and the nine review items done; Stage 3A built and checked in Studio. Not done: a real device, a real swipe or gamepad, the art stand-ins seen.

## 2026-11-25: UI Overhaul 2.0 Stage 2 (the Foil Basketballs collection) and the Stage 1 review's fixes, in Studio

**Build:** `ui-overhaul-2` at b059ce5 plus the Stage 2 changes (not committed), `dev.ps1 cycle` with the dev art preview's data (`python tools/ui/art_preview.py`, balls at 511 px), Studio playtests driven by the dev link and by Studio's simulated mouse, keyboard and gamepad input. **Evidence:** Studio captures and three recordings judged by eye against the four Basketballs boards; positions read in the client in design pixels; state read through the lab (`balls info`); per-frame values sampled in the client; a fingerprint of the HUD's drawing (every element's place, size, colour, corner and outline, per HUD group) before and after a refactor. Not a person playing at full speed, not a real device. The captures are in `review/ui2/stage2/` (local).

- **Matches the desktop board:** at the `desktop` preset (a 1280 by 720 canvas) the window's inside starts at (71, 109), the title tab, its icon, the close button, the meter's well, the count, the wallet, the grid key, the featured card (529, 192, 222 by 362), the first neighbour, the ledge, the big button, the comparison line, the hint and the left arrow were all within 1 design pixel of the board's numbers (`foil2.css`). The grid's twelve cards sit on the board's grid. The real art showed through `Art.override`.
- **Every preset, showcase and grid:** desktop, laptop, the real Studio window, `wide`, console, tablet, phone and small phone. The wide layout at desktop, laptop, the window, `wide` and tablet; the compact one at console, phone and small phone (scaled to 0.887, 0.950 and 0.915 to fit, touch controls back up by up to 1.09). Nothing off the canvas. Two things fixed on the way: the compact grid's second row ran 9 past the window's inside edge (as on the phone board) and its NEXT flag met the count; the COMPLETE pill ran under the wallet on the desktop canvas.
- **States:** `fresh` (in hand, next, locked), `mid` (owned, in hand, next, locked), `broke` (next, refused), `max` (in hand with COMPLETE, the crown, the full-gold hairline and the confetti; owned). Every strip, plate and the button's five forms showed as `tokens.json` says. Note: `scenario mid` cannot afford the next ball (2.4M against 5.7B); the affordable state was seen with `server power 6.1e9`.
- **Buying:** a real purchase from the showcase (`buy.mp4`): the card's flash and lift, the seal on the ball it replaced, IN HAND moving, the slot and count, "x16!" flying up, then the showcase on the next ball; the server's state matched (`balls info`). A refused one (`broke`) put the server's own words on the comparison line for 2.5 s with a small shake and changed nothing (a toast would be under the window). `click BuyBall_<n>` works in both looks.
- **Browsing (`browse.mp4`):** arrows, two meter slots, the key to the grid, hover on grid cards, a pick back to the showcase. Keyboard Left and Right browse. Simulated gamepad buttons: L1 and D-pad left browse, Y switches to the grid, D-pad right and down move the white focus ring there, A picks (the showcase opened on that ball), B closes; after closing no binding was left (`ContextActionService`). Glyphs and focus rings show at the console preset. Escape opens Roblox's menu, as before; it never closed a panel.
- **REDUCE EFFECTS (`reduced.mp4`):** the window simply there, steps without overshoot, the grid cross-fade, a purchase without pop, seal, fly-up or confetti; nothing moving by itself.
- **The art preview:** twelve balls at 511 px decoded in 1.0 to 2.5 s after the client started, a few milliseconds a frame; the release project (`default.project.json`) builds without the data (714 KB place against 4.9 MB) and the dev project builds when `devart/` is absent.
- **Lua heap** (sampled through the lab, garbage-collected, so a band rather than a number): about 12.7 to 15.2 MB closed and 12.7 MB open with the preview off; 13.8 MB closed and 17.7 MB open with it on; 15.7 to 18.8 MB while decoding. No climb seen. The twelve EditableImages (about 12.5 MB of pixels) are outside the Lua heap and were not measured.
- **Classic:** `look classic`, `open balls` showed the BASKETBALLS panel as before Stage 2 (`classic-balls.jpg` against `classic-balls-before.jpg`); a look switch with the window open reopens it in the other look.
- **Stage 1 review's fixes:** holding the on-screen HUSS button and pressing F6 used to leave HUSS tapping by itself; after the fix there were 0 taps in the 3 s after the switch (8 in 2 s while held, the control). Six quick taps in classic: the button's scale never passed 1.04 (the hover), so the third HUSS no longer pops it. A double click on REDEEM: CODE REDEEMED with what the code gave. The HUD's fingerprint after moving its numbers into `Theme.glaze.hud` and the badge into `Kit.boostBadge`: the boosts (desktop), the menu and the progression tiles (phone) identical; the other groups differed only by state (a UIScale a pop leaves, the goal card's text).
- **Console:** no errors or warnings from the UI (the avatar's asset warning only).

**Result:** Stage 2 built and checked in Studio; the Stage 1 review's items 1 to 6 fixed, item 7 logged. Not seen: a real device, real touch (swipe not driven), a real gamepad, Andrew's or the lead's review.

## 2026-11-25: UI Overhaul 2.0 Stage 1, the lead's five corrections, in Studio

**Build:** `ui-overhaul-2` with the Stage 1 changes and the corrections (not committed), `dev.ps1 cycle`, a Studio playtest driven by the dev link, `scenario mid` at THE PARTY. **Evidence:** Studio captures by eye; `overlaps`; positions read in the client (design pixels); the server's code answers seen on the card. Files in `review/ui2/stage1/` (git-ignored).

- **`overlaps`, Glaze and classic, eight presets (desktop, laptop, wide, off, console, tablet, phone, small phone), boosts off / two / four:** no overlaps anywhere (48 runs). Room left between the right edge's top and bottom, Glaze: desktop, laptop and off 128 / 78 / 78, wide 126 / 76 / 76, console 62 / 80 / 21, tablet 244 / 190 / 190, phone 54 / 72 / 72, small phone 85 / 103 / 39. Classic: desktop, laptop and off 134 / 90 / 90, wide 132 / 88 / 88, console 66 / 22 / 22, tablet 257 / 209 / 209, phone 80 / 30 / 30, small phone 111 / 61 / 61.
- **The TV with four boosts, measured:** four 35-pixel badges under the goal card (it ends at 95); their timers end at 159; the bubble on UPGRADES starts at 161 and the tile at 175. Every timer is whole and nothing overlaps, but the gap above the bubble is 2, under the clearance of 16 (`overlaps` does not see the timers or the bubble). With two boosts they stand beside the goal card. Small phone with four: 21 above the bubble.
- **Codes on the SETTINGS card:** a fresh code showed CODE REDEEMED with "+1.2M HUSS Power + 2x HUSS Power for 10 min"; the same code ALREADY USED "You already used that code."; FREEHUSS NOT A CODE "That code doesn't exist." Nothing clipped.
- **Windows:** REWARDS (three tabs), SHOP (store, shopbag falling back to the money bag), SETTINGS (no tab bar, codes card) at the real window and at phone; a second press of REWARDS closes it; `open more store|settings|codes|daily|drills|gifts` all open; `codes` opens SETTINGS. The SETTINGS body fits the desktop window without scrolling and scrolls at phone; the REDUCE EFFECTS line is whole.
- **F6** sent as a key press in the playtest: the look went from Glaze to classic, the HUD was rebuilt and the toast said "Look: CLASSIC (F6 for Glaze)".
- **Classic** at the real window: the same HUD as before (`classic-off.jpg`); its SETTINGS is still the REWARDS window with six tabs, CODES included.
- **Console:** no errors or warnings from the UI.

**Result:** corrections A to F done; A meets "nothing overlaps, every timer visible" but not the full clearance above the bubble with four boosts on a TV (numbers above, for the lead).

## 2026-11-25: UI Overhaul 2.0 Stage 1 (the look switch and the Glaze HUD), in Studio

**Build:** `ui-overhaul-2` from 31c5460 with the Stage 1 changes (not committed), built with `tools\dev.ps1 cycle`, played in a Studio playtest driven by the dev link, `scenario mid`, mostly at THE PARTY's stage. **Evidence:** Studio captures and recordings judged by eye; the lab's `overlaps` check; values read per frame from the client with `execute_luau`; the server's code answers read from the toasts and banner. Targeted checks only: no full regression run, no `playtest.js`. Stills and recordings in `review/ui2/stage1/` (git-ignored).

- **The generated modules load:** every script compiles (`loadstring` in the Edit data model, 75 scripts); `Icons.luau` and `Art.luau` require cleanly; `Icons.apply(img, "shopbag", "glaze")` falls back to the classic `moneybag` cell; `Art.apply` returns false (no ids).
- **Every preset in both looks** (desktop, laptop, wide, console, tablet, phone, small phone, the real window 1421 x 574): one still each; `overlaps` reported none in Glaze at every preset. In Glaze at the console preset the bubble sits top-left on UPGRADES and the fit puts the boosts beside the goal card; at the small phone the energy bar now ends clear of SHOW OFF (about 20 design pixels by eye).
- **`look classic`** after a live switch from Glaze, at the real window at THE PARTY: the same HUD as `review/ui2/audit/02-hud-mid.jpg` (the interface before this branch), button for button, CODES included. A fresh session started in `classic` was not tried.
- **HUSS on the frame of the input:** a click on the HUSS button and the energy label's change were logged on the same rendered frame (input@285, energy@285); the Glaze press's first change came on the next frame.
- **Press and hover, measured** on SHOW OFF: hover lifted the face 3, scaled 1.07, tilted -2 and brightened 7%; the press squashed the face to 1.05 x 0.88 with the drop; with REDUCE EFFECTS (`fx reduce on`) only the drop and the brightening happened. Recorded in `press.mp4` (REWARDS, MOVES, SHOW OFF, HUSS; the HUSS taps there met a full tank).
- **Windows, measured:** open from 0.90 to an overshoot of 1.01 and settle, the dim fading in; close to 0.94. With REDUCE EFFECTS the scale stayed 1 and only the dim faded. Recorded in `window.mp4` (both halves).
- **Codes from SETTINGS in Glaze:** RELEASE redeemed (HUSS Power 2.4M to 4.4M, the field cleared) and the CODE REDEEMED banner was logged; the same code again said "You already used that code."; a wrong one "That code doesn't exist." The banner is drawn under the open window ([[Known Issues]]). The Glaze tab bar has no CODES tab; the classic one does.
- **The REWARDS note** showed DAILY READY! and later GIFT READY!.
- **Console:** no errors or warnings from the UI across the session's look switches, device switches and window rebuilds. (A repeated "ContentId rbxassetid://203785492 ... Asset type does not match" line is not from the game's source.)
- **Not checked:** a real phone, tablet or console; gamepad selection on the Glaze buttons; the Glaze atlas (not uploaded); motion at full speed (the Studio window recorded at about 15 to 30 frames a second); two players.

**Result:** Stage 1's nine items work in Studio at every preset in both looks; awaiting the lead's review of the stills and recordings.

## 2026-11-25: a prototype of the revised Glaze HUD at six screen sizes, in Studio

**Build:** `ui-overhaul-2`, the game's source untouched. A throwaway runtime prototype: real engine UI objects drawn over the live HUD's rectangles in a Studio playtest, with the rebalanced sizes applied through the [[UI Lab]]'s `sizes` command. Its scripts are in `review/ui2/round2/studio/` (git-ignored). **Evidence:** screenshots of a prototype, not of an implementation, judged by eye. No overlap check, no measurement, no regression run.

- **Captured at six sizes:** desktop 1920 x 1080, the Studio window 1421 x 574, console 1920 x 1080, tablet 1180 x 820, phone 844 x 390, small phone 667 x 375.
- **Nothing overlapped, and no label was clipped,** at any of the six.
- **Two near-misses** ([[Known Issues]]): on console the notification dot on UPGRADES touches a boost's timer; on the small phone the energy bar ends about 10 points from SHOW OFF.
- **Not checked:** the redesign itself, which is not built; the Basketballs collection; real devices; how it feels in play; Roblox's own controls beyond what the captures show.

**Result:** the revised proportions fit on six screens by eye, with two places to fix. Andrew had asked for this check *"in Studio at different resolutions, not just the mockup"* ([[Decision Log]], [[UI Overhaul 2]]).

## 2026-11-25: the lab's track buttons, traced

**Build:** the working tree on `venue-audio`, after the F7 fix. **Evidence:**

- the running client's decks read directly (asset, ready, playing, position, fader, the room's meter);
- the dev link (`fx venue now`, `fx venue clicktest`, `fx venue trace`).

**Nothing was heard**; "playing" and the meter's level are what was measured.

- **Why Andrew heard no change:**
  - every click in the session's log was a party track, made while he stood in OVERTIME, where the party is out of earshot and its decks rest;
  - the switch went through all the same, and left both party decks playing at no volume: a deck at no volume was only stopped while it was still fading;
  - a click while a venue was locked in only recorded the choice;
  - a second click while the first track loaded would have reloaded the deck being heard.
- **The engine itself switched properly** for a venue in earshot. At OVERTIME "I Can't" crossfaded to "You Got It" over 1.2 s and the old deck stopped. A second switch loaded "Crab Rave" onto the deck that had held "I Can't" (its length changed to 161.3 s). An AudioPlayer reports not ready the instant its asset changes, so a reused deck cannot start early.
- **Fixed:**
  - a lab click is now a preview, heard anywhere;
  - a quiet deck takes each new track, and its fade-in is set in the frame it starts;
  - a deck at no volume stops;
  - a venue out of earshot loads a track without playing it.
- **Checked, after each click:**
  - **OVERTIME, from inside the club:** You Got It, Crab Rave, Edm Party Time, then back to I Can't;
  - **the party, from inside OVERTIME:** Playful Electro Funk, Frat Party Frontin (c), Disco Sapiens, Party Hype A, then back to Pool Party (a);
  - **during a lock-in** (AURA replaced, then stopped) and **mid-breakdown** (the DJ's filters reset);
  - **from the court**, one candidate of each venue.

  Each time the live deck held exactly the clicked track's asset id (nine different ids), played, and moved on about 0.6 s per 0.6 s. Only one deck played. The room's meter peaked between 0.09 and 0.32. The other venue fell silent on the first click. One check caught "I Can't" wrapping from its loop's end to its start (167.1 s → 45.8 s).
- **Ending the preview** left the chosen track playing in OVERTIME's room. At the court both venues came back through their outside paths.
- **The Output** showed no load or permission failure for any track.

## 2026-11-25: F7 and the sound lab

**Build:** the working tree on `venue-audio`, after `e52c8d6`. **Evidence:** keys sent to a Studio playtest with the MCP's keyboard input, a listener on `UserInputService.InputBegan` in the running client, the lab's instances read back.

- **Andrew reported that F7 did not open the sound lab.** It never had: the key arrives with `gameProcessedEvent` true (F7 only: F6, F8 and Z arrive false), and the lab's handler skipped handled keys. Nothing in the game binds F7 (the 13 ContextActionService bindings were checked). The handler now takes F7 whatever the flag, is connected before the dev link's remote is waited for, and reports a lab that fails to build.
- **A second fault, from `e52c8d6`:** the sound lab and the UI lab shared one variable, so after a UI lab command F7 would have shown and hidden the UI lab's screen, and the sound lab broke the UI lab's commands. They have their own now.
- **Checked after the fixes:** F7 opened, hid and opened the lab again (always one panel); after a UI lab command (`device off`) F7 still toggled only the sound lab; `fx panel venue` opened the VENUE AUDIO page, which loaded all nine candidate tracks within 10 s and stayed on that page.

## 2026-11-25: venue music, DJs and soundscapes, measured

**Build:** the working tree on `venue-audio` (the commit this entry is part of). **Evidence:**

- waveform analysis in Studio of every candidate track (`AudioPlayer:GetWaveformAsync`: an onset envelope, its autocorrelation for the tempo, the beat's phase in windows across the track for the grid, energy per bar for the loop, drops and builds);
- an `AudioAnalyzer` on each track at four points of its loop for its loudness;
- the dev link (`fx venue`, `fx venue meter`, `fx venue trace`, `fx venue breaktrace`, `fx mask`, `fx perf`), real show-offs (`show <venue> force`) and the running client's instances read directly.

Studio was in the background at 15 fps. **Nothing was heard**: the assistant cannot hear, and the review clips would be silent.

- **The beat grids hold.** Checked in ten windows across each track: "I Can't", "You Got It", "Pool Party (a)", "Playful Electro Funk" (115 bpm after a correction from 115.4, whose error drifted window by window), "Frat Party Frontin (c)", "Disco Sapiens", "Party Hype A" and "AURA = ∞" sat within a few tens of milliseconds all through (a constant offset of about 15 ms, the detector's). "Crab Rave" within about 45 ms. "Clarity" did not hold (errors of ±200 ms alternating): left out. "Party Hype A" measured 140.0 bpm and "Crab Rave" 124.9, against the 140 and 125 their publishers give.
- **Loudness:** the analyzer's RMS ran from 0.21 ("AURA = ∞") to 0.41 ("Crab Rave") before the gains; the gains bring every track to the old tracks' level (0.26).
- **A Sound's PlaybackLoudness is 1000 × an AudioAnalyzer's RmsLevel** for the same audio (median of 160 readings; the ratio of the means 992), so `fx mask` and `fx watch` compare the new music with the chant on one scale.
- **Where you are** (`fx venue meter`, a section of "I Can't" each time, so levels are rough):
  - inside OVERTIME, the room's sound full range (low −20, mid −28, high −39 dB);
  - 12 studs outside its entrance, heard through the doorway with the highs gone (low −28, mid −31, high −66 dB) and a cutoff near 1.4 kHz;
  - in the alley, the club's bass only (cutoff 160 Hz: low −38, mid −56 dB);
  - on the court, the party across the street at about −40 dB in the lows and nothing above.
- **Walking in** (the character walked from 45 studs out to 50 in, the faders read every half second): outside, only the muffled path, its cutoff opening from 270 Hz to 1.5 kHz as the door neared; across the threshold the room faded in over about 1.5 s of walking.
- **The OVERTIME breakdown (cut style, half the crowd)**, traced every 0.4 s: the DJ reached for the decks, the music went silent (the chant alone) for a bar, came back high-passed at 650 Hz under "headphones", swept up to 1.3 kHz under "raise" for the last bar and dropped back on the bar under "hype", 7.2 s after the start.
- **A real show-off at OVERTIME (the whole crowd)**, first build: the high-pass rose under the move with "raise", then the impact's duck and the breakdown; but the lock-in track started at the impact, because the server's state arrives then, and the record stopped over it. **After the fix:** breakdown at the impact, "lock-in, after the chant", the record stopped as the last guest turned, 3 s of the chant alone, then `AURA = ∞` dropped in with "hype" when the show ended. The DJ pumped a fist with the chant's big HUSS in the silence.
- **A show-off at the party (79 % turned):** the low-pass closed to 3 kHz for the move, the impact's duck, "reach" with the scratch, the music held at about a third through the reaction with "point", then the chant's dips and the DJ's fist.
- **The chant over the music, whole crowd chanting, `fx mask`:** at the party +10.8 dB (the previous soundscape +7.9); at OVERTIME +21.1 dB (previous +15.6). The new reading includes the cut in the voices' range, which the old reading did not.
- **A/B and volume:** "Before" played the old Sounds and stopped the new decks; "This pass" paused the old ones. Music volume 0 took the new music's level to 0; back to 1, its room meter read 0.23.
- **Ambience:** the alley bed and the ball's walls (echo −13 dB, room −15 dB) on in the alley, insects off there; the party's laughter and splashes, the alley's dumpster and the club's whoops played by chance. Sneaker squeaks first failed (the character's speed and direction change over several frames; the check compared one frame with the last) and played on a cut and on a stop after the fix.
- **Time:** a deck plays at exactly its speed (3.164 s of track in 3.115 s at ×1.0158), but its `TimePosition` reads a steady 45 to 70 ms behind the server clock's position, moving in 21 ms steps. With a 90 ms threshold the first build "corrected" OVERTIME's deck 19 times in half a minute at the court, each an audible skip. The drift is now averaged and only a slip over 250 ms is corrected.
- **Cost** (`fx perf`, the whole club crowd chanting, HUSS held, 15 fps capped): VenueMusic 2.3 ms/s and Soundscape 1.5 ms/s at first; 1.4 and 1.0 ms/s after writing to audio nodes only on change and resting a venue's decks while you are inside the other. 10 sounds and players playing, 37 audio nodes, Lua heap 7.5 to 18 MB.
- **The DJ seen from the floor:** the booth hides most of him; with his arms up his hands clear his head by about half a stud ([[Known Issues]]).

## 2026-11-25: the second crowd file in the game

**Build:** the working tree on `vfx-sfx` (the commit this entry is part of), with the second crowd file's id. **Evidence:**

- the dev link (`fx ensemble`, `fx listen`, `fx mask`, `fx perf`, `fx moment`, `fx pop`);
- the crowd speakers' Sounds read in the running client.

Studio was in the background at 15 fps. **Nothing was heard.**

- **It loads.** Andrew uploaded `huss_crowd2.wav` (unchanged since it was built: same sha256). Every crowd speaker plays from it, and the file reads 19.37 s.
- **Voices:** ensembles of 10 and 12 have all their voices. With 12, every voice spoke on every beat; the three core voices were heard loudest (97 to 114 against 59 to 102).
- **The shouts** played from it:
  - The tank-fill shout came up (chance Always) on the player's speaker: the slice 17.256 to 17.635 s.
  - The whole crowd's shout trio played low, lead and high from three guests in different parts of the crowd.
  - The no-repeat rule showed itself: the roll after the trio gave the echo, and the one after that the trio again.
- **The chant over the celebration by size** (whole crowd, hype full, two big reactions; medians, worst word):

  | Voices | Chant over celebration | Celebration between words |
  | --- | --- | --- |
  | 8 | +11.2 dB (worst +3.8) | 96 |
  | 10 | +11.6 dB (worst +1.6) | 105 |
  | 12 | +12.0 dB (worst +1.0) | 107 |

  More voices make it fuller, not louder. The earlier +15.9 dB came from a different run's random reactions; the spread between runs is several dB.
- **Cost with 12 voices:** HussFeel 1.08 ms, ShowFeel 0.83 ms and CrowdReact 0.97 ms per second; 82 Sounds; Lua heap 11.1 MB.
- **Not checked:** anything by ear.

## 2026-11-25: the Lua heap with the clear chant, in a fresh session

**Build:** `1923af0` on `vfx-sfx`. **Evidence:** `fx perf` in a fresh Studio playtest, with the whole party chanting (8 voices) and HUSS held at full momentum, sampled every 15 s for two minutes. This follows up the entry below, which read 12.8 MB after a long test session.

- **The heap:** 11.5, 14.6, 13.9, 14.4, 12.5, 19.3, 20.7 and 14.2 MB. It falls back each time the collector runs; no steady climb in two minutes. The day before, a test session read 7.4 MB. The clear chant makes more short-lived garbage per beat (a fade for each background voice's trimmed hiss, the line-up, positions in the crowd).
- **Script time** in the same session: HussFeel 1.14 ms, ShowFeel 0.73 ms, CrowdReact 1.04 ms per second.
- **Not checked:** a longer run (minutes of lock-in); a phone.

## 2026-11-25: a chant you can recognize, more voices, extras by chance, in Studio

**Build:** the working tree on `vfx-sfx` (the commit this entry is part of). **Evidence:**

- `fx mask`: the chant against the celebration and the music, as they reach the camera, at the moment each word lands.
- `fx dice`: the moments' dice simulated, no sound.
- `fx pop`, `fx moment`, `fx listen`, `fx perf`.
- Offline: the second crowd file's measurements and spectrogram.

Studio was in the background at 15 fps. **Nothing was heard:** the assistant cannot listen.

- **Andrew's playtest (by ear, his report):** the celebrations, confetti and ovations are good. The collective HUSS HUSS HUSS is still not clear enough.
- **The chant over the celebration**, with the whole party chanting, hype at full (so the bed of whooping plays) and two big reactions over it. Medians, with the worst word:

  | Version | Words | Chant over celebration | Chant over music |
  | --- | --- | --- | --- |
  | The last pass | 28 | +5.9 dB (worst −1.0) | +2.2 dB |
  | Clear mix, no duck | 27 | +7.1 dB (worst −2.6) | +3.4 dB |
  | Clear mix, first duck (−8 dB, 130 ms hold, 150 ms release) | 28 | +16.6 dB (worst +8.7) | +5.2 dB |
  | Clear mix, kept duck (−6 dB, 90 ms hold, 120 ms release) | 27 | +15.9 dB (worst −0.2) | +5.4 dB |

  The first duck was shortened because at 140 bpm it kept the celebration down most of each beat.
- **The second crowd file:** 19.4 s. It begins with the uploaded crowd file exactly (checked sample for sample). Eight new voices measured at their set pitches (294 to 663 Hz). Three shouts of 0.36 to 0.40 s (the big word is 0.20 s). Not uploaded: the assistant's upload was refused (the folder is not approved, and the permission system declined a retry), so it waits for Andrew. Until then, ensembles of 10 and 12 fall back to 8 and shouts fall back to a quick HUSS!, as designed and seen.
- **Ensembles of 6 and 8:** both chant with every voice on every beat. The three core voices were heard louder (118 to 168) than the rest (67 to 107).
- **The dice** (`fx dice`, 200 to 400 rolls at realistic spacings): impacts small 32 % (set 35 %), half 57.5 % (60 %), most 50 % (50 %); energy at 50 % 15.5 % (15 %), 75 % 24.5 % (25 %), the shout 39 % (40 %). The whole crowd's extra fired 55 % with show-offs a minute apart and 31 % at 30 s apart (its cooldown). The chant's call-outs ran 22 % with a calm crowd and 67 % with a wild one; whistles and shouts appeared only when it was wild.
- **Repeated in play:** eight half-crowd reactions with the crowd chanting. First 2 of 8 got an extra: the chant's call-outs filled the budget. After priorities, 5 of 8, each different from the one before.
- **Every variant forced once** (chance Always) performed without errors. Relay, side surge, off-beat, echo, shout trio and the energy moments were all seen in the log; the budget still stopped some.
- **Cost:** HussFeel 1.14 ms, ShowFeel 0.69 ms and CrowdReact 0.94 ms of script time per second, holding HUSS at full momentum beside a chanting crowd. 82 Sounds. The Lua heap read 12.8 MB after a long test session (7.4 MB the day before), including uncollected garbage from thousands of simulated rolls; not measured fresh.
- **Not checked:** anything by ear; the second crowd file in the game; phones.

## 2026-11-24: why the crowd was not heard, and the audience pass, in Studio

**Build:** the working tree on `vfx-sfx` (the commit this entry is part of). **Evidence:**

- `fx watch` during real show-offs. Four times a second it records the crowd's states and the level reaching the camera from the chant, the whole crowd bus, the music and the player's voice: PlaybackLoudness times Volume times an inverse fall-off by distance, which approximates Roblox's.
- `fx listen` and `fx perf`.
- Studio recordings at 15 fps, laid out as frames.

**Nothing was heard:** the assistant cannot listen.

- **Andrew's playtest (by ear, his report):** the recorded HUSS sounds good. The crowd is underwhelming and hardly heard at big moments.
- **Before, a new player's Basic Crossover (5 of 42 turned):**
  - The crowd was silent at the impact.
  - Chant voices began 1.3 s after the first guests turned, as the music came back up.
  - From then on the chant peaked about 55 against music about 250.
- **Before, a maxed player's Ascension (42 of 42):**
  - Voices began 1.5 s after the wave started.
  - The chant was 70 to 155, heard alone only while the music was stopped; under the lock-in track it was 60 to 160 against 60 to 250.
- **After the new mix and the audience pass, the same two show-offs:**
  - Small: the crowd answered on the impact (applause and call-outs, about 125 to 190), the voices started with the wave, and the chant peaked 110 to 175 against music 160 to 290.
  - Whole crowd: the crowd bus was 140 to 400 from the wave on, through the stopped music. With the lock-in track it was 50 to 340 against 20 to 150.
  - These figures are before the music's mid cut, which does not show in them.
- **Escalation:** half the crowd turned and hype at 0. A 12 s build from grounded to locked in set off the ovation once, and hype reached 0.60.
- **Previous mode:** every reaction off, as expected. The chant per voice was 69 to 97, against 68 to 132 in the new mix.
- **Confetti, seen in recordings:**
  - Two fans of confetti from the stage's front corners over the crowd for the whole crowd.
  - A sprinkle for a five-guest show-off.
  - The tank-fill fountain: first barely above the player's head, then thrown higher, to about the top of the stage's arch.
- **Cost:** HussFeel 1.06 ms, ShowFeel 0.57 ms and CrowdReact 0.82 ms of script time per second, holding HUSS at full momentum beside a chanting crowd. 80 Sounds; Lua heap 7.4 MB. No script errors; only the older asset warning.
- **Not checked:** anything by ear; another player's show-off heard from the crowd; phones.

## 2026-11-24: the recorded HUSS and the crowd's voices, in Studio

**Build:** the working tree on `vfx-sfx` (the commit this entry is part of). **Evidence:** offline measurements of the take and the crowd file (`tools/audio/huss_voice.py`, pictures in the ignored `assets/audio/_local/report/`), then Studio playtests driven through the dev link: the `fx` timelines with each word's planned beat, `fx levels`, `fx listen`, `fx perf`. Studio was in the background at 15 fps, so anything per frame is coarse. **Nothing was heard:** the assistant cannot listen.

- **The take:** 0.68 s, mono, peak -4.6 dBFS. Its words are 0.013-0.249, 0.249-0.424 and 0.424-0.627 s, with beats at 0.055, 0.269 and 0.457 (212 and 190 ms apart).
- **The crowd file:** 8 voices in 8.6 s. Measured pitch was where it was set for each one: 445 Hz for the take, 313-316 Hz for the deepest voice and 584-588 Hz for the highest.
- **Rubber Band settings:** with the defaults, the deepest voice smeared +1.9 dB into the gaps between words; with `mixed` transients and a `short` window, +0.5 dB. The latter were kept.
- **Upload:** the assistant's upload was refused until a folder is approved in Studio's Assistant settings. Andrew uploaded both files. Both load and play for his account in Studio.
- **Without the files** (before the ids): the output gave the reason, the HUSS breathed, the chant was instrumental, and no text-to-speech played.
- **Three deliberate taps:** H1, H2, H3, one per ball.
  - At first the first tap's beat was 18 ms after its bounce. The animation advanced a whole frame on a rep begun between frames.
  - After the fix (`HussAnim:untilFloor`, a first step that counts only the time since the tap), the beats were within 1-3 ms of the bounces.
- **Held, by momentum:**

  | Momentum | Cycles | Rate |
  | --- | --- | --- |
  | Grounded (pinned 0.1) | V - - V - - ... | 1.8 words a second |
  | Locked in (0.9) | V - V - ... | 2.7 words a second |
  | A 12 s build from 0 to 0.9 | The rests shorten from two to one as it passes 0.35 | 30 words |

  At the court, rehearsed HUSSes do not fill the zone's meter, so momentum stays 0 there (a property of the test, not the game). The beats sat -20 to +3 ms from the bounce events, which are seen up to a frame late. At most one word sounded at a time; a word still fading when the next began was the only overlap.
- **Mashing:** at 9 taps a second, only the big word, every second or third cycle. At 12 a second the same, with taps merging in the animation.
- **Interrupting:**
  - After a 0.7 s pause the rhythm carried on mid-cycle.
  - After 1.6 s it started again with a voiced phrase.
  - No word was cut off.
- **Filling the tank:** from 95 %, it filled on the second beat and said the big word (1 H1 2 H3).
- **Levels as heard on the bus** (PlaybackLoudness times Volume; Roblox's PlaybackLoudness ignores Volume, checked at 0.9, 0.3 and 0.1):
  - The ball 85 to 115.
  - The take's words 138-228 at volume 0.9, then 142-178 at 0.7, the level kept.
  - Crowd voices combined: about 150 for three and about 210 for eight.
- **The chant at the party:**

  | Crowd | Voices | Around them |
  | --- | --- | --- |
  | A few | 3 (lead, bass, alto) | Stomps |
  | Half | 5 | Claps |
  | All | 8, 31-87 studs from the camera | The kick |
  | Locked in | 8 | Locked timing |

  One voice, speed only, drums only (claps on the big beat) and the old text-to-speech chant all played. Text-to-speech loaded only when chosen, in under 10 s.
- **Cost:** HussFeel 1.2 ms and ShowFeel 0.6 ms of script time per second while holding HUSS at full momentum beside a locked-in chanting crowd. The crowd update peaked at 2.9 ms. 75 Sounds; Lua heap 8.2 MB.
- **Not checked:** anything by ear; 60 fps timing (Studio was in the background); phones; another player hearing yours.

## 2026-11-24: the sound and feel pass, in Studio

**Build:** the working tree on `vfx-sfx` (the commit this entry is part of). **Evidence:** Studio playtests driven through the dev link: the `fx` commands' timelines (every tap, bounce, cue and voice with its time), the voice bus's meter and the ball's loudness (`fx sync`), the chant's last beat (`fx chant`), `fx perf`; recordings at 15 frames a second (Studio was in the background) read as frame sheets; review clips in `review/vfx-sfx/`. **No sound was heard:** the recordings are silent on this PC and ffmpeg finds no audio device. **No scripted regression run:** client-side presentation, apart from the settings (three volumes and Reduce Effects, saved by the server).

- **Compiles and runs:** 67 scripts, no script errors; the console shows only the older asset-type warning.
- **Voices:** all nine text-to-speech takes load at the start of a session (three for the HUSS, one for the third beat, five for the crowd). The HUSS's word starts about 0.19 s into its take; its vowel came 50 ms after that in one session and 12 ms in the next (the service rendered it differently).
- **Timing:** each take is started early by its measured beat. In the timelines its start falls within one frame (67 ms at 15 fps) of the bounce; from the waveform, the vowel should land within about 10 ms of the ball at 60 fps (measured, not heard).
- **Density:** holding HUSS, 1.8 words a second (the third beat only) after the change from four; 23 words over a 13-second build from grounded to locked in. The layers on each beat matched the design at every stage.
- **Chant** at the party: a few guests, stomps; half, stomps and hands with the voice on the third beat; all, the kick and five voices; locked in, every beat; drums only, claps in place of the voices.
- **Show-offs:** the Basic Crossover by a new player (5 of 42 converted); Ascension and the Meteor Dunk by a maxed player (42 of 42: the first-whole-crowd card, then the venue lock-in, the chant on every beat). No white flash on Ascension.
- **Cost:** HussFeel 1.0 to 1.7 ms of script time per second of play holding HUSS at full momentum; ShowFeel 0.3 to 0.5 ms per second with the whole crowd chanting; 62 Sound objects and 9 voice takes in memory; Lua heap 7.2 MB. The crowd's own update peaked at 6 to 7 ms on a frame (its code unchanged). Studio on a desktop, not a phone.
- **Settings:** the four cards draw; Reduce Effects switches on and off through the server; the volume cards' text was tightened after a still showed it under the meters.
- **Not checked:** anything by ear; phones and tablets; another player hearing and seeing yours; a recorded voice (none exists yet).

## 2026-11-24: popups in a new game, with the lab's recorder

**Build:** the working tree on `ui-proportions` (the commit this entry is part of). **Evidence:** the lab's popup recorder (`client popups on`) through a real new game in Studio: HUSSes through the server's own path (`server huss`), the walk to the party, real show-offs (`server show`); then power added to reach OVERTIME and a major rank, and two sample payouts. The record is in `review/ui-proportions/popups-run.txt`. **No scripted regression run:** what a show-off pays was not changed (the server only sends one more count with the result).

- **Compiles and runs:** 64 scripts, no script errors; the console shows only the older asset-type warning.
- **Onboarding still works:** TAP ANYWHERE TO HUSS; on the first full tank the bar's cue and "YOU'RE FULL! WALK TO THE PARTY", gone 6 seconds later; on the stage EVERYONE'S PARTYING; the first show-off (+43) with its card; SPEND YOUR HUSS POWER ON AN UPGRADE; the tutorial's closing banner.
- **Routine play:** five refills and five ordinary show-offs (+45 to +50): each refill only the bar's cue, each show-off the light payout (fly), no card. Rookie on the rank pill, no banner.
- **Milestones still celebrate:** Hooper on the rank pill; OVERTIME's unlock card; RANK UP! LOCKED IN as a banner; DISCOVERED: OVERTIME as a banner on arriving; the debut there as a light payout with "OVERTIME DEBUT" in its receipt; a sample 1M record and a sample first whole crowd as cards.
- **Not checked:** real devices; how the cue sounds; a real first whole crowd and a real 1M record (samples only).

## 2026-11-24: set B final, and the stack's gap, in the UI lab

**Build:** the working tree on `ui-proportions` (the commit this entry is part of). **Evidence:** stills cut from a Studio recording in Andrew's viewport and on an emulated 16:9 desktop, the late profile at the court with every boost (`client boosts on`); the overlap check; the room on the right edge as the lab prints it. **No scripted regression run:** one gap and the sizes only.

- **Compiles and runs:** 64 scripts, no script errors.
- **Set B** is back on desktop and laptop (menu 104 by 96, tiles 236 by 86, bar 580 by 44).
- **The stack's gap** at 24, 32, 40 and 48 (`client gap BottomRight <px>`): the room between the boosts and the stack was 106, 98, 90 and 82 design pixels on desktop. 40 chosen.
- **Overlaps:** none for Split on seven screens with every boost. Right edge: 90 on desktop and laptop, 88 on the wide screen; console 22, tablet 210, phone 31, small phone 61 (unchanged: they keep a gap of 24).
- **Not checked:** real devices.

## 2026-11-24: set C as the default, in the UI lab

**Build:** the working tree on `ui-proportions` (the commit this entry is part of). **Evidence:** stills cut from a Studio recording (C, then B by `sizes`, same session and camera) in Andrew's viewport and on emulated desktop and laptop screens; the overlap check; label sizes measured in the running client. **No scripted regression run:** sizes only.

- **Compiles and runs:** 64 scripts, no script errors.
- **Labels:** all six menu labels show at 18 and the three tile labels at 30, their full sizes.
- **Overlaps:** none for Split, Shelf, Inset and Rail on seven screens with five boosts (28 combinations). Right edge: 76 design pixels between the boosts and the tiles on desktop, 22 on a console (unchanged: the console keeps its sizes).
- **Energy bar:** 640 by 48 in his viewport and on the wide screen; 604 on 16:9, where it gives way to SHOW OFF.
- **Not checked:** real devices; how C feels in play (his to judge).

## 2026-11-24: the proportions pass (menu, progression tiles, energy bar), in the UI lab

**Build:** the working tree on `ui-proportions` (the commit this entry is part of). **Evidence:** stills cut from Studio recordings in the [[UI Lab]] (the late profile at the court with five boosts), read by the assistant; the lab's overlap check; one real show-off recorded at full speed; the lab tag read back in the running client. Andrew's screenshot of 13:52 that day was the reference. **No scripted regression run:** sizes and layout only.

- **Compiles and runs:** 64 scripts, no script errors, across four builds; the console shows only the older asset-type warning.
- **The square tiles:** his screenshot shows H3 Inset. The playtest, still running from the polish pass, reported `arrangement inset` when asked: the overlap check (`matrix.sh split inset`) had left it on. On Split the wide tiles were there, in the same session.
- **Three sets compared** (A, B, C, and the previous sizes) in his Studio viewport (1421 by 574) and on 16:9 desktop and laptop screens: B chosen ([[Decision Log]]). Close-ups of B: labels at their full size, the menu's badge clear of the next button, the tray's ends on the bar's.
- **Refined after looking:** the energy bar's caption tab was cramped at the new size (larger now); the multiplier sat to one side of its slot (centred); on a console the menu buttons stood taller than the progression tiles (the tiles grew within the right edge's clearance, the menu less); the console's bar first came out shorter than before (the bar now keeps one clearance before SHOW OFF, not two).
- **Overlaps:** none for Split, Shelf, Inset and Rail on seven screens with five boosts (28 combinations), on the final build. Right edge: about 106 design pixels between the boosts and the tiles on desktop, 22 on a console.
- **Still working:** a real show-off on the party stage after the changes: the amount flew into the counter (7.63K to 9.06K) and the receipt showed.
- **The lab:** `matrix.sh` now leaves the layout as it found it; LAB LAYOUT · H3 INSET appeared with Inset on and went away with Split. Its recordings turned out to be scaled differently across and down; `stills.py` now scales each axis on its own (stills cut before lost a few pixels at the right edge, the polish pass's among them).
- **Not checked:** real devices; how the new sizes feel in play.

## 2026-11-24: the polish pass (reward feedback, the top right, the left menu), in the UI lab

**Build:** the working tree on `ui-polish` (the commit this entry is part of). **Evidence:** Studio recordings of the game in the [[UI Lab]] at full speed, read by the assistant as frame sheets; real show-offs started with the dev link (`server show party`), and sample payouts (`client reward play`); stills cut from recordings; the lab's overlap check; label sizes measured in the running client. Andrew's screenshots of 12:40 and 12:42 that day were the reference. **No scripted regression run:** presentation only. What a show-off pays was not changed; the server now also sends the previous best with the result.

- **Compiles and runs:** 64 scripts, no script errors; the console shows only the older asset-type warning, across three builds.
- **The ordinary reward,** on real show-offs on the party stage (the `early` profile): the amount and the crowd's parts appeared over the player's head, flew into the counter about a second later, and the counter, held at its old value through the move, counted up (7.63K to 9.06K in one run). Fly, ticker and stamp were each recorded on the same move. The first take put the parts' line against the player's hair with a close camera; the start point now clears the head. Stamp brushed the player's arm; moved further out (not recorded again).
- **Milestones, real:** the first show-off of the `early` profile paid 1.23K against a best of 245, and got the NEW RECORD card ("Your first 1K HUSS Power show-off"), the counter counting with its total. A later payout took total power past OVERTIME's requirement: the venue's unlock card came up after the amount had landed. Sample payouts showed the record card, and the breakdown opened from the receipt.
- **Announcements:** a rank-up, a ball, a daily bonus and a toast sent during a show-off waited for the payout, then came one at a time. Before the banner fix the same burst drew two banner titles over each other for a moment; after it, clean switches.
- **The top right:** the goal card in the corner, the boosts directly under it, for a new player, with none, two and all five boosts, on desktop, console, phone and the others. On a 1421 by 609 window (Andrew's Studio window, `device wide`) with all five boosts: 144 design pixels between the boosts and UPGRADES, where his screenshot showed a badge behind it. With the progression buttons made deliberately too tall (`sizes tile=204x130`), the boosts went smaller and beside the goal, with nothing overlapping.
- **Overlaps:** none, for Split, Shelf, Inset and Rail on seven screens with five boosts in the late profile (28 combinations), and again for Split and Inset on the final build.
- **The left menu:** 68, 88 by 80 and 96 by 88 compared on desktop and laptop. All six labels show at their full 15, and the progression labels at 24: none shrunk to fit.
- **Not checked:** real phones, tablets and consoles; how the reward sounds (the recordings are silent); a gamepad on the receipt; whether a live server opens Roblox's player list over the goal card; how a record per power of ten paces out over a real session.

## 2026-11-24: the hybrid layouts, in the UI lab

**Build:** the working tree on `ui-hybrid` (the commit this entry is part of). **Evidence:** stills cut from Studio recordings of the game in the [[UI Lab]], read by the assistant; the lab's overlap check over every layout and screen; dev-link presses with state read back; one short recording of the action buttons. **No scripted regression run:** presentation only; the rewired buttons were pressed directly.

- **Compiles and runs:** 63 scripts, no script errors; the console shows only the older asset-type warning.
- **Candidates:** H1 Split, H2 Shelf, H3 Inset and A Rail on desktop, laptop, console, tablet and phone, in a fresh profile and in a late one with every kind of boost (the `late` scenario and `client boosts on`), at the court; and on the party stage, SHOW OFF ready, on desktop, console and phone. 52 stills in `review/ui-hybrid/`, and one of Split on the small phone, with side-by-side sheets and before-and-after pairs against the layout pass's stills.
- **Overlaps:** none, for the four layouts on six screens (desktop, laptop, console, tablet, phone, small phone), fresh and late: 48 combinations (`tools/uilab/matrix.sh`). An extra menu button (`stress on`) made room on every screen for Split and Shelf. Dock and Band, kept from the first pass, overlap when five boosts show: noted, not fixed.
- **Fixed from what the checks and stills showed:** the training tray touching SHOW OFF on the tablet (it now goes on two lines there); SHOW OFF running over the energy bar on the small 16:9 phone in every layout, Rail included, which the first pass had not tested (a narrow-screen rule now gives way); the badges' tips showing without a hover; the tray too close to the energy bar's caption; the tutorial's hand above HUSS landing on MOVES; a cramped tray beside SHOW OFF on the console.
- **The new buttons:** each of the nine menu buttons opened its panel; SHOP opened the store tab, and SETTINGS pressed with the store open switched to the settings tab instead of closing.
- **SHOW OFF away from a stage now guides you to one,** as the layout pass meant it to: pressed at the court in the late profile, it set the guide to OVERTIME (`tracked overtime`, `marker OVERTIME`). **Correction to the layout pass's entry below:** nothing set `Hud.onGuideToStage` then, so the press only showed a toast; the marker that check saw came from the tutorial's reminders. VenueUI now sets it.
- **Motion,** from a recording at 15 frames a second: at the hybrid's desktop size HUSS's sweep, rings and third-beat gold ring scale with it; SHOW OFF holds its ready state with the payout tab; UPGRADES shows its count.
- **Not checked:** real phones, tablets and consoles; a gamepad (selection outlines, focus order); whether a console shows the player list; the sweep on affordable buttons over a long session; how the bigger buttons feel to Andrew.

## 2026-11-24: the layout pass, in the UI lab

**Build:** the working tree on `ui-layout` (the commit this entry is part of). **Evidence:** stills cut from Studio recordings of the game in the [[UI Lab]], read by the assistant; the lab's overlap check; dev-link presses with state read back; two short recordings of the action buttons. **No scripted regression run:** presentation only, and the rewired buttons were pressed directly.

- **Compiles and runs:** 63 scripts, no script errors; the console shows only the older asset-type warning.
- **Candidates:** three arrangements on desktop, laptop, tablet, phone and console, on the court and on the stage: 30 stills in `review/ui-layout/01_candidates/`. The chosen one also at low energy and with a panel open, with before-and-after pairs against the first overhaul for desktop, laptop, tablet and phone, captured the same day.
- **Overlaps:** none between HUD pieces, or with Roblox's top bar, player list, jump button, thumbstick or notches, on any of the five devices, once the tablet's energy bar was narrowed (SHOW OFF had touched it by 10 px).
- **A seventh menu button** (`stress on`): the menu made room on every device and nothing else moved.
- **The rewired buttons:** menu buttons opened panels; an upgrade was bought (power 6.4K to 6.09K); SHOW OFF away from a stage set the guide marker; on the stage it started a real show-off (energy spent, power 6.09K to 7.32K, 13 of 42 inspired). The tutorial's pointer finds the UPGRADES button on desktop (beside the column) and phone (on the button).
- **Motion**, from recordings at 15 frames a second: SHOW OFF's fill rose with the energy from 10% to 95%, then it switched to ready with a pop and a ring; a ring on each HUSS, a gold one on the third; a FULL tab and a gold payout tab with a full tank.
- **Fixed along the way:** a clipped menu label; the lab measuring 58 px off, because `AbsolutePosition` leaves out Roblox's top-bar inset; the tutorial pointer landing on the wrong button in the phone's grid.
- **Not checked:** real phones, tablets and consoles; a gamepad on a real console; the real sizes of Roblox's top bar and player list; how the feedback feels at full speed and after hundreds of HUSSes (Andrew's judgement).

## 2026-11-24: the UI overhaul, in the UI lab

**Build:** the working tree on `ui-overhaul` (the commit this entry is part of). **Evidence:** stills cut from Studio recordings of the real game in a playtest, set up with [[UI Lab]] commands and read by the assistant; dev commands for purchases; the Studio console. **No scripted regression run:** the change is presentation, and purchases were checked directly instead.

- **Compiles and runs:** all 61 scripts compiled; no script errors in any run. The console's only warning is an older one, about the type of an existing asset.
- **Every screen in its new look,** on the emulated desktop and phone, and the HUD on the emulated tablet: the HUD at the court and at the party, every menu panel and rewards tab, the payout card, the unlock card, each kind of banner and toast, a burst of four at once, a fresh profile's onboarding, a broke and a maxed profile. Before-and-after pairs of 21 screens were made against stills captured before any change; four are in [[Baseline Screenshots]].
- **Fixed from what the stills showed:** the venue tracker over the menu, a banner hidden behind the unlock card, toasts over the payout card, a caption squeezed inside the training strip, a subtitle under a toggle, a ball card's text under its button, SHOW OFF's label wrapping.
- **Purchases through the new buttons:** an upgrade bought one at a time and as many as affordable, a ball bought, moves equipped; items the profile could not afford were refused. Power went down by the expected amounts.
- **Not checked:** a real phone or tablet, and the safe-area probe on a notched screen; Roblox's own controls against ours, beyond the lab's approximate overlay; whether the uploaded images show for other players; frame rate on a phone; LOCK IN, codes and the store's Robux prompts through the new buttons; how it feels to play (Andrew's judgement).

## 2026-11-24: the new HUSS and moves 1 to 3, in the lab and once in the game

**Build:** the working tree on `visual-overhaul` (the commit this entry is part of). **Evidence:** frames read by the assistant from full-speed Studio recordings made in the [[Animation Lab]] with effects off and a fixed camera; one run of each in the real game. **No scripted regression run**, by Andrew's rule: nothing here touches progression, saving or the economy.

- **Compiles:** every script in both places compiled (checked in Studio before each run); no script errors in any lab run or in the game run.
- **The HUSS:** hands stay on the ball through steady taps and with the button held; feet stay planted; the third tap of a streak hops and stomps. Seen from the front and from the gameplay camera.
- **Basic Crossover, Spin Cycle, Ankle Breaker:** each plays through from the front and from behind, mirrored when the ball starts in the left hand, and hands over to three HUSSes without a visible jump. The Basic Crossover went through four versions; the first two were rejected by the assistant (the sell was a statue, the exit a crouch) and the third was rebuilt from a real crossover watched frame by frame.
- **The default avatar:** the Basic Crossover and the HUSS were played on Roblox's plain blocky avatar; hands and feet were where they should be.
- **Straight from HUSSing into a move,** and **HUSSing while walking:** both recorded; the walk was only seen for a few frames.
- **In the game:** HUSSing on the Lonely Court and all three moves at the party, started with dev commands on a fresh profile. The first run showed an avatar in black almost invisible on the court, the camera cutting away mid-move and the impact flash covering the key pose; a key light, a longer front view and a smaller accent followed, and a second run showed the whole of each move from the front.
- **Not checked:** how any of it *feels* at speed (that is Andrew's judgement, from the clips in `review/`); other players' characters; more than one avatar shape beyond the two; phones; frame rate; sound; the Ankle Breaker's floor rings after they were made smaller; the full loop after these changes.

## 2026-11-23: the Windmill Dunk commit from a fresh clone

**Build:** commit `01510c9` on `visual-overhaul`, cloned from GitHub into an empty folder. **Evidence:** file hashes, `tools/check_vault.py`, a headless Blender run. This is the check the entry below says was not repeated.

- The development build made from the clone with Rojo 7.6.1 was **byte-identical** to the place file that had just been played and recorded.
- The two Git LFS files (the move's `.blend` and `.fbx`) came back with the same hashes as the working copies.
- `blender --background --python tools/blender/make.py -- windmill_dunk --no-blend --no-fbx`, run in the clone, regenerated the clip and its JSON with no difference from the committed files. The move rebuilds from the repository.
- The vault check passed in the clone: 53 notes, 4 canvases, 26 attachments, 699 links.
- **Not checked:** the clone was not opened in Studio or in Obsidian; the release project file was not built.

## 2026-11-23: the Windmill Dunk sequence, in the engine

**Build:** branch `visual-overhaul`, the working tree that became the Windmill Dunk sequence commit. **Evidence:** speeds read from Blender frame by frame; Blender renders (contact sheets, strobes, and films through the move's own cameras); Studio recordings of real, server-driven show-offs cut into frames with ffmpeg and looked at as stills; the cinematic frozen on single frames; the `perf` command; the Studio console; the scripted playtest. Captures are numbers 21 to 26 in [[Baseline Screenshots]].

The move went round the whole loop (change the script, export, rebuild the place, record, look) about fifteen times. What each kind of look found:

**Measuring speeds** (studs per second, frame to frame) found four faults no still had shown:

- The pelvis fell at 23 for three frames and then at 40: a spline between pose keys, not a parabola. Keyed on every frame it now goes 15, 16, 18, 19 ... 30, 32, then 21, 10, 0 as the legs take it.
- The ball hand did 60, 75, **9**, 18, 43: it reached shoulder height, came back up while the body fell away, then went down. As one arc around the shoulder, in the final version, the ball does 15, 15, 17, 23, 28, 42, 42, 42, 49, 60, 60, 54 into the floor.
- The ball slowed from 43 to 12 in mid-air to be caught. As one parabola it arrives at 50 and the hand gives with it: 42, 43, 24, 3.
- The feet stopped for one frame before touching down, because they were matched to IK before the pelvis under them was keyed.
- `check()` now fails on any such stall, and reports none.

**Recordings of the cinematic** found the rest, each fixed and recorded again:

- The landing was whited out by the shared impact effect, the camera was knocked through the stage floor, and the avatar was a dark shape on a dark sky. Effects redesigned small and low; a key light and a disc of backlight added.
- The finishing pose was reached and immediately cut away from. The three beats moved earlier; the pose is held; the camera glides home after the move instead of during it.
- From in front, the ball behind the head was hidden by the body, and both arms went up together. The ball now rises over the head on the way down and the free arm points at the floor.
- The head and the ball were behind the letterbox bar for several frames of the fall. The bars measured 54 of 608 pixels each; the Blender preview now draws them, and the framing was redone for the middle of the picture.
- The rise was unreadable until the backlight came up. It now comes up as the feet leave the floor.
- The top of the jump, shot from below and in front, was a lump. It is now shot square from the side, with a cut to the floor in front for the drop.
- From straight ahead the ball landed between the lens and the body. The lens now drifts to one side, and holds until his eyes come up.
- The key light blew his face out to white. Halved, and dimmed further while the backlight is up.
- The crowd's whole reaction was a row of dots behind him. It now has a shot of its own from the stage.
- A venue's unlock card covered the entire cinematic, and a rank-up banner sat on its title: the server pays when a show-off starts. Those announcements now wait for the cinematic and the payout card and play one at a time. Recorded: payout card, then RANK UP, then the venue card.

**Both venues.** Real show-offs on a profile with mid-game upgrades: at the party the counter reached 24 of 42 during the last shot; in OVERTIME it passed 30 of 54. Every shot was clear of scenery and of crowd figures at both. Indoors the backlight is plainly a disc of light.

**A spectator's camera** in the crowd, about twenty studs from the stage: the whole move stays in the picture, the jump and the disc read from there, and the ending is a pose. The old procedural version from the same camera left the top of the picture, whited the stage out for about eight tenths of a second at the impact, and ended in the ordinary stance.

**The crowd, from a camera on the stage:** partying; turned to the stage with heads up during the jump; the front rows going off first as the wave arrives, in visibly different ways, with "!" over their heads; then pumping together.

**The other seven moves** and the simulated-spectator path at both venues were each played once after the changes. No script errors in the console.

**Script cost** (Studio, integrated graphics, window focused): with both crowds partying, about 43 frames a second, crowd 1.5 ms, venue effects 0.8 ms. During the cinematic while Studio was also recording, 32 frames a second, worst frame 46 ms, crowd 1.6 ms. Afterwards with the converted crowd pumping, crowd 2.6 ms. Lua heap 6 to 8 MB throughout.

**Scripted first session:** passed on the build before the last four small changes (thinner dust at the impact and along the wave, the camera's hand-back on its own binding, the colour grade let go at the end of every cinematic). The final build was then run by hand: a real show-off at each venue, recorded, with a clean console. In the scripted run: 31 show-offs, 20 at the party and 11 at OVERTIME; OVERTIME unlocked at 7:38 (7:37 when the test was last run); the first show at the club paid about two and a half times the last at the party; the alley court locked in above its base; a real LOCK IN kept the venue and the zone, and they survived a save and reload; the first show of the new run was accepted at OVERTIME. Its first run **failed**, correctly: it expected the guide to the club the instant OVERTIME unlocked, and the guide now starts with the venue card, after the cinematic and the payout card. The test now waits for it.

**Tooling.** Several recordings were black behind the HUD before the cause was found: a script tab in front of the viewport, opened by stray clicks on a link in the Output window. See [[Visual Verification]].

**Against the draft gates in [[Evaluation Criteria]]:**

- *It breaks nothing:* the place builds and boots with a clean console and the scripted playtest passes. Payouts and the minute OVERTIME unlocks are the same as before the work. The old move is still there (`clips off`). A build from a fresh clone was not repeated for this commit.
- *It is ours to ship:* yes. The script and the `.blend` are in the repository with lines in `assets/SOURCES.md`; nothing third-party was added.
- *It costs what we can afford:* script cost is above; part counts did not change beyond the two lights and the disc a performer carries. **Not passed:** nothing was run on a phone.
- *It is better, by the standard for its kind:* held against the draft lists in [[Animation Quality Standards]], and side by side with the old move (capture 23). **Not passed:** no person has seen it in motion.
- *It serves the joke:* Claude's view is that the show-off is far more worth recording and the crowd's change of heart is clearer. That is exactly the judgement the gate reserves for a person.

**Not checked:** the move by a person at full speed (recordings ran at about thirty frames a second and were looked at as stills); any sound; a phone; a second player; avatars other than Andrew's for the finished version; a LOCK IN-scaled character; Roblox's real Reduce Motion setting (only the dev override); how five shots feel on the hundredth viewing.

## 2026-11-23: the Blender animation pipeline, proven by measurement

**Build:** branch `visual-overhaul`, the working tree that became the pipeline commit. **Evidence:** numbers read from Blender and from a Studio playtest (an assistant's script access and the dev link's `pose` command), Studio captures, and one Studio recording tiled into a contact sheet.

- **Blender MCP** was connected: Blender 5.3.0, the add-on up to date, its data collection off. A probe object was created, keyed, read back and removed.
- **The avatar's rig was measured** in a playtest: R15, fifteen `AnimationConstraint` joints and no `Motor6D`, both on Andrew's avatar and on the character Roblox builds from an empty description. Hip height was 2.1924 on the default character and 2.2347 on Andrew's avatar.
- **IK:** with perfectly straight limbs Blender's solver missed its targets by 0.38 to 0.74 studs. With a small starting bend it reached within 0.0001.
- **Exporter against the maths:** a test pose keyed from known angles exported as the quaternions `CFrame.Angles` gives. Worst difference: 6e-08.
- **Blender against Roblox:** the exported joint values were set on a default R15 character in Studio, standing at a rotated and offset origin, and all sixteen part positions were read back. Worst difference from Blender: 0.0003 studs.
- **Through the game's own code:** the same test clip, played by `ClipPlayer` and `CharacterFX` on the default avatar and frozen at the test frame. Every part and the ball matched Blender to the three decimals printed.
- **On Andrew's avatar:** the feet's centres were 0.155 and 0.165 studs above the floor (0.156 on the default rig) and within 0.02 studs of their marks. The ball sat in the hand.
- **FBX:** the exported file was re-imported into Blender: sixteen bones with Roblox's part names, the right parents, baked keys, no control bones. It was not imported into Roblox.
- **Headless:** `blender --background --python tools/blender/make.py -- windmill_dunk` rebuilt the rig and the move from the repository and wrote all four outputs.
- **First run of the Windmill Dunk clip in the game** (work in progress), recorded in Studio from a fixed camera and tiled: the pound dribble, the hop back, the jump, the smash, the ball leaving and returning, the catch and the last pose all happened in order. The old impact flash and smoke hid the landing for most of a second, and the avatar was small and dark against the night sky from that camera.
- **Not checked:** motion by eye (the recording was 15 frames a second and was looked at as stills); sound; a second player; a phone; avatars other than those two; avatars scaled up by LOCK IN.

## 2026-11-23: the `visual-overhaul` branch from a fresh clone

**Build:** commit `fc578fc` on `visual-overhaul`, cloned from GitHub into an empty folder. **Evidence:** `tools/check_vault.py`, file hashes.

- The vault check passed in the clone: 52 notes, 4 canvases, 20 attachments, 625 links. Nothing the notes point at exists only on the working computer.
- The clone's `vault/.obsidian/` held the two tracked settings files and nothing else.
- Both project files were built with Rojo 7.6.1. The development build was **byte-identical** to the validated build from `main`, and the release build matched the hash recorded for `main`. The branch changes documentation and adds one script; it does not change the game.
- **Not checked:** the clone was not opened in Obsidian or in Studio.

## 2026-11-23: the knowledge base opens in Obsidian

**Build:** branch `visual-overhaul`, documentation only; no game code changed. **Evidence:** screen captures of Obsidian 1.15.1 on Andrew's PC, taken by Claude through desktop control; `tools/check_vault.py`.

- The vault was already open in Obsidian. It was then reloaded (*Reload app without saving*) so that it started from the two tracked settings files, and it came back with the same notes.
- Seen rendering as intended, some before the reload and some after: `Home` (properties with `updated` shown as a date, links resolved, the callout); `Baseline Screenshots` (an embedded capture, the warning callout); `SHOW OFF Moves` (the `sources` list, an embedded capture, a callout, the table of moves, 19 backlinks counted); the `Visual Overhaul Roadmap` canvas (cards, group, arrows).
- After the reload, *Insert template* listed the four templates, so the template folder setting is applied. Obsidian wrote `app.json` back with every setting intact.
- Obsidian rewrote the one canvas that was opened in its own file layout, and `app.json` without a final newline. The content was identical both times. All four canvases and both settings files are now stored the way Obsidian writes them, so opening the vault does not leave changes in Git.
- `tools/check_vault.py`: 52 notes, 4 canvases, 20 attachments, 625 links, no problems. Run on a copy with faults planted in it, it reported each one.
- **Not checked:** other windows hid the middle of the Obsidian window from the captures, so every note was seen only along its left side and bottom edge. Most notes and three of the four canvases were checked by the script alone, not looked at. Graph view, search, the mobile app, a second computer and a vault opened from a fresh clone were not tried.

## 2026-11-23: clean clone rebuilds and runs

**Build:** commit `2d014eb` on `main`. **Evidence:** file hashes, Studio console, dev-link commands.

- A fresh clone from GitHub, built with `tools/dev.ps1 build`, produced a place file **byte-identical** to the working build. The release project file matched too. Rojo builds are deterministic.
- That build was opened in a second Studio window and played: the world built (3,108 parts), server and client reported ready, 16 taps on the court filled the lock-in meter, a show-off at the party was accepted, and the in-engine simulation gave the same first LOCK IN time as before.

## 2026-11-23: training zones and permanent unlocks

**Build:** commit `54f6847`. **Evidence:** scripted playtest (`tools/playtest.js`), both simulators, dev-link checks, Studio captures.

**Scripted first session** (real taps at about five a second, real walking, real remotes):

- A fresh profile in the alley court got no bonus; the street paid plain energy; the starter court locked in at its multiplier after 20 HUSSes.
- OVERTIME unlocked at 7:37 of play. The simulator predicted 7:26.
- The walk from the party to the club took 18 seconds.
- The first show-off at the club paid about two and a half times the last one at the party.
- The alley court locked in above its base multiplier, because Lock-In Focus had been bought.
- A **real LOCK IN** reset the run and **kept OVERTIME and the alley court**. Both survived a save and reload (in-memory store). The first show-off of the new run was accepted at OVERTIME.

**Simulators** (offline and in-engine agreed to the second):

| Milestone in a first run | Minute |
| --- | --- |
| OVERTIME unlocked | 7:26 |
| Third move / third ball | 9:56 / 13:43 |
| Fourth move / fourth ball | 19:14 / 26:13 |
| Fifth move / fifth ball | 34:37 / 42:23 |
| Whole club converted in one show | 45:10 |
| First LOCK IN available | 48:04, after 134 show-offs |

Later runs: about 30, 30, 33 and 47 minutes for runs two to five, then much longer (about 149 minutes by run seven).

**Against the previous build**, same simulator: the club at 7.4 minutes instead of 7.6; the first LOCK IN at 48 instead of 50; runs two to five at 30, 30, 33, 47 instead of 36, 35, 40, 62.

**Strategies that must not win** (minutes to LOCK IN in runs one, two and four; normal play is 48, 30, 33):

| Strategy | Result |
| --- | --- |
| Never leave the starter party and court | 167, 103, 133 |
| Perform at OVERTIME but skip training zones | 89, 60, 92 |
| Stop tapping once Auto-HUSS exists | 171, 117, 181 |
| Tap twice as fast | 42, 26, 28 |

Permanent unlocks by themselves moved any run by three minutes or less.

**Dev-link checks:**

- The bonus drains after leaving a zone: under half left after half a second, gone by 1.7 seconds.
- Auto-HUSS alone on the court for four seconds earned no bonus; with the meter already full it did.
- Buying Lock-In Focus while standing in a zone raised the meter's ceiling at once on server and client.
- The guide marker to a zone works. It could not be seen in a capture; it was confirmed by state and by turning its always-on-top setting off.

**Console:** clean. One repeated asset warning comes from the test account's avatar, not from the game.

## 2026-11-23: venue expansion (OVERTIME)

**Build:** commit `ec9843d`. **Evidence:** two scripted runs, simulators, Studio captures, dev-link checks.

- Scripted run at about five taps a second: club unlocked at 7:36, 18-second walk, 28 show-offs in the session, 8 of them at the club. A second run at about eight taps a second unlocked at 6:47.
- A locked stage refused the show-off with a message and showed a red ring. The first visit paid the finder's fee. The unlock card and guide marker appeared.
- A club show-off fired the CO2 jets and put the performer's name on the LED wall. A whole-club lock-in turned everything orange, the bouncers and the line outside started HUSSing, and the signs flipped.
- Roadworks, hoardings and alley fences stopped the player.
- Script cost with both crowds present: about 1 to 2 milliseconds a frame for crowds, about 1 for venue effects. Studio was capped at 15 frames a second, so no frame rate was measured.

> [!warning] Superseded rule
> In this build a LOCK IN took OVERTIME away again. That rule was reversed the same day; see [[Decision Log]].

## 2026-11-23: first playable build

**Build:** commits `b188a55` through `d7096d8`. **Evidence:** Studio playtests and captures made at the time.

The first vertical slice, then retention, the store framework, leaderboards and a feel pass. The detailed results of those sessions were not carried into this vault. The commit messages in Git are the record; the captures are numbers 01 to 07 in [[Baseline Screenshots]].

---

## Related

- [[Verification Status]] for the running summary of what is and is not verified
- [[Evaluation Criteria]] for what future entries should check
- [[Balancing]] for how the simulators work
