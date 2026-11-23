-- World layout shared by the server (builds the map, validates zones) and the client (crowd, FX).
-- The player spawns on the lonely court at the origin looking down -Z, straight at the party.

local WorldSpec = {}

WorldSpec.Court = {
	center = Vector3.new(0, 0, 0),
	halfX = 28,
	halfZ = 34,
	surfaceY = 0.3,
	hoopZ = -30,
}

WorldSpec.SpawnPosition = Vector3.new(0, 0.3, 15)

WorldSpec.Street = {
	nearSidewalkZ = -40, -- centre of the sidewalk on the court side
	roadZ = -60, -- centre line of the road
	roadWidth = 32,
	farSidewalkZ = -80,
}

WorldSpec.Party = {
	gateZ = -86,
	lotHalfX = 94,
	lotBackZ = -236,
	stage = Vector3.new(0, 0.7, -104), -- top of the show-off stage
	stageRadius = 12,
	floorCenter = Vector3.new(0, 0.45, -138), -- top of the dance floor
	tilesX = 10,
	tilesZ = 7,
	tileSize = 6,
	djPosition = Vector3.new(0, 3.2, -169),
	balconyY = 18.5,
	balconyZ = -180,
	mansionFrontZ = -184,
	poolCenter = Vector3.new(64, 0, -130),
	barX = -60,
}

WorldSpec.Bounds = { minX = -112, maxX = 112, minZ = -238, maxZ = 62 }

function WorldSpec.isOnCourt(position: Vector3): boolean
	local c = WorldSpec.Court
	return math.abs(position.X) <= c.halfX + 4 and math.abs(position.Z) <= c.halfZ + 4
end

function WorldSpec.inShowZone(position: Vector3, slack: number?): boolean
	local s = WorldSpec.Party.stage
	local dx, dz = position.X - s.X, position.Z - s.Z
	local r = WorldSpec.Party.stageRadius + (slack or 0)
	return dx * dx + dz * dz <= r * r
end

function WorldSpec.inParty(position: Vector3): boolean
	return position.Z < WorldSpec.Party.gateZ + 2 and math.abs(position.X) < WorldSpec.Party.lotHalfX
end

-- Partygoer slots ---------------------------------------------------------------------------------
-- Deterministic, so every client builds the same crowd and the server only tracks indices.
-- Sorted easiest -> hardest to impress: the dancers nearest the stage, then the bar, the pool,
-- the VIPs on the balcony and finally the DJ.
local cachedSlots

function WorldSpec.getNpcSlots()
	if cachedSlots then
		return cachedSlots
	end
	local party = WorldSpec.Party
	local rng = Random.new(20261123)
	local dancers = {}
	local cols, rows = 6, 5
	for r = 1, rows do
		for c = 1, cols do
			local x = (c - (cols + 1) / 2) * 9.2 + rng:NextNumber(-1.7, 1.7)
			local z = party.floorCenter.Z + 16.5 - (r - 1) * 8.1 + rng:NextNumber(-1.5, 1.5)
			table.insert(dancers, {
				kind = "dancer",
				position = Vector3.new(x, party.floorCenter.Y, z),
				yaw = rng:NextNumber(0, math.pi * 2),
				seed = rng:NextInteger(1, 1000000),
			})
		end
	end
	table.sort(dancers, function(a, b)
		return (a.position - party.stage).Magnitude < (b.position - party.stage).Magnitude
	end)

	local slots = dancers
	for i = 1, 4 do -- juice bar on the left, facing the dance floor (+X)
		table.insert(slots, {
			kind = "bar",
			position = Vector3.new(party.barX + 6.5, 0.4, -116 - i * 7.5 + rng:NextNumber(-1, 1)),
			yaw = -math.pi / 2 + rng:NextNumber(-0.5, 0.5),
			seed = rng:NextInteger(1, 1000000),
		})
	end
	for i = 1, 4 do -- poolside on the right, facing the dance floor (-X)
		table.insert(slots, {
			kind = "pool",
			position = Vector3.new(party.poolCenter.X - 24.5, 0.4, -114 - i * 7.5 + rng:NextNumber(-1, 1)),
			yaw = math.pi / 2 + rng:NextNumber(-0.5, 0.5),
			seed = rng:NextInteger(1, 1000000),
		})
	end
	for i = 1, 3 do -- VIPs on the balcony, looking down at the yard (+Z)
		table.insert(slots, {
			kind = "vip",
			position = Vector3.new((i - 2) * 11, party.balconyY, party.balconyZ + 1.5),
			yaw = math.pi + rng:NextNumber(-0.3, 0.3),
			seed = rng:NextInteger(1, 1000000),
		})
	end
	table.insert(slots, { -- the DJ: the last one in town to lock in
		kind = "dj",
		position = party.djPosition + Vector3.new(0, 0, -2.5),
		yaw = math.pi,
		seed = 777,
	})
	for index, slot in slots do
		slot.index = index
	end
	cachedSlots = slots
	return slots
end

function WorldSpec.getNpcCount(): number
	return #WorldSpec.getNpcSlots()
end

return WorldSpec
