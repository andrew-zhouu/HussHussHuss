---
area: references
status: reference
updated: 2026-11-24
---
# UI Layout Research

Layout research for the HUD overhaul, done on 2026-11-24: where things go, how big they are, how they group, and how that changes by device. The look is settled in [[UI Design System]]; this note covers layout only. How each thing is known:

- **Roblox docs:** the Creator Hub pages under Sources, read in their Markdown form.
- **DevForum:** three threads read in the built-in browser, one of them by a Roblox staff designer.
- **Measurements:** YouTube's automatic video stills (`i.ytimg.com/vi/<id>/maxres1.jpg` to `maxres3.jpg`, 1280 by 720, taken about a quarter, half and three quarters into a video), viewed in the built-in browser at about 480 px wide and measured by eye. Treat every figure as plus or minus 2 points. Nothing was downloaded or saved.
- **Our HUD:** sizes come from the brief for this research (a 1280 by 720 design space scaled to the screen), not from re-reading `Hud.luau`.

## Summary

1. **The HUD hugs the edges; the centre belongs to the game.** Roblox's staff designer defines the HUD as UI placed "around the edge of the screen". In every measured frame the persistent HUD sat in the outer 10 to 15% of each side, about 1 to 2% in from the edge on PC. Only contextual UI (a match bar, a "GO!", a fishing meter) entered the middle. *Staff post; frames.*
2. **Size, colour and space set the hierarchy, used sparingly.** Larger reads as more important, vivid colour marks crucial elements and muted colour the rest, padding draws the eye, grouped elements read as related, and the docs warn that too many bright or moving elements confuse. *Docs: UI and UX design.*
3. **Show what matters now and swap controls by context.** The docs' examples swap buttons with ball possession, hide secondary buttons behind one button, and show a custom button only near a door or chest. *Docs: UI and UX design; Position and size.*
4. **Frequent actions go where the thumbs already are.** Most phone players keep the left thumb on the thumbstick and the right on the jump button. Roblox's own example places a custom button 20 px left of the jump button at 80% of its size. A button 40% down from the top is reachable on a phone but almost unreachable on a tablet. *Docs: Position and size.*
5. **Keep the default-control corners clear.** The default controls occupy parts of the bottom-left and bottom-right corners: no important information or buttons there, and nothing at all in the thumbstick zone. *Docs: Position and size; Micamaster100's tutorial.*
6. **Navigation is secondary: smaller, grouped at one edge, collapsible on small screens.** Reference menu buttons measure about 7 to 8% of screen height on PC and 10 to 14% on a phone. The adaptive design guide moves less important buttons into a collapsible menu on small screens. *Frames; [[UI Store Research]]; docs: Adaptive design.*
7. **Counters sit top centre, often in the top-bar row.** Arm Wrestle Simulator and Muscle Legends put currency pills of about 5 to 6% of height at top centre, level with Roblox's own buttons. `ScreenInsets.TopbarSafeInsets` exists for that strip. *Frames; docs: On-screen containers.*
8. **Roblox's own UI and the device's cutouts come first.** The top bar is "an offset height size of 36" and expands as needed (staff post, July 2024); chat and the leaderboard open in their own areas; `CoreUISafeInsets`, the default, is the recommended setting for interactive UI. *Staff post; docs: On-screen containers.*
9. **Size by device class, not one uniform scale.** Roblox sorts screens into Small (phones, tablets), Medium (monitors) and Large (TVs), and its touch controls grow from 70 to 120 px when the short side passes 500 px. The staff designer recommends designing for mobile first. Our arithmetic, not a source: a phone at 30 cm and a 55-inch TV at 2.7 m each fill about 25 to 28 degrees of view, a 24-inch monitor at 60 cm about 48, so phone and TV need roughly twice the relative size desktop does. *Docs: GuiService, Cross-platform; staff post; DevForum code quotes.*
10. **Every action works on every input, and key actions get direct bindings.** Everything must be reachable by gamepad, keyboard and touch; on console key actions must be a few moves away at most, with shortcuts for essential ones; prompts follow the active input. *Docs: Adaptive design, Console guidelines, Cross-platform.*
11. **Legibility over busy scenes comes from containers and contrast.** Put a coloured shape behind labels, pick colours that contrast with the background, avoid thin or decorative fonts, and check text on the smallest device. *Docs: UI and UX design, Adaptive design.*
12. **An objective is feedback plus one next step.** The docs' feedback example is a progress bar that fills as quest objectives complete; the staff post lists toasts for quest progress. The reference games keep quests as one icon or tile at the right edge and timers as small pills. *Docs; staff post; frames.*

## Measurements

Size is a percentage of the visible screen height unless it says width. "Frame" is YouTube's automatic still number.

| Game | Platform | Element | Size | Position | Arrangement | Source |
| --- | --- | --- | --- | --- | --- | --- |
| Grow a Garden | PC | Teleport buttons: Seeds, Garden, Sell | 5 to 6 tall; each 13 to 15% of width | Top centre, 8 to 14% down | Row of 3 labelled pills | [frame 2](https://www.youtube.com/watch?v=2FMF8TiGmQY) |
| Grow a Garden | PC | Hotbar; money | 5 to 6 per slot; text about 4 | Bottom centre; bottom-left | Row of 10; single | same frame |
| Grow a Garden | Phone | Top-bar row (Roblox's buttons and the game's) | Buttons about 10; the row ends about 13 down | Top-left | Row of 6 round buttons | [frames 2, 3](https://www.youtube.com/watch?v=WEIbDHpdXjc) |
| Grow a Garden | Phone | Teleport pills; hotbar | About 5; about 15 per slot | Top centre, 17 to 22% down; bottom centre | Row of 3; row of 3 | same frames |
| Grow a Garden | Phone | Roblox jump button; thumbstick ring at rest | About 16; about 10 | Bottom-right corner; bottom-left, 70 to 80% down | Single each | same frames |
| Arm Wrestle Simulator | PC | Currency pills: trophies and three strengths | 5 to 6, plus a label line | Top centre, 2 to 8% down, spanning 60% of width | Row of 4 | [frame 2](https://www.youtube.com/watch?v=-JCZ0elGyq8), [frame 2](https://www.youtube.com/watch?v=LMUlMSxvD7c) |
| Arm Wrestle Simulator | PC | Menu: Store, Arms, Pets, Rebirth, Trails, VIP, Trade, Quest | Icon about 7, pitch about 10 | Left edge, 30 to 70% down | 2-column grid, small label under each | same frames |
| Arm Wrestle Simulator | PC | Auto Train, Auto Fight, gift timer, Event, Quests | Pills 4 to 5; icons about 7 | Right edge, 40 to 72% down | Stacked cluster | same frames |
| Arm Wrestle Simulator | PC | Match tug bar; "GO!" (both contextual) | About 9 tall and 33% of width; about 20 | Bottom centre; centre | Single, with an Auto Click pill beside the bar | same frames |
| Muscle Legends | PC | Strength and gem pills, Auto Lift toggle | About 6 | Top centre, in the top-bar row | Row of 4 | [frame 1](https://www.youtube.com/watch?v=z27_2RbZ-kI) |
| Muscle Legends | PC | Menu tiles: Offer, Claim, Codes, Packs, Fortune, Quests, Moves | 8 to 10 each; the column spans about 65 | Right edge, 6 to 71% down | One column of labelled tiles | same frame |
| Pet Simulator 99 | PC | Coin and diamond counters; fishing meter (contextual) | About 5; about 60 tall | Left edge, 44 to 54% down; right of centre | Stacked pair; two vertical bars | [frame 2](https://www.youtube.com/watch?v=N9rEQ4XeTO8) |
| Pet Simulator X | Phone, 2340 by 1080 | Menu buttons; utility buttons; open panel | 10 to 14; about 9; about 66 | Right column; left; left of centre | Column | [[UI Store Research]] |
| Gym League | PC | Nothing measurable | | | Frames 2 and 3 showed almost no HUD | [video](https://www.youtube.com/watch?v=DdtJluw2Qg4) |
| Roblox default | Phone, short side 500 px or less | Jump button, 70 px | 16 to 19 on a 360 to 430 px tall phone | 25 px from the right, 20 px from the bottom | Single | DevForum code quotes |
| Roblox default | Tablet, short side over 500 px | Jump button, 120 px | 12 to 16 on a 744 to 1024 px tall tablet | 50 px from the right, 90 px from the bottom | Single | DevForum code quotes |
| HUSS today | 1280 by 720 design, scaled | HUSS; one menu button; the menu block | About 22; about 13; about 40 tall | Bottom-right; mid-left on desktop, top-left on phones | Single; 2 by 3 or 3 by 2 | The brief for this research |

No PC frame shows a big tap button. The repeated action is a click anywhere (Arm Wrestle Simulator just says "Start Tapping!"), and the HUD offers Auto Train, Auto Fight, Auto Click or Auto Lift toggles instead. Grow a Garden shows almost nothing besides three teleport pills and a hotbar. Our menu buttons are about 13% of height against the 7 to 8% the PC references use, and our HUSS button is larger than Roblox's own phone jump button.

## Devices

**Phone.** Display class `Small`. Roblox's touch controls treat a short side of 500 px or less as small.
- **Jump button:** 70 px at `UDim2.new(1, -95, 1, -90)`, so 25 px from the right edge and 20 px from the bottom. This is Roblox's `TouchJump` logic as quoted in Micamaster100's tutorial and in Wrathsong's bug report (2024, marked Fixed). One Grow a Garden phone capture measured it at about 16% of height.
- **Thumbstick:** the default dynamic thumbstick appears where the left thumb lands in the lower-left area. Its resting ring measured about 10% of height, 70 to 80% down, in the same capture.
- **Top bar:** 36 px tall per the July 2024 staff post. In the phone capture the row of top buttons reaches about 13% down, which on that screen is nearer 58 px than 36, so the current bar may be taller. `GuiService.TopbarInset` gives the free strip right of Roblox's buttons.
- **Cutouts:** the Dynamic Island sits left or right depending on how the phone is held. `DeviceSafeInsets` avoids cutouts only; `CoreUISafeInsets` avoids cutouts and the top-bar buttons.
- **Touch targets:** the Roblox pages read give no minimum. Apple's 44 by 44 points and Google's 48 by 48 dp are the usual platform minimums (general knowledge, not re-read); 44 px is 10 to 12% of a phone's height. Roblox's smallest default touch control is the 70 px jump button.
- **Detecting touch:** `UserInputService.PreferredInput` reports the current main input and updates when the player switches. Micamaster100 warns that `TouchEnabled` is also true on touchscreen PCs.

**Tablet.** Also `Small` by display class, but past 500 px Roblox's controls use the large preset: a 120 px jump button at `UDim2.new(1, -170, 1, -210)`, 50 px from the right and 90 px from the bottom. That line was read in the tutorial's copy of the code, not in Roblox's file. Reach shrinks (the docs' 40% example), so frequent actions belong low, on the thumbs' arcs.

**Desktop.** Display class `Medium`. The mouse is precise, so relative sizes can be smallest here. Every action needs a keyboard shortcut, and labels should show the key (Adaptive design). Players can open chat and the leaderboard at any time, and the staff post asks designers to keep clear of where they appear; its picture was not read. In the Roblox client chat opens top-left and the player list top-right: general knowledge, not checked in Studio.

**Console and TV.** Display class `Large`, "most TVs or larger". Detect it with `GuiService.ViewportDisplaySize`; the GuiService page says not to use `IsTenFootInterface` to tell whether a player is on console.
- Players sit 8 to 10 feet away. Build for lower resolutions first, keep important UI inside the TV-safe area (no margin given), and scroll rather than crowd.
- Navigation uses four directions, select and back. Roblox provides directional selection and a virtual cursor out of the box. `AutoSelectGuiEnabled` lets the gamepad's Select button pick a GUI, `GuiService:Select(parent)` focuses the child with the lowest `SelectionOrder`, and `AddSelectionParent` limits navigation to one group.
- Key actions a few moves away at most, plus shortcuts for essential actions; glyphs from `UserInputService:GetImageForKeyCode` or `InputActionLabel`; a sound on selection; haptics for big moments; the chat window off on console. *Console guidelines; GuiService.*

**Building it.** Scale rather than Offset, with `UIAspectRatioConstraint` and `UISizeConstraint` where needed and `UICorner` radii in Scale (staff post). `UITextSizeConstraint` keeps text legible from phones to 4K TVs (Cross-platform). `UIListLayout` flex adds `Wraps`, `HorizontalFlex` and `VerticalFlex` to spread spare space, `ItemLineAlignment` Stretch, and `UIFlexItem.FlexMode` (Fill, Grow, Shrink, Custom); `Padding` sets the gap between items and `UIPadding` the outer margin. Flex has a small performance cost, and a grid suits strict alignment both ways (List and flex layouts). The Style Editor swaps size tokens with queries such as `@ViewportDisplaySizeSmall` and `@PreferredInputTouch` (Cross-platform); our code-built kit can do the same with tokens per class.

## What this means for HUSS

> [!tip] Idea
> - **Navigation too dominant: shrink and quiet it.** Menu buttons from about 13% of height to about 8% on desktop and 11 to 12% on touch and TV, never under 44 px on touch. Icon first, a one-word label, a muted base colour; saturated colour is kept for HUSS and SHOW OFF. One group at one edge: a single left-edge column on desktop, the top-left block under the top bar on phones, with a "More" button for the least-used items on small screens.
> - **HUSS and SHOW OFF as the two anchors.** One action cluster at bottom-right on every device, so the hand learns it once. HUSS is the largest control on screen: about 18 to 20% of height on phones, 14 to 16% on tablets and desktop. SHOW OFF is about 75 to 80% of HUSS, up and to the left of it on the thumb's arc, with a gap of 2 to 3% of height.
> - **SHOW OFF presentation.** Show it only where it can be used, on a stage, as the docs do with the door-and-chest button. One word, no sentence. Readiness lives on the button: energy becomes a ring that fills around it, greyed with the ring part-filled while not ready, and one pulse when it becomes ready.
> - **Objective indicator.** One slim line under the HUSS Power counter and rank bar: venue icon, short label, progress bar. Detail on tap or hover, progress changes as brief toasts. This frees the top-right, where the desktop player list opens.
> - **Crowding over the night scene.** Persistent HUD stays in edge bands of 10 to 15% of each side, about 2% in from the edge on desktop and at least the safe inset plus 3% on touch; the centre stays clear for the performer and the crowd. Every group sits on a solid outlined container, never bare text on the scene. Boost chips fold into one chip with a count.
> - **Energy bar and training strip.** If energy only gates SHOW OFF, its bar can become SHOW OFF's ring and free the bottom centre. The training-zone strip shows only inside a training zone.
> - **Device tiers.** Replace the one uniform 720p scale with size tokens per `ViewportDisplaySize` and `PreferredInput`, `UISizeConstraint` minimums for touch targets and `UITextSizeConstraint` for text, switching at Roblox's 500 px line so our buttons and the default controls change together.
> - **Safe areas.** A code search shows `Hud.luau` sets `IgnoreGuiInset = true` and probes `DeviceSafeInsets` (not studied further), so clearing the top bar is our code's job. Check the top-centre counter and the phone menu against `GuiService.TopbarInset`; on desktop the counter could sit in the top-bar row as the references do.
> - **Console.** HUSS and SHOW OFF get gamepad buttons with glyphs rather than focus stops. The menu opens from one button into a selection group with a sensible `SelectionOrder`. Chat window off, haptics on SHOW OFF.

> [!question] Open question
> On phones the HUSS button and Roblox's jump button share the bottom-right corner. Do players need to jump while performing? If not, the jump button could hide during play and HUSS take the corner; if they do, HUSS sits left of it as in Roblox's example. A gameplay decision for Andrew.

> [!warning] Unverified
> - The current top bar height: 36 px is from July 2024 and the docs give no number; one phone capture suggests a taller bar.
> - The classic thumbstick's size and the dynamic thumbstick's touch area: no page read this session gives them.
> - A TV-safe margin: Roblox gives none. About 5% per edge is a common TV convention, assumed here.
> - Apple's and Google's touch minimums, quoted from general knowledge.
> - Pet Simulator 99 frames were partly covered by a face camera, the Gym League frames showed almost no HUD, and Bee Swarm Simulator and Fisch were not measured. Platforms in the table are judged from the frames.
> - Whether our game keeps Roblox's chat window and player list on.

## Hybrid layout pass: progression, objectives and boosts

A second, thinner pass on six questions for the hybrid layout (secondary 2 by 3 grid left, progression stack right, goal card and boosts top right). Method: web search and page reads only. No screenshot or video could be viewed this time, so nothing here is measured; every claim is text from a page, and the sources are mostly guides, not Roblox or the studios. The earlier pass's frame measurements (Arm Wrestle Simulator's 2-column menu grid at about 7% icons, Muscle Legends' column of labelled tiles) remain the only size evidence.

**Spend buttons versus occasional menus**
- No source compares them directly. Roblox's guidance gives the tools: size and proximity separate groups (Tower Defense Simulator keeps Daily Tower Skins and Daily Crates apart by size and distance), and colour marks the crucial items. *Docs: UI and UX design.*
- A developer write-up ranks by position: the most-used action at bottom centre, secondary actions such as inventory and upgrades at bottom right, settings and close at top right where they are rarely hit by accident, navigation tabs at top left. It covers mobile only. *mattqdev blog.* Inference: this agrees with putting spend buttons low on the right and settings away from the thumb, but it puts the main action at bottom centre, not bottom right.
- Open question: whether top games make spend buttons larger or more colourful than settings. Not found in text; needs frames.

**Progressive disclosure**
- Roblox says the UI can show only what matters in context and swap buttons by situation; its example reveals secondary buttons only after Items is selected. It also lists a lock icon as a convention for locked features. *Docs: UI and UX design.*
- A simulator write-up (Brawl Stars Pet Simulator, 3.2 million visits, taken down for a DMCA claim, so unverifiable now) describes staged reveal: the coin counter and hatch button first, the pet inventory icon after the first hatch, trading after five hatches, with a glow, pulsing outline and arrow on the first action. *mattqdev blog.* One developer's account, not a survey of top games.
- Inference for us: an empty top right for new players is consistent with this. A new player sees the main currency, HUSS and the first spend button; the goal card, secondary grid items and boosts appear when they have something to say.
- Open question: whether Muscle Legends, Arm Wrestle Simulator or Pet Simulator 99 hide menu buttons for new players. Not checked.

**Objectives and boost timers**
- Bee Swarm Simulator's wiki says passive ability icons sit above the hotbar on PC and beside it at bottom right on mobile, carry a counter, and show cooldowns as pale red countdown numbers. A third-party guide says active effects show at the top of the screen and reveal their effect and time left on hover. *Bee Swarm wiki; thenerdstash and itemlevel guides (not fetched in full).* Pattern: a row of small icons with the timer on the icon, detail on hover.
- Pet Simulator 99 guides describe potions queueing first in, first out when the same type is drunk again, which means a boost row can hold one chip per type with a queue behind it. They do not say where the timers sit. *bloxodes and ofzenandcomputing guides.*
- Roblox's only objective example is a progress bar filling as objectives complete. It says nothing on timers. *Docs: UI and UX design.*
- Open questions: stacking order and overflow of boosts in PS99 and Muscle Legends, and where their quest tracker sits.

**Notification on a menu button**
- No source found on count bubbles, "!" or glow for a menu button. Only the general game-design convention (a badge beside a button or tab draws attention to new items) and the glow-and-arrow cue above. *Practical Game Design book excerpt; mattqdev blog.* Roblox's own Experience Controls moved the in-game menu into a hamburger beside the Roblox menu and tells creators to use `TopbarSafeInsets`. *DevForum: Updated Experience Controls.*

**Desktop versus mobile; distance between main and secondary action**
- Only the Bee Swarm placement change above and the mobile-only write-up. No source gives a gap between a main button and a secondary action beyond the 2 to 3% already in the note. Open question.

> [!warning] Unverified
> This pass found no screenshot evidence for any layout claim and no source for badge design. Treat it as pointers for a frame study, not as measurements.

## Sources

- Roblox docs: [UI and UX design](https://create.roblox.com/docs/production/game-design/ui-ux-design), [Position and size UI objects](https://create.roblox.com/docs/ui/position-and-size), [Cross-platform development](https://create.roblox.com/docs/projects/cross-platform), [Adaptive design guidelines](https://create.roblox.com/docs/production/publishing/adaptive-design), [Console development guidelines](https://create.roblox.com/docs/production/publishing/console-guidelines), [On-screen UI containers](https://create.roblox.com/docs/ui/on-screen-containers), [GuiService](https://create.roblox.com/docs/reference/engine/classes/GuiService), [List and flex layouts](https://create.roblox.com/docs/ui/list-flex-layouts), [Mobile input](https://create.roblox.com/docs/input/mobile) (no touch-control geometry in it).
- DevForum: [Designing UI - Tips and Best Practices](https://devforum.roblox.com/t/designing-ui-tips-and-best-practices/3074034) by uiuxartist, Roblox Staff, Engine UI team, 2024-07-17; [The Correct Way to Design Mobile Buttons](https://devforum.roblox.com/t/the-correct-way-to-design-mobile-buttons/2494558) by Micamaster100, 2023-07-29; [Jump Button and Thumbstick sized & positioned wrong in mobile emulator](https://devforum.roblox.com/t/jump-button-and-thumbstick-sized-positioned-wrong-in-mobile-emulator/2861222) by Wrathsong, 2024-03-01.
- Hybrid pass: [How to make good Roblox games with UX](https://mattqdev.github.io/blog/how-to-make-good-roblox-games-with-ux) (mattqdev, undated); [Bee Swarm Simulator Wiki: Passive Abilities](https://bee-swarm-simulator.fandom.com/wiki/Passive_Abilities) (read through search excerpt; page fetch refused); [Bee Swarm buffs guide](https://itemlevel.net/bee-swarm-simulator-all-new-buffs-complete-guide-how-to-use-them); [Pet Simulator 99 potions](https://bloxodes.com/wiki/pet-simulator-99/potions); [How to use potions in Pet Simulator 99](https://www.ofzenandcomputing.com/how-to-use-potions-in-pet-simulator-99/); DevForum [Updated Experience Controls Now Live](https://devforum.roblox.com/t/updated-experience-controls-now-live); [Consider using notification badges](https://www.safaribooksonline.com/library/view/practical-game-design/9781787121799/94e6daaf-9117-43db-ab7f-a70212e77fa8.xhtml).
- Video stills: the YouTube links in the Measurements table.

## Related

- [[UI Store Research]]
- [[UI Design System]]
