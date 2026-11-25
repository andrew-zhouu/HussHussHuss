-- Soundscape: what each place sounds like besides its music (the venue audio pass, 2026-11-25),
-- so you can tell where you are with your eyes shut.
--   the court   the night: insects, faint; sneakers squeaking when you cut or stop on the boards;
--               the ball dry; the party across the street, muffled (VenueMusic)
--   the alley   an air-conditioning unit humming on the wall, now and then a dumpster lid or the
--               fence rattling; the ball off the walls (Audio.ballRoom: the voice stays dry); the
--               club's bass through the wall, clearer at the stage door (VenueMusic)
--   the party   guests talking round the pool and the bar, laughter and splashes now and then
--   OVERTIME    the line outside the door; inside, the floor whooping now and then (and cheering
--               the drops, VenueMusic)
-- A bed is a short recording played as one continuous sound: chunks from random points, each
-- crossfaded into the next, so it never loops audibly. The one-shots come by chance (Moments, at
-- priority 0, so they wait while a crowd celebrates and never take its place). The previous
-- soundscape (VenueMusic.mode "previous") has none of this. Data: MusicBank.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")

local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local Audio = require(script.Parent.Audio)
local Crowd = require(script.Parent.Crowd)
local Moments = require(script.Parent.Moments)
local MusicBank = require(script.Parent.MusicBank)
local VenueMusic = require(script.Parent.VenueMusic)

local Soundscape = {}

Soundscape.enabled = true -- the sound lab switches the ambience on and off
Soundscape.squeaks = true
Soundscape.spent = 0 -- seconds of CPU, all told
Soundscape.levels = {} -- [bed] = its level now (the sound lab)
Soundscape.where = "" -- the places you are in, weighted (the sound lab)
Soundscape.last = "" -- the last one-shot

local localPlayer = Players.LocalPlayer
local party = WorldSpec.Party
local club = WorldSpec.Club
local zones = WorldSpec.TrainingZones

local function clubPoint(x: number, y: number, z: number): Vector3
	return club.cframe:PointToWorldSpace(Vector3.new(x, y, z))
end

local anchor -- a part holding the places' 3D sounds
local beds = {} -- [name] = bed
local shots = {} -- [kind] = { slots = { { spot, sound } }, cursor, last }

local function newSpot(name: string, position: Vector3): Attachment
	local spot = Instance.new("Attachment")
	spot.Name = name
	spot.WorldPosition = position
	spot.Parent = anchor
	return spot
end

-- Beds ---------------------------------------------------------------------------------------------
-- spots: where it plays from (nil: everywhere, not 3D). rollMin/rollMax for 3D.
local function newBed(name: string, bus: string, spots: { Vector3 }?, rollMin: number?, rollMax: number?)
	local spec = MusicBank.beds[name]
	local bed = { name = name, spec = spec, voices = {}, level = 0, target = 0, nextAt = 0, turn = 0 }
	-- Two voices for each spot, taking turns.
	for index = 1, (spots and #spots or 1) * 2 do
		local parent = SoundService
		if spots then
			parent = newSpot(name .. index, spots[math.ceil(index / 2)])
		end
		local sound = Instance.new("Sound")
		sound.Name = "Bed_" .. name .. index
		sound.SoundId = "rbxassetid://" .. tostring(spec.id)
		sound.Volume = 0
		sound.SoundGroup = Audio.soundGroup(bus)
		if spots then
			sound.RollOffMode = Enum.RollOffMode.InverseTapered
			sound.RollOffMinDistance = rollMin or 20
			sound.RollOffMaxDistance = rollMax or 120
		end
		sound.Parent = parent
		table.insert(bed.voices, { sound = sound, started = -math.huge, length = 0 })
	end
	beds[name] = bed
	return bed
end

local FADE = 0.6

local function updateBed(bed, clock: number, dt: number)
	bed.level += (bed.target - bed.level) * math.min(1, dt * 1.5)
	Soundscape.levels[bed.name] = bed.level
	local spec = bed.spec
	local spotCount = #bed.voices / 2
	if bed.level < 0.003 then
		if bed.nextAt ~= 0 then
			for _, voice in bed.voices do
				voice.sound:Stop()
				voice.playing = false
				voice.volume = nil
			end
			bed.nextAt = 0
		end
		return
	end
	-- Start the next chunk as the last one begins to fade.
	if clock >= bed.nextAt then
		bed.turn = bed.turn % 2 + 1
		local chunk = spec.chunk + (math.random() - 0.5) * 0.8
		for p = 1, spotCount do
			local voice = bed.voices[(p - 1) * 2 + bed.turn]
			local start = spec.from + math.random() * math.max(0, spec.to - spec.from - chunk)
			voice.sound.TimePosition = start
			voice.sound:Play()
			voice.playing = true
			voice.started = clock
			voice.length = chunk
		end
		bed.nextAt = clock + chunk - FADE
	end
	for _, voice in bed.voices do
		local t = clock - voice.started
		local envelope = 0
		if t <= voice.length then
			envelope = math.clamp(t / FADE, 0, 1) * math.clamp((voice.length - t) / FADE, 0, 1)
		elseif voice.playing then
			voice.playing = false
			voice.sound:Stop()
		end
		local volume = spec.volume * envelope * bed.level
		if math.abs(volume - (voice.volume or -1)) > 0.002 then
			voice.volume = volume
			voice.sound.Volume = volume
		end
	end
end

-- One-shots --------------------------------------------------------------------------------------------
local function shotOf(kind: string)
	local pool = shots[kind]
	if pool then
		return pool
	end
	local spec = MusicBank.oneShots[kind]
	pool = { spec = spec, slots = {}, cursor = 0, last = 0 }
	for index = 1, 3 do
		local spot = newSpot(kind .. index, Vector3.zero)
		local sound = Instance.new("Sound")
		sound.Name = "Shot_" .. kind .. index
		sound.SoundGroup = Audio.soundGroup(spec.bus)
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = 18
		sound.RollOffMaxDistance = 140
		sound.PlaybackRegionsEnabled = true
		sound.Parent = spot
		pool.slots[index] = { spot = spot, sound = sound }
	end
	shots[kind] = pool
	return pool
end

local function playAt(kind: string, position: Vector3, volume: number?)
	local pool = shotOf(kind)
	local spec = pool.spec
	local count = #spec.variants
	local pick = math.random(1, count)
	if count > 1 and pick == pool.last then
		pick = pick % count + 1
	end
	pool.last = pick
	local variant = spec.variants[pick]
	pool.cursor = pool.cursor % #pool.slots + 1
	local slot = pool.slots[pool.cursor]
	slot.spot.WorldPosition = position
	local sound = slot.sound
	sound:Stop()
	sound.SoundId = "rbxassetid://" .. tostring(variant[1])
	sound.PlaybackRegion = NumberRange.new(variant[2], variant[2] + variant[3])
	sound.TimePosition = variant[2]
	sound.PlaybackSpeed = 0.95 + math.random() * 0.1
	sound.Volume = spec.volume * (variant[4] or 1) * (volume or 1)
	sound:Play()
	Soundscape.last = kind
end

-- Where you are ----------------------------------------------------------------------------------------
local function rectWeight(zone, position: Vector3, fade: number): number
	local dx = math.max(0, math.abs(position.X - zone.center.X) - zone.halfX)
	local dz = math.max(0, math.abs(position.Z - zone.center.Z) - zone.halfZ)
	return 1 - math.clamp(math.sqrt(dx * dx + dz * dz) / fade, 0, 1)
end

local alleyCenter = zones.alley.center
local ALLEY_HUM = clubPoint(club.halfX + club.wall + 0.6, 9, club.stageDoorZ + 14)
local ALLEY_SPOTS = {
	dumpster = clubPoint(club.alleyCenterLocal.X + 8, 2, club.alleyCenterLocal.Z + club.alleyHalfZ - 4),
	fence = clubPoint(club.alleyCenterLocal.X + club.alleyHalfX - 1, 4, club.alleyCenterLocal.Z - 6),
}
local PARTY_WALLA = {
	Vector3.new(party.barX + 8, 3, -130), -- the bar
	party.poolCenter + Vector3.new(-18, 3, 4), -- round the pool
}
local CLUB_QUEUE = { clubPoint(32, 3, 6) }

local life = { party = 0, alley = 0, club = 0 }

local function rollLife(name: string, clock: number, perform)
	local spec = MusicBank.life[name]
	if clock < life[name] then
		return
	end
	life[name] = clock + spec.every * (0.7 + math.random() * 0.6)
	local variant = Moments.rollWith("life_" .. name, spec, {}, { quiet = true, scale = 1 })
	if variant then
		perform(variant)
	end
end

-- The court's sneakers: a squeak when you cut hard or stop dead on the boards. A character speeds
-- up, slows and turns over several frames, so this looks back over the last third of a second.
local squeak = { history = {}, nextAt = 0 } -- history: { clock, flat velocity }, oldest first
local SQUEAK_WINDOW = 0.3

local function updateSqueaks(clock: number)
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local history = squeak.history
	if not squeak.onCourt then
		table.clear(history)
		return
	end
	local v = root.AssemblyLinearVelocity
	local flat = Vector3.new(v.X, 0, v.Z)
	local speed = flat.Magnitude
	while #history > 0 and clock - history[1][1] > SQUEAK_WINDOW do
		table.remove(history, 1)
	end
	if clock >= squeak.nextAt and #history > 0 then
		local fastest, turnedFrom = 0, nil
		for _, entry in history do
			local s = entry[2].Magnitude
			fastest = math.max(fastest, s)
			if s > 8 and speed > 8 and entry[2].Unit:Dot(flat.Unit) < 0.35 then
				turnedFrom = s
			end
		end
		local stopped = fastest > 9 and speed < 3
		if (stopped or turnedFrom) and math.random() < 0.8 then
			squeak.nextAt = clock + 0.45
			table.clear(history) -- one squeak per cut
			playAt("squeak", root.Position - Vector3.new(0, 2.6, 0), math.clamp(fastest / 16, 0.6, 1.1))
			return
		end
	end
	table.insert(history, { clock, flat })
end

local timer = 0
local function update(dt: number)
	local began = os.clock()
	local clock = os.clock()
	local on = Soundscape.enabled and VenueMusic.mode == "new"
	timer += dt
	if timer >= 0.1 then
		timer = 0
		local camera = workspace.CurrentCamera
		local position = camera and camera.CFrame.Position or Vector3.zero
		local court = rectWeight(zones.court, position, 30)
		local alley = rectWeight(zones.alley, position, 12)
		local partyDistance = (position - party.floorCenter).Magnitude
		local partyFloor = 1 - math.clamp((partyDistance - 70) / 40, 0, 1)
		local inClub = WorldSpec.inVenue("overtime", position, true) and 1 or 0
		local nearQueue = 1 - math.clamp(((position - CLUB_QUEUE[1]).Magnitude - 30) / 70, 0, 1)
		Soundscape.where = string.format("court %.2f alley %.2f party %.2f club %.0f", court, alley, partyFloor, inClub)
		-- Whether your feet are on the court's boards (the squeaks only listen then).
		local character = localPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		squeak.onCourt = root ~= nil
			and WorldSpec.trainingZoneAt(root.Position) == "court"
			and math.abs(root.Position.Y - zones.court.surfaceY) < 6
		local outdoor = math.max(court, 0.5) * (1 - alley) * (1 - inClub) * (1 - partyFloor)
		beds.insects.target = on and outdoor or 0
		beds.hum.target = on and ((position - ALLEY_HUM).Magnitude < 90 and 1 or 0) * (1 - inClub) or 0
		beds.walla.target = on and (partyDistance < 190 and 1 or 0) or 0
		beds.queue.target = on and nearQueue * (1 - inClub) or 0
		Audio.ballRoom(on and alley or 0)
		if on then
			if partyDistance < 160 then
				rollLife("party", clock, function(kind)
					if kind == "splash" then
						playAt("splash", party.poolCenter + Vector3.new((math.random() - 0.5) * 22, 1, (math.random() - 0.5) * 30))
					else
						local npc = Crowd.getNpc("party", math.random(1, math.max(1, WorldSpec.getNpcCount("party"))))
						local at = npc and npc.torso and npc.torso.Position or PARTY_WALLA[math.random(1, #PARTY_WALLA)]
						playAt("laugh", at + Vector3.new(0, 1, 0))
					end
				end)
			end
			if alley > 0.2 then
				rollLife("alley", clock, function(kind)
					playAt(kind, ALLEY_SPOTS[kind])
				end)
			end
			if inClub > 0 then
				rollLife("club", clock, function(cue)
					local floorAt = club.floorCenter + club.cframe:VectorToWorldSpace(Vector3.new((math.random() - 0.5) * 50, 3, (math.random() - 0.5) * 40))
					Audio.cueAt(cue, floorAt, { volume = 0.32 })
					Soundscape.last = cue
				end)
			end
		end
	end
	for _, bed in beds do
		updateBed(bed, clock, dt)
	end
	if on and Soundscape.squeaks then
		updateSqueaks(clock)
	end
	Soundscape.spent += os.clock() - began
end

function Soundscape.init()
	anchor = Instance.new("Part")
	anchor.Name = "Soundscape"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Parent = workspace:FindFirstChild("ClientFX") or workspace
	newBed("insects", "Effects")
	newBed("hum", "Effects", { ALLEY_HUM }, 10, 70)
	newBed("walla", "Crowd", PARTY_WALLA, 22, 140)
	newBed("queue", "Crowd", CLUB_QUEUE, 14, 80)
	-- Loaded before they are needed.
	task.spawn(function()
		local list = {}
		for _, bed in beds do
			for _, voice in bed.voices do
				table.insert(list, voice.sound)
			end
		end
		for kind in MusicBank.oneShots do
			for _, slot in shotOf(kind).slots do
				table.insert(list, slot.sound)
			end
			-- (As Sounds: a bare id string is preloaded as an image, and fails.)
			for _, variant in MusicBank.oneShots[kind].variants do
				local probe = Instance.new("Sound")
				probe.SoundId = "rbxassetid://" .. tostring(variant[1])
				table.insert(list, probe)
			end
		end
		pcall(function()
			ContentProvider:PreloadAsync(list)
		end)
	end)
	RunService.Heartbeat:Connect(update)
end

return Soundscape
