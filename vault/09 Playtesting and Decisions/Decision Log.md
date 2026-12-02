---
area: playtesting
status: log
updated: 2026-12-01
---
# Decision Log

Decisions that shaped the game, newest first, with who made them and why. Entries are not rewritten; if a decision is reversed, add a new entry that links back. Use the [[Decision Entry]] template.

"Andrew" means a direction he gave. "Claude" means a call made during development that he may want to change.

---

## 2026-12-01: The release test's six small fixes, and the words chosen for them

**By:** the integration lead's brief (the six defects, in order, from the release test); the wording and the trade-offs are Claude's, his to change. **Status:** on `rc-fixes`, not merged.

- **LOCK IN READY!** with the line "x2 HUSS multiplier for good · open LOCK IN" (the multiplier from `Formulas.rebirthMult`), once a session, in the announcement queue; not at joining with LOCK IN already reached, where the red ! and NEXT GOAL: LOCK IN say it. Why: the brief asked for one clear announcement saying what it gives, and a banner at every join would repeat itself.
- **YOUR FIRST LOCK IN** as the LOCK IN headline at level 0 while short of the requirement (READY TO REALLY LOCK IN? stays for when it can be done). Why: it names the step without asking to confirm what cannot be done.
- **Smaller words rather than new words** for OPEN TO EVERYONE on a phone's VENUES (13 beside YOU ARE HERE, under the phone minimum of 15), and **the wallet hidden** on a phone's MOVES at a complete collection (no room to move the meter). Why: the smallest changes that end the overlaps without changing the game's wording; recorded in [[Known Issues]].

---

## 2026-12-01: Ship on 2 December: a release candidate, the economy and the tutorial in, the new show-offs out

**By:** Andrew ("FINAL DIRECTIVE: SHIP HUSS HUSS HUSS TOMORROW"); the lead's own choices are marked Claude below. **Status:** in force; the release candidate is the branch `release-candidate`, nothing is merged into `main` or published without his approval.

- **The release.** *"We are releasing December 2."* *"I don't want to continue debating minor design decisions. We need a stable release candidate."* A dedicated release-candidate branch; `main` untouched; *"Do not merge into `main` or publish without my approval."*
- **What goes in.** The approved UI polish (`ui-polish-2`), the tutorial overhaul, the approved Lung Capacity fix and *"validated early-game economy changes"*, with *"Preserve the 8–10-minute first LOCK IN target."*
- **The first show-off.** *"Prioritize a spectacular first payout. Encourage a full Energy bar during onboarding, but allow an earlier SHOW OFF when eligible. Use the proposed easier-crowd tuning only if it passes a quick in-game sanity check. Ensure the player can clearly find the SHOW OFF pad and understand what to do next."* This settles the open question of the small first show-off: the guidance asks for a full tank; SHOW OFF still opens at its minimum.
- **Animations.** *"Use approved animations and reliable fallbacks. Keep unfinished Tornado, SOLAR, and GLORY implementations out of the production build until approved. Do not block the launch on their completion."* *"Do not build the third venue."*
- **Testing and release.** One continuous fresh-player test and focused regression checks, real gameplay where available, simulated tests kept apart from real-device tests. The publishing requirements checked; icon, thumbnails and description prepared. *"Do not enable fake launch discounts or unconfigured purchases."*
- **Fable is not used from here;** the work runs on Opus.

**Claude's calls in carrying it out** (his to change):
- **The economy is applied as the progression proposal recommended for decisions 1 to 8, 10 and 14** ([[Balancing]]): it is the package the simulator validated, and without it the first LOCK IN takes about 1h21m, not 8 to 10 minutes. Decisions 9 and 11 to 13 wait. The easier crowd (14) goes in only if the in-game check passes.
- **The unapproved pilots are left out of the release build** (`default.project.json` ignores their clips and effects modules), not only switched off; the development build keeps them for review. With nothing of them loaded, the moves 5, 7 and 8 are the original ones.
- **Integration happened on `showoff-advanced`,** then `release-candidate` was cut from it. Conflicts in the vault's logs were resolved by keeping both sides' entries; in the Source Map by keeping both sides' text. In code: `UI/Onboarding.luau` is the tutorial's version (it reads the Lung Capacity fix's minimum); `UI/Rewards.luau` keeps the UI polish's CLAIM! note behind the tutorial's reveal.
- **The other sessions were not messaged or resumed**, so that no further Fable time was used; their branches were fully committed and are merged.

---

## 2026-12-01: The first SHOW OFF waits for a full bar; SHOW OFF works earlier

**By:** Andrew (the direction, relayed by the integration lead for the release on 2026-12-02); Claude (how it is built). **Status:** built on `rc-firstshow`, not merged.

- **Andrew:** *"Prioritize a spectacular first payout. Encourage a full Energy bar during onboarding, but allow an earlier SHOW OFF when eligible."* The pad must be easy to find and the next step clear; the 8 to 10 minute first LOCK IN target stays. This answers the open question of the tutorial prototype, which prompted the first show-off at SHOW OFF's minimum ([[First-Time Tutorial]]).
- **Claude:** between the minimum and a full tank the words say FILL THE BAR! by HUSS and SHOW OFF's away tab is silent; GO SHOW OFF! and the pad's pulse come at a full tank. A player who presses SHOW OFF away from a stage while eligible is guided there at once, and one who walks onto the pad early can press SHOW OFF there. **Why:** one instruction at a time, and an early show-off is never blocked or left without a way to the pad.
- **Claude:** the first payout's accent was strengthened with what it already had: a larger amount, FULL SEND as a part, a longer count-up. **Why:** the brief's "strengthen what already exists"; no new system or asset.

---

## 2026-12-01: How SOLAR and GLORY were built; the graphics quality the recordings were made at

**By:** Claude (the lead), while carrying out Andrew's approval of 2026-11-30 (the entry below); every item is his to change. **Status:** in force for the two pilots on `showoff-advanced`; neither is the production move, and both wait for him to play them ([[Advanced Show-Offs]]).

- **SOLAR: the camera holds on the eclipse through the snap, and the sun's fall is the first HUSS.** The three bounces moved a few frames later inside the same length. **Why:** in the first takes the camera left at the snap, so the diamond ring had two frames and the picture cut to confetti; the eclipse is the moment he called the signature.
- **SOLAR: the dark is the performer's own, and it is not `ShowDim`'s full level.** A lower `ShowDim` level, a colour grade of the move's own that follows it, the venue's bulbs, balloons and LEDs faded for his picture only, and a fill on him that does not depend on lights. **Why:** his safeguards (a local presentation, nothing shared); and at the lowest graphics quality the performer went black in the full dark during the lift-off, which his visibility rule forbids.
- **SOLAR: with SHOW-OFF CINEMATICS off, the dark and the grade still apply.** **Why:** that is what the other pilots' dimming already does. **Open for him:** whether "cinematics off" should also mean "no darkening".
- **GLORY: at the apex the winged disc stands above his head, not behind it.** **Why:** behind his head only a rim of gold showed and the picture was a man with angel's wings and a halo, the thing he warned against (*"generic angel wings pasted onto the avatar"*). Above his head the viewer sees that the wings are the ball's.
- **GLORY: the apex was raised to about nine studs under his feet.** **Why:** at four studs he barely left the stage; the air over both stages is empty (the party's strings of bulbs are beyond the stage's edge, OVERTIME's truss is far above).
- **GLORY: the second pair of wings, of light, was tried and removed.** **Why:** it rendered as two flat yellow cones at both graphics qualities; it was optional in his brief.
- **GLORY: the apex, the landing and the three poses are filmed from the gate's side,** so in those beats he faces away from the party's crowd. **Why:** at the size cap a crowd-side picture puts the gate's beam behind him. For spectators the winged disc is in front of and above him; the column and the rays are drawn behind whichever of the two is farther from each viewer's own camera.
- **GLORY: the wings' span is limited by the room and grows as the ball rises clear of it.** **Why:** at full span low down they would pass through the party's strings of bulbs, and shrinking the design everywhere would cost the apex its span.
- **Both: the HUSS beats and the impact moved inside the move.** Length, power, cost and the payout's time are unchanged.
- **Recordings were all at the lowest graphics quality.** Studio's play quality on the development PC is Level01; this was found on 2026-12-01 and was already so. Every take of every move before that day therefore shows no bloom and few lights. **From now on** each new move gets one take at the highest level as well (the setting is put back and read back in the same slot), and anything that glows is tuned to hold at both ends.
- **Two builders per move and an independent code review before merging.** One builder for the clip and its cameras, one for the effects, in the move's worktree, with the clip's event names as the contract. **Why:** his demand for parallel work. The review found a multiplayer defect in each effects module that no take from the performer's camera could show (SOLAR: the eclipse's disc turned see-through near a camera and had no distance limit; GLORY: the column and the rays lay across his body for crowd-side viewers); both were fixed before the merge.

---

## 2026-12-01: The UI polish is approved, and reaches `main` with the advanced show-offs

**By:** Andrew, on the compact review of `ui-polish-2` (the two desktop HUSS Power places, SHOP and REWARDS, the pad: [[Playtest Log]]). **Status:** in force.

- **Approved for integration.** He answered the review with *"Approve integration"*.
- **The route.** `ui-polish-2` was cut from `showoff-advanced`, so merging it into `main` would also have put that branch into `main`: the approved Meteor Dunk, the cinematic skip, and the three pilots, still off and Studio-only, GLORY still being fixed. His own rule for the show-offs is that they are not merged into `main` without his approval ([[Advanced Show-Offs]]). Asked which way, he chose *"With the show-offs"*: `main` stays as it is; the UI polish goes into `showoff-advanced`, where the other workstreams meet, and reaches `main` together with the show-offs when he approves them. Not chosen: `main` now with the show-offs, or the polish alone rebuilt on `main` (its settings row shares room with the show-off branch's cinematics switch).
- **Who merges.** `showoff-advanced` is the lead's branch, checked out in the main folder, so the lead merges `ui-polish-2` into it. A trial merge with that branch as it stood (10ca9fc) had no conflicts.

---

## 2026-12-01: The UI polish list: Andrew's answers; on a desktop HUSS Power goes above UPGRADES

**By:** Andrew, on the report of the polish list (the entry of 2026-11-30 below); the comparison's outcome and the details are Claude's, his to change. **Status:** in force; built on `ui-polish-2`, pushed, not merged into `main`.

- **The launch sale stays off.** *"Keep it disabled until we configure real Roblox products/passes and verified prices. Our goal is a genuine 50% launch promotion, but don't invent prices, create fake discounts, or enable promotional claims prematurely."* Nothing was changed for it: `Config.Sale` is off and empty. The percentage shown is worked out from the two real prices, so a 50% promotion is a regular price twice the sale price, never a number typed in.
- **Desktop HUSS Power: compare the two places, then choose.** *"I'm leaning toward the right-side placement for consistency with mobile and a cleaner title progression area. Show actual side-by-side Studio screenshots and evaluate the reward fly-in, readability, and spacing. Choose the stronger layout based on the results."* **Claude chose above UPGRADES** for the desktop class (`Layout.POWER_DEFAULT`), on what the comparison showed ([[Playtest Log]], 2026-12-01):
  - *The title's area:* with the counter gone the top centre is the title plate alone, 76 pixels tall in his Studio viewport where the module was 144.
  - *The fly-in:* to the top centre the amount goes straight up from over the head, across the title plate, and its receipt stands under the plate as a third thing in the middle of the screen. To the counter above UPGRADES it travels right, under the boosts, and comes up into the counter from its open side, crossing nothing; the receipt stands beside UPGRADES. The longer way is the easier one to follow.
  - *Readability:* the number is nearly the size it was (its sizes are in `Theme.glaze.hud`), and it stands over what it buys.
  - *Spacing:* with four boosts and the LOCK IN badge the right edge keeps 33 to 35 design pixels between its top and its bottom, where it kept 63 to 65: tighter, and still twice the clearance. Nothing overlaps on any preset.
  - *Consistency:* it is the phone's arrangement (B Rail V2).
  The top-centre place, with its bolt no longer cut, stays as the lab's `power top` and is what a tablet and a TV keep: a TV's right edge has no room for the counter, and a tablet was not part of the question.
- **HUSS POP-UPS: one switch, this scope.** *"One Settings toggle is correct. Keep its scope limited to nonessential HUSS-related floating text, numbers, floor rings, and sparks. Preserve essential UI feedback, crowd reactions, SHOW OFF effects, important milestone notifications, and gameplay functionality. Also consider capping simultaneous manual-HUSS floating indicators at around three or four to avoid excessive clutter."* The scope stays as built. **Claude:** the cap is four (`VFX.HUSS_POP_LIMIT`), whatever the switch says: every HUSS still shows its word and its number, and the oldest on screen go the moment a fifth would join them.
- **The menu's order stays.** *"I care more about SHOP being visually prominent and accessible than its exact row."*
- **The pad's rim is the clean ring.** *"Choose the clean orange ring around a dark stage, rather than a large solid-orange band. Make sure it's sufficiently visible and has no z-fighting or conflicting edges."* He also asked that the pad be *"generated consistently for future venues"*. **Claude:** one function builds every venue's pad (`kit.showStage`, its numbers in `BuildKit.SHOW_STAGE`): the ring is a stud wide at both venues (OVERTIME's was thinner), its top under the stage's own, no two faces at one height, and the words turn to whoever faces the venue's crowd, worked out from the venue's own stage and dance floor.
- **CLAIM! stays large and readable** (his check): the tab's words are a size up, and never under a set least size on a small button (`Theme.glaze.hud.noteTab`).
- **Integration.** *"Push `ui-polish-2` after completing the remaining checks, but do not merge into `main`. Coordinate integration with the ongoing Galaxy, ASCENSION, progression, and tutorial workstreams."* **Claude:** `showoff-advanced` (with SOLAR) was merged into `ui-polish-2` before the checks; trial merges with `showoff-ascension`, `progression-fixes` and `tutorial-overhaul` found every source file merging by itself and conflicts only where two branches add entries at the top of the same vault notes (both are kept).

---

## 2026-11-30: Galaxy Dribble becomes SOLAR; ASCENSION turns heavenly, winged and golden; the Tornado stays a pilot

**By:** Andrew, after the three pilots' recordings and the lead's three new directions for Galaxy Dribble, which he called *"the weakest"* of the advanced moves; the lead's own choices are marked Claude below. **Status:** in force; both are in production and neither is built yet ([[Advanced Show-Offs]]). It replaces *First Light* as Galaxy Dribble's direction and *The Mirror Ball* as ASCENSION's look. Both built pilots stay in the tree for rollback.

- **Why Galaxy changes.** It has to be *"truly OTHERWORLDLY and ETHEREAL"*, and the built pilot is a gymnast's routine.
- **SOLAR.** *"I approve SOLAR as the new Galaxy Dribble direction."* The story he set: *"Dribble → celestial bodies are born → basketball ignites as a sun → gravity disappears → planets orbit → eclipse → finger snap → solar system collapses back into basketball."* *"The character should feel almost like a cosmic conductor. Focus on graceful, controlled, weightless movement rather than athletic tricks or exaggerated gymnastics."* *"Galaxy should feel like the universe briefly obeys the player."*
- **The planets.** *"I don't want the orbiting objects to look like three ordinary basketballs with different color tints."* His hybrid: *"The player's first three dribbles give birth to three small glowing basketball-like celestial objects. These gradually transform into distinctive miniature planets"*; *"Preserve subtle basketball-inspired detailing if it strengthens the game's identity, but don't let it make the solar system look cheap or goofy. The main basketball becomes a luminous, genuinely impressive miniature sun."* *"Don't spend excessive time making photorealistic planets."*
- **The eclipse is the signature moment,** *"different from Meteor Dunk's ring of fire"*: a deep blue and violet venue, a luminous corona, thin orbit trails, a subtle distortion of space, the planets aligning, a brief stillness, and *"a dramatic diamond-ring glint when the eclipse ends."* *"Avoid a generic orange fire explosion or heavenly gold rays."*
- **Time suspension: approved with safeguards.** *"a local visual presentation effect, not a change to shared gameplay simulation. Other players should continue seeing their normal world and crowd behavior. Don't interfere with server-controlled actions, other players' animations, reward timing, or audio state."* If slowing the crowd locally is fragile, the impression is made with the move's own particles, light and sound. A skipped cinematic must restore the camera and the effects cleanly.
- **Readability.** The planets never hide the character for long; *"the camera shows the player commanding the solar system, not merely a collection of floating spheres"*; *"The 16-stud outer orbit should be tested against both venues' actual geometry, especially OVERTIME"*; *"Make sure the eclipse and finger snap read immediately at full speed, including on mobile."*
- **How it is built.** No further approval checkpoint. The core mechanics in Roblox first (the sun, three distinct planets, stable orbits, the floating conductor, the alignment and the snap), then choreography, camera, effects, sound and the return to play. *"Give me a short full-speed preview as soon as the core solar-system sequence is playable. Then refine its visual quality."* *"Preserve the old Galaxy version for rollback until I've approved SOLAR after playing it."*
- **ASCENSION.** *"Keep the humorous strongman lift."* *"The basketball becomes luminous gold. Beautiful wings emerge from the ball. The performer begins floating upward. A column of heavenly light develops. Optional wings of light spread from the character near the apex. A halo or radiant celestial crown can emphasize the climax. The descent should feel grand and powerful. Golden light, feathers, and a rising musical chord."* *"Don't let it become generic angel wings pasted onto the avatar. The wings need to be designed, animated, and staged intentionally, with concrete visual references."* The mirror ball may stay only *"if it combines beautifully with the heavenly presentation, but don't force the disco identity."*
- **The two identities.** *"Galaxy = cosmic, dark, orbital, mysterious, weightless. ASCENSION = heavenly, bright, golden, majestic, transcendent."*
- **Tornado Handles.** *"Keep Tornado Handles as a pilot for now. I want to personally judge the full-speed animation and sound before promoting it."* No Tornado work unless his review finds something.
- **Other work runs separately.** UI polish, progression and the tutorial's design continue in their own sessions and branches; this pass does not touch their branches or shared files. `main` stays untouched.

**Claude's calls in carrying it out** (his to change):
- **The sun hovers above him and every orbit passes over his head.** **Why:** his rule that the planets never hide him is then true by construction, not by fading; and a figure under his own sun, the system turning round him as its axis, is the picture of him commanding it.
- **Three planets: an ice world, a ringed giant, an ocean world with a moon,** from engine parts and materials, each keeping one thin seam line as the trace of the basketball it was born from. **Why:** told apart at a glance on a phone; nothing to upload.
- **The eclipse is drawn for each client's own camera,** and **time's suspension is made of the move's own motes, the dark and the sound.** Nothing of the crowd system or the music's playback is touched. **Why:** his safeguards.
- **This version of ASCENSION drops the mirror ball** (the built pilot stays behind a switch). **Why:** two identities compete; gold, wings and light are one.
- **The wings belong to the ball, never to him.** The staging idea is the winged sun disc: at the apex the winged ball stands exactly behind him for the lens, so for one held beat its wings are his and its disc is his halo; then he takes it overhead, the lift's lockout made weightless, and comes down under it. **Why:** his warning against *"generic angel wings pasted onto the avatar"*. The wing's named references are in [[Advanced Show-Offs]].
- **The landing is the impact, and the three HUSS beats are strongman poses under the winged ball, the last with the wings flexing as he flexes.** **Why:** the comic lift needs an answer at the end; between the two it is played straight.
- **Two builders per move,** one for the clip and its cameras, one for the effects, in the move's own worktree, with the clip's event names as the contract between them; SOLAR has first call on Studio. **Why:** his demand for parallel work and an early preview.

---

## 2026-11-30: The UI polish list: what each of the eight items was taken to mean

**By:** Andrew named the items (his list of 2026-11-30, after the advanced show-off pass; his words are quoted). What each means and how it is built are Claude's calls, made from his screenshots of that afternoon and from the game as it ran, and his to change. **Status:** built on `ui-polish-2` (from `showoff-advanced`), not merged. Five questions are open with him, marked below. What was checked is in [[Playtest Log]]; the screens are in [[HUD and Panels]] and [[UI Layout]].

- ***"Large SHOP button and compact REWARDS button."*** Taken as: the two trade places in the Glaze menu. SHOP is the button two cells wide, REWARDS one cell. **Claude:** REWARDS goes in the last row so that what waits can hang under it; the old menu stays in the lab (`menu rewards`). The classic look's six equal buttons are unchanged. **Open:** the order of the buttons, if he wants another.
- ***"CLAIM! instead of 7 TO CLAIM!"*** Taken as: the note says only that something waits; the count is already on the bubble. **Claude:** on the one-cell button the note is a gold tab hanging from its bottom edge, CLAIM! for anything that can be claimed; while nothing can, the time to the next playtime gift on a navy tab. The streak day, which the wide button showed last, has no place on the small one and is left to the DAILY tab.
- ***"Configurable genuine launch-sale presentation."*** Taken as: the shop can present a launch sale, set up as data, and only ever a true one. **Claude:** `Config.Sale` holds it and is off and empty; an item is shown as on sale only while the sale is on, has an end that has not passed, the item can be bought, has a regular price in the config, and the price Roblox itself reports for it is lower. The percentage is worked out from those two prices and rounded down; it cannot be typed in. A sale longer than `maxDays` is not shown. **Why:** a struck-through price that was never charged, or a countdown that never ends, is the fake discount he ruled out with the word *genuine*. **Open, and only his to give:** which items, their regular and sale prices, the dates, the wording; and the items themselves do not exist yet (every id is 0).
- ***"Desktop HUSS Power placement."*** Taken as: on a desktop the counter's bolt was cut by the top of the screen (his full-screen capture shows it: the bolt stands out of the counter by more than the desktop's margin). **Claude:** the counter stays at the top centre over the title and the module keeps room over it, so the whole bolt shows; a TV, whose margin was already enough, does not move. The phone's arrangement (the title alone at the top, the counter above UPGRADES with the boosts beside it) is built for a desktop too as a lab choice (`power side`), because that is the other thing the words could mean. **Open:** which of the two he meant, or another place.
- ***"Close-button X rendering."*** Taken as: the X on a window's red close button read as a thin X inside a pale ring (his close-up shows it). It was the icon atlas's `close` drawing, whose white sticker edge is right for an icon on a plate and wrong on a 58-pixel red button. **Claude:** the Glaze and Foil windows' close buttons draw the X themselves, two crossed bars with one ink outline; no new image is uploaded. The classic window keeps its icon, which has no sticker edge.
- ***"Auto HUSS feedback."*** Taken as: nothing told the player that Auto HUSS was working. It ran on the server and only the energy number moved: no motion, no sound, no word; other players saw the character HUSS and its owner did not. **Claude:** each automatic HUSS now plays on the player's own character as it always did for others, the energy bar wears AUTO and what it adds a second on a tab while Auto HUSS is filling it, and each one floats a small number. It stays quiet while the player HUSSes by hand. The client only shows it: what is earned is unchanged.
- ***"Effects/popups toggle."*** Taken as: a switch in SETTINGS for the decorations of HUSSing. **Claude:** HUSS POP-UPS, on by default and saved with the player's other settings; off, it hides the floating HUSS words, the numbers that rise with them (Auto HUSS's too) and the rings and sparks where the ball meets the floor. It leaves the sound, the breath, the buttons' own feedback, show-offs, the crowd and announcements, and REDUCE EFFECTS stays as it is. What it covers is one table (`VFX.HUSS_POPUPS`). **Open:** what it should hide; whether he wants two switches (effects, pop-ups) instead of one.
- ***"SHOW OFF pad orientation and orange edge fixes."*** Taken as: the words on the stage lay on their side in two lines for anyone walking on from the gate, and the party stage's orange rim was broken into dark wedges (both in his captures). **Claude:** the label is turned to read left to right with its top towards the crowd, at both venues; the party's glowing skirt now ends under the stage's top instead of level with it (two surfaces at one height flickered), so a clean orange ring shows round a dark stage, as OVERTIME's always did. **Open:** whether the rim should rather be a wide solid orange band.

**Also Claude's, in carrying it out:** the dev link's port can be set by a build (`DevLinkPort`, `DEVLINK_PORT`), so that a second build can be tested in its own Studio window without stopping the playtest left running for Andrew ([[Build and Tooling]]).

---

## 2026-12-01: The revised economy as proposed: what was chosen inside it, and why

**By:** Claude, answering Andrew's direction of the same day (the entry below). **Status:** proposed. None of it is in force: the values are the simulator's `ECONOMY` table, `Config` is unchanged, and every point waits for Andrew. The projections are in [[Playtest Log]]; they come from three assumed players, and nobody has played this economy.

- **The first run is fitted show-off by show-off, not minute by minute.** The ordinary player's first run is eighteen show-offs, so each early ball and move costs a little under what one show-off pays where it should arrive, and the first LOCK IN comes two show-offs after the fifth ball. *Why:* a run that short has no minutes to tune.
- **Tiers: the later balls and moves each need a LOCK IN level.** *Why:* Andrew wants the Meteor Dunk behind the first LOCK IN and within reach after it. With prices alone, a player who does not press LOCK IN reaches it sooner than one who does (3:31 against 7:05 after LOCK IN becomes available, ordinary player), so only a rule or a price wall keeps it behind.
- **Five balls owned at the first LOCK IN, the starter included.** *Why:* both of Andrew's readings were modelled; four puts the ordinary player at the lower edge of his window (8:14) and six past it (10:16).
- **The Meteor Dunk about seven minutes after the first LOCK IN, with Tornado Handles as the first purchase after the rebuild.** *Why:* cheaper, the two moves arrive a minute apart and blur; dearer, four minutes pass with only upgrades to buy.
- **LOCK IN requirements as a table for the first eight, then a small factor,** not a constant large one. *Why:* a LOCK IN adds one to the multiplier, a smaller relative gain each time, so a requirement that keeps multiplying makes every run longer than the last without limit.
- **The party's whole crowd converts on about the fifth show-off, and the club's first night is a clear step up from it.** *Why:* the game's largest crowd moment is never reached at the party today.
- **Rewards worth a multiple of the best show-off of the current run, not counted towards LOCK IN, with no flat amounts.** *Why:* sized by the best show-off ever, one night's reward replaces two thirds of a run after a LOCK IN. "Worth a multiple of what a full tank would pay right now" was tried and dropped: stacked claims compound, because each is spent before the next is valued.
- **A cheer refills the cheerer at most once between two of their own show-offs.** *Why:* it closes the ring of cheering players for any group size and leaves the chain and the performer's bonus as they are, so playing together still pays.
- **A HUSS outside a training zone worth a quarter** (a recommended option, not in the base projections). *Why:* the proposed first run ends before tanks have grown, so standing on the stage and never leaving it wins the whole first run ([[Known Issues]]).
- **Lung Power growing a little faster per level** (a recommended option; it needs a re-fit of the later requirements). *Why:* a tank takes longer and longer to fill, and late runs become mostly HUSSing ([[Known Issues]]).
- **Not now:** keeping learned moves through a LOCK IN (to be judged after the first LOCK IN has been played at the new pace), and a longer tail (to be decided with the third venue, which the projections place provisionally at the fifth LOCK IN).
- **The target is met by the ordinary player and not by the other two,** and the assumptions were not bent to hide it: players who differ by a factor of two in speed cannot share a two-minute window.

---

## 2026-12-01: The first LOCK IN in eight to ten minutes; the fix of SHOW OFF's minimum approved

**By:** Andrew, in reply to the pacing proposal of 2026-11-30 (the entry below). **Status:** the fix is approved and, after the checks he asked for, pushed on `progression-fixes` (not merged). The new pacing is his direction; the numbers that would carry it are a proposal waiting for his approval, and nothing in `Config` has changed.

- **The target moves.** *"The first LOCK IN should happen within approximately 8–10 minutes of gameplay, not 46–48 minutes."* *"I do not want progression to be uniformly fast."* The shape he wants: *"Rapid early rewards → growing anticipation → earned first LOCK IN → exciting Meteor Dunk goal → steady long-term progression with spectacular milestones."* *"This is an important product decision that supersedes our previous timing assumptions."* It replaces the targets of [[Balancing]] (a first LOCK IN inside one long session) and the proposal of 2026-11-30.
- **The first three minutes:** the player should feel *"Wait, I'm already unlocking all this?"*, through real gameplay rewards, *"not automatic handouts tied to elapsed time."*
- **Minutes three to ten:** *"progression should gradually become more demanding"*; about four or five of the twelve balls by the first LOCK IN (both readings, with and without the starter ball, to be modelled); *"Avoid a sudden price wall"*; 8 to 10 minutes *"for an ordinary engaged first-time player, including reasonable exploration and imperfect decisions"*; *"The milestone should feel earned, not automatically awarded."*
- **After it:** *"Meteor Dunk must remain after the first LOCK IN"*, a goal that takes some effort but no *"enormous grind"*; then a steadier cadence that neither unlocks *"everything in a couple of hours"* nor builds *"abrupt exponential price walls"*; the prestige of the Galaxy Dribble, ASCENSION and the top balls kept; room for the third venue, modelled with provisional assumptions only; about four LOCK INs before ASCENSION as a first target, *"but don't treat that number as more important than the actual player experience and elapsed time."*
- **Spectacle:** the moves a player sees in the first 2, 5 and 10 minutes audited; if the first four are not different or exciting enough, *"identify the specific deficiency and coordinate with the animation workstream rather than silently redesigning them."*
- **The first LOCK IN:** *"one of the most memorable moments of the opening session"*, saying that something significant was achieved, that progression improved for good and that a new tier is in reach; the disclosures and the two-step confirmation kept; not long or unskippable; *"Do not implement a major LOCK IN cinematic overhaul without design approval."*
- **The fix:** *"I approve the targeted effective-capacity-based fix."* *"Purchasing Lung Capacity should never make it dramatically harder to perform the core SHOW OFF action."* Seven checks before it is final (all in [[Verification Status]]); it *"may be finalized and pushed after validation."*
- **Rewards and cheering:** quantify both under the new economy and propose corrections, *"Provide before/after simulation results before changing these systems."* *"I want social play to be beneficial, but not an endlessly recyclable source of Power."*
- **Boundaries:** *"Do not implement the broader pricing and progression changes yet. First show me the recommended values, simulation results, and tradeoffs so I can approve the overall economy."* `main` untouched until he approves integration. *"Don't optimize for uniform unlock intervals. Optimize for a compelling progression rhythm that hooks players early, makes major achievements feel earned, and sustains interest over multiple sessions."*

---

## 2026-11-30: SHOW OFF's minimum follows the driven tank; ball and move prices wait for Andrew

**By:** Andrew (the two items, from his list of what comes after the animation pass, in the entry below); the rule, the simulator work and the proposal are Claude's, his to change. **Status:** the rule is built on `progression-fixes` (cut from `showoff-advanced`), not merged; the prices are a proposal and nothing about them is changed.

His words: *"Fix the lung-capacity/20% SHOW OFF threshold trap."* *"Rebalance BALLS and MOVES unlock pacing based on actual projections."*

**The trap, as worked out.** A show-off needed a share of the whole tank, and Lung Capacity grows the tank without making it fill any faster, so every level of it pushed the next show-off further away. Bought ahead of Lung Power (one press of MAX with a reward in hand, most of all right after a LOCK IN) it left SHOW OFF hours of HUSSing away with no HUSS Power to buy the way out, since HUSS Power only comes from show-offs ([[Playtest Log]], the simulator's `trap` mode).

**The rule (Claude).** SHOW OFF's minimum is the same share of the driven tank: the tank, or the tank Lung Capacity would give at the player's Lung Power level if that is smaller, without the Giant Lungs pass. A cheer's refill is a share of the same tank. Everything else about a show-off is as it was: it spends all the energy, a full tank is a FULL SEND, the payout is the same formula. **Why this one:** it changes nothing for a player whose Lung Capacity is not ahead of their Lung Power (the reference timeline is the same to the second), it opens SHOW OFF at once for one who is in the trap already, and it takes nothing away from anyone.

**Set aside:**

- *Refusing Lung Capacity past the Lung Power level.* A player who leans towards Lung Capacity is the faster one, by about three minutes in a first run, because a loop is mostly walking: the refusal would slow sound play, put a new "not yet" on a card of the upgrades window, and do nothing for a profile already in the trap.
- *A minimum counted in HUSSes, or a small fixed amount.* It would be the working rule for every player from about the end of a first run, not only for those in the trap, and it either shrinks a cheer for everyone late in the game or lets two players pass energy back and forth without HUSSing.
- *A smaller share.* The wait still grows with every level of Lung Capacity; it only starts lower.

**Why the cheer moved with it.** A cheer was worth less than the minimum, so one cheer never paid for a show-off. With the minimum lowered and the cheer left on the whole tank, it would for any tank two levels ahead of Lung Power, and two such players would need no HUSSing at all (the figure is in [[Playtest Log]]).

**Cost.** A cheer refills less than it did for a tank bought ahead of Lung Power. The Giant Lungs pass, which is not on sale, no longer raises the minimum or the cheer. A player with a tank far ahead who shows off the moment SHOW OFF opens earns very little from that show, as a new player does: the button's own payout line says so before they press. One more number in the derived stats and one switch in `DevFlags`. **Rollback:** `DevFlags.showMinLegacy` ([[Balancing]]).

**Not part of it, found on the way** ([[Known Issues]]): a ring of three players can cheer each other's energy round without HUSSing, before and after; the lab's `late` and `max` presets cannot refill their tank; the tutorial's first step waits for a full tank.

**The prices of balls and moves.** Projected with the simulator's new `pacing` mode for the reference player and for an assumed casual one ([[Playtest Log]]). A set of new prices for moves 5 to 8 and balls 5 to 12, with their projections and the questions only Andrew can answer (whether the Meteor Dunk belongs in the first run, how many LOCK INs before ASCENSION, whether every ball should be reachable before a third venue exists, whether a first run of 46 and a half minutes is acceptable), was written to `review/progression/PACING.md` in the main checkout. **Why it stops there:** a rebalance of what players unlock and when is a consequential design decision.

**Affects:** [[Balancing]], [[HUSS Energy]], [[HUSS Power and Upgrades]], [[Known Issues]], [[Verification Status]]; [ReplicatedStorage/Shared/Formulas.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Formulas.luau), [ServerScriptService/Server/PartyService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/PartyService.luau), [tools/balance_sim.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/balance_sim.py).

---

## 2026-12-01: Calls made while building the tutorial prototype

**By:** Claude, while building the approved design on `tutorial-overhaul` ([[First-Time Tutorial]]); each is Andrew's to change when he reviews the prototype. **Status:** built on the branch, not on `main`, not yet seen by him. It carries out the entry below.

- **The first show-off's default timing is two shots, not three.** **Why:** in the three-shot timing the far shot is on screen for about a third of a second, which reads as a flicker, and the front view cannot give up more time without losing the crossover's last pose. Both timings stay switchable (`firstshow two|beats` in the [[UI Lab]]).
- **The rest of the menu arrives with the first payout after the tutorial is done,** not with "the second payout" of the design. **Why:** a player who goes at the minimum needs two show-offs before anything can be bought, and the menu must not land on top of SPEND.
- **No SHOW OFF prompt inside the server's cooldown.** **Why:** the player must never be told to press while the server would refuse.
- **The end tag names the goal:** NEXT GOAL: and the next title.
- **SHOW OFF's away tab is silent while the chip is up.** **Why:** the same instruction is not said twice in different words. This answers the open question of the design about GO TO A STAGE beside GO SHOW OFF!.
- **A HUSS does not cancel the opening.** **Why:** a quick player would otherwise never see the three lines.
- **The pad is not marked from the court** (no light shaft, no trail): one chip and one pulse, as Andrew asked for the simplest combination; the chip carries GO SHOW OFF! until the pad comes into view. Whether that is enough is an open question.
- **BALLS and MOVES arrive together with the first upgrade.** The progression session suggested following the order of the purchases instead; that is Andrew's to choose once the new prices are decided.

---

## 2026-12-01: The first-time tutorial's design is approved: learn by doing, built as a prototype first

**By:** Andrew, after reading the audit and the eight proposed decisions, with an addition the same day; the lead's own calls are marked Claude below. **Status:** in force; being built on `tutorial-overhaul` ([[First-Time Tutorial]]). It answers the entry of 2026-11-30 below.

- **The direction.** *"I agree with your overall direction: a short, contextual, learn-by-doing tutorial that prioritizes an excellent first SHOW OFF experience."* *"I want the tutorial to feel almost invisible."* The player has control at once, with no mandatory waiting and no controls disabled without a compelling reason, and learns the loop by playing it: *"HUSS → Build Energy → Find the stage → SHOW OFF → Earn Power → See the next goal."*
- **The HUD.** *"Ten buttons and four readouts immediately visible is too much for a first-time player."* It is revealed progressively, but *"don't hide essential controls or make the UI suddenly rearrange itself in a confusing way. Prefer a stable layout where relevant elements become visible, highlighted, or emphasized when needed."* *"The tutorial must never hide the action it's trying to teach."*
- **The first payout.** The blocking card goes: *"let players actually watch the result of their SHOW OFF."* No other intrusive overlay replaces it; the crowd, the conversion to HUSS Power and the fly-in carry it, with *"a brief celebratory accent"*.
- **The first show-off's camera.** *"Experiment with the timing of the existing shots before introducing an entirely new camera system. Use full-speed Roblox footage to judge the result."* The performer stays visible, THE PARTY sign stays out, the camera returns smoothly.
- **The opening.** The live world instead of the black card, and *"the player should not be required to sit through three seconds of noninteractive narration. Let the camera establish the venue while the player is already able to move or HUSS."*
- **Skip.** One press, no confirmation, placed away from accidental taps; it cleans up at once, grants nothing, cancels nothing and saves completion; HOW TO PLAY in SETTINGS; tested at every stage, the first cinematic and the reward included.
- **The reveal afterwards.** Gradual, on *"meaningful gameplay moments rather than arbitrary delays"*, and not *"another lengthy tutorial"*.
- **The words.** Eight is a ceiling, not a target; *"Don't explain concepts that the visuals already communicate."* The closing LOCKED IN. goes, *"because the player hasn't actually performed a LOCK IN yet"*; the ending celebrates the first SHOW OFF and names the next achievable goal.
- **Wayfinding.** The marker hidden by the HUD and the hint that expires are both to be fixed: guidance stays until the player arrives, on desktop and mobile, and recovers if the player wanders.
- **Guiding players to SHOW OFF (his addition).** From the moment the player has the real minimum for a show-off, with the Lung Capacity fix's rule: *"Don't wait for 100% Energy if SHOW OFF is already available."* A short instruction such as GO SHOW OFF!, the pad highlighted, a direction indicator that still reads when the pad is off screen; *"Choose the simplest effective combination rather than displaying all these elements simultaneously."* On the pad already, the SHOW OFF action is highlighted instead. *"Don't make players search for the next action during their first 30 seconds."*
- **Progression.** The first LOCK IN is to come at about 8 to 10 minutes for an ordinary engaged player; the tutorial stays about 30 seconds and does not teach LOCK IN. *"Don't invent special currency grants that invalidate our economy simulations."*
- **Testing.** A working prototype first; then, before final approval, three to five people who have not played, observed without coaching: time to the first HUSS, SHOW OFF and HUSS Power, whether they know where to go and what to do next, where they hesitate, skipping, whether the first reward satisfies. *"Do not claim improved retention without player data."*
- **How.** No further research phase or review page; Opus for routine engineering, Fable for the UX, the words, the hierarchy, the first SHOW OFF and the footage; `main` untouched; other branches' approved changes come through the integration owner.

**Claude's calls in carrying it out** (his to change):
- **The server's first tutorial step ends at the show-off minimum, not at a full tank,** following his addition. **Why:** it is the server's own eligibility rule, and it ends the case the progression pass found, where a new player who put a code's reward into Lung Capacity had hundreds of HUSSes to a first full tank.
- **The tutorial loops HUSS and SHOW OFF until something can be bought,** instead of assuming the first payout buys an upgrade. **Why:** at the minimum a new player's first show-off inspires 1 of 42 and pays 6, against 5 and 43 with a full tank, and the cheapest upgrade costs 12 (the game's formulas on 2026-12-01). This is put to him as an open point: his addition makes that small first show-off the likely one.
- **One guide element, not five:** a chip that carries the words and an arrow, stands over the pad while the pad is in view and holds to the screen's edge pointing at it when it is not, plus a pulse on the pad. No trail on the ground in the first build.
- **HUSS, SHOW OFF and the energy bar are always on screen;** everything else arrives in its final place when it first has a use, and nothing already on screen moves.
- **The opening keeps the player in the picture** (a wide view from behind him easing into the play camera) rather than starting at the party's gate. **Why:** he can HUSS from the first frame and has to see himself do it.
- **Each builder tests in a Studio window of its own with its own dev link port,** as the UI polish session did, so the playtest left running for Andrew is never stopped.

---

## 2026-11-30: The first-time tutorial gets a design phase before anything is built

**By:** Andrew (the brief, passed on by the session leading the current pass); the proposals are Claude's. **Status:** the design is proposed and waits for his decisions; nothing is built. It takes up the tutorial overhaul named at the end of the entry below.

- **The brief.** *"Fable-led, research-backed tutorial overhaul. Approximately 30 seconds, intuitive and skippable. High-quality first HUSS → SHOW OFF → reward experience. Assumptions-first design approval and carefully justified UX decisions."*
- **Why a design phase.** For consequential creative and UX decisions he wants the assumptions and the options before anything is built, with references and reasons for each choice.
- **What was done:** the tutorial as it is was timed and captured on a new profile ([[Playtest Log]]); sources on first-session design were read and kept only where they could be cited; the assumptions about the player were written down; a design was proposed ([[First-Time Tutorial]]).

**Claude's proposals** (his to decide; none is in force): teach by doing with the HUD arriving one piece at a time, rather than blocked steps; no card on the first payout, which would change his rule of 2026-11-24 below ("routine moments never take the screen; fewer, rarer milestones") that the first show-off has one; the shared camera re-timed for a player's first show-off; the opening lines over the live world instead of a black card; a one-press skip with a HOW TO PLAY card in SETTINGS; the rest of the HUD arriving in steps; new words, with a closing line other than LOCKED IN.; and a test with people who have never seen the game before the build is approved. **Why:** in [[First-Time Tutorial]], each with its source.

---

## 2026-11-30: Ship the animations: implementation first, three moves in parallel, less documentation

**By:** Andrew, about three hours into the production phase; the lead's own choices are marked Claude below. **Status:** in force. It replaces "one move at a time" in the entry below; everything else there stands.

- **Why.** *"This animation overhaul is taking considerably longer than expected."* *"I want excellent animations and effects, but we need to become significantly more efficient. This is not a request to lower the quality bar. It's a request to eliminate unnecessary work, especially repetitive rendering, excessive documentation, and overly elaborate review artifacts."* *"The deliverable is a fantastic in-game animation, not a fantastic documentation website."*
- **The process for the remaining moves:** choreography (critical poses, timing, ball, the main action, from the approved directions), then the animation working in Studio with its camera, then the signature effect and impact built in the engine, then a full-speed recording and its three to five worst defects fixed, then sound and regression. *"Retain frame-by-frame references for genuinely difficult timing or transformation problems, but don't make dozens of polished Blender renders a prerequisite for every revision."*
- **Parallel.** *"Start productive work on all three immediately. Do not wait for Tornado to be completely finished before beginning the others."* One workstream per move with explicit file ownership, isolated worktrees or branches, one owner for shared code, Studio's single test session scheduled so that it does not serialise the rest. *"Don't sacrifice quality or introduce shared-code conflicts merely to claim parallelism."*
- **Galaxy Dribble:** *"Prototype the ball freeze and character movement directly in Roblox as early as possible."* **ASCENSION:** prove ball scaling, player-to-ball positioning, contact and weight, distinct landing poses and venue and camera compatibility in Roblox before polishing anything.
- **The standards stay** (his list): convincing movement and transitions, anticipation and follow-through, readable ball interaction, distinctive choreography, a unique effect, well-timed audio, excellent framing, no sign obstruction, no long stretch where the avatar is tiny or hidden, a proper return to play, no reward or progression regressions, checked in real Roblox playback at full speed.
- **Review per move:** one full-speed Roblox video at the party, one at OVERTIME, a low-effects view if the choreography needs inspection, and a short summary. No review page per iteration.
- **Afterwards, not during this pass:** UI polish (SHOP and REWARDS buttons, CLAIM! wording, a configurable launch sale, desktop HUSS Power placement, the close button's X, Auto HUSS feedback, an effects and popups toggle, the SHOW OFF pad's orientation and orange edge), progression (the lung-capacity trap at the 20% SHOW OFF threshold, the pacing of BALLS and MOVES), and the first-time tutorial overhaul, which *"we cannot keep pushing back indefinitely"* ([[Development Priorities]]).

**Claude's calls in carrying it out** (his to change):
- **One Git worktree and branch per move, merged into `showoff-advanced` by the lead; Studio shared through a lock file.** **Why:** there is one Studio and one dev link on the development PC; coding and choreography do not need it.
- **Cut:** the re-render of the Tornado's reference videos and frames, its effects storyboard, the review page (built once from the second export, not published), further Blender critique rounds.
- **Galaxy Dribble's freeze is re-choreographed for readability** (he allowed it: *"improve it rather than forcing the initial concept"*): three stars instead of four; the stop is shown by the hand that misses the ball; he hangs from the frozen ball and swings his whole body round it like a gymnast on a bar into a two-armed handstand, instead of the poke, the swing-up and the one-arm freeze, which the concept round had found hard to read. **Why:** a straight body turning about a fixed point reads at any angle on a blocky figure; a balance on one arm reads from one.
- **ASCENSION's rise scales with the character,** which answers the open question in [[Advanced Show-Offs]]. **Why:** keeping its height fixed breaks a ridden ball that lands; and the three bounces get three different landings (a wide squat, a surfer's stance, sitting on it).

---

## 2026-11-30: The three directions are approved; cinematics become skippable; one move at a time, the Tornado first

**By:** Andrew, after reading the directions page; the lead's own choices are marked Claude below. **Status:** in force. Where the work stands is in [[Advanced Show-Offs]]. It answers the four questions put to him with the directions: a direction per move, the tone of ASCENSION, the order, and whether cinematics can be skipped (the lead had assumed not).

- **The directions.** *"I want to proceed with all three recommended directions: Tornado Handles: The Eye. Galaxy Dribble: First Light. ASCENSION: The Mirror Ball. I really like that these have distinct identities instead of being variations of Meteor Dunk."* *"You don't need another round of broad concept exploration. The recommended directions are approved. Proceed with detailed references, motion prototyping, and implementation, while correcting the issues identified above."*
- **Tornado Handles.** *"I particularly like the contrast between building rotational momentum and then suddenly becoming perfectly still in the center of the storm. Make that contrast a defining moment."* The buildup is to feel *"increasingly chaotic, with deliberate basketball control, accelerating movement, and the storm responding to the character's actions"*, then *"a very noticeable moment of stillness before the final devastating pound."* *"The climax should feel powerful because of the contrast, not merely because of added particles."* *"Make sure the overhead camera doesn't make the character's body and ball movements difficult to read. Use dynamic camera angles where necessary."*
- **Galaxy Dribble.** *"Approved conceptually, but I want particular attention paid to readability."* The poke, the swing and the freeze, which the audit called hard to read, are to be solved *"before treating the choreography as finalized."* *"The moment when the basketball freezes in midair should be unmistakable."* *"Experiment with the timing and camera angles until the sequence reads immediately at normal playback speed. Don't rely on glowing particles to explain an otherwise confusing movement. If a quick prototype reveals that the current freeze choreography doesn't work, improve it rather than forcing the initial concept."* *"I want this move to feel surreal and cosmic, but still clearly animated."*
- **ASCENSION.** *"Keep the grand-and-funny tone. I love the idea of the player struggling to lift the basketball, only for it to transform into something enormous and ridiculous. That fits our game's personality."* It is still to be *"the most impressive advanced move. The humor should enhance the spectacle, not undermine it."* The weak landings are to be fixed: *"Don't let the character and mirror ball merge into one unreadable silhouette. Give each important contact and bounce a distinctive body pose, obvious sense of weight, and satisfying impact."* *"The final moment should feel like the entire party has responded to the player's ridiculous display of power."*
- **The order** is the one proposed: the Tornado, the Galaxy, ASCENSION, because the Tornado *"should validate the next parts of our pipeline before we attempt the more unusual Galaxy and ASCENSION mechanics."* *"don't rush through them as one enormous implementation batch. Complete the foundational motion and camera quality for Tornado first, verify it in Roblox, and use those findings to improve the pipeline before proceeding."*
- **Reference-first stays.** *"Don't let the approval of these concepts turn into permission to improvise vaguely during implementation."* Every move needs key poses and meaningful in-between poses, frame and timestamp timing, body and ball trajectories, camera references, aura and effect evolution, impact and audio sync, full-speed reference previews, and Roblox captures compared against the references. *"Pay special attention to the mechanics the existing game doesn't yet support: whole-body rotation, ball resizing, and standing on the ball. Prototype those foundational capabilities early, before committing to detailed choreography that depends on them."*
- **The camera stays non-negotiable,** and now includes other players: no recycled Meteor Dunk camera, no return to the shared camera, the sign never in front of the performer, both venues, every size to the cap, representative screen shapes, no *"extended periods in which the character becomes tiny, disappears, or is viewed from an angle that makes the choreography unintelligible."* *"Also consider what nearby players see in multiplayer. These are performances for crowds, not just private cinematics."*
- **Skipping: yes, with safeguards.** *"I want players to be able to skip their own SHOW OFF cinematics. This is a repeatable core gameplay action, and forcing players to watch the same camera sequence every time could become frustrating. Implement a tasteful, unobtrusive way to exit the cinematic and return to normal gameplay camera control. Also consider a persistent setting to disable personal SHOW OFF cinematics after players have experienced them."* Skipping affects the player's own cinematic presentation; it does not cancel the performance for other players; *"It must not give faster rewards, alter payouts, shorten cooldowns, or enable progression exploits"*; the world-visible choreography, crowd reactions and effects continue; no broken camera, frozen controls or stranded effects; mouse, touch and gamepad. *"Make the distinction between skipping a camera presentation and skipping the actual gameplay action explicit. Preserve the full cinematic experience for players who want it."*
- **Quality control.** Each move gets its own visual check: full-speed playback, low-effects footage, comparisons against the reference frames. *"If something looks awkward in motion, correct it even if it technically matches the storyboard. Don't let extensive documentation become a substitute for artistic judgment."* Previous versions stay available for rollback until the upgrades are reviewed. `showoff-advanced`; `main` untouched until he approves the merge.
- **Who does what.** *"Use Fable for creative direction and visual critique, with Opus handling routine Blender and Roblox implementation."*

**Claude's calls in carrying it out** (his to change):
- **The Tornado as directed for production differs from the concept frames he saw** in seven ways, each for a reason given in [[Advanced Show-Offs]]: one lap of the ball per level instead of up to two; the eye held dead still for fifteen frames and seen from the opening camera's own position instead of from 68 degrees above; the impact two frames later; the wind check with the left hand and a bent elbow (a straight arm at the sky is the Meteor Dunk's opening); the pound as a sumo squat with the ball rebounding free; one closed clockwise orbit that stops when he stops; and the mirrored ending that follows from the left hand. **Why:** his notes on stillness, on readable ball handling and on the overhead camera, and his instruction to correct what does not work rather than match a storyboard.
- **He keeps his back to the crowd for the strokes and the forecast,** as in the frames he approved, although other players stand on that side. **Why:** the hero picture of the strokes has his face and his crowd in one frame, which no other move has; the back view is checked from a spectator's position before the move is called done.
- **Skip: one press of a dedicated control, armed after a short delay, client only.** A small SKIP pill at the bottom centre of the letterbox, a key on the keyboard and a button on the pad; nothing is sent to the server, the payout arrives when it always did, and the freed camera follows the body. **Why:** a click anywhere is the HUSS input, and the pointer or thumb rests on SHOW OFF when a cinematic starts.
- **The setting, and a first time for each move.** SHOW-OFF CINEMATICS, on by default, saved with the player's other settings. With it off, a move's cinematic still plays the first time the player performs that move (the server counts each move's performances). **Why:** his words *"after players have experienced them"*; a player who turned cinematics off would otherwise never see the camera of a move they have just unlocked.

---

## 2026-11-30: The Meteor Dunk is approved as the production move; the other three are to be upgraded, each in its own way

**By:** Andrew, after playing the pilot himself; the lead's own choices are marked Claude below. **Status:** in force. The Meteor Dunk is the default on `showoff-advanced` with a rollback; the stopgap is built; the three moves' directions are proposed and wait for his choice ([[Advanced Show-Offs]]). It answers the two questions that were open with him: whether the pilot convinces him, and whether to make the two-line change that clears the gate for the moves still on the shared camera.

- **The approval.** *"I've personally tested the new Meteor Dunk in Roblox by enabling the F8 pilot. It's a huge improvement over the original, and I'm approving it as the new production version."* It is to play without F8 or a developer command, through ordinary gameplay, with its venue-aware cameras, the ring of fire, the improved landing, and its choreography, ball, effects and audio sync intact. The previous version is kept as a rollback *"if inexpensive, but don't leave it as the player-facing default."* *"My personal playtest is the creative approval for this replacement. You do not need to ask again whether to promote it. Perform a focused regression check after switching defaults."*
- **The other three are upgraded, not patched.** *"Do not interpret this as permission to apply the same generic camera fix to all three and call the task complete."* *"The moves should not all become variations of Meteor Dunk."* Each needs its own choreography and signature poses, anticipation and momentum, expressive movement, its own camera path, better ball handling, stronger effects and auras, a satisfying impact and recovery, synced audio, and *"a clear escalation in spectacle as players unlock higher-tier moves"*. His starting points (rotational momentum, a cosmic transformation, transcendence or overwhelming power) are *"not prescribed choreography."*
- **No sign obstruction in any advanced move,** checked against the real party and OVERTIME geometry, across rebirth growth (*"including the 1.6x cap"*), at phone, desktop and other aspect ratios, every camera transition validated. *"Each move should have a camera designed specifically for its choreography. Don't return to one shared camera path for all advanced moves."*
- **The stopgap is allowed.** *"If the full overhauls will take time, you may first apply the previously validated, minimal camera correction to the remaining legacy moves as a temporary safety fix. But treat that as a stopgap, not the deliverable."*
- **Reference-first stays,** with the full package per move (concept and rationale, references with takeaways, beat sheet, rendered key poses, interpolation and timing, camera storyboard with framing measurements, ball trajectories, effects frame by frame, audio and impact sync, a full-speed animatic, Roblox captures at matching timestamps). Gemini optional: *"don't block production on its availability."* *"Avoid vague instructions like 'make it more powerful' or 'add an epic cosmic effect.'"*
- **The motion first.** *"The best animation should remain visually compelling with the effects temporarily disabled."* *"The new Meteor Dunk is our baseline, not our ceiling... don't force every move to have an enormous explosion or vertical flight."*
- **How to decide.** Review the existing move at both venues, name its problems, research references, *"Develop at least two meaningfully different creative directions where appropriate"*, compare, recommend, explain. He is asked when a decision changes a move's identity or needs his taste, and shown the references and creative decisions before a major replacement; routine technical questions are settled without him. *"Don't repeatedly request approval for minor technical choices."*
- **Testing and safeguards.** The lab for iteration, no long progression playtests; per move full-speed recordings, low and full effects, both venues, normal and late-game sizes, before and after, camera checks, reference-to-Roblox frames. *"Maintain the ability to compare the old and new versions until each replacement is approved. Preserve existing gameplay rewards, unlocks, and progression balance unless a change is explicitly approved. Do not make unnecessary uploads to the Roblox account or use the previously problematic automatic animation generator."*
- **Git.** Continue on `showoff-advanced`; the Meteor Dunk the default there with a rollback; the other moves implemented and tested independently; `main` untouched until his next merge approval; coherent, tested commits. *"Maintain the reference boards and vault notes as the authoritative documentation. Do not let outdated storyboards or specifications contradict the current implementation."*
- **His standard:** *"No more disappearing characters, obstructed cameras, generic floating poses, or interchangeable particle explosions."*

**Claude's calls in carrying it out** (his to change):
- **The rollback is a `DevFlags` setting honoured in every game** (`meteorDunkLegacy`, off by default), not a Studio-only switch, so production can be rolled back by changing one line; in Studio F8 and the dev link flip it for a session to compare. **Why:** it is cheap and is a real rollback rather than a test toggle.
- **The stopgap's aim:** the second shot of the shared camera aims nearer the stage, at the value an offline sweep found to keep every frame in the picture at every size while clearing the gate. **Why:** the first value tried cleared the gate but dropped the ball or body out of the picture on a few frames for big characters. Its cost is a slightly smaller performer in that shot.
- **For the three directions: the escalation is in how much of the world answers him** (the stage, the sky, space, the whole party), not in height. **Why:** his note that not every move needs vertical flight or an enormous explosion, and so that no two moves share a climax.

---

## 2026-11-30: Meteor Dunk: Andrew's decisions on the proposal; performer visibility is a hard requirement

**By:** Andrew. **Status:** in force. The pilot is being built behind a flag; today's move stays the game's move ([[Advanced Show-Offs]]).

He reviewed the proposal and approved its direction with changes:

- **The sign is a P0.** *"The giant THE PARTY sign currently blocks the character during a huge portion of the SHOW OFF animation. This is completely unacceptable and must be fixed as a top priority."* The cause is to be found in the real venue, not in Blender previews; the new cameras must avoid it; visibility is checked to the avatar's head, torso and ball against the venue's real geometry, at the party and at OVERTIME, at phone and desktop shapes. *"A camera that technically points at the character but shows only the sign is still a failed shot."* The sign is not to be removed or hidden to work round camera placement; if camera movement cannot solve it, the exact conflict and the least disruptive change to the venue are put to him. *"This requirement applies to all advanced SHOW OFF moves."*
- **His acceptance criteria:** zero frames where the sign meaningfully blocks the performance; body and ball readable through the important choreography; no extended shots of venue geometry while the player performs out of the picture; cuts must not introduce occlusion; it works in the real party venue, not only the lab; the same at OVERTIME (roof, DJ booth, structure, signage); verified at mobile and desktop aspect ratios; an obstruction found in a test is fixed and the test repeated.
- **Height:** the 53-stud flight through OVERTIME's roof is approved, *"with much better camerawork"*. *"The camera may travel with the character. It does not need to remain near the stage."*
- **Approved as proposed:** the ring of fire at the party with OVERTIME's ring flaring (the passage through it gets an accent in animation, camera, effect and sound, and the ring must not hide him); the head-first dive with the ball on its line into a three-point landing (*"Pay particular attention to the intermediate poses so that the landing feels physically coherent rather than abruptly snapping into place"*); the three HUSS beats, pound, blow, point (*"I like the humor of the second beat"*; each readable at full speed with its own silhouette); the real moon; venue-aware camera and lighting; the 5.2 s length with the impact at 3.0 s.
- **Rejected: the small impact.** *"Meteor Dunk should have an enormous, satisfying impact."* A concentrated flash, a large shockwave, directional fire, crater and ground response, debris, strong sound, a controlled but forceful camera punch, compression and follow-through; the character visible through it. *"Massive impact does not mean obscuring the entire screen. Design the impact's shape, direction, timing, and layering so its visual energy expands away from the performer rather than covering them."*
- **Rejected: the two moments where he was small or absent.** *"Use cinematography to communicate scale, not disappearance."* During the fall the camera follows him or cuts to another clearly readable shot. *"Don't use camera cuts to conceal weak animation transitions."* The small-character problem is not to be solved by a position that puts the sign between lens and performer.
- **The flag:** the new move is built behind a feature flag that is off by default; the original stays the production move until he approves.
- **Required before he is asked for final approval:** a camera-visibility pass that documents each shot (time range, camera position and orientation, field of view, avatar size in the frame, visibility of character and ball, nearby geometry, possible occluders, whether it suits both venues or needs venue-specific changes); a camera-only or low-effects reference recording for each venue; the new sequence captured in the real party venue with the sign present; full-speed playback and frame-by-frame inspection, including the difficult transitions; and *"actual Roblox footage"*.
- **Order of work:** the sign and reliable visibility; a camera that never leaves him unnecessarily small; the athletic launch, airborne poses, dive, landing and final beats; the ring of fire; the heavy, readable impact; all shots validated in both real venues; the flagged pilot compared with the references.
- **His principle:** *"The player should be watching their own character do something extraordinary. Not watching a giant sign. Not watching an empty sky. Not watching a distant speck. The camera exists to showcase the choreography."*

---

## 2026-11-29: Advanced show-offs: Andrew's answers to phase one; the Meteor Dunk is the pilot

**By:** Andrew. **Status:** in force. The Meteor Dunk's proposal and references are with him for review ([[Advanced Show-Offs]]).

He read phase one and decided:

- **Pipeline:** reference-first and hybrid. Blender is the primary source for animation and camera references, Roblox Studio for the final implementation and for validating effects, Claude Design the review and storyboard surface. Gemini stays optional: *"I don't want the project blocked by Gemini access."*
- **Pilot:** the Meteor Dunk. *"Don't simply add more particles or change the camera distance. Rebuild the underlying performance around strong key poses, anticipation, acceleration, weight, impact, follow-through, and recovery."*
- **Height:** he is comfortable reducing the flight, but not to a guessed number: *"Inspect the actual ceiling clearance at OVERTIME and design around the real geometry."* One choreography for every venue; venue-aware camera adjustments and effect placement are acceptable where they prevent occlusion or improve the picture.
- **Length:** the existing lengths are the starting constraint. A change needs a stated problem and the smallest justified adjustment, and his approval.
- **The reference must be reproducible:** the gap found in phase one between Blender's frames and the game's is to be resolved before Blender is relied on, and nothing is called frame-accurate until transforms and framing are validated.
- **A reference package before the move is built:** poses at their timestamps, the whole timeline, camera frames showing how large the avatar is, the ball's path, the effect's build-up, peak, expansion and decay, sound and impact on one clock, interpolation and timing, and the return to play, each consequential choice with its reason.
- **Production:** the isolated lab, no long progression runs, Opus for routine building, full-speed recordings and not only frames, Roblox compared with the reference at the same timestamps. His order of priorities: visibility and framing; choreography; weight, anticipation, momentum and follow-through; the ball; the effect; sound; the return to play. The other three moves wait until the pilot convinces.
- **Safeguards:** Studio's animation generator is not called again without asking; no unintended uploads or irreversible changes in experiments; Studio may be brought to the front for a capture when that does not needlessly interrupt him; he handles sign-ins and Blender's live link; `main` is not touched.
- **Next:** the Meteor Dunk's creative proposal and production references, then stop for his review before the move is replaced.

---

## 2026-11-29: Advanced show-offs (moves 5 to 8): reference-driven, assumptions first

**By:** Andrew. **Status:** phase one done and waiting for his answers; nothing rebuilt.

Andrew opened the overhaul of moves 5 to 8 with a process rule above any creative one: *"we will not implement animations from vague creative descriptions. Everything consequential should have a concrete visual and temporal reference."* Before any move is built it gets a production package: a pose sheet, a timeline with timing and easing, a camera storyboard, an aura and effects storyboard, and an audio timing sheet, each with stable file names and timestamps; then it is built in the lab and checked by capturing Roblox footage, taking frames at the reference's timestamps and comparing them side by side. He asked for the candidate tools (Claude Design, Gemini, Blender, Studio) to be tested for what they actually produce, a controlled comparison on one pilot move, and a first phase that stops at assumptions, findings, proposed workflows and questions. Fable directs and reviews; Opus builds. Moves 1 to 4, gameplay numbers and unrelated audio stay as they are. A dedicated branch (`showoff-advanced`), no merge without him. **Why:** *"AI animation work often fails when high-level instructions leave too much to interpretation."* The rules and what was found are in [[Advanced Show-Offs]].

---

## 2026-11-29: `ui-overhaul-2` merged into `main`, with everything built under it

**By:** Andrew (*"Merge to main"*, after playing B Rail V2). **Status:** done: `main` fast-forwarded to the branch's tip, no force push, no history rewritten.

`ui-overhaul-2` was the top of a stack: each pass since 2026-11-23 was branched from the one before it, and none had been merged. So the merge puts all of it on `main` at once: the knowledge base (this vault), the Blender animation pipeline and the Windmill Dunk, the performed HUSS and moves 1 to 3, the UI overhaul and its layout, hybrid, polish and proportions passes, the sound and feel overhaul with the recorded HUSS voice and the crowd, the venue music and soundscapes, UI Overhaul 2.0 with its polish and mobile passes, and B Rail V2. The branches `visual-overhaul`, `ui-overhaul`, `ui-layout`, `ui-hybrid`, `ui-polish`, `ui-proportions`, `vfx-sfx` and `venue-audio` are all inside it.

**What the merge does not settle.** It puts the work on `main`; it is not a review of each piece. What Andrew has not yet reviewed or heard, and what was never tested on a real device, stays listed in [[Verification Status]]; the release blockers stay in [[Known Issues]] (the recorded HUSS voice's licence among them). Nothing was published.

**To undo:** one new commit on `main` that restores the tree of `2d014eb` (the commit `main` was at), never a force push.

---

## 2026-11-29: Phones get B Rail V2: the title across the top, HUSS Power above UPGRADES

**By:** Andrew (the choice and the brief); Claude (the geometry and the choices listed at the end). **Status:** built on `ui-overhaul-2`, the default on phones, not merged. Replaces A Crest (the entry of 2026-11-25, below) as the default.

Andrew, after reviewing the four phone layouts: *"I actually prefer B Rail over A Crest, with one important modification."* The HUSS Power counter apart from the title: the title's horizontal bar across the top, HUSS Power with its bolt on the right directly above UPGRADES, the long, thick energy bar kept, HUSS and SHOW OFF large; a show-off's payout flying to the counter's new place, from the rendered counter, not a fixed point; no change to Power, thresholds, rewards, choreography, audio or mechanics; desktop, tablet, console and the classic look as they were; every earlier design kept in the lab. **Why:** *"I think separating currency from title progression will give the mobile HUD much better visual balance."*

**Claude's choices, which Andrew may change:**
- **The boosts beside the counter**, in its row: on the 844 by 390 phone the right edge had 3 pixels to spare under the goal card and five boosts before anything was added, so the counter and the boosts could not both stand there. Beside the goal card in the top band they do not fit either (their timers make each about 52 pixels wide). Beside the counter they read with what they multiply.
- **The top band's pieces 8 pixels higher** (level with Roblox's own buttons), and the right edge's gaps 12: the room the counter needed on a phone with a home bar, without shrinking UPGRADES, BALLS or MOVES.
- **The counter 46 tall with a 32 number** (about 21 points on a phone), the bolt breaking out of its left end, HUSS POWER on its gold tab.
- **The title bar** as wide as the band's room up to the goal card, at most 400, its words a size up from B Rail's.
- **The payout** shows clear of the counter and goes out and down, then up into it from under its open side; the receipt shows under the counter's row over the HUD, so nothing moves (in the row, the first build pushed the boosts across the screen).

---

## 2026-11-25: Phones get a HUD of their own: A Crest, chosen from three designs

**By:** Andrew (the direction, and the choice delegated: *"choose the design you believe is strongest and implement it without waiting for my approval"*); Claude (the three designs, the scores and the choice). **Status:** built on `ui-overhaul-2`, not merged; the alternatives kept for his review.

Andrew, after reviewing the phone HUD: *"Mobile deserves an intentionally designed layout, not a uniformly scaled-down desktop layout."* The power and title module was too wide (40 to 49% of a phone's width), the numbers crowded the middle, the energy bar could reach further left; less clutter, not smaller text; keep the module clickable and TITLES, keep the energy bar's thickness, tab, see-through charging and full state, keep HUSS and SHOW OFF large; desktop stays as it is. He asked for at least three genuinely different designs compared in the same scene, the strongest built, and every alternative kept.

**Claude's choice, which Andrew may change:** A Crest (the module at the top centre as the counter over a narrower title plate, the per cent in its bar; the energy bar from the left thumb's reach to SHOW OFF), over B Rail (one row in Roblox's top bar band) and C Profile (a card in the top-left corner, the menus in the band). Scored against his nine criteria, Crest led on readability, balance, interaction, responsiveness and robustness; Rail and Profile clear more of the screen but span half the width with smaller words (Rail) or move the menus and crowd the band on small phones (Profile), and both depend on the width of Roblox's own buttons. Combined from Profile: the energy numbers leave the bar's middle for its right end (the HUSS ENERGY tab stays). Refined after the captures: the plate 340 wide (was 310) so long next titles keep their size; the bar 54 thick (was 50); the training tray on two lines over the long bar, its words a size up (one line cut its instruction short); FULL! in the middle of the bar when full (beside HUSS's own FULL! it was a pair at one end). The original phone layout, Rail and Profile stay in the UI lab (`mobile <name>`). See [[UI Layout]] and [[UI Overhaul 2]].

---

## 2026-11-25: UI 2.0's polish pass: exaggerate what matters, titles, the energy bar, HUSS when full, badges and REWARDS

**By:** Andrew (the direction and every requirement below); Claude (how, and the choices listed at the end). **Status:** built on `ui-overhaul-2`, not merged.

Andrew, after playing the Glaze HUD: important things were tiny and understated, and *"Visual exaggeration should be a deliberate part of our design language"*. He asked for: the power and title module much larger, clickable, with the next title named and progress toward it, opening a title progression screen that reveals only the next title; a thicker energy bar whose HUSS ENERGY label reads instantly, translucent while charging and solid when full, keeping its swell when full; HUSS with working tap rings while charging and an enlarged, shinier, restless ready state when full that does not confuse which button spends the energy; a readability pass over the HUD's labels; much larger notification badges with a pop, an idle pulse only for what is genuinely actionable; REWARDS reordered GIFTS, DRILLS, DAILY (*"a UX hypothesis, not a proven retention improvement"*) with claim badges on each tab from the real claim state; LOCK IN's copy separating the training meter from the zones that stay and Lock-In Focus from the meter, readable on phones, and the classic panel made as safe as the Foil one. No gameplay numbers, prices, thresholds or rules change. **Why:** *"Players should not have to squint to understand our game."*

**Claude's choices, which Andrew may change:**
- The module is two stacked plates in one button (the counter, then a title plate with the per cent beside the title and the next title written in the bar after NEXT), with a gold knob and an arrow as the affordance; it shows a per cent, not amounts, so the all-time figure is not read against the spendable counter above it. TITLES explains the amounts.
- TITLES is a Foil window (the collectibles' indigo, as LOCK IN's ladder) with a scrolling path of eleven cards, not all eleven at once, so names stay large.
- The interface calls ranks **titles**; in the Glaze look the major rank-up banner says NEW TITLE! (the classic look keeps RANK UP!), and LOCK IN's KEEPS says TITLE.
- Charging translucency is on the bar's body (30%) and a little on the fill (14%); the outline is drawn again over it so it stays crisp.
- HUSS when full grows 10% (7% on touch), takes a saturated gold with a white inner line, a glow and rays, and rattles every 2.2 s; each rattle makes SHOW OFF pop, so the restless button points at what spends the energy.
- Bubble tones: claims (REWARDS, LOCK IN ready, a venue never performed at) ping every few seconds; counts of things to buy (UPGRADES, BALLS, MOVES) stay still. Counts over 9 read 9+; DAILY's tab says ! rather than 1.
- REWARDS opens on the first tab with something to claim, else GIFTS; the nudge on joining still opens DAILY.
- LOCK IN's lists: HUSS POWER, HUSS ENERGY, BALLS & MOVES, LOCK-IN FOCUS, OTHER UPGRADES, TRAINING METER; TITLE, VENUES, ZONES UNLOCKED, STATS, GAME PASSES, BOOSTS. On phones the line under the headline and the captions under the pedestals are dropped to make the chips 21.
- A title colour that is nearly white (ASCENDED) gets a silver card.

## 2026-11-25: LOCK IN says what it resets, and its confirmation answers every press

**By:** Andrew (what is said, and keeping the two presses and the double-tap protection); Claude (how). **Status:** built on `ui-overhaul-2`, Glaze look only.

Andrew: *"explicitly explain that LOCK IN resets HUSS Energy and Lock-In Focus"*, verified against the real rebirth logic, presented within the existing Foil window, keeping *"the deliberate two-step confirmation and double-click protection"*, and making the confirmation *"clear and responsive rather than simply imposing a delay"*. Built: RESETS lists HUSS POWER, HUSS ENERGY, BASKETBALLS, UPGRADES, LOCK-IN FOCUS and MOVES; KEEPS lists RANK, VENUES, TRAINING ZONES, STATS, GAME PASSES and BOOSTS, three chips to a row; the window grew to hold the second row. The first press says TAP AGAIN!, lights RESETS and turns the run's bar red with *TAP AGAIN TO LOCK IN: YOUR RUN STARTS OVER*; the button's bar fills in gold through the arming moment, the button flashes, and the bar runs down; the second press says LOCKING IN! until the server answers. **Why:** the old chips left two of the resets out, and a press ignored with nothing on screen reads as a broken button. **Claude's choices, which Andrew may change:** Lock-In Focus has its own chip beside UPGRADES (it is one of them, but its name sounds as if it would stay); GAME PASSES and BOOSTS were added to KEEPS (players fear for what they paid for, and the panels balance at six); the training meter's reset is not listed (it refills in a few HUSSes); on a 19.5:9 phone the window is drawn about 5% smaller than before. The classic panel is unchanged ([[Known Issues]]).

## 2026-11-25: the UI overhaul's images are uploaded through Studio

**By:** Andrew (*"Upload via Studio"*), the uploads by Claude. **Status:** done.

The seven images the overhaul needs, the six art atlases (`art_balls_a`, `art_balls_b`, `art_balls_c`, `art_moves_a`, `art_moves_b`, `art_forms`) and `atlas_glaze`, were uploaded through Studio rather than by hand. **Why:** his choice when asked. **Consequence:** their ids are in `assets/ui/build/uploads.json`; a changed atlas needs a new upload and a new id.

## 2026-11-25: the art preview only stands in for what is not uploaded

**By:** Claude. **Status:** in force on `ui-overhaul-2`.

The Studio-only preview used to override every picture it carried, uploaded or not, so a playtest showed the preview instead of the uploaded atlases. It now skips anything with an id and does not load at all when everything is uploaded; `art preview force` shows the data anyway, for art changed since its upload. **Why:** a playtest should show what players will see, and the preview cost about 10 MB of Lua heap.

## 2026-11-25: banners and open windows (Glaze)

**By:** the lead (creative director), 2026-11-25. **Status:** built on `ui-overhaul-2`; replaces the Stage 3B choice to draw banners above windows.

Under the Glaze look: a banner or card that only repeats what the open window is already showing is dropped (a ball bought in Basketballs, a move in Moves, a code redeemed in Settings, a claim in Rewards: the window is the celebration); any other banner waits and plays when the window closes, through the announcement queue, and if more than three wait only the newest three play; toasts, one light line, still show above the window. LOCK IN closes its window on success, so its banner plays at once. **Why:** a big banner over a busy window covered it (`banner-above-window.jpg`).

## 2026-11-25: the finishing round, where the brief left a gap

**By:** Claude (the implementation session). **Status:** built on `ui-overhaul-2`, not committed.

- **Which icons stay classic in Glaze:** the glow and the ray burst (effects, not stickers), `hoop` (its net reads busy with the edge, as the tooling engineer warned), and any icon drawn with a tint or a scale size.
- **The drag guard asks the engine** which touches begin on a window (an invisible, inactive catcher over it) instead of comparing positions across the top-bar inset; a drag counts at most 1.5 s after its last movement if its end never comes.
- **The venue and zone rows scroll sideways** rather than wrap, so the window keeps its height.

## 2026-11-25: how UI Overhaul 2.0's Stage 3B (the Glaze everyday windows) was built where the design left a gap

**By:** Claude (the implementation session), within the lead's brief. **Status:** built on `ui-overhaul-2`, not committed; open to review.

- **Banners draw above an open window** in the Glaze look (one of the two answers the brief allowed); the windows also answer in place (the claimed tile, DONE, OPENED, the codes card). Major moments stay loud whatever is open.
- **Upgrades buy in parallel** (`Windows.request` with `parallel`): the action names its upgrade, so fast pressing, x10 and MAX are as quick as the classic panel's; every other window's action keeps the one-at-a-time lock.
- **States the boards do not draw:** today already claimed is today's tile in the claimed form, still raised, the headline CLAIMED TODAY, BACK TOMORROW; a ready gift's card turns the ready colour with an OPEN button where its timer was, and the plate under the gifts reads READY TO OPEN; all gifts opened reads ALL OPENED TODAY, BACK TOMORROW.
- **The venue multiplier is a flat candy read-out** with a shadow: the board draws it with a lip, which would make it look pressable.
- **The ribbon's ends are square** (the engine cannot cut the notches); **the venue banner's floor** is a rounded band, not an ellipse; **the rays** are the kit's ray image, faint.
- **GUIDE ME calls no server action**, so it does not go through the request helper; it guides and closes as today.
- **A shop item on sale** shows `R$` and its price as text (there is no Robux icon in the kit); the real-id branch was checked with stand-in ids that log the press instead of opening a prompt (`glaze shop test on`).
- **The compact daily tiles** are a little wider so the boost chip fits at the compact type size.
- **A window with nothing to press** (the shop while nothing is on sale) gives the gamepad's selection to its scrolling body.
- **The hover and the pop** now share one resting size (`Kit.pop` settles back to the hover's size), so neither undoes the other; classic is unchanged.

## 2026-11-25: LOCK IN's arming moment (Glaze)

**By:** the lead (creative director), 2026-11-25. **Status:** built on `ui-overhaul-2`.

After the first press the Glaze LOCK IN button arms for a moment (`Motion.lockInArming`) before the second press counts, with mouse, touch and gamepad alike, and the confirmation's bar starts after it. **Why:** an accidental double tap must not reset a whole run. Reversible by setting the time to zero. The classic panel keeps its behaviour ([[Known Issues]]).

## 2026-11-25: how Stage 3A (Foil Moves and LOCK IN) and the collection's polish were built where the design left a gap

**By:** Claude (the implementation session), within the lead's briefs. **Status:** built on `ui-overhaul-2`, not committed; open to review.

- **One request at a time across every Foil window** (`FoilScreen.request`): the server's buy actions take no index, so a stale screen must not send one; the lock is held until the client's state shows the result (or five seconds, then the screen draws whatever is true).
- **LOCK IN's confirmation window is the classic panel's own** (four seconds), now one setting both looks read (`Panels.LOCKIN_CONFIRM`); opening the window always starts at the first step; a gamepad's A acts on its press only, so holding it cannot confirm.
- **The programme browses in order** (left and right, up and down all step through 1 to 8); the board draws it as two columns of four, columns first.
- **LOCK IN has no browsing**; the D-pad does nothing there.
- **The multiplier's glow** on LOCK IN is a soft gold glow behind the number, not a blurred outline; its chevrons are the arrow icon three times.
- **The window's light:** four bands of the edge colour along the sides, rather than an image (no new art).
- **The halo** is ten outlines three pixels apart, each fainter, reaching about 31 design pixels.
- **The compact type rule** applied by raising labels to 15 where the phone board had them smaller.

## 2026-11-25: how UI Overhaul 2.0's Stage 2 (the Foil collection) was built where the design left a gap

**By:** Claude (the implementation session), within the lead's brief. **Status:** built on `ui-overhaul-2`, not committed; each open to the lead's and Andrew's review.

- **The fit measures what stands out of the window.** `tokens.json` says a window is scaled down when it is larger than the canvas less a margin; the collection counts its title tab and icon above, the close button on the corner and the lip below, so that none of them leaves the canvas. On the phone that scales it to 0.95 where the board draws it at full size. The window sits where the boards put it (lowered from the canvas's middle by the board's offset), kept inside the margins.
- **Where the engine cannot draw the boards' light, the closest honest version:** the window's radial light is the atlas's soft glow, twice, over the edge colour; the spotlight is that glow's lower half from just under the top (an ellipse, not the board's trapezoid); the crossed hairlines are the stripes tile twice, a quarter turn apart (its stripes are wider than the board's 2-pixel lines, so it is fainter); the gold ring's blurred glow is seven faint outlines of growing width (`Foil.halo`); the floor light is the soft glow, flattened; a locked picture is tinted toward slate (no image can be desaturated). The picture's drop shadow is a dark copy of it, not blurred.
- **A refused purchase speaks on the comparison line.** The server's own words (the existing message) replace the line for 2.5 seconds and the button shakes its head, because a toast is drawn under the window. Nothing else changes.
- **The grey button is still a button.** Pressing it asks the server, which says what is missing (the brief's "a failed purchase shows the game's existing message").
- **Only what you can buy moves by itself**, read strictly: the meter's next slot breathes only while it is affordable (the token's meter line says it always breathes).
- **COMPLETE fits by stepping the meter left** on the wide layout (and in smaller type); the confetti plays when a purchase completes the set (and on the lab's `celebrate`), not on every opening.
- **The compact grid's rows are 13 apart, not 22,** so the second row's lip stays inside the window (the phone board's runs 9 past it). The phone grid hides the wallet (the board shows it behind the cards).
- **Real numbers through the game's formatters:** `Format.mult` writes x1K and x2.5K where the board drew x1000 and x2500, and LuckiestGuy draws its x as a capital. The board's 10-point labels (COLLECTION, the button's "more to go" line) are 11, the type rules' minimum.
- **Escape stays Roblox's.** In a playtest Escape opens Roblox's menu and arrives already handled; no panel ever closed on it, so the collection does not either. Closing is the button, the backdrop, B, or the BALLS button again.
- **Gamepad: own focus, not GuiService selection.** D-pad, bumpers and the left stick browse (in the grid the D-pad also moves up and down), A buys or picks, Y switches view, B closes; the white ring marks the card A acts on. Bound through ContextActionService only while the window is open (they sink the default jump on A and the camera on the arrow keys); the HUD's Y (SHOW OFF) is ignored while the window has the gamepad.
- **The art preview at the atlases' own resolution.** The twelve balls at 511 pixels decode in one to two and a half seconds in the background, so nothing was reduced.

## 2026-11-25: Stage 1 of UI Overhaul 2.0 approved, with five corrections

**By:** Claude (the lead designer session), reviewing the implementation's captures and the running build. **Status:** built on `ui-overhaul-2`, not committed.

- **The TV's progression tiles are shorter** (176 by 60, icon 44, label 21, gap 8; `tokens.json` `hud.console` records it). With the 66 tile, four boosts fell back under the goal card and their timers ran under UPGRADES; on a TV a 60 tile is about as large on screen as the desktop's 78. HUSS and SHOW OFF unchanged.
- **The bubble stays on the top-right corner on every class.** The TV's top-left bubble (an implementation call the same day) covered the tile's icon; it is withdrawn. The boost fit counts the bubble and the timers always, so nothing jumps when one appears.
- **The codes card answers where the code is typed** (as on `boards/settings.jpg`): the banner is drawn under an open window, so a code redeemed in a window looked like nothing happened. No new server data; the banner stays.
- **One window per entry in the Glaze look:** REWARDS (DAILY, DRILLS, GIFTS), SHOP (the store alone), SETTINGS (the settings with the codes card). Classic unchanged.
- **The settings' lines fit** (REDUCE EFFECTS's was cut off by its switch), and **F6 flips the look** in a Studio playtest so Andrew can compare while playing.

**Why:** the lead's review of the Stage 1 build. Not yet: the hover and pop scale conflict, banners behind windows in general, the training tray, hint and toasts in Glaze.

**Affects:** [[UI Overhaul 2]], [[UI Layout]], [[HUD and Panels]], [[UI Lab]].

## 2026-11-25: how UI Overhaul 2.0's Stage 1 was built where the design left a gap

**By:** Claude (the implementation session, Opus, for the lead). These are implementation calls, not Andrew's or the lead's words; either may change any of them. **Status:** built on `ui-overhaul-2`, not reviewed.

- **HUSS first, the press after.** The HUD calls `HussController.holdBegin` and only then the button's press; the Glaze HUSS button is pressed by the HUD (`ManualPress`, `Kit.press`), not by its own mouse event. Measured: the energy answers on the input's frame.
- **The squash is drawn by the shapes.** The design squashes a pressed button to 1.05 wide and 0.88 tall; a UIScale is uniform, so the lip and the face change size and place (about the button's bottom centre) and the icon and label ride down with the face at their own size.
- **Springs are Back Out** (one fixed overshoot, about 1.7, against the design's 1.9).
- **No window cross-fade with REDUCE EFFECTS:** a whole window fades only as a CanvasGroup, which would clip its title tab and close button; the window appears and the dim fades.
- **REDUCE EFFECTS also stills the Glaze HUD's decoration** (light sweeps, SHOW OFF's breathing, the full tank's pulse), following `tokens.json` (`motion.reduced`); the classic look keeps them.
- **The REWARDS note says** GIFT READY!, DAILY READY! or DRILL DONE!, else GIFT IN m:ss, else DAY n STREAK; nothing during the tutorial (as the menu dot).
- **The codes card has no line under its title:** the field takes the card's lower half.
- **HUSS and SHOW OFF keep the desktop lip on every class;** plates (capsule, pill, goal card) keep their face height and add their lip under it, except the rank pill and badges, which keep their height and give the lip from the face.
- **The training tray, hint, toasts and test-session tag stay classic** (not in Stage 1's list).
- **The outline counts in clearances** under Glaze (energy bar against SHOW OFF): what is drawn, not the rectangles.

**Why:** the closest honest version of what the boards and `tokens.json` ask, within the engine, with the classic look left exactly as it was. Each is listed in [[UI Overhaul 2]] (Stage 1, "Decided while building").

**Affects:** [[UI Overhaul 2]], [[UI Design System]], [[UI Layout]], [[HUD and Panels]].

## 2026-11-25: correction: the body font is Gotham, not Montserrat

**By:** Claude (the lead designer session), a correction to the documentation. **Status:** in force.

[[UI Design System]] and [[UI System]] said the UI overhaul of 2026-11-24 set sentences in Montserrat Bold. `Theme.luau` has used GothamBold and GothamBlack since the first build, and the overhaul did not change it. The notes were wrong, not the code; they now say Gotham, with a dated correction. UI Overhaul 2.0 keeps Gotham.

**Why:** the code is the authority. Found while writing [[UI Overhaul 2]], whose `tokens.json` also names Gotham.

## 2026-11-25: the detailed design of UI Overhaul 2.0, decided by the lead

**By:** Claude (the lead designer session), under Andrew's delegation of 2026-11-25: *"You can make the remaining detailed design decisions autonomously within this approved direction."* These are the lead's calls, not Andrew's words; he may change any of them. **Status:** in force; nothing built.

- **The switch:** one setting, the look (`classic` or `glaze`), flipped live by a [[UI Lab]] command, `look`. `classic` is exactly today's interface. Stage 1 of `assets/ui/reference/ui2/HANDOFF.md`.
- **The other menus' modes:** Moves and LOCK IN in Foil (collectibles, and the biggest progression moment); Upgrades, Shop, Settings with Codes, Rewards and Venues in Glaze. Each has its own layout: Moves a stage plus a programme of all eight; LOCK IN a ladder of forms with now and next.
- **The Shop's coming-soon content:** the game's own passes and boosts as cards with a COMING SOON ribbon, no prices and no buy buttons, under the game's own line that everything is available when the game launches. `Config` holds Robux prices; they are deliberately not shown until the products have ids.
- **A selected tab in a Glaze window** is a white plate with ink text.
- **H1 Split and set B's positions stay:** the revised Glaze HUD Andrew approved is drawn on that layout.

**Why:** each follows the approved direction: Foil for *"Collectibles and meaningful progression"*, Glaze for *"Gameplay and everyday interactions"*; an honest shop; the current UI kept as a fallback that can be compared live.

**Affects:** [[UI Overhaul 2]], [[UI Lab]].

## 2026-11-25: a Glaze icon is asked for per call, not by a global look

**By:** Claude. **Status:** built (`Icons.luau`), used by no screen yet.

`Icons.apply` takes a third argument, `"glaze"`, to show an icon from the Glaze atlas (with its sticker edge), instead of a global setting that would switch every icon at once.

**Why:** a Glaze cell holds room round the drawing for the edge, so a label must be resized when it changes atlas (`Icons.GLAZE_SCALE`). Each call site opts in as its label is resized; a global switch would shrink every icon not yet resized. Until the Glaze atlas is uploaded the call falls back to the classic atlas, so nothing changes for players.

**Affects:** [[UI Design System]], [[UI Overhaul 2]]; `StarterPlayerScripts/Client/UI/Icons.luau`, `tools/ui/icons_module.py`, `tools/ui/glaze_atlas.py`.

## 2026-11-25: UI Overhaul 2.0 is built beside the current UI, one piece at a time

**By:** Andrew. **Status:** in force; nothing built yet.

*"Create `ui-overhaul-2` from the latest validated `venue-audio` branch. Keep `main` untouched. Preserve the current functioning UI as a fallback. Use the existing UI lab to compare the original and new interfaces. ... Do not merge into `main` without my approval."* The lead designer session (Fable) does creative direction, artwork and visual review; implementation is delegated to Opus agents. *"Use targeted Studio checks and rapid iteration rather than lengthy full-game regression runs."*

**Why:** the project's standing rules (replace one thing at a time, keep the old path until the new one is verified, `main` is the validated branch), applied to a redesign that touches every screen.

**Affects:** [[UI Overhaul 2]], [[UI Lab]].

## 2026-11-25: references are drawn on the game's design canvas

**By:** Claude (the lead designer session). **Status:** in force.

Every UI Overhaul 2.0 reference is drawn at the 1280 by 720 canvas `Layout.luau` uses.

**Why:** the first round of mockups was drawn on a board shorter than that canvas, which made every button about 18% too large for its screen.

**Affects:** [[UI Overhaul 2]], `assets/ui/reference/ui2/README.md`.

## 2026-11-25: the rest of UI Overhaul 2.0: Shop, Codes, Rewards, each menu its own

**By:** Andrew (final direction). **Status:** in force; nothing built yet.

- The Shop uses the shopping bag icon and takes the former Codes position; Codes moves into Settings; Rewards expands across two columns.
- Each major menu gets its own appropriate interface. Larger desktop menus are acceptable when they improve item presentation.
- *"The Shop uses polished, honest Coming Soon content until real products exist."*
- Custom illustrations are the foundation for Balls and Moves; 3D previews may complement artwork when they improve presentation and perform well.
- *"For Moves, create eight distinct visual identities based on their actual animations."*
- Existing gameplay mechanics, economy, audio, VFX and animations remain unchanged.

**Why:** his brief: the interface should present items like a premium game without changing what the game does.

**Affects:** [[UI Overhaul 2]], [[HUD and Panels]], [[UI Layout]].

## 2026-11-25: two modes: Glaze for play, Foil for collectibles

**By:** Andrew. **Status:** in force.

*"Glaze: Gameplay and everyday interactions"* and *"Foil: Collectibles and meaningful progression"*, *"with shared design tokens and a consistent motion language"*. *"I don't want to make every interface dark and gold."*

**Why:** his philosophy for the game: *"HUSS HUSS HUSS should combine the exaggerated, tactile fun of a great Roblox simulator with the production quality and item presentation of a premium game."*

**Affects:** [[UI Overhaul 2]]; the tokens in `assets/ui/reference/ui2/tokens.json`.

## 2026-11-25: Foil for the Basketballs collection, with original art for every ball

**By:** Andrew (final direction). **Status:** in force; designed, not built.

*"I've decided to use Foil as the default Basketballs interface, rather than Hybrid."* Refinements:

- a dark indigo background with restrained gold: *"Gold should emphasize the selected item, important collection details, and moments of progression. Ordinary basketball cards should retain their own distinctive colors"*;
- an optional collection grid behind *"a small, intuitive collection-grid toggle in the upper-right of the Basketballs menu, near but visually separate from the close button"*; *"Selecting a basketball from the grid should bring the player back to that ball's featured showcase"*;
- playful interactions without *"excessive gold, constant moving highlights, or effects that compete with the actual basketball artwork"*;
- artwork as *"an extremely high priority"*: *"beautiful, original, distinctive illustrations for all 12 basketballs"*; *"Don't just create one basketball drawing and recolor it twelve times"*; *"Don't let placeholder artwork survive into the finished interface"*; *"I'll handle any manual Roblox asset uploads that require my account."*

**Why:** the collection is where the game shows its items; Foil presents them as collectibles. Hybrid was the alternative he set aside.

**Affects:** [[UI Overhaul 2]]; `assets/ui/art/make_art.py`, `tools/ui/art_atlas.py`, `tools/ui/art_module.py`.

## 2026-11-25: the revised Glaze HUD

**By:** Andrew, in two steps. **Status:** in force; designed and prototyped, not built.

Round 2 feedback: *"HUD: I approve Glaze as the design direction, with some important adjustments."* A shopping bag or storefront icon on SHOP (*"The diamond currently reads like premium currency rather than a shop"*); smaller, re-spaced secondary navigation and progression buttons; HUSS and SHOW OFF kept *"large and visually dominant"*; the glossy chunky styling preserved; the composition checked *"in Studio at different resolutions, not just the mockup"*.

Final direction: *"The creative direction is approved: Glaze for the main gameplay HUD, with a refined Foil design for the Basketballs collection."* *"Use the revised Glaze HUD as the foundation."* Approved: the shopping bag icon; smaller secondary navigation with improved spacing; smaller Upgrades, Balls and Moves buttons; large HUSS and SHOW OFF (*"Their prominence is intentional"*); the expanded Rewards button; Codes relocated into Settings; the glossy, chunky, dimensional styling. *"Continue refining visual details and responsiveness, including the console overlap".*

**Why:** his review of the round 1 and round 2 mockups, and of a Studio prototype of the revised sizes at six screen sizes ([[Playtest Log]], 2026-11-25).

**Affects:** [[UI Overhaul 2]], [[UI Layout]], [[HUD and Panels]]. The design keeps H1 Split as the arrangement (`tokens.json`, `hud`).

## 2026-11-25: a candidate clicked in the lab plays at once, wherever you are

**By:** Andrew. Clicking tracks in the VENUE AUDIO lab did not audibly change the music. He asked for a trace from the button to the deck, and for auditioning to be *"immediate and unmistakable"*: a clicked candidate audible *"without requiring me to walk somewhere else, wait for a rotation boundary, or restart the playtest"*, replacing the previous music rather than layering, with each track's asset and permission checked. Any fix limited to the lab should leave the game's music transitions alone.

**By:** Claude: a lab click is a **preview**. Its venue is heard as if you stood on its dance floor, and the other venue is silent. The DJ's moves, a stopped record and the lock-in track are cleared for it. The new track replaces the old in a quarter of a second. END PREVIEW, GO TO, WALK and the A/B row end it.

The game's own transitions keep their design. Four faults found in the trace are fixed in the shared engine:
- the new track loads on the deck not being heard;
- its fade-in starts in the frame it plays;
- a deck at no volume stops;
- a venue out of earshot does not play.

**Why:** the clicks Andrew made were mostly party tracks while he stood in OVERTIME, out of the party's earshot by design. A lab must not depend on where you stand.

## 2026-11-25: the venues get their own music, DJs and soundscapes

**By:** Andrew (the venue music and soundscape brief, and his answers to the questions on it). Each location should be identifiable by audio alone, with spatial transitions (the club's bass muffled from the alley, opening up as you walk in). The party: a casual house party, looser than the club, party-pop, hip-hop, funk or dance welcome. OVERTIME: *"mainstream dance-pop with a strong house/club influence ... catchy, energetic, upbeat club music with strong basslines, infectious rhythms, and memorable grooves"*, not cinematic EDM, a phonk montage or nonstop festival drops; *"prioritize musical quality over BPM or genre labels"*. Vocals: hooks, chops and occasional lyrics are fine, but *"avoid songs with prominent, continuous singing that competes with the HUSS vocals and crowd chant"*. *"Only use music we're permitted to use in the game."* Tempo: *"Do not significantly slow down HUSSING just to match the background track"*; the HUSS, its voice and the chant keep their cadence, dancers, lights and DJ effects may follow the music, and nothing is forced onto one rigid tempo. The OVERTIME DJ reacts visibly (a hand up on a build, reaching for the decks on a cut, reacting to the crowd HUSSing, bringing the beat back), in proportion: triggers now, big animation work in the cinematic pass. A rotation of two or three tracks may come, but *"one strong default per venue is fine until I've approved the alternatives"*; he picks by ear from a shortlist with each track's name, asset id, style and why it was shortlisted. LOCK IN keeps `AURA = ∞` everywhere. If the library lacks good club music, report back rather than make mediocre loops. When a crowd converts, *"the HUSS chant should become the central musical and comedic event."* The current soundscape stays as an A/B fallback; `main` stays untouched.

**By:** Claude:

- **The new audio graph for the music** (`AudioPlayer` and effect nodes) instead of `Sound`s: real filters for the DJ's moves and for walls and doors, stereo in the room, and meters with spectra to check them by measurement. The old Sounds stay as the previous soundscape and as the fallback for a venue whose track does not load.
- **Positions from the server's clock**, so every player in a venue hears the same bar, drop and breakdown, and track events can fall on bar lines.
- **Tempo lock within a few percent** at OVERTIME only: the music moves to the chant (a pitch change too small to matter), never the chant to the music.
- **The breakdown hands the room to the chant**, and the beat comes back on a bar while the celebration settles; four styles by chance, never twice running, so repeated show-offs do not sound the same.
- **The lock-in waits for a whole crowd's chant**: the record stops, the chant has the room alone, and `AURA = ∞` drops in with the lock-in's banner or the show's end.
- **The court without music** in this pass (the ball, the night and the party in the distance), the lonely loop one button away.
- **Shortlists:** Monstercat and APM Music only (rights holders' own uploads), checked for a beat that could be measured; defaults "I Can't" (OVERTIME) and "Pool Party (a)" (the party), both provisional. Left out: tracks whose beat could not be placed, "feat." vocals, covers.
- **Loudness matched by measurement** (an analyzer's RMS, at the level the old tracks played).

**Status:** built on `venue-audio`, measured in Studio, not heard by anyone ([[Venue Audio]], [[Verification Status]]).

**Why:** the brief, and the evidence that the chant must stay on top: measured with `fx mask`, a whole crowd's chant over the new music came out at +10.8 dB at the party and +21.1 dB at OVERTIME, against +7.9 and +15.6 dB over the old music with the same tool. (The new reading includes the cut under the chant, which the old one could not see.)

## 2026-11-25: the chant leads, and the extras are left to chance

**By:** Andrew. He keeps the celebrations, confetti, ovations and the player's HUSS. But *"I still can't hear the crowd collectively chanting 'HUSS HUSS HUSS' as clearly as I'd like."* He asked for:

- the chant as the crowd's signature, audible even in big celebrations, without turning everything else down;
- more distinct crowd voices (pitch, formant, tone, timing, spatial), comparing ensembles of 6, 8, 10 and 12, and choosing by how natural it sounds;
- probability-based expressive layers, with chances, cooldowns and weighted variants, *"Don't randomize essential feedback"*;
- coherent randomness: a cap on layers at once, cooldowns for rare reactions, no repeated samples, no back-to-back maximal celebrations, the three-beat rhythm kept;
- lab comparisons;
- the previous treatment kept as an A/B fallback.

**By:** Claude:

- the measurement (`fx mask`) and the clear mix: the celebration ducking under each chant word, a core of three voices leading;
- eight more rendered voices with paces of their own, and three drawn-out shouts;
- `Moments`, with chances as he suggested as starting points, priorities, a budget of three, and a 25 s gap between big ones;
- the new variants: relay, side surge, off-beat fill, echo (call and response), shouts;
- the A/B rows.

**Status:** built on `vfx-sfx`. The second crowd file (10 and 12 voices, shouts) waits to be uploaded. Nothing has been heard by Andrew.

**Why a duck and not more volume:** at the moment the words landed, the celebration was only 6 dB under them, and at worst over them. A short dip around each vowel lets the words through and leaves the celebration at full between them. Measured, the chant went from +5.9 dB over the celebration to +15.9.

**Why chance only for extras:** his rule, and because a dependable core is what makes the variety read as liveliness rather than inconsistency.

**Why priorities:** the first test showed a chanting crowd's call-outs using up the budget, so the show-off's own extras were dropped.

**Default ensemble 10:** it needs the second file, and falls back to 8 without it. He should choose by ear.

## 2026-11-24: the crowd answers in proportion, and the chant is made to be heard

**By:** Andrew. He kept the recorded HUSS ("it sounds pretty good"). The crowd felt underwhelming: *"I don't really hear the crowd hussing when a big moment happens, and there isn't enough visual or auditory payoff."* He asked for:

- an audience, with layered chants as guests join in, cheering, shouting and clapping mixed with the HUSS, and small confetti bursts;
- reactions that grow as momentum builds;
- a satisfying payoff when the tank fills and after a successful SHOW OFF, but *"Avoid making every ordinary bounce trigger a huge celebration"*;
- *"Investigate why the current crowd HUSS isn't clearly audible during gameplay rather than simply increasing its volume"*;
- the current version kept as a fallback.

**By:** Claude:

- the measurement and the new mix ([[Sound System]], "Why the chant was not heard");
- `CrowdReact`, with four tiers by how much of the crowd a show-off turns, guests calling out as they turn, hype for each venue, an ovation at locked in in front of a turned crowd, a confetti fountain when the tank fills, and confetti cannons;
- the lab's CROWD REACTIONS rows.

**Status:** built on `vfx-sfx`, awaiting his review by ear.

**Why tiers and hype, not more volume:** the problem was the mix and the timing, not the level. The voices waited for the shock to end, the music came back over them, and a small crowd was turned down twice. Contrast is the point: a crowd that has not turned answers nothing, a few guests get applause and a sprinkle, and the whole crowd gets two eruptions and a confetti storm.

**Cost:** more sounds at the big moments: up to ten call-outs in a wave, a cheer or two, the bed. The script time is under 1 ms per second ([[Playtest Log]]). The tank-fill payoff happens every refill; if it tires, the lab can switch its confetti off to compare.

## 2026-11-24: the HUSS's voice is a recorded take, temporarily

**By:** Andrew. **Status:** in force for development; the take must be replaced before release. **Supersedes** the text-to-speech placeholder below.

He chose `huss_second_take.wav`, extracted from the vocals-only track of a video, as the HUSS's voice for now: *"Use this recording as our temporary HUSS voice for now. We'll revisit the final audio asset later."* Keep its cadence, pitch, texture and emphatic third beat (no regeneration, no AI voice conversion, technical cleanup only if needed). Keep the unvoiced fallback and make the sample easy to swap. Import it through Studio's normal workflow, keep the game off local paths, and *"Do not publish the game or distribute this audio beyond the development/testing workflow at this stage."* If Roblox blocks it, report the exact issue rather than falling back to text-to-speech. The crowd uses the same vocal identity, as an ensemble of different-sounding people derived from the take.

**What this means for the standing audio rule** ("Nothing from the meme's original recording", entry of 2026-11-23): the take's source and licence are not established, so it is a development reference only. It is uploaded privately for Studio testing, kept out of Git (`assets/audio/_local/`, `assets/SOURCES.md`), and listed as a release blocker in [[Known Issues]]. Nothing shipped may use it.

**Uploads:** the assistant's upload through Studio's API was refused until a folder is approved in Studio's Assistant settings, and Andrew chose to upload the two files himself.

## 2026-11-24: one word per ball, and phrases with rests when held

**By:** Claude (Andrew asked for experiments: the whole phrase, three separate words, or a hybrid; natural, not mechanical; no overlaps; sustained HUSSing natural without excessive repetition). **Status:** built on `vfx-sfx`, awaiting his review by ear.

The take's words are cut at their measured boundaries and each is said on its own ball contact, its vowel landed on the ball. Held, a whole HUSS HUSS HUSS! is said, then rests with the breath (two cycles while grounded, one from charging on). Mashing says only the big word. The HUSS that fills the tank says the big word.

**Why words, not the whole phrase:** the take's beats are 212 and 190 ms apart and held HUSSes 182 ms, so played whole it would drift up to 40 ms off the bounces and ignore the player's own rhythm. Cut into words, every beat lands, and held, the words come out at nearly the take's own spacing, so the phrase still sounds like the take.

**Why rests:** the same three words every 0.55 s for twenty seconds would be the repetition he did not want; a phrase and a breath is how a person keeps it up.

**Cost:** a held HUSS is voiced about half the time or less. The sound lab's "Every one" compares the alternative, and its SYNC row moves the word against the ball to judge the alignment by ear.

## 2026-11-24: the crowd is eight people made from the take

**By:** Andrew (a group of distinct people, not one voice repeated; pitch and formant variation; timing offsets; layers growing with the crowd; volume rising in a controlled way; fewer, better layers if processing sounds artificial; keep the instrumental fallback); Claude (eight voices, pitch and formants moved separately with Rubber Band in ffmpeg; each a 3D person in the crowd with a timing habit; 3, 5, 7, then 8 voices; loudness by the square root of the voices). **Status:** built on `vfx-sfx`, awaiting his review by ear.

**Why pitch and formants separately:** moving both together by playback speed is the chipmunk or slow-motion sound he named. The lab keeps that version ("Speed only") to compare. **Why 3D at guests:** it gives the chant the crowd's width and distance without any panning code. **Cost:** nobody has heard whether the deeper and higher voices sound like people or like processing; if they do not, the lab's "One voice" and "Drums only" are the fallbacks.

## 2026-11-24: the HUSS builds with momentum, and a held HUSS is a chant

**By:** Andrew (the core HUSS first: the ball's contact, the breath, a stronger third beat, energy feedback, everything in sync; sustained HUSSing a rhythm, not a wall of sound; start grounded and build with the training multiplier, subtle energy around the character and occasional sparks, "stylized, exaggerated sports-game satisfaction rather than strict realism or excessive anime-style particle spam"; a gradual build that stabilizes); Claude (the three stages and what each adds; the rule for the word when HUSSing fast). **Status:** built on `vfx-sfx`, awaiting his review by ear.

Grounded, charging and locked in, driven by the training zone's lock-in meter (outside a zone a steady streak builds a little, never past charging); every layer belongs to a beat ([[Sound System]]). **The word when held:** the third beat only. With the first and the third it came to four words a second at the hold rate, a stammer; on the third alone, under two. **Why:** the HUSS is repeated hundreds of times, so its build has to arrive and then sit still, and the fast case is the common one. **Cost:** a held HUSS never says every beat, even locked in; "Every beat" is in the sound lab to compare.

## 2026-11-24: a computer voice says "HUSS" until we have our own

**By:** Andrew (experiment with an original vocal HUSS from original, licensed or otherwise legitimate sources; compare voiced and unvoiced; don't block on him recording anything; make it easy to replace); Claude (Roblox's text-to-speech as the placeholder, its third voice for the player and five others for the crowd; voiced by default, building with momentum). **Status:** built on `vfx-sfx`, awaiting his review by ear.

**Why text-to-speech:** it is made by the engine in the game, so it is neither the meme's recording nor a third party's, and it needs no file. Each take is measured when it loads, where the word starts and where it gets loud, so the vowel lands with the ball; a recording dropped into the same slot is measured the same way. **Cost:** it sounds like a computer, and the service can render the same words slightly differently from one session to the next. Whether it is acceptable beyond a placeholder is his call ([[Sound System]]).

## 2026-11-24: the crowd chants as one, in layers

**By:** Andrew (a collective "HUSS!" chant, coordinated, scaling with how many are inspired without dozens of overlapping samples, an original chant with stomps, ball sounds, breaths and reactions, and an instrumental fallback); Claude (one sound event per beat; feet, then hands, then voices, then a kick as more convert; only the nearest chanting crowd; the converted pumping roughly together). **Status:** built on `vfx-sfx`, awaiting his review by ear.

**Why:** a sound per guest was the old approach for the conversion (a ding each) and would be dozens at once for a chant. Layers by the fraction converted make a bigger crowd louder and fuller without more copies. The guests' offsets were scaled down (`Crowd.HUSS_LOOSENESS`) because a chant on one beat over figures pumping at random looked unrelated. **Cost:** a partly converted crowd looks a little more uniform than before; a locked-in venue is exact, as it was.

## 2026-11-24: every move sounds like itself, in three families, and nothing whites out the pose

**By:** Andrew (per-move personality, with three tiers as a framework rather than by order alone; the Windmill Dunk is not a benchmark; no white flashes hiding poses, no camera cutting away); Claude (the families: street, power, sky; each move's sounds; a ball trail per move; the shared impact's flash capped to a tint; Ascension's white flash removed). **Status:** built on `vfx-sfx`, awaiting his review.

**Why families:** the early moves are court moves and should sound like a court (sneakers, the ball), the middle ones like force, the last ones like a spectacle; within a family each move gets its own signature ([[SFX and Music]]). **Cost:** the impacts of the procedural moves still fill the screen with smoke ([[Known Issues]]); their camera was not touched.

## 2026-11-24: volume per bus, and Reduce Effects

**By:** Andrew (Reduce Effects, Music, Effects and Crowd volume, consistent with the settings screen; respect Roblox's Reduce Motion; sensible defaults); Claude (volumes in tenths with a minus and a plus, everything at full by default, the old music and effects switches still honoured; Reduce Effects as Roblox's comfort cut for the camera and the screen plus fewer particles). **Status:** built on `vfx-sfx`, awaiting his review.

**Why:** three buses are what can be mixed separately (the crowd especially, which can be loud); tenths are coarse enough for a minus and a plus. Reduce Effects reuses the existing comfort cut, so it means the same as Roblox's setting and is never stronger. **Cost:** the old ON/OFF cards are gone from the screen (the switches remain in the data).

## 2026-11-24: the old sounds stay one switch away

**By:** Claude, for Andrew's rule to keep working implementations as fallbacks. **Status:** built on `vfx-sfx`.

`Audio.classic` puts back the HUSS's exhale, the old ball, the old third-beat ring, the old chant, a ding per converted guest and the moves' old sounds. It is on until the new modules start, so a failure in them leaves the game sounding as it did. The sound lab's COMPARE row flips it.

## 2026-11-24: routine moments never take the screen; fewer, rarer milestones

**By:** Andrew (no large message when the tank fills, a subtle cue instead; no results card after ordinary show-offs; big celebrations only for genuinely significant achievements, not every few show-offs; find the real source and fix it at its layer); Claude (the rules below). **Status:** built on `ui-proportions`, awaiting his review.

What a new game showed, traced with the lab's popup recorder ([[UI Lab]]): the tutorial's "walk to the party" held on screen until the player reached the stage, and a Studio playtest is always a new game; a card for the first show-off, a record card per power of ten (1K, 10K, 100K came every few show-offs), a debut card right after the venue's unlock card; a banner for every rank-up (Rookie and Hooper within minutes); and the whole receipt opening the breakdown, where mouse players click anywhere to HUSS. **Now:** the walk hint is said for a few seconds; a full tank gets a sweep, a chime and SHOW OFF's punch; show-off cards only for the first show-off, the first whole crowd and a record in a new unit (1M, 1B, ...), with debuts and later whole crowds as parts of the ordinary payout; Rookie and Hooper on the rank pill, banners from Locked In; only the receipt's plus opens the breakdown ([[Reward Feedback]]). **Why:** each source fixed where it starts (the tutorial, the milestone rule, the rank rule), not by hiding what it draws. **Cost:** a smaller record or a debut is less of an event; the tutorial's other instructions are unchanged.

## 2026-11-24: set B is final, and the progression stack stands higher

**By:** Andrew (set B for desktop and laptop after comparing B and C again; the progression stack a little higher, with more room above SHOW OFF and HUSS, kept together through the layout rules; the proportions final, on to the VFX and SFX overhaul); Claude (40 of 24, 32, 40 and 48). **Status:** built on `ui-proportions`, awaiting his review. This replaces "set C, the largest", below.

**Why B:** in his words, C "looks good individually, but the larger buttons occupy too much screen space"; B balances readability, gameplay visibility and hierarchy. **Why 40:** at 24 MOVES almost met SHOW OFF's state tab and HUSS's key cap, which stand up from the buttons; 40 opens clear air while the stack still reads as part of the action group; 48 starts to drift toward the boosts. The gap is a class override in Split's `gaps`, so other devices keep 24. **Cost:** 16 design pixels less between the boosts and the stack on desktop (90 with every boost active).

## 2026-11-24: set C, the largest, for the HUD's proportions

**By:** Andrew ("Try set C", choosing over Claude's recommendation of B). **Status:** built on `ui-proportions`, for him to try in play. This replaces the choice of set B in the entry below.

On a desktop: menu buttons 112 by 104 with a 14 px gap, progression tiles 252 by 92, energy bar 640 by 48 ([[UI Layout]]). Console, tablet and phone keep their own sizes. **Why:** his call, after comparing the four sets' screenshots. **Cost:** the HUD takes more of the screen; on 16:9 the bar has less air before SHOW OFF than with B. B is one commit back (`33354b5`), in a comment in `Layout.luau`, and one lab command away.

## 2026-11-24: the HUD's proportions, set B of three

**By:** Andrew (the menu bigger and better padded, its grid kept; UPGRADES, BALLS and MOVES large and horizontal again; a longer, thicker, more readable energy bar; space by importance: the actions, then progression, then energy and status, then the menus; compare variations and choose); Claude (the three sets and the choice). **Status:** built on `ui-proportions`, awaiting his review.

Desktop menu buttons 104 by 96 with a 12 px gap, progression tiles 236 by 86, energy bar 580 by 44 with its amount in large type ([[UI Layout]] has the comparison). Every button now lays its insides out from its size, so padding, icon and label stay in proportion as it grows. **Why B:** of the previous sizes, A, B and C on his viewport and on 16:9 desktop and laptop screens, B gives the menu real presence without taking over the left side and keeps the tiles the heavier buttons; C's grid is heavy and its bar meets the same limit as B's on 16:9. **Cost:** the right edge has less spare height (the boosts keep about 100 design pixels above the tiles); on a console the tiles grew only as far as the edge's clearance allows.

## 2026-11-24: the "square tiles" were a lab layout left on, and the lab now says so

**By:** Claude. **Status:** built, awaiting Andrew's review.

His screenshot of the narrow, square progression buttons shows H3 Inset, which the lab's overlap check had left switched on in the playtest he then played. Split's desktop stack had not changed. **What changed:** the check now puts back the layout it found, and any candidate layout or trial sizes put LAB LAYOUT or LAB SIZES on screen. **Why:** a candidate should never be mistaken for what players get. **Cost:** none for players: only the lab can switch layouts.

## 2026-11-24: the energy bar ends before SHOW OFF, and the tray is as wide as it

**By:** Claude, for Andrew's "longer and bigger, without overlapping the action controls". **Status:** built, awaiting his review.

On a desktop or a TV the bar is as long as its token allows but ends a clearance before SHOW OFF; the training tray over it has exactly its width, its meter taking what the zone's name and the multiplier leave. **Why:** the bar can be long on wide screens and still safe on 16:9 and on a TV, where it is as long as before and thicker; equal ends make the tray and the bar one piece. **Cost:** the bar's length differs a little between screen shapes.

## 2026-11-24: an ordinary SHOW OFF pays out without stopping the game; milestones get the card

**By:** Andrew (two sizes of reward: light and quick for ordinary show-offs, nothing to dismiss, nothing over the character; the big card only for rare moments; the payouts themselves untouched); Claude (what counts as a show-off milestone, and the treatment). **Status:** built on `ui-polish`, awaiting his review.

An ordinary show-off's amount appears over the player and flies into the HUSS Power counter, which counts up as it lands; a receipt under the counter opens the full breakdown if pressed. The card, now with a flash, a fanfare and the milestone's title, is kept for the first show-off, a debut on a new stage, a whole crowd locked in, and a new record that reaches a new power of ten ([[Reward Feedback]]). **Why:** SHOW OFF is pressed again and again; the card covered the screen every time and waited to be dismissed (his screenshot of 2026-11-24). A new best is not enough for a milestone: while power grows nearly every show-off is one. **Cost:** the breakdown is one press away instead of always shown. `Results.mode = "card"` brings the old behaviour back.

## 2026-11-24: "fly" is the ordinary reward; "ticker" and "stamp" kept

**By:** Claude, from three treatments compared at full speed on real show-offs. **Status:** built, awaiting Andrew's review; he may prefer another.

**Why fly:** the amount is seen going where it counts, it is over the player for under a second and never on them, and the counter answers it. Ticker (nothing by the player; the receipt under the counter counts up) is the quietest but easy to miss, with the eye on the player as the move ends. Stamp (the amount beside the player, fading as the counter counts) is punchy but not seen going into the counter, and with a close camera it brushed the player. Switching is `Payout.style`, or `reward ticker` in the [[UI Lab]].

## 2026-11-24: the goal card has the very top-right corner

**By:** Andrew ("move it to the very top-right corner, aligned against the appropriate safe-area margins"). **Status:** built on `ui-polish`, awaiting his review.

The HUD no longer keeps the top right free for Roblox's player list on desktop (this replaces that part of "Roblox's own controls are designed around", below). **Why:** his note, and the list is closed in his Studio sessions, so the reserve only pushed the card down and squeezed the boosts into UPGRADES on a short window. **Cost:** a player who opens the list sees it over the card; whether a live server opens it by itself is not known ([[UI Layout]]). One table entry (`Layout.ROBLOX.playerList.classes`) brings the reserve back.

## 2026-11-24: the right edge fits instead of trusting the sizes

**By:** Claude, for Andrew's "fix this properly through the responsive layout system". **Status:** built, awaiting his review.

The top and bottom of the right edge are separate regions. The HUD now measures the room between them after every change and gives the boosts the first form that leaves a clearance: badges at their size under the goal, smaller badges, then beside the goal (`Layout.BOOST_FIT`). **Why:** with the corner reserved, the hybrid pass's check passed with about two design pixels to spare, measuring the buttons but not the count bubble that stands above UPGRADES; on his window a badge went behind it. **Cost:** a little logic in `Hud.luau` beyond the layout tables. At the real sizes the first form always fits.

## 2026-11-24: a bigger left menu, and bigger progression buttons with it

**By:** Andrew (the six menus too small, especially on a desktop; keep the 2 by 3 grid; still smaller than UPGRADES, BALLS and MOVES); Claude (the sizes). **Status:** built, awaiting his review.

Desktop menu buttons are 88 by 80 (from 68 square), labels 15 (from 13); UPGRADES, BALLS and MOVES 204 by 74 (from 176 by 66), labels 24 (from 22). Console menu 78 by 72. **Why:** compared with 96 by 88 at desktop and laptop sizes ([[UI Layout]]); 88 by 80 reads at a glance and keeps the grid at the left edge. The progression buttons grew so the order of importance holds. **Cost:** the right edge is taller; on a TV, with the least height to spare, the tiles keep their size.

## 2026-11-24: one banner at a time

**By:** Claude, from a recording of a show-off that earned a rank-up, a ball and a daily bonus at once. **Status:** built, awaiting Andrew's review.

The announcement queue starts the next banner before the last has faded, so for a moment two titles were drawn over each other. A new banner now sends the one on screen off at once. **Why:** the overlap was unreadable; the queue's timing was fine. **Cost:** a banner can be cut short by the next one, after at least its turn in the queue.

## 2026-11-24: the hybrid layout, H1 Split, with H2 and H3 kept

**By:** Andrew set the structure (a 2 by 3 grid of secondary menus on the left; UPGRADES, BALLS and MOVES larger on the right; bigger HUSS and SHOW OFF; the goal and the boosts together at the top right) and asked for several ways to place the right-hand side; Claude built three and chose. **Status:** built, awaiting his review; he may prefer another.

H1 Split stacks three wide green buttons on the actions, with the goal and a row of boost badges above. H2 Shelf puts the three as a row of squares on the action pair; H3 Inset makes the right side two columns ([[UI Layout]]). **Why H1:** its labels are the most readable (22 px against 14), it reads top to bottom as where you are going, what you can buy and what you do, and nothing in it moves when boosts come and go. **Cost:** the right edge carries three groups, and on a 1280 by 720 screen the boosts must be badges, not chips, to fit. H2 is the strongest alternative. Switching is one line (`Layout.DEFAULT`) or a lab command; Rail, Dock and Band stay as well.

## 2026-11-24: what HUSS Power buys is green and apart

**By:** Claude, from Andrew's hierarchy (core progression third, after HUSS and SHOW OFF, before status and the other menus). **Status:** built, awaiting his review.

UPGRADES, BALLS and MOVES are green, the design system's colour for buying, larger than the other menus and away from them; the other six stay blue and compact. Each panel keeps its own colour on its title. **Why:** colour then says what each group is for: orange to act, pink to show off, green to grow, blue to go somewhere else. Using the panels' own colours (orange for BALLS) would have set an orange button next to HUSS. **Cost:** the three differ only by icon and label.

## 2026-11-24: SHOP, SETTINGS and CODES get their own buttons

**By:** Claude, filling Andrew's six-slot grid with functions that exist. **Status:** built, awaiting his review.

The secondary grid is VENUES, LOCK IN, REWARDS, SHOP, SETTINGS, CODES. SHOP, SETTINGS and CODES open those tabs of the REWARDS panel, which is unchanged; REWARDS opens on the daily streak. **Why:** Andrew asked for Shop and Settings, and for a sixth existing function rather than an invented one; codes were reachable only as a tab. **Cost:** the panel's tab bar and the buttons now overlap in what they reach.

## 2026-11-24: boosts as badges in the hybrid layouts

**By:** Claude. **Status:** built, awaiting Andrew's review.

Each boost is a small square: its icon, its value on a tab, the time left under it; the whole line shows on hover or tap. Five fit in one row under the goal card. **Why:** five chips stacked do not fit between the desktop player list and the progression buttons at 1280 by 720; the research's one example of the pattern (Bee Swarm Simulator) shows icons with timers ([[UI Layout Research]]). **Cost:** the boost's name is only in the tip, so the icon has to carry it. H2 Shelf keeps the full chips.

## 2026-11-24: on a console the top right is ours

**By:** Claude, to meet Andrew's console note (the OVERTIME card at the top right with a safe-area margin). **Status:** an assumption, untested.

The HUD keeps the top right clear for Roblox's player list on desktop only. On a console it assumes the list is reached from Roblox's menu, not shown while you play, and puts the goal card in that corner at the TV margin. **Why:** his note, and nothing found that shows a console player list there. **Cost:** if a console does show it, the card sits under it; one table entry (`Layout.ROBLOX.playerList.classes`) brings the reserve back.

## 2026-11-24: Roblox's own controls are designed around

**By:** Claude. **Status:** built, awaiting Andrew's review.

On desktop and console the top-right corner stays empty, because the game has leaderstats and Roblox's player list opens there. On touch screens HUSS sits beside the jump button with a gap exactly as wide as the button, and nothing pressable goes bottom left, where the thumbstick is. The top-left region always starts under the top bar. **Why:** the research found all three ([[UI Layout Research]]), and the old goal card sat where the player list opens. **Cost:** a little less room in the corners; the sizes of Roblox's controls are written into `Layout.luau` and have to be checked on real devices.

## 2026-11-24: SHOW OFF is always on screen, and shows its state

**By:** Andrew asked that the player always understand where SHOW OFF is, whether it is available, how close they are and when it is ready; Claude designed the states. **Status:** built, awaiting his review.

SHOW OFF no longer disappears off a stage. It fills from the bottom by the game's own rule (energy against `Config.SHOWOFF_MIN_FRACTION` of capacity), and is away, charging, ready or closed ([[UI Layout]]). Pressing it away from a stage now also asks to be guided to one, where before it only said to find one. **Why:** his brief; the research's suggestion to show it only on a stage was set aside for it. **Cost:** one more button on screen while you walk, though muted.

## 2026-11-24: the menu is blue; colour belongs to the actions

**By:** Claude. **Status:** built, awaiting Andrew's review.

The six menu buttons are one blue, smaller (about 8% of the screen's height on a desktop, 11% on touch) and grouped; their illustrated icons keep their colours. **Why:** Andrew found the navigation too dominant; six saturated colours competed with HUSS and SHOW OFF, and the research found references use one muted menu colour at about that size. **Cost:** the buttons are less individually distinct; the icons have to carry it.

## 2026-11-24: layout A, the rail, with B and C kept

**By:** Claude, with the creative ownership Andrew gave for this pass. **Status:** built, awaiting his review; he may prefer another.

Three arrangements were built and captured on five devices ([[UI Layout]]). A (a menu rail down the left edge) gives the clearest hierarchy and keeps the centre and the bottom free for the character and the crowd. B (a dock) clears the bottom centre but reads like an inventory bar; C (a top band) crowds the top. **Why A:** least competition with the two actions and the scene. **Cost:** none to switch: B and C are data, a lab command away (`layout dock`, `layout band`).

## 2026-11-24: the HUD's layout is data

**By:** Claude. **Status:** in force.

The HUD is placed by regions, groups, device classes and arrangements in `Layout.luau`, with spacing, type and sizes as tokens, instead of a position per element. **Why:** Andrew asked for a maintainable, relationship-based layout where one more button does not break anything; tested with a seventh menu button. **Cost:** one more module to understand before changing the HUD ([[UI Layout]] explains it).

## 2026-11-24: Andrew approves the look; next, layout and interaction

**By:** Andrew. **Status:** in force.

His words: *"I like the new Courtside Candy visual direction: the colors, custom icons, buttons, panels, typography personality, and overall art style are much better than before."* His second brief asks for layout, hierarchy, proportions, spacing, responsive structure, button placement, state-driven animation and maintainability, with several layout experiments kept for him to compare, on a branch from `ui-overhaul`, `main` untouched, and testing kept short.

## 2026-11-24: announcements wait for the card on screen

**By:** Claude. **Status:** built, awaiting Andrew's review.

While the payout card or a venue's unlock card holds the centre, banners queue behind it and toasts wait, except warnings, which answer a button just pressed. **Why:** the brief asks for rewards that feel celebratory without stacking into unreadable panels, and the captures showed a rank-up banner hidden behind the unlock card. **Cost:** a banner earned during a show-off appears a few seconds later, once the card is closed.

## 2026-11-24: phones get their own HUD arrangement

**By:** Claude. **Status:** built, awaiting Andrew's review; not yet seen on a real phone.

On a phone the menu moves to the top left in three columns, SHOW OFF sits beside HUSS instead of above it, and the whole HUD is drawn somewhat larger (`Hud.luau`). **Why:** Roblox's thumbstick owns the bottom left and its jump button the bottom right, and a phone's points are physically small. **Cost:** the phone and desktop layouts differ, so both have to be checked ([[UI Lab]]).

## 2026-11-24: the UI lab is the game with dev commands

**By:** Claude. **Status:** in force.

The [[UI Lab]] is the real game in a Studio playtest, set up with commands (progression scenarios, sample announcements, emulated devices), rather than a separate mock-up place. **Why:** the brief asks for the game to use the same components as the lab; this way there is nothing to keep in step. **Cost:** a code change needs a rebuild, and captures are the size of the Studio viewport.

## 2026-11-24: our own kit and icons, not Creator Store packs

**By:** Claude, within Andrew's rules (nothing bought, no untrusted plugins, anything considered inspected). **Status:** built, awaiting his review.

The interface is drawn by our own component kit, and the icons are an original atlas drawn as SVG by a script in the repository and uploaded once. Nothing from the Creator Store was inserted. **Why:** the free packs reviewed ([[UI Store Research]]) do not share one style with each other or with the game, several carry scripts, and their licences vary; the brief asks for a cohesive identity of our own. **Cost:** every new icon is our work, and each revision of the atlas is a new upload with a new id.

## 2026-11-24: the "Courtside Candy" direction

**By:** Claude, with the autonomy Andrew gave to explore directions and choose the strongest. **Status:** built, awaiting his review.

Three directions were mocked over a real frame of the game ([[UI Design System]]); Courtside Candy (royal-blue windows, cream cards, basketball orange, thick ink outlines, hard shadows) was chosen over Neon Night and Sticker Montage. **Why:** most readable against the night town, says basketball at a glance, and gives prices and names the most contrast. **Cost:** solid windows hide more of the world than glass would; panels are modal anyway.

## 2026-11-24: the UI overhaul is the current pass

**By:** Andrew. **Status:** in force.

His brief "HUSS HUSS HUSS — Major UI Overhaul" asks for a cohesive, polished interface: research of the Creator Store and existing tools, a visual identity of our own, a dedicated UI lab, then the main HUD, shops and progression panels, rewards and announcements, and supporting screens, in that order ([[Development Priorities]]). Functionality, progression, currencies, purchases and unlock rules stay as they are; no new venues, economy changes or separate animation work; nothing bought, no untrusted plugins. Work goes on a branch from `visual-overhaul`; `main` is untouched.

## 2026-11-24: a light on whoever is HUSSing or performing

**By:** Claude. **Status:** in force; easy to change.

A soft key light now sits between a character and the viewer while it HUSSes or performs a choreographed move. **Why:** in the one run in the real game, an avatar dressed in black was close to invisible on the night court, so none of the new motion could be seen. The fill light that was there is inside the body and lights the floor, not the character. **Cost:** a pool of light follows each HUSSing player, which changes the look of the court a little.

## 2026-11-24: for the choreographed moves the camera holds the front, and the impact is an accent

**By:** Claude. **Status:** in force for moves 1 to 3; Andrew may want it different.

The shared camera plan cut away from the performer part-way through, and the shared impact effect whited out the frame at the key pose. For a move performed from choreography the front view now lasts until the hand-over to the HUSSes, in one slow drift, and the camera goes round to the crowd only then. The impact is a ring on the floor, dust and a few sparks. **Why:** Andrew's rule that weak or strong, the motion must not be hidden behind cuts or flashes. **Cost:** the crowd's first reaction is off screen until the HUSSes; the counter still shows it.

## 2026-11-24: move lengths stay as they were

**By:** Claude. **Status:** in force.

Andrew allowed the early moves' lengths to change. They did not need to: each choreography fits the length it had, so the server's timing and [[Balancing]] are untouched.

## 2026-11-24: the first three show-offs are choreography performed at run time

**By:** Claude, with the autonomy Andrew gave to choose the approach. **Status:** built, awaiting his review. The Blender pipeline stays for moves that need it.

Moves 1 to 3 are keyed as poses on a few controls and solved for each avatar as they play ([[Performed Animation]]), instead of being animated in Blender and exported. **Why:** these are dribbling moves, and the two things that make dribbling look wrong are a hand that is not on the ball and a foot that slides. Solving them for the avatar's own arms and legs fixes both on any body, a change is on screen in a second instead of after an export, and the move can end in real HUSSes. The poses come from real moves watched frame by frame ([[Animation References]]), not from invention. **Cost:** no animator's curves, no upper-body detail beyond the controls, and nothing leaves the ground yet.

## 2026-11-24: a HUSS is one crossover, performed

**By:** Claude, from Andrew's direction that the meme stays the foundation. **Status:** built, awaiting his review.

The meme's character is crossing a ball over, three times and a hold. So one tap is one crossover, every third is the big one, and a show-off's three finishing HUSSes use the meme's quick spacing. It is driven by springs rather than played back, because a tap can come at any moment and at any speed. **Cost:** it cannot be previewed outside the engine.

## 2026-11-23: Andrew's review of phase 1, and how animation work is done from now on

**By:** Andrew. **Status:** in force.

He was not satisfied with the animation quality of phase 1, and said too much time went into full progression tests instead of into the animation. His rules, in his words where quoted:

- No full first-session or LOCK IN regression runs during animation or polish work; only when a change could affect progression, saving or the economy, or for a release milestone.
- An isolated place to trigger any move at once and replay it ([[Animation Lab]]).
- *"Prioritize full-speed visual review over numerical frame validation."*
- Fundamentals first: posing, anticipation, weight, momentum, body mechanics, timing, follow-through, ball handling, transitions.
- *"The movement itself should look excellent with the camera stationary."* No hiding weak motion behind cuts, particles or flashes.
- The Blender workflow is to be questioned; other tools and licensed motion references may be used.
- Short, targeted iterations; several substantial improvements before asking for his judgement.
- Keep the working animations as fallbacks. Do not merge `visual-overhaul` into `main` yet.

New order of work: the core HUSS, the earliest show-off moves, early crowd reactions, the higher moves, then supporting effects, sound and camera ([[Development Priorities]]). No more time on the Windmill Dunk for now, and no remaking of all eight moves until there is a standard worth copying.

In answer to questions he added: the meme is the creative foundation and the HUSS must read as HUSSing at once; the style is stylised, exaggerated and energetic, with the first moves closer to real basketball and later ones less so; the humour is in how seriously the characters take it; players' own R15 avatars stay; original animations may be uploaded for testing but nothing is published without him; clips for review go in a local folder with clear names, at full speed from a fixed camera, beside the previous version.

## 2026-11-23: what a show-off earns is announced after the show

**By:** Claude. **Status:** in force; easy to change. Andrew may want different timing.

A rank-up, a new move or ball, a venue or training zone unlocking, a venue lock-in and a reward now wait until the player's own cinematic and its payout card are over, and then play one at a time. **Why:** the server pays the moment a show-off starts, so these arrived during the cinematic: the rank-up banner landed on the move's title and the venue card covered the whole move, at the one moment the game is built around. Two that arrived together were also drawn on top of each other. **Cost:** the guide to a newly unlocked venue starts several seconds later than it did; the scripted playtest was changed to wait for it. A timed bonus is shown with the time it has left, not the time it started with.

## 2026-11-23: camera knocks and flashes follow Roblox's Reduce Motion setting

**By:** Claude. **Status:** in force.

For a player who has Reduce Motion on in the Roblox menu, shake, jolt, the field-of-view punch and the screen flash are cut to a fraction. Nothing else changes. **Why:** the brief asks for accessibility, the new sequence adds camera motion, and Roblox already gives players this switch, so it costs them nothing to find and us no interface. A switch of our own stays an idea in [[Camera Feedback]].

## 2026-11-23: a clip brings its own camera, cuts included

**By:** Claude. **Status:** in force for moves with a clip.

A move animated in Blender has its camera animated there too, and the game plays it instead of the shared three-shot plan. The Windmill Dunk has five shots. This answers the open question that was in [[Show-Off Cinematics]]. **Why:** a pose is only as good as the place it is seen from, and the two were being changed together on every pass: the ball went from behind the head to over it because of where the camera was. The last shot is held to the move's final frame and the camera glides home afterwards, with control already returned, so the finishing pose is not cut short and nobody waits for the camera. **Cost:** five shots in under five seconds is fast cutting, and whether that tires on the hundredth viewing is untested.

## 2026-11-23: a disc of light behind the performer in the air

**By:** Claude. **Status:** in force for the Windmill Dunk. A creative call Andrew should look at.

From take-off to the smash a large pale disc hangs behind the performer as each viewer sees them, and the light on their front dims, so the flight is a silhouette. **Why:** avatars are whatever the player wears, often dark, and the venues are dark; against a night sky the first version was a shadow on a shadow. A silhouette reads on every avatar. Outdoors it passes for a moon. In the club it is plainly a disc of light, which is the weaker half of the idea.

## 2026-11-23: the move tells the crowd what to do; crowd reactions are typed, not animated in Blender

**By:** Claude. **Status:** in force.

Every show-off now gives the crowd a script: when to start watching, when the big moment lands, the performer's HUSS beats, and optionally a shockwave with an origin and a speed. The reactions themselves are five short clips of hand-typed keys in `CrowdClips.luau`. **Why a script:** the crowd's timing used to be fixed fractions shared by every move, so it could not follow a move with its own rhythm. **Why not Blender:** a crowd figure is six rigid boxes with no skeleton, and a reaction is a dozen numbers at five moments; a rig, an exporter and a clip format for that would be machinery around nothing. If the figures get joints, this decision should be revisited ([[Crowd Choreography]]). The server is not involved: it still stores only who is inspired and until when.

## 2026-11-23: the Windmill Dunk's HUSS beats moved earlier

**By:** Claude. **Status:** in force. Corrects part of the entry below ("the Windmill Dunk keeps its length and its beats").

The move is still exactly as long as `Config` says and its impact is still within a frame of the shared one. Its three HUSS beats are now a few frames earlier than the shared ones. **Why:** with the third beat where it was, the finishing pose was reached a quarter of a second before the move ended and was never seen. Moving the beats up lets it be held. The beats are picture and sound only; nothing about the payout depends on them.

## 2026-11-23: the Windmill Dunk keeps its length and its beats

**By:** Claude. **Status:** in force.

The authored Windmill Dunk is exactly as long as `Config` says the move is, its impact lands within a frame of where the old one did, and its three HUSS beats are where they were. The performer ends on the mark they started from. **Why:** a move's length and the time of its payoff are pacing, and pacing is balance; this phase is not allowed to change the economy. The root of the avatar does not travel during a show-off, so a move that ended anywhere else would snap back.

## 2026-11-23: show-off moves are baked clips, not uploaded Roblox animations

**By:** Claude. **Status:** in force; reversible, because every move also exports an FBX with Roblox's bone names.

A move animated in Blender is exported as one pose per frame and played by our own code ([[Animation Clip Pipeline]]). **Why:** Roblox's `Animator` only plays uploaded animation assets, an upload is an action on Andrew's account and ties the asset to an owner, and the ids Studio can make locally do not work in a live game. A baked clip needs no upload and no permission, rebuilds from the repository, plays the same in Studio and live, and puts the body, the ball, the camera and the events on one clock. The game already drove joints itself, which is the documented pattern for scripted motion. **Cost:** clip files are tens of kilobytes of generated numbers; we do not get Roblox's blending or retargeting; each client plays the same data instead of receiving a replicated animation.

## 2026-11-23: moves are authored on a rig generated from the real avatar

**By:** Claude. **Status:** in force.

The Blender rig is built by script from joint positions measured on Roblox's default R15 character in a playtest. **Why:** it puts every pivot exactly where Roblox has it, it is ours (no third-party rig file in the repository), and it can be rebuilt when Roblox changes the avatar. The measurement showed that every avatar joint is now an `AnimationConstraint`, which older notes only suspected. See [[Rigging and Animation Export]].

## 2026-11-23: phase 1 of the animation overhaul

**By:** Andrew. **Status:** in force.

Establish a reliable Blender to Roblox animation pipeline and use it for one show-off sequence of real quality: the move, the crowd's response to it, and the camera, effects and sound around it. *"I would rather you devote substantial effort to one exceptional sequence than create eight mediocre replacements."* Do not expand the map, add venues, change the economy significantly or redesign the UI. Keep the previous implementation as a fallback until the replacement is verified, and do not merge into `main` until the new animation has been tested and reviewed. *"Do not mistake technical success for visual quality."*

## 2026-11-23: a script checks the vault

**By:** Claude. **Status:** in force; easy to change.

`tools/check_vault.py` fails when a link, a property, a source path or a canvas card in the vault no longer holds, and is run before vault changes are committed. Canvases and the two tracked settings files are stored exactly as Obsidian writes them. **Why:** notes point at source files by path and at each other by name, so a rename breaks them without anyone noticing; and a file stored in any other layout shows up as changed in Git the first time Obsidian touches it. See [[About This Vault]].

## 2026-11-23: priorities for the visual overhaul

**By:** Andrew. **Status:** in force.

The next phase is an animation and visual-quality overhaul, in this order: show-off animations and cinematics, crowd reactions and synchronized animation, core HUSSing animation, UI/VFX/SFX and camera feedback, environment and models. Blender MCP, original animations and custom assets are the means. See [[Development Priorities]].

## 2026-11-23: a knowledge base in the repository

**By:** Andrew. **Status:** in force.

An Obsidian vault in `vault/`, tracked in Git, documenting the real game and the planned visual work, usable across sessions and computers. Built and planned material are kept visibly apart, tuning values are not duplicated, and third-party artwork is not committed. See [[About This Vault]].

## 2026-11-23: how the vault is tracked

**By:** Claude. **Status:** in force; easy to change.

Git tracks notes, canvases, `Attachments/` and two settings files. Everything else under `.obsidian/` stays local, as does any folder named `_local`. Our own screenshots moved from `docs/screenshots/` into the vault so notes can embed them. **Why:** workspace state and plugin data differ per machine and can hold secrets; reference images we cannot redistribute still need somewhere to sit locally.

## 2026-11-23: repository conventions

**By:** Claude, at Andrew's request to set up GitHub. **Status:** in force.

- Private GitHub repository; `main` is the validated branch; one branch per piece of work, merged on Andrew's approval; no force pushes.
- Rojo pinned to one version in `rokit.toml`.
- Git LFS for art formats under `assets/` only. **Why:** binary sources bloat history permanently, and moving them to LFS later would mean rewriting history.
- The starter-kit documents moved to `docs/starter-kit/`. **Why:** they describe a different game and workflow.

## 2026-11-23: training zones use the existing lock-in meter

**By:** Andrew (the requirement), Claude (the design). **Status:** in force.

Andrew asked for training zones with increasing HUSS Energy multipliers that *"integrate cleanly rather than duplicating existing bonuses."* The court already had a meter worth a fixed bonus, so a zone now sets that meter's strength rather than adding a second multiplier, and the Lock-In Focus upgrade stretches every zone's bonus. The alley court unlocks together with OVERTIME. See [[Training Zones]].

Also decided then, by Claude: the meter fills in about half as many HUSSes as before (most refills were shorter than the old ramp, so the full bonus was rarely reached); it drains within about a second of leaving a zone; Auto-HUSS alone never earns the bonus; prices from the third ball and move onward and the LOCK IN requirement were re-fitted so the first LOCK IN stayed on target.

## 2026-11-23: venue unlocks are permanent

**By:** Andrew. **Status:** in force. **Reverses** the entry below.

*"Once a player unlocks a party venue, they should retain access to showing off there permanently, including after LOCK IN rebirths. I want players to feel like they've genuinely graduated to more prestigious venues rather than repeatedly losing access."* The requirement became all-time HUSS Power, recorded in the profile once met. See [[Venue Unlocks]].

## 2026-11-23: the club is re-earned every run

**By:** Claude. **Status:** reversed the same day (see above).

OVERTIME originally required an amount of HUSS Power earned in the current run, so each LOCK IN locked it again. **Why at the time:** to keep stronger players passing through the starter party where beginners could see them. Andrew preferred permanence.

## 2026-11-23: the simulator models the meter's ramp and real walking

**By:** Claude. **Status:** in force.

The first simulator assumed the lock-in meter was almost always full and under-counted walking, which made it about a tenth too fast. It was corrected, and earlier figures quoted from it (the club at about six and a half minutes) were superseded by re-measured ones. See [[Balancing]].

## 2026-11-23: one new venue, walkable, gated only on performing

**By:** Andrew. **Status:** in force.

Keep the court and the starter mansion where they are and extend the town along its streets. Everyone can walk into every venue; only showing off is gated. Walking is the main way to travel; fast travel is a later convenience. Prefer fewer, better-developed locations. The venue built was OVERTIME (name and concept by Claude). See [[Town Overview]].

## 2026-11-23: no full UI redesign yet

**By:** Andrew. **Status:** in force until the UI pass starts.

New UI follows a consistent, reusable style based on his references; the comprehensive UI, VFX, SFX and game-feel overhaul is its own later pass. Hence the "design foundations" in `Kit.luau` and the two generations of UI. See [[UI System]].

## 2026-11-23: everything from code, the place as a build artifact

**By:** Claude. **Status:** in force; under review for assets.

The map, crowds, UI and effects are generated at runtime and the place file is built by Rojo. **Why:** the editor-sync links did not survive Studio restarts, and a code-only project is reproducible and fully versioned. **Consequence:** all visuals are procedural, which is what the overhaul now changes. Authored assets need the pipeline in [[Blender Asset Pipeline]].

## 2026-11-23: licensed library audio only

**By:** Andrew (the rule), Claude (the choice of sounds). **Status:** in force.

*"Use original or appropriately licensed assets and audio. Do not assume a viral meme's original sound recording is free to use commercially."* All audio is from Roblox's licensed libraries; nothing comes from the meme. See [[SFX and Music]].

## 2026-11-23: founding brief

**By:** Andrew. **Status:** in force.

The game, its premise and its pillars. Publishing and spending Robux need his approval. See [[Game Vision]].

---

## Related

- [[Playtest Log]]
- [[Known Issues]]
