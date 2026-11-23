-- SHOW OFF: converts HUSS Energy into HUSS Power in front of the party, tracks which partygoers
-- are currently HUSSing, and handles the multiplayer bits (chains, cheers, town lock-in).
--
-- The crowd is purely visual on the clients. The server only keeps, per partygoer, the server
-- time until which they stay inspired; clients animate from that.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Net = require(ReplicatedStorage.Shared.Net)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local Profiles = require(script.Parent.Profiles)

local PartyService = {}

PartyService.onShowOff = {} -- callbacks(session, result) for quests etc.

local T = Config.Tutorial
local npcCount = WorldSpec.getNpcCount()
local inspiredUntil = table.create(npcCount, 0)
local activeShows = {} -- [Player] = show
local chain = { links = 0, lastUserId = 0, expires = 0, value = 0 }
local townUntil = 0
local townCooldownUntil = 0
local hypeUntil = 0 -- "Hype The Server" product

local showEvent = Net.event("ShowOff")
local partyStateEvent = Net.event("PartyState")

local function now(): number
	return workspace:GetServerTimeNow()
end

function PartyService.serverPowerMult(): number
	local t = now()
	return (t < townUntil and Config.TOWN_EVENT_MULT or 1) * (t < hypeUntil and Config.SERVER_HYPE_MULT or 1)
end

local function snapshot()
	return { inspiredUntil = inspiredUntil, townUntil = townUntil, hypeUntil = hypeUntil }
end

local function refreshServerInfo()
	local mult = PartyService.serverPowerMult()
	for _, session in Profiles.sessions do
		session.serverInfo = { powerMult = mult, townUntil = townUntil, hypeUntil = hypeUntil }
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

local function startTownEvent(byName: string)
	local t = now()
	townUntil = t + Config.TOWN_EVENT_SECONDS
	townCooldownUntil = t + Config.TOWN_EVENT_COOLDOWN
	for i = 1, npcCount do
		inspiredUntil[i] = math.max(inspiredUntil[i], townUntil)
	end
	refreshServerInfo()
	scheduleRefresh(townUntil)
	partyStateEvent:FireAllClients(snapshot()) -- everyone keeps HUSSing for the whole event
	Profiles.notifyAll("town", { by = byName, seconds = Config.TOWN_EVENT_SECONDS, mult = Config.TOWN_EVENT_MULT })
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

-- Returns ok, message.
function PartyService.tryShowOff(player: Player, force: boolean?)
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
	if not force and not WorldSpec.inShowZone(root.Position, 4) then
		return false, "Step onto the SHOW OFF stage at the party first!"
	end
	local spent = profile.energy
	if spent < stats.capacity * Config.SHOWOFF_MIN_FRACTION then
		return false, string.format("You need at least %d%% HUSS Energy to show off. Go HUSS!", math.floor(Config.SHOWOFF_MIN_FRACTION * 100))
	end

	local preview = Formulas.previewShow(stats, spent, npcCount)

	-- Partygoers who were already HUSSing get hyped even harder.
	local rehyped = 0
	for i = 1, preview.inspired do
		if inspiredUntil[i] > t then
			rehyped += 1
		end
	end
	local crowdMult = 1 + preview.inspired * stats.npcBonus + rehyped * stats.npcBonus * Config.REHYPE_BONUS

	-- Chain: back-to-back show-offs by different players of comparable strength.
	local soloValue = preview.base * preview.crowdMult * preview.fullMult
	local links = 0
	if chain.expires > t and chain.lastUserId ~= player.UserId and chain.value >= soloValue * Config.CHAIN_MIN_RELATIVE then
		links = math.min(Config.CHAIN_MAX_LINKS, chain.links + 1)
	end
	local chainMult = 1 + links * Config.CHAIN_STEP

	local townBonus = preview.town and Config.TOWN_BONUS or 1
	local payout = math.max(1, math.floor(preview.base * crowdMult * preview.fullMult * stats.powerMult * chainMult * townBonus))

	local move = Config.Moves[profile.move]
	local duration = move.duration
	local endsAt = t + duration

	-- Apply.
	profile.energy = 0
	Profiles.dirty(session, "energy")
	local firstShow = profile.stats.showOffs == 0
	profile.stats.showOffs += 1
	profile.stats.inspired += preview.inspired
	if preview.full then
		profile.stats.fullSends += 1
	end
	if preview.town then
		profile.stats.townLockIns += 1
	end
	profile.stats.bestShow = math.max(profile.stats.bestShow, payout)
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
		payout = payout,
		firstShow = firstShow,
	}
	for _, other in Players:GetPlayers() do
		if other == player then
			showEvent:FireClient(other, info, result)
		else
			showEvent:FireClient(other, info)
		end
	end

	if preview.town and t >= townCooldownUntil then
		-- Let the show land before the whole town celebrates.
		task.delay(duration * 0.75, function()
			startTownEvent(player.DisplayName)
		end)
		townCooldownUntil = t + Config.TOWN_EVENT_COOLDOWN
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

	-- The cheerer catches some of the energy.
	local profile, stats = session.profile, session.stats
	profile.energy = math.min(stats.capacity, profile.energy + stats.capacity * Config.CHEER_ENERGY_FRACTION)
	profile.stats.cheers += 1
	session.countersDirty = true
	Profiles.dirty(session, "energy")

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
	})
end

-- Studio test hook.
function PartyService.debugTownEvent(byName: string)
	startTownEvent(byName)
end

function PartyService.init()
	Profiles.serverPowerMult = PartyService.serverPowerMult

	Net.event("ShowOffRequest").OnServerEvent:Connect(function(player)
		local ok, message = PartyService.tryShowOff(player, false)
		if not ok and message then
			Profiles.toast(player, message, "warn")
		end
	end)
	Net.event("Cheer").OnServerEvent:Connect(onCheer)

	Profiles.onLoaded(function(session)
		session.serverInfo = { powerMult = PartyService.serverPowerMult(), townUntil = townUntil, hypeUntil = hypeUntil }
		session.dirty.server = true
		partyStateEvent:FireClient(session.player, snapshot())
	end)
	Profiles.onLeaving(function(session)
		activeShows[session.player] = nil
	end)
end

return PartyService
