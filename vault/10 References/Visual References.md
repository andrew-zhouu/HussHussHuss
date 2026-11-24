---
area: references
status: reference
updated: 2026-11-24
---
# Visual References

The place to record what we are looking at and what we take from it: links, our own captures, and written observations.

## The rule about other people's work

> [!warning] Do not commit third-party artwork
> A screenshot of someone else's game, a frame of a video, a piece of concept art, a UI pack, a texture, a sound: none of it goes into Git unless its licence clearly allows redistribution, and then the licence is recorded next to it.
>
> This is the same rule the game follows for assets: original or properly licensed only. A private repository does not change it.

What we do instead:

1. **Link** to the source.
2. **Describe** what matters about it in our own words: the specific observation, not "looks good".
3. If a local copy is needed to look at while working, put it in a folder named **`_local`** (for example `10 References/_local/`). Git ignores every `_local` folder, so the image shows in Obsidian on that machine and never reaches the repository.

A reference shows a quality or an idea to aim at. It is never a thing to copy: our art, animation, UI and audio are original.

## What may be stored

| Kind | Where | Tracked in Git |
| --- | --- | --- |
| Captures of our own game | `Attachments/Screenshots/` | Yes |
| Our own sketches, diagrams and renders | `Attachments/` | Yes |
| Third-party images with a licence that allows redistribution | `Attachments/Licensed/`, with the licence noted in the entry | Yes |
| Any other third-party image | A `_local` folder | No |

## Reference notes

| Note | Covers | State |
| --- | --- | --- |
| [[UI References]] | Interface style | Four references from Andrew, described |
| [[UI Store Research]] | Creator Store UI assets, fonts, plugins; simulator UI principles; Roblox UI docs | Researched 2026-11-24, nothing bought |
| [[UI Layout Research]] | HUD layout in top simulators and Roblox's docs: placement, proportions, devices | Researched 2026-11-24 |
| [[Animation References]] | Show-offs, HUSSing, crowd motion, camera | Empty: waiting for references |
| [[Baseline Screenshots]] | How our own game looks before the overhaul | Twenty captures |

Add a note per subject as the need arises (effects, environment, audio). Keep one subject per note and link it here.

## How to add a reference

Use the [[Reference Entry]] template. Each entry needs:

- **What it is and where it is from**, with a link if there is one.
- **Who added it and when.**
- **What we are taking from it:** two or three specific observations.
- **What we are not taking:** anything about it that does not fit this game.
- **Rights:** ours, licensed (which licence), or link only.

## References and priorities

The most useful references right now are the ones for the top of [[Development Priorities]]: show-off animation and cinematics, then crowd reactions. One clip that shows the quality we mean will settle more than a page of adjectives; see [[Animation Quality Standards]].

## Related

- [[SFX and Music]] for the same rule applied to audio
- [[Blender Asset Pipeline]] for the provenance log of our own assets
