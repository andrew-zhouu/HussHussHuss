-- Development switches. Everything here is ignored outside Roblox Studio, except the rollbacks
-- meteorDunkLegacy, showMinLegacy and rewardsLegacy (below), which are honoured everywhere. A pilot switch
-- (tornadoPilot) is ignored outside Studio even when it is true.
-- (The scripted playtest lives outside the game: node tools/playtest.js)

return {
	-- SHOW OFF's minimum and a cheer's refill are shares of the driven tank (Formulas.derive) since
	-- 2026-11-30. The rollback: true takes them on the whole tank again, as before, in every game
	-- (set it here); in a Studio playtest it is also switched for the session with the dev link
	-- (`server showmin old|new`). Read on the server.
	showMinLegacy = false,

	-- Since 2026-12-01 a reward is N times the best show-off of THIS run, does not count towards LOCK IN, and a
	-- code pays no flat amount (Formulas.rewardBasis, RetentionService). The rollback: true restores the rule
	-- before (the best show-off ever, counted, flat amounts, a floor of Config.DAILY_MIN_REWARD_LEGACY), in every
	-- game (set it here). Read on the server and the client (the REWARDS window's amounts).
	rewardsLegacy = false,

	-- Print a simulated greedy-player economy timeline on server start.
	economySim = false,

	-- Keywords to look up in Roblox's licensed audio library on server start (prints [AUDIO] lines).
	audioSearch = {},

	-- Move 6 is the rebuilt Meteor Dunk (the MeteorDunk clip with its own cameras, effects and
	-- sound: Moves.luau, MeteorFX.luau), approved by Andrew on 2026-11-30. The rollback: true plays
	-- the previous procedural move instead, in every game (set it here); in a Studio playtest it is
	-- also switched for the session with the dev link (`meteor old|new`) or F8. Read on the client.
	meteorDunkLegacy = false,
	-- The Meteor Dunk with none of its own effects and every shared effect off (body, ball, camera
	-- and venue only), for recordings in which particles cannot hide a camera problem:
	-- `meteor camera on|off`. Studio only.
	meteorCameraOnly = false,

	-- Move 5, TORNADO HANDLES "THE EYE", is being rebuilt as a clip (the TornadoHandles clip with its
	-- own camera per venue: Moves.luau). Until Andrew has played it the previous procedural move stays
	-- the production move: the new one plays only while this is true, and only in Studio (the reverse
	-- of a rollback switch). In a Studio playtest it is also switched for the session with the dev
	-- link (`tornado on|off`) or F8. Read on the client.
	tornadoPilot = false,
	-- The Tornado pilot with none of its own effects and every shared effect off (body, ball, camera
	-- and venue only), for recordings in which particles cannot hide a camera problem:
	-- `tornado camera on|off`. Honoured by the move's effects module (TornadoFX.luau). Studio only.
	tornadoCameraOnly = false,

	-- Move 7, GALAXY DRIBBLE, rebuilt as a clip (Clips/GalaxyDribble, GalaxyFX.luau): a pilot like the
	-- Tornado's, played only in Studio while this is true (`galaxy on|off`, F8 cycles the pilots).
	galaxyPilot = false,
	-- The Galaxy pilot plays SOLAR (Clips/GalaxySolar, SolarFX.luau); true plays FIRST LIGHT instead: `galaxy firstlight on|off`.
	galaxyFirstLight = false,
	-- The Galaxy pilot with none of its own effects and every shared effect off: `galaxy camera on|off`.
	galaxyCameraOnly = false,

	-- Move 8, ASCENSION, rebuilt as a clip (Clips/Ascension, AscensionFX.luau): a pilot like the
	-- Tornado's, played only in Studio while this is true (`ascension on|off`, F8 cycles the pilots).
	ascensionPilot = false,
	-- The ASCENSION pilot with none of its own effects and every shared effect off: `ascension camera on|off`.
	ascensionCameraOnly = false,
	-- With the pilot on, move 8 is GLORY (Clips/AscensionGlory, GloryFX.luau); this plays the earlier pilot,
	-- THE MIRROR BALL (Clips/Ascension, AscensionFX.luau), instead: `ascension mirrorball on|off`.
	ascensionMirrorBall = false,
}
