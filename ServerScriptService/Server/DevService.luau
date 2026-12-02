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
local TrainingZones = require(ReplicatedStorage.Shared.TrainingZones)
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
-- tp alley | court         a training zone (or: tp zone <zone id>)
-- tp at x y z [lx ly lz]   anywhere
function commands.tp(session, where, a, b, c, lx, ly, lz)
	local venue = Venues.get(where)
	if venue then
		teleport(session.player, venue.stage, venue.floorCenter)
	elseif where == "arrival" and Venues.get(a) then
		local arrival = Venues.get(a).arrival
		teleport(session.player, arrival.Position, arrival.Position + arrival.LookVector * 20)
	elseif TrainingZones.get(where == "zone" and a or where) and where ~= "court" then
		local zone = TrainingZones.get(where == "zone" and a or where)
		local venue = Venues.get(zone.venue)
		teleport(session.player, zone.center, venue and venue.stage or nil)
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
			Venues.unlocked(venue, session.profile) and "OPEN" or ("LOCKED " .. tostring(Venues.requirementCounter(venue, session.profile))),
			Venues.requirementText(venue),
			tostring(venue.powerMult),
			state.inspired, state.total, state.locked and string.format(" LOCKED IN %.0fs", state.lockedFor) or "",
			session.profile.venues.shows[venue.id] or 0,
			tostring(session.profile.venues.seen[venue.id] == true)
		))
	end
	return table.concat(lines, " ;; ")
end

-- Training zones: who gets which bonus, and what the meter is doing.
function commands.zones(session)
	local lines = {}
	local level = session.profile.upgrades.focus
	for _, zone in TrainingZones.list do
		table.insert(lines, string.format(
			"%s: %s | %s | base x%s | yours %s | trained here %s",
			zone.id,
			TrainingZones.unlocked(zone, session.profile) and "OPEN" or "LOCKED",
			TrainingZones.requirementText(zone),
			tostring(zone.energyMult),
			Format.mult(TrainingZones.mult(zone, level)),
			tostring(session.profile.zones.seen[zone.id] == true)
		))
	end
	table.insert(lines, string.format(
		"standing in %s | bonus from %s | meter %.2f | cap %s | now %s",
		tostring(session.zoneAt),
		session.trainingZone and session.trainingZone.id or "-",
		session.focus,
		Format.mult(session.focusCap),
		Format.mult(1 + session.focus * (session.focusCap - 1))
	))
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
	return tostring(Venues.unlocked(venue, session.profile))
end

-- Saves the profile and loads it back through DataService, as rejoining would: proves what
-- survives a save (unlocks in particular). The live session keeps its own profile.
function commands.roundtrip(session)
	local userId = session.player.UserId
	if not DataService.save(userId, session.profile, false) then
		return "save refused"
	end
	local loaded, reason = DataService.load(userId)
	if not loaded then
		return "load failed: " .. tostring(reason)
	end
	local function keys(t)
		local list = {}
		for key, value in t do
			if value == true then
				table.insert(list, key)
			end
		end
		table.sort(list)
		return #list > 0 and table.concat(list, ",") or "-"
	end
	return string.format(
		"venues unlocked [%s] | zones unlocked [%s] | zones trained [%s] | rebirths %d | run %s | total %s | move shows [%s] | cinematics %s | popups %s | store %s",
		keys(loaded.venues.unlocked), keys(loaded.zones.unlocked), keys(loaded.zones.seen), loaded.rebirths,
		Format.number(loaded.runPower), Format.number(loaded.totalPower), commands.moveshows(nil, nil, nil, loaded), tostring(loaded.settings.cinematics), tostring(loaded.settings.popups),
		DataService.usingMock and "in-memory" or "DataStore"
	)
end

-- moveshows [clear [id]]: the show-offs performed with each move (the first of each plays its cinematic
-- with SHOW-OFF CINEMATICS off); `clear` forgets them (all, or one move's), as a profile from before.
function commands.moveshows(session, action, id, profile)
	profile = profile or session.profile
	if action == "clear" then
		if id then
			profile.moveShows[tostring(id)] = nil
		else
			table.clear(profile.moveShows)
		end
	end
	local list = {}
	for key, count in profile.moveShows do
		table.insert(list, key .. "=" .. tostring(count))
	end
	table.sort(list)
	return #list > 0 and table.concat(list, ",") or "-"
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

local LOCKIN_MAX_LEVEL = 30 -- the lab's highest LOCK IN level (well past the last form)

-- lockin <level> [run]: a test session's LOCK IN level and HUSS Power earned this run (`run` as a share
-- of that level's requirement, 0.55 = 55%, or "ready" = exactly enough), for the UI lab's LOCK IN states.
function commands.lockin(session, level, run)
	local profile = session.profile
	-- A sane level only: a huge one makes the requirement infinite (and the profile keeps it).
	commands.rebirths(session, math.clamp(math.floor(tonumber(level) or 0), 0, LOCKIN_MAX_LEVEL))
	local requirement = Formulas.rebirthRequirement(profile.rebirths)
	local share = run == "ready" and 1 or math.clamp(tonumber(run) or 0.55, 0, 1)
	profile.runPower = math.floor(requirement * share)
	profile.totalPower = math.max(profile.totalPower, profile.runPower)
	Profiles.dirty(session, "runPower", "totalPower")
	Profiles.recompute(session)
	return string.format("lock-in level %d | run %s / %s", profile.rebirths, Format.number(profile.runPower), Format.number(requirement))
end

-- titles <index> [share]: a test session's all-time HUSS Power set to where title `index` starts, plus
-- `share` (0..1) of the way to the next one, for the UI lab's title states (TitlesWindow, the HUD's title
-- plate). Going up announces the new title as the game does (Profiles.recompute).
function commands.titles(session, index, share)
	local profile = session.profile
	local i = math.clamp(math.floor(tonumber(index) or 1), 1, #Config.Ranks)
	local rank, nextRank = Config.Ranks[i], Config.Ranks[i + 1]
	local s = math.clamp(tonumber(share) or 0, 0, 0.999)
	profile.totalPower = nextRank and math.floor(rank.need + s * (nextRank.need - rank.need)) or rank.need
	Profiles.dirty(session, "totalPower")
	Profiles.recompute(session)
	return string.format("title %d (%s) | all-time %s", Formulas.rankIndex(profile.totalPower), Config.Ranks[Formulas.rankIndex(profile.totalPower)].name, Format.number(profile.totalPower))
end

-- rewards <gifts> <drills> <daily>: a test session's claims, for the UI lab's reward badges: today's playtime
-- set so `gifts` gifts are ready (none opened yet), `drills` of today's drills done and not claimed (the rest
-- under way), and today's daily reward ready (1) or taken (0). Nothing is granted.
function commands.rewards(session, gifts, drills, daily)
	local profile = session.profile
	local today = math.floor(os.time() / 86400)
	-- After a scenario the drills are rolled and the gifts' day set on RetentionService's next tick (once
	-- a second): wait for it, or that tick would put back what is set here.
	if profile.quests.day ~= today or #(profile.quests.list or {}) == 0 or profile.gifts.day ~= today then
		task.wait(1.3)
	end
	local ready = math.clamp(math.floor(tonumber(gifts) or 0), 0, #Config.PlaytimeGifts)
	profile.gifts.day = today
	profile.gifts.claimed = 0
	if ready > 0 then
		profile.gifts.seconds = Config.PlaytimeGifts[ready].minutes * 60 + 1
	else
		profile.gifts.seconds = 30
	end
	local done = math.floor(tonumber(drills) or 0)
	for index, quest in profile.quests.list or {} do
		quest.claimed = false
		quest.progress = index <= done and quest.goal or math.floor(quest.goal * 0.4)
	end
	profile.daily.lastDay = (tonumber(daily) or 0) >= 1 and today - 1 or today
	Profiles.dirty(session, "gifts", "quests", "daily")
	return string.format("rewards: %d gift(s) ready, %d drill(s) done, daily %s", ready, math.min(done, #(profile.quests.list or {})), profile.daily.lastDay < today and "ready" or "taken")
end

function commands.reset(session)
	local fresh = DataService.newProfile()
	for key, value in fresh do
		session.profile[key] = value
	end
	session.focus = 0
	session.focusCap = 1
	session.trainingZone = nil
	for key in session.profile do
		session.dirty[key] = true
	end
	session.dirty.counters = true
	session.dirty.focus = true
	Profiles.recompute(session)
	Profiles.refreshUnlocks(session, false)
end

-- ---- The UI lab: progression states without playing to them -----------------------------------------
-- scenario <name>: the profile as a player at that point would have it. Everything else (the HUD,
-- the panels, purchases, unlock rules) is the real game reacting to it. See the vault's UI Lab note.
local SCENARIOS = {
	-- First minutes: a few hundred HUSS Power, one upgrade bought.
	starter = { power = 140, total = 260, energy = 0.55, upgrades = { lungs = 1 }, ball = 1, move = 1 },
	-- A first session's end: both early moves, the second ball, a handful of upgrades.
	early = { power = 6400, total = 9800, energy = 0.8, upgrades = { lungs = 8, capacity = 6, auto = 2, presence = 2, showmanship = 1 }, ball = 2, move = 2 },
	-- Hours in: the club and every zone open, a power boost running.
	mid = { power = 2.4e6, total = 1.6e7, energy = 0.45, upgrades = { lungs = 40, capacity = 34, auto = 12, presence = 10, showmanship = 8, focus = 2 }, ball = 4, move = 4, open = true, boostPower = 12 },
	-- Several LOCK INs later, both boosts running.
	late = { power = 3.1e12, total = 9e13, rebirths = 4, energy = 0.7, upgrades = { lungs = 160, capacity = 150, auto = 18, presence = 60, showmanship = 50, focus = 8 }, ball = 9, move = 7, open = true, boostPower = 6, boostEnergy = 9 },
	-- Mid progression with nothing to spend: every price is out of reach.
	broke = { power = 12, total = 1.6e7, energy = 0.1, upgrades = { lungs = 40, capacity = 34, auto = 12, presence = 10, showmanship = 8, focus = 2 }, ball = 4, move = 4, open = true },
	-- Everything bought.
	max = { power = 9.9e21, total = 9.9e21, rebirths = 12, energy = 1, upgrades = { lungs = 250, capacity = 250, auto = 20, presence = 100, showmanship = 100, focus = 25 }, ball = 12, move = 8, open = true },
}

function commands.scenario(session, name)
	if name == "fresh" then
		commands.reset(session)
		return "fresh profile"
	end
	local preset = SCENARIOS[name]
	if not preset then
		local names = { "fresh" }
		for key in SCENARIOS do
			table.insert(names, key)
		end
		table.sort(names)
		return "scenarios: " .. table.concat(names, ", ")
	end
	commands.reset(session)
	local profile = session.profile
	profile.tutorial = Config.Tutorial.DONE
	profile.power = preset.power
	profile.totalPower = preset.total
	profile.runPower = preset.total
	profile.rebirths = preset.rebirths or 0
	for id, level in preset.upgrades or {} do
		local upgrade = Config.getUpgrade(id)
		if upgrade then
			profile.upgrades[id] = math.min(level, upgrade.max)
		end
	end
	profile.ball = math.min(preset.ball or 1, #Config.Balls)
	profile.move = math.min(preset.move or 1, #Config.Moves)
	profile.moveMax = profile.move
	profile.stats.husses = math.floor(preset.total / 3)
	profile.stats.showOffs = math.floor(math.log10(preset.total + 1) * 6)
	profile.stats.bestShow = math.floor(preset.total / 40)
	if preset.open then
		for _, venue in Venues.list do
			profile.venues.unlocked[venue.id] = true
			profile.venues.seen[venue.id] = true
			profile.venues.shows[venue.id] = 3
		end
		for _, zone in TrainingZones.list do
			profile.zones.unlocked[zone.id] = true
			profile.zones.seen[zone.id] = true
		end
	end
	for key in profile do
		session.dirty[key] = true
	end
	session.stats = nil -- no "RANK UP!" for arriving at a preset
	Profiles.recompute(session)
	profile.energy = session.stats.capacity * (preset.energy or 0)
	if preset.boostPower then
		Profiles.addBoost(session, "power", preset.boostPower)
	end
	if preset.boostEnergy then
		Profiles.addBoost(session, "energy", preset.boostEnergy)
	end
	Profiles.dirty(session, "energy")
	local character = session.player.Character
	if character then
		require(script.Parent.Cosmetics).refresh(character, profile.rebirths)
	end
	return string.format("scenario %s | power %s | total %s | rank %d | ball %d | move %d | rebirths %d", name, Format.number(profile.power), Format.number(profile.totalPower), Formulas.rankIndex(profile.totalPower), profile.ball, profile.move, profile.rebirths)
end

-- notify <kind> [arg]: what the server announces, with sample contents, to see how it is shown.
-- kinds: toast rank ball move venue zone discovered lockin hype reward cheer townlock burst
function commands.notify(session, kind, arg)
	local player = session.player
	local profile = session.profile
	local rank = math.max(2, Formulas.rankIndex(profile.totalPower))
	local senders = {
		toast = function()
			Profiles.notify(player, "toast", { text = tostring(arg or "Daily drill done!  +500 HUSS Power"), tone = "good" })
		end,
		rank = function()
			local index = math.clamp(tonumber(arg) or rank, 1, #Config.Ranks)
			Profiles.notify(player, "rank", { index = index, name = Config.Ranks[index].name })
		end,
		ball = function()
			local id = math.clamp(tonumber(arg) or math.min(profile.ball + 1, #Config.Balls), 1, #Config.Balls)
			Profiles.notify(player, "unlock", { kind = "ball", id = id, name = Config.Balls[id].name })
		end,
		move = function()
			local id = math.clamp(tonumber(arg) or math.min(profile.moveMax + 1, #Config.Moves), 1, #Config.Moves)
			Profiles.notify(player, "unlock", { kind = "move", id = id, name = Config.Moves[id].name })
		end,
		venue = function()
			local venue = Venues.get(arg) or Venues.list[#Venues.list]
			local zones = {}
			for _, zone in TrainingZones.list do
				if zone.venue == venue.id then
					table.insert(zones, zone.id)
				end
			end
			Profiles.notify(player, "venueUnlocked", { venue = venue.id, zones = zones })
		end,
		zone = function()
			local zone = TrainingZones.get(arg) or TrainingZones.list[#TrainingZones.list]
			Profiles.notify(player, "zoneUnlocked", { zone = zone.id })
		end,
		discovered = function()
			local venue = Venues.get(arg) or Venues.list[#Venues.list]
			Profiles.notify(player, "venueDiscovered", { venue = venue.id, reward = 1500, unlocked = arg ~= "locked" })
		end,
		lockin = function()
			Profiles.notify(player, "rebirth", { uid = player.UserId, name = player.DisplayName, level = profile.rebirths + 1, form = Formulas.transformation(profile.rebirths + 1).name })
		end,
		hype = function()
			Profiles.notify(player, "serverHype", { by = "HoopFan_2009", mult = 2, minutes = 10 })
		end,
		reward = function()
			Profiles.notify(player, "reward", { title = "DAILY BONUS!", text = "Day 3 streak  ·  +2,500 HUSS Power" })
		end,
		cheer = function()
			Profiles.notify(player, "cheer", { to = player.UserId, fromName = "HoopFan_2009", bonus = 420 })
		end,
		townlock = function()
			Profiles.notify(player, "venueLocked", { venue = (Venues.get(arg) or Venues.list[1]).id, by = player.DisplayName, mult = Config.TOWN_BONUS, seconds = 20 })
		end,
	}
	if kind == "burst" then
		-- Several at once, as after a big show-off: they have to queue, not pile up.
		for _, name in { "rank", "ball", "reward", "toast" } do
			senders[name]()
		end
		return "burst: rank, ball, reward, toast"
	end
	local send = senders[kind]
	if not send then
		local names = {}
		for key in senders do
			table.insert(names, key)
		end
		table.sort(names)
		return "kinds: burst, " .. table.concat(names, ", ")
	end
	send()
	return "sent " .. kind
end

function commands.tutorial(session, step)
	session.profile.tutorial = math.clamp(math.floor(tonumber(step) or 1), 1, Config.Tutorial.DONE)
	Profiles.dirty(session, "tutorial")
end

function commands.dump(session)
	local p, s = session.profile, session.stats
	local text = string.format(
		"energy %s/%s | power %s | total %s | eph %s | conv %.2f | npc +%.1f%% | wow x%.1f | powerMult x%.2f | focus %.2f (max x%.2f) | ball %d | move %d | tut %d | zone %s | inZone %s",
		Format.number(p.energy), Format.number(s.capacity), Format.number(p.power), Format.number(p.totalPower),
		Format.number(s.energyPerHuss), s.conversion, s.npcBonus * 100, s.wowMult, s.powerMult, session.focus, session.focusCap, p.ball, p.move, p.tutorial,
		tostring(session.zoneAt) .. (session.trainingZone and "" or (session.zoneAt and " (locked)" or "")), tostring(session.inShowZone)
	) .. string.format(" | stage %s | run %s", tostring(session.venueAt), Format.number(p.runPower))
		.. string.format(" | show min %s (%d%% of the bar)", Format.number(s.showMin), Formulas.showMinPercent(s))
		.. string.format(" | lock-in level %d | run best %s | reward basis %s | cheer refills %d", p.rebirths, Format.number(p.stats.runBest or 0),
			Format.number(Formulas.rewardBasis(p.stats, s, { Venues.best(p) })), session.cheerRefills or 0)
	print("[DEV] " .. text)
	return text
end

-- showmin [old|new]: SHOW OFF's minimum and a cheer's refill taken on the whole tank (old: the rule
-- before 2026-11-30, DevFlags.showMinLegacy) or on the driven tank (new, the default), for this
-- session; with no argument, only what they are now. Exact numbers, for checking the rule.
function commands.showmin(session, which)
	if which == "old" or which == "legacy" then
		DevFlags.showMinLegacy = true
	elseif which == "new" then
		DevFlags.showMinLegacy = false
	end
	Profiles.recomputeAll()
	local p, s = session.profile, session.stats
	local text = string.format(
		"%s | lungs %d capacity %d | energy %.6g | tank %.6g | driven tank %.6g | show-off needs %.6g (%d%% of the bar, %.6g plain HUSSes) | a cheer refills %.6g",
		DevFlags.showMinLegacy and "OLD rule (whole tank)" or "new rule (driven tank)",
		p.upgrades.lungs, p.upgrades.capacity, p.energy, s.capacity, s.drivenCapacity, s.showMin, Formulas.showMinPercent(s),
		s.showMin / s.energyPerHuss, s.drivenCapacity * Config.CHEER_ENERGY_FRACTION
	)
	print("[DEV] showmin -> " .. text)
	return text
end

function commands.profile(session)
	return session.profile
end

-- crowdbase <venue id> [value]: the venue's thresholdBase (the wow its easiest guest needs) for this server
-- session only, to compare crowds (decision 14 of 2026-12-01); with no value, only what it is now. The
-- clients keep Config's value for their own previews.
function commands.crowdbase(session, venueId, value)
	local venue = Venues.get(venueId or "party")
	if not venue then
		return "no such venue"
	end
	if tonumber(value) then
		venue.thresholdBase = tonumber(value)
	end
	local s = session.stats
	local preview = Formulas.previewShow(s, s.capacity, venue)
	return string.format("%s thresholdBase %s growth %s | a full tank now (%s) turns %d of %d and pays %s", venue.id, tostring(venue.thresholdBase),
		tostring(venue.thresholdGrowth), Format.number(s.capacity), preview.inspired, venue.npcCount, Format.number(preview.payout))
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
-- takes so pacing can be judged without playing for an hour. Mirrors tools/balance_sim.py.
--
-- The player taps 4.5x/s, walks between a venue's training zone and its stage, performs for the
-- length of their move, and plays whichever venue they are on the list of pays best per second.
-- Every refill starts with an empty lock-in meter that climbs to the zone's multiplier.
local SIM_WALK = { party = 14, overtime = 10 } -- seconds from the training zone to the stage and back

local function refillSeconds(need: number, mult: number, taps: number): number
	if mult <= 1 or taps <= 0 then
		return need
	end
	local ramp = 1 / (Config.FOCUS_GAIN_PER_HUSS * taps) -- seconds of tapping to fill the meter
	local banked = ramp * (1 + (mult - 1) / 2) -- what the ramp itself is worth, in x1 seconds
	if need <= banked then
		local a = (mult - 1) / (2 * ramp)
		return (-1 + math.sqrt(1 + 4 * a * need)) / (2 * a)
	end
	return ramp + (need - banked) / mult
end

local function economySim(rebirths: number?)
	rebirths = math.max(0, math.floor(tonumber(rebirths) or 0))
	local profile = DataService.newProfile()
	profile.rebirths = rebirths
	if rebirths > 0 then
		profile.totalPower = Formulas.rebirthRequirement(rebirths - 1) -- at least what the last run needed
	end
	local tapsPerSecond = 4.5 -- average manual rate, before the triple bonus
	local tripleAvg = 1 + (Config.TRIPLE_MULT - 1) / Config.TRIPLE_EVERY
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
	-- The same rule Profiles.refreshUnlocks applies: met once, kept for good.
	local function refreshUnlocks(announce: boolean)
		for _, venue in Venues.list do
			if not Venues.unlocked(venue, profile) and Venues.requirementMet(venue, profile) then
				profile.venues.unlocked[venue.id] = true
				if announce then
					log(string.format("UNLOCKED %s for good (x%s) after %d show-offs", venue.name, tostring(venue.powerMult), shows))
				end
			end
		end
		for _, zone in TrainingZones.list do
			if not TrainingZones.unlocked(zone, profile) and TrainingZones.requirementMet(zone, profile) then
				profile.zones.unlocked[zone.id] = true
				if announce then
					log(string.format("TRAINING ZONE %s (x%s)", zone.name, tostring(zone.energyMult)))
				end
			end
		end
	end
	local function trainingMult(venue): number
		local best = 1
		for _, zone in TrainingZones.forVenue(venue.id) do
			if TrainingZones.unlocked(zone, profile) then
				best = math.max(best, TrainingZones.mult(zone, profile.upgrades.focus))
			end
		end
		return best
	end
	local function fillTime(stats, venue): number
		local need = stats.capacity / (stats.energyPerHuss * (tapsPerSecond * tripleAvg + stats.autoRate))
		return refillSeconds(need, trainingMult(venue), tapsPerSecond)
	end
	local function overhead(venue): number
		return (SIM_WALK[venue.id] or 12) + Config.Moves[profile.move].duration
	end
	local function bestLoop(stats)
		local best, bestRate
		for _, venue in Venues.list do
			if Venues.unlocked(venue, profile) then
				local rate = Formulas.previewShow(stats, stats.capacity, venue).payout / (fillTime(stats, venue) + overhead(venue))
				if not bestRate or rate > bestRate then
					best, bestRate = venue, rate
				end
			end
		end
		return best
	end
	refreshUnlocks(false)
	local rebirthRequirement = Formulas.rebirthRequirement(rebirths)
	local current
	while clock < 8 * 3600 do
		local stats = derive()
		local venue = bestLoop(stats)
		if venue ~= current then
			if current or venue.order > 1 then
				log(string.format("VENUE -> %s (x%s, training x%.2f) after %d show-offs", venue.name, tostring(venue.powerMult), trainingMult(venue), shows))
			end
			current = venue
		end
		local wait = fillTime(stats, venue)
		clock += wait + overhead(venue)
		shows += 1
		local preview = Formulas.previewShow(stats, stats.capacity, venue)
		profile.power += preview.payout
		profile.totalPower += preview.payout
		profile.runPower += preview.payout
		if shows == 1 then
			log(string.format("first show-off: +%s power at %s, inspired %d/%d, fill %.0fs", Format.number(preview.payout), venue.id, preview.inspired, venue.npcCount, wait))
		end
		refreshUnlocks(true)
		-- Same policy as tools/balance_sim.py: grab the next ball/move when affordable, save up
		-- when one is within six shows, otherwise buy the cheapest upgrade.
		while true do
			local bought, saving = false, false
			local nextBall = Config.Balls[profile.ball + 1]
			local nextMove = Config.Moves[profile.moveMax + 1]
			if nextBall and Formulas.tierLocked(nextBall, profile.rebirths) then
				nextBall = nil -- behind a LOCK IN level (ShopService's rule)
			end
			if nextMove and Formulas.tierLocked(nextMove, profile.rebirths) then
				nextMove = nil
			end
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
			local v = bestLoop(s)
			local p = Formulas.previewShow(s, s.capacity, v)
			log(string.format(
				"show #%d @%s | cap %s | eph %s | per show %s | inspired %d/%d | fill %.0fs | train x%.2f | run %s | rank %s",
				shows, v.id, Format.number(s.capacity), Format.number(s.energyPerHuss), Format.number(p.payout), p.inspired, v.npcCount,
				fillTime(s, v), trainingMult(v), Format.number(profile.runPower), Config.Ranks[Formulas.rankIndex(profile.totalPower)].name
			))
			nextReport = clock < 600 and clock + 60 or (clock < 3600 and clock + 300 or clock + 900)
		end
		if profile.runPower >= rebirthRequirement then
			log(string.format("LOCK IN #%d available after %d show-offs", rebirths + 1, shows))
			break
		end
	end
	for _, line in milestones do
		print(line)
	end
	print("[SIM] done")
	return milestones
end

-- sim [rebirths]: the run after that many LOCK INs (0 = a brand new player).
function commands.sim(_, rebirths)
	return table.concat(economySim(rebirths), " ;; ")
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
-- The daemon's port is 38917, or the Workspace attribute DevLinkPort when a build sets one: a second build
-- open in its own Studio window beside the main one then talks to a daemon of its own (DEVLINK_PORT), and
-- two playtests never take each other's commands.
local LINK = "http://127.0.0.1:" .. tostring(workspace:GetAttribute("DevLinkPort") or 38917)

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
