-- Dims a venue for the PERFORMER ONLY: the dark passages of the advanced show-offs (the Tornado's
-- sinking lights, the Galaxy's lights down, ASCENSION's blackout). Nobody else's picture goes
-- darker because someone showed off.
--
-- The interface is fixed; a move's effects module calls it and never touches the venue's lights
-- itself:
--   ShowDim.set(venueId, level, seconds)   level 0 = the venue as it is, 1 = dark, over `seconds`
--   ShowDim.release(seconds)               back to the venue as it is
--
-- What goes down: the venue's own show lights (WorldFX.showLights: the stage's light shaft, the
-- spots and their cones, lasers, searchlights), the world's ambient light (Lighting's Ambient,
-- OutdoorAmbient and Brightness) and the camera's exposure (Lighting.ExposureCompensation, down to
-- EXPOSURE_DOWN stops at level 1: this is what darkens neon, lit windows, signs and bloom too), all on
-- this client only. The performer stays as bright as he was: his key light (CharacterFX's showLight)
-- is raised by ShowDim.boost(), the factor that undoes the exposure. Reduce Effects halves the level.
--
-- A MOVE'S OWN LIGHTS (a light on the ball, a glow on him): multiply their Brightness by
-- ShowDim.boost() wherever the move sets it (every frame, if it animates it); otherwise they are
-- darkened with the venue. Parts and particles a move draws are darkened with the picture: that is
-- usually what a dark passage wants; a move that needs something to stay bright gives it more
-- LightEmission or Brightness while ShowDim.boost() > 1.
--
-- It acts only while the LOCAL player's own move is playing (a spectator's client calls it too, for
-- someone else's move, and nothing happens), and it lets go by itself, whoever called it: when that
-- move ends or is replaced, when its cinematic is skipped, or when the character resets.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local VFX = require(script.Parent.VFX)

local ShowDim = {}

local AMBIENT_DOWN = 0.65 -- at level 1, the ambient light and Brightness lose this share
local EXPOSURE_DOWN = 1.6 -- at level 1, the exposure goes down this many stops
local RELEASE_SECONDS = 0.4 -- when it lets go by itself

local state = nil -- { venue, level, from, to, t0, seconds, base, move, run, character, connection }

-- Required when needed, not at load: CharacterFX loads Moves, which loads the effects modules that
-- load this one; WorldFX and ShowOffController are the game's (the animation lab has neither).
local function lazy(name: string)
	local module = script.Parent:FindFirstChild(name)
	if not module then
		return nil
	end
	local ok, result = pcall(require, module)
	return ok and result or nil
end

local function localMove()
	local CharacterFX = lazy("CharacterFX")
	local rig = CharacterFX and CharacterFX.getRig and CharacterFX.getRig(Players.LocalPlayer)
	return rig and rig.move or nil
end

local function currentRun()
	local ShowOffController = lazy("ShowOffController")
	return ShowOffController and ShowOffController.run or nil
end

local function lights(venue: string, level: number)
	local WorldFX = lazy("WorldFX")
	if WorldFX and WorldFX.showLights then
		WorldFX.showLights(venue, level, 0)
	end
end

local function apply(level: number)
	-- (Lighting is costly to change: only when the level has moved, in steps of a hundredth.)
	if state.applied and math.abs(state.applied - level) < 0.01 and level ~= state.to then
		return
	end
	if state.applied == level then
		return
	end
	state.applied = level
	local base = state.base
	local k = 1 - AMBIENT_DOWN * level
	Lighting.Ambient = Color3.new(base.ambient.R * k, base.ambient.G * k, base.ambient.B * k)
	Lighting.OutdoorAmbient = Color3.new(base.outdoor.R * k, base.outdoor.G * k, base.outdoor.B * k)
	Lighting.Brightness = base.brightness * k
	Lighting.ExposureCompensation = base.exposure - EXPOSURE_DOWN * level
	lights(state.venue, level)
end

local function stop()
	if not state then
		return
	end
	local base = state.base
	Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness = base.ambient, base.outdoor, base.brightness
	Lighting.ExposureCompensation = base.exposure
	lights(state.venue, 0)
	if state.connection then
		state.connection:Disconnect()
	end
	state = nil
end

local function aim(to: number, seconds: number?)
	state.from = state.level
	state.to = math.clamp(to, 0, 1)
	state.t0 = os.clock()
	state.seconds = math.max(seconds or 0, 0)
end

local function step()
	local s = state
	if not s then
		return
	end
	-- Let go by itself: the move ended or was replaced, the cinematic was skipped, or he reset.
	if not s.releasing then
		local run = currentRun()
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local gone = character ~= s.character or not (character and character.Parent) or not humanoid or humanoid.Health <= 0
		if gone or localMove() ~= s.move or (run and run == s.run and run.skipped) then
			s.releasing = true
			aim(0, RELEASE_SECONDS)
		end
	end
	local k = s.seconds > 0 and math.clamp((os.clock() - s.t0) / s.seconds, 0, 1) or 1
	k = k * k * (3 - 2 * k)
	s.level = s.from + (s.to - s.from) * k
	apply(s.level)
	if s.to <= 0 and k >= 1 then
		stop()
	end
end

-- level: 0 = the venue as it is, 1 = dark. seconds: how long the change takes (default: at once).
function ShowDim.set(venueId: string, level: number, seconds: number?)
	local move = localMove()
	if not move then
		return -- not this client's own move: nothing goes darker here
	end
	level = math.clamp(tonumber(level) or 0, 0, 1)
	if VFX.reduceEffects then
		level *= 0.5
	end
	venueId = venueId or "party"
	if state and (state.venue ~= venueId or state.move ~= move) then
		stop() -- another venue or another move: start again from the venue as it is
	end
	if not state then
		if level <= 0 then
			return
		end
		state = {
			venue = venueId, level = 0, from = 0, to = 0, t0 = os.clock(), seconds = 0, move = move, run = currentRun(),
			character = Players.LocalPlayer.Character,
			base = { ambient = Lighting.Ambient, outdoor = Lighting.OutdoorAmbient, brightness = Lighting.Brightness, exposure = Lighting.ExposureCompensation },
		}
		state.connection = RunService.Heartbeat:Connect(step)
	end
	state.releasing = false
	aim(level, seconds)
	step()
end

-- Back to the venue as it is.
function ShowDim.release(seconds: number?)
	if not state then
		return
	end
	state.releasing = true
	aim(0, seconds)
	step()
end

-- How much brighter the performer's own lights must be to look as they did: 2 ^ (the stops the
-- exposure is down). 1 when it holds nothing.
function ShowDim.boost(): number
	return state and 2 ^ (EXPOSURE_DOWN * (state.applied or 0)) or 1
end

-- How dark it is now (0 when it holds nothing): for tests.
function ShowDim.level(): number
	return state and state.level or 0
end

return ShowDim
