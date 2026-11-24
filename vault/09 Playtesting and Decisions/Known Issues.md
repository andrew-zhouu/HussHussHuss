---
area: playtesting
status: reference
updated: 2026-11-23
---
# Known Issues

Things that are wrong, missing or awkward in the game and its tooling as of the date above. Each says how we know. Remove an item when it is fixed and note the fix in [[Playtest Log]].

## In the game

**Lock-in spark streaks never appear.** `CharacterFX` builds an emitter meant to follow the lock-in meter, but nothing calls `CharacterFX.setLocalFocus`, so its rate stays at zero. *Found by reading the code while writing this vault, 2026-11-23.*

**The impact effect hides the landing.** The shared impact flash and smoke fill the screen for most of a second, exactly when the new Windmill Dunk is in its landing pose. *Seen in a Studio recording, 2026-11-23.* To be redesigned with the move; see [[VFX]].

**Other players' HUSSing has no third-beat accent.** Their pump is driven by a rate-limited beat counter that does not say which HUSS was the big one. *From the code.*

**Four sound effects are defined and never played:** `sub`, `buzzer`, `zap`, `whoosh`. *From the code.* See [[SFX and Music]].

**Avatars that are not R15 are not animated.** The code returns early for them, and nothing in the project forces R15. Whether a non-R15 avatar can even join depends on a game setting chosen at publishing time. *From the code; not tested.*

**Runs become very long several LOCK INs in.** About 149 minutes by the seventh run in the simulator, because the requirement grows faster than the multiplier. A third venue and training zone are the intended answer and are not part of the current phase. *From the simulator, 2026-11-23.* See [[Balancing]].

**Rewards scale with the best show-off ever, including after a LOCK IN.** A daily reward or playtime gift claimed early in a new run is worth many of that run's early show-offs. It may be fine, but it has not been evaluated. *From the code.*

**The store sells nothing.** Game passes and developer products have id `0`, so they show as coming soon. Creating them is Andrew's call. *By design.*

**Two generations of UI.** Newer screens use the design foundations, older ones do not. A full redesign is planned as its own pass. See [[UI System]].

**The game's defining sound is a stock effect.** See [[SFX and Music]].

## In the tooling

**`dev.ps1 cycle` closes every Studio window named for the place,** from any folder, without saving. Intended for the main checkout; dangerous if a second clone is open on the same machine. See [[Build and Tooling]].

**Studio captures leave things out:** Roblox's own interface and always-on-top markers. See [[Visual Verification]].

**Studio's MCP `execute_luau` and game-tree search have failed in assistant sessions** with "datamodel_type is required". The dev link and `tools/studio-mcp.js` are the working alternatives. *Seen repeatedly on 2026-11-23; cause not confirmed.*

**A repeated asset warning in the console** ("Asset type does not match requested type") comes from the test account's avatar. It is not from the game and can be ignored.

**The local project folder is still named `WaveSurvival`** on the main development PC, from the starter kit. The repository and the place are named `HussHussHuss`. Cosmetic.

## Not issues, but easy to mistake for them

- A warning that DataStores are unavailable, and "TEST SESSION - NOT SAVED" in the HUD, are expected in an unpublished place.
- Studio asking whether to save when it closes: choose Don't Save. The place is a build artifact.

## Related

- [[Verification Status]]
- [[Polish Backlog]]
