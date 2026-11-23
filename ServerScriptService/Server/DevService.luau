-- Studio-only test hooks. None of this exists in live servers: the Dev remote is only created
-- in Studio and init() returns immediately elsewhere.

local AssetService = game:GetService("AssetService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local DevFlags = require(ReplicatedStorage.Shared.DevFlags)
local Format = require(ReplicatedStorage.Shared.Format)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Net = require(ReplicatedStorage.Shared.Net)
local Venues = require(ReplicatedStorage.Shared.Venues)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local DataService = require(script.Parent.DataService)
local PartyService = require(script.Parent.PartyService)
local Profiles = require(script.Parent.Profiles)

local DevService = {}

local TRUSTED_AUDIO = { APMOfficial = true, ProSoundEffects = true, DistrokidOfficial = true, Roblox = true, Monstercat = true }

local function teleport(player: Player, position: Vector3, lookAt: Vector3?)
	local character = player.Character
	if character then
		local target = position + Vector3.new(0, 3.5, 0)
		character:PivotTo(lookAt and CFrame.lookAt(target, Vector3.new(lookAt.X, target.Y, lookAt.Z)) or CFrame.new(target))
	end
end

local commands = {}

function commands.energy(session, fraction)
	local stats = session.stats
	session.profile.energy = stats.capacity * math.clamp(tonumber(fraction) or 1, 0, 1)
	Profiles.dirty(session, "energy")
end

function commands.power(session, amount)
	Profiles.addPower(session, tonumber(amount) or 1000)
end

-- tp <venue id>            onto that venue's stage
-- tp arrival <venue id>    where a traveller would land
-- tp alley | court         a training spot
-- tp at x y z [lx ly lz]   anywhere
function commands.tp(session, where, a, b, c, lx, ly, lz)
	local venue = Venues.get(where)
	if venue then
		teleport(session.player, venue.stage, venue.floorCenter)
	elseif where == "arrival" and Venues.get(a) then
		local arrival = Venues.get(a).arrival
		teleport(session.player, arrival.Position, arrival.Position + arrival.LookVector * 20)
	elseif where == "alley" then
		local zone = WorldSpec.TrainingZones[2]
		teleport(session.player, zone.center, WorldSpec.Club.stage)
	elseif where == "at" then
		teleport(session.player, Vector3.new(tonumber(a) or 0, tonumber(b) or 0, tonumber(c) or 0), lx and Vector3.new(tonumber(lx) or 0, tonumber(ly) or 0, tonumber(lz) or 0) or nil)
	else
		teleport(session.player, WorldSpec.SpawnPosition, Vector3.new(0, 0, -100))
	end
	return "ok"
end

-- show [venue id] [force]: goes to the stage and asks to show off there (the lock still applies
-- unless `force` is given).
function commands.show(session, venueId, force)
	local venue = Venues.get(venueId) or Venues.list[1]
	teleport(session.player, venue.stage, venue.floorCenter)
	task.wait(0.3)
	local ok, message = PartyService.tryShowOff(session.player, { venue = venue.id, ignoreZone = true, ignoreLock = force == "force" or force == true })
	print("[DEV] show ->", ok, message)
	return tostring(ok) .. (message and (" | " .. message) or "")
end

-- Who may perform where, and what the crowds are doing.
function commands.venues(session)
	local lines = {}
	for _, venue in Venues.list do
		local state = PartyService.debugState(venue.id)
		table.insert(lines, string.format(
			"%s: %s | %s | x%s | crowd %d/%d%s | shows here %d | seen %s",
			venue.id,
			Venues.requirementMet(venue, session.profile) and "OPEN" or ("LOCKED " .. tostring(Venues.requirementCounter(venue, session.profile))),
			Venues.requirementText(venue),
			tostring(venue.powerMult),
			state.inspired, state.total, state.locked and string.format(" LOCKED IN %.0fs", state.lockedFor) or "",
			session.profile.venues.shows[venue.id] or 0,
			tostring(session.profile.venues.seen[venue.id] == true)
		))
	end
	return table.concat(lines, " ;; ")
end

-- Gives just enough HUSS Power to get on a venue's list.
function commands.unlock(session, venueId)
	local venue = Venues.get(venueId)
	if not venue then
		return "no such venue"
	end
	for _, part in Venues.requirementParts(venue, session.profile) do
		if part.numeric and part.have < part.need then
			Profiles.addPower(session, part.need - part.have)
		end
	end
	return tostring(Venues.requirementMet(venue, session.profile))
end

function commands.move(session, id)
	id = math.clamp(math.floor(tonumber(id) or 1), 1, #Config.Moves)
	session.profile.moveMax = math.max(session.profile.moveMax, id)
	session.profile.move = id
	Profiles.dirty(session, "move", "moveMax")
	Profiles.recompute(session)
end

function commands.ball(session, id)
	session.profile.ball = math.clamp(math.floor(tonumber(id) or 1), 1, #Config.Balls)
	Profiles.dirty(session, "ball")
	Profiles.recompute(session)
end

function commands.upgrade(session, id, level)
	local upgrade = Config.getUpgrade(id)
	if upgrade then
		session.profile.upgrades[id] = math.clamp(math.floor(tonumber(level) or 0), 0, upgrade.max)
		Profiles.dirty(session, "upgrades")
		Profiles.recompute(session)
	end
end

function commands.rebirths(session, level)
	session.profile.rebirths = math.max(0, math.floor(tonumber(level) or 0))
	Profiles.dirty(session, "rebirths")
	Profiles.recompute(session)
	local character = session.player.Character
	if character then
		require(script.Parent.Cosmetics).refresh(character, session.profile.rebirths)
	end
end

function commands.reset(session)
	local fresh = DataService.newProfile()
	for key, value in fresh do
		session.profile[key] = value
	end
	session.focus = 0
	for key in session.profile do
		session.dirty[key] = true
	end
	session.dirty.counters = true
	Profiles.recompute(session)
	Profiles.refreshVenueAccess(session, false)
end

function commands.tutorial(session, step)
	session.profile.tutorial = math.clamp(math.floor(tonumber(step) or 1), 1, Config.Tutorial.DONE)
	Profiles.dirty(session, "tutorial")
end

function commands.dump(session)
	local p, s = session.profile, session.stats
	local text = string.format(
		"energy %s/%s | power %s | total %s | eph %s | conv %.2f | npc +%.1f%% | wow x%.1f | powerMult x%.2f | focus %.2f (max x%.1f) | ball %d | move %d | tut %d | onCourt %s | inZone %s",
		Format.number(p.energy), Format.number(s.capacity), Format.number(p.power), Format.number(p.totalPower),
		Format.number(s.energyPerHuss), s.conversion, s.npcBonus * 100, s.wowMult, s.powerMult, session.focus, s.focusMax, p.ball, p.move, p.tutorial,
		tostring(session.onCourt), tostring(session.inShowZone)
	) .. string.format(" | stage %s | run %s", tostring(session.venueAt), Format.number(p.runPower))
	print("[DEV] " .. text)
	return text
end

function commands.profile(session)
	return session.profile
end

function commands.town(session, venueId)
	PartyService.debugVenueEvent(venueId or "party", session.player.DisplayName)
	return "venue lock-in started at " .. tostring(venueId or "party")
end

-- Looks a keyword up in Roblox's licensed audio libraries. kind: "music" or anything else for SFX.
function commands.audio(_, keyword, kind, maxResults)
	local lines = {}
	local params = Instance.new("AudioSearchParams")
	params.SearchKeyword = tostring(keyword)
	params.AudioSubType = kind == "music" and Enum.AudioSubType.Music or Enum.AudioSubType.SoundEffect
	local pages = AssetService:SearchAudio(params)
	local limit = tonumber(maxResults) or 8
	for _ = 1, 5 do
		for _, item in pages:GetCurrentPage() do
			local creator = item.Creator and item.Creator.Name or "?"
			if TRUSTED_AUDIO[creator] and #lines < limit then
				local description = string.gsub(string.sub(item.Description or "", 1, 60), "%s+", " ")
				table.insert(lines, string.format("%s | %ss | %s | %s | %s", tostring(item.Id), tostring(item.Duration), tostring(item.Title), creator, description))
			end
		end
		if #lines >= limit or pages.IsFinished then
			break
		end
		pages:AdvanceToNextPageAsync()
	end
	if #lines == 0 then
		return "(nothing from licensed libraries)"
	end
	return table.concat(lines, " ;; ")
end

-- Applies `count` manual husses straight through the service (bypasses the remote).
function commands.huss(session, count)
	local HussService = require(script.Parent.HussService)
	local gained = HussService.apply(session, math.clamp(math.floor(tonumber(count) or 1), 1, 100000), true)
	return "gained " .. Format.number(gained)
end

function commands.action(session, name, ...)
	local Actions = require(script.Parent.Actions)
	local ok, message = Actions.run(session, name, ...)
	return tostring(ok) .. (message and (" | " .. message) or "")
end

-- Greedy-player simulation of the economy using the real formulas: prints how long each milestone
-- takes so pacing can be judged without playing for an hour.
local function economySim()
	local profile = DataService.newProfile()
	local venue = Venues.list[1] -- always performs at the best venue it is allowed into
	local npcCount = venue.npcCount
	local tapsPerSecond = 4.5 -- average manual rate, before the triple bonus
	local loopOverhead = 15 -- walk to the stage, perform, walk back to the training spot
	local clock = 0
	local shows = 0
	local nextReport = 60
	local milestones = {}
	local function derive()
		return Formulas.derive(profile, { passes = {}, now = 0, serverPowerMult = 1 })
	end
	local function log(text)
		table.insert(milestones, string.format("[SIM] %7s  %s", Format.duration(clock), text))
	end
	local rebirthRequirement = Formulas.rebirthRequirement(0)
	while clock < 3 * 3600 and profile.rebirths == 0 do
		local stats = derive()
		local focusMult = 1 + 0.85 * (stats.focusMax - 1)
		local tripleAvg = 1 + (Config.TRIPLE_MULT - 1) / Config.TRIPLE_EVERY
		local rate = stats.energyPerHuss * focusMult * (tapsPerSecond * tripleAvg + stats.autoRate)
		local fillTime = stats.capacity / rate
		clock += fillTime + loopOverhead
		shows += 1
		local preview = Formulas.previewShow(stats, stats.capacity, venue)
		profile.power += preview.payout
		profile.totalPower += preview.payout
		profile.runPower += preview.payout
		local best = Venues.best(profile)
		if best ~= venue then
			venue = best
			npcCount = venue.npcCount
			log(string.format("VENUE -> %s (x%s) after %d show-offs", venue.name, tostring(venue.powerMult), shows))
		end
		if shows == 1 then
			log(string.format("first show-off: +%s power, inspired %d/%d, fill %.0fs", Format.number(preview.payout), preview.inspired, npcCount, fillTime))
		end
		-- Same policy as tools/balance_sim.py: grab the next ball/move when affordable, save up
		-- when one is within six shows, otherwise buy the cheapest upgrade.
		while true do
			local bought, saving = false, false
			local nextBall = Config.Balls[profile.ball + 1]
			local nextMove = Config.Moves[profile.moveMax + 1]
			local big = {}
			if nextBall then
				table.insert(big, { cost = nextBall.cost, apply = function()
					profile.ball += 1
					log("ball -> " .. nextBall.name)
				end })
			end
			if nextMove then
				table.insert(big, { cost = nextMove.cost, apply = function()
					profile.moveMax += 1
					profile.move = profile.moveMax
					log("move -> " .. nextMove.name)
				end })
			end
			table.sort(big, function(a, b)
				return a.cost < b.cost
			end)
			for _, item in big do
				if profile.power >= item.cost then
					profile.power -= item.cost
					item.apply()
					bought = true
					break
				elseif item.cost <= profile.power + 6 * preview.payout then
					saving = true
				end
			end
			if not bought then
				if saving then
					break
				end
				local bestCost, bestId
				for _, upgrade in Config.Upgrades do
					local level = profile.upgrades[upgrade.id]
					if level < upgrade.max then
						local cost = Formulas.upgradeCost(upgrade.id, level)
						if not bestCost or cost < bestCost then
							bestCost, bestId = cost, upgrade.id
						end
					end
				end
				if bestCost and profile.power >= bestCost then
					profile.power -= bestCost
					profile.upgrades[bestId] += 1
				else
					break
				end
			end
		end
		if clock >= nextReport then
			local s = derive()
			local p = Formulas.previewShow(s, s.capacity, venue)
			log(string.format(
				"show #%d @%s | cap %s | eph %s | per show %s | inspired %d/%d | fill %.0fs | total %s | rank %s",
				shows, venue.id, Format.number(s.capacity), Format.number(s.energyPerHuss), Format.number(p.payout), p.inspired, npcCount,
				s.capacity / (s.energyPerHuss * (1 + 0.85 * (s.focusMax - 1)) * (tapsPerSecond * tripleAvg + s.autoRate)),
				Format.number(profile.totalPower), Config.Ranks[Formulas.rankIndex(profile.totalPower)].name
			))
			nextReport = clock < 600 and clock + 60 or (clock < 3600 and clock + 300 or clock + 900)
		end
		if profile.runPower >= rebirthRequirement then
			log(string.format("LOCK IN #1 available after %d show-offs", shows))
			profile.rebirths = 1
		end
	end
	for _, line in milestones do
		print(line)
	end
	print("[SIM] done")
	return milestones
end

function commands.sim()
	return table.concat(economySim(), " ;; ")
end

local function audioSearch(keywords)
	for _, entry in keywords do
		local keyword = type(entry) == "table" and entry[1] or entry
		local subType = (type(entry) == "table" and entry[2] == "music") and Enum.AudioSubType.Music or Enum.AudioSubType.SoundEffect
		local ok, err = pcall(function()
			local params = Instance.new("AudioSearchParams")
			params.SearchKeyword = keyword
			params.AudioSubType = subType
			local pages = AssetService:SearchAudio(params)
			local printed = 0
			for _ = 1, 4 do
				for _, item in pages:GetCurrentPage() do
					local creator = item.Creator and item.Creator.Name or "?"
					if TRUSTED_AUDIO[creator] and printed < 5 then
						printed += 1
						print(string.format("[AUDIO] %s | %s | %ss | %s | %s | %s", keyword, tostring(item.Id), tostring(item.Duration), tostring(item.Title), creator, string.gsub(string.sub(item.Description or "", 1, 50), "%s+", " ")))
					end
				end
				if printed >= 5 or pages.IsFinished then
					break
				end
				pages:AdvanceToNextPageAsync()
			end
			if printed == 0 then
				print("[AUDIO] " .. keyword .. " | (nothing from licensed libraries)")
			end
		end)
		if not ok then
			print("[AUDIO] " .. keyword .. " | ERROR " .. tostring(err))
		end
		task.wait(0.25)
	end
	print("[AUDIO] done " .. HttpService:GenerateGUID(false):sub(1, 4))
end

-- Dev link (tools/devlink.js): long-polls a localhost daemon for test commands. Requires
-- HttpService.HttpEnabled, which only the dev project file turns on.
local LINK = "http://127.0.0.1:38917"

local function postResult(id, ok, value)
	pcall(function()
		HttpService:RequestAsync({
			Url = LINK .. "/result",
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
			Body = HttpService:JSONEncode({ id = id, ok = ok, value = value }),
		})
	end)
end

local function runLinked(devEvent, command)
	local player = Players:GetPlayers()[1]
	if command.target == "client" then
		if not player or not devEvent then
			postResult(command.id, false, "no player in the playtest yet")
			return
		end
		devEvent:FireClient(player, command.id, command.cmd, command.args or {})
		return -- the client answers through the Dev remote
	end
	local handler = commands[command.cmd]
	if not handler then
		postResult(command.id, false, "unknown server command: " .. tostring(command.cmd))
		return
	end
	local session = player and Profiles.get(player)
	if not session then
		postResult(command.id, false, "no loaded session yet")
		return
	end
	local ok, result = pcall(handler, session, table.unpack(command.args or {}))
	if ok then
		postResult(command.id, true, result == nil and "ok" or result)
	else
		postResult(command.id, false, tostring(result))
	end
end

local function linkLoop(devEvent)
	while true do
		local ok, response = pcall(function()
			return HttpService:RequestAsync({ Url = LINK .. "/poll", Method = "GET" })
		end)
		if ok and response.Success then
			local decoded, list = pcall(function()
				return HttpService:JSONDecode(response.Body)
			end)
			if decoded and type(list) == "table" then
				for _, command in list do
					task.spawn(runLinked, devEvent, command)
				end
			end
		else
			if not ok and string.find(tostring(response), "not enabled") then
				return -- HttpEnabled is off (release build): no dev link
			end
			task.wait(2)
		end
	end
end

function DevService.init()
	if not RunService:IsStudio() then
		return
	end
	local devEvent = Net.devEvent()
	if devEvent then
		devEvent.OnServerEvent:Connect(function(player, command, ...)
			if command == "__result" then
				local id, ok, value = ...
				postResult(id, ok, value)
				return
			end
			local session = Profiles.get(player)
			local handler = commands[command]
			if session and handler then
				handler(session, ...)
			end
		end)
	end
	task.spawn(linkLoop, devEvent)
	if DevFlags.economySim then
		task.spawn(economySim)
	end
	if DevFlags.audioSearch and #DevFlags.audioSearch > 0 then
		task.spawn(audioSearch, DevFlags.audioSearch)
	end
end

return DevService
