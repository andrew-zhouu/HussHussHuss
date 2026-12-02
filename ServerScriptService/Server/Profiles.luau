-- Player sessions: loads the profile, owns the authoritative state while the player is online,
-- replicates it to the owner (Sync patches) and to everyone (Player attributes), and saves it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local DevFlags = require(ReplicatedStorage.Shared.DevFlags)
local Format = require(ReplicatedStorage.Shared.Format)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Net = require(ReplicatedStorage.Shared.Net)
local TrainingZones = require(ReplicatedStorage.Shared.TrainingZones)
local Venues = require(ReplicatedStorage.Shared.Venues)
local Cosmetics = require(script.Parent.Cosmetics)
local DataService = require(script.Parent.DataService)

local Profiles = {}

Profiles.sessions = {} -- [Player] = session

-- Other services can hook in here.
Profiles.serverPowerMult = function(): number
	return 1
end
Profiles.passLoader = nil -- function(session) -> fills session.passes (set by Monetization)
local loadedCallbacks = {}
local leavingCallbacks = {}

local syncEvent = Net.event("Sync")
local notifyEvent = Net.event("Notify")

-- Keys copied straight from the profile into a Sync patch.
local PROFILE_KEYS = {
	power = true,
	totalPower = true,
	runPower = true,
	energy = true,
	upgrades = true,
	ball = true,
	move = true,
	moveMax = true,
	rebirths = true,
	tutorial = true,
	daily = true,
	quests = true,
	gifts = true,
	boosts = true,
	settings = true,
	venues = true,
	zones = true,
}
local ALL_KEYS = { "derived", "focus", "passes", "server", "volatile", "counters" }
for key in PROFILE_KEYS do
	table.insert(ALL_KEYS, key)
end

function Profiles.onLoaded(callback)
	table.insert(loadedCallbacks, callback)
end

function Profiles.onLeaving(callback)
	table.insert(leavingCallbacks, callback)
end

function Profiles.get(player: Player)
	return Profiles.sessions[player]
end

function Profiles.dirty(session, ...)
	for i = 1, select("#", ...) do
		session.dirty[select(i, ...)] = true
	end
end

function Profiles.notify(player: Player, kind: string, payload)
	notifyEvent:FireClient(player, kind, payload)
end

function Profiles.notifyAll(kind: string, payload)
	notifyEvent:FireAllClients(kind, payload)
end

function Profiles.toast(player: Player, text: string, tone: string?)
	notifyEvent:FireClient(player, "toast", { text = text, tone = tone or "info" })
end

local function updatePublic(session)
	local player = session.player
	local profile = session.profile
	player:SetAttribute("TotalPower", profile.totalPower)
	player:SetAttribute("Rank", session.stats.rankIndex)
	player:SetAttribute("Rebirths", profile.rebirths)
	player:SetAttribute("Ball", profile.ball)
	player:SetAttribute("Move", profile.move)
	player:SetAttribute("Vip", session.passes.vip == true)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		stats.Power.Value = Format.number(profile.totalPower)
		stats["Lock-Ins"].Value = profile.rebirths
	end
end
Profiles.updatePublic = updatePublic

-- Recompute derived stats after anything that affects them changes.
function Profiles.recompute(session)
	local previousRank = session.stats and session.stats.rankIndex
	session.stats = Formulas.derive(session.profile, {
		passes = session.passes,
		now = os.time(),
		serverPowerMult = Profiles.serverPowerMult(),
	})
	local profile = session.profile
	if profile.energy > session.stats.capacity then
		profile.energy = session.stats.capacity
		session.dirty.energy = true
	end
	session.dirty.derived = true
	updatePublic(session)
	if previousRank and session.stats.rankIndex > previousRank then
		local rank = Config.Ranks[session.stats.rankIndex]
		Profiles.notify(session.player, "rank", { index = session.stats.rankIndex, name = rank.name })
	end
end

function Profiles.recomputeAll()
	for _, session in Profiles.sessions do
		Profiles.recompute(session)
	end
end

-- Unlocks: venues you may perform at and training zones whose bonus you get. Anything whose
-- requirement is met right now is written into the profile, and from then on it is yours:
-- nothing here ever removes an unlock, so they carry through LOCK INs.
--
-- With `announce`, new unlocks are celebrated on the client (joining with an old save stays
-- quiet). A zone that opens together with its venue is announced on that venue's card.
function Profiles.refreshUnlocks(session, announce: boolean?)
	local profile = session.profile
	local player = session.player
	local best = 1
	local newVenues, newZones = {}, {}
	for _, venue in Venues.list do
		if not Venues.unlocked(venue, profile) and Venues.requirementMet(venue, profile) then
			profile.venues.unlocked[venue.id] = true
			table.insert(newVenues, venue)
		end
		local open = Venues.unlocked(venue, profile)
		session.venueAccess[venue.id] = open
		if open then
			best = venue.order
		end
	end
	-- Zones after venues: a zone can ask for a venue that was unlocked a moment ago.
	for _, zone in TrainingZones.list do
		if not TrainingZones.unlocked(zone, profile) and TrainingZones.requirementMet(zone, profile) then
			profile.zones.unlocked[zone.id] = true
			table.insert(newZones, zone)
		end
		session.zoneAccess[zone.id] = TrainingZones.unlocked(zone, profile)
	end
	if #newVenues > 0 then
		Profiles.dirty(session, "venues")
	end
	if #newZones > 0 then
		Profiles.dirty(session, "zones")
	end
	if announce then
		local announced = {}
		for _, venue in newVenues do
			local perks = {}
			for _, zone in newZones do
				if zone.venue == venue.id then
					table.insert(perks, zone.id)
					announced[zone.id] = true
				end
			end
			Profiles.notify(player, "venueUnlocked", { venue = venue.id, zones = perks })
		end
		for _, zone in newZones do
			if not announced[zone.id] then
				Profiles.notify(player, "zoneUnlocked", { zone = zone.id })
			end
		end
	end
	if player:GetAttribute("Venue") ~= best then
		player:SetAttribute("Venue", best) -- public: the most prestigious venue they can play
	end
end

-- `toRun` false: the HUSS Power does not count towards the LOCK IN requirement (rewards since 2026-12-01,
-- Profiles.addReward). It still counts towards titles and venues (all-time).
function Profiles.addPower(session, amount: number, toRun: boolean?)
	if amount <= 0 or amount ~= amount then
		return
	end
	local profile = session.profile
	local rankBefore = session.stats.rankIndex
	profile.power += amount
	profile.totalPower += amount
	if toRun ~= false then
		profile.runPower += amount
	end
	Profiles.dirty(session, "power", "totalPower", "runPower")
	if Formulas.rankIndex(profile.totalPower) ~= rankBefore then
		Profiles.recompute(session)
	else
		session.publicDirty = true
	end
	Profiles.refreshUnlocks(session, true)
end

-- What this player's rewards are multiples of right now (Formulas.rewardBasis). Before the run's first
-- show-off it is what a full tank would pay, and the first reward claimed fixes it there (as this run's best),
-- so that spending one reward does not raise the next.
function Profiles.rewardBasis(session): number
	local profile = session.profile
	local open = {}
	for _, venue in Venues.list do
		if Venues.unlocked(venue, profile) then
			table.insert(open, venue)
		end
	end
	local basis = Formulas.rewardBasis(profile.stats, session.stats, open)
	if not DevFlags.rewardsLegacy and (profile.stats.runBest or 0) <= 0 then
		profile.stats.runBest = basis
		session.countersDirty = true
	end
	return basis
end

-- A reward's HUSS Power: since 2026-12-01 it does not count towards LOCK IN (DevFlags.rewardsLegacy: it does).
function Profiles.addReward(session, amount: number)
	Profiles.addPower(session, amount, DevFlags.rewardsLegacy == true)
end

function Profiles.addBoost(session, kind: string, minutes: number)
	local boosts = session.profile.boosts
	local now = os.time()
	boosts[kind] = math.max(boosts[kind] or 0, now) + minutes * 60
	Profiles.dirty(session, "boosts")
	Profiles.recompute(session)
	-- Recompute again when it runs out.
	task.delay(boosts[kind] - now + 1, function()
		if Profiles.sessions[session.player] == session then
			Profiles.recompute(session)
		end
	end)
end

local function buildPatch(session)
	local patch = {}
	local profile = session.profile
	for key in session.dirty do
		if PROFILE_KEYS[key] then
			patch[key] = profile[key]
		elseif key == "derived" then
			patch.derived = session.stats
		elseif key == "focus" then
			patch.focus = session.focus
			patch.focusCap = session.focusCap
		elseif key == "passes" then
			patch.passes = session.passes
		elseif key == "counters" then
			patch.counters = profile.stats
		elseif key == "server" then
			patch.server = session.serverInfo
		elseif key == "volatile" then
			patch.volatile = DataService.usingMock
		end
	end
	table.clear(session.dirty)
	return patch
end

function Profiles.flush(session)
	if next(session.dirty) == nil then
		return
	end
	syncEvent:FireClient(session.player, buildPatch(session))
end

-- Session lifecycle -------------------------------------------------------------------------------
local function createLeaderstats(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local power = Instance.new("StringValue")
	power.Name = "Power"
	power.Value = "0"
	power.Parent = stats
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Lock-Ins"
	rebirths.Parent = stats
	stats.Parent = player
end

local function applyCharacter(session, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid then
		return
	end
	humanoid.Died:Connect(function()
		task.delay(2.2, function()
			if session.player.Parent and Profiles.sessions[session.player] == session then
				session.player:LoadCharacter()
			end
		end)
	end)
	if session.profile.rebirths > 0 then
		task.defer(function()
			-- Wait for the avatar's own accessories so the scale applies to all of them.
			if not session.player:HasAppearanceLoaded() then
				session.player.CharacterAppearanceLoaded:Wait()
			end
			if character.Parent then
				Cosmetics.refresh(character, session.profile.rebirths)
			end
		end)
	end
end
Profiles.applyCharacter = applyCharacter

local function onPlayerAdded(player: Player)
	if Profiles.sessions[player] or player:GetAttribute("Loading") then
		return
	end
	player:SetAttribute("Loading", true)
	createLeaderstats(player)

	local profile, reason = DataService.load(player.UserId)
	if not profile then
		player:Kick("Your HUSS progress could not be loaded (" .. tostring(reason) .. "). Nothing was lost - please rejoin in a minute.")
		return
	end
	if player.Parent == nil then
		DataService.save(player.UserId, profile, true)
		return
	end

	local session = {
		player = player,
		profile = profile,
		passes = {},
		stats = nil,
		dirty = {},
		focus = 0, -- the lock-in meter, 0..1
		focusCap = 1, -- HUSS Energy multiplier at a full meter (set by the training zone)
		streak = 0,
		tokens = Config.HUSS_BURST,
		tokenClock = os.clock(),
		lastManualHuss = 0,
		lastHussClock = 0,
		autoAccumulator = 0,
		inShowZone = false,
		venueAt = nil, -- id of the venue whose stage they are standing on
		venueAccess = {}, -- [venue id] = may perform there
		zoneAt = nil, -- id of the training zone they are standing in (earned or not)
		zoneAccess = {}, -- [zone id] = gets its bonus
		trainingZone = nil, -- the zone record whose bonus they are getting right now
		busyUntil = 0,
		showCooldownUntil = 0,
		cheerCooldownUntil = 0,
		cheerRefills = 0, -- cheers that refilled this player since their own last show-off (Config.CHEER_REFILLS_PER_SHOW)
		beat = 0,
		lastBeatClock = 0,
		lastSave = os.clock(),
		joinedClock = os.clock(),
		serverInfo = {},
		publicDirty = false,
		countersDirty = false,
	}
	if Profiles.passLoader then
		local ok, err = pcall(Profiles.passLoader, session)
		if not ok then
			warn("[Profiles] pass check failed: " .. tostring(err))
		end
	end
	Profiles.sessions[player] = session
	Profiles.recompute(session)
	Profiles.refreshUnlocks(session, false)
	for _, key in ALL_KEYS do
		session.dirty[key] = true
	end
	player:SetAttribute("Loading", nil)
	player:SetAttribute("Loaded", true)

	for _, callback in loadedCallbacks do
		task.spawn(callback, session)
	end

	player.CharacterAdded:Connect(function(character)
		applyCharacter(session, character)
	end)
	player:LoadCharacter()
	Profiles.flush(session)
end

-- Saves started when a player leaves and not finished yet. The server's close (BindToClose) waits for
-- these too: when the last player leaves, the server shuts down while that player's save is in flight.
local leavingSaves = 0

local function onPlayerRemoving(player: Player)
	local session = Profiles.sessions[player]
	if not session then
		return
	end
	for _, callback in leavingCallbacks do
		pcall(callback, session)
	end
	Profiles.sessions[player] = nil
	leavingSaves += 1
	local ok, err = pcall(DataService.save, player.UserId, session.profile, true)
	leavingSaves -= 1
	if not ok then
		warn("[Profiles] save on leave failed: " .. tostring(err))
	end
end

function Profiles.init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	-- Replicate dirty state ~10x per second, public attributes and counters a little slower.
	local flushTimer, slowTimer, saveTimer = 0, 0, 0
	RunService.Heartbeat:Connect(function(dt)
		flushTimer += dt
		slowTimer += dt
		saveTimer += dt
		if flushTimer >= 0.1 then
			flushTimer = 0
			for _, session in Profiles.sessions do
				Profiles.flush(session)
			end
		end
		if slowTimer >= 1 then
			for _, session in Profiles.sessions do
				session.profile.stats.playSeconds += slowTimer
				if session.publicDirty then
					session.publicDirty = false
					updatePublic(session)
				end
				if session.countersDirty then
					session.countersDirty = false
					session.dirty.counters = true
				end
			end
			slowTimer = 0
		end
		if saveTimer >= 5 then
			saveTimer = 0
			local now = os.clock()
			for player, session in Profiles.sessions do
				if now - session.lastSave >= Config.AUTOSAVE_SECONDS then
					session.lastSave = now
					task.spawn(function()
						DataService.save(player.UserId, session.profile, false)
						for _, hook in Profiles.saveHooks do
							pcall(hook, session)
						end
					end)
				end
			end
		end
	end)

	game:BindToClose(function()
		local pending = 0
		for player, session in Profiles.sessions do
			pending += 1
			task.spawn(function()
				DataService.save(player.UserId, session.profile, true)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while (pending > 0 or leavingSaves > 0) and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

Profiles.saveHooks = {} -- function(session) called after each autosave (leaderboards)

return Profiles
