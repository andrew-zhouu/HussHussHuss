---
area: playtesting
status: log
updated: 2026-11-23
---
# Playtest Log

Dated results, newest first. Entries are not rewritten; a correction is a new entry. Each says what was run, on which build, and what kind of evidence it is. Use the [[Playtest Entry]] template.

Numbers here are a record of what was true on the date. The current values live in the code.

---

## 2026-11-23: the Blender animation pipeline, proven by measurement

**Build:** branch `visual-overhaul`, the working tree that became the pipeline commit. **Evidence:** numbers read from Blender and from a Studio playtest (an assistant's script access and the dev link's `pose` command), Studio captures, and one Studio recording tiled into a contact sheet.

- **Blender MCP** was connected: Blender 5.3.0, the add-on up to date, its data collection off. A probe object was created, keyed, read back and removed.
- **The avatar's rig was measured** in a playtest: R15, fifteen `AnimationConstraint` joints and no `Motor6D`, both on Andrew's avatar and on the character Roblox builds from an empty description. Hip height was 2.1924 on the default character and 2.2347 on Andrew's avatar.
- **IK:** with perfectly straight limbs Blender's solver missed its targets by 0.38 to 0.74 studs. With a small starting bend it reached within 0.0001.
- **Exporter against the maths:** a test pose keyed from known angles exported as the quaternions `CFrame.Angles` gives. Worst difference: 6e-08.
- **Blender against Roblox:** the exported joint values were set on a default R15 character in Studio, standing at a rotated and offset origin, and all sixteen part positions were read back. Worst difference from Blender: 0.0003 studs.
- **Through the game's own code:** the same test clip, played by `ClipPlayer` and `CharacterFX` on the default avatar and frozen at the test frame. Every part and the ball matched Blender to the three decimals printed.
- **On Andrew's avatar:** the feet's centres were 0.155 and 0.165 studs above the floor (0.156 on the default rig) and within 0.02 studs of their marks. The ball sat in the hand.
- **FBX:** the exported file was re-imported into Blender: sixteen bones with Roblox's part names, the right parents, baked keys, no control bones. It was not imported into Roblox.
- **Headless:** `blender --background --python tools/blender/make.py -- windmill_dunk` rebuilt the rig and the move from the repository and wrote all four outputs.
- **First run of the Windmill Dunk clip in the game** (work in progress), recorded in Studio from a fixed camera and tiled: the pound dribble, the hop back, the jump, the smash, the ball leaving and returning, the catch and the last pose all happened in order. The old impact flash and smoke hid the landing for most of a second, and the avatar was small and dark against the night sky from that camera.
- **Not checked:** motion by eye (the recording was 15 frames a second and was looked at as stills); sound; a second player; a phone; avatars other than those two; avatars scaled up by LOCK IN.

## 2026-11-23: the `visual-overhaul` branch from a fresh clone

**Build:** commit `fc578fc` on `visual-overhaul`, cloned from GitHub into an empty folder. **Evidence:** `tools/check_vault.py`, file hashes.

- The vault check passed in the clone: 52 notes, 4 canvases, 20 attachments, 625 links. Nothing the notes point at exists only on the working computer.
- The clone's `vault/.obsidian/` held the two tracked settings files and nothing else.
- Both project files were built with Rojo 7.6.1. The development build was **byte-identical** to the validated build from `main`, and the release build matched the hash recorded for `main`. The branch changes documentation and adds one script; it does not change the game.
- **Not checked:** the clone was not opened in Obsidian or in Studio.

## 2026-11-23: the knowledge base opens in Obsidian

**Build:** branch `visual-overhaul`, documentation only; no game code changed. **Evidence:** screen captures of Obsidian 1.15.1 on Andrew's PC, taken by Claude through desktop control; `tools/check_vault.py`.

- The vault was already open in Obsidian. It was then reloaded (*Reload app without saving*) so that it started from the two tracked settings files, and it came back with the same notes.
- Seen rendering as intended, some before the reload and some after: `Home` (properties with `updated` shown as a date, links resolved, the callout); `Baseline Screenshots` (an embedded capture, the warning callout); `SHOW OFF Moves` (the `sources` list, an embedded capture, a callout, the table of moves, 19 backlinks counted); the `Visual Overhaul Roadmap` canvas (cards, group, arrows).
- After the reload, *Insert template* listed the four templates, so the template folder setting is applied. Obsidian wrote `app.json` back with every setting intact.
- Obsidian rewrote the one canvas that was opened in its own file layout, and `app.json` without a final newline. The content was identical both times. All four canvases and both settings files are now stored the way Obsidian writes them, so opening the vault does not leave changes in Git.
- `tools/check_vault.py`: 52 notes, 4 canvases, 20 attachments, 625 links, no problems. Run on a copy with faults planted in it, it reported each one.
- **Not checked:** other windows hid the middle of the Obsidian window from the captures, so every note was seen only along its left side and bottom edge. Most notes and three of the four canvases were checked by the script alone, not looked at. Graph view, search, the mobile app, a second computer and a vault opened from a fresh clone were not tried.

## 2026-11-23: clean clone rebuilds and runs

**Build:** commit `2d014eb` on `main`. **Evidence:** file hashes, Studio console, dev-link commands.

- A fresh clone from GitHub, built with `tools/dev.ps1 build`, produced a place file **byte-identical** to the working build. The release project file matched too. Rojo builds are deterministic.
- That build was opened in a second Studio window and played: the world built (3,108 parts), server and client reported ready, 16 taps on the court filled the lock-in meter, a show-off at the party was accepted, and the in-engine simulation gave the same first LOCK IN time as before.

## 2026-11-23: training zones and permanent unlocks

**Build:** commit `54f6847`. **Evidence:** scripted playtest (`tools/playtest.js`), both simulators, dev-link checks, Studio captures.

**Scripted first session** (real taps at about five a second, real walking, real remotes):

- A fresh profile in the alley court got no bonus; the street paid plain energy; the starter court locked in at its multiplier after 20 HUSSes.
- OVERTIME unlocked at 7:37 of play. The simulator predicted 7:26.
- The walk from the party to the club took 18 seconds.
- The first show-off at the club paid about two and a half times the last one at the party.
- The alley court locked in above its base multiplier, because Lock-In Focus had been bought.
- A **real LOCK IN** reset the run and **kept OVERTIME and the alley court**. Both survived a save and reload (in-memory store). The first show-off of the new run was accepted at OVERTIME.

**Simulators** (offline and in-engine agreed to the second):

| Milestone in a first run | Minute |
| --- | --- |
| OVERTIME unlocked | 7:26 |
| Third move / third ball | 9:56 / 13:43 |
| Fourth move / fourth ball | 19:14 / 26:13 |
| Fifth move / fifth ball | 34:37 / 42:23 |
| Whole club converted in one show | 45:10 |
| First LOCK IN available | 48:04, after 134 show-offs |

Later runs: about 30, 30, 33 and 47 minutes for runs two to five, then much longer (about 149 minutes by run seven).

**Against the previous build**, same simulator: the club at 7.4 minutes instead of 7.6; the first LOCK IN at 48 instead of 50; runs two to five at 30, 30, 33, 47 instead of 36, 35, 40, 62.

**Strategies that must not win** (minutes to LOCK IN in runs one, two and four; normal play is 48, 30, 33):

| Strategy | Result |
| --- | --- |
| Never leave the starter party and court | 167, 103, 133 |
| Perform at OVERTIME but skip training zones | 89, 60, 92 |
| Stop tapping once Auto-HUSS exists | 171, 117, 181 |
| Tap twice as fast | 42, 26, 28 |

Permanent unlocks by themselves moved any run by three minutes or less.

**Dev-link checks:**

- The bonus drains after leaving a zone: under half left after half a second, gone by 1.7 seconds.
- Auto-HUSS alone on the court for four seconds earned no bonus; with the meter already full it did.
- Buying Lock-In Focus while standing in a zone raised the meter's ceiling at once on server and client.
- The guide marker to a zone works. It could not be seen in a capture; it was confirmed by state and by turning its always-on-top setting off.

**Console:** clean. One repeated asset warning comes from the test account's avatar, not from the game.

## 2026-11-23: venue expansion (OVERTIME)

**Build:** commit `ec9843d`. **Evidence:** two scripted runs, simulators, Studio captures, dev-link checks.

- Scripted run at about five taps a second: club unlocked at 7:36, 18-second walk, 28 show-offs in the session, 8 of them at the club. A second run at about eight taps a second unlocked at 6:47.
- A locked stage refused the show-off with a message and showed a red ring. The first visit paid the finder's fee. The unlock card and guide marker appeared.
- A club show-off fired the CO2 jets and put the performer's name on the LED wall. A whole-club lock-in turned everything orange, the bouncers and the line outside started HUSSing, and the signs flipped.
- Roadworks, hoardings and alley fences stopped the player.
- Script cost with both crowds present: about 1 to 2 milliseconds a frame for crowds, about 1 for venue effects. Studio was capped at 15 frames a second, so no frame rate was measured.

> [!warning] Superseded rule
> In this build a LOCK IN took OVERTIME away again. That rule was reversed the same day; see [[Decision Log]].

## 2026-11-23: first playable build

**Build:** commits `b188a55` through `d7096d8`. **Evidence:** Studio playtests and captures made at the time.

The first vertical slice, then retention, the store framework, leaderboards and a feel pass. The detailed results of those sessions were not carried into this vault. The commit messages in Git are the record; the captures are numbers 01 to 07 in [[Baseline Screenshots]].

---

## Related

- [[Verification Status]] for the running summary of what is and is not verified
- [[Evaluation Criteria]] for what future entries should check
- [[Balancing]] for how the simulators work
