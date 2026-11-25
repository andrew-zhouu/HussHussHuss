-- CrowdReact: the audience. How a crowd answers what happens in front of it, beyond the chant
-- (ShowFeel): cheers, call-outs and whistles, confetti, and a hype that builds with what it sees and
-- settles when nothing happens. A crowd that has not turned gives ordinary HUSSing nothing; a crowd
-- that has turned answers the player's momentum; big moments get big answers.
--
-- In time:
--   a guest turns       they call out as they turn, from where they stand: a HUSS! in one of the
--                       crowd's voices, or a whoop. Every one for a small wave, then a few a second
--   the impact          by how much of the crowd the move turns (`tierOf`):
--                         1  a few        applause, a few call-outs, a little confetti from the stage
--                         2  about half   the party going off (yells, applause), cannons of confetti
--                         3  most         the crowd surging, whistles, big cannons
--                         4  everyone     the same at the impact; then, as the last guest turns and
--                                         the music stops (ShowFeel), a second, bigger eruption:
--                                         cannons, confetti over the whole floor, whooping under the
--                                         chant (`bed`)
--   the chant           after its big third HUSS, someone calls out: rarely for a calm crowd, nearly
--                       every time for an excited one, whistles too once it is wild
--   the player HUSSing  in front of a crowd that has turned, hype climbs on the big beats, more the
--                       higher the momentum; reaching locked in there is an ovation (once a streak)
--   the tank fills      a fountain of gold confetti at the player's feet as the big HUSS lands, a
--                       power hit; a turned crowd nearby cheers
--
-- Hype (each venue, 0..1) rises with conversions, impacts and momentum and falls back over about
-- twenty seconds; a chanting crowd keeps some. It sets how often the crowd calls out, the bed, and
-- the chant's lift. Everything here is off with ShowFeel.reactions "previous" or the classic sounds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)
local Venues = require(ReplicatedStorage.Shared.Venues)
local Audio = require(script.Parent.Audio)
local CharacterFX = require(script.Parent.CharacterFX)
local Crowd = require(script.Parent.Crowd)
local HussController = require(script.Parent.HussController)
local HussFeel = require(script.Parent.HussFeel)
local ShowFeel = require(script.Parent.ShowFeel)
local ShowOffController = require(script.Parent.ShowOffController)
local SoundBank = require(script.Parent.SoundBank)
local State = require(script.Parent.State)
local VFX = require(script.Parent.VFX)
local WorldFX = require(script.Parent.WorldFX)
local Hud = require(script.Parent.UI.Hud)

local CrowdReact = {}

-- Layers the sound lab can switch off to compare.
CrowdReact.cheers = true -- cheers, call-outs, whistles, the bed
CrowdReact.confetti = true
CrowdReact.joins = true -- guests calling out as they turn
CrowdReact.last = "" -- the last reaction (the sound lab shows it)
CrowdReact.spent = 0 -- seconds of CPU this module has used, all told (the sound lab's `fx perf`)

local localPlayer = Players.LocalPlayer

local HYPE_FALL = 0.045 -- per second: from full to calm in about twenty seconds
local TIER_HYPE = { 0.25, 0.45, 0.7, 1 }
local LOCKED_DRIVE = 0.7 -- HussFeel's locked in

local CONFETTI_COLORS = {
	Color3.fromRGB(255, 205, 70), -- gold
	Color3.fromRGB(255, 90, 170), -- pink
	Color3.fromRGB(110, 230, 255), -- cyan
	Color3.fromRGB(150, 255, 90), -- lime
	Color3.fromRGB(255, 255, 255),
}
-- How a burst of confetti flies. Squares, fluttering (their squash flips back and forth), thrown
-- hard and then caught by the air.
local CANNON = { size = 0.42, sizeSpread = 0.12, lifetime = NumberRange.new(2.6, 4.2), speed = NumberRange.new(38, 58), spread = Vector2.new(14, 14), drag = 2.6, gravity = 9 }
local PUFF = { size = 0.32, sizeSpread = 0.08, lifetime = NumberRange.new(1.4, 2.2), speed = NumberRange.new(10, 18), spread = Vector2.new(55, 55), drag = 3, gravity = 7 }
-- Seen in Studio at 18-30: it barely cleared the player's head. Higher, so it reads as a burst.
local FOUNTAIN = { size = 0.3, sizeSpread = 0.1, lifetime = NumberRange.new(1.2, 2.0), speed = NumberRange.new(24, 38), spread = Vector2.new(28, 28), drag = 3.2, gravity = 10 }

local hype = {} -- [venue id] = 0..1
local shows = {} -- [venue id] = the latest show-off there (see onStarted)
local chant = { venueId = nil, clock = -math.huge, level = 0, locked = false, period = 0.43 }
local lockCycles = 0
local streakOvation, lastTap = false, -math.huge
local wasFull = nil
local flutter, folder, puff, fountain, bed = nil, nil, nil, nil, nil
local cannons = {} -- [venue id] = { emitters left, emitters right }
local joinCursor = 0

local function active(): boolean
	return ShowFeel.reactions == "new" and not Audio.classic
end

function CrowdReact.hype(venueId: string): number
	return hype[venueId] or 0
end

function CrowdReact.setHype(venueId: string, value: number)
	hype[venueId] = math.clamp(value, 0, 1)
end

function CrowdReact.addHype(venueId: string, amount: number)
	hype[venueId] = math.clamp((hype[venueId] or 0) + amount, 0, 1)
end

-- Confetti --------------------------------------------------------------------------------------------
local function anchorPart(name: string): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Parent = folder
	return part
end

-- One burst point: a confetti emitter per colour, all thrown along the attachment's up.
local function confettiAt(parent: Instance, style)
	local emitters = {}
	for _, color in CONFETTI_COLORS do
		local e = Instance.new("ParticleEmitter")
		e.Name = "Confetti"
		e.Enabled = false
		e.Texture = VFX.TEXTURES.square
		e.Color = ColorSequence.new(color)
		e.LightEmission = 0.35
		e.LightInfluence = 0.3
		-- Each piece its own size (the envelope), so a burst is not a grid of identical squares.
		e.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, style.size, style.sizeSpread),
			NumberSequenceKeypoint.new(1, style.size, style.sizeSpread),
		})
		e.Squash = flutter
		e.Lifetime = style.lifetime
		e.Speed = style.speed
		e.SpreadAngle = style.spread
		e.Drag = style.drag
		e.Acceleration = Vector3.new(0, -style.gravity, 0)
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-300, 300)
		e.EmissionDirection = Enum.NormalId.Top
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1) })
		e.Parent = parent
		table.insert(emitters, e)
	end
	return emitters
end

-- `total` pieces across the colours (`gold` of them gold), fewer with Reduce Effects.
local function burst(emitters, total: number, gold: number?)
	if VFX.quiet or not CrowdReact.confetti then
		return
	end
	gold = gold or 0
	local rest = math.max(0, total - gold)
	for index, e in emitters do
		local n = rest / #emitters + (index == 1 and gold or 0)
		local count = VFX.count(math.max(1, math.floor(n + 0.5)))
		if count > 0 then
			e:Emit(count)
		end
	end
end

-- Two cannons at the front corners of a venue's stage, thrown up and out over the crowd.
local function cannonsOf(venue)
	local rig = cannons[venue.id]
	if rig then
		return rig
	end
	local stage, floor = venue.stage, venue.floorCenter
	local toward = Vector3.new(floor.X - stage.X, 0, floor.Z - stage.Z)
	toward = toward.Magnitude > 0.1 and toward.Unit or Vector3.new(0, 0, -1)
	local side = toward:Cross(Vector3.yAxis).Unit
	local part = anchorPart(venue.id .. "ConfettiCannons")
	rig = {}
	for _, sign in { -1, 1 } do
		local base = stage + side * sign * ((venue.stageRadius or 12) + 1) + toward * 2
		local aim = (Vector3.yAxis * 3 + toward * 1.1 + side * sign * 0.35).Unit
		local right = aim:Cross(toward)
		right = right.Magnitude > 0.01 and right.Unit or side
		local spot = Instance.new("Attachment")
		spot.Name = sign < 0 and "Left" or "Right"
		spot.Parent = part
		spot.WorldCFrame = CFrame.fromMatrix(base, right, aim)
		table.insert(rig, confettiAt(spot, CANNON))
	end
	cannons[venue.id] = rig
	return rig
end

local function fire(venue, perCannon: number)
	for _, emitters in cannonsOf(venue) do
		burst(emitters, perCannon)
	end
end

local function puffAt(position: Vector3, amount: number)
	if not puff then
		local spot = Instance.new("Attachment")
		spot.Parent = anchorPart("ConfettiPuff")
		puff = { spot = spot, emitters = confettiAt(spot, PUFF) }
	end
	puff.spot.WorldPosition = position
	burst(puff.emitters, amount)
end

local function fountainAt(position: Vector3, amount: number)
	if not fountain then
		local spot = Instance.new("Attachment")
		spot.Parent = anchorPart("ConfettiFountain")
		fountain = { spot = spot, emitters = confettiAt(spot, FOUNTAIN) }
	end
	fountain.spot.WorldPosition = position
	burst(fountain.emitters, amount, math.floor(amount * 0.45))
end

-- Voices of the crowd ---------------------------------------------------------------------------------
-- Where guests stand to call out from: the turned ones first, anyone if nobody has turned.
local function spotsOf(venueId: string, count: number): { Vector3 }
	local spots = Crowd.chantSpots(venueId, count, true)
	if #spots == 0 then
		for index = 1, count do
			local npc = Crowd.getNpc(venueId, math.random(1, math.max(1, Crowd.count(venueId))))
			if npc then
				table.insert(spots, (npc.torso and npc.torso.Position or npc.position) + Vector3.new(0, 1.5, 0))
			end
			if index > 12 then
				break
			end
		end
	end
	return spots
end

-- `count` call-outs (whoops, and every third a whistle when `whistles`) spread over `seconds`.
local function callOuts(venueId: string, count: number, seconds: number, volume: number, whistles: boolean?)
	if not CrowdReact.cheers or count <= 0 then
		return
	end
	local spots = spotsOf(venueId, math.max(count, 4))
	if #spots == 0 then
		return
	end
	for k = 1, count do
		local position = spots[(k - 1) % #spots + 1]
		local name = (whistles and k % 3 == 0) and "whistleCall" or "whoop"
		task.delay((k - 1) * seconds / count + math.random() * 0.12, function()
			Audio.cueAt(name, position, { volume = volume })
		end)
	end
end

-- A guest turning calls out from where they stand: mostly a HUSS! of their own (one of the crowd's
-- voices, the big word), sometimes a whoop.
local function join(npc, record)
	if record then
		local clock = os.clock()
		if record.joined >= 10 or clock - record.lastJoin < 0.09 then
			return
		end
		record.joined += 1
		record.lastJoin = clock
	end
	local position = (npc.torso and npc.torso.Position or npc.position) + Vector3.new(0, 1.5, 0)
	local seats = SoundBank.recorded.crowd.seats
	if math.random() < 0.7 and Audio.recorded.crowdReady and ShowFeel.chantVoice ~= "off" then
		joinCursor = joinCursor % (SoundBank.recorded.joins or 1) + 1
		local key = "join" .. joinCursor
		local seat = seats[math.random(1, #seats)]
		local voice = Audio.crowdVoice(seat.voice)
		if voice then
			Audio.place(key, position)
			Audio.say(key, voice.words[3], {
				volume = 0.6 * seat.gain,
				pitch = 1 + (math.random() - 0.5) * 0.04,
				rollMin = 55,
				trace = false,
			})
		end
	elseif CrowdReact.cheers then
		Audio.cueAt("whoop", position, { volume = 0.9 })
	end
end

-- The bed of whooping under a big chant: one looped sound, faded by the hype.
local function ensureBed(): Sound
	if bed then
		return bed
	end
	local spec = SoundBank.recorded.bed
	bed = Instance.new("Sound")
	bed.Name = "CrowdBed"
	bed.SoundId = "rbxassetid://" .. tostring(spec.id)
	bed.Looped = true
	bed.PlaybackRegionsEnabled = true
	bed.PlaybackRegion = NumberRange.new(spec.from, spec.to)
	bed.LoopRegion = NumberRange.new(spec.from, spec.to)
	bed.Volume = 0
	bed.SoundGroup = Audio.soundGroup("Crowd")
	bed.Parent = SoundService
	return bed
end

-- Reactions --------------------------------------------------------------------------------------------
local function tierOf(inspired: number, total: number): number
	if inspired < 1 then
		return 0
	end
	local fraction = inspired / math.max(total, 1)
	if fraction >= 0.999 then
		return 4
	elseif fraction >= 0.6 then
		return 3
	elseif fraction >= 0.25 then
		return 2
	end
	return 1
end

-- The move's big moment lands.
local function impact(record)
	if not active() then
		return
	end
	local venue, tier, loud = record.venue, record.tier, record.loudness
	if tier == 0 then
		return
	end
	if CrowdReact.cheers then
		if tier == 1 then
			Audio.cue("applause", { volume = 0.9 * loud, delay = 0.15 })
		elseif tier == 2 then
			Audio.cue("rowdy", { volume = loud, delay = 0.1 })
			Audio.cue("applause", { volume = 0.7 * loud, delay = 0.35 })
		else
			Audio.cue("cheer", { volume = loud, delay = 0.05 })
			Audio.cue("rowdy", { volume = 0.8 * loud, delay = 0.45 })
		end
		callOuts(venue.id, ({ 2, 4, 6, 6 })[tier], 1.6, 0.8 * loud, tier >= 2)
	end
	if CrowdReact.confetti and loud > 0.3 then
		fire(venue, ({ 14, 45, 80, 80 })[tier])
	end
	CrowdReact.addHype(venue.id, TIER_HYPE[tier])
	CrowdReact.last = string.format("%s: impact, tier %d", venue.id, tier)
end

-- The whole crowd has turned (the music has just stopped, ShowFeel): the second, bigger eruption.
local function wholeCrowd(record)
	if not active() then
		return
	end
	local venue, loud = record.venue, record.loudness
	if CrowdReact.cheers then
		Audio.cue("cheer", { volume = loud })
		Audio.cue("rowdy", { volume = loud, delay = 0.2 })
		Audio.cue("applause", { volume = 0.8 * loud, delay = 0.5 })
		callOuts(venue.id, 8, 2.2, 0.9 * loud, true)
	end
	if CrowdReact.confetti and loud > 0.3 then
		fire(venue, 120)
		task.delay(0.6, fire, venue, 70)
		WorldFX.burst(venue.id, 1)
	end
	CrowdReact.setHype(venue.id, 1)
	CrowdReact.last = venue.id .. ": the whole crowd"
end

-- Reaching locked in, HUSSing in front of a crowd that has turned.
local function ovation(venueId: string)
	CrowdReact.addHype(venueId, 0.25)
	if CrowdReact.cheers then
		Audio.cue("cheer", { volume = 0.7 })
		callOuts(venueId, 3, 1, 0.85, true)
	end
	local venue = Venues.get(venueId)
	if venue and CrowdReact.confetti then
		fire(venue, 40)
	end
	CrowdReact.last = venueId .. ": ovation"
end

-- The venue whose turned crowd (three or more) is close enough to see the player, if any.
local function crowdNearPlayer(): string?
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	for _, venue in Venues.list do
		if Crowd.inspiredCount(venue.id) >= 3 then
			local away = Vector3.new(root.Position.X - venue.floorCenter.X, 0, root.Position.Z - venue.floorCenter.Z).Magnitude
			if away < 90 then
				return venue.id
			end
		end
	end
	return nil
end

-- The tank fills: as the big HUSS lands, a fountain of gold at the player's feet and a power hit.
local function fillPayoff()
	if Hud.cinematic then
		return
	end
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	task.delay(CharacterFX.untilFloor(localPlayer) or 0.06, function()
		if not root.Parent then
			return
		end
		fountainAt(root.Position - Vector3.new(0, 2.7, 0), 44)
		Audio.play("boom", { volume = 0.22, pitch = 1.3 })
		Audio.cue("kick", { volume = 0.9 })
		local venueId = crowdNearPlayer()
		if venueId then
			if CrowdReact.cheers then
				Audio.cue("applause", { volume = 0.75, delay = 0.1 })
				callOuts(venueId, 2, 0.6, 0.8)
			end
			CrowdReact.addHype(venueId, 0.15)
		end
		CrowdReact.last = "the tank filled"
	end)
end

-- Events -----------------------------------------------------------------------------------------------
local function onStarted(show)
	if not active() or show.loudness <= 0.05 then
		return
	end
	local info, venue = show.info, show.venue
	local record = {
		venue = venue,
		tier = tierOf(info.inspired, show.total),
		loudness = show.loudness,
		joined = 0,
		lastJoin = 0,
		conversions = 0,
		puffs = 0,
	}
	shows[venue.id] = record
	local now = workspace:GetServerTimeNow()
	task.delay(math.max(0, show.impactAt - now), impact, record)
	if record.tier == 4 and #show.schedule > 0 then
		task.delay(math.max(0, show.schedule[#show.schedule].time - now + 0.1), wholeCrowd, record)
	end
end

local function onNpcInspired(npc, rehyped: boolean)
	if not active() then
		return
	end
	local crowd = npc.crowd
	local venueId = crowd and crowd.venue and crowd.venue.id
	if not venueId or Crowd.distance(venueId) > 200 then
		return
	end
	CrowdReact.addHype(venueId, rehyped and 0.01 or 0.02)
	local record = shows[venueId]
	if CrowdReact.joins then
		join(npc, record)
	end
	if record and CrowdReact.confetti then
		record.conversions += 1
		if record.conversions % 7 == 0 and record.puffs < 5 then
			record.puffs += 1
			puffAt((npc.torso and npc.torso.Position or npc.position) + Vector3.new(0, 2.5, 0), 14)
		end
	end
end

-- Each chant beat (ShowFeel): call-outs after the big HUSS, the bed, confetti while locked in.
local function onChantBeat(venueId: string, word: number, at: number, period: number, level: number, fraction: number, locked: boolean)
	chant.venueId, chant.clock, chant.level, chant.locked, chant.period = venueId, os.clock(), level, locked, period
	if not active() then
		return
	end
	-- A crowd chanting keeps some hype; a locked-in one is at the top.
	hype[venueId] = math.max(hype[venueId] or 0, locked and 1 or fraction * 0.5)
	local h = hype[venueId]
	if word ~= 3 then
		return
	end
	if CrowdReact.cheers and math.random() < 0.15 + 0.75 * h then
		local spots = spotsOf(venueId, 6)
		if #spots > 0 then
			local position = spots[math.random(1, #spots)]
			local name = (h > 0.7 and math.random() < 0.35) and "whistleCall" or "whoop"
			task.delay(at + period * 0.45, function()
				Audio.cueAt(name, position, { volume = 0.7 + 0.4 * h })
			end)
			if h > 0.75 and math.random() < 0.4 then
				local other = spots[math.random(1, #spots)]
				task.delay(at + period * 0.75, function()
					Audio.cueAt("whoop", other, { volume = 0.6 + 0.4 * h })
				end)
			end
		end
	end
	if locked then
		lockCycles += 1
		if lockCycles % 4 == 0 and CrowdReact.confetti and level > 0.3 then
			local venue = Venues.get(venueId)
			if venue then
				task.delay(at, fire, venue, 22)
			end
		end
	end
end

local function onTapped(gain: number, triple: boolean)
	if not active() then
		return
	end
	local clock = os.clock()
	if clock - lastTap > Config.STREAK_TIMEOUT then
		streakOvation = false
	end
	lastTap = clock
	local venueId = crowdNearPlayer()
	if not venueId then
		return
	end
	local drive = HussFeel.drive
	if triple then
		CrowdReact.addHype(venueId, 0.012 + 0.03 * drive)
	end
	-- (The sound lab's rehearsed HUSSes count: they are the real rhythm, earning nothing.)
	if not streakOvation and drive >= LOCKED_DRIVE then
		streakOvation = true
		ovation(venueId)
	end
end

local function onEnergy()
	local derived = State.derived()
	if not derived then
		return
	end
	local full = (State.get("energy") or 0) >= derived.capacity
	if full and wasFull == false and active() then
		fillPayoff()
	end
	wasFull = full
end

local function step(dt: number)
	for venueId, h in hype do
		hype[venueId] = math.max(0, h - HYPE_FALL * dt)
	end
	-- The bed: only under a chant, and only once the crowd is properly worked up.
	local target = 0
	if active() and CrowdReact.cheers and chant.venueId and os.clock() - chant.clock < chant.period * 1.6 then
		local h = hype[chant.venueId] or 0
		target = math.max(0, (h - 0.45) / 0.55) * SoundBank.recorded.bed.volume * (chant.locked and 1 or 0.75) * chant.level
	end
	if target > 0.01 or (bed and bed.Volume > 0.005) then
		local sound = ensureBed()
		sound.Volume += (target - sound.Volume) * math.min(1, dt * 1.5)
		if target > 0.01 and not sound.IsPlaying then
			sound:Play()
		elseif target <= 0.01 and sound.Volume <= 0.005 and sound.IsPlaying then
			sound:Stop()
		end
	end
end

-- The sound lab: set off a reaction without its cause. kind: "small" | "half" | "most" | "whole"
-- (an impact of that tier at the venue you are at), "fill" (the tank filling), "ovation".
function CrowdReact.pop(kind: string, venueId: string?): string
	local venue = Venues.get(venueId or "party") or Venues.list[1]
	local tiers = { small = 1, half = 2, most = 3, whole = 4 }
	if tiers[kind] then
		local record = { venue = venue, tier = tiers[kind], loudness = 1, joined = 0, lastJoin = 0, conversions = 0, puffs = 0 }
		impact(record)
		if kind == "whole" then
			task.delay(1.2, wholeCrowd, record)
		end
	elseif kind == "fill" then
		fillPayoff()
	elseif kind == "ovation" then
		ovation(venue.id)
	else
		return "pop: small, half, most, whole, fill, ovation"
	end
	return "popped " .. kind
end

local function timed(handler)
	return function(...)
		local began = os.clock()
		handler(...)
		CrowdReact.spent += os.clock() - began
	end
end

function CrowdReact.init()
	local keys = {}
	for i = 0, 10 do
		table.insert(keys, NumberSequenceKeypoint.new(i / 10, i % 2 == 0 and 0.9 or -0.9))
	end
	flutter = NumberSequence.new(keys)
	folder = VFX.folder()
	ShowFeel.hypeOf = CrowdReact.hype
	ShowFeel.onChantBeat = timed(onChantBeat)
	ShowOffController.started:Connect(timed(onStarted))
	Crowd.npcInspired:Connect(timed(onNpcInspired))
	HussController.tapped:Connect(timed(onTapped))
	State.changed("energy"):Connect(timed(onEnergy))
	RunService.Heartbeat:Connect(timed(step))
end

return CrowdReact
