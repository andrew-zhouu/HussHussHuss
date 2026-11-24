-- ShowFeel: what a show-off and a converted crowd sound and look like around the move itself.
-- (The move's own sounds are its signature, in Moves.luau; the HUSS is HussFeel's.)
--
-- A show-off, in time:
--   start        the venue's music steps back, so the move has the room (Audio.musicDip)
--   the move     its signature (Moves), then the impact (ShowOffController: the hit, the record
--                scratch, the crowd's gasp)
--   the wave     each guest it reaches turns: a spark where they stand, and for the performer a run
--                of rising ticks keeping pace with the INSPIRED counter (never one sound per guest)
--   whole crowd  the music winds down like a stopped tape and the crowd's chant carries the room
--                until the lock-in track comes in (Notifications, venueLocked)
--
-- The chant: on the venue's beat, one event per beat however many are chanting. It fills in as the
-- crowd converts: feet first, then hands, then voices ("HUSS!" on the third beat, more people the
-- more of them there are), then a kick under the third. A locked-in venue chants every beat. With
-- no voices (the voice failed to load, or `chantVoice` is off) it is the same rhythm on feet, hands
-- and the kick: the instrumental fallback.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Venues = require(game:GetService("ReplicatedStorage").Shared.Venues)

local Audio = require(script.Parent.Audio)
local Crowd = require(script.Parent.Crowd)
local ShowOffController = require(script.Parent.ShowOffController)
local VFX = require(script.Parent.VFX)

local ShowFeel = {}

ShowFeel.chantVoice = true -- false: the instrumental chant
ShowFeel.CHANT_RANGE = 240 -- studs: how far a chanting crowd carries
ShowFeel.lastChant = "" -- what the last chant beat played (the UI lab reads it)
ShowFeel.spent = 0 -- seconds of CPU this module has used, all told (the UI lab's `fx perf`)

local localPlayer = Players.LocalPlayer
local GOLD = Color3.fromRGB(255, 205, 70)

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

-- Sparks where a guest turns: one emitter, moved to each of them.
local spark = nil
local function buildSpark()
	local anchor = Instance.new("Part")
	anchor.Name = "ShowFeelFX"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Parent = VFX.folder()
	local spot = Instance.new("Attachment")
	spot.Parent = anchor
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Texture = VFX.TEXTURES.spark
	e.LightInfluence = 0
	e.LightEmission = 1
	e.Brightness = 2
	e.EmissionDirection = Enum.NormalId.Top
	e.SpreadAngle = Vector2.new(60, 60)
	e.Speed = NumberRange.new(9, 15)
	e.Drag = 4
	e.Acceleration = Vector3.new(0, -14, 0)
	e.Lifetime = NumberRange.new(0.3, 0.5)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 0.05) })
	e.Parent = spot
	return { anchor = anchor, spot = spot, emitter = e }
end

-- The performer's own show: whose ticks these are, and how many have turned so far.
local current = nil -- { venueId, untilTime, count, total, lastTick }

local function onNpcInspired(npc)
	local crowd = npc.crowd
	local venueId = crowd and crowd.venue and crowd.venue.id
	if spark and not VFX.quiet and npc.torso then
		local camera = workspace.CurrentCamera
		local near = not camera or (camera.CFrame.Position - npc.torso.Position).Magnitude < 160
		if near then
			spark.anchor.CFrame = CFrame.new(npc.torso.Position + Vector3.new(0, 1.2, 0))
			spark.emitter.Color = ColorSequence.new(Color3.new(1, 1, 1), crowd.venue and crowd.venue.color or GOLD)
			spark.emitter:Emit(VFX.count(5))
		end
	end
	if Audio.classic or not current or current.venueId ~= venueId or serverNow() > current.untilTime then
		return
	end
	-- Rising ticks: as fast as guests turn, but never closer than a sixteenth note apart.
	current.count += 1
	local clock = os.clock()
	if clock - current.lastTick >= 0.065 then
		current.lastTick = clock
		local k = math.min(current.count, 40)
		Audio.play("ding", { pitch = 0.85 + k * 0.03, volume = 0.55 })
	end
end

-- A show-off starts playing here.
local function onStarted(show)
	if Audio.classic then
		return
	end
	local info, venue = show.info, show.venue
	local now = serverNow()
	if show.loudness > 0.05 then
		-- The music steps back for the move, and comes up again with the crowd's reaction.
		Audio.musicDip(venue.id, show.isLocal and 0.4 or 0.6, math.max(0.3, show.impactAt - now + 0.15))
	end
	if show.isLocal then
		current = { venueId = venue.id, untilTime = info.t0 + info.duration + 1, count = 0, total = show.total, lastTick = 0 }
	end
	-- The whole crowd: the music gives out as the last of them turns.
	local schedule = show.schedule
	if show.total > 0 and info.inspired >= show.total and #schedule > 0 and show.loudness > 0.05 then
		local last = schedule[#schedule].time
		task.delay(math.max(0, last - now - 0.2), function()
			Audio.musicStop(venue.id, 0.9)
			Audio.cue("powerDown", { volume = show.loudness })
		end)
		-- The lock-in track brings it back (Notifications); if it never comes, the venue's own does.
		task.delay(math.max(0, info.t0 + info.duration - now) + 4, function()
			Audio.musicResume(venue.id)
		end)
	end
end

-- The chant ----------------------------------------------------------------------------------------
local lastBeat = {} -- [venue id] = the last beat index chanted

local function chantBeat(venueId: string, beatIndex: number, period: number, beatStart: number, level: number, fraction: number, locked: boolean)
	local big = beatIndex % 3 == 2
	-- Each guest's ball hits the floor a third of a pump into their beat (Crowd hussPose), give or
	-- take their own looseness: the chant lands there.
	local contact = beatStart + period * (locked and 0.3 or 0.3 - Crowd.HUSS_LOOSENESS * 0.5)
	local at = math.max(0, contact - serverNow())
	local played = {}
	local function cue(name: string, volume: number)
		if Audio.cue(name, { volume = volume * level, delay = at }) then
			table.insert(played, name)
		end
	end
	cue("stomp", (big and 1 or 0.7) * (0.55 + 0.45 * fraction))
	if fraction >= 0.25 and not big then
		cue("clap", 0.45 + 0.55 * fraction)
	end
	local voices = ShowFeel.chantVoice and Audio.voicesReady
	if big and (fraction >= 0.6 or locked or not voices) then
		cue("crowdKick", 0.8 + 0.2 * fraction)
	end
	if voices and (big or locked) then
		local people = math.clamp(math.ceil(fraction * 5), 1, 5)
		if locked and not big then
			people = 3
		end
		if Audio.voice("chant", { at = at, count = people, spread = 0.025, volume = (big and 1 or 0.7) * (0.55 + 0.45 * fraction) * level }) then
			table.insert(played, "chant x" .. people)
		end
	elseif not voices and big then
		cue("clap", 0.6 + 0.4 * fraction)
	end
	ShowFeel.lastChant = string.format("%s beat %d%s: %s", venueId, beatIndex % 3 + 1, locked and " locked" or "", table.concat(played, " + "))
	-- The venue's music makes room for its crowd (less for the lock-in track, which is theirs).
	Audio.musicDip(venueId, 1 - (locked and 0.15 or 0.4) * math.min(1, level * (0.3 + fraction)), period * 1.5, "chant")
end

local function updateChant()
	if Audio.classic then
		return
	end
	local now = serverNow()
	-- Only the nearest chanting crowd: two at once would be two rhythms.
	local best, bestDistance = nil, ShowFeel.CHANT_RANGE
	for _, venue in Venues.list do
		local distance = Crowd.distance(venue.id)
		if Crowd.inspiredCount(venue.id) >= 3 and distance < bestDistance then
			best, bestDistance = venue, distance
		end
	end
	if not best then
		return
	end
	local period = 60 / Crowd.bpm(best.id)
	local beatIndex = math.floor(now / period)
	if lastBeat[best.id] == beatIndex then
		return
	end
	local first = lastBeat[best.id] == nil or beatIndex - lastBeat[best.id] > 1
	lastBeat[best.id] = beatIndex
	if first and now - beatIndex * period > period * 0.25 then
		return -- joined late in a beat: start on the next one
	end
	local level = math.clamp(1 - bestDistance / ShowFeel.CHANT_RANGE, 0, 1)
	if level < 0.04 then
		return
	end
	local locked = Crowd.isTownSync(best.id)
	chantBeat(best.id, beatIndex, period, beatIndex * period, level, Crowd.inspiredFraction(best.id), locked)
end

-- Counts the time a handler takes into ShowFeel.spent.
local function timed(handler)
	return function(...)
		local began = os.clock()
		handler(...)
		ShowFeel.spent += os.clock() - began
	end
end

function ShowFeel.init()
	spark = buildSpark()
	Crowd.npcInspired:Connect(timed(onNpcInspired))
	ShowOffController.started:Connect(timed(onStarted))
	RunService.Heartbeat:Connect(timed(updateChant))
end

return ShowFeel
