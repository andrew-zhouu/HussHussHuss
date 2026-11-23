-- Venue records: Config.Venues (balance) merged with WorldSpec.Venues (geometry), plus the rules
-- for who may perform where. Shared by the server (authoritative) and the client (previews, UI).
--
-- Anything that needs "which venue is this?" goes through here, so adding a venue is a new entry
-- in Config.Venues, a geometry record in WorldSpec.Venues and a builder for its map.
--
-- Getting on a venue's list is permanent: the server records it in profile.venues.unlocked the
-- moment the requirement is met and never takes it back, LOCK INs included. So ask
-- Venues.unlocked for "may they perform here?" and the requirement helpers only for "how far
-- are they from getting in?".

local Config = require(script.Parent.Config)
local Requirements = require(script.Parent.Requirements)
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

-- May this player perform here? True for open venues and for every list they ever got on.
function Venues.unlocked(venue, profile): boolean
	return Requirements.onVenueList(profile, venue.id)
end

-- Requirements (see the Requirements module) ---------------------------------------------------------
-- `profile` is anything with runPower / totalPower / rebirths / venues (the saved profile on the
-- server, State.data on the client).
function Venues.requirementParts(venue, profile)
	return Requirements.parts(venue.requirement, profile)
end

-- Is the requirement met right now? (The server uses this to grant the unlock; everything else
-- should ask Venues.unlocked.)
function Venues.requirementMet(venue, profile): boolean
	return Requirements.met(venue.requirement, profile)
end

-- 0..1 towards being allowed to perform (the least complete part).
function Venues.requirementProgress(venue, profile): number
	return Requirements.progress(venue.requirement, profile)
end

-- "Earn 15K HUSS Power" / "Reach rank Dialed + LOCK IN level 1" / "Open to everyone"
function Venues.requirementText(venue): string
	return Requirements.text(venue.requirement)
end

-- "8.2K / 15K" for the first unmet numeric part, or nil.
function Venues.requirementCounter(venue, profile): string?
	return Requirements.counter(venue.requirement, profile)
end

-- The most prestigious venue this player may perform at.
function Venues.best(profile)
	local best = Venues.list[1]
	for _, venue in Venues.list do
		if Venues.unlocked(venue, profile) then
			best = venue
		end
	end
	return best
end

-- The next venue up the ladder that is still closed to this player, or nil.
function Venues.nextLocked(profile)
	for _, venue in Venues.list do
		if not Venues.unlocked(venue, profile) then
			return venue
		end
	end
	return nil
end

return Venues
