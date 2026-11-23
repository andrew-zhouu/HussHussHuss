---
area: meta
status: reference
updated: 2026-11-23
---
# About This Vault

The project knowledge base for **HUSS HUSS HUSS Simulator** (Genko Studios). It lives in `vault/` inside the game's Git repository, so it travels with the code to every computer and every development session, human or AI.

Start at [[Home]].

## What belongs here

- How the game works today, and why it was built that way.
- What we plan to build, kept visibly separate from what exists.
- What has been tested, what has not, and what we decided along the way.
- References: links, our own screenshots, and written observations.

What does not belong here: balance numbers (they live in the code), setup instructions (they live in the repository's `README.md`), and anything we have no right to redistribute.

## Status labels

Every note says where it stands in its `status` property, and mixed notes mark each section with a callout.

| Label | Meaning | Callout used in the text |
| --- | --- | --- |
| `implemented` | Exists in the code on `main` and was run in Studio | `> [!success] Implemented` |
| `planned` | Agreed direction, not built yet | `> [!todo] Planned` |
| `idea` | A proposal nobody has agreed to yet | `> [!tip] Idea` |
| `mixed` | The note covers both; each section is labelled | |
| `reference` | Explains or indexes; makes no claim about the build | |
| `log` | Dated entries, newest first; entries are never rewritten | |

Two more callouts appear wherever they apply: `> [!warning] Unverified` for behaviour nobody has confirmed, and `> [!question] Open question` for a decision still to be made.

## Rules for writing here

1. **The code is the authority.** Describe mechanisms and reasons. Do not copy prices, multipliers, timings or other tuning values out of the source: name the setting and link to the file. The dated logs are the exception, because they record what was true on a date.
2. **Say how you know.** "Verified in a Studio playtest", "from the simulator", "from reading the code" and "assumed" are different things. Write which one it is.
3. **Keep built and planned apart.** A plan never goes in a section marked Implemented. When a plan ships, move the text and change the label in the same commit as the code.
4. **Do not invent.** If something is unknown, write an open question.
5. **Logs are append-only.** New entries go at the top with a date. Corrections are new entries that link to the old one.
6. **No third-party artwork in Git.** Record a link and what we noticed instead. See [[Visual References]].

## Properties

Each note starts with:

```yaml
area: animation        # vision, architecture, progression, world, animation, crowd, ui-vfx-sfx, pipeline, playtesting, references, meta
status: implemented    # see the table above
updated: 2026-11-23    # the last time the content was checked against the project
sources:               # repository paths this note describes (optional)
  - StarterPlayerScripts/Client/Moves.luau
```

## Linking

- Between notes: Obsidian links, `[[Note name]]`. Note names are unique across the vault.
- To source files: a normal Markdown link to the file on GitHub's `main` branch, with the repository path as its text. The path alone is enough to find the file in any clone. [[Source Map]] lists every module.
- Images: paste them into Obsidian and they land in `Attachments/`. Only our own captures and art go there.

## Adding to the vault

Templates are in `Templates/` (Obsidian: *Insert template*):

- [[Decision Entry]] for [[Decision Log]]
- [[Playtest Entry]] for [[Playtest Log]]
- [[Reference Entry]] for the reference notes
- [[Animation Spec]] for a new or reworked animation

After adding a note, link it from the hub note of its area and, if it is a new area, from [[Home]].

## Checking the vault

Before committing changes to notes, run this from the repository folder:

```
python tools/check_vault.py
```

It fails when a link or embed points at nothing, when a note lacks a property or uses a label that is not listed above, when a `sources` path or a GitHub link names a file that no longer exists, when a canvas card or arrow points at nothing, and when a note is not linked from anywhere. It needs only Python.

It cannot tell whether a note is *right*. That still takes reading the note against the code.

## What Git tracks

Notes, canvases, `Attachments/` and two settings files (`.obsidian/app.json`, `.obsidian/templates.json`). Workspace layout, appearance, hotkeys, graph view, plugins and caches stay on each machine. A folder named `_local` anywhere in the vault is ignored by Git: use it for reference images that may not be redistributed.
