---
area: playtesting
status: reference
updated: 2026-12-01
---
# Known Issues

Things that are wrong, missing or awkward in the game and its tooling as of the date above. Each says how we know. Remove an item when it is fixed and note the fix in [[Playtest Log]].

## In the game

- **Rewards speed up the first LOCK IN** (release test, 2026-12-01): a fresh player who claims every reward reaches it at 7:16, one who claims none at 8:02 (target 8 to 10 minutes). An early drill (`Inspire 120`) pays six times the best show-off and on its own crossed OVERTIME's requirement at 2:15. Left as it is for the release; Andrew's call.
- **Real multiplayer, a real save and rejoin, real devices and sound by ear have not been tested** (release test, 2026-12-01): the checklist in `review/release/store/CHECKLIST.md` puts a private test of the published place before the public release.
- **Shared crowds, chains and cheers can be farmed with a second account** (read from the code, 2026-12-01): may be by design; Andrew's call.

**Release blocker: the HUSS's voice is a temporary reference of unknown licence.** The take (and the crowd voices made from it) came from the vocals-only track of a video Andrew chose on 2026-11-24; its source and licence are not established. It is uploaded privately for testing in Studio only. Before the game is published it must be replaced by a recording we have the rights to: a data change ([[Sound System]], "Replacing the voice"). *Decided 2026-11-24, [[Decision Log]].* **Since 2026-12-01 the game plays it in Studio only** (`Audio.luau`, `Config.RECORDED_VOICE_CLEARED = false`): a published build has an unvoiced HUSS (the breath) and an instrumental chant until a cleared take is in and that switch is set. Checked by playing a build with the gate forced on: the voice does not load, HUSSing works, no error.

**Lock-in spark streaks never appear.** `CharacterFX` builds an emitter meant to follow the lock-in meter, but nothing calls `CharacterFX.setLocalFocus`, so its rate stays at zero. *Found by reading the code while writing this vault, 2026-11-23.*

**The shared impact effect hides the landing** of the procedural moves: its smoke fills the screen for most of a second. The Windmill Dunk no longer uses it, nor, on `showoff-advanced` since 2026-11-30, the Meteor Dunk (unless rolled back). Its flash was cut to a low tint of the move's colour, and Ascension's white flash removed, on `vfx-sfx` on 2026-11-24; the smoke is unchanged. *Seen in Studio recordings, 2026-11-23 and 2026-11-24.* See [[VFX]].

**The shared camera keeps the performer small in its second shot (moves 5, 7 and 8, and moves 1 to 3 after their front view).** Seen from behind and above, he is about a tenth to a third of the frame's height depending on his size and the venue; in move 8 the shared impact still whites out the frame round the impact, in move 5 he sits behind the impact's dome for a moment, and ASCENSION's column still stands round him. On `showoff-advanced` the sign no longer fills that shot: a stopgap of 2026-11-30 keeps the camera on the stage's side of the party's gate and aims it nearer the stage, and the second shot has no gate part and no hidden frame at any size checked ([[Playtest Log]]). It is a temporary safety fix; each move's own camera is to replace it ([[Advanced Show-Offs]]). On `main` the camera still sits behind the gate for grown characters and the sign fills the frame. *First seen in Studio recordings, 2026-11-24; measured 2026-11-30.* The Meteor Dunk no longer uses the shared camera (unless rolled back). See [[Show-Off Cinematics]].

**Move 8 at the largest character size has one hidden frame in its first shot.** Offline at scale 1.6 (the cap), frame 58; it was hidden before the stopgap too. *The stopgap's offline sweep, 2026-11-30.*

**The promoted Meteor Dunk was not checked with two real players in one server.** What other players see was checked by reading the code, a spectator-style preview from the player's own camera, a mid-move respawn and back-to-back show-offs, not by a second client. *2026-11-30, [[Playtest Log]].*

**The sound has not been heard.** Studio recordings on this PC are silent and nothing can record the sound without installing a recording driver, which Andrew has not asked for. Sound can only be judged live in Studio, with the sound lab ([[Sound System]]). *2026-11-24.*

**The venue music has not been chosen by ear.** Both defaults ("I Can't" at OVERTIME, "Pool Party (a)" at the party) and every candidate were picked from library descriptions and measurements; "I Can't" carries a vocal hook that may compete with the chant. Their loudness was matched by RMS, which is not loudness as heard. *2026-11-25, [[Venue Audio]].*

**The club's DJ barely reads from the dance floor.** His booth hides most of him, and with his arms up his hands clear his head by about half a stud, so his gestures (a hand up on a build, hands up on a drop) are hard to see from the floor even with his new glowing gloves. For the cinematic pass: raise him, or show him on camera. *Measured in Studio, 2026-11-25.*

**`AURA = ∞` runs at its own tempo during a lock-in**, a little faster than both venues' chants (and too far from them to lock to), so the locked-in crowd's HUSS drifts against its beat. As before this pass. *Measured tempos, 2026-11-25.*

**"Edm Party Time" (OVERTIME's old track) loops whole** in the new engine: its beat could not be measured reliably, so it has no bar-aligned loop or drops there. It plays as before in the previous soundscape. *2026-11-25.*

**The places' beds are short library recordings** (5 to 10 s) played as chunks crossfaded from random points; under close listening a recognizable laugh or shout in one may still come back now and then. *By design, not yet heard.*

**The sound lab covers the right side of the HUD** while it is open. Studio only; F7 hides it. Since the audience pass it scrolls, because it had grown taller than a laptop's Studio window. *2026-11-24.*

**The Windmill Dunk is hard to read on a dark avatar** for the few frames between its backlight going out and the impact, against a dark venue. *Seen in Studio recordings, 2026-11-23.*

**A clip's hand contact is exact only on the rig it was drawn on.** The Windmill Dunk's ball is put on the floor at the impact whatever the avatar's arm length, so on other proportions the hand may sit a little off the ball. *From the code; seen only on two body shapes.*

**Show-offs cannot be skipped on `main`,** and the Windmill Dunk now cuts four times in under five seconds. Whether that wears thin is untested. On `showoff-advanced` a player can skip their own cinematic and turn cinematics off (2026-11-30, Andrew's request); fixed when the branch is merged. See [[Show-Off Cinematics]].

**A character reset during a show-off lets the new character walk and turn before the move's time ends.** The server's walk lock and the client's AutoRotate were set on the old Humanoid; an unskipped cinematic also keeps the camera on the old character's path until the end. Seen with and without a skip; not caused by the skip. *Studio playtest, 2026-11-30, [[Playtest Log]].*

**The shared camera's end is still a cut** back to the player's camera (moves 1 to 3, 5, 7 and 8), about 2 studs in one frame; only clips glide home. *Measured 2026-11-30, while building the skip.* See [[Show-Off Cinematics]].

**On phones with a home indicator the SKIP pill's touch target reaches into the indicator's band** by its lowest 12 to 15 px (the `phone` and `phoneLarge` presets): the pill itself stays clear of the safe area and touches the letterbox bar's top edge. A choice made to keep the pill inside the bar. Not seen on a real phone. *UI lab presets, 2026-11-30, on `showoff-advanced`.*

**A ridden ball cannot use `clip:keepAltitude`.** With a clip that keeps its altitude and a ball under the soles, the soles keep the clip's height but the ball's bottom does not, so on a floor landing the floor rule pushes the ball up and the soles sink into it. ASCENSION's ride needs another altitude rule; none is built. *Measured in the animation lab, 2026-11-30.* See [[Animation Clip Pipeline]].

**A planted foot drifts in a fast spin inside a clip** unless the pelvis is over the pivot: the pelvis is interpolated in a straight line between clip frames while the body turns about the foot. Up to about a third of a stud on Andrew's avatar at the largest size in the lab's prototype. *Measured in the animation lab, 2026-11-30.*

**A clip's scaled ball keeps its seams, trail and emitters at the normal size:** the seam hoops are welded parts that do not scale, so a large ball shows plain. The same holds for a procedural move's `ballScale`. *Lab, 2026-11-30.*

**An avatar replaced without a respawn keeps its old joints in `CharacterFX`** until its rig is rebuilt (a new character or a scale change). Seen in the animation lab after `avatar default` or `avatar mine` (the head off by up to 59 degrees); nothing in the game is known to change an avatar that way mid-life. *Lab, 2026-11-30.*

**Other players' HUSSing has no third-beat accent.** Their pump is driven by a rate-limited beat counter that does not say which HUSS was the big one. *From the code.*

**Two sound effects are defined and never played:** `buzzer`, `zap`. *From the code.* See [[SFX and Music]].

**Avatars that are not R15 are not animated.** The code returns early for them, and nothing in the project forces R15. Whether a non-R15 avatar can even join depends on a game setting chosen at publishing time. *From the code; not tested.*

**On `main`, Lung Capacity bought ahead of Lung Power puts SHOW OFF out of reach.** A show-off needs a share of the whole tank, and Lung Capacity grows the tank and nothing else. One press of MAX on Lung Capacity with a reward in hand right after a LOCK IN (every level back at zero, rewards still sized by the best show-off ever) leaves SHOW OFF about an hour and a half of HUSSing away, and HUSS Power only comes from show-offs. *Andrew named it on 2026-11-30; reproduced in the simulator that day ([[Playtest Log]]).* Fixed on `progression-fixes`, where the minimum follows the driven tank ([[Balancing]]); Andrew approved the fix on 2026-12-01 and it was pushed after his seven checks ([[Playtest Log]]); fixed on `main` when the branch is merged.

**The energy bar does not show where SHOW OFF opens.** With a tank bought far ahead of Lung Power, SHOW OFF can be ready while the bar looks nearly empty (on `progression-fixes`). SHOW OFF's own tab counts up to the minimum and then says what the show would pay, but nothing on the bar connects the two: with 12 of 639K the bar looks empty while SHOW OFF is lit. A mark on the bar at `derived.showMin` would help an ordinary tank and not this one, where it would sit at the bar's left end. A refusal there also says "at least 1%" when the real share is far below 1% (`Formulas.showMinPercent` rounds up to a whole per cent). *Seen in a Studio playtest, 2026-12-01.*

**Three or more players can pass energy round by cheering and never HUSS.** A cheer refills part of the cheerer's tank and a show-off needs a little more than one cheer, so two players cannot feed each other; three can: each shows off with the two cheers collected since their last turn. With the chain and the cheer bonus the simulator's model of those rules puts a ring of three at about 0.4 of normal play's HUSS Power per second at the end of a first run, 2 times it at the end of the fifth and 3.4 times at the end of the seventh. It was so before `progression-fixes` and is so on it, for tanks level with Lung Power; there the ring with tanks bought far ahead of Lung Power no longer pays. Whether cheering is meant to be that strong is Andrew's call. *From the cheer rules in `PartyService` and the simulator's `exploits` mode, 2026-11-30; never tried with real players.* See [[Balancing]].

**The cheer's refill and SHOW OFF's minimum on `progression-fixes` were not checked with two players.** The minimum was checked alone; the cheer's refill is one changed line, read and compiled, with no second player to cheer. *2026-11-30.*

**The first-session tutorial's HUSS step waits for a full tank,** so HUSS Power spent on Lung Capacity before the first show-off makes it longer: the RELEASE code's reward put into Lung Capacity with MAX buys eight levels, and the first fill is then about 275 plain HUSSes instead of 30. *From `HussService` and the simulator, 2026-11-30.* For the tutorial overhaul.

**Runs become very long several LOCK INs in.** About 149 minutes by the seventh run in the simulator, because the requirement grows faster than the multiplier. A third venue and training zone are the intended answer and are not part of the current phase. *From the simulator, 2026-11-23.* See [[Balancing]]. Projected run after run on 2026-11-30 ([[Playtest Log]]): 48, 30, 30, 33, 47 and 71 minutes, then two and a half hours, five and a half, and more than twelve; a full tank that takes 11 seconds to fill at the end of the first run takes 76 at the end of the seventh; the sixth and eighth runs bring no new ball or move, and the last three balls are never reached. A set of new ball and move prices was put to Andrew that day and waits for him ([[Decision Log]]).

**Rewards scale with the best show-off ever, including after a LOCK IN.** A daily reward or playtime gift claimed early in a new run is worth many of that run's early show-offs. It may be fine. *From the code.* Measured in the simulator on 2026-11-30: the first day's daily reward (one and a half best show-offs), claimed at the start of the second run and spent the reference player's way, brings that run's LOCK IN from about 30 minutes to about 10. Whether that is wanted is Andrew's call ([[Playtest Log]]).

**Standing on the stage and HUSSing there can beat walking to the training zone.** A HUSS off a training zone is worth less, but while a tank is small it fills in a few seconds anywhere, and the walk to the zone and back takes longer than the zone saves. In the game today that holds per loop early in a run: for the ordinary player of `economy` a loop on the stage takes about 13 seconds against 28 walking at the first minute, 19 against 25 at the tenth, the same at the twentieth, and walking wins after that, so a whole first run spent on the stage is slower (1h49m against 1h21m). Under the economy proposed on 2026-12-01, whose first run is short, staying on the stage wins the whole first run (6:52 against 9:15) and loses the runs after it. A HUSS off a zone worth a quarter removes the advantage in the simulator; that is an option next to the proposal, not part of it. *From the simulator (`economy camp`), 2026-12-01; not tried in the game.* See [[Balancing]].

**A tank takes longer and longer to fill several LOCK INs in.** Lung Capacity grows faster per level than Lung Power (`Formulas.capacity`, `Formulas.lungs`), so a full tank needs more HUSSing at every level and a loop late in the game is mostly HUSSing. For the ordinary player of `economy`, a full tank at the end of the first, fifth and eighth runs takes 12, 36 and 117 seconds in the game today, and 6, 56 and 117 seconds under the economy proposed on 2026-12-01. It is part of why runs become very long (above). *From the simulator (`economy lungs`), 2026-12-01.* See [[Balancing]].

**A sale has never been shown with a real product** (on `ui-polish-2`). The shop's sale presentation was seen only with the UI lab's stand-in ids and prices; Roblox has never been asked for a real price, because every pass and product still has id `0`. The classic STORE tab, open while a sale starts or ends or a price arrives, keeps what it showed until it is opened again (the Glaze SHOP rebuilds itself). *2026-11-30.* See [[HUD and Panels]].

**Auto HUSS is shown from the energy that arrives, not from a message of its own** (on `ui-polish-2`). The client takes a rise in energy, while the player is not HUSSing by hand and of no more than a second of Auto HUSS, to be Auto HUSS; a larger batch after a network stall is not shown, and while the player HUSSes by hand the automatic ones are not shown apart from theirs. *From the code, 2026-11-30.*

**The store sells nothing.** Game passes and developer products have id `0`, so they show as coming soon. Creating them is Andrew's call. *By design.*

**Parts of the UI were not redesigned in the overhaul:** the onboarding arrow and the intro card (new fonts and colours only), and the VENUES panel's cards, which keep their earlier layout drawn by the new kit. *2026-11-24.* See [[HUD and Panels]]. On `tutorial-overhaul` (2026-12-01) the arrow and the intro card are gone, replaced by the redesigned tutorial ([[First-Time Tutorial]]).

**Some UI text still contains emoji,** such as the venue cards' bonus pills and the nudge on a locked menu button. Emoji passed as icons are drawn as our icons; inside a sentence they are still emoji, which the [[UI Design System]] rules out. *From the code, 2026-11-24.*

**Floating HUSS text may sit lower than meant.** `Hud.luau` places it at the character's screen point minus the HUD's `AbsolutePosition`, which leaves out Roblox's top-bar inset, so the text lands about the inset's height lower than coded. Its offsets may have been tuned by eye around that. *Found while fixing the same offset in the UI lab, 2026-11-24; left as it is.*

**Layouts B (Dock) and C (Band) overlap other pieces when five boosts show:** their boosts sit mid-right, where the actions or the dock are, and Band's top row reaches the status. Both are kept from the first layout pass as references and are not maintained; the hybrid layouts and Rail are clear. *The lab's overlap check, 2026-11-24.* See [[UI Layout]].

**In the classic look, on a console, the notification dot on UPGRADES can touch a boost's timer.** Fixed in the Glaze look on `ui-overhaul-2` (the dot moves top-left and the boost fit counts it; [[Playtest Log]] 2026-11-25); the classic look is kept as it was. *First seen in the Glaze prototype's screenshots, 2026-11-25.* See [[UI Overhaul 2]].

**In the classic look, on a small phone (667 by 375), the energy bar ends close to SHOW OFF.** Fixed in the Glaze look on `ui-overhaul-2` (the bar gives up length until its outline clears SHOW OFF's); the classic look is kept as it was. *Same screenshots, 2026-11-25.* See [[UI Overhaul 2]].

**A banner shown while a window is open is drawn under it** (in the Glaze look the codes card now says the result itself). `Hud.banner` draws in the HUD's overlay layer (ZIndex 10), under the window's backdrop (ZIndex 30) in the same root, so CODE REDEEMED (and any other banner) is hidden behind the dimmed window if one is open; the toasts are not. In both looks: it was so before UI Overhaul 2. *Logged while redeeming from SETTINGS in Studio, 2026-11-25.*

**In the Glaze look, on a TV with four boosts, the boosts' timers end 2 design pixels above the bubble on UPGRADES,** under the right edge's clearance of 16 (nothing overlaps or is hidden; 16 above the tile itself). After the lead's shorter TV tiles; reported to him with the numbers rather than another rule. *Measured in Studio, 2026-11-25.* See [[UI Overhaul 2]].

**A toast is drawn under the Foil collection.** The server's refusal of a purchase (and any toast) appears at the top centre, in the HUD, under the window's backdrop and behind the collection's window. The collection shows a refused buy's message on its own comparison line instead. Whether the classic window hides toasts the same way was not checked. *Studio, 2026-11-25.* See [[UI Overhaul 2]].

**The tutorial's pointing hand is drawn over an open window.** During the first session's HUSS step the hand that points at HUSS (Onboarding, ZIndex 50 on the HUD's root) stays over the Basketballs window (seen in a `fresh` profile); it was so for the classic panels too. *Studio, 2026-11-25.*

**The stage marker's words are hidden by the HUD when a new player needs them.** From the court, with the camera where the game leaves it, SHOW OFF HERE over the party's stage is drawn behind the HUSS Power and title module at the top centre on a desktop; only its distance shows below it. On a phone the words fall over the court's own sign and the leaderboards. The marker is a BillboardGui, which draws under every ScreenGui; the same marker guides after the tutorial. The hoop's post also stands on the straight line from the spawn to the stage. *Studio stills on the `desktop` and `phone` presets, with the marker's AlwaysOnTop off for the capture, 2026-11-30.* See [[First-Time Tutorial]]. **On `tutorial-overhaul` (2026-12-01, not on `main`):** fixed on the branch. The marker is replaced by a chip drawn in the HUD's own layer and kept clear of every HUD piece, during the tutorial and for the reminders after it; it stayed on screen and clear walking in from three directions in scripted runs ([[Playtest Log]]). Still true on `main` and `showoff-advanced`.

**On a phone a new player's character is covered at the start.** The tutorial's hint, the training tray and the energy bar stand over the character, who is also unlit until the first HUSS. *Studio still, `phone` preset, 2026-11-30.* **On `tutorial-overhaul` (2026-12-01):** fixed on the branch: no hint line, the tray hidden until after the first show-off, the words docked beside their controls, and a light on him during the opening (it comes up slowly: below); nothing of the tutorial stood over the character's box in any phase on the phone presets ([[Playtest Log]]). Still true on `main` and `showoff-advanced`.

**The first session says things that do not fit.** The hint reads TAP ANYWHERE on a keyboard and a gamepad and never says the button can be held; the opening card cannot be ended from a gamepad (from the code). From the show-off threshold (`Config.SHOWOFF_MIN_FRACTION`) SHOW OFF's tab reads GO TO A STAGE while the hint still reads FILL THE BAR. On the walk to the party the training tray reads LEFT THE ZONE · BACK TO x1, a loss reported for following the instruction. The closing banner reads LOCKED IN., which already names the full training meter, a rank and the rebirth; the goal card, DAILY READY! and the TRAIN marker arrive with it in the same moment. There is no skip and no way to see the instructions again. *Studio, 2026-11-30 ([[Playtest Log]]).* See [[First-Time Tutorial]]. **On `tutorial-overhaul` (2026-12-01):** fixed on the branch for each of these: the HUSS words are for the input in use (TAP HUSS!, CLICK HUSS!, HUSS! on a gamepad); there is no opening card to end, and the player has control from the first frame; SHOW OFF's away tab is silent while the chip says GO SHOW OFF!, and the hint line is not used; the training tray says nothing during the first fill and walk; LOCKED IN. is gone, the end tag names the next title, and the menu, the goal card and REWARDS' note arrive with the first payout after the tutorial instead of with the end; SKIP TUTORIAL and HOW TO PLAY exist. Not fixed: the words still never say that HUSS can be held. Still true on `main` and `showoff-advanced`.

**In moves 1 to 3 the three HUSSes are filmed from the far shot.** The front view holds until the HUSS takes over (`frontUntil` in `cameraFor`), the far shot follows, and the close shot of the crowd HUSSing back begins after the move's last HUSS beat. After a first show-off the payout card then stands over the performer and the nearest of the crowd for as long as it holds. *The cuts of a Studio recording against the move's beats in `Shows/BasicCrossover.luau`, 2026-11-30.* See [[Show-Off Cinematics]], [[First-Time Tutorial]]. **On `tutorial-overhaul` (2026-12-01):** fixed on the branch for a player's first show-off only: its cuts come from the move's beats and the close shot holds all three HUSSes, and the first payout is no longer a card. Every other show-off of moves 1 to 3 is still filmed this way, there and on `main` and `showoff-advanced`.

**On `tutorial-overhaul` (2026-12-01, not on `main`), the tutorial prototype:**

- **A first show-off at the show-off minimum is small.** It inspires one of the party's crowd and pays less than the cheapest upgrade, so the tutorial leads round the loop twice before anything can be bought. Guiding from the minimum was Andrew's instruction; whether the first payoff should be bigger is an open question for him and the progression work ([[First-Time Tutorial]]). *The game's formulas and scripted runs, 2026-12-01.* **On `rc-firstshow` (2026-12-01):** answered by Andrew; the guidance now asks for a full tank, whose first show-off paid 43 against the minimum's 6 in scripted runs and bought the first upgrade at once. A player who goes early still gets the small one, then the loop to a full tank ([[Playtest Log]]).
- **After a quick HUSS the play camera is home while the opening's last line is still on screen,** and EXCEPT ME. touches the party's roof sign for about a second. *Recordings read as frames, 2026-12-01.*
- **On a lab replay of the opening the player's light takes most of the first second to come up,** so he is dim in the first frames. A real first join was not checked. *Studio, 2026-12-01.*
- **The corner of the gate's beam is inside the picture for about eight frames** early in the front shot of a first show-off. Every show-off of the shared camera has it, for longer. *Recordings read as frames, 2026-12-01.*
- **In the first show-off's close shot his pumping arm is mostly hidden by his back;** the ball shows beside him. *Recordings read as frames, 2026-12-01.*
- **On a phone an ordinary payout can still stand on the player.** Not changed by this work; the first payout was moved clear. *Phone preset, 2026-12-01.*
- **On a console the tutorial's HUSS hint shows the platform's R2 glyph** while the HUD's own key cap reads RT. *Console preset, 2026-12-01.*
- **In the classic look the SHOW dock and the HOW TO PLAY button each overlap a neighbour by a few pixels.** *Studio, 2026-12-01.*
- **The pad's pulse cannot be seen from the court:** the front wall and gate hide the pad. The chip carries GO SHOW OFF! until the pad comes into view; whether the pad should be marked from the court is open ([[First-Time Tutorial]]). *Studio, 2026-12-01.*

**In the Glaze look with a first-pass arrangement (`rail`, `dock`, `band`), the one "more" button reaches only one of REWARDS, SHOP and SETTINGS.** Those arrangements' menu is the classic one (a single "more" button), while Glaze gives each entry its own window. Lab-only: the game uses H1 Split. *From the Stage 1 review, 2026-11-25.* See [[UI Lab]].

**Nested CanvasGroups do not fade together.** A CanvasGroup inside another draws on its own: the outer group's transparency and corner clipping do not reach it (measured in Studio, 2026-11-25). The Foil collection fades each card's group with its view by hand (`applyAlpha`); anything new inside a card's group must do the same. *2026-11-25.* See [[UI Overhaul 2]].

**A look switch during a cinematic leaves a window open and bound.** `Panels.open` returns early while `Hud.cinematic` is set, so a look switched then rebuilds nothing and the open window stays with its bindings until it is closed. Only reachable from the lab (F6, `look`). *From the Stage 2 review, 2026-11-25.*

**In the classic look, a button's hover and a pop share one scale.** `Kit.pop` (a bubble arriving, an affordable buy) sets the button's scale and eases it back to 1, so a button under the pointer loses its hover growth (1.04) until the pointer leaves and comes back. Fixed in the Glaze look on `ui-overhaul-2` (a pop settles back to the hover's size); the classic look keeps it so that it stays as it was. *From the code, 2026-11-25.*

**The Glaze `hoop` icon's net reads busy with the sticker edge.** *Noted by the lead designer session on the atlas sheet (`assets/ui/build/atlas_glaze_sheet.png`), 2026-11-25.* See [[UI Design System]].

**A boost badge's full line needs a pointer or a tap.** With a gamepad only its icon, value and time can be read. *From the code, 2026-11-24.*

**A toast can still sit under a card:** one that arrives in the moment before the payout or unlock card opens is already on screen and stays under it until it fades. Banners and later toasts wait. *From the code, 2026-11-24.*

**A performer can still walk during a show-off,** and with the choreographed moves the planted feet would then slide. *From reading the code, 2026-11-24; not seen.* See [[Performed Animation]].

**The Ankle Breaker's floor rings washed over the lens** in the one in-game recording of it. They were made smaller afterwards; that has not been recorded again. *2026-11-24.*

**The Meteor Dunk is off screen for most of its length, on `main`.** There move 6 is still the procedural move: at the party the performer is on screen at the start and again for the HUSSes, and in between the camera shows a light pillar, the moon, the venue's sign and a wash; at OVERTIME the camera, kept inside the club, loses him as he goes up through the oculus. *Captures of real show-offs at both venues, 2026-11-29.* On `showoff-advanced` the rebuilt Meteor Dunk replaces it as the default since 2026-11-30 (approved by Andrew; [[Advanced Show-Offs]], [[Playtest Log]]); the old move is only the rollback there. Fixed when the branch is merged.

**The stage's light shaft stands between a low camera and a performer in the air above it,** at both venues (`StageBeam`). *Studio captures, 2026-11-29.* The rebuilt Meteor Dunk fades it for its flight (`WorldFX.showLights`); the shared camera's moves still have it.

**Studio's device emulator draws the 3D picture about 5% larger than the emulated screen,** because the 3D is rendered for the whole viewport panel. Framing judged in the emulator reads large. *Measured 2026-11-29; a real phone was not.* See [[Visual Verification]].

**A dev teleport to a venue pays its first-visit fee** like a real arrival, so a profile used for captures drifts unless it is reset afterwards. *2026-11-29.*

**ASCENSION's first cue raises an error when effects are switched off in the lab** (`VFX.pillar` returns nothing when `VFX.quiet` is set, and the cue then sets a property on it), **and the Galaxy Dribble's planets collapse at the shared impact fraction, not at a move's own impact time.** Neither shows in the game today. *Read from the code, 2026-11-29.*

**A character in dark clothes is hard to see at night** wherever the HUSS light is not on it: walking, standing, and for other players at a distance. *Seen in a Studio recording, 2026-11-24.*

**Nothing moves a face.** The meme's exhale is a face; ours is a body. See [[HUSS Animation]].

**The three pilots (moves 5, 7 and 8 behind their switches, on `showoff-advanced`) have these faults left,** from their builders' notes of 2026-11-30 ([[Advanced Show-Offs]], [[Playtest Log]]):
- *Tornado Handles:* the wind bed is one looped whoosh and sounds thin; with the effects the game ran at about 43 fps in one Studio measurement; a small step in his facing at the hand-over at both ends (the HUSS stance sits a few degrees off the clip's).
- *Galaxy Dribble, First Light (behind `galaxyFirstLight` since 2026-12-01):* from the low eye the moon landing reads as him lying in the air; in the swing shot he is under the aimed share of the picture and the background crowd stretches at the edges; the hands miss their targets by up to a quarter of a stud on the belt's low pushes and the palm look; the stars' orbit and births not judged frame by frame; at OVERTIME a club column at the picture's edge on one low frame.
- *ASCENSION, The Mirror Ball (behind `ascensionMirrorBall` since 2026-12-01):* on the shoulder the right arm passes into the ball's edge, and the press sweeps the ball across his head for two or three frames; the second apex is seen from behind mid-turn; on Andrew's avatar the surfer's soles sit a hair above the ball and the seat of the sit floats a little; the shins dip into the ball on the deepest squats; OVERTIME's "NO HUSSING INDOORS" sign was not checked (not in the venue dump).
- *All three:* the dance floor's own neon stays fairly bright while `ShowDim` darkens the party; nobody has judged them at full speed or heard them.

**SOLAR and GLORY (moves 7 and 8 behind `galaxyPilot` and `ascensionPilot`, on `showoff-advanced`) have these faults left,** from their builders' notes of 2026-12-01 ([[Advanced Show-Offs]], [[Playtest Log]]):
- *SOLAR:* at the lowest graphics quality the sun reads whiter than gold, and at the highest the corona is a little grey far out.
- *SOLAR:* the planets are small in the wide shot once the orbits have grown; the ringed giant is not always in it.
- *SOLAR:* OVERTIME's laser beams are not faded with the dark (only parts are).
- *SOLAR:* the re-entry was judged from stills chosen by eye, not from logged frame numbers.
- *GLORY:* at the lowest graphics quality the rays and the column barely register against the sky.
- *GLORY:* at the party at character sizes of about 1.5 the wings' span drops to about a quarter for a moment while he hangs (frame 74): a bulb of the front string is at their height. Full span at every beat at 1.0 and at the cap. A faster rise at large sizes would clear it; a glide under the string was tried and reverted.
- *SOLAR:* from the crowd's side the eclipse's disc sits over the top of his head at totality (he faces the cinematic's lens on the gate's side then).
- *GLORY:* at the lowest graphics quality the gold ball reads as a flat bright disc; its painted shadow band is too faint.
- *GLORY:* the column is a camera-facing band.
- *GLORY:* at the party at 1.0 the wings' span dips for a moment between beats; the party at 1.6 was not re-measured on the final clip.
- *GLORY:* the OVERTIME take's first two seconds are covered by the venue's unlock popup.
- *Both:* nobody has judged them at full speed or heard them; two players in one server not tested; no real device.

**SOLAR's dark ignores SHOW-OFF CINEMATICS.** With the setting off, SOLAR's dark and colour grade still apply to the performer's own picture, as the other pilots' `ShowDim` does. Left as it is on purpose after the code review. *From the code review, 2026-12-01.*

> [!question] Open question
> Should a show-off with SHOW-OFF CINEMATICS off still darken and grade the performer's own picture? Andrew's call.

**Flipping `ascensionMirrorBall` in the middle of a run re-routes the rest of that clip's events** to the other pilot's effects. Development only (a dev command in Studio). Left as it is after the code review, 2026-12-01.

**At `ShowDim`'s full level a performer can go black in a low-quality recording:** at a low graphics quality the engine drops point lights, so he and the crowd lose their light. SOLAR avoids it with a lower level and a fill of its own. *Studio recordings at Level01, 2026-12-01.*

**Every recording so far shows the lowest graphics quality.** Studio's play quality on the development PC is Level01 (the Studio setting, found on 2026-12-01; it was already so), so every recording made so far, of every move, has no bloom and few lights. One take each of SOLAR and GLORY was recorded at Level21 and the setting put back. Anything that glows has to be checked at both ends. See [[Animation Lab]].

**An asset fails to load at start:** `rbxassetid://203785492`, "Asset type does not match requested type", three times a session in the game and in the lab (*Studio output, 2026-11-24*), and still in the regression check of 2026-11-30. Two observations disagree on its cause: one entry recorded it as not traced; another, undated, attributed the same warning to the test account's avatar, not the game, and called it safe to ignore. Neither was confirmed: the cause is not settled.

**The lonely court loop does not load in a second build's place file.** `rbxassetid://114213622974713` (`MUSIC.court` in [Audio.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Audio.luau)): "Asset is not approved for the requester", in every session of a place file built from `ui-polish-2` and opened in its own Studio window beside the main one. The loop is silent unless the previous soundscape or the sound lab's court music is switched on ([[Venue Audio]]), so nothing is missing from what players hear by default. Not checked: whether the main place file logs it too, and why Roblox refuses it. *Studio output, 2026-12-01, [[Playtest Log]].*

**The game's defining sound is a stock effect.** See [[SFX and Music]].

**On a small phone the full HUSS comes close to SHOW OFF's tab.** While the tank is full HUSS grows a little (`Actions.HUSS_FULL.growTouch`); at the 667 by 375 preset the end of SHOW OFF's GO TO A STAGE tab comes within a few pixels of its edge. Not seen on a real phone. *Studio emulation, 2026-11-25.*

**On a phone in a training zone with the goal card and four boosts, the boosts end 3 to 6 design pixels above UPGRADES,** under the right edge's clearance of 16 (nothing overlaps; the `phone` and `phoneLarge` presets). The mobile pass does not change the right edge: the original phone layout measures the same. *Studio emulation, 2026-11-25.* See [[UI Layout]].

**The Glaze VENUES window's rows scroll sideways when they hold more than fit**, but nothing yet says there is more past the edge besides the scroll bar. *Studio, stand-in venues, 2026-11-25.*

**Standing on the stage still wins the first run** (`rc-economy`, 2026-12-01): the quarter outside a zone (`TOWN_HUSS_MULT`) is off for the launch because nothing on screen explains it, so the ordinary player who never leaves the stage reaches the first LOCK IN at 5:42 against 8:32 walking (simulator). To switch it on, first make it visible (the proposal's "x4 here" on the zones, the tutorial) and apply it in the HUD's Auto HUSS tab (`Hud`, `mobile.autoRate`), which ignores it. *Simulator and code, 2026-12-01.* See [[Balancing]].

**The cheer's one refill between show-offs was not checked with two real players** (`rc-economy`, 2026-12-01): the rule is read from the code and was simulated, never played. *2026-12-01.*

**Two titles now come a run before the item they were placed with** (`rc-economy`, 2026-12-01). The title thresholds were fitted to the proposal's runs; with Lung Power at 1.10 and the requirements re-fitted, the ordinary player reaches Ascended at 1h19m (run 4), before ASCENSION (1h38m, run 5), and HUSS GOD at 3h20m (run 7), before Pure HUSS (3h59m, run 8). The other four stay where the proposal put them. *Simulator, 2026-12-01.*

**Nothing names what the next LOCK IN opens** besides the locked items' "LOCK IN n" in BALLS and MOVES: the LOCK IN window and the goal card say nothing of the new tier (decision 11 of the economy proposal, left for later). *2026-12-01.*

**A profile that already owns a ball or move above its tier keeps it.** The tier is checked only when buying the next one. No saved profiles outside Studio are known. *From the code, 2026-12-01.*

**The release test's fixes leave three small compromises** (`rc-fixes`, 2026-12-01; [[HUD and Panels]]). On a phone, VENUES draws OPEN TO EVERYONE at 13 beside YOU ARE HERE, under the phone windows' smallest type size of 15 (`Glaze.COMPACT_MIN`): at 15 both words cannot fit side by side. On a tablet, NEXT GOAL: LOCK IN stands beside the whole menu rather than the LOCK IN button, which has no free side there. On a phone's MOVES at a complete collection the HUSS Power wallet is hidden to make room for COMPLETE. *Studio, lab presets, 2026-12-01 ([[Playtest Log]]).*

**More than three announcements held for a window still lose the oldest** (`WINDOW_KEEP` in Notifications): in the window test of 2026-12-01 a NEW BASKETBALL banner queued behind REWARDS was dropped on closing. As designed in November; the client's own (LOCK IN READY!) are kept. *Studio, 2026-12-01.*

## In the tooling

**`tools/lab/sight.py` can pick the previous frame's camera from a keys file.** A key time rounded to five decimals can fall just after its frame, so that frame is checked with the camera before it. Found by two agents in the concept round of 2026-11-30, who wrote exact frame times in their own keys files; the tool itself is unchanged. *2026-11-30.*

**A Studio recording stops at thirty seconds.** Plan takes to fit. See [[Animation Lab]].

**Dev commands in a Studio session with API access write the real profile.** The data service uses its in-memory stand-in only when DataStores are unavailable; in a place with Studio API access turned on, `scenario`, `lockin`, `power` and the rest change the developer's real saved progress. The lab has always been run without API access. *Code reading, 2026-11-25.*

**The lab's `late` and `max` presets cannot refill their tank.** Their upgrade levels are far beyond what their HUSS Power could have bought, and a tank gets slower to fill with every level: in `late` a full tank is worth about 160 thousand plain HUSSes and in `max` about 198 million, so after one show-off SHOW OFF cannot be reached again by HUSSing. Use `server energy 1`. They are states for looking at the interface, not for judging how the game plays; the rule for SHOW OFF's minimum on `progression-fixes` does not change them, because their Lung Capacity is not ahead of their Lung Power. *From the simulator's `trap` mode, 2026-11-30.*

**An `execute_luau` call that ends during a show-off breaks that show-off's camera.** Studio's assistant plugin notices that the camera type changed while the call ran (the cinematic made it Scriptable) and sets it back to Custom, with a line in the console saying so. Keep such calls short of a show-off, or let them end before one starts. *Seen in a Studio playtest, 2026-12-01.*

**UI lab stills lose the right edge.** A recording (1408 by 560 for a 1421 by 574 viewport) cut by `tools/uilab/stills.py` lost about 10 pixels on the right with a device rectangle and `--viewport 1421:574`, and full frames of the widest presets lose the edge too: use `screen_capture` for the `wide` and `off` presets. Not traced further. *2026-11-25.* See [[UI Lab]].

**Studio's `user_mouse_input` leaves out the top-bar inset.** Its coordinates are the viewport's without the 58-pixel inset that the lab adds to `AbsolutePosition`, so a pointer aimed at a lab position lands that much lower. *2026-11-25.* See [[UI Lab]].

**`dev.ps1 cycle` closes every Studio window named for the place,** from any folder, without saving. Intended for the main checkout; dangerous if a second clone is open on the same machine. See [[Build and Tooling]].

**Studio captures leave things out:** Roblox's own interface and always-on-top markers. See [[Visual Verification]].

**A Studio recording is black behind the HUD if the 3D view is not the active tab,** or if the viewport is showing the server. Opening a script does both, and so does a single click on a source link in the Output window. *Lost several recordings to it on 2026-11-23.* How to check and recover is in [[Visual Verification]].

**Studio's MCP `execute_luau` needs to be told where to run.** It failed in earlier assistant sessions with "datamodel_type is required"; given the Studio instance and the data model (edit, client or server) it works, and was used throughout the animation work. The dev link and `tools/studio-mcp.js` remain the alternatives. *2026-11-23.*

**The local project folder is still named `WaveSurvival`** on the main development PC, from the starter kit. The repository and the place are named `HussHussHuss`. Cosmetic.

## Not issues, but easy to mistake for them

- A warning that DataStores are unavailable, and "TEST SESSION - NOT SAVED" in the HUD, are expected in an unpublished place.
- Studio asking whether to save when it closes: choose Don't Save. The place is a build artifact.

## Related

- [[Verification Status]]
- [[Polish Backlog]]
