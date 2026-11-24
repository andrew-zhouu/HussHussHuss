---
area: playtesting
status: log
updated: 2026-11-23
---
# Decision Log

Decisions that shaped the game, newest first, with who made them and why. Entries are not rewritten; if a decision is reversed, add a new entry that links back. Use the [[Decision Entry]] template.

"Andrew" means a direction he gave. "Claude" means a call made during development that he may want to change.

---

## 2026-11-23: what a show-off earns is announced after the show

**By:** Claude. **Status:** in force; easy to change. Andrew may want different timing.

A rank-up, a new move or ball, a venue or training zone unlocking, a venue lock-in and a reward now wait until the player's own cinematic and its payout card are over, and then play one at a time. **Why:** the server pays the moment a show-off starts, so these arrived during the cinematic: the rank-up banner landed on the move's title and the venue card covered the whole move, at the one moment the game is built around. Two that arrived together were also drawn on top of each other. **Cost:** the guide to a newly unlocked venue starts several seconds later than it did; the scripted playtest was changed to wait for it. A timed bonus is shown with the time it has left, not the time it started with.

## 2026-11-23: camera knocks and flashes follow Roblox's Reduce Motion setting

**By:** Claude. **Status:** in force.

For a player who has Reduce Motion on in the Roblox menu, shake, jolt, the field-of-view punch and the screen flash are cut to a fraction. Nothing else changes. **Why:** the brief asks for accessibility, the new sequence adds camera motion, and Roblox already gives players this switch, so it costs them nothing to find and us no interface. A switch of our own stays an idea in [[Camera Feedback]].

## 2026-11-23: a clip brings its own camera, cuts included

**By:** Claude. **Status:** in force for moves with a clip.

A move animated in Blender has its camera animated there too, and the game plays it instead of the shared three-shot plan. The Windmill Dunk has five shots. This answers the open question that was in [[Show-Off Cinematics]]. **Why:** a pose is only as good as the place it is seen from, and the two were being changed together on every pass: the ball went from behind the head to over it because of where the camera was. The last shot is held to the move's final frame and the camera glides home afterwards, with control already returned, so the finishing pose is not cut short and nobody waits for the camera. **Cost:** five shots in under five seconds is fast cutting, and whether that tires on the hundredth viewing is untested.

## 2026-11-23: a disc of light behind the performer in the air

**By:** Claude. **Status:** in force for the Windmill Dunk. A creative call Andrew should look at.

From take-off to the smash a large pale disc hangs behind the performer as each viewer sees them, and the light on their front dims, so the flight is a silhouette. **Why:** avatars are whatever the player wears, often dark, and the venues are dark; against a night sky the first version was a shadow on a shadow. A silhouette reads on every avatar. Outdoors it passes for a moon. In the club it is plainly a disc of light, which is the weaker half of the idea.

## 2026-11-23: the move tells the crowd what to do; crowd reactions are typed, not animated in Blender

**By:** Claude. **Status:** in force.

Every show-off now gives the crowd a script: when to start watching, when the big moment lands, the performer's HUSS beats, and optionally a shockwave with an origin and a speed. The reactions themselves are five short clips of hand-typed keys in `CrowdClips.luau`. **Why a script:** the crowd's timing used to be fixed fractions shared by every move, so it could not follow a move with its own rhythm. **Why not Blender:** a crowd figure is six rigid boxes with no skeleton, and a reaction is a dozen numbers at five moments; a rig, an exporter and a clip format for that would be machinery around nothing. If the figures get joints, this decision should be revisited ([[Crowd Choreography]]). The server is not involved: it still stores only who is inspired and until when.

## 2026-11-23: the Windmill Dunk's HUSS beats moved earlier

**By:** Claude. **Status:** in force. Corrects part of the entry below ("the Windmill Dunk keeps its length and its beats").

The move is still exactly as long as `Config` says and its impact is still within a frame of the shared one. Its three HUSS beats are now a few frames earlier than the shared ones. **Why:** with the third beat where it was, the finishing pose was reached a quarter of a second before the move ended and was never seen. Moving the beats up lets it be held. The beats are picture and sound only; nothing about the payout depends on them.

## 2026-11-23: the Windmill Dunk keeps its length and its beats

**By:** Claude. **Status:** in force.

The authored Windmill Dunk is exactly as long as `Config` says the move is, its impact lands within a frame of where the old one did, and its three HUSS beats are where they were. The performer ends on the mark they started from. **Why:** a move's length and the time of its payoff are pacing, and pacing is balance; this phase is not allowed to change the economy. The root of the avatar does not travel during a show-off, so a move that ended anywhere else would snap back.

## 2026-11-23: show-off moves are baked clips, not uploaded Roblox animations

**By:** Claude. **Status:** in force; reversible, because every move also exports an FBX with Roblox's bone names.

A move animated in Blender is exported as one pose per frame and played by our own code ([[Animation Clip Pipeline]]). **Why:** Roblox's `Animator` only plays uploaded animation assets, an upload is an action on Andrew's account and ties the asset to an owner, and the ids Studio can make locally do not work in a live game. A baked clip needs no upload and no permission, rebuilds from the repository, plays the same in Studio and live, and puts the body, the ball, the camera and the events on one clock. The game already drove joints itself, which is the documented pattern for scripted motion. **Cost:** clip files are tens of kilobytes of generated numbers; we do not get Roblox's blending or retargeting; each client plays the same data instead of receiving a replicated animation.

## 2026-11-23: moves are authored on a rig generated from the real avatar

**By:** Claude. **Status:** in force.

The Blender rig is built by script from joint positions measured on Roblox's default R15 character in a playtest. **Why:** it puts every pivot exactly where Roblox has it, it is ours (no third-party rig file in the repository), and it can be rebuilt when Roblox changes the avatar. The measurement showed that every avatar joint is now an `AnimationConstraint`, which older notes only suspected. See [[Rigging and Animation Export]].

## 2026-11-23: phase 1 of the animation overhaul

**By:** Andrew. **Status:** in force.

Establish a reliable Blender to Roblox animation pipeline and use it for one show-off sequence of real quality: the move, the crowd's response to it, and the camera, effects and sound around it. *"I would rather you devote substantial effort to one exceptional sequence than create eight mediocre replacements."* Do not expand the map, add venues, change the economy significantly or redesign the UI. Keep the previous implementation as a fallback until the replacement is verified, and do not merge into `main` until the new animation has been tested and reviewed. *"Do not mistake technical success for visual quality."*

## 2026-11-23: a script checks the vault

**By:** Claude. **Status:** in force; easy to change.

`tools/check_vault.py` fails when a link, a property, a source path or a canvas card in the vault no longer holds, and is run before vault changes are committed. Canvases and the two tracked settings files are stored exactly as Obsidian writes them. **Why:** notes point at source files by path and at each other by name, so a rename breaks them without anyone noticing; and a file stored in any other layout shows up as changed in Git the first time Obsidian touches it. See [[About This Vault]].

## 2026-11-23: priorities for the visual overhaul

**By:** Andrew. **Status:** in force.

The next phase is an animation and visual-quality overhaul, in this order: show-off animations and cinematics, crowd reactions and synchronized animation, core HUSSing animation, UI/VFX/SFX and camera feedback, environment and models. Blender MCP, original animations and custom assets are the means. See [[Development Priorities]].

## 2026-11-23: a knowledge base in the repository

**By:** Andrew. **Status:** in force.

An Obsidian vault in `vault/`, tracked in Git, documenting the real game and the planned visual work, usable across sessions and computers. Built and planned material are kept visibly apart, tuning values are not duplicated, and third-party artwork is not committed. See [[About This Vault]].

## 2026-11-23: how the vault is tracked

**By:** Claude. **Status:** in force; easy to change.

Git tracks notes, canvases, `Attachments/` and two settings files. Everything else under `.obsidian/` stays local, as does any folder named `_local`. Our own screenshots moved from `docs/screenshots/` into the vault so notes can embed them. **Why:** workspace state and plugin data differ per machine and can hold secrets; reference images we cannot redistribute still need somewhere to sit locally.

## 2026-11-23: repository conventions

**By:** Claude, at Andrew's request to set up GitHub. **Status:** in force.

- Private GitHub repository; `main` is the validated branch; one branch per piece of work, merged on Andrew's approval; no force pushes.
- Rojo pinned to one version in `rokit.toml`.
- Git LFS for art formats under `assets/` only. **Why:** binary sources bloat history permanently, and moving them to LFS later would mean rewriting history.
- The starter-kit documents moved to `docs/starter-kit/`. **Why:** they describe a different game and workflow.

## 2026-11-23: training zones use the existing lock-in meter

**By:** Andrew (the requirement), Claude (the design). **Status:** in force.

Andrew asked for training zones with increasing HUSS Energy multipliers that *"integrate cleanly rather than duplicating existing bonuses."* The court already had a meter worth a fixed bonus, so a zone now sets that meter's strength rather than adding a second multiplier, and the Lock-In Focus upgrade stretches every zone's bonus. The alley court unlocks together with OVERTIME. See [[Training Zones]].

Also decided then, by Claude: the meter fills in about half as many HUSSes as before (most refills were shorter than the old ramp, so the full bonus was rarely reached); it drains within about a second of leaving a zone; Auto-HUSS alone never earns the bonus; prices from the third ball and move onward and the LOCK IN requirement were re-fitted so the first LOCK IN stayed on target.

## 2026-11-23: venue unlocks are permanent

**By:** Andrew. **Status:** in force. **Reverses** the entry below.

*"Once a player unlocks a party venue, they should retain access to showing off there permanently, including after LOCK IN rebirths. I want players to feel like they've genuinely graduated to more prestigious venues rather than repeatedly losing access."* The requirement became all-time HUSS Power, recorded in the profile once met. See [[Venue Unlocks]].

## 2026-11-23: the club is re-earned every run

**By:** Claude. **Status:** reversed the same day (see above).

OVERTIME originally required an amount of HUSS Power earned in the current run, so each LOCK IN locked it again. **Why at the time:** to keep stronger players passing through the starter party where beginners could see them. Andrew preferred permanence.

## 2026-11-23: the simulator models the meter's ramp and real walking

**By:** Claude. **Status:** in force.

The first simulator assumed the lock-in meter was almost always full and under-counted walking, which made it about a tenth too fast. It was corrected, and earlier figures quoted from it (the club at about six and a half minutes) were superseded by re-measured ones. See [[Balancing]].

## 2026-11-23: one new venue, walkable, gated only on performing

**By:** Andrew. **Status:** in force.

Keep the court and the starter mansion where they are and extend the town along its streets. Everyone can walk into every venue; only showing off is gated. Walking is the main way to travel; fast travel is a later convenience. Prefer fewer, better-developed locations. The venue built was OVERTIME (name and concept by Claude). See [[Town Overview]].

## 2026-11-23: no full UI redesign yet

**By:** Andrew. **Status:** in force until the UI pass starts.

New UI follows a consistent, reusable style based on his references; the comprehensive UI, VFX, SFX and game-feel overhaul is its own later pass. Hence the "design foundations" in `Kit.luau` and the two generations of UI. See [[UI System]].

## 2026-11-23: everything from code, the place as a build artifact

**By:** Claude. **Status:** in force; under review for assets.

The map, crowds, UI and effects are generated at runtime and the place file is built by Rojo. **Why:** the editor-sync links did not survive Studio restarts, and a code-only project is reproducible and fully versioned. **Consequence:** all visuals are procedural, which is what the overhaul now changes. Authored assets need the pipeline in [[Blender Asset Pipeline]].

## 2026-11-23: licensed library audio only

**By:** Andrew (the rule), Claude (the choice of sounds). **Status:** in force.

*"Use original or appropriately licensed assets and audio. Do not assume a viral meme's original sound recording is free to use commercially."* All audio is from Roblox's licensed libraries; nothing comes from the meme. See [[SFX and Music]].

## 2026-11-23: founding brief

**By:** Andrew. **Status:** in force.

The game, its premise and its pillars. Publishing and spending Robux need his approval. See [[Game Vision]].

---

## Related

- [[Playtest Log]]
- [[Known Issues]]
