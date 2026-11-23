-- Global leaderboards (OrderedDataStores) shown on two boards beside the path to the party.
-- Scores are written when a player's profile autosaves and read back every couple of minutes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local DataService = require(script.Parent.DataService)
local Profiles = require(script.Parent.Profiles)

local Leaderboards = {}

local REFRESH_SECONDS = 120
local ROWS = 10

local BOARDS = {
	{ partName = "BoardPower", store = Config.LEADERBOARD_POWER, value = function(profile)
		return profile.totalPower
	end, suffix = " ⚡" },
	{ partName = "BoardInspired", store = Config.LEADERBOARD_INSPIRED, value = function(profile)
		return profile.stats.inspired
	end, suffix = " inspired" },
}

local nameCache = {}

local function nameOf(userId: number): string
	if nameCache[userId] then
		return nameCache[userId]
	end
	local player = Players:GetPlayerByUserId(userId)
	local name = player and player.DisplayName
	if not name then
		local ok, result = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		name = ok and result or ("Player " .. userId)
	end
	nameCache[userId] = name
	return name
end

local function writeScores(session)
	for _, board in BOARDS do
		local score = board.value(session.profile)
		if score > 0 then
			DataService.setScore(board.store, session.player.UserId, score)
		end
	end
end

local function render(board, entries)
	local world = workspace:FindFirstChild("World")
	local part = world and world:FindFirstChild(board.partName, true)
	local gui = part and part:FindFirstChild("Board")
	local list = gui and gui:FindFirstChild("Rows")
	if not list then
		return
	end
	for index = 1, ROWS do
		local row = list:FindFirstChild("Row" .. index)
		if row then
			local entry = entries[index]
			row.NameLabel.Text = entry and string.format("%d.  %s", index, nameOf(entry.userId)) or string.format("%d.  ---", index)
			row.ScoreLabel.Text = entry and (Format.number(entry.score) .. board.suffix) or ""
		end
	end
end

local function refresh()
	for _, board in BOARDS do
		local entries = DataService.getTop(board.store, ROWS)
		if entries then
			render(board, entries)
		end
	end
end

function Leaderboards.init()
	table.insert(Profiles.saveHooks, writeScores)
	Profiles.onLeaving(function(session)
		task.spawn(writeScores, session)
	end)
	task.spawn(function()
		task.wait(6)
		while true do
			-- In Studio (in-memory store) include the current players so the boards are not empty.
			if DataService.usingMock then
				for _, session in Profiles.sessions do
					writeScores(session)
				end
			end
			local ok, err = pcall(refresh)
			if not ok then
				warn("[Leaderboards] refresh failed: " .. tostring(err))
			end
			task.wait(DataService.usingMock and 20 or REFRESH_SECONDS)
		end
	end)
end

return Leaderboards
