---
area: architecture
status: implemented
updated: 2026-11-25
---
# Source Map

Every source file in the repository, what it is responsible for, and the note that explains it. Links go to the file on GitHub's `main` branch; the path is the same in any clone.

> [!success] Implemented
> Descriptions come from each file's own header comment and were checked against the code on 2026-11-23. When a module is added, renamed or changes purpose, update this table in the same commit.

## Shared (`ReplicatedStorage/Shared/`)

Required by both the server and the client.

| File | Responsible for | Explained in |
| --- | --- | --- |
| [Config.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Config.luau) | Every balance and content table: HUSS settings, venues, training zones, upgrades, balls, moves, ranks, LOCK IN, rewards, store items. | [[Balancing]] |
| [Formulas.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Formulas.luau) | Pure game math. Turns a profile into derived stats and previews a show-off. The server is authoritative; the client runs the same functions for previews. | [[Progression Overview]] |
| [Venues.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Venues.luau) | Venue records (balance merged with geometry) and who may perform where. | [[Venue Unlocks]] |
| [TrainingZones.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/TrainingZones.luau) | Training-zone records and who gets a zone's bonus. | [[Training Zones]] |
| [Requirements.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Requirements.luau) | The requirement kinds shared by venues and zones, and how far a player is from meeting one. | [[Venue Unlocks]] |
| [WorldSpec.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/WorldSpec.luau) | World layout: where the court, streets, venues, stages, training zones and crowd slots are. The geometry source of truth for server and client. | [[World Building System]] |
| [Net.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Net.luau) | Creates and hands out the remotes. | [[Data and Networking]] |
| [Format.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Format.luau) | Number, multiplier, percentage and duration formatting. |  |
| [Signal.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Signal.luau) | A small signal class (Connect, Fire, Disconnect). |  |
| [DevFlags.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/DevFlags.luau) | Development switches, ignored outside Studio. | [[Build and Tooling]] |

## Server (`ServerScriptService/`)

`Main.server.luau` boots the services in `Server/` in a fixed order; see [[Architecture Overview]].

| File | Responsible for | Explained in |
| --- | --- | --- |
| [Main.server.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Main.server.luau) | Server bootstrap. | [[Architecture Overview]] |
| [Profiles.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/Profiles.luau) | Player sessions: loads the profile, owns the authoritative state, replicates it, saves it. Grants venue and zone unlocks. | [[Data and Networking]] |
| [DataService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/DataService.luau) | Profile persistence with session locking; an in-memory stand-in in unpublished Studio sessions. | [[Data and Networking]] |
| [HussService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/HussService.luau) | The HUSS loop: validates taps, runs Auto-HUSS and the lock-in meter, tracks which stage or zone a player is in. | [[HUSS Energy]] |
| [PartyService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/PartyService.luau) | SHOW OFF: payout, which crowd members are inspired and until when, chains, cheers, venue lock-ins, venue discovery. The performer's result carries the previous best and the whole crowds before it, for the client's milestones. | [[Core Loop]] |
| [ShopService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/ShopService.luau) | Spending HUSS Power: upgrades, balls, moves, LOCK IN, settings. | [[HUSS Power and Upgrades]] |
| [Actions.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/Actions.luau) | Dispatcher for the `Action` remote function. | [[Data and Networking]] |
| [RetentionService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/RetentionService.luau) | Daily streak, daily drills, playtime gifts, promo codes, welcome-back bonus. | [[Progression Overview]] |
| [Monetization.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/Monetization.luau) | Game passes and developer products. Inactive until real ids are filled in. | [[Known Issues]] |
| [Leaderboards.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/Leaderboards.luau) | Global leaderboards shown on two boards near the court. |  |
| [Cosmetics.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/Cosmetics.luau) | LOCK IN transformations attached to characters on the server. | [[LOCK IN]] |
| [WorldBuilder.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/WorldBuilder.luau) | Builds the court, Main Street and the party at server start, then calls the other builders. | [[World Building System]] |
| [Downtown.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/Downtown.luau) | Builds the east end of town: shops, Buzzer Boulevard, roadworks, wayfinding. | [[Main Street and Buzzer Boulevard]] |
| [ClubBuilder.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/ClubBuilder.luau) | Builds OVERTIME and its alley court. | [[OVERTIME]] |
| [BuildKit.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/BuildKit.luau) | Part-building helpers shared by the map builders, including training-zone signs and corner marks. | [[World Building System]] |
| [DevService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/DevService.luau) | Studio-only test commands, the UI lab's progression scenarios and sample announcements, and the in-engine economy simulation. | [[Build and Tooling]], [[UI Lab]] |

## Client (`StarterPlayerScripts/`)

`Main.local.luau` boots the modules in `Client/` and `Client/UI/`.

| File | Responsible for | Explained in |
| --- | --- | --- |
| [Main.local.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Main.local.luau) | Client bootstrap. | [[Architecture Overview]] |
| [State.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/State.luau) | Client replica of the player's state, with locally predicted energy. | [[Data and Networking]] |
| [HussController.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/HussController.luau) | HUSS input: tap, click or hold, predicted locally and sent in batches. Also the lab's rehearsed HUSS, which earns nothing. | [[HUSS Energy]] |
| [HussFeel.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/HussFeel.luau) | How a HUSS sounds and looks: which HUSSes say a word of the recorded take (on its ball contact) and which breathe, the ball's cues, the contact rings and sparks, the momentum light, and how they build with momentum. | [[Sound System]] |
| [CharacterFX.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/CharacterFX.luau) | Character animation and cosmetics for every avatar: HUSS stance and pump, the basketball, breath puffs, aura, name plate, show-off moves (performed from choreography, from a clip, or procedural), and the lights on a performer. | [[HUSS Animation]] |
| [Body.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Body.luau) | The R15 solver: a pose stated as intent (pelvis, chest, head, hands, feet, elbows, knees) becomes joint transforms for this avatar's proportions. | [[Performed Animation]] |
| [HussAnim.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/HussAnim.luau) | The HUSS, performed: one crossover per tap, ball first, hands to it, body through springs. | [[HUSS Animation]] |
| [HussStyle.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/HussStyle.luau) | Every number of the HUSS, as plain data the lab can reload. | [[HUSS Animation]] |
| [ShowAnim.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/ShowAnim.luau) | Performs a show-off move from keyed choreography and hands the body to the HUSS for the finishing beats. | [[Performed Animation]] |
| [BasicCrossover.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Shows/BasicCrossover.luau) | The Basic Crossover's choreography. | [[SHOW OFF Moves]] |
| [SpinCycle.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Shows/SpinCycle.luau) | The Spin Cycle's choreography. | [[SHOW OFF Moves]] |
| [AnkleBreaker.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Shows/AnkleBreaker.luau) | The Ankle Breaker's choreography. | [[SHOW OFF Moves]] |
| [ClipPlayer.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/ClipPlayer.luau) | Loads and samples animation clips exported from Blender. | [[Animation Clip Pipeline]] |
| [WindmillDunk.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Clips/WindmillDunk.luau) | Generated: the Windmill Dunk as one pose per frame. Never edited by hand. | [[SHOW OFF Moves]] |
| [Moves.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Moves.luau) | The show-off moves: procedural poses and cues, and for a move with a clip its events, sounds and what it asks of the crowd. | [[SHOW OFF Moves]] |
| [ShowOffController.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/ShowOffController.luau) | Plays a show-off for everyone: the move, the crowd's script, the venue's reaction, the performer's camera (the shared plan or the clip's own) and payout card. | [[Show-Off Cinematics]] |
| [Crowd.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Crowd.luau) | The crowds: built and animated on the client from deterministic slots; also where a chant's voices stand (`chantSpots`), the DJs' gestures (`setDjGesture`) and dancing on the music's beat (`danceBeatOf`). | [[Crowd System]], [[Venue Audio]] |
| [CrowdClips.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/CrowdClips.luau) | The crowd's reaction clips: a few hand-typed keys each, sampled onto a figure's pose. | [[Crowd Choreography]] |
| [WorldFX.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/WorldFX.luau) | Animates everything the server tagged: dance floors, lights, lasers, speakers, signs; on the music's beat where there is one (`beatOf`, `pulseOf`). | [[VFX]] |
| [VFX.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/VFX.luau) | One-shot effects: rings, pillars, bursts, the floor wave and crater, screen flash, colour grade, camera shake and jolt; Roblox's Reduce Motion and the game's Reduce Effects. | [[VFX]] |
| [Audio.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Audio.luau) | The mixer: the three buses and their volumes, cues, recorded words landed on a beat (`Audio.say`, with the crowd's seats as 3D sounds), text-to-speech for the sound lab, the ball's own group (`Audio.ballRoom`), the older named sounds, and the previous soundscape's venue music with its dips and tape stop (its music calls go to `VenueMusic` for a venue that plays: `Audio.musicHost`). | [[Sound System]], [[SFX and Music]] |
| [MusicBank.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/MusicBank.luau) | The venues' music and the places' sounds as data: each candidate track (its measured beat, loop, drops and gain, and why it was picked), the playlists, how each venue carries, the DJ's breakdowns, the ambience beds and one-shots. | [[Venue Audio]] |
| [VenueMusic.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/VenueMusic.luau) | The venues' DJs: plays each venue's track on decks in time with the server, through the DJ's filters, in the room or through the walls by where you are; show-off breakdowns, the lock-in track, the DJ's gestures, the beat for dancers and lights; the sound lab's meters and traces. | [[Venue Audio]] |
| [Soundscape.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Soundscape.luau) | What each place sounds like besides its music: ambience beds and one-shots by chance, the court's sneaker squeaks, the alley's walls on the ball. | [[Venue Audio]] |
| [SoundBank.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/SoundBank.luau) | The sound palette as data: each cue's variants (slices of library recordings), the recorded voice's mix (the player's level, the crowd's seats, habits and sizes) and the old text-to-speech voices. | [[Sound System]] |
| [VoiceTakes.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/VoiceTakes.luau) | Generated by `tools/audio/huss_voice.py`: the recorded HUSS's uploaded ids and each word's measured slice (start, beat, stop), for the player's take and the crowd's eight voices. | [[Sound System]] |
| [ShowFeel.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/ShowFeel.luau) | The sound and look around a show-off: the music stepping back, the conversion wave's sparks and ticks, the whole-crowd moment, and the crowd's chant (the take's words in the crowd's voices, from guests across the crowd) with its mix, new or previous. | [[Sound System]] |
| [CrowdReact.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/CrowdReact.luau) | The audience: guests calling out as they turn, cheers and whistles by the size of the moment, confetti cannons, puffs and the tank-fill fountain, a hype for each venue that builds with what the crowd sees, the ovation; performs the expressive moments (relays, side surges, shouts, off-beat fills, echoes). | [[Sound System]], [[VFX]] |
| [Moments.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Moments.luau) | The dice for optional, expressive sound layers: chance, cooldowns, priorities, a budget of layers at once, weighted variants without repeats, and a dry-run simulator; also rolls the places' ambience and the DJs' choices (`rollWith`). | [[Sound System]], [[Venue Audio]] |
| [VenueScene.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/VenueScene.luau) | Per-player venue dressing: guest list, bouncer lines, stage sign, LED wall, marquee, payout pop. | [[OVERTIME]] |
| [Training.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Training.luau) | Training zones on the client: HUD strip state, zone signs and corner marks, entry and exit cues. | [[Training Zones]] |
| [Notifications.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/Notifications.luau) | Handles one-off server events: toasts, rank-ups (the first ones on the rank pill, major ones as banners), unlocks, cheers, venue lock-ins (the lock-in's banner is when a lock-in track held back for a whole crowd's chant drops in). Holds what a show-off earned until its cinematic and payout are over (the card closed, or the amount landed), and any announcement while a card holds the centre. | [[Data and Networking]] |
| [DevTools.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/DevTools.luau) | Studio-only client test commands, including the UI lab's devices, look, overlay, gallery and capture flash, the look hotkey (F6), the `fx` commands and the sound lab panel (F7, two pages: the HUSS and the crowd; venue audio). | [[Build and Tooling]], [[UI Lab]], [[Sound System]], [[Venue Audio]] |
| [Kit.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Kit.luau) | The UI component kit: chunky buttons, windows, item cards, meters, chips, icons; the older names build the new parts. Buttons take where their icon and label rest; meters and pills can be resized after they are made. In the Glaze look (`Theme.look`) `chunky` draws the Glaze material and motion; `capsule`, `tag`, `tube`, `fitWidth` and a Glaze `dot` are the HUD's Glaze parts (on `ui-overhaul-2`). | [[UI Design System]], [[UI Overhaul 2]] |
| [Theme.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Theme.luau) | Fonts, the palette and surface colours; the look (`Theme.look`, `setLook`, `lookChanged`) and the Glaze material's numbers (`Theme.glaze`, `glazePalette`; on `ui-overhaul-2`). | [[UI Design System]], [[UI Overhaul 2]] |
| [Icons.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Icons.luau) | Generated by `tools/ui/icons_module.py`: the classic and Glaze icon atlases' ids, each icon's place in them, and the emoji each one stands for. `Icons.apply(image, name, "glaze")` asks for the sticker-edged Glaze icon, falling back to the classic atlas (and `Icons.FALLBACK`) until the Glaze atlas is uploaded; the Glaze look's buttons and HUD ask for it (through `Kit.icon`). | [[UI Design System]], [[UI Overhaul 2]] |
| [Motion.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Motion.luau) | The Glaze look's motion timings (press, release, hover, window open and close) and whether the reduced variant is in force (REDUCE EFFECTS or Roblox's Reduce Motion). New on `ui-overhaul-2`. | [[UI System]], [[UI Overhaul 2]] |
| [Screen.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Screen.luau) | Device emulation for the UI lab: a named device's size and safe insets inside the viewport (phones, a tablet, a laptop, a desktop, a wide and short window, a console). | [[UI Lab]] |
| [Layout.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Layout.luau) | The HUD's layout as data: spacing, type and size tokens, device classes, regions, arrangements, and Roblox's own controls as obstacles; the Glaze look's sizes and menu (`GLAZE_SIZES`, `GLAZE_MENU`, `cellGrid`). | [[UI Layout]] |
| [Actions.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Actions.luau) | The HUSS and SHOW OFF buttons and their state-driven feedback, in either look. | [[UI Layout]] |
| [Hud.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Hud.luau) | The always-on HUD, placed by Layout.luau, and the show-off overlay; builds its pieces again when the look changes. | [[HUD and Panels]] |
| [Panels.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Panels.luau) | The modal panels: upgrades, balls, moves, LOCK IN, rewards and settings; in the Glaze look REWARDS, SHOP and SETTINGS as windows of their own (`GLAZE_VIEWS`). | [[HUD and Panels]] |
| [VenueUI.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/VenueUI.luau) | Next-venue tracker, the VENUES panel, the unlock card. | [[HUD and Panels]] |
| [Results.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Results.luau) | What your own show-off paid: decides whether it is a milestone (the celebration card, drawn here) or ordinary (Payout.luau); the breakdown card on request; the old card-every-time mode as a fallback. | [[Reward Feedback]] |
| [Payout.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Payout.luau) | An ordinary show-off's reward: the amount flying into the HUSS Power counter, the receipt under it; three treatments (fly, ticker, stamp). | [[Reward Feedback]] |
| [Rewards.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Rewards.luau) | Rewards panel tabs: daily streak, drills, gifts, codes (a tab in the classic look, a SETTINGS card in the Glaze look), store; the Glaze REWARDS button's note; the Glaze codes card's answer in place. | [[HUD and Panels]] |
| [Onboarding.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Onboarding.luau) | First-session guidance (brief where it would hold the screen) and the objective marker. | [[HUD and Panels]] |
| [Intro.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Intro.luau) | Opening card for brand-new players. | [[HUD and Panels]] |
| [Art.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/UI/Art.luau) | Generated by `tools/ui/art_module.py`: the collection art atlases' ids and where each ball's and move's picture is in them; `Art.apply` points an image at one, or returns false until its atlas is uploaded. Not required by any screen yet. | [[UI Overhaul 2]] |

## Project files and tools

| File | Responsible for | Explained in |
| --- | --- | --- |
| [default.project.json](https://github.com/andrew-zhouu/HussHussHuss/blob/main/default.project.json) | Rojo project for release builds. | [[Build and Tooling]] |
| [dev.project.json](https://github.com/andrew-zhouu/HussHussHuss/blob/main/dev.project.json) | The same, plus HttpService enabled for the dev link. This is what `tools/dev.ps1` builds. | [[Build and Tooling]] |
| [rokit.toml](https://github.com/andrew-zhouu/HussHussHuss/blob/main/rokit.toml) | Pins the Rojo version. | [[Build and Tooling]] |
| [dev.ps1](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/dev.ps1) | Build, back up, close and reopen the place. | [[Build and Tooling]] |
| [devlink.js](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/devlink.js) | Local command channel into a running Studio playtest. | [[Build and Tooling]] |
| [playtest.js](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/playtest.js) | Scripted first session with rule checks. | [[Playtest Log]] |
| [balance_sim.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/balance_sim.py) | Offline economy simulator. | [[Balancing]] |
| [studio-mcp.js](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/studio-mcp.js) | Direct client for Roblox Studio's MCP server. | [[Visual Verification]] |
| [check_vault.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/check_vault.py) | Link, property and source-path check for this vault. | [[About This Vault]] |
| [make.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/blender/make.py) | Rebuilds a move in Blender and writes its `.blend`, `.json`, `.fbx` and the clip the game loads. | [[Animation Clip Pipeline]] |
| [huss_rig.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/blender/huss_rig.py) | Builds the stand-in R15 rig in Blender from a measured rig. | [[Rigging and Animation Export]] |
| [huss_anim.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/blender/huss_anim.py) | Keyframing helpers that speak Roblox's angles and coordinates. | [[Animation Clip Pipeline]] |
| [huss_export.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/blender/huss_export.py) | Turns the Blender pose on each frame into Roblox joint transforms; writes the clip files. | [[Rigging and Animation Export]] |
| [huss_review.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/blender/huss_review.py) | Contact sheets, strobes, films through the move's cameras, and speed checks for judging an animation. | [[Visual Verification]] |
| [huss_scene.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/blender/huss_scene.py) | The preview stage in Blender: floor, light, where the crowd stands. | [[Animation Clip Pipeline]] |
| [rig_dump.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/studio/rig_dump.luau) | Measures Roblox's R15 rig in a playtest, as JSON. | [[Rigging and Animation Export]] |
| [windmill_dunk.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/blender/animations/windmill_dunk.py) | The Windmill Dunk's choreography: every key, its cameras and its events, as a script. | [[SHOW OFF Moves]] |
| [r15_default.json](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/blender/rigs/r15_default.json) | The measured default R15 rig the Blender rig is built from. | [[Rigging and Animation Export]] |
| [lab.project.json](https://github.com/andrew-zhouu/HussHussHuss/blob/main/lab.project.json) | Builds the animation lab place. | [[Animation Lab]] |
| [LabServer.server.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/lab/LabServer.server.luau) | The lab's room, avatar swaps, data reload and dev link. | [[Animation Lab]] |
| [Lab.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/lab/client/Lab.luau) | The lab's cameras, triggers and commands. | [[Animation Lab]] |
| [LabMain.local.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/lab/client/LabMain.local.luau) | Boots the client modules the lab needs. | [[Animation Lab]] |
| [take.sh](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/lab/take.sh) | Runs a list of takes in the lab while a recording is running. | [[Animation Lab]] |
| [cut.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/lab/cut.py) | Cuts a lab recording into one clip per take. | [[Animation Lab]] |
| [sheet.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/lab/sheet.py) | Lays a take's frames out as one time-stamped picture. | [[Animation Lab]] |
| [pair.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/lab/pair.py) | Puts two clips side by side with labels. | [[Animation Lab]] |
| [look.sh](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/lab/look.sh) | Cuts and lays out the newest recording in one step. | [[Animation Lab]] |
| [shots.sh](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/uilab/shots.sh) | Runs a list of UI states while a recording is running, with a capture flash after each. | [[UI Lab]] |
| [stills.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/uilab/stills.py) | Cuts one still per flash from a UI-lab recording, cropped to the emulated device (each axis scaled on its own). | [[UI Lab]] |
| [compare.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/uilab/compare.py) | Pairs before-and-after stills of the same name, labelled. | [[UI Lab]] |
| [grid.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/uilab/grid.py) | Lays labelled stills side by side, for comparing candidates or devices. | [[UI Lab]] |
| [matrix.sh](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/uilab/matrix.sh) | Runs the lab's overlap check for each HUD layout on seven emulated screens, one line each, and puts back the layout it found. | [[UI Lab]] |
| [serve.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/ui/serve.py) | Serves `assets/ui` to the browser and saves the rendered icon atlas back into `assets/ui/build/`. | [[UI Lab]] |
| [icons_module.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/ui/icons_module.py) | Writes `Icons.luau` from both atlas layouts (classic and Glaze) and the uploaded image ids in `assets/ui/build/uploads.json`. | [[UI Design System]] |
| [huss_voice.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/audio/huss_voice.py) | The recorded HUSS: measures the take's three words, renders the crowd's voices from it (pitch, formants and pace moved with Rubber Band in ffmpeg) into a file to upload, then a second file that begins with the first sample for sample and adds more voices and drawn-out shouts; never re-renders a file already uploaded; draws what it measured, and writes `VoiceTakes.luau`. | [[Sound System]] |
| [voice.json](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/audio/voice.json) | The plan for the recorded voice: which take, each crowd voice's pitch, formant and tone, and the uploaded ids. The recordings themselves stay in `assets/audio/_local/`, out of Git. | [[Sound System]] |
| [make_icons.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/ui/icons/make_icons.py) | Draws every UI icon and effect sprite as SVG, including `shopbag`, which only the Glaze atlas carries. | [[UI Design System]] |
| [atlas.html](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/ui/atlas.html) | Renders the SVG icons into the one atlas image the game uses. | [[UI Design System]] |
| [directions.html](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/ui/prototypes/directions.html) | The three visual directions mocked over frames of the game. | [[UI Design System]] |
| [make_art.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/ui/art/make_art.py) | Draws the collection art as SVG: one original picture per basketball and per SHOW OFF move (`assets/ui/art/balls/`, `moves/`), and a contact sheet (`sheet.html`). | [[UI Overhaul 2]] |
| [art_atlas.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/ui/art_atlas.py) | Renders the collection art and packs it into the art atlases in `assets/ui/build/` (three for the balls, two for the moves, one for the LOCK IN forms; the sizes are a table at the top of the tool), with their layout (`art.json`) and a contact sheet. | [[UI Overhaul 2]] |
| [art_module.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/ui/art_module.py) | Writes `Art.luau` from the art atlases' layout and their uploaded ids. | [[UI Overhaul 2]] |
| [glaze_atlas.py](https://github.com/andrew-zhouu/HussHussHuss/blob/main/tools/ui/glaze_atlas.py) | Builds the Glaze icon atlas: every icon with a white sticker edge, plus `shopbag`, packed into `assets/ui/build/atlas_glaze.png` with its layout and a sheet for judging the edge. The classic atlas is not touched. | [[UI Design System]] |
| [tokens.json](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/ui/reference/ui2/tokens.json) | The design tokens of UI Overhaul 2.0 (Glaze and Foil): the record of what was designed, the source of numbers until each is implemented. With the design references in `boards/` and their sources in `src/`. | [[UI Overhaul 2]] |
| [README.md](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/ui/reference/ui2/README.md) | What the UI Overhaul 2.0 reference folder holds (`tokens.json`, the boards in `boards/`, their sources in `src/`, `art-sheet.png`), and how the collection art and the Glaze icons are rebuilt. | [[UI Overhaul 2]] |
| [HANDOFF.md](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/ui/reference/ui2/HANDOFF.md) | The implementation handoff for UI Overhaul 2.0: ground rules, what "matches the reference" means, the three stages, what is open. | [[UI Overhaul 2]] |
| [README.md](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/ui/reference/ui2/src/README.md) | The mockup sources the reference boards are rendered from, and how to redraw a board. | [[UI Overhaul 2]] |
| [README.md](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/README.md) | The asset pipeline and rules. | [[Blender Asset Pipeline]] |
| [SOURCES.md](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/SOURCES.md) | Provenance log for every asset. | [[Blender Asset Pipeline]] |
| [README.md](https://github.com/andrew-zhouu/HussHussHuss/blob/main/README.md) | Setup on a new PC, workflow, venues and zones reference. | [[Build and Tooling]] |

## Not source

- `HussHussHuss.rbxl` and `backups/` are generated by the build and ignored by Git.
- `vault/` is this knowledge base.
- `docs/starter-kit/` holds three documents from the starter kit the project began from. They describe a different game and workflow and are kept only for reference.
