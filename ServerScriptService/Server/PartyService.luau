-- SHOW OFF: converts HUSS Energy into HUSS Power in front of a venue's crowd, tracks which of them
-- are currently HUSSing, and handles the multiplayer bits (chains, cheers, venue lock-ins).
--
-- Venues are data (see Shared/Venues). Anyone can walk into any of them and watch; performing at
-- one needs to be on its list (earned once, kept for good), which is checked here.
--
-- The crowds are purely visual on the clients. The server only keeps, per person in each crowd,
-- the server time until which they stay inspired; clients animate from that.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Net = require(ReplicatedStorage.Shared.Net)
local Venues = require(ReplicatedStorage.Shared.Venues)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local Profiles = require(script.Parent.Profiles)

local PartyService = {}

PartyService.onShowOff = {} -- callbacks(session, result) for quests etc.

local T = Config.Tutorial
local venueStates = {} -- [venue id] = { venue, inspiredUntil, chain, lockedUntil, cooldownUntil }
local activeShows = {} -- [Player] = show
local hypeUntil = 0 -- "Hype The Server" product

for _, venue in Venues.list do
	venueStates[venue.id] = {
		venue = venue,
		inspiredUntil = table.create(venue.npcCount, 0),
		chain = { links = 0, lastUserId = 0, expires = 0, value = 0 },
		lockedUntil = 0, -- the whole crowd is locked in until then (server-wide boost)
		cooldownUntil = 0,
	}
end

local showEvent = Net.event("ShowOff")
local partyStateEvent = Net.event("PartyState")

local function now(): number
	return workspace:GetServerTimeNow()
end

-- Server-wide boost from locked-in venues: the best single venue, or more when every venue in
-- town is locked in at the same time.
local function eventInfo(t: number)
	local best, locked, earliest = 1, 0, math.huge
	for _, state in venueStates do
		if t < state.lockedUntil then
			locked += 1
			best = math.max(best, state.venue.eventMult)
			earliest = math.min(earliest, state.lockedUntil)
		end
	end
	local wholeTown = #Venues.list > 1 and locked >= #Venues.list
	if wholeTown then
		best = math.max(best, Config.WHOLE_TOWN_MULT)
	end
	return best, wholeTown, wholeTown and earliest or 0
end

function PartyService.serverPowerMult(): number
	local t = now()
	local eventMult = eventInfo(t)
	return eventMult * (t < hypeUntil and Config.SERVER_HYPE_MULT or 1)
end

local function snapshot()
	local venues = {}
	for id, state in venueStates do
		venues[id] = { inspiredUntil = state.inspiredUntil, lockedUntil = state.lockedUntil }
	end
	return { venues = venues, hypeUntil = hypeUntil }
end

local function serverInfo()
	local t = now()
	local eventMult, wholeTown, townUntil = eventInfo(t)
	local events = {}
	for id, state in venueStates do
		events[id] = state.lockedUntil
	end
	return {
		powerMult = eventMult * (t < hypeUntil and Config.SERVER_HYPE_MULT or 1),
		eventMult = eventMult,
		events = events,
		wholeTown = wholeTown,
		townUntil = townUntil,
		hypeUntil = hypeUntil,
	}
end

local function refreshServerInfo()
	local info = serverInfo()
	for _, session in Profiles.sessions do
		session.serverInfo = info
		session.dirty.server = true
	end
	Profiles.recomputeAll()
end

local function scheduleRefresh(at: number)
	task.delay(math.max(0, at - now()) + 0.5, refreshServerInfo)
end

-- "Hype The Server": everyone gets boosted power for a while.
function PartyService.startServerHype(minutes: number, buyerName: string)
	hypeUntil = math.max(hypeUntil, now()) + minutes * 60
	refreshServerInfo()
	scheduleRefresh(hypeUntil)
	partyStateEvent:FireAllClients(snapshot())
	Profiles.notifyAll("serverHype", { by = buyerName, minutes = minutes, mult = Config.SERVER_HYPE_MULT })
end

-- A whole venue just locked in: its crowd keeps HUSSing and the server gets a boost.
local function startVenueEvent(state, byName: string)
	local t = now()
	state.lockedUntil = t + Config.TOWN_EVENT_SECONDS
	state.cooldownUntil = t + Config.TOWN_EVENT_COOLDOWN
	for i = 1, state.venue.npcCount do
		state.inspiredUntil[i] = math.max(state.inspiredUntil[i], state.lockedUntil)
	end
	local eventMult, wholeTown = eventInfo(t)
	refreshServerInfo()
	scheduleRefresh(state.lockedUntil)
	partyStateEvent:FireAllClients(snapshot()) -- everyone keeps HUSSing for the whole event
	Profiles.notifyAll("venueLocked", {
		venue = state.venue.id,
		by = byName,
		seconds = Config.TOWN_EVENT_SECONDS,
		mult = eventMult,
		wholeTown = wholeTown,
	})
end

local function freezeCharacter(player: Player, duration: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local walkSpeed, jumpHeight = humanoid.WalkSpeed, humanoid.JumpHeight
	if walkSpeed <= 0 then
		walkSpeed = game:GetService("StarterPlayer").CharacterWalkSpeed
	end
	humanoid.WalkSpeed = 0
	humanoid.JumpHeight = 0
	task.delay(duration, function()
		if humanoid.Parent then
			humanoid.WalkSpeed = walkSpeed
			humanoid.JumpHeight = jumpHeight > 0 and jumpHeight or 7.2
		end
	end)
end

-- Why this player may not perform at this venue yet (nil when they may).
function PartyService.lockReason(session, venue): string?
	if Venues.unlocked(venue, session.profile) then
		return nil
	end
	local counter = Venues.requirementCounter(venue, session.profile)
	return string.format("%s is guest list only. %s to perform here%s.", venue.name, Venues.requirementText(venue), counter and (" (" .. counter .. ")") or "")
end

-- Returns ok, message.
-- options: venue (id; default = the stage you are standing on), ignoreZone, ignoreLock (tests only)
function PartyService.tryShowOff(player: Player, options)
	options = options or {}
	local session = Profiles.get(player)
	if not session then
		return false, "Still loading..."
	end
	local t = now()
	if session.busyUntil > t then
		return false, "Already showing off"
	end
	if t < session.showCooldownUntil then
		return false, "Catch your breath first"
	end
	local profile, stats = session.profile, session.stats
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return false, "No character"
	end

	local venue = Venues.at(root.Position, 4)
	if options.venue and options.ignoreZone then
		venue = Venues.get(options.venue)
	end
	if not venue then
		return false, "Step onto a SHOW OFF stage first!"
	end
	if not options.ignoreLock then
		local reason = PartyService.lockReason(session, venue)
		if reason then
			return false, reason
		end
	end
	local spent = profile.energy
	-- The minimum is a share of the driven tank, not of the whole tank (Formulas.derive).
	if spent < stats.showMin then
		return false, string.format("You need at least %d%% HUSS Energy to show off. Go HUSS!", Formulas.showMinPercent(stats))
	end

	local state = venueStates[venue.id]
	local inspiredUntil = state.inspiredUntil
	local chain = state.chain
	local npcCount = venue.npcCount
	local preview = Formulas.previewShow(stats, spent, venue)

	-- People who were already HUSSing get hyped even harder.
	local rehyped = 0
	for i = 1, preview.inspired do
		if inspiredUntil[i] > t then
			rehyped += 1
		end
	end
	local crowdMult = 1 + preview.inspired * stats.npcBonus + rehyped * stats.npcBonus * Config.REHYPE_BONUS

	-- Chain: back-to-back show-offs at the same venue by different players of comparable strength.
	local soloValue = preview.base * preview.crowdMult * preview.fullMult
	local links = 0
	if chain.expires > t and chain.lastUserId ~= player.UserId and chain.value >= soloValue * Config.CHAIN_MIN_RELATIVE then
		links = math.min(Config.CHAIN_MAX_LINKS, chain.links + 1)
	end
	local chainMult = 1 + links * Config.CHAIN_STEP

	local townBonus = preview.town and Config.TOWN_BONUS or 1
	local payout = math.max(1, math.floor(preview.base * crowdMult * preview.fullMult * stats.powerMult * chainMult * townBonus * preview.venueMult))

	local move = Config.Moves[profile.move]
	local duration = move.duration
	local endsAt = t + duration

	-- Apply.
	profile.energy = 0
	Profiles.dirty(session, "energy")
	local firstShow = profile.stats.showOffs == 0
	local shows = profile.venues.shows
	local firstHere = (shows[venue.id] or 0) == 0
	shows[venue.id] = (shows[venue.id] or 0) + 1
	Profiles.dirty(session, "venues")
	-- This move's count: its first show-off still plays the cinematic for a player who turned SHOW-OFF
	-- CINEMATICS off (the client reads result.firstOfMove; it never decides this itself).
	local moveKey = tostring(profile.move)
	local firstOfMove = (tonumber(profile.moveShows[moveKey]) or 0) == 0
	profile.moveShows[moveKey] = (tonumber(profile.moveShows[moveKey]) or 0) + 1
	profile.stats.showOffs += 1
	profile.stats.inspired += preview.inspired
	if preview.full then
		profile.stats.fullSends += 1
	end
	-- For the client's milestones (Results.milestone): the first whole crowd ever, a new record.
	local lockInsBefore = profile.stats.townLockIns
	if preview.town then
		profile.stats.townLockIns += 1
	end
	local bestBefore = profile.stats.bestShow
	profile.stats.bestShow = math.max(profile.stats.bestShow, payout)
	profile.stats.runBest = math.max(profile.stats.runBest or 0, payout) -- rewards are sized by it (Formulas.rewardBasis)
	session.cheerRefills = 0 -- their own show-off: the next cheer refills them again (onCheer)
	session.countersDirty = true
	Profiles.addPower(session, payout)
	session.busyUntil = endsAt
	session.showCooldownUntil = endsAt + Config.SHOWOFF_COOLDOWN
	if profile.tutorial <= T.SHOW then
		profile.tutorial = T.UPGRADE
		Profiles.dirty(session, "tutorial")
	end

	local stayUntil = endsAt + Config.NPC_INSPIRED_SECONDS
	for i = 1, preview.inspired do
		inspiredUntil[i] = math.max(inspiredUntil[i], stayUntil)
	end

	chain.links = links
	chain.lastUserId = player.UserId
	chain.expires = endsAt + Config.CHAIN_WINDOW
	chain.value = soloValue

	local show = {
		performer = player,
		session = session,
		venue = venue.id,
		endsAt = endsAt,
		payout = payout,
		origin = root.Position,
		cheerers = {},
		cheerCount = 0,
	}
	activeShows[player] = show
	player:SetAttribute("Performing", true)
	freezeCharacter(player, duration)
	task.delay(duration, function()
		if activeShows[player] == show then
			activeShows[player] = nil
		end
		if player.Parent then
			player:SetAttribute("Performing", false)
		end
	end)

	local info = {
		uid = player.UserId,
		name = player.DisplayName,
		venue = venue.id,
		move = profile.move,
		ball = profile.ball,
		t0 = t,
		duration = duration,
		origin = root.Position,
		inspired = preview.inspired,
		npcUntil = stayUntil,
		full = preview.full,
		town = preview.town,
		chain = links,
		payout = payout,
	}
	local result = {
		venue = venue.id,
		spent = spent,
		base = preview.base,
		conversion = stats.conversion,
		movePower = stats.movePower,
		inspired = preview.inspired,
		npcCount = npcCount,
		rehyped = rehyped,
		crowdMult = crowdMult,
		fullMult = preview.fullMult,
		powerMult = stats.powerMult,
		chainMult = chainMult,
		townBonus = townBonus,
		venueMult = preview.venueMult,
		payout = payout,
		firstShow = firstShow,
		firstHere = firstHere,
		bestBefore = bestBefore,
		lockInsBefore = lockInsBefore,
		firstOfMove = firstOfMove,
	}
	for _, other in Players:GetPlayers() do
		if other == player then
			showEvent:FireClient(other, info, result)
		else
			showEvent:FireClient(other, info)
		end
	end

	if preview.town and t >= state.cooldownUntil then
		-- Let the show land before the whole venue celebrates.
		task.delay(duration * 0.75, function()
			startVenueEvent(state, player.DisplayName)
		end)
		state.cooldownUntil = t + Config.TOWN_EVENT_COOLDOWN
	end

	for _, callback in PartyService.onShowOff do
		task.spawn(callback, session, result)
	end
	return true, nil
end

local function onCheer(player: Player)
	local session = Profiles.get(player)
	if not session then
		return
	end
	local t = now()
	if t < session.cheerCooldownUntil then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local best, bestDistance
	for performer, show in activeShows do
		if performer ~= player and show.endsAt > t and not show.cheerers[player.UserId] and show.cheerCount < Config.CHEER_MAX then
			local distance = (root.Position - show.origin).Magnitude
			if distance <= Config.CHEER_RANGE and (not bestDistance or distance < bestDistance) then
				best, bestDistance = show, distance
			end
		end
	end
	if not best then
		return
	end
	best.cheerers[player.UserId] = true
	best.cheerCount += 1
	session.cheerCooldownUntil = t + Config.CHEER_COOLDOWN

	-- The cheerer catches some of the energy: a share of the driven tank, like SHOW OFF's minimum
	-- and smaller than it, so that one cheer alone never pays for a show-off. Since 2026-12-01 only
	-- CHEER_REFILLS_PER_SHOW cheers between two of their own show-offs do, so no group of players can
	-- keep showing off without HUSSing; every cheer still pays the performer's bonus below.
	local profile, stats = session.profile, session.stats
	local limit = Config.CHEER_REFILLS_PER_SHOW
	local refilled = false -- the cheerer's toast mentions energy only when some came (Notifications)
	if limit <= 0 or (session.cheerRefills or 0) < limit then
		session.cheerRefills = (session.cheerRefills or 0) + 1
		local before = profile.energy
		profile.energy = math.min(stats.capacity, profile.energy + stats.drivenCapacity * Config.CHEER_ENERGY_FRACTION)
		refilled = profile.energy > before
		Profiles.dirty(session, "energy")
	end
	profile.stats.cheers += 1
	session.countersDirty = true

	-- The performer earns a little extra for every player hyping them up.
	local bonus = math.floor(best.payout * Config.CHEER_BONUS)
	local performerSession = Profiles.get(best.performer)
	if performerSession and bonus > 0 then
		Profiles.addPower(performerSession, bonus)
	end
	Profiles.notifyAll("cheer", {
		from = player.UserId,
		fromName = player.DisplayName,
		to = best.performer.UserId,
		bonus = bonus,
		energy = refilled,
	})
end

-- First time a player sets foot in a venue: remember it (fast travel can build on this later)
-- and pay a small finder's fee so exploring is worth it.
local function checkDiscovery(session)
	local character = session.player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local id = WorldSpec.venueAround(root.Position)
	local seen = session.profile.venues.seen
	if not id or seen[id] then
		return
	end
	seen[id] = true
	Profiles.dirty(session, "venues")
	local venue = Venues.byId[id]
	if venue.order <= 1 then
		return -- the party is where everyone starts
	end
	local reward = math.max(Config.VENUE_DISCOVERY_MIN, math.floor(session.profile.stats.bestShow * Config.VENUE_DISCOVERY_SHOWS))
	Profiles.addPower(session, reward)
	Profiles.notify(session.player, "venueDiscovered", {
		venue = id,
		reward = reward,
		unlocked = Venues.unlocked(venue, session.profile),
	})
end

-- Studio test hooks.
function PartyService.debugVenueEvent(venueId: string, byName: string)
	local state = venueStates[venueId]
	if state then
		startVenueEvent(state, byName)
	end
end

function PartyService.debugState(venueId: string)
	local state = venueStates[venueId]
	if not state then
		return nil
	end
	local t = now()
	local inspired = 0
	for _, untilTime in state.inspiredUntil do
		if untilTime > t then
			inspired += 1
		end
	end
	return { inspired = inspired, total = state.venue.npcCount, locked = state.lockedUntil > t, lockedFor = math.max(0, state.lockedUntil - t) }
end

function PartyService.init()
	Profiles.serverPowerMult = PartyService.serverPowerMult

	Net.event("ShowOffRequest").OnServerEvent:Connect(function(player)
		local ok, message = PartyService.tryShowOff(player)
		if not ok and message then
			Profiles.toast(player, message, "warn")
		end
	end)
	Net.event("Cheer").OnServerEvent:Connect(onCheer)

	Profiles.onLoaded(function(session)
		session.serverInfo = serverInfo()
		session.dirty.server = true
		partyStateEvent:FireClient(session.player, snapshot())
	end)
	Profiles.onLeaving(function(session)
		activeShows[session.player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, session in Profiles.sessions do
				checkDiscovery(session)
			end
		end
	end)
end

return PartyService
