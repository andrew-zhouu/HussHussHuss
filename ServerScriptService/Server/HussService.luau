-- The HUSS loop: validates taps, runs Auto-HUSS and the lock-in meter, tracks where you are.
--
-- The lock-in meter (session.focus, 0..1) fills while you HUSS by hand inside a training zone you
-- have earned and scales HUSS Energy from x1 up to that zone's multiplier (session.focusCap).
-- It fades if you stop HUSSing and drains at once when you step out, so the bonus is for
-- actively training in the zone - not for standing in it, and not for Auto-HUSS alone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local TrainingZones = require(ReplicatedStorage.Shared.TrainingZones)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local Profiles = require(script.Parent.Profiles)

local HussService = {}

HussService.onHuss = {} -- callbacks(session, count, triples) for quests etc.

local T = Config.Tutorial

-- Applies `count` husses. Returns the energy actually gained.
function HussService.apply(session, count: number, manual: boolean): number
	local profile, stats = session.profile, session.stats
	if count <= 0 or profile.energy >= stats.capacity then
		return 0
	end
	local now = os.clock()
	local units = count
	local triples = 0
	if manual then
		if now - session.lastManualHuss > Config.STREAK_TIMEOUT then
			session.streak = 0
		end
		local before = session.streak
		session.streak = before + count
		triples = (session.streak // Config.TRIPLE_EVERY) - (before // Config.TRIPLE_EVERY)
		units = count + triples * (Config.TRIPLE_MULT - 1)
		session.lastManualHuss = now
		local zone = session.trainingZone
		if zone then
			session.focusCap = TrainingZones.mult(zone, profile.upgrades.focus)
			session.focus = math.min(1, session.focus + count * Config.FOCUS_GAIN_PER_HUSS)
		end
	end
	session.lastHussClock = now

	local focusMult = 1 + session.focus * (session.focusCap - 1)
	-- Outside every training zone a HUSS (Auto-HUSS's too) is worth Config.TOWN_HUSS_MULT, since 2026-12-01;
	-- the client predicts the same (HussController.placeMult).
	local placeMult = session.zoneAt and 1 or Config.TOWN_HUSS_MULT
	local gain = units * stats.energyPerHuss * focusMult * placeMult
	local newEnergy = math.min(stats.capacity, profile.energy + gain)
	local gained = newEnergy - profile.energy
	profile.energy = newEnergy
	profile.stats.husses += count
	profile.stats.triples += triples
	session.countersDirty = true
	Profiles.dirty(session, "energy", "focus")

	-- Tutorial: the HUSS step ends at a full tank, as the guidance asks for one (SHOW OFF itself works from the
	-- minimum, and a show-off from this step moves the tutorial on as from any earlier one: PartyService).
	if profile.tutorial == T.HUSS and newEnergy >= stats.capacity then
		profile.tutorial = T.WALK
		Profiles.dirty(session, "tutorial")
	end

	-- Let other clients see this character pumping (rate limited).
	if now - session.lastBeatClock > 0.16 then
		session.lastBeatClock = now
		session.beat = (session.beat + 1) % 10000
		session.player:SetAttribute("HussBeat", session.beat)
	end

	for _, callback in HussService.onHuss do
		callback(session, count, triples)
	end
	return gained
end

local function onHussEvent(player: Player, count)
	if type(count) ~= "number" or count ~= count then
		return
	end
	count = math.floor(count)
	if count < 1 then
		return
	end
	count = math.min(count, Config.HUSS_BURST)
	local session = Profiles.get(player)
	if not session then
		return
	end
	if session.busyUntil > workspace:GetServerTimeNow() then
		return -- mid show-off
	end
	-- Token bucket: sustained MAX_HUSS_PER_SECOND with a small burst allowance.
	local now = os.clock()
	session.tokens = math.min(Config.HUSS_BURST, session.tokens + (now - session.tokenClock) * Config.MAX_HUSS_PER_SECOND)
	session.tokenClock = now
	local allowed = math.min(count, math.floor(session.tokens))
	if allowed <= 0 then
		return
	end
	session.tokens -= allowed
	HussService.apply(session, allowed, true)
end

local function rootPosition(player: Player): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position
	end
	return nil
end
HussService.rootPosition = rootPosition

local function step(dt: number)
	local clock = os.clock()
	local serverNow = workspace:GetServerTimeNow()
	for player, session in Profiles.sessions do
		local profile, stats = session.profile, session.stats
		local position = rootPosition(player)
		local zoneId = nil
		if position then
			zoneId = WorldSpec.trainingZoneAt(position)
			session.venueAt = WorldSpec.venueAt(position, 3)
		else
			session.venueAt = nil
		end
		-- The training zone they are standing in, if they have earned it.
		session.zoneAt = zoneId
		local zone = zoneId and session.zoneAccess[zoneId] and TrainingZones.byId[zoneId] or nil
		if zone ~= session.trainingZone then
			session.trainingZone = zone
			if zone and not profile.zones.seen[zone.id] then
				profile.zones.seen[zone.id] = true
				Profiles.dirty(session, "zones")
			end
		end
		if zone then
			-- Keep the meter's ceiling current: it moves with the zone and the Lock-In Focus upgrade.
			local cap = TrainingZones.mult(zone, profile.upgrades.focus)
			if cap ~= session.focusCap then
				session.focusCap = cap
				Profiles.dirty(session, "focus")
			end
		end
		-- On a stage you are allowed to perform on.
		session.inShowZone = session.venueAt ~= nil and session.venueAccess[session.venueAt] == true

		-- Tutorial: reaching the stage with energy moves on to the SHOW step.
		if profile.tutorial == T.WALK and session.inShowZone then
			profile.tutorial = T.SHOW
			Profiles.dirty(session, "tutorial")
		end

		-- The meter fades when you stop HUSSing and drains at once when you leave the zone.
		if session.focus > 0 then
			local rate = 0
			if not zone then
				rate = Config.FOCUS_LEAVE_DECAY_PER_SECOND
			elseif clock - session.lastManualHuss > Config.FOCUS_DECAY_DELAY then
				rate = Config.FOCUS_DECAY_PER_SECOND
			end
			if rate > 0 then
				session.focus = math.max(0, session.focus - rate * dt)
				Profiles.dirty(session, "focus")
			end
		end

		-- Auto-HUSS.
		if stats.autoRate > 0 and session.busyUntil <= serverNow then
			session.autoAccumulator += stats.autoRate * dt
			local n = math.floor(session.autoAccumulator)
			if n > 0 then
				session.autoAccumulator -= n
				HussService.apply(session, n, false)
			end
		end
	end
end

function HussService.init()
	Net.event("Huss").OnServerEvent:Connect(onHussEvent)
	local accumulator = 0
	RunService.Heartbeat:Connect(function(dt)
		accumulator += dt
		if accumulator >= 0.2 then
			step(accumulator)
			accumulator = 0
		end
	end)
end

return HussService
