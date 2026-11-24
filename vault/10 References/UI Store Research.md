---
area: references
status: reference
updated: 2026-11-24
---
# UI Store Research

Creator Store and simulator research for the UI overhaul, done on 2026-11-24 in the built-in browser. Sources: store pages, the store's public item-details endpoint (`apis.roblox.com/toolbox-service/v1/items/details?assetIds=...`, which returns creator, price, script count and preview images), experience pages, and in-game captures on fan wikis. Nothing was bought, inserted, downloaded or favourited, so every judgement below comes from store images and text, not from opening an asset in Studio. Prices and votes are as listed on that day. Earlier references are in [[UI References]]; how our UI is built today is in [[UI System]].

## Summary

> [!tip] Idea
> 1. **Keep building our own kit in code**, and add art only where code cannot do it: illustrated icons and a few 9-slice panel and button images. No kit fits the HUSS identity well enough to drop in, and several are dark, "brainrot"-themed or script-heavy.
> 2. **Icons are the gap worth filling first.** The closest match to the target is the Essential Icon Pack (thick dark outlines, glossy highlights, a coin, gem, dumbbell, flame and lightning). Lukami_th's x300 pack is the broader, consistent alternative. DevJoob's free Simulator Icon Pack is the best-rated free set but needs a look in Studio first.
> 3. **Display fonts are already available.** FredokaOne and LuckiestGuy are built into Roblox. The store's Fonts category adds chunky families such as Londrina Solid, Bungee Inline, Bungee Shade and Irish Grover. Fredoka, Lilita One, Titan One and Bungee (regular) are not in it.
> 4. **Study, don't buy, the kits.** Best to study: Lukami_th's Simulator UI Kit (bright, chunky, no scripts), the Cartoon Blocky UI Kit (a button system with four states), and Falkovitch's frame-only HUD and Shop (built the way ours is).
> 5. **Tooling:** UI Labs or Hoarcekat to preview UI pieces in isolation, AutoScale Lite to check scaling, and a GUI-to-Luau converter if mock-ups are made in Studio. Avoid the paid "Pro+" lookalikes.

> [!question] Open question
> Buying any asset (Essential Icon Pack, Lukami_th's packs, Interface Tools, Codify) needs Andrew's approval. Anything containing scripts should be opened in an isolated test place and read before it goes near the game.

## Shortlist

The three starting points come first. "Scripts" is what the store reports ("Contains Scripts" and script count). Terms are quoted only where the page states them; Creator Store assets are otherwise used under Roblox's terms.

| Name | Type | Cost | Use and credit terms | Scripts | Strengths | Weaknesses | Verdict |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [Simulator GUI Pack](https://create.roblox.com/store/asset/139192084980379/Simulator-GUI-Pack) by Vexyron_PluginDev | Model, UI | $2.99 | None stated | Yes, 1, though the description says it has none | Rebirth, daily and playtime rewards, index, progress bars; red close buttons; illustrated side buttons. 91%, 20+ votes | Dark grey studded panels; "brainrot" content (Dragon Cannelloni); bottom row has emoji-style icons and a Discord logo | Avoid |
| [UXR Stud UI Pack](https://create.roblox.com/store/asset/124454018303868/UXR-Stud-UI-Pack) by siracozmen01 | Model, UI | $49.99 | None stated | Yes, 1 | 45+ screens (shops, rewards, ad rewards, spin, trades, codes, settings) plus 3D world boards; studded colour headers; full HUD with currency and boosts | Expensive; dark panel bodies; brainrot placeholder names; 1 review | Reference only |
| [Game UI Icon Pack 25 Free](https://create.roblox.com/store/asset/120805418386773/Game-UI-Icon-Pack-25-Icons-Free) by Asprekt | Model: 25 Decals and ImageLabels | Free | None on this page. The paid 125 and 365-icon versions say "use and modify in your experiences; please don't redistribute or re-upload as-is" | Yes, 1 (the description mentions an optional preview gallery) | Saturated, transparent backgrounds | Glossy soft-3D look with thin outlines; generic utility icons (search, filter, save, mail); no currency or sport icons | Reference only |
| [Essential Icon Pack](https://create.roblox.com/store/asset/105385344519495) by Itz_FloppyFish | Model, icons | $2.99 | "Do not re-upload, resell or redistribute the icons." States "Hand-made by Magma, no AI" | Yes, 1 | Closest to the target: thick dark outlines, glossy highlights; 34 icons in outlined and plain versions, incl. coin, gem, dumbbell, flame, lightning, clover, potion | Small set; published 2026-11-22, no votes yet | Use candidate |
| [Simulator Icon Pack](https://create.roblox.com/store/asset/99176447965360) by DevJoob | Model, 125 icons | Free | None stated | No | Best-rated icon pack seen (392 up, 8 down); menus, arrows, trails | Thumbnail is a small Studio screenshot; looks flatter and lighter than the target | Reference only until seen in Studio |
| [Icon Pack x300 Coins Gems Boosts](https://create.roblox.com/store/asset/83873119387872) by Lukami_th | Model, 300 icons | $3.99 | None stated | No | 512 px transparent; 30 currency icons; one consistent hard-shaded style | Medium outline weight; new, no votes | Use candidate |
| [Stylized UI Icons 120](https://create.roblox.com/store/asset/90136680744587) by Lukami_th | Model, 120 icons | $4.99 | None stated | No | Clean settings and utility glyphs at 512 px | Plain; suits menus more than rewards | Reference only |
| [Simulator UI Kit Coins Rebirth Shop](https://create.roblox.com/store/asset/83954948658149) by Lukami_th | Model, UI | $4.99 | None stated | No | Bright blue panels, white cards, square icon-and-label menu buttons, currency pills, daily-rewards grid; 10 previews | New, no votes | Reference only (best kit to study) |
| [Cartoon Blocky UI Kit](https://create.roblox.com/store/asset/128494333803543) by Permana_Academy | Model, sprites and module | $2.99 | None stated | Yes, 6; the description mentions a ToonUI animation module | 481 sprites: thick outline, 3D lip, glossy highlight; 188 buttons in 4 shapes, 7 colours and Normal, Hover, Pressed, Disabled | Only a small thumbnail to judge; no votes | Reference only |
| [Simulator UI: HUD](https://create.roblox.com/store/asset/104491984137864) and [Shop](https://create.roblox.com/store/asset/124565917501952) by Falkovitch | Model, UI | $2.99 each | "Please don't re-upload or sell it as your own" | Yes, 1 each | Built from Frames, text and gradients only, as ours is; count-up currency counters | Pastel and soft, less punchy than our target | Reference only |
| [ULTIMATE Simulator UI Kit](https://create.roblox.com/store/asset/101460564821877) by ARGO_3D | Model, UI | $9.99 | None stated | Yes, 7 | 8 screens, animated windows, sounds, 27 glossy outlined icons | Scripted framework; no votes | Reference only |
| [Pet Simulator UI Kit](https://create.roblox.com/store/asset/127948702819143) by stone_300jun | Model, 40 icons and parts | $2.99 | None stated | No | Glossy outlined icons, five colour buttons, close button | Pet-themed; new | Reference only |
| [Game UI Icon Pack 1200+](https://create.roblox.com/store/asset/83854264270261) and three sister listings by srperxxit | Model, icons | $2.99 to $3.99 | None stated | No | Covers look on target | Four near-duplicate listings (388 to 1238 images), no votes, previews too small to judge | Avoid until seen |
| [Simulator UI Pack](https://create.roblox.com/store/asset/125934722926023) by maximumhocngu | Model, icons | $2.99 | None stated | No | | Thumbnail appears identical to DevJoob's free pack, published later: possible re-upload | Avoid |
| [UI Labs](https://create.roblox.com/store/asset/14293316215) by PepeElToro41 | Plugin | Free | None stated | Plugin | Storybook previews of UI in isolation; 79 up, 21 down; updated 2026-08 | Built for declarative UI libraries; fit with our plain Luau kit not checked | Use candidate |
| [Hoarcekat](https://create.roblox.com/store/asset/4621580428) by Kampfkarren | Plugin | Free | None stated | Plugin | Story previewer, documented on GitHub (Kampfkarren/hoarcekat) | Few votes (8 up, 2 down) | Use candidate |
| [AutoScale Lite](https://create.roblox.com/store/asset/1496745047) by ZacBytes | Plugin | Free | None stated | Plugin | Scale and Offset conversion, aspect-ratio constraints; 3720 up, 280 down | Our UI is code, so mostly a checking tool | Use |
| [Interface Tools](https://create.roblox.com/store/asset/4500377880) by fivefactor | Plugin | $4.99 | None stated | Plugin | All-in-one UI plugin; 546 up, 54 down | Paid | Use candidate |
| [Gui to Lua Converter (Revamped)](https://create.roblox.com/store/asset/1343400903) by frstee, [Codify](https://create.roblox.com/store/asset/4749111907) by cxmeels | Plugins | Free; $12.99 | None stated | Plugin | Turn a Studio mock-up into code (348 up, 52 down; 17 up, 3 down) | Output style untested | Use candidate if we mock up in Studio |
| [Figma Importer Assistant](https://create.roblox.com/store/asset/17426771250) by iGottic | Plugin | Free | None stated | Plugin | Imports Figma image exports | 15 up, 5 down | Reference only |

**Fonts.** Built in, no asset needed: `FredokaOne`, `LuckiestGuy` and our current `Bangers` (all in `Enum.Font`). The store's Fonts category held 91 families on 2026-11-24, all published by Roblox. Chunky or display ones, with asset ids: Londrina Solid `113086061264643`, Bungee Inline `12187370000` and Bungee Shade `12187367666` (SIL Open Font License per their descriptions), Irish Grover `12187376910`, Frijole `12187375194`, Fuzzy Bubbles `11322590111`, Jolly Lodger `77368255811694`, Blaka `12187365104`, Barrio `12187371991`, Goldman `115884882777577`, Rubik `12187365977`, M PLUS Rounded 1c `12188570269`. Body text: Builder Sans `16658221428`, Builder Extended `16658237174`, Poppins `11702779409`, Montserrat `11702779517`. **Not in the store:** Fredoka (the newer family), Lilita One, Titan One, Luckiest Guy as a store family, Bungee regular, Baloo.

**Avoid as a group.**
- Paid lookalikes of free or established plugins: UI Labs Pro+ by VeltraxisStudio (its description names Vexyron_PluginDev as developer), and AutoScale Lite Pro+, Interface Tools Pro+ and Codify Pro by Velphyx_Elite1, each $4.99.
- A wave of keyword-stuffed free plugins published 2026-10-12 to 10-24, for example "Quick Rapid UI Design Actions", which reports 152 scripts. Plugins run code inside Studio.
- Kits with very high script counts from unknown sellers: Candy Simulator UI Pack - Stud (133 scripts), Complete Simulator UI System (69), Shop & Rewards UI Bundle (36). Two "Cartoony UI Pack" listings share a name and a 42-script count: ZxglyDev's free one from 2020 and VeltraxisStudio's $2.99 one from August 2026.
- The Images/Decals search. Results for basketball, coin, energy and trophy icons are one-off uploads, several taken from other owners: an NBA team logo, a Nintendo Switch Sports icon, and a Frostpunk icon whose uploader says it is not theirs.

> [!warning] Unverified
> The UI category is flooded with paid kits published August to November 2026 with no votes, plus near-duplicates. Ratings rarely exist. Store images may be mock-ups rather than what the asset contains.

## What polished simulators do

Studied: Pet Simulator 99 and Pet Simulator X (BIG Games), Muscle Legends, Bee Swarm Simulator, Gym League, Arm Wrestle Simulator. The images on all six experience pages are promotional art with no UI, so UI evidence comes from fan-wiki captures, some from 2019 to 2022. The phone measurements come from one Pet Simulator X capture at 2340 by 1080.

- **Panel construction (PS99 Rank Rewards, Free Rewards, Advent Calendar):** white or very light body, thick dark navy outline, large corner radius, soft drop shadow, a faint pattern in the body. Status and progress sit in a coloured gradient column on the left; the grid sits on the right.
- **The title breaks the frame:** heavy rounded white lettering with a thick dark outline sits on the panel's top edge, with an illustrated icon (a gift box, a calendar) overlapping the corner.
- **Close button:** a red rounded square with a white X and a dark outline, outside the top-right corner. Pet Simulator X uses a tilted red tab.
- **Cards:** light rounded squares with a dark outline and a darker bottom edge. A number badge sits top-right in outlined white, the icon in the middle, and the state in a dark pill along the bottom ("Locked"). Some cards add a coloured starburst behind the icon.
- **Numbers are the loudest text:** pet power in big coloured outlined digits with short suffixes ("5.49b"), countdowns in outlined white over the reward icon.
- **One colour per action:** green take or confirm, cyan fill, pink-red take-all, blue equip or edit. Labels are one or two words in white with an outline.
- **Phone layout (PSX capture):** the open panel takes about two thirds of the screen height, left of centre, with the world visible around it. The menu is a column of round white buttons on the right, about 10 to 14% of screen height across (roughly 110 to 150 px on a 1080 px tall phone). Smaller round utility buttons on the left are about 9%. Grid cards are about 20%, five to a row. The panel's actions (Equip, delete, multi-select, search) sit in a bar under the panel, not inside it.
- **HUD tile (Gym League "SHOP"):** an illustrated icon inside a rounded square with a thick dark outline and a gold bevel, with the label in white outlined capitals across the bottom.
- **Single-decision modal (Muscle Legends rebirth):** an orange panel with a heavy border, one large outlined headline, the requirement highlighted in a contrasting colour, and one huge green CONFIRM button.
- **Shop banner (PS99 exclusive pack):** a wide gradient banner with a sparkle backdrop, a row of item icons, and the price in a green pill with the currency icon at the right end.
- **Reward calendars:** in PS99 the claimed day is green and locked days are grey. The store kits also make the final day a bigger card in another colour.
- **The counter-example (Bee Swarm Simulator, 2019 and 2020 captures):** small translucent bars, tiny icons and dense lists. It reads as a tool, not a toy.
- **What these captures avoid:** emoji as icons, thin outlines, unoutlined text over busy backgrounds, long button labels, and more than one panel open at once.

## Roblox documentation facts

- **Safe area:** `ScreenGui.ScreenInsets` defaults to `CoreUISafeInsets`, which keeps everything clear of the top-bar buttons and screen cutouts and is the recommended setting for interactive UI. `DeviceSafeInsets` avoids cutouts only. `ClipToDeviceSafeArea` defaults to true. [On-screen containers](https://create.roblox.com/docs/ui/on-screen-containers), [ScreenGui](https://create.roblox.com/docs/reference/engine/classes/ScreenGui)
- **9-slice:** set `ScaleType` to Slice and set `SliceCenter`. Corners never scale, top and bottom edges stretch horizontally, side edges vertically, and the centre both ways. Studio has a 9-Slice Editor. [9-slice design](https://create.roblox.com/docs/ui/9-slice)
- **UIStroke:** `Thickness` is in pixels by default. `StrokeSizingMode = ScaledSize` makes it relative to the parent, so outlines keep their weight from phone to PC. `BorderStrokePosition` sets where a border stroke sits; its values include Outer and Center. [UIStroke](https://create.roblox.com/docs/reference/engine/classes/UIStroke)
- **UIGradient** has `Type`, `Scale` and `TileMode` as well as `Color`, `Transparency`, `Offset` and `Rotation`. [Appearance modifiers](https://create.roblox.com/docs/ui/appearance-modifiers)
- **Sprite sheets:** use `ImageRectOffset` and `ImageRectSize`. The docs say packing many small icons into one image makes them load much quicker. [ImageLabel](https://create.roblox.com/docs/reference/engine/classes/ImageLabel)
- **Text size:** never set `UITextSizeConstraint.MinTextSize` below 9. `UIAspectRatioConstraint` overrides a layout's sizing, and `UIScale` multiplies size. [Size modifiers](https://create.roblox.com/docs/ui/size-modifiers)
- **Fonts:** `Enum.Font` is legacy, so new work should use `FontFace`. Bangers, FredokaOne and LuckiestGuy are in the built-in list. [Font enum](https://create.roblox.com/docs/reference/engine/enums/Font)
- **Image formats:** .png, .jpg, .gif, .tga and .bmp import. [Importer](https://create.roblox.com/docs/studio/importer)
- **For agents:** every docs page has a Markdown version (add `.md` to the URL), and the index is at [llms.txt](https://create.roblox.com/docs/llms.txt).

> [!warning] Unverified
> These could not be checked:
> - Any asset's real contents, script code or image resolution. Nothing was inserted.
> - Current live HUDs on phones. No gameplay video frames were taken. Arm Wrestle Simulator's in-game UI was not found.
> - The maximum image upload size, which is often quoted as 1024 by 1024 but was not in the pages read.
> - Font licences other than the two Bungee families.
> - Whether UI Labs' story format suits our imperative `Kit.luau`.

Screenshots: vault/Attachments/_local/ui-research/ (local only, not in Git)

## Related

- [[UI References]]
- [[Development Priorities]]
