---
area: pipeline
status: planned
updated: 2026-11-23
sources:
  - assets/README.md
  - assets/SOURCES.md
  - .gitattributes
  - .gitignore
---
# Blender Asset Pipeline

How original models and animations will get from Blender into the game. The rules and folder layout are authoritative in the repository's [assets/README.md](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/README.md); this note tracks the plan, what is ready, and what is still unknown.

> [!todo] Planned
> **No asset has gone through this pipeline yet.** The game currently contains no models, no animation assets and no audio files. Everything below the "Ready" heading is intent.

## Ready today

> [!success] Implemented (infrastructure only)

- **Folders** under `assets/`: `blender/models`, `blender/animations`, `exports/models`, `exports/animations`, `textures`, `audio`. They are outside the Rojo tree, so files there never change the built place by themselves.
- **Provenance log:** `assets/SOURCES.md`, one line per asset, filled in before the file is committed.
- **Git LFS** routes the art formats under `assets/` (`.blend`, `.fbx`, `.glb`, images, audio, video) through large-file storage. Roblox model files (`.rbxm`) stay ordinary Git files because Rojo needs the real file at build time.
- **Ignore rules** keep Blender's numbered backups, caches and any `renders/`, `cache/` or `tmp/` folder out of Git.
- **Blender 5.3** is installed on the main development PC.

> [!warning] Unverified
> No file has been pushed through Git LFS to GitHub yet, and GitHub's LFS allowance for the account has not been checked. See [[Verification Status]].

## Not ready

- **Blender MCP is not connected** to development sessions as of 2026-11-23. Andrew has named it as the tool for this phase. What it can do (model, rig, animate, render, export) has to be found out once it is connected, not assumed.
- No rig, no export settings, no import route and no naming scheme have been tested.

## The intended flow

From `assets/README.md`:

1. **Author** in Blender; save the `.blend` under `assets/blender/`.
2. **Export** what Roblox imports into `assets/exports/`. Commit both.
3. **Import** into Roblox, which gives the asset an id.
4. **Record** the id and the source in `assets/SOURCES.md`.
5. **Use** it in the game, either by id from a Luau table (the way `Audio.luau` lists sounds) or as a Roblox model file under `ReplicatedStorage/Assets/` that Rojo builds into the place.
6. **Verify** it in Studio. See [[Visual Verification]].

## Rules

- **Original or properly licensed only**, with the source written down first. No art or audio taken from a meme, a video or another game.
- **Editable sources are kept.** The `.blend` is what we change next time; an export without its source is a dead end.
- **One asset, one name, all the way through**: folder, `.blend`, export, the Roblox asset's name, and the key in code.
- **Nothing replaces working gameplay until it is verified.** See [[Evaluation Criteria]].

## What will go through it, in priority order

Following [[Development Priorities]]:

1. Show-off animations. See [[SHOW OFF Moves]].
2. Crowd figures and their animation. See [[Crowd Choreography]].
3. HUSSing animation. See [[HUSS Animation]].
4. Effect art, icons and UI images, if we decide to use images. See [[UI System]], [[VFX]].
5. Environment models. See [[World Building System]].

## Open questions

> [!question] To answer with a small end-to-end test before any real asset is made
> The first task of the pipeline is a throwaway: one trivial animation and one trivial model taken all the way from Blender into a Studio playtest, with every step and every surprise written down here.

- Which import route do we use for models and for animations, and can an assistant drive it, or does it need a person in Studio?
- Who must own an uploaded asset for it to load in our place, and does it load in an unpublished place opened from a local file?
- Does uploading need Andrew each time? Uploading is an action on his Roblox account.
- Which export format and settings survive the trip without manual fixing?
- How are scale and orientation kept consistent between Blender and Roblox?
- How does an imported asset reach a clean clone: by id only, or as a model file in the repository?

Details for rigs and animation are in [[Rigging and Animation Export]].

## Related

- [[Rigging and Animation Export]]
- [[Visual Verification]]
- [[Build and Tooling]]
- [[Visual References]] for the redistribution rule
