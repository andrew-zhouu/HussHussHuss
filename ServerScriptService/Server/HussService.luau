-- The HUSS loop: validates taps, runs Auto-HUSS and the Lock-In focus meter, tracks zones.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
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
		if session.onCourt then
			session.focus = math.min(1, session.focus + count * Config.FOCUS_GAIN_PER_HUSS)
		end
	end
	session.lastHussClock = now

	local focusMult = 1 + session.focus * (stats.focusMax - 1)
	local gain = units * stats.energyPerHuss * focusMult
	local newEnergy = math.min(stats.capacity, profile.energy + gain)
	local gained = newEnergy - profile.energy
	profile.energy = newEnergy
	profile.stats.husses += count
	profile.stats.triples += triples
	session.countersDirty = true
	Profiles.dirty(session, "energy", "focus")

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
		if position then
			session.onCourt = WorldSpec.isOnCourt(position)
			session.venueAt = WorldSpec.venueAt(position, 3)
		else
			session.onCourt = false
			session.venueAt = nil
		end
		-- On a stage you are allowed to perform on.
		session.inShowZone = session.venueAt ~= nil and session.venueAccess[session.venueAt] == true

		-- Tutorial: reaching the stage with energy moves on to the SHOW step.
		if profile.tutorial == T.WALK and session.inShowZone then
			profile.tutorial = T.SHOW
			Profiles.dirty(session, "tutorial")
		end

		-- Lock-In focus fades when you stop HUSSing or leave the court.
		if session.focus > 0 then
			local idle = clock - session.lastManualHuss
			if idle > Config.FOCUS_DECAY_DELAY or not session.onCourt then
				local rate = Config.FOCUS_DECAY_PER_SECOND * (session.onCourt and 1 or 0.6)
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
