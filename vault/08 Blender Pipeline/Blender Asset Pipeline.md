---
area: pipeline
status: mixed
updated: 2026-11-23
sources:
  - assets/README.md
  - assets/SOURCES.md
  - tools/blender/make.py
  - .gitattributes
  - .gitignore
---
# Blender Asset Pipeline

How original animations and models get from Blender into the game. The rules and folder layout are authoritative in the repository's [assets/README.md](https://github.com/andrew-zhouu/HussHussHuss/blob/main/assets/README.md); this note says what works, what does not yet, and where to read more.

## Animation: working

> [!success] Implemented on 2026-11-23
> Character animation goes from Blender into the running game with one command and no upload. The first move through it is the Windmill Dunk.

- **How to use it:** [[Animation Clip Pipeline]].
- **Why it is correct:** [[Rigging and Animation Export]].
- **How it is checked:** [[Visual Verification]].

In short: a move is animated on a stand-in R15 character generated from the real avatar's measurements, baked to one pose per frame, and written into the game's source as data. The game plays it with its own clip player. Blender MCP was connected and used for all of it; every step also runs from the command line.

## Models, textures, audio: not started

> [!todo] Planned
> No model, texture or sound has gone through a pipeline. The world is still built from code and every sound is a Roblox-hosted library asset. The steps below are intent.

1. **Author** in Blender; save the `.blend` under `assets/blender/`.
2. **Export** what Roblox imports into `assets/exports/`. Commit both.
3. **Import** into Roblox, which gives the asset an id.
4. **Record** the id and the source in `assets/SOURCES.md`.
5. **Use** it in the game, by id from a Luau table or as a Roblox model file under `ReplicatedStorage/Assets/` that Rojo builds into the place.
6. **Verify** it in Studio.

> [!question] Still to answer for models
> - Which import route, and can an assistant drive it or does it need a person in Studio?
> - Uploading creates an asset on Andrew's Roblox account. It needs his go-ahead; see the standing rules.
> - Who must own an uploaded asset for it to load in our place?
> - How an imported model reaches a clean clone: by id only, or as a model file in the repository.

Animation avoided all four questions by not uploading anything.

## Infrastructure

> [!success] Implemented

- **Folders** under `assets/`, outside the Rojo tree: Blender sources, exports, textures, audio, and since 2026-11-23 `blender/rigs/`.
- **Provenance log:** `assets/SOURCES.md`, a line per asset before it is committed.
- **Git LFS** carries the art formats under `assets/` (`.blend`, `.fbx`, images, audio). Text formats (`.py`, `.json`) are ordinary files.
- **Ignore rules** keep Blender's numbered backups, caches and any `renders/`, `cache/` or `tmp/` folder out of Git.
- **Blender 5.3** on the main development PC, with **Blender MCP** connected to development sessions.

> [!warning] Unverified
> The first files to go through Git LFS are the Windmill Dunk's `.blend` and `.fbx`. They arrive intact in a fresh clone (checked on 2026-11-23; see [[Verification Status]]).

## Rules

- **Original or properly licensed only**, with the source written down first. No art or audio taken from a meme, a video or another game.
- **Editable sources are kept.** For an animation that is the choreography script and the `.blend`; an export without its source is a dead end.
- **One asset, one name, all the way through.**
- **Nothing replaces working gameplay until it is verified.** A move with a clip keeps its procedural version as a fallback. See [[Evaluation Criteria]].
- **Looking right in Blender is not approval.** The avatar, the lighting, the camera and the speed are different in the game.

## What will go through it, in priority order

Following [[Development Priorities]]:

1. Show-off animations. See [[SHOW OFF Moves]]. *Started: one move.*
2. Crowd figures and their animation. See [[Crowd Choreography]].
3. HUSSing animation. See [[HUSS Animation]].
4. Effect art, icons and UI images, if we decide to use images. See [[UI System]], [[VFX]].
5. Environment models. See [[World Building System]].

## Related

- [[Animation Clip Pipeline]]
- [[Rigging and Animation Export]]
- [[Visual Verification]]
- [[Build and Tooling]]
- [[Visual References]] for the redistribution rule
