-- World layout shared by the server (builds the map, validates zones) and the client (crowd, FX).
--
-- The player spawns on the lonely court at the origin looking down -Z, straight at the party.
-- Main Street runs east-west between them. Follow it east and it ends at Buzzer Boulevard, with
-- the OVERTIME nightclub straight across: the second venue.
--
-- Every venue has the same shape of record (WorldSpec.Venues[id]) so the crowd, the effects, the
-- audio and the show-off code never need to know which venue they are dealing with.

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
	eastEndX = 230, -- Main Street meets Buzzer Boulevard here
}

-- Buzzer Boulevard: the avenue Main Street runs into. It continues north and south to roadworks
-- (future venues).
WorldSpec.Avenue = {
	westX = 230,
	eastX = 262,
	sidewalkWestX = 222,
	forecourtEastX = 280, -- the club's facade
	northBarrierZ = 34,
	southBarrierZ = -110,
}

-- Venue 1: the house party --------------------------------------------------------------------------
WorldSpec.Party = {
	id = "party",
	gateZ = -86,
	lotHalfX = 94,
	lotBackZ = -236,
	stage = Vector3.new(0, 0.7, -104), -- top of the show-off stage
	stageRadius = 12,
	-- A box round the gate arch (WorldBuilder: pillars 3.4 wide at x +-13.5, the sign's frame up to
	-- 27.8) that a show-off camera made per venue stays out of (WorldSpec.keepOutOfGate): halfX either
	-- side of the stage's centre line, `height` up from the stage, halfDepth either side of the gate.
	gateKeepOut = { halfX = 17.5, height = 29, halfDepth = 4 },
	gateKeepClear = 3, -- how far short of the gate any show-off camera stays (WorldSpec.clampCamera)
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

-- Venue 2: OVERTIME ---------------------------------------------------------------------------------
-- Built in its own frame: the origin is the middle of the entrance on the ground, -Z runs into the
-- club (east in the world) and +X is to your right as you walk in (north in the world).
local CLUB_FRAME = CFrame.new(WorldSpec.Avenue.forecourtEastX, 0, WorldSpec.Street.roadZ) * CFrame.Angles(0, -math.pi / 2, 0)

local function clubPoint(x: number, y: number, z: number): Vector3
	return CLUB_FRAME:PointToWorldSpace(Vector3.new(x, y, z))
end

WorldSpec.Club = {
	id = "overtime",
	cframe = CLUB_FRAME,
	floorY = 0.5, -- top of the club floor
	halfX = 56, -- interior half width
	depth = 125, -- interior runs from z = -3 to z = -depth
	wall = 3,
	height = 46, -- underside of the ceiling
	portalHalfX = 15,
	portalHeight = 24,
	stageLocal = Vector3.new(0, 1.3, -40),
	stage = clubPoint(0, 1.3, -40),
	stageRadius = 12,
	floorLocalZ = -80,
	floorCenter = clubPoint(0, 0.7, -80),
	tilesX = 11,
	tilesZ = 8,
	tileSize = 6,
	djLocal = Vector3.new(0, 4, -116.6),
	djPosition = clubPoint(0, 4, -116.6),
	vipY = 3, -- top of the VIP platform
	stageDoorZ = -40, -- side door from the alley court (local z, on the +X wall)
	-- The alley court: where you train when everyone else is inside.
	alleyCenterLocal = Vector3.new(84, 0, -40),
	alleyHalfX = 22,
	alleyHalfZ = 26,
	alleySurfaceY = 0.3,
}

-- Common venue records ------------------------------------------------------------------------------
--   stage / stageRadius   where you stand to SHOW OFF
--   floorCenter           the dance floor; performers face it
--   floorCFrame           dance-floor frame: +Z points back at the stage
--   sweep                 how far the spotlights wander over the floor (floor-local studs)
--   focus                 centre used for audio and level-of-detail distance checks
--   arrival               where a traveller should land (fast travel later, dev teleports now)
--   musicEmitter          where the venue's music plays from
do
	local party = WorldSpec.Party
	party.floorCFrame = CFrame.new(party.floorCenter)
	party.sweep = { x = 26, z = 16, offsetZ = 4 }
	party.focus = party.floorCenter
	party.arrival = CFrame.lookAt(Vector3.new(0, 0.5, -92), Vector3.new(0, 0.5, -140))
	party.musicEmitter = party.djPosition + Vector3.new(0, 6, 4)
	party.musicNear = 55 -- within this distance of the floor the track is wide open
	party.musicFade = 110 -- ... and this much further away only the bass is left

	local club = WorldSpec.Club
	club.floorCFrame = CLUB_FRAME * CFrame.new(0, club.floorCenter.Y, club.floorLocalZ)
	club.sweep = { x = 30, z = 20, offsetZ = 0 }
	club.focus = club.floorCenter
	club.arrival = CFrame.lookAt(clubPoint(0, 0.6, 12), clubPoint(0, 0.6, -40))
	club.musicEmitter = clubPoint(0, 12, -104)
	club.entrance = clubPoint(0, 4, 0)
	club.jets = true -- CO2 jets around the stage fire on a show-off's big moment
	club.musicNear = 12 -- measured from the entrance when you are outside
	club.musicFade = 75
end

WorldSpec.Venues = {
	party = WorldSpec.Party,
	overtime = WorldSpec.Club,
}
WorldSpec.VenueOrder = { "party", "overtime" }

-- Training zones ------------------------------------------------------------------------------------
-- Rectangles (world axes) where HUSSing by hand builds the lock-in meter. Balance and
-- requirements live in Config.TrainingZones; use the TrainingZones module for merged records.
--   center, halfX, halfZ   the zone itself (a little bigger than what is painted on the ground)
--   cornerHalfX/Z          where the glowing corner marks are painted
--   marker                 where the "TRAIN" objective marker floats
--   sign                   CFrame of the zone's sign (a two-sided board over the hoop)
do
	local court = WorldSpec.Court
	local club = WorldSpec.Club
	local alley = clubPoint(club.alleyCenterLocal.X, 0, club.alleyCenterLocal.Z)
	WorldSpec.TrainingZones = {
		court = {
			id = "court",
			center = court.center,
			halfX = court.halfX + 4,
			halfZ = court.halfZ + 4,
			surfaceY = court.surfaceY,
			cornerHalfX = court.halfX + 1.6,
			cornerHalfZ = court.halfZ + 1.6,
			marker = Vector3.new(0, 12, 6),
			sign = CFrame.new(0, 17.2, court.hoopZ - 1.25),
		},
		-- The club frame is turned a quarter, so its local X extent runs along world Z.
		alley = {
			id = "alley",
			center = alley,
			halfX = club.alleyHalfZ + 3,
			halfZ = club.alleyHalfX + 3,
			surfaceY = club.alleySurfaceY,
			cornerHalfX = club.alleyHalfZ + 0.4,
			cornerHalfZ = club.alleyHalfX + 0.4,
			marker = alley + Vector3.new(0, 12, 0),
			sign = CLUB_FRAME * CFrame.new(club.alleyCenterLocal.X, 17.2, club.alleyCenterLocal.Z - club.alleyHalfZ + 4.4 - 1.25),
		},
	}
	WorldSpec.TrainingZoneOrder = { "court", "alley" }
end

-- Which training zone is this position standing in? Returns the zone id or nil.
function WorldSpec.trainingZoneAt(position: Vector3): string?
	for _, id in WorldSpec.TrainingZoneOrder do
		local zone = WorldSpec.TrainingZones[id]
		if
			math.abs(position.X - zone.center.X) <= zone.halfX
			and math.abs(position.Z - zone.center.Z) <= zone.halfZ
			and math.abs(position.Y - zone.center.Y) < 24
		then
			return id
		end
	end
	return nil
end

-- Which venue's stage is this position standing on? Returns the venue id or nil.
function WorldSpec.venueAt(position: Vector3, slack: number?): string?
	for _, id in WorldSpec.VenueOrder do
		local venue = WorldSpec.Venues[id]
		local s = venue.stage
		local dx, dz = position.X - s.X, position.Z - s.Z
		local r = venue.stageRadius + (slack or 0)
		if dx * dx + dz * dz <= r * r and math.abs(position.Y - s.Y) < 14 then
			return id
		end
	end
	return nil
end

function WorldSpec.inShowZone(position: Vector3, slack: number?): boolean
	return WorldSpec.venueAt(position, slack) ~= nil
end

function WorldSpec.inParty(position: Vector3): boolean
	return position.Z < WorldSpec.Party.gateZ + 2 and math.abs(position.X) < WorldSpec.Party.lotHalfX
end

-- Is this position on a venue's grounds? `interiorOnly` leaves out the club's forecourt.
function WorldSpec.inVenue(id: string, position: Vector3, interiorOnly: boolean?): boolean
	if id == "party" then
		return WorldSpec.inParty(position)
	elseif id == "overtime" then
		local club = WorldSpec.Club
		local p = club.cframe:PointToObjectSpace(position)
		local outer = club.halfX + club.wall
		return math.abs(p.X) <= outer and p.Z >= -(club.depth + club.wall) and p.Z <= (interiorOnly and -1 or 20)
	end
	return false
end

-- Venue whose grounds contain the position (for discovery and ambience), or nil.
function WorldSpec.venueAround(position: Vector3): string?
	for _, id in WorldSpec.VenueOrder do
		if WorldSpec.inVenue(id, position) then
			return id
		end
	end
	return nil
end

-- 0 = you hear the venue's music wide open, 1 = only the bass makes it this far.
function WorldSpec.musicMuffle(id: string, position: Vector3): number
	local venue = WorldSpec.Venues[id]
	if id == "overtime" then
		if WorldSpec.inVenue(id, position, true) then
			return 0
		end
		return math.clamp(((position - venue.entrance).Magnitude - venue.musicNear) / venue.musicFade, 0.25, 1)
	end
	return math.clamp(((position - venue.floorCenter).Magnitude - venue.musicNear) / venue.musicFade, 0, 1)
end

-- Keeps a camera position inside the venue's walls (the club is indoors), and at the party on the
-- stage's side of the gate arch (Party.gateKeepClear studs short of it), so a show-off camera never
-- looks at a performer through THE PARTY sign. (A stopgap for the shared camera of the procedural
-- moves until each has a camera of its own: vault, Advanced Show-Offs and the Playtest Log of
-- 2026-11-30. Clip cameras pass through here too (limitClipCamera) and none reaches the limit: the
-- Meteor Dunk's stays under it at every character size, the Windmill Dunk's far short of it.)
function WorldSpec.clampCamera(id: string, position: Vector3): Vector3
	if id == "party" then
		local party = WorldSpec.Party
		local side = math.sign(party.gateZ - party.stage.Z) -- which way "behind the stage" runs
		local limit = party.gateZ - side * party.gateKeepClear
		if (position.Z - limit) * side > 0 then
			return Vector3.new(position.X, position.Y, limit)
		end
		return position
	end
	if id ~= "overtime" then
		return position
	end
	local club = WorldSpec.Club
	local p = club.cframe:PointToObjectSpace(position)
	local limitX = club.halfX - 2.5
	-- The entrance is open, so the camera may back out through it (but not through the wall).
	local maxZ = math.abs(p.X) < club.portalHalfX - 2 and p.Y < club.floorY + club.portalHeight - 2 and 14 or -5.5
	local clamped = Vector3.new(
		math.clamp(p.X, -limitX, limitX),
		math.clamp(p.Y, club.floorY + 1.2, club.height - 2),
		math.clamp(p.Z, -(club.depth - 2.5), maxZ)
	)
	return club.cframe:PointToWorldSpace(clamped)
end

-- Keeps a show-off camera made per venue (a clip with a camera track for each venue) out of the
-- party's gate arch, which stands at Party.gateZ, behind the stage: a lens inside the box round it
-- (Party.gateKeepOut) is moved to the box's face on the stage's side. The shared cameras and clips
-- with one camera do not use this.
function WorldSpec.keepOutOfGate(id: string, position: Vector3): Vector3
	if id ~= "party" then
		return position
	end
	local party = WorldSpec.Party
	local box = party.gateKeepOut
	local stage = party.stage
	local side = math.sign(party.gateZ - stage.Z) -- which way "behind the stage" runs along z
	local inside = math.abs(position.X - stage.X) <= box.halfX
		and position.Y >= stage.Y
		and position.Y <= stage.Y + box.height
		and math.abs(position.Z - party.gateZ) <= box.halfDepth
	return inside and Vector3.new(position.X, position.Y, party.gateZ - side * box.halfDepth) or position
end

-- Every limit on a show-off camera made per venue: the venue's walls (clampCamera), the party's
-- gate (keepOutOfGate), and never closer to the stage than CLIP_CAMERA_LIFT above its top (stageY).
WorldSpec.CLIP_CAMERA_LIFT = 0.8
function WorldSpec.limitClipCamera(id: string, position: Vector3, stageY: number): Vector3
	local p = WorldSpec.keepOutOfGate(id, WorldSpec.clampCamera(id, position))
	local lowest = stageY + WorldSpec.CLIP_CAMERA_LIFT
	return p.Y < lowest and Vector3.new(p.X, lowest, p.Z) or p
end

-- Playable area -------------------------------------------------------------------------------------
WorldSpec.Bounds = { minX = -112, maxX = 414, minZ = -238, maxZ = 62 }
-- Invisible walls around it: { x1, z1, x2, z2 }.
WorldSpec.BoundWalls = {
	{ -112, -238, 112, -238 }, -- behind the mansion
	{ -112, -238, -112, 62 }, -- west end of Main Street
	{ -112, 62, 414, 62 }, -- behind the court and the north side of downtown
	{ 112, -238, 112, -124 }, -- east of the mansion's lot
	{ 112, -124, 414, -124 }, -- behind the shops and the club
	{ 414, -124, 414, 62 }, -- behind the club
}

-- Crowd slots ---------------------------------------------------------------------------------------
-- Deterministic, so every client builds the same crowd and the server only tracks indices.
-- Each venue's list is sorted easiest -> hardest to impress.
--   kind   what they are doing (drives the idle animation)
--   look   how they are dressed
--   sit    seated until they lock in
local cachedSlots = {}
local cachedAmbient = {}

local function partySlots()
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
	table.insert(slots, { -- the DJ: the last one at the party to lock in
		kind = "dj",
		position = party.djPosition + Vector3.new(0, 0, -2.5),
		yaw = math.pi,
		seed = 777,
	})
	return slots
end

-- Yaw that makes a figure look along a direction given in the club's own frame.
local function clubYaw(localX: number, localZ: number): number
	local d = CLUB_FRAME:VectorToWorldSpace(Vector3.new(localX, 0, localZ))
	return math.atan2(-d.X, -d.Z)
end

local function clubSlots()
	local club = WorldSpec.Club
	local rng = Random.new(20270214)
	local floorY = club.floorY + 0.2
	local dancers = {}
	for r = 1, 6 do
		for c = 1, 6 do
			local x = (c - 3.5) * 9.8 + rng:NextNumber(-1.8, 1.8)
			local z = -59.5 - (r - 1) * 8.3 + rng:NextNumber(-1.5, 1.5)
			table.insert(dancers, {
				kind = "dancer",
				look = "club",
				position = clubPoint(x, floorY, z),
				yaw = rng:NextNumber(0, math.pi * 2),
				seed = rng:NextInteger(1, 1000000),
			})
		end
	end
	table.sort(dancers, function(a, b)
		return (a.position - club.stage).Magnitude < (b.position - club.stage).Magnitude
	end)

	local slots = dancers
	for i = 1, 5 do -- at the oxygen bar, turned towards the floor
		table.insert(slots, {
			kind = "bar",
			look = "club",
			position = clubPoint(-38.2, club.floorY, -54.4 - i * 7.2 + rng:NextNumber(-0.5, 0.5)),
			yaw = clubYaw(1, rng:NextNumber(-0.4, 0.4)),
			seed = rng:NextInteger(1, 1000000),
		})
	end
	table.insert(slots, { -- the bartender has seen everything
		kind = "bartender",
		look = "bartender",
		position = clubPoint(-49.5, club.floorY, -76),
		yaw = clubYaw(1, 0),
		seed = 4242,
	})
	for booth = 1, 3 do -- VIP booths: one lounging on the sofa, two standing with drinks
		local z = -62 - (booth - 1) * 18
		table.insert(slots, {
			kind = "vip",
			look = "vip",
			sit = true,
			position = clubPoint(52.2, club.vipY + 1.15, z + rng:NextNumber(-1.5, 1.5)),
			yaw = clubYaw(-1, 0),
			seed = rng:NextInteger(1, 1000000),
		})
		for side = -1, 1, 2 do
			table.insert(slots, {
				kind = "vip",
				look = "vip",
				position = clubPoint(43.5 + rng:NextNumber(-1, 1.5), club.vipY, z + side * 4.2),
				yaw = clubYaw(-1, rng:NextNumber(-0.5, 0.5)),
				seed = rng:NextInteger(1, 1000000),
			})
		end
	end
	table.insert(slots, { -- DJ LUNGS
		kind = "dj",
		look = "dj",
		position = clubPoint(club.djLocal.X, club.djLocal.Y, club.djLocal.Z),
		yaw = clubYaw(0, 1),
		seed = 128,
	})
	for side = -1, 1, 2 do -- the bouncers: the very last people in town to lock in
		table.insert(slots, {
			kind = "bouncer",
			look = "bouncer",
			position = clubPoint(side * 19.5, 0.5, 3.4),
			yaw = clubYaw(-side * 0.25, 1),
			seed = 9000 + side,
		})
	end
	return slots
end

-- People who are part of the scene but not of the crowd you convert: they only join in when the
-- whole venue locks in.
local function clubAmbient()
	local rng = Random.new(5150)
	local slots = {}
	for i = 1, 8 do -- the line outside: everyone wants in
		table.insert(slots, {
			kind = "queue",
			look = "club",
			position = clubPoint(25 + (i - 1) * 3.7 + rng:NextNumber(-0.4, 0.4), 0.5, 6.2 + rng:NextNumber(-0.5, 0.5)),
			yaw = clubYaw(-1, rng:NextNumber(-0.25, 0.25)),
			seed = rng:NextInteger(1, 1000000),
		})
	end
	for i, spot in { Vector3.new(-11.5, 0.5, 11.6), Vector3.new(-14, 0.5, 7.4), Vector3.new(-16.4, 0.5, 12.4) } do -- paparazzi
		table.insert(slots, {
			kind = "paparazzi",
			look = "club",
			position = clubPoint(spot.X, spot.Y, spot.Z),
			yaw = clubYaw(1, (i - 2) * 0.2),
			seed = rng:NextInteger(1, 1000000),
		})
	end
	return slots
end

-- People on their way to the club: along Main Street's pavements, over the crossing, up the carpet
-- and in. They are there for life, and because following them gets you to the club.
--   path    points to walk through (they vanish at the last one and start again)
--   speed   studs per second (slower than a player, so you overtake them)
--   offset  how far along the path they start
local cachedWalkers

function WorldSpec.getStreetWalkers()
	if cachedWalkers then
		return cachedWalkers
	end
	local street = WorldSpec.Street
	local avenue = WorldSpec.Avenue
	local rng = Random.new(2718)
	local y = 0.5
	local south = street.farSidewalkZ + 0.2
	local north = street.nearSidewalkZ - 3
	local door = clubPoint(0, y, -14)
	local paths = {
		{ -- the party side of the street
			Vector3.new(30, y, south),
			Vector3.new(avenue.sidewalkWestX - 1, y, south),
			Vector3.new(avenue.westX + 4, y, street.roadZ - 5),
			Vector3.new(avenue.eastX + 2, y, street.roadZ - 3),
			door + Vector3.new(0, 0, -2),
		},
		{ -- the court side
			Vector3.new(56, y, north),
			Vector3.new(avenue.sidewalkWestX - 2, y, north),
			Vector3.new(avenue.westX + 4, y, street.roadZ + 5),
			Vector3.new(avenue.eastX + 2, y, street.roadZ + 3),
			door + Vector3.new(0, 0, 2),
		},
	}
	local walkers = {}
	for i = 1, 5 do
		local path = paths[i % 2 + 1]
		local length = 0
		for j = 2, #path do
			length += (path[j] - path[j - 1]).Magnitude
		end
		table.insert(walkers, {
			index = i,
			kind = "walker",
			look = "club",
			ambient = true,
			path = path,
			length = length,
			speed = rng:NextNumber(8.5, 11.5),
			offset = (i - 1) / 5 * length + rng:NextNumber(-12, 12),
			position = path[1],
			yaw = 0,
			seed = rng:NextInteger(1, 1000000),
		})
	end
	cachedWalkers = walkers
	return walkers
end

local SLOT_BUILDERS = { party = partySlots, overtime = clubSlots }
local AMBIENT_BUILDERS = { overtime = clubAmbient }

function WorldSpec.getNpcSlots(venueId: string?)
	venueId = venueId or "party"
	local slots = cachedSlots[venueId]
	if not slots then
		slots = SLOT_BUILDERS[venueId]()
		for index, slot in slots do
			slot.index = index
			slot.venue = venueId
		end
		cachedSlots[venueId] = slots
	end
	return slots
end

function WorldSpec.getNpcCount(venueId: string?): number
	return #WorldSpec.getNpcSlots(venueId)
end

function WorldSpec.getAmbientSlots(venueId: string)
	local slots = cachedAmbient[venueId]
	if not slots then
		local build = AMBIENT_BUILDERS[venueId]
		slots = build and build() or {}
		for index, slot in slots do
			slot.index = index
			slot.venue = venueId
			slot.ambient = true
		end
		cachedAmbient[venueId] = slots
	end
	return slots
end

return WorldSpec
