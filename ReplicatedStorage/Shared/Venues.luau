-- Venue records: Config.Venues (balance) merged with WorldSpec.Venues (geometry), plus the rules
-- for who may perform where. Shared by the server (authoritative) and the client (previews, UI).
--
-- Anything that needs "which venue is this?" goes through here, so adding a venue is a new entry
-- in Config.Venues, a geometry record in WorldSpec.Venues and a builder for its map.

local Config = require(script.Parent.Config)
local Format = require(script.Parent.Format)
local WorldSpec = require(script.Parent.WorldSpec)

local Venues = {}

Venues.list = {} -- ordered by prestige
Venues.byId = {}

for order, config in Config.Venues do
	local spec = WorldSpec.Venues[config.id]
	assert(spec, "Config.Venues entry without WorldSpec geometry: " .. tostring(config.id))
	local venue = {}
	for key, value in spec do
		venue[key] = value
	end
	for key, value in config do
		venue[key] = value
	end
	venue.order = order
	venue.npcCount = WorldSpec.getNpcCount(config.id)
	Venues.list[order] = venue
	Venues.byId[config.id] = venue
end

function Venues.get(id: string?)
	return id and Venues.byId[id] or nil
end

-- The venue whose stage this position is standing on.
function Venues.at(position: Vector3, slack: number?)
	local id = WorldSpec.venueAt(position, slack)
	return id and Venues.byId[id] or nil
end

-- The venue whose grounds this position is on.
function Venues.around(position: Vector3)
	local id = WorldSpec.venueAround(position)
	return id and Venues.byId[id] or nil
end

-- Requirements --------------------------------------------------------------------------------------
-- `profile` is anything with runPower / totalPower / rebirths (the saved profile on the server,
-- State.data on the client).
local function rankOf(totalPower: number): number
	local index = 1
	for i, rank in Config.Ranks do
		if totalPower >= rank.need then
			index = i
		end
	end
	return index
end

-- Returns a list of { label, have, need, text } for each part of the requirement.
function Venues.requirementParts(venue, profile)
	local parts = {}
	local requirement = venue.requirement
	if not requirement then
		return parts
	end
	if requirement.runPower then
		table.insert(parts, {
			have = profile.runPower or 0,
			need = requirement.runPower,
			text = string.format("Earn %s HUSS Power", Format.number(requirement.runPower)),
			numeric = true,
		})
	end
	if requirement.totalPower then
		table.insert(parts, {
			have = profile.totalPower or 0,
			need = requirement.totalPower,
			text = string.format("Earn %s HUSS Power in total", Format.number(requirement.totalPower)),
			numeric = true,
		})
	end
	if requirement.rank then
		local rank = Config.Ranks[requirement.rank]
		table.insert(parts, {
			have = rankOf(profile.totalPower or 0),
			need = requirement.rank,
			text = "Reach rank " .. (rank and rank.name or tostring(requirement.rank)),
		})
	end
	if requirement.rebirths then
		table.insert(parts, {
			have = profile.rebirths or 0,
			need = requirement.rebirths,
			text = "LOCK IN level " .. tostring(requirement.rebirths),
		})
	end
	return parts
end

function Venues.requirementMet(venue, profile): boolean
	for _, part in Venues.requirementParts(venue, profile) do
		if part.have < part.need then
			return false
		end
	end
	return true
end

-- 0..1 towards being allowed to perform (the least complete part).
function Venues.requirementProgress(venue, profile): number
	local progress = 1
	for _, part in Venues.requirementParts(venue, profile) do
		progress = math.min(progress, math.clamp(part.have / math.max(part.need, 1e-9), 0, 1))
	end
	return progress
end

-- "Earn 15K HUSS Power" / "Reach rank Dialed + LOCK IN level 1" / "Open to everyone"
function Venues.requirementText(venue): string
	local texts = {}
	for _, part in Venues.requirementParts(venue, { runPower = 0, totalPower = 0, rebirths = 0 }) do
		table.insert(texts, part.text)
	end
	if #texts == 0 then
		return "Open to everyone"
	end
	return table.concat(texts, " + ")
end

-- "8.2K / 15K" for the first unmet numeric part, or nil.
function Venues.requirementCounter(venue, profile): string?
	for _, part in Venues.requirementParts(venue, profile) do
		if part.have < part.need then
			if part.numeric then
				return Format.number(part.have) .. " / " .. Format.number(part.need)
			end
			return nil
		end
	end
	return nil
end

-- The most prestigious venue this player may perform at right now.
function Venues.best(profile)
	local best = Venues.list[1]
	for _, venue in Venues.list do
		if Venues.requirementMet(venue, profile) then
			best = venue
		end
	end
	return best
end

-- The next venue up the ladder that is still closed to this player, or nil.
function Venues.nextLocked(profile)
	for _, venue in Venues.list do
		if not Venues.requirementMet(venue, profile) then
			return venue
		end
	end
	return nil
end

return Venues
