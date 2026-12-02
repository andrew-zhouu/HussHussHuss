-- Profile persistence with session locking.
--
-- Stored value per player: { data = <profile>, lock = { job = JobId, t = os.time() } }
-- A server takes the lock when it loads a profile, refreshes it on every autosave and releases
-- it on the final save. A second server will not load (or overwrite) a profile whose lock is
-- still fresh, which prevents duplication and rollbacks when a player hops servers quickly.
--
-- In Studio, when DataStores are unavailable (unpublished place / API access off), an in-memory
-- stand-in with the same interface is used so the whole load/save path still runs in tests.
-- Live servers never fall back to it: a failed load there means the player is asked to rejoin.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local DataService = {}

DataService.usingMock = false

local store
local orderedStores = {}

-- Template ----------------------------------------------------------------------------------------
local function newProfile()
	return {
		version = Config.DATA_VERSION,
		power = 0, -- spendable HUSS Power
		totalPower = 0, -- all-time, drives rank
		runPower = 0, -- earned since the last LOCK IN (rebirth)
		energy = 0,
		upgrades = { lungs = 0, capacity = 0, auto = 0, presence = 0, showmanship = 0, focus = 0 },
		ball = 1, -- highest ball owned (always equipped)
		move = 1, -- equipped move
		moveMax = 1, -- highest move owned
		rebirths = 0,
		stats = {
			husses = 0,
			triples = 0,
			showOffs = 0,
			fullSends = 0,
			inspired = 0,
			bestShow = 0,
			runBest = 0, -- the best show-off since the last LOCK IN: what rewards are sized by (Formulas.rewardBasis)
			townLockIns = 0,
			upgradesBought = 0,
			cheers = 0,
			playSeconds = 0,
		},
		tutorial = Config.Tutorial.HUSS,
		daily = { lastDay = 0, streak = 0 },
		quests = { day = 0, list = {} },
		gifts = { day = 0, claimed = 0, seconds = 0 },
		boosts = { energy = 0, power = 0 },
		-- Venues: `unlocked` = on its list (earned once, kept through LOCK INs), `seen` = set foot
		-- in (fast travel can build on it), `shows` = show-offs performed there.
		venues = { seen = { party = true }, shows = { party = 0 }, unlocked = {} },
		-- Training zones: `unlocked` = earned its bonus (kept through LOCK INs), `seen` = trained
		-- there at least once.
		zones = { unlocked = {}, seen = {} },
		codes = {},
		receipts = {},
		-- Sound and comfort (SETTINGS): the on/off switches from before, three volumes (0..1, in
		-- tenths), Reduce Effects (fewer particles, no screen flashes or shakes) and SHOW-OFF
		-- CINEMATICS (off: the camera stays the player's while they perform, except a move's first time).
		settings = { music = true, sfx = true, musicVolume = 1, effectsVolume = 1, crowdVolume = 1, reduceEffects = false, cinematics = true, popups = true },
		-- Show-offs performed with each move, by move id as a string ("1".."8"): the first of each still
		-- plays its cinematic with SHOW-OFF CINEMATICS off (PartyService: result.firstOfMove). Kept
		-- through LOCK INs. Profiles from before it start empty: each move plays its cinematic once more.
		moveShows = {},
		firstJoin = os.time(),
		lastSeen = os.time(),
	}
end

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value do
		copy[k] = deepCopy(v)
	end
	return copy
end

-- Fill in any fields added since the profile was last saved.
local function reconcile(target, template)
	for k, v in template do
		if target[k] == nil then
			target[k] = deepCopy(v)
		elseif type(v) == "table" and type(target[k]) == "table" then
			-- Only recurse into dictionaries; arrays (quest lists, receipts) are left as saved.
			if #v == 0 and next(v) ~= nil then
				reconcile(target[k], v)
			end
		end
	end
	return target
end

local function sanitize(profile)
	local function num(v, default)
		if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then
			return default
		end
		return v
	end
	profile.power = math.max(0, num(profile.power, 0))
	profile.totalPower = math.max(0, num(profile.totalPower, 0))
	profile.runPower = math.max(0, num(profile.runPower, 0))
	profile.energy = math.max(0, num(profile.energy, 0))
	profile.rebirths = math.max(0, math.floor(num(profile.rebirths, 0)))
	profile.ball = math.clamp(math.floor(num(profile.ball, 1)), 1, #Config.Balls)
	profile.moveMax = math.clamp(math.floor(num(profile.moveMax, 1)), 1, #Config.Moves)
	profile.move = math.clamp(math.floor(num(profile.move, 1)), 1, profile.moveMax)
	for _, u in Config.Upgrades do
		profile.upgrades[u.id] = math.clamp(math.floor(num(profile.upgrades[u.id], 0)), 0, u.max)
	end
	if type(profile.venues) ~= "table" then
		profile.venues = {}
	end
	if type(profile.venues.seen) ~= "table" then
		profile.venues.seen = { party = true }
	end
	if type(profile.venues.shows) ~= "table" then
		profile.venues.shows = {}
	end
	if type(profile.venues.unlocked) ~= "table" then
		profile.venues.unlocked = {}
	end
	if type(profile.zones) ~= "table" then
		profile.zones = {}
	end
	if type(profile.zones.unlocked) ~= "table" then
		profile.zones.unlocked = {}
	end
	if type(profile.zones.seen) ~= "table" then
		profile.zones.seen = {}
	end
	if type(profile.moveShows) ~= "table" then
		profile.moveShows = {}
	end
	return profile
end

DataService.newProfile = newProfile

-- In-memory stand-in ------------------------------------------------------------------------------
local function makeMockStore()
	local data = {}
	local mock = {}
	function mock:GetAsync(key)
		return deepCopy(data[key])
	end
	function mock:SetAsync(key, value)
		data[key] = deepCopy(value)
	end
	function mock:UpdateAsync(key, transform)
		local result = transform(deepCopy(data[key]))
		if result ~= nil then
			data[key] = deepCopy(result)
		end
		return deepCopy(data[key])
	end
	function mock:RemoveAsync(key)
		data[key] = nil
	end
	function mock:GetSortedAsync(ascending, pageSize)
		local entries = {}
		for key, value in data do
			table.insert(entries, { key = key, value = value })
		end
		table.sort(entries, function(a, b)
			if ascending then
				return a.value < b.value
			end
			return a.value > b.value
		end)
		local page = {}
		for i = 1, math.min(pageSize, #entries) do
			page[i] = entries[i]
		end
		return {
			GetCurrentPage = function()
				return page
			end,
		}
	end
	return mock
end

function DataService.init()
	local ok, result = pcall(function()
		local s = DataStoreService:GetDataStore(Config.DATASTORE_NAME)
		s:GetAsync("__probe")
		return s
	end)
	if ok then
		store = result
	elseif RunService:IsStudio() then
		warn("[Data] DataStores unavailable in this Studio session (" .. tostring(result) .. "). Using an in-memory stand-in; progress will not persist.")
		store = makeMockStore()
		DataService.usingMock = true
	else
		-- Live server and the probe failed: keep the real store and let per-player loads retry.
		warn("[Data] DataStore probe failed: " .. tostring(result))
		store = DataStoreService:GetDataStore(Config.DATASTORE_NAME)
	end
end

local function keyFor(userId: number): string
	return "u_" .. tostring(userId)
end

-- Returns profile, nil on success or nil, reason on failure.
function DataService.load(userId: number)
	local key = keyFor(userId)
	local lastError = "unknown"
	for attempt = 1, 5 do
		local loaded, lockedElsewhere = nil, false
		local ok, err = pcall(function()
			store:UpdateAsync(key, function(old)
				old = old or {}
				local lock = old.lock
				local now = os.time()
				if lock and lock.job ~= game.JobId and (now - (lock.t or 0)) < Config.SESSION_LOCK_SECONDS then
					lockedElsewhere = true
					return nil
				end
				lockedElsewhere = false
				old.lock = { job = game.JobId, t = now }
				loaded = old
				return old
			end)
		end)
		if ok and loaded and not lockedElsewhere then
			local profile = loaded.data
			if type(profile) ~= "table" then
				profile = newProfile()
			end
			reconcile(profile, newProfile())
			sanitize(profile)
			profile.version = Config.DATA_VERSION
			return profile, nil
		end
		if not ok then
			lastError = tostring(err)
		elseif lockedElsewhere then
			lastError = "session active on another server"
		end
		task.wait(1.5 * attempt)
	end
	return nil, lastError
end

-- Saves the profile. `release` drops the session lock (final save when the player leaves).
function DataService.save(userId: number, profile, release: boolean?): boolean
	local key = keyFor(userId)
	profile.lastSeen = os.time()
	local snapshot = deepCopy(profile)
	for attempt = 1, 3 do
		local refused = false
		local ok, err = pcall(function()
			store:UpdateAsync(key, function(old)
				old = old or {}
				local lock = old.lock
				if lock and lock.job ~= game.JobId and (os.time() - (lock.t or 0)) < Config.SESSION_LOCK_SECONDS then
					refused = true -- another server owns this profile now; never overwrite it
					return nil
				end
				old.data = snapshot
				if release then
					old.lock = nil
				else
					old.lock = { job = game.JobId, t = os.time() }
				end
				return old
			end)
		end)
		if ok then
			return not refused
		end
		warn(string.format("[Data] save failed for %d (attempt %d): %s", userId, attempt, tostring(err)))
		task.wait(1.2 * attempt)
	end
	return false
end

-- Leaderboards (OrderedDataStore) -----------------------------------------------------------------
local function getOrdered(name: string)
	if orderedStores[name] then
		return orderedStores[name]
	end
	local ordered
	if DataService.usingMock then
		ordered = makeMockStore()
	else
		ordered = DataStoreService:GetOrderedDataStore(name)
	end
	orderedStores[name] = ordered
	return ordered
end

function DataService.setScore(boardName: string, userId: number, score: number)
	local ok, err = pcall(function()
		-- OrderedDataStores only hold integers; scores are stored on a log scale so huge
		-- numbers keep their ordering without overflowing.
		local stored = math.floor(math.log10(math.max(1, score)) * 1e6)
		getOrdered(boardName):SetAsync(keyFor(userId), stored)
	end)
	if not ok then
		warn("[Data] leaderboard write failed: " .. tostring(err))
	end
end

-- Returns { { userId = number, score = number }, ... } (best first) or nil on failure.
function DataService.getTop(boardName: string, count: number)
	local ok, result = pcall(function()
		local pages = getOrdered(boardName):GetSortedAsync(false, count)
		local out = {}
		for _, entry in pages:GetCurrentPage() do
			local userId = tonumber(string.match(entry.key, "u_(%d+)"))
			if userId then
				table.insert(out, { userId = userId, score = 10 ^ (entry.value / 1e6) })
			end
		end
		return out
	end)
	if ok then
		return result
	end
	warn("[Data] leaderboard read failed: " .. tostring(result))
	return nil
end

return DataService
