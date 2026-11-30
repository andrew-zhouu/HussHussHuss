-- Development switches. Everything here is ignored outside Roblox Studio, except the rollback
-- meteorDunkLegacy (below), which is honoured everywhere.
-- (The scripted playtest lives outside the game: node tools/playtest.js)

return {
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
}
