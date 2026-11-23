# HUSS HUSS HUSS Simulator

A Roblox game by Genko Studios, built entirely from code. Setup, build and test commands are in `README.md`. This file tells a development session how to use the project's knowledge base and which rules always apply.

## The knowledge base

`vault/` is an Obsidian vault: plain Markdown notes linked with `[[wikilinks]]`, plus `.canvas` diagrams. It documents the real game and the planned work. Read it before changing anything, and keep it true.

### Where to look

| Need | Open |
| --- | --- |
| Everything, as an index | `vault/Home.md` |
| What we are working on, in order | `vault/01 Vision/Development Priorities.md` |
| What each source file does | `vault/02 Architecture/Source Map.md` |
| How a system works | The note for its area (`03 Progression`, `04 World`, `05 Animation`, `06 Crowd`, `07 UI VFX SFX`) |
| Assets and Blender | `vault/08 Blender Pipeline/Blender Asset Pipeline.md` |
| What is verified, what is not | `vault/09 Playtesting and Decisions/Verification Status.md` |
| Why something is the way it is | `vault/09 Playtesting and Decisions/Decision Log.md` |
| The vault's own conventions | `vault/About This Vault.md` |

A note name is unique, so `[[Crowd System]]` is the file `Crowd System.md` wherever it sits. Search by file name.

### Keeping it true

Update the vault in the same commit as the change it describes.

- **Changed how something works:** edit its note and set `updated` to today.
- **Shipped something that was planned:** move the text under an Implemented heading and change the note's `status`.
- **Added, renamed or repurposed a source file:** update `Source Map`.
- **Ran a test:** add a dated entry to `Playtest Log` saying what kind of evidence it was, then update `Verification Status`.
- **Made or were given a decision:** add an entry to `Decision Log` with who decided and why.
- **Found a defect you are not fixing now:** add it to `Known Issues`.
- **Added a note:** link it from its area's hub note and from `Home`.
- **Before committing vault changes:** run `python tools\check_vault.py`. It fails on broken links, missing properties, dead source paths and notes nothing links to.

### Rules for what goes in it

- **The code is the authority.** Do not copy prices, multipliers or timings into notes. Name the setting and link the file. Dated log entries may record what was measured.
- **Built, planned and proposed stay visibly apart.** Use the `status` property and the callouts described in `About This Vault`. Never describe unverified behaviour as working.
- **Do not invent.** If something is unknown, write it as an open question.
- **Logs are append-only.** Correct with a new entry.
- **No third-party artwork in Git.** Link it and describe it. A local copy goes in a folder named `_local`, which Git ignores.
- Of `vault/.obsidian/`, only `app.json` and `templates.json` are tracked. Leave the rest alone.

## Standing rules from Andrew

- Do not publish the game or spend Robux without his approval.
- Original or properly licensed assets and audio only. Nothing from the meme's original recording.
- Ask only when access, permissions, irreversible changes, purchases or consequential creative decisions need him. Report what was implemented, what was tested, what worked or failed, and what is next.
- `main` is the validated branch. One branch per piece of work, merged on his approval. No force pushes, no history rewriting.

## Working rules

- The place file is a build artifact. Never edit it in Studio's edit mode: change the source and rebuild.
- Visual work must not change gameplay numbers by accident. If timing or a value has to change, treat it as a balance change (`vault/03 Progression/Balancing.md`).
- Replace one thing at a time and keep the old path until the new one is verified in Studio.
- `tools\dev.ps1 cycle` closes Studio without saving. See `README.md` before running it.
