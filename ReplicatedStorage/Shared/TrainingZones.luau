-- Training-zone records: Config.TrainingZones (balance) merged with WorldSpec.TrainingZones
-- (geometry), plus the rules for who gets a zone's bonus. Shared by the server (authoritative)
-- and the client (previews, HUD, signs).
--
-- Venues are where you SHOW OFF for HUSS Power; training zones are where you HUSS for HUSS
-- Energy. A zone sets how strong your lock-in meter is while you HUSS inside it (see
-- Formulas.trainingMult); anywhere else HUSSing is x1.
--
-- Adding a zone is an entry in Config.TrainingZones, a rectangle in WorldSpec.TrainingZones and
-- whatever the map builder puts there (BuildKit.zoneSign / zoneCorners dress it).

local Config = require(script.Parent.Config)
local Formulas = require(script.Parent.Formulas)
local Requirements = require(script.Parent.Requirements)
local WorldSpec = require(script.Parent.WorldSpec)

local TrainingZones = {}

TrainingZones.list = {} -- ordered weakest -> strongest
TrainingZones.byId = {}

for order, config in Config.TrainingZones do
	local spec = WorldSpec.TrainingZones[config.id]
	assert(spec, "Config.TrainingZones entry without WorldSpec geometry: " .. tostring(config.id))
	local zone = {}
	for key, value in spec do
		zone[key] = value
	end
	for key, value in config do
		zone[key] = value
	end
	zone.order = order
	TrainingZones.list[order] = zone
	TrainingZones.byId[config.id] = zone
end

function TrainingZones.get(id: string?)
	return id and TrainingZones.byId[id] or nil
end

-- The zone this position is standing in (earned or not), or nil.
function TrainingZones.at(position: Vector3)
	local id = WorldSpec.trainingZoneAt(position)
	return id and TrainingZones.byId[id] or nil
end

-- Has this player earned the zone's bonus? Kept for good once earned, LOCK INs included.
function TrainingZones.unlocked(zone, profile): boolean
	if not zone.requirement then
		return true
	end
	local zones = profile.zones
	return zones ~= nil and zones.unlocked ~= nil and zones.unlocked[zone.id] == true
end

-- HUSS Energy multiplier at a full lock-in meter, with the Lock-In Focus upgrade at `focusLevel`.
function TrainingZones.mult(zone, focusLevel: number?): number
	return Formulas.trainingMult(zone.energyMult, focusLevel or 0)
end

-- Requirements (see the Requirements module) ---------------------------------------------------------
function TrainingZones.requirementMet(zone, profile): boolean
	return Requirements.met(zone.requirement, profile)
end

function TrainingZones.requirementProgress(zone, profile): number
	return Requirements.progress(zone.requirement, profile)
end

function TrainingZones.requirementText(zone): string
	return Requirements.text(zone.requirement)
end

function TrainingZones.requirementCounter(zone, profile): string?
	return Requirements.counter(zone.requirement, profile)
end

-- The strongest zone this player has earned.
function TrainingZones.best(profile)
	local best = TrainingZones.list[1]
	for _, zone in TrainingZones.list do
		if TrainingZones.unlocked(zone, profile) and zone.energyMult >= best.energyMult then
			best = zone
		end
	end
	return best
end

-- The nearest zone this player has earned (walking distance, ignoring height).
function TrainingZones.nearest(position: Vector3, profile)
	local best, bestDistance
	for _, zone in TrainingZones.list do
		if TrainingZones.unlocked(zone, profile) then
			local d = (Vector3.new(position.X, 0, position.Z) - Vector3.new(zone.center.X, 0, zone.center.Z)).Magnitude
			if not bestDistance or d < bestDistance then
				best, bestDistance = zone, d
			end
		end
	end
	return best or TrainingZones.list[1]
end

-- Zones that serve a venue (its performers train there).
function TrainingZones.forVenue(venueId: string)
	local zones = {}
	for _, zone in TrainingZones.list do
		if zone.venue == venueId then
			table.insert(zones, zone)
		end
	end
	return zones
end

return TrainingZones
