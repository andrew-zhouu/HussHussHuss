-- Progression requirements, shared by everything a player can earn their way into: venues
-- (performing there) and training zones (their HUSS Energy bonus).
--
-- A requirement is a table with any of:
--   totalPower  all-time HUSS Power
--   runPower    HUSS Power earned in one run (since the last LOCK IN)
--   rank        index into Config.Ranks
--   rebirths    LOCK IN level
--   venue       id of a venue you must be on the list of
-- nil means "open to everyone".
--
-- A requirement only ever has to be met once. The server records what it opened in the profile
-- (profile.venues.unlocked, profile.zones.unlocked) and that survives LOCK INs, so nothing here is
-- asked again. Ask Venues.unlocked / TrainingZones.unlocked whether a player has something; ask
-- this module how far they are from earning it.
--
-- `profile` is anything with runPower / totalPower / rebirths / venues: the saved profile on the
-- server, State.data on the client.

local Config = require(script.Parent.Config)
local Format = require(script.Parent.Format)

local Requirements = {}

local function rankOf(totalPower: number): number
	local index = 1
	for i, rank in Config.Ranks do
		if totalPower >= rank.need then
			index = i
		end
	end
	return index
end

local function onVenueList(profile, venueId: string): boolean
	local venue = Config.getVenue(venueId)
	if venue and not venue.requirement then
		return true
	end
	local venues = profile.venues
	return venues ~= nil and venues.unlocked ~= nil and venues.unlocked[venueId] == true
end
Requirements.onVenueList = onVenueList

-- Returns a list of { have, need, text, numeric } for each part of the requirement.
function Requirements.parts(requirement, profile)
	local parts = {}
	if not requirement then
		return parts
	end
	if requirement.totalPower then
		table.insert(parts, {
			have = profile.totalPower or 0,
			need = requirement.totalPower,
			text = string.format("Earn %s HUSS Power", Format.number(requirement.totalPower)),
			numeric = true,
		})
	end
	if requirement.runPower then
		table.insert(parts, {
			have = profile.runPower or 0,
			need = requirement.runPower,
			text = string.format("Earn %s HUSS Power in one run", Format.number(requirement.runPower)),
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
	if requirement.venue then
		local venue = Config.getVenue(requirement.venue)
		table.insert(parts, {
			have = onVenueList(profile, requirement.venue) and 1 or 0,
			need = 1,
			text = string.format("Get on the %s guest list", venue and venue.name or tostring(requirement.venue)),
		})
	end
	return parts
end

function Requirements.met(requirement, profile): boolean
	for _, part in Requirements.parts(requirement, profile) do
		if part.have < part.need then
			return false
		end
	end
	return true
end

-- 0..1 towards meeting it (the least complete part).
function Requirements.progress(requirement, profile): number
	local progress = 1
	for _, part in Requirements.parts(requirement, profile) do
		progress = math.min(progress, math.clamp(part.have / math.max(part.need, 1e-9), 0, 1))
	end
	return progress
end

local EMPTY = { runPower = 0, totalPower = 0, rebirths = 0 }

-- "Earn 15K HUSS Power" / "Reach rank Dialed + LOCK IN level 1" / "Open to everyone"
function Requirements.text(requirement): string
	local texts = {}
	for _, part in Requirements.parts(requirement, EMPTY) do
		table.insert(texts, part.text)
	end
	if #texts == 0 then
		return "Open to everyone"
	end
	return table.concat(texts, " + ")
end

-- "8.2K / 15K" for the first unmet numeric part, or nil.
function Requirements.counter(requirement, profile): string?
	for _, part in Requirements.parts(requirement, profile) do
		if part.have < part.need then
			if part.numeric then
				return Format.number(part.have) .. " / " .. Format.number(part.need)
			end
			return nil
		end
	end
	return nil
end

return Requirements
