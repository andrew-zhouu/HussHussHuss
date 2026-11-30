-- Development switches. Everything here is ignored outside Roblox Studio.
-- (The scripted playtest lives outside the game: node tools/playtest.js)

return {
	-- Print a simulated greedy-player economy timeline on server start.
	economySim = false,

	-- Keywords to look up in Roblox's licensed audio library on server start (prints [AUDIO] lines).
	audioSearch = {},

	-- The rebuilt Meteor Dunk (move 6), a pilot until Andrew approves it: on, move 6 plays the
	-- MeteorDunk clip with its own camera, effects and sound (Moves.luau, MeteorFX.luau); off, it is
	-- the move it always was. Read on the client; switched for the session with the dev link
	-- (`meteor on|off`) or F8 in a playtest.
	meteorDunkPilot = false,
	-- The pilot with none of its own effects (body, ball, camera and venue only), for recordings
	-- in which particles cannot hide a camera problem: `meteor camera on|off`.
	meteorCameraOnly = false,
}
