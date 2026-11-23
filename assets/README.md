# Assets

Source files for everything in the game that is not code: models, animations, textures, UI art
and audio. Nothing here is read by Rojo, so adding or changing files in this folder never changes
the built place by itself.

Today the game has no files here. The whole world is built from code and every sound is a
Roblox-hosted asset from a licensed library (listed in `StarterPlayerScripts/Client/Audio.luau`).
This folder is the home for the original assets that come next.

## Layout

```
assets/
  blender/
    models/        .blend sources for props, characters, venue pieces
    animations/    .blend scenes that hold rigs and animation clips
  exports/
    models/        what Blender exports for Roblox (.fbx / .glb), one file per importable asset
    animations/    exported animation clips (.fbx)
  textures/        source images: textures, decals, UI art (.png, layered .psd / .kra)
  audio/           original recordings or commissioned audio (.wav / .flac), if we ever have any
  SOURCES.md       where every asset came from and what it became in Roblox
```

Suggested naming: one folder per asset, the same name all the way through, lower case with
dashes. `blender/models/overtime-dj-booth/overtime-dj-booth.blend` exports to
`exports/models/overtime-dj-booth/overtime-dj-booth.fbx`.

## From Blender to the game

1. **Author** in Blender. Save the `.blend` under `blender/`.
2. **Export** the file Roblox imports (`.fbx` or `.glb`) into `exports/`. Commit both: the export
   is what was actually uploaded, and the `.blend` is what we edit next time.
3. **Import** into Roblox (Studio's 3D importer, or Open Cloud). That gives the asset an id.
4. **Record** the id in `SOURCES.md`.
5. **Use** it in the game one of two ways:
   - by id, from a Luau table, the way `Audio.luau` lists its sounds (best for animations,
     images and sounds);
   - as a Roblox model file (`.rbxm`) saved under `ReplicatedStorage/Assets/`, which Rojo builds
     into the place (best for meshes that come with materials, attachments or a rig).

`ReplicatedStorage/Assets/` does not exist yet on purpose: an empty folder there would already
change the built place. Create it with the first model file.

## Rules

- **Original or properly licensed only.** Every file gets a line in `SOURCES.md` saying who made it
  or where it was licensed from, before it is committed. No audio or art taken from a meme, a
  video or another game.
- **Large files go through Git LFS.** `.gitattributes` already routes the art formats under
  `assets/` (`.blend`, `.fbx`, `.glb`, images, audio, video) to LFS. Run `git lfs install` once
  per machine. GitHub's free LFS allowance is limited, so check the account's storage before
  committing very large files, and keep a single file under 100 MB.
- **No leftovers.** Blender's numbered backups (`.blend1`), caches and anything in a `renders/`,
  `cache/` or `tmp/` folder are ignored by `.gitignore`.
- **Roblox model files are source.** `.rbxm` files are tracked as ordinary (binary) Git files, not
  LFS, because Rojo needs the real file at build time. Built place files (`.rbxl`) are never
  committed.
