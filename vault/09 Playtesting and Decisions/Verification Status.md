---
area: playtesting
status: reference
updated: 2026-11-23
---
# Verification Status

The running answer to "do we actually know that works?". Update it whenever something moves from one list to the other. The evidence is in [[Playtest Log]].

## Verified

| What | How it was verified | When |
| --- | --- | --- |
| The whole loop from a fresh profile to the second venue | Scripted playtest with real taps, walking and remotes | 2026-11-23 |
| Show-off gating: a closed stage refuses, an open one pays | Scripted playtest and dev-link checks | 2026-11-23 |
| Venue and zone unlocks survive a real LOCK IN and a save and reload | Scripted playtest; in-memory store | 2026-11-23 |
| Training zones: plain on the street, bonus on the court, alley locked until OVERTIME, bonus drains on leaving, Auto-HUSS alone earns none | Scripted playtest and dev-link checks | 2026-11-23 |
| Pacing of a first run and of later runs | Offline simulator and in-engine simulator agree; scripted playtest within seconds of both at the first milestone | 2026-11-23 |
| Degenerate strategies lose to normal play | Simulator, `exploits` mode | 2026-11-23 |
| Whole-venue lock-in at the club: lights, crowd, extras, signs | Studio capture and dev-link | 2026-11-23 |
| Players cannot leave the playable area at the roadworks and fences | Walked into them in a playtest | 2026-11-23 |
| Touch layout: menu and HUSS button do not overlap each other | Forced touch layout in Studio | 2026-11-23 |
| A fresh clone from GitHub rebuilds the identical game and it boots | File hashes; second Studio window | 2026-11-23 |
| Script cost of crowds and venue effects | `perf` command, Studio | 2026-11-23 |
| This vault opens in Obsidian from the tracked settings: properties, links, embeds, callouts, a table, a canvas, the templates | Captures of Obsidian with part of the window hidden; `tools/check_vault.py` for every link | 2026-11-23 |
| The vault is complete in Git, and the `visual-overhaul` branch builds the same game as `main` | Fresh clone from GitHub: vault check, file hashes of both builds | 2026-11-23 |
| A pose made in Blender is the same pose on a Roblox avatar: joints, pelvis travel, ball in hand | Part positions read back in Studio and compared with Blender; the game's `pose` command | 2026-11-23 |
| The animation pipeline rebuilds a move from the repository with one headless Blender command | Ran it | 2026-11-23 |

## Not verified

> [!warning] Unverified
> Nothing below has been confirmed. Do not describe any of it as working.

**Needs more than one person**

- Chains between different players, cheering, and what a spectator really sees and hears.
- Anything about a busy server.

**Needs a real device**

- Everything on a phone or tablet: layout, thumb reach, performance, readability.
- Real frame rate. Studio caps an unfocused window at 15 frames a second.
- Whether our HUD overlaps Roblox's player list, chat or mobile controls. Captures do not include them.

**Needs ears**

- Every sound and track. All were chosen by title and description.
- The mix: relative levels, the muffling outside venues, the record scratch.

**Needs a published place**

- Saving to real DataStores, session locking between servers, leaderboards.
- Game passes and developer products. Their ids are still `0`.

**Needs a person's eyes**

- Motion. Captures are stills; no animation has been judged for timing or feel by anything but those. This includes the Windmill Dunk clip: it has been looked at as contact sheets and a 15-frames-a-second recording, never by a person at full speed.

**Code paths never exercised**

- Requirements based on rank, on LOCK IN level, or on power in a single run. Only all-time power and "be on another venue's list" are in use.
- A training zone unlocking by itself, apart from its venue.
- Avatars that are not R15. The code skips them, so they would get no HUSS or show-off animation.
- Very long sessions and high LOCK IN levels.
- A clip on an avatar scaled up by LOCK IN, or on body shapes very different from the two measured.
- The guard that leaves a character's pose alone on frames Roblox did not animate it (`Animator.EvaluationThrottled`). It needs a second, distant player to show up.

**Tooling**

- Installing Rojo through Rokit from `rokit.toml`. Builds were verified with a hand-installed Rojo.
- Pushing a file through Git LFS to GitHub.
- A second physical computer.
- This vault in Obsidian from a fresh clone, on a second computer, or on a phone. Most notes were checked by script and not looked at in Obsidian.
- Importing our FBX into Roblox's Animation Editor. The game does not need it; the file is kept so a move could be published as a Roblox animation later.
- Models, textures and audio through Blender. Only animation has been done.

## How something gets verified

1. Decide what evidence would settle it. A capture, a state read-out, a simulator result and a person watching are different kinds.
2. Run it and write a [[Playtest Entry]] in [[Playtest Log]].
3. Move the line here, with the date.

## Related

- [[Known Issues]]
- [[Visual Verification]]
- [[Evaluation Criteria]]
