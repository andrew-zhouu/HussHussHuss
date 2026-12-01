-- OVERTIME: the nightclub across Buzzer Boulevard, straight down Main Street from the party.
--
-- Everything is written in the club's own frame (WorldSpec.Club.cframe): the origin is the middle
-- of the entrance on the ground, -Z runs into the club, +X is to your right as you walk in.
-- Outside: the forecourt (carpet, ropes, the line, the marquee). Inside: lobby, the show-off stage
-- under the oculus, the LED dance floor, the oxygen bar on the left, VIP booths on the right, the
-- DJ and the LED wall at the far end. Through the stage door on the right: the alley court.
--
-- Animated bits are only tagged here (with Venue = "overtime"); the client animates them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TrainingZones = require(ReplicatedStorage.Shared.TrainingZones)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local BuildKit = require(script.Parent.BuildKit)

local ClubBuilder = {}

local M = Enum.Material
local rad = math.rad
local C = BuildKit.COLORS
local PALETTE = BuildKit.PARTY_PALETTE
local decor, pointLight, spotLight, textSign, folder = BuildKit.decor, BuildKit.pointLight, BuildKit.spotLight, BuildKit.textSign, BuildKit.folder

local VENUE = "overtime"
local club = WorldSpec.Club
local k = BuildKit.framed(club.cframe)
local rng = Random.new(128)

local GOLD = Color3.fromRGB(214, 170, 74)
local GOLD_NEON = Color3.fromRGB(255, 196, 70)
local SHELL = C.charcoal
local INK = Color3.fromRGB(14, 14, 22)
local FLOOR = Color3.fromRGB(26, 25, 38)

local function tag(instance, name)
	return BuildKit.tag(instance, name, VENUE)
end

local function dim(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(0, 0, 0), amount)
end

local function V(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local function hidden(parent, name, position: Vector3, size: Vector3?)
	local p = k.block(parent, name, size or V(1, 1, 1), position, C.black, M.SmoothPlastic)
	decor(p)
	p.Transparency = 1
	return p
end

-- Shell -------------------------------------------------------------------------------------------
local function buildShell(f)
	local hx, depth, wall = club.halfX, club.depth, club.wall
	local outer = hx + wall
	local top = club.height + 4 -- walls run up past the ceiling as a parapet
	local shell = folder(f, "Shell")

	local floor = k.block(shell, "Floor", V(outer * 2, club.floorY, depth + wall), V(0, club.floorY / 2, -(depth + wall) / 2), FLOOR, M.SmoothPlastic)
	floor.Reflectance = 0.2

	k.block(shell, "BackWall", V(outer * 2, top, wall), V(0, top / 2, -depth - wall / 2), SHELL, M.SmoothPlastic)
	k.block(shell, "LeftWall", V(wall, top, depth), V(-hx - wall / 2, top / 2, -depth / 2), SHELL, M.SmoothPlastic)
	-- Right wall with the stage door.
	local doorZ, doorHalf, doorTop = club.stageDoorZ, 4, club.floorY + 12
	local frontLength = -(doorZ + doorHalf) -- from the facade to the door's near edge
	k.block(shell, "RightWall", V(wall, top, frontLength), V(hx + wall / 2, top / 2, -frontLength / 2), SHELL, M.SmoothPlastic)
	local backLength = depth + (doorZ - doorHalf)
	k.block(shell, "RightWall", V(wall, top, backLength), V(hx + wall / 2, top / 2, doorZ - doorHalf - backLength / 2), SHELL, M.SmoothPlastic)
	k.block(shell, "StageDoorLintel", V(wall, top - doorTop, doorHalf * 2), V(hx + wall / 2, doorTop + (top - doorTop) / 2, doorZ), SHELL, M.SmoothPlastic)
	-- Facade with the portal.
	local px, portalTop = club.portalHalfX, club.floorY + club.portalHeight
	local sideWidth = outer - px
	for _, side in { -1, 1 } do
		k.block(shell, "Facade", V(sideWidth, top, wall), V(side * (px + sideWidth / 2), top / 2, -wall / 2), SHELL, M.SmoothPlastic)
	end
	k.block(shell, "FacadeLintel", V(px * 2, top - portalTop, wall), V(0, portalTop + (top - portalTop) / 2, -wall / 2), SHELL, M.SmoothPlastic)

	-- Ceiling, open over the stage: the oculus.
	local cy = club.height + 1
	local stageZ = club.stageLocal.Z
	local hole = 13
	local ceilingColor = Color3.fromRGB(12, 12, 18)
	local frontDepth = -(stageZ + hole) - wall
	k.block(shell, "Ceiling", V(hx * 2, 2, frontDepth), V(0, cy, -wall - frontDepth / 2), ceilingColor, M.SmoothPlastic)
	local backDepth = depth + (stageZ - hole)
	k.block(shell, "Ceiling", V(hx * 2, 2, backDepth), V(0, cy, stageZ - hole - backDepth / 2), ceilingColor, M.SmoothPlastic)
	for _, side in { -1, 1 } do
		k.block(shell, "Ceiling", V(hx - hole, 2, hole * 2), V(side * (hole + (hx - hole) / 2), cy, stageZ), ceilingColor, M.SmoothPlastic)
	end
	-- Ring of light around the oculus.
	local ringY = club.height - 0.2
	local segments = 20
	for i = 1, segments do
		local a0 = (i - 1) / segments * math.pi * 2
		local a1 = i / segments * math.pi * 2
		local p0 = V(math.cos(a0) * hole, ringY, stageZ + math.sin(a0) * hole)
		local p1 = V(math.cos(a1) * hole, ringY, stageZ + math.sin(a1) * hole)
		local seg = k.strut(shell, "OculusRing", p0, p1, 0.5, GOLD_NEON, M.Neon)
		decor(seg)
		tag(seg, "VenueGlow")
		seg:SetAttribute("Index", i)
	end
	-- Corner fillers so the square hole reads as round from below.
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local corner = k.newPart(shell, "OculusCorner", V(7.6, 1.9, 7.6), CFrame.new(sx * (hole - 1.9), cy, stageZ + sz * (hole - 1.9)) * CFrame.Angles(0, rad(45), 0), ceilingColor, M.SmoothPlastic)
			decor(corner, true)
		end
	end
end

-- Outside -----------------------------------------------------------------------------------------
local function buildFacade(f)
	local out = folder(f, "Facade")
	local outer = club.halfX + club.wall
	local top = club.height + 4
	local px = club.portalHalfX
	local portalTop = club.floorY + club.portalHeight

	-- Gold fins with a line of light beside each.
	local finIndex = 0
	for _, x in { 24.5, 36, 47.5, 58.4 } do
		for _, side in { -1, 1 } do
			finIndex += 1
			decor(k.block(out, "Fin", V(1.3, top - 2, 1.5), V(side * x, (top - 2) / 2, 0.75), GOLD, M.Metal), true)
			local led = k.block(out, "FinLed", V(0.3, top - 3, 0.3), V(side * (x - 1.1), (top - 3) / 2, 0.3), finIndex % 2 == 0 and C.cyan or C.magenta, M.Neon)
			decor(led)
			tag(led, "VenueGlow")
			led:SetAttribute("Index", finIndex)
		end
	end
	decor(k.block(out, "Cornice", V(outer * 2 + 2, 1.6, club.wall + 2.4), V(0, top + 0.8, -club.wall / 2 + 0.6), GOLD, M.Metal), true)
	local corniceLed = k.block(out, "CorniceLed", V(outer * 2, 0.3, 0.3), V(0, top - 0.6, 0.3), GOLD_NEON, M.Neon)
	decor(corniceLed)
	decor(k.block(out, "Plinth", V(outer * 2 + 1, 1.2, 0.8), V(0, club.floorY + 0.6, 0.4), Color3.fromRGB(40, 40, 52), M.Marble), true)

	-- Portal frame.
	for _, side in { -1, 1 } do
		decor(k.block(out, "PortalJamb", V(2.2, portalTop + 1.4, club.wall + 2), V(side * (px + 1.1), (portalTop + 1.4) / 2, -club.wall / 2 + 0.6), GOLD, M.Metal), true)
		local neon = k.block(out, "PortalNeon", V(0.4, portalTop - club.floorY, 0.4), V(side * (px - 0.3), club.floorY + (portalTop - club.floorY) / 2, 0.9), C.pink, M.Neon)
		decor(neon)
		tag(neon, "VenueGlow")
		neon:SetAttribute("Index", side + 20)
	end
	decor(k.block(out, "PortalHead", V(px * 2 + 4.4, 2.2, club.wall + 2), V(0, portalTop + 1.1, -club.wall / 2 + 0.6), GOLD, M.Metal), true)
	local headNeon = k.block(out, "PortalNeon", V(px * 2, 0.4, 0.4), V(0, portalTop - 0.3, 0.9), C.pink, M.Neon)
	decor(headNeon)
	tag(headNeon, "VenueGlow")
	headNeon:SetAttribute("Index", 22)

	-- Marquee: a canopy over the carpet with chasing bulbs and tonight's performer in lights.
	local canopyY = portalTop + 3
	local canopyDepth = 14
	decor(k.block(out, "Canopy", V(40, 3, canopyDepth), V(0, canopyY + 1.5, canopyDepth / 2), INK, M.SmoothPlastic), true)
	local soffit = k.block(out, "CanopyLight", V(37, 0.2, canopyDepth - 2), V(0, canopyY - 0.05, canopyDepth / 2), dim(Color3.fromRGB(255, 226, 170), 0.6), M.Neon)
	decor(soffit)
	pointLight(soffit, Color3.fromRGB(255, 214, 160), 34, 1.5)
	local front = k.block(out, "Marquee", V(40, 6, 0.6), V(0, canopyY + 2.4, canopyDepth + 0.3), C.black, M.SmoothPlastic)
	decor(front, true)
	tag(front, "Marquee")
	textSign(front, Enum.NormalId.Back, "TONIGHT:  THE BEST HUSSERS IN TOWN", C.white, { font = Enum.Font.Bangers, brightness = 2.4, pps = 22 })
	for i, side in { -1, 1 } do
		local board = k.block(out, "MarqueeSide", V(0.6, 6, canopyDepth), V(side * 20.3, canopyY + 2.4, canopyDepth / 2), C.black, M.SmoothPlastic)
		decor(board, true)
		textSign(board, side > 0 and Enum.NormalId.Right or Enum.NormalId.Left, i == 1 and "OPEN LATE" or "GUEST LIST ONLY", GOLD_NEON, { font = Enum.Font.Bangers, brightness = 2, pps = 22 })
	end
	local bulb = 0
	local function chaseBulb(position: Vector3)
		bulb += 1
		local b = k.ball(out, "MarqueeBulb", 0.75, position, Color3.fromRGB(255, 236, 180), M.Neon)
		decor(b)
		tag(b, "Chase")
		b:SetAttribute("Index", bulb)
		b:SetAttribute("Group", "marquee")
	end
	for _, y in { canopyY - 0.5, canopyY + 5.3 } do
		for i = 0, 17 do
			chaseBulb(V(-19.6 + i * (39.2 / 17), y, canopyDepth + 0.7))
		end
	end
	for _, side in { -1, 1 } do
		for i = 1, 5 do
			chaseBulb(V(side * 20.7, canopyY + 5.3, canopyDepth - i * 2.3))
		end
	end

	-- The name, between the marquee and the roofline. It reads LOCKED IN when the club does.
	local signY = (canopyY + 6 + top) / 2 + 0.8
	local signH = top - canopyY - 8.5
	local sign = k.block(out, "ClubSign", V(66, signH, 0.8), V(0, signY, 0.9), C.black, M.SmoothPlastic)
	decor(sign, true)
	tag(sign, "PartySign")
	sign:SetAttribute("SignNormal", "OVERTIME")
	sign:SetAttribute("SignLocked", "LOCKED IN")
	textSign(sign, Enum.NormalId.Back, "OVERTIME", GOLD_NEON, { font = Enum.Font.Bangers, brightness = 2.8, stroke = Color3.fromRGB(120, 60, 0), strokeThickness = 4, pps = 16 })
	for _, edge in { { V(66.6, 0.35, 1), V(0, signY + signH / 2 + 0.2, 0.9) }, { V(66.6, 0.35, 1), V(0, signY - signH / 2 - 0.2, 0.9) }, { V(0.35, signH + 0.8, 1), V(33.3, signY, 0.9) }, { V(0.35, signH + 0.8, 1), V(-33.3, signY, 0.9) } } do
		local tube = k.block(out, "SignTube", edge[1], edge[2], C.pink, M.Neon)
		decor(tube)
	end
	local signLight = hidden(out, "SignLight", V(0, signY, 9))
	pointLight(signLight, GOLD_NEON, 46, 1.3)

	-- The emblem on the roofline: a basketball in neon.
	local emblem = V(0, top + 9.5, -1)
	local radius = 7
	local ringSegments = 16
	for i = 1, ringSegments do
		local a0 = (i - 1) / ringSegments * math.pi * 2
		local a1 = i / ringSegments * math.pi * 2
		decor(k.strut(out, "Emblem", emblem + V(math.cos(a0) * radius, math.sin(a0) * radius, 0), emblem + V(math.cos(a1) * radius, math.sin(a1) * radius, 0), 0.6, C.orange, M.Neon))
	end
	decor(k.block(out, "Emblem", V(0.5, radius * 2, 0.5), emblem, C.orange, M.Neon))
	decor(k.block(out, "Emblem", V(radius * 2, 0.5, 0.5), emblem, C.orange, M.Neon))
	for _, side in { -1, 1 } do -- the curved seams
		local previous
		for i = 0, 5 do
			local t = -1 + i * 0.4
			local point = emblem + V(side * (radius * 0.9 - (1 - t * t) * radius * 0.42), t * radius * 0.8, 0)
			if previous then
				decor(k.strut(out, "Emblem", previous, point, 0.45, C.orange, M.Neon))
			end
			previous = point
		end
	end
	decor(k.block(out, "EmblemPost", V(1, 3, 1), V(0, top + 1.6, -1), C.metalDark, M.Metal), true)
	pointLight(hidden(out, "EmblemLight", emblem + V(0, 0, 4)), C.orange, 40, 1.2)

	-- Searchlights on the roof corners.
	for i, sx in { -50, 50 } do
		local base = V(sx, top + 1, -10)
		k.pole(out, "SearchBase", 1.6, 3, base, C.metalDark, M.Metal)
		local holder = k.ball(out, "Searchlight", 1.5, base + V(0, 2.2, 0), C.white, M.Neon)
		decor(holder)
		holder:SetAttribute("Phase", 3.4 + i * 2.6)
		BuildKit.tag(holder, "Searchlight")
		local beam = BuildKit.beam(holder, V(0, 0, -340), 2, 44, Color3.fromRGB(255, 232, 190), 0.72)
		beam.Name = "Beam"
	end

	-- Posters and the guest list either side of the door.
	local poster = k.block(out, "Poster", V(6, 8.4, 0.4), V(-20.6, 12.6, 0.5), Color3.fromRGB(26, 16, 40), M.SmoothPlastic)
	decor(poster, true)
	BuildKit.linesSign(poster, Enum.NormalId.Back, {
		{ text = "TONIGHT", color = C.white, height = 0.18 },
		{ text = "DJ", color = GOLD_NEON, height = 0.26 },
		{ text = "LUNGS", color = GOLD_NEON, height = 0.26 },
		{ text = "128 BPM OF PURE OXYGEN", color = C.white, height = 0.12 },
	}, { brightness = 1.6, pps = 30 })
	decor(k.block(out, "PosterFrame", V(6.6, 9, 0.3), V(-20.6, 12.6, 0.35), GOLD, M.Metal))
	local list = k.block(out, "GuestList", V(6, 8.4, 0.4), V(20.6, 12.6, 0.5), Color3.fromRGB(244, 240, 228), M.SmoothPlastic)
	decor(list, true)
	tag(list, "GuestList")
	decor(k.block(out, "GuestListFrame", V(6.6, 9, 0.3), V(20.6, 12.6, 0.35), GOLD, M.Metal))
	local listLamp = k.block(out, "GuestListLamp", V(3, 0.4, 1), V(20.6, 17.8, 1.1), GOLD, M.Metal)
	decor(listLamp)
	spotLight(listLamp, Color3.fromRGB(255, 236, 200), 14, 80, 1.4, Enum.NormalId.Bottom)
end

local function buildForecourt(f)
	local out = folder(f, "Forecourt")
	local y = club.floorY

	-- Carpet from the kerb to the stage.
	local carpet = k.block(out, "Carpet", V(12, 0.1, 44), V(0, y + 0.05, -4), C.carpet, M.Fabric)
	carpet.CanCollide = false
	carpet.CastShadow = false
	for _, side in { -1, 1 } do
		decor(k.block(out, "CarpetEdge", V(0.3, 0.12, 44), V(side * 6.15, y + 0.06, -4), dim(GOLD_NEON, 0.35), M.Neon))
	end

	local function stanchion(position: Vector3)
		k.pole(out, "RopePost", 3.4, 0.5, position, GOLD, M.Metal)
		decor(k.ball(out, "RopeCap", 0.8, position + V(0, 3.5, 0), GOLD, M.Metal))
		decor(k.disc(out, "RopeBase", 0.2, 1.5, position + V(0, 0.1, 0), GOLD, M.Metal))
	end
	local function rope(a: Vector3, b: Vector3)
		-- Two short runs so it sags like a rope.
		local mid = (a + b) / 2 - V(0, 0.55, 0)
		decor(k.strut(out, "Rope", a, mid, 0.3, C.velvet, M.Fabric))
		decor(k.strut(out, "Rope", mid, b, 0.3, C.velvet, M.Fabric))
	end
	-- Along the carpet.
	for _, side in { -1, 1 } do
		local zs = { 2.5, 9.5, 16.5 }
		for i, z in zs do
			stanchion(V(side * 7.4, y, z))
			if zs[i + 1] then
				rope(V(side * 7.4, y + 3.1, z), V(side * 7.4, y + 3.1, zs[i + 1]))
			end
		end
	end
	-- The line: a roped lane along the wall on the right.
	local laneXs = { 23.6, 31.4, 39.2, 47, 54.8 }
	for i, x in laneXs do
		stanchion(V(x, y, 8.8))
		if laneXs[i + 1] then
			rope(V(x, y + 3.1, 8.8), V(laneXs[i + 1], y + 3.1, 8.8))
		end
	end
	stanchion(V(54.8, y, 3.4))
	rope(V(54.8, y + 3.1, 8.8), V(54.8, y + 3.1, 3.4))

	-- Fire bowls at the kerb end of the carpet.
	for i, side in { -1, 1 } do
		local base = V(side * 11.2, y, 15.4)
		k.block(out, "BowlPedestal", V(2.6, 4.2, 2.6), base + V(0, 2.1, 0), Color3.fromRGB(34, 34, 44), M.Marble)
		decor(k.disc(out, "Bowl", 0.8, 4, base + V(0, 4.6, 0), GOLD, M.Metal), true)
		local ember = k.ball(out, "Ember", 1.4, base + V(0, 5, 0), dim(Color3.fromRGB(255, 130, 40), 0.35), M.Neon)
		decor(ember)
		BuildKit.tag(ember, "Flicker")
		ember:SetAttribute("FlickerStyle", "fire")
		ember:SetAttribute("Phase", i * 0.37)
		pointLight(ember, Color3.fromRGB(255, 160, 70), 26, 2)
		local fire = Instance.new("ParticleEmitter")
		fire.Name = "Fire"
		fire.Texture = "rbxasset://textures/particles/fire_main.dds"
		fire.Color = ColorSequence.new(Color3.fromRGB(255, 220, 130), Color3.fromRGB(255, 90, 30))
		fire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.2), NumberSequenceKeypoint.new(1, 0.4) })
		fire.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		fire.Lifetime = NumberRange.new(0.6, 1.1)
		fire.Rate = 16
		fire.Speed = NumberRange.new(4, 7)
		fire.SpreadAngle = Vector2.new(12, 12)
		fire.EmissionDirection = Enum.NormalId.Top
		fire.Rotation = NumberRange.new(0, 360)
		fire.RotSpeed = NumberRange.new(-80, 80)
		fire.LightEmission = 0.9
		fire.LightInfluence = 0
		fire.Parent = ember
	end

	-- Planters with clipped trees, lit from below.
	for i, spot in { V(-30, y, 13.6), V(-48, y, 13.6), V(34, y, 14.4), V(50, y, 14.4) } do
		k.block(out, "Planter", V(4.2, 2.6, 4.2), spot + V(0, 1.3, 0), Color3.fromRGB(34, 34, 44), M.Marble)
		k.pole(out, "TopiaryTrunk", 2.6, 0.5, spot + V(0, 2.6, 0), Color3.fromRGB(56, 42, 34), M.Wood)
		decor(k.ball(out, "Topiary", 4.6, spot + V(0, 7, 0), Color3.fromRGB(30, 92, 58), M.Grass), true)
		local up = k.block(out, "PlanterLight", V(0.8, 0.3, 0.8), spot + V(0, 0.2, 3), i % 2 == 0 and C.cyan or C.magenta, M.Neon)
		decor(up)
		spotLight(up, i % 2 == 0 and C.cyan or C.magenta, 24, 70, 2.4, Enum.NormalId.Top)
	end
	-- Left of the door, where nobody is queueing: benches for whoever is waiting outside.
	for _, x in { -34, -44 } do
		k.block(out, "ForecourtBench", V(7, 1.6, 2.4), V(x, y + 0.8, 5.4), Color3.fromRGB(34, 34, 44), M.Marble)
	end

	-- Cars at the kerb: a limo and the taxis that brought everyone else.
	local Downtown = require(script.Parent.Downtown)
	local kerb = 21.4
	Downtown.car(out, club.cframe * CFrame.new(-36, 0, kerb) * CFrame.Angles(0, rad(90), 0), Color3.fromRGB(240, 240, 246), "limo")
	Downtown.car(out, club.cframe * CFrame.new(28, 0, kerb) * CFrame.Angles(0, rad(90), 0), C.taxi, "taxi")
	Downtown.car(out, club.cframe * CFrame.new(45, 0, kerb) * CFrame.Angles(0, rad(90), 0), C.taxi, "taxi")
end

-- Inside ------------------------------------------------------------------------------------------
local function buildStage(f)
	local st = folder(f, "Stage")
	local stage = club.stageLocal
	local r = club.stageRadius
	local y = club.floorY

	decor(k.disc(st, "StageGlow", 0.3, r * 2 + 1.4, V(stage.X, y + 0.15, stage.Z), Color3.fromRGB(200, 96, 24), M.Neon))
	local body = k.disc(st, "Stage", stage.Y - y, r * 2, V(stage.X, y + (stage.Y - y) / 2, stage.Z), Color3.fromRGB(20, 20, 30), M.SmoothPlastic)
	body.Reflectance = 0.2
	local ring = k.disc(st, "StageRing", 0.04, r * 2 - 3, V(stage.X, stage.Y + 0.02, stage.Z), C.orange, M.Neon)
	decor(ring)
	tag(ring, "StageRing")
	decor(k.disc(st, "StageInner", 0.1, r * 2 - 4.2, V(stage.X, stage.Y + 0.1, stage.Z), Color3.fromRGB(24, 24, 36), M.SmoothPlastic))
	-- SHOW OFF, read left to right by whoever walks in from the entrance, its top towards the dance floor (the
	-- part is turned a quarter for it: see the party's label, WorldBuilder).
	local label = k.newPart(st, "StageLabel", V(9, 0.02, 17), CFrame.new(stage.X, stage.Y + 0.2, stage.Z) * CFrame.Angles(0, rad(-90), 0), C.black, M.SmoothPlastic)
	decor(label)
	label.Transparency = 1
	textSign(label, Enum.NormalId.Top, "SHOW OFF", C.orange, { font = Enum.Font.Bangers, brightness = 1.6, pps = 22 })

	-- Light shaft up through the oculus (starts above head height).
	local beamPart = hidden(st, "StageBeam", V(stage.X, stage.Y + 16, stage.Z))
	tag(beamPart, "StageBeam")
	local shaft = BuildKit.beam(beamPart, V(0, 170, 0), 13, 5, C.orange, 0.8)
	shaft.Color = ColorSequence.new(C.orange, Color3.fromRGB(255, 220, 170))
	local spot = hidden(st, "StageLight", V(stage.X, club.height - 2, stage.Z))
	spotLight(spot, Color3.fromRGB(255, 206, 160), 54, 40, 4.5, Enum.NormalId.Bottom)

	-- CO2 jets around the stage: they fire on the big moment of a show-off.
	for i = 1, 4 do
		local a = rad(45 + (i - 1) * 90)
		local base = V(stage.X + math.cos(a) * (r + 2.4), y, stage.Z + math.sin(a) * (r + 2.4))
		local nozzle = k.pole(st, "Co2Jet", 1.6, 1.3, base, C.metalDark, M.Metal)
		decor(nozzle, true)
		tag(nozzle, "Co2Jet")
		decor(k.pole(st, "Co2Rim", 0.2, 1.5, base + V(0, 1.6, 0), GOLD, M.Metal))
		local jet = Instance.new("ParticleEmitter")
		jet.Name = "Jet"
		jet.Enabled = false
		jet.Texture = "rbxasset://textures/particles/smoke_main.dds"
		jet.Color = ColorSequence.new(Color3.fromRGB(240, 246, 255))
		jet.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(0.4, 2.6), NumberSequenceKeypoint.new(1, 4.4) })
		jet.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(0.6, 0.72), NumberSequenceKeypoint.new(1, 1) })
		jet.Lifetime = NumberRange.new(0.7, 1.2)
		jet.Speed = NumberRange.new(46, 64)
		jet.Drag = 2.2
		jet.SpreadAngle = Vector2.new(3, 3)
		jet.EmissionDirection = Enum.NormalId.Right -- the pole's axis is its X: straight up
		jet.Rotation = NumberRange.new(0, 360)
		jet.LightEmission = 0.35
		jet.LightInfluence = 0.3
		jet.Parent = nozzle
	end
end

local function buildDanceFloor(f)
	local df = folder(f, "DanceFloor")
	local tile = club.tileSize
	local w, d = club.tilesX * tile, club.tilesZ * tile
	local z0 = club.floorLocalZ
	local y = club.floorY

	k.block(df, "FloorFrame", V(w + 4, 0.3, d + 4), V(0, y + 0.15, z0), Color3.fromRGB(10, 10, 16), M.SmoothPlastic)
	for _, edge in { { V(w + 4.4, 0.34, 0.3), V(0, y + 0.17, z0 + d / 2 + 2.1) }, { V(w + 4.4, 0.34, 0.3), V(0, y + 0.17, z0 - d / 2 - 2.1) }, { V(0.3, 0.34, d + 4.4), V(w / 2 + 2.1, y + 0.17, z0) }, { V(0.3, 0.34, d + 4.4), V(-w / 2 - 2.1, y + 0.17, z0) } } do
		decor(k.block(df, "FloorEdge", edge[1], edge[2], dim(GOLD_NEON, 0.3), M.Neon))
	end
	local tiles = folder(df, "DanceTiles")
	for ix = 1, club.tilesX do
		for iz = 1, club.tilesZ do
			local x = (ix - (club.tilesX + 1) / 2) * tile
			local z = z0 + (iz - (club.tilesZ + 1) / 2) * tile
			local t = k.block(tiles, "Tile", V(tile - 0.35, 0.1, tile - 0.35), V(x, y + 0.33, z), PALETTE[(ix + iz) % #PALETTE + 1], M.Neon)
			decor(t)
			t:SetAttribute("Ix", ix)
			t:SetAttribute("Iz", iz)
			tag(t, "DanceTile")
		end
	end
	local glow = hidden(df, "FloorGlow", V(0, y + 3, z0), V(w, 1, d))
	tag(glow, "FloorGlow")
	pointLight(glow, C.pink, 52, 1.5)

	-- Mirror ball over the middle of the floor.
	local ballPos = V(0, 31, z0)
	decor(k.strut(df, "MirrorCable", V(0, club.height, z0), ballPos + V(0, 3, 0), 0.14, C.black, M.Metal))
	local mirror = k.ball(df, "MirrorBall", 6, ballPos, Color3.fromRGB(215, 220, 235), M.Metal)
	decor(mirror, true)
	mirror.Reflectance = 0.55
	tag(mirror, "DiscoBall")
	local colors = { C.white, C.pink, C.cyan, C.gold, C.purple, C.white }
	for i = 1, 6 do
		local holder = hidden(df, "DiscoLight", ballPos, V(0.4, 0.4, 0.4))
		holder:SetAttribute("Index", i)
		tag(holder, "DiscoLight")
		spotLight(holder, colors[i], 60, 13, 6, Enum.NormalId.Front)
	end

	-- Confetti (only on a show-off's big moment) and a little haze so the beams have something
	-- to cut through.
	local confetti = hidden(df, "ConfettiSource", V(0, club.height - 4, z0 + 10), V(w, 1, d + 20))
	tag(confetti, "ConfettiSource")
	for _, color in { GOLD_NEON, C.white, C.pink, C.cyan } do
		local e = Instance.new("ParticleEmitter")
		e.Name = "Confetti"
		e.Texture = "rbxasset://textures/particles/SquareParticle.png"
		e.Color = ColorSequence.new(color)
		e.Size = NumberSequence.new(0.34)
		e.Lifetime = NumberRange.new(6, 9)
		e.Rate = 0
		e.Speed = NumberRange.new(3, 7)
		e.SpreadAngle = Vector2.new(40, 40)
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Acceleration = Vector3.new(0, -2, 0)
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-220, 220)
		e.LightEmission = 0.5
		e.LightInfluence = 0
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.85, 0), NumberSequenceKeypoint.new(1, 1) })
		e.Parent = confetti
	end
	local haze = hidden(df, "Haze", V(0, y + 4, z0 + 6), V(w + 10, 1, d + 30))
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "Haze"
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(150, 130, 200))
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 9), NumberSequenceKeypoint.new(1, 18) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.93), NumberSequenceKeypoint.new(0.7, 0.94), NumberSequenceKeypoint.new(1, 1) })
	smoke.Lifetime = NumberRange.new(7, 11)
	smoke.Rate = 2.5
	smoke.Speed = NumberRange.new(0.4, 1.2)
	smoke.SpreadAngle = Vector2.new(180, 180)
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.RotSpeed = NumberRange.new(-6, 6)
	smoke.LightEmission = 0.25
	smoke.LightInfluence = 0.6
	smoke.Parent = haze
end

local function buildColumnsAndWalls(f)
	local arch = folder(f, "Architecture")
	local hx = club.halfX
	local y = club.floorY
	local top = club.height
	local index = 0
	for _, z in { -22, -48, -74, -100 } do
		for _, side in { -1, 1 } do
			index += 1
			k.block(arch, "Column", V(3, top - y, 3), V(side * 36, y + (top - y) / 2, z), Color3.fromRGB(28, 28, 38), M.SmoothPlastic)
			decor(k.block(arch, "ColumnBase", V(4, 1, 4), V(side * 36, y + 0.5, z), GOLD, M.Metal), true)
			decor(k.block(arch, "ColumnCap", V(4, 1, 4), V(side * 36, top - 0.5, z), GOLD, M.Metal))
			for _, face in { V(-side * 1.56, 0, 0), V(0, 0, 1.56) } do
				local led = k.block(arch, "ColumnLed", face.X ~= 0 and V(0.2, top - y - 3, 0.6) or V(0.6, top - y - 3, 0.2), V(side * 36, y + (top - y) / 2, z) + face, C.magenta, M.Neon)
				decor(led)
				tag(led, "VenueGlow")
				led:SetAttribute("Index", index)
			end
		end
	end
	-- Lines of light along the side walls and around the lobby.
	local wallIndex = 30
	for _, side in { -1, 1 } do
		for _, wy in { 15, 31 } do
			wallIndex += 1
			local line = k.block(arch, "WallLed", V(0.25, 0.4, club.depth - 8), V(side * (hx - 0.14), wy, -club.depth / 2 - 1), C.cyan, M.Neon)
			decor(line)
			tag(line, "VenueGlow")
			line:SetAttribute("Index", wallIndex)
		end
	end
	-- A line of light where the walls meet the floor, so the room has edges in the dark.
	for i, side in { -1, 1 } do
		local base = k.block(arch, "WallBaseLed", V(0.25, 0.3, club.depth - 8), V(side * (hx - 0.14), y + 0.35, -club.depth / 2 - 1), C.magenta, M.Neon)
		decor(base)
		tag(base, "VenueGlow")
		base:SetAttribute("Index", 80 + i)
	end

	-- House rule above the door, on the inside. Nobody will be following it for long.
	local rule = k.block(arch, "HouseRule", V(42, 7, 0.5), V(0, club.floorY + club.portalHeight + 8.5, -club.wall - 0.3), C.black, M.SmoothPlastic)
	decor(rule)
	tag(rule, "PartySign")
	rule:SetAttribute("SignNormal", "NO HUSSING INDOORS")
	rule:SetAttribute("SignLocked", "HUSS  HUSS  HUSS")
	rule:SetAttribute("SignColor", C.pink)
	textSign(rule, Enum.NormalId.Front, "NO HUSSING INDOORS", C.pink, { font = Enum.Font.Bangers, brightness = 2.4, stroke = Color3.fromRGB(110, 10, 60), strokeThickness = 3, pps = 18 })
	for _, ry in { 3.9, -3.9 } do
		decor(k.block(arch, "HouseRuleTube", V(42.6, 0.3, 0.6), V(0, club.floorY + club.portalHeight + 8.5 + ry, -club.wall - 0.3), C.pink, M.Neon))
	end

	-- Coat check in the front-left corner.
	local coat = folder(arch, "CoatCheck")
	k.block(coat, "Counter", V(12, 4, 3), V(-46, y + 2, -15), C.wood, M.WoodPlanks)
	k.block(coat, "CounterTop", V(12.6, 0.4, 3.6), V(-46, y + 4.2, -15), Color3.fromRGB(40, 30, 36), M.Marble)
	decor(k.block(coat, "Rail", V(12, 0.3, 0.3), V(-46, y + 9, -8), C.metal, M.Metal))
	for i = 1, 6 do
		decor(k.block(coat, "Coat", V(1.5, rng:NextNumber(3.6, 5), 0.8), V(-52.4 + i * 1.8, y + 6.6, -8), ({ Color3.fromRGB(40, 44, 70), Color3.fromRGB(110, 40, 50), Color3.fromRGB(190, 170, 130), Color3.fromRGB(26, 26, 30) })[i % 4 + 1], M.Fabric), true)
	end
	local coatSign = k.block(coat, "CoatSign", V(0.3, 2.2, 10), V(-hx + 0.3, y + 12.4, -11), C.black, M.SmoothPlastic)
	decor(coatSign)
	textSign(coatSign, Enum.NormalId.Right, "COAT CHECK", C.cyan, { font = Enum.Font.Bangers, brightness = 2, pps = 26 })
	local coatLight = hidden(coat, "CoatLight", V(-46, y + 8, -12))
	pointLight(coatLight, Color3.fromRGB(255, 220, 170), 20, 0.9)

	-- The lobby is the first thing you see walking in: a pool of warm pink light under the house rule.
	pointLight(hidden(arch, "LobbyLight", V(0, y + 15, -15)), Color3.fromRGB(255, 130, 200), 48, 1.25)
	pointLight(hidden(arch, "LobbyLightLeft", V(-34, y + 10, -14)), Color3.fromRGB(150, 110, 255), 34, 0.9)

	-- Photo wall in the front-right corner: everyone who gets in wants proof.
	local photo = folder(arch, "PhotoWall")
	local wallBoard = k.block(photo, "Backdrop", V(0.4, 11, 18), V(hx - 0.5, y + 6.5, -15), Color3.fromRGB(10, 10, 16), M.SmoothPlastic)
	decor(wallBoard)
	local grid = Instance.new("SurfaceGui")
	grid.Name = "Logos"
	grid.Face = Enum.NormalId.Left
	grid.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	grid.PixelsPerStud = 20
	grid.LightInfluence = 0
	grid.Brightness = 1.25
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromScale(0.25, 0.2)
	layout.CellPadding = UDim2.new()
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	for i = 1, 20 do
		local row = (i - 1) // 4
		local logo = Instance.new("TextLabel")
		logo.BackgroundTransparency = 1
		logo.Font = Enum.Font.Bangers
		logo.TextScaled = true
		logo.LayoutOrder = i
		logo.Text = (i + row) % 2 == 0 and "OVERTIME" or "🏀"
		logo.TextColor3 = (i + row) % 2 == 0 and GOLD_NEON or C.white
		logo.Parent = grid
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0.1, 0)
		pad.PaddingRight = UDim.new(0.1, 0)
		pad.PaddingTop = UDim.new(0.18, 0)
		pad.PaddingBottom = UDim.new(0.18, 0)
		pad.Parent = logo
	end
	grid.Parent = wallBoard
	for _, edge in { { V(0.5, 0.3, 18.4), V(hx - 0.5, y + 12.1, -15) }, { V(0.5, 0.3, 18.4), V(hx - 0.5, y + 0.9, -15) } } do
		decor(k.block(photo, "BackdropTrim", edge[1], edge[2], GOLD_NEON, M.Neon))
	end
	local rug = k.block(photo, "PhotoRug", V(9, 0.1, 16), V(hx - 6, y + 0.05, -15), C.carpet, M.Fabric)
	decor(rug)
	for _, dz in { -9.5, 9.5 } do -- light stands aimed at the wall
		local base = V(hx - 12.5, y, -15 + dz)
		k.pole(photo, "LightStand", 9, 0.35, base, C.metalDark, M.Metal)
		decor(k.disc(photo, "LightStandFoot", 0.2, 2.2, base + V(0, 0.1, 0), C.metalDark, M.Metal))
		local headCF = CFrame.lookAt(base + V(0, 9.4, 0), V(hx - 0.5, y + 5, -15 + dz * 0.3))
		local head = k.newPart(photo, "LightHead", V(2.2, 1.6, 0.8), headCF, C.metalDark, M.Metal)
		decor(head)
		decor(k.newPart(photo, "LightFace", V(1.9, 1.3, 0.15), headCF * CFrame.new(0, 0, -0.45), dim(Color3.fromRGB(255, 244, 220), 0.3), M.Neon))
		spotLight(head, Color3.fromRGB(255, 240, 215), 30, 75, 4, Enum.NormalId.Front)
	end
	-- Standing tables around the lobby.
	for i, spot in { V(-24, y, -24), V(-30, y, -9), V(25, y, -25), V(-17, y, -16) } do
		k.pole(photo, "HighTableLeg", 4.2, 0.4, spot, C.metalDark, M.Metal)
		decor(k.disc(photo, "HighTableFoot", 0.2, 2, spot + V(0, 0.1, 0), C.metalDark, M.Metal))
		decor(k.disc(photo, "HighTableTop", 0.3, 3.2, spot + V(0, 4.35, 0), Color3.fromRGB(26, 26, 36), M.SmoothPlastic), true)
		local rim = k.disc(photo, "HighTableGlow", 0.08, 3.4, spot + V(0, 4.16, 0), PALETTE[i], M.Neon)
		decor(rim)
		tag(rim, "VenueGlow")
		rim:SetAttribute("Index", 70 + i)
		decor(k.pole(photo, "Glass", 0.7, 0.4, spot + V(0.6, 4.5, 0.3), dim(PALETTE[(i % #PALETTE) + 1], 0.2), M.Neon))
		decor(k.pole(photo, "Glass", 0.7, 0.4, spot + V(-0.5, 4.5, -0.4), dim(PALETTE[((i + 2) % #PALETTE) + 1], 0.2), M.Neon))
	end

	-- Stage door: frame, exit sign inside.
	local doorZ = club.stageDoorZ
	for _, dz in { -4.3, 4.3 } do
		decor(k.block(arch, "StageDoorFrame", V(club.wall + 0.6, 12.6, 0.6), V(hx + club.wall / 2, y + 6.3, doorZ + dz), GOLD, M.Metal), true)
	end
	decor(k.block(arch, "StageDoorFrame", V(club.wall + 0.6, 0.6, 9.2), V(hx + club.wall / 2, y + 12.6, doorZ), GOLD, M.Metal), true)
	local exit = k.block(arch, "ExitSign", V(0.3, 1.8, 7), V(hx - 0.3, y + 14.6, doorZ), C.black, M.SmoothPlastic)
	decor(exit)
	textSign(exit, Enum.NormalId.Left, "ALLEY COURT", C.lime, { font = Enum.Font.GothamBlack, brightness = 2, pps = 30 })
end

local function buildBar(f)
	local bar = folder(f, "OxygenBar")
	local hx = club.halfX
	local y = club.floorY
	local centerZ = -76
	local length = 46

	k.block(bar, "Shelf", V(2, 14, length), V(-hx + 1.2, y + 7, centerZ), Color3.fromRGB(30, 24, 36), M.Wood)
	local backlight = k.block(bar, "Backlight", V(0.2, 11, length - 2), V(-hx + 2.3, y + 8, centerZ), dim(C.cyan, 0.82), M.Neon)
	decor(backlight)
	for row = 0, 2 do
		decor(k.block(bar, "ShelfBoard", V(2.4, 0.3, length - 1), V(-hx + 3.2, y + 4.6 + row * 3.4, centerZ), C.wood, M.Wood), true)
		for i = 0, 11 do
			local bottle = k.pole(bar, "Bottle", rng:NextNumber(1.4, 2.2), 0.7, V(-hx + 3.3, y + 4.75 + row * 3.4, centerZ - length / 2 + 3 + i * 3.6 + rng:NextNumber(-0.4, 0.4)), PALETTE[rng:NextInteger(1, #PALETTE)], M.Neon)
			decor(bottle)
			bottle.Transparency = 0.15
		end
	end
	k.block(bar, "Counter", V(4, 4.2, length), V(-44, y + 2.1, centerZ), Color3.fromRGB(26, 26, 36), M.SmoothPlastic)
	local counterTop = k.block(bar, "CounterTop", V(5, 0.4, length + 1), V(-44, y + 4.4, centerZ), Color3.fromRGB(40, 30, 36), M.Marble)
	counterTop.Reflectance = 0.12
	local glow = k.block(bar, "CounterGlow", V(0.2, 3, length - 1), V(-41.9, y + 2, centerZ), dim(C.cyan, 0.2), M.Neon)
	decor(glow)
	tag(glow, "VenueGlow")
	glow:SetAttribute("Index", 41)
	for i = 0, 5 do
		local sz = centerZ - length / 2 + 5 + i * 7.2
		k.pole(bar, "StoolLeg", 2.8, 0.4, V(-39.4, y, sz), C.metal, M.Metal)
		decor(k.disc(bar, "StoolSeat", 0.5, 2.3, V(-39.4, y + 3, sz), GOLD, M.Metal), true)
	end
	-- Oxygen tanks instead of beer taps.
	for i = 0, 2 do
		local tz = centerZ - 12 + i * 12
		decor(k.pole(bar, "OxygenTank", 3, 1.3, V(-44, y + 4.6, tz), Color3.fromRGB(210, 230, 240), M.Metal), true)
		decor(k.ball(bar, "TankCap", 1.3, V(-44, y + 7.6, tz), Color3.fromRGB(210, 230, 240), M.Metal))
		decor(k.block(bar, "TankBand", V(1.36, 0.5, 1.36), V(-44, y + 6, tz), C.cyan, M.Neon))
	end
	local sign = k.block(bar, "BarSign", V(0.5, 5, 22), V(-hx + 0.4, y + 21, -61), C.black, M.SmoothPlastic)
	decor(sign)
	textSign(sign, Enum.NormalId.Right, "OXYGEN BAR", C.cyan, { font = Enum.Font.Bangers, brightness = 2.6, pps = 20, stroke = Color3.fromRGB(10, 70, 110), strokeThickness = 3 })
	pointLight(hidden(bar, "BarLight", V(-42, y + 9, centerZ)), C.cyan, 38, 1.2)
end

local function buildVip(f)
	local vip = folder(f, "Vip")
	local hx = club.halfX
	local y = club.floorY
	local top = club.vipY
	local centerZ = -79
	local length = 52
	local velvet = Color3.fromRGB(70, 24, 90)

	k.block(vip, "Platform", V(18, top - y, length), V(47, y + (top - y) / 2, centerZ), Color3.fromRGB(26, 22, 34), M.SmoothPlastic)
	k.block(vip, "Step", V(3, (top - y) / 2, 16), V(36.5, y + (top - y) / 4, centerZ), Color3.fromRGB(26, 22, 34), M.SmoothPlastic)
	local edge = k.block(vip, "PlatformEdge", V(0.25, 0.4, length), V(37.95, top - 0.3, centerZ), GOLD_NEON, M.Neon)
	decor(edge)
	tag(edge, "VenueGlow")
	edge:SetAttribute("Index", 50)
	for _, dz in { -17.5, 17.5 } do -- glass rail either side of the steps
		local glass = k.block(vip, "Rail", V(0.3, 3.2, 17), V(38.2, top + 1.6, centerZ + dz), C.cyan, M.Glass)
		glass.Transparency = 0.65
		decor(k.block(vip, "RailTop", V(0.5, 0.25, 17), V(38.2, top + 3.3, centerZ + dz), GOLD, M.Metal))
	end
	-- Three booths against the wall.
	for booth = 1, 3 do
		local z = -62 - (booth - 1) * 18
		k.block(vip, "SofaSeat", V(5, 1.6, 12), V(52.6, top + 0.8, z), velvet, M.Fabric)
		k.block(vip, "SofaBack", V(1.2, 4.4, 12), V(55.3, top + 2.2, z), velvet, M.Fabric)
		for _, dz in { -6.4, 6.4 } do
			k.block(vip, "SofaArm", V(5, 2.8, 0.9), V(52.6, top + 1.4, z + dz), velvet, M.Fabric)
		end
		decor(k.block(vip, "SofaPiping", V(1.3, 0.25, 12.1), V(55.3, top + 4.5, z), GOLD, M.Metal))
		-- Table with a sparkler bottle.
		k.pole(vip, "TableLeg", 1.8, 0.6, V(46.4, top, z), C.metalDark, M.Metal)
		local table_ = k.disc(vip, "TableTop", 0.3, 4.4, V(46.4, top + 1.95, z), dim(C.pink, 0.25), M.Neon)
		decor(table_)
		local bottle = k.pole(vip, "SparklerBottle", 1.8, 0.6, V(46.4, top + 2.1, z), dim(GOLD_NEON, 0.2), M.Neon)
		decor(bottle)
		local sparks = Instance.new("ParticleEmitter")
		sparks.Name = "Sparkler"
		sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparks.Color = ColorSequence.new(Color3.fromRGB(255, 240, 190))
		sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0.1) })
		sparks.Lifetime = NumberRange.new(0.3, 0.6)
		sparks.Rate = 14
		sparks.Speed = NumberRange.new(5, 9)
		sparks.SpreadAngle = Vector2.new(24, 24)
		sparks.EmissionDirection = Enum.NormalId.Right
		sparks.LightEmission = 1
		sparks.LightInfluence = 0
		sparks.Parent = bottle
		pointLight(bottle, Color3.fromRGB(255, 220, 160), 12, 1)
	end
	local sign = k.block(vip, "VipSign", V(0.5, 6, 16), V(hx - 0.4, y + 21, -61), C.black, M.SmoothPlastic)
	decor(sign)
	textSign(sign, Enum.NormalId.Left, "V I P", GOLD_NEON, { font = Enum.Font.Bangers, brightness = 2.6, pps = 20, stroke = Color3.fromRGB(120, 60, 0), strokeThickness = 3 })
	pointLight(hidden(vip, "VipLight", V(46, y + 12, centerZ)), C.magenta, 36, 1)
end

local function buildDj(f)
	local dj = folder(f, "Dj")
	local y = club.floorY
	local top = club.djLocal.Y
	local frontZ = -111
	local backZ = -club.depth

	k.block(dj, "DjPlatform", V(48, top - y, frontZ - backZ), V(0, y + (top - y) / 2, (frontZ + backZ) / 2), Color3.fromRGB(20, 20, 30), M.SmoothPlastic)
	for i, glowY in { top - 0.2, y + 0.4 } do
		local trim = k.block(dj, "DjTrim", V(48, 0.3, 0.3), V(0, glowY, frontZ + 0.12), i == 1 and C.magenta or C.cyan, M.Neon)
		decor(trim)
		tag(trim, "VenueGlow")
		trim:SetAttribute("Index", 60 + i)
	end
	k.block(dj, "DjDesk", V(16, 3.4, 3.4), V(0, top + 1.7, -112.9), C.black, M.SmoothPlastic)
	for i = 1, 12 do
		local bar = k.block(dj, "EqBar", V(0.95, 1.4, 0.2), V(-6.9 + (i - 1) * 1.25, top + 1.2, -111.1), PALETTE[i % #PALETTE + 1], M.Neon)
		decor(bar)
		bar:SetAttribute("Index", i)
		bar:SetAttribute("BaseY", top + 0.4)
		tag(bar, "EqBar")
	end
	for _, side in { -1, 1 } do
		decor(k.disc(dj, "Deck", 0.2, 2.8, V(side * 4.2, top + 3.5, -112.9), Color3.fromRGB(40, 40, 52), M.Metal), true)
		decor(k.disc(dj, "Platter", 0.06, 2.3, V(side * 4.2, top + 3.64, -112.9), C.black, M.SmoothPlastic))
		local sx = side * 31
		k.block(dj, "Speaker", V(8, 17, 6), V(sx, y + 8.5, -119), Color3.fromRGB(14, 14, 20), M.SmoothPlastic)
		for i, cy in { y + 4.6, y + 11.6 } do
			local cone = k.newPart(dj, "SpeakerCone", V(0.5, 5, 5), CFrame.new(sx, cy, -115.9) * CFrame.Angles(0, rad(90), 0), Color3.fromRGB(46, 46, 58), M.SmoothPlastic)
			cone.Shape = Enum.PartType.Cylinder
			decor(cone)
			cone:SetAttribute("Phase", i)
			tag(cone, "SpeakerCone")
			local cap = k.newPart(dj, "SpeakerCap", V(0.6, 1.8, 1.8), CFrame.new(sx, cy, -115.8) * CFrame.Angles(0, rad(90), 0), C.black, M.SmoothPlastic)
			cap.Shape = Enum.PartType.Cylinder
			decor(cap)
		end
		decor(k.block(dj, "SpeakerTrim", V(8.2, 0.25, 0.25), V(sx, y + 17.1, -115.9), GOLD_NEON, M.Neon))
	end

	-- The LED wall. The client draws on it (visualiser, and the performer's name during a show).
	local wall = k.block(dj, "LedWall", V(76, 30, 0.6), V(0, top + 19.5, backZ + 0.5), Color3.fromRGB(8, 8, 14), M.SmoothPlastic)
	decor(wall)
	tag(wall, "LedWall")
	for _, edge in { { V(77, 0.5, 0.8), V(0, top + 34.75, backZ + 0.5) }, { V(77, 0.5, 0.8), V(0, top + 4.25, backZ + 0.5) }, { V(0.5, 31, 0.8), V(38.25, top + 19.5, backZ + 0.5) }, { V(0.5, 31, 0.8), V(-38.25, top + 19.5, backZ + 0.5) } } do
		decor(k.block(dj, "LedWallFrame", edge[1], edge[2], GOLD, M.Metal))
	end
	pointLight(hidden(dj, "WallLight", V(0, top + 16, backZ + 12)), C.purple, 46, 1.1)
end

local function buildRig(f)
	local rig = folder(f, "Rig")
	local trussY = club.height - 6
	local floorZ = club.floorLocalZ

	for _, side in { -1, 1 } do
		k.block(rig, "Truss", V(1.4, 1.4, 70), V(side * 22, trussY, floorZ - 2), C.metal, M.DiamondPlate)
	end
	for _, z in { floorZ + 32.3, floorZ - 36.3 } do
		k.block(rig, "Truss", V(45.4, 1.4, 1.4), V(0, trussY, z), C.metal, M.DiamondPlate)
		for _, side in { -1, 1 } do
			decor(k.block(rig, "TrussHanger", V(0.3, club.height - trussY, 0.3), V(side * 22, (trussY + club.height) / 2, z), C.metalDark, M.Metal))
		end
	end
	-- Moving heads that sweep the floor.
	local index = 0
	for _, z in { floorZ + 24, floorZ + 6, floorZ - 12, floorZ - 30 } do
		for _, side in { -1, 1 } do
			index += 1
			local origin = club.cframe:PointToWorldSpace(V(side * 22, trussY - 1.2, z))
			local target = club.cframe:PointToWorldSpace(V(side * 8, 0, z + 4))
			local aim = CFrame.lookAt(origin, target)
			local fixture = BuildKit.world.newPart(rig, "PartySpot", V(1.5, 1.5, 2.2), aim, C.black, M.Metal)
			decor(fixture)
			fixture:SetAttribute("Index", index)
			tag(fixture, "PartySpot")
			spotLight(fixture, PALETTE[(index - 1) % #PALETTE + 1], 70, 24, 3.5, Enum.NormalId.Front)
			local cone = BuildKit.beam(fixture, V(0, 0, -44), 1, 10, PALETTE[(index - 1) % #PALETTE + 1], 0.84)
			cone.Name = "Cone"
			local lens = BuildKit.world.newPart(rig, "SpotLens", V(1.1, 1.1, 0.2), aim * CFrame.new(0, 0, -1.15), PALETTE[(index - 1) % #PALETTE + 1], M.Neon)
			decor(lens)
			lens:SetAttribute("Index", index)
			tag(lens, "PartySpotLens")
		end
	end
	-- Lasers from the back truss, fanning out over the crowd towards the door.
	for i = 1, 6 do
		local x = -17.5 + (i - 1) * 7
		local emitter = k.block(rig, "Laser", V(0.9, 0.9, 1.4), V(x, trussY - 1.1, floorZ - 36.3), C.black, M.Metal)
		decor(emitter)
		emitter:SetAttribute("Index", i)
		tag(emitter, "Laser")
		local ray = BuildKit.beam(emitter, V(0, 0, -120), 0.32, 0.32, i % 2 == 0 and C.lime or C.magenta, 0.15)
		ray.Name = "Ray"
		ray.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.8, 0.45), NumberSequenceKeypoint.new(1, 1) })
	end
end

-- The alley court ---------------------------------------------------------------------------------
local function buildAlley(f)
	local al = folder(f, "AlleyCourt")
	local cx, cz = club.alleyCenterLocal.X, club.alleyCenterLocal.Z
	local halfX, halfZ = club.alleyHalfX, club.alleyHalfZ
	local wallX = club.halfX + club.wall -- the club's outer wall
	local top = club.alleySurfaceY
	local y = top + 0.02
	local L = C.line
	local fenceColor = Color3.fromRGB(110, 114, 124)

	-- The lane in from the boulevard, then the court.
	k.block(al, "Lane", V(19.4, top, 12), V(wallX + 9.7, top / 2, -6), C.asphalt, M.Asphalt)
	k.block(al, "Surface", V(halfX * 2 + 6, top, halfZ * 2 + 4), V(wallX + halfX + 3, top / 2, cz), C.asphalt, M.Asphalt)

	local hoopZ = cz - halfZ + 4.4
	local backZ = cz - halfZ
	-- Painted key and arc, faded.
	local key = k.block(al, "Key", V(16, 0.03, 17), V(cx, top + 0.012, backZ + 8.5), C.courtKey, M.SmoothPlastic)
	decor(key)
	key.Transparency = 0.3
	k.groundLine(al, V(cx - 8, 0, backZ), V(cx - 8, 0, backZ + 17), 0.4, L, y)
	k.groundLine(al, V(cx + 8, 0, backZ), V(cx + 8, 0, backZ + 17), 0.4, L, y)
	k.groundLine(al, V(cx - 8, 0, backZ + 17), V(cx + 8, 0, backZ + 17), 0.4, L, y)
	local previous
	for i = 0, 22 do
		local a = rad(-66 + 132 * i / 22)
		local point = V(cx + math.sin(a) * 21, 0, hoopZ + math.cos(a) * 21)
		if previous then
			k.groundLine(al, previous, point, 0.5, L, y)
		end
		previous = point
	end
	-- Cracks and a puddle.
	for _ = 1, 6 do
		local point = V(cx + rng:NextNumber(-halfX + 4, halfX - 4), 0, cz + rng:NextNumber(-halfZ + 6, halfZ - 4))
		local heading = rng:NextNumber(0, math.pi * 2)
		for _ = 1, rng:NextInteger(3, 5) do
			heading += rng:NextNumber(-0.9, 0.9)
			local nextPoint = point + V(math.cos(heading), 0, math.sin(heading)) * rng:NextNumber(1.5, 3.4)
			k.groundLine(al, point, nextPoint, 0.12, Color3.fromRGB(18, 18, 22), y - 0.005)
			point = nextPoint
		end
	end
	local puddle = k.disc(al, "Puddle", 0.04, 7, V(cx + 9, top + 0.02, cz + 9), Color3.fromRGB(30, 40, 70), M.Glass)
	decor(puddle)
	puddle.Reflectance = 0.45
	puddle.Transparency = 0.25

	-- Hoop on a pole at the far end.
	local rimY = 10.5
	k.pole(al, "HoopPole", 13.5, 0.9, V(cx, 0, backZ + 0.6), C.metalDark, M.Metal)
	k.strut(al, "HoopArm", V(cx, 13.2, backZ + 0.6), V(cx, 12.6, hoopZ - 1.3), 0.7, C.metalDark, M.Metal)
	local board = k.block(al, "Backboard", V(7.2, 4.6, 0.3), V(cx, rimY + 1.9, hoopZ - 1.25), Color3.fromRGB(225, 228, 235), M.SmoothPlastic)
	board.Transparency = 0.12
	for _, s in {
		{ V(2.4, 0.14, 0.06), V(cx, rimY + 2.0, hoopZ - 1.07) },
		{ V(2.4, 0.14, 0.06), V(cx, rimY + 0.35, hoopZ - 1.07) },
		{ V(0.14, 1.79, 0.06), V(cx - 1.13, rimY + 1.18, hoopZ - 1.07) },
		{ V(0.14, 1.79, 0.06), V(cx + 1.13, rimY + 1.18, hoopZ - 1.07) },
	} do
		decor(k.block(al, "BoardMark", s[1], s[2], C.orange, M.SmoothPlastic))
	end
	local rimCenter = V(cx, rimY, hoopZ)
	local segments = 14
	for i = 1, segments do
		local a0 = (i - 1) / segments * math.pi * 2
		local a1 = i / segments * math.pi * 2
		local p0 = rimCenter + V(math.cos(a0), 0, math.sin(a0)) * 0.95
		local p1 = rimCenter + V(math.cos(a1), 0, math.sin(a1)) * 0.95
		decor(k.strut(al, "Rim", p0, p1, 0.16, C.orange, M.Metal), true)
		if i % 2 == 0 then -- a chain net: this is not the nice part of town
			local low = rimCenter + V(math.cos(a0 + 0.3) * 0.55, -1.7, math.sin(a0 + 0.3) * 0.55)
			decor(k.strut(al, "Net", p0, low, 0.06, Color3.fromRGB(150, 154, 164), M.Metal))
			local low2 = rimCenter + V(math.cos(a0 - 0.3) * 0.55, -1.7, math.sin(a0 - 0.3) * 0.55)
			decor(k.strut(al, "Net", p0, low2, 0.06, Color3.fromRGB(150, 154, 164), M.Metal))
		end
	end
	decor(k.strut(al, "RimMount", V(cx, rimY, hoopZ - 0.95), V(cx, rimY, hoopZ - 1.2), 0.3, C.orange, M.Metal))

	-- One working lamp.
	local lampBase = V(cx + halfX + 1.5, 0, cz + 6)
	k.pole(al, "AlleyLampPole", 24, 0.9, lampBase, C.metal, M.Metal)
	k.strut(al, "AlleyLampArm", lampBase + V(0, 23.5, 0), lampBase + V(-10, 24.6, 0), 0.6, C.metal, M.Metal)
	local lamp = k.block(al, "AlleyLamp", V(3.4, 0.5, 1.8), lampBase + V(-11, 24.4, 0), C.sodium, M.Neon)
	decor(lamp)
	BuildKit.tag(lamp, "Flicker")
	lamp:SetAttribute("FlickerStyle", "rare")
	spotLight(lamp, C.sodium, 58, 104, 5, Enum.NormalId.Bottom, true)
	pointLight(lamp, C.sodium, 22, 0.8)

	-- Fence on the two open sides (the club and the hotel close the others).
	local function fenceRun(a: Vector3, b: Vector3)
		local length = (b - a).Magnitude
		local posts = math.max(1, math.floor(length / 10 + 0.5))
		for i = 0, posts do
			k.pole(al, "FencePost", 12, 0.35, a:Lerp(b, i / posts), fenceColor, M.Metal)
		end
		k.strut(al, "FenceRail", a + V(0, 11.8, 0), b + V(0, 11.8, 0), 0.25, fenceColor, M.Metal)
		k.strut(al, "FenceRail", a + V(0, 0.6, 0), b + V(0, 0.6, 0), 0.25, fenceColor, M.Metal)
		local mesh = k.newPart(al, "FenceMesh", V(0.12, 11.2, length), CFrame.lookAt((a + b) / 2 + V(0, 6.2, 0), b + V(0, 6.2, 0)), fenceColor, M.DiamondPlate)
		mesh.Transparency = 0.62
		mesh.CastShadow = false
		local blocker = k.newPart(al, "FenceBlocker", V(1, 60, length), CFrame.lookAt((a + b) / 2 + V(0, 42, 0), b + V(0, 42, 0)), C.black, M.SmoothPlastic)
		blocker.Transparency = 1
		blocker.CanQuery = false
		blocker.CastShadow = false
	end
	local farX = wallX + halfX * 2 + 6
	fenceRun(V(wallX, 0, backZ - 2), V(farX, 0, backZ - 2))
	fenceRun(V(farX, 0, backZ - 2), V(farX, 0, -12))

	-- Banner on the fence behind the hoop.
	local banner = k.block(al, "Banner", V(20, 4.4, 0.2), V(cx - 12.5, 8, backZ - 1.7), Color3.fromRGB(20, 22, 32), M.Fabric)
	decor(banner)
	textSign(banner, Enum.NormalId.Back, "TRAINING ARC: SEASON 2", Color3.fromRGB(255, 150, 60), { font = Enum.Font.Bangers, lightInfluence = 0.6, pps = 20 })

	-- Training zone: the board over the hoop and the corner marks.
	BuildKit.zoneSign(al, TrainingZones.byId.alley)
	BuildKit.zoneCorners(al, TrainingZones.byId.alley)

	-- Against the club's wall: bins, crates, the stage door, graffiti.
	local doorZ = club.stageDoorZ
	k.block(al, "Dumpster", V(4.4, 5, 9), V(wallX + 2.4, top + 2.5, -22), Color3.fromRGB(34, 74, 58), M.Metal)
	decor(k.block(al, "DumpsterLid", V(4.6, 0.4, 9.2), V(wallX + 2.4, top + 5.2, -22), Color3.fromRGB(24, 54, 42), M.Metal), true)
	k.block(al, "Crate", V(3.2, 3.2, 3.2), V(wallX + 1.9, top + 1.6, doorZ - 9), C.wood, M.WoodPlanks)
	k.block(al, "Crate", V(2.6, 2.6, 2.6), V(wallX + 1.7, top + 4.5, doorZ - 9.2), C.wood, M.WoodPlanks)
	-- A boombox someone left on a crate, playing to nobody.
	local boombox = k.block(al, "Boombox", V(1.2, 1.4, 3), V(wallX + 1.9, top + 6.5, doorZ - 9.2), Color3.fromRGB(40, 44, 56), M.SmoothPlastic)
	decor(boombox, true)
	for _, dz in { -0.8, 0.8 } do
		local cone = k.newPart(al, "BoomboxCone", V(0.2, 0.9, 0.9), CFrame.new(wallX + 2.55, top + 6.4, doorZ - 9.2 + dz), C.black, M.SmoothPlastic)
		cone.Shape = Enum.PartType.Cylinder
		decor(cone)
	end
	local doorSign = k.block(al, "StageDoorSign", V(0.3, 1.8, 7.6), V(wallX + 0.25, top + 14.6, doorZ), C.black, M.SmoothPlastic)
	decor(doorSign)
	textSign(doorSign, Enum.NormalId.Right, "STAGE DOOR", GOLD_NEON, { font = Enum.Font.Bangers, brightness = 2.2, pps = 30 })
	local bulbArm = k.block(al, "DoorLampArm", V(1.6, 0.25, 0.25), V(wallX + 0.8, top + 13.2, doorZ), C.metalDark, M.Metal)
	decor(bulbArm)
	-- (Plain plastic: a neon bulb this close to the door blooms across half the screen.)
	local bulb = k.ball(al, "DoorLamp", 0.6, V(wallX + 1.6, top + 12.8, doorZ), Color3.fromRGB(255, 232, 190), M.SmoothPlastic)
	decor(bulb)
	pointLight(bulb, Color3.fromRGB(255, 214, 150), 22, 1.3)
	-- Light spilling out of the club through the door.
	local spill = hidden(al, "DoorSpill", V(wallX + 3, top + 5, doorZ))
	pointLight(spill, C.magenta, 20, 1.1)

	local graffiti = k.block(al, "Graffiti", V(0.2, 9, 20), V(wallX + 0.12, top + 9, doorZ - 17), C.black, M.SmoothPlastic)
	decor(graffiti)
	graffiti.Transparency = 1
	textSign(graffiti, Enum.NormalId.Right, "LOCK IN", Color3.fromRGB(235, 130, 60), { font = Enum.Font.PermanentMarker, transparency = 0.25, lightInfluence = 1, pps = 16 })
	local note = k.block(al, "Notice", V(0.2, 4, 7), V(wallX + 0.12, top + 6.5, -8), Color3.fromRGB(236, 232, 220), M.SmoothPlastic)
	decor(note)
	BuildKit.linesSign(note, Enum.NormalId.Right, {
		{ text = "STAFF NOTICE", color = Color3.fromRGB(30, 26, 34), height = 0.42, font = Enum.Font.GothamBlack },
		{ text = "no hussing by the bins", color = Color3.fromRGB(30, 26, 34), height = 0.28, font = Enum.Font.GothamBold },
	}, { lightInfluence = 0.7, pps = 26 })

	-- A bench with a towel, like the one back home.
	local benchX = cx + halfX - 0.5
	k.block(al, "BenchSeat", V(2.2, 0.35, 9), V(benchX, 1.9, cz + 14), C.wood, M.WoodPlanks)
	k.block(al, "BenchBack", V(0.35, 1.6, 9), V(benchX + 1.1, 3.1, cz + 14), C.wood, M.WoodPlanks)
	for _, dz in { -3.8, 3.8 } do
		k.block(al, "BenchLeg", V(2, 1.5, 0.35), V(benchX, 1.05, cz + 14 + dz), C.metalDark, M.Metal)
	end
	decor(k.block(al, "Towel", V(1.3, 0.12, 1.8), V(benchX - 0.2, 2.14, cz + 12), C.white, M.Fabric))
	decor(k.pole(al, "WaterBottle", 1.1, 0.45, V(benchX - 0.3, 2.08, cz + 15.5), C.cyan, M.Glass))
end

-- The hotel next door closes the north side of the forecourt and the alley's mouth -------------------
local function buildHotel(f)
	local hotel = Instance.new("Model")
	hotel.Name = "Hotel"
	hotel.Parent = f
	local wallX = club.halfX + club.wall
	-- In the club's frame: x from the lane's far side, z straddling the facade line.
	local x0, x1 = wallX + 19.4, wallX + 55.4
	local z0, z1 = 14, -12
	local w, d, h = x1 - x0, z0 - z1, 56
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	local color = Color3.fromRGB(70, 60, 78)
	k.block(hotel, "Body", V(w, h, d), V(cx, h / 2, cz), color, M.Brick)
	decor(k.block(hotel, "Cornice", V(w + 1.2, 1.2, d + 1.2), V(cx, h + 0.4, cz), dim(color, 0.35), M.Concrete), true)
	decor(k.block(hotel, "Parapet", V(w + 0.4, 1.6, d + 0.4), V(cx, h + 1.7, cz), dim(color, 0.2), M.Brick), true)
	-- Windows facing the boulevard (+Z here) and the lane (-X here).
	for floor = 1, 5 do
		local wy = 9 + floor * 8.4
		for i = 1, 5 do
			local lit = rng:NextNumber() < 0.42
			local win = k.block(hotel, "Window", V(4, 5, 0.3), V(x0 + (i - 0.5) * (w / 5), wy, z0 + 0.1), lit and dim(C.warmWindow, rng:NextNumber(0.1, 0.4)) or C.glassDark, lit and M.Neon or M.SmoothPlastic)
			decor(win)
		end
		for i = 1, 3 do
			local lit = rng:NextNumber() < 0.3
			local win = k.block(hotel, "Window", V(0.3, 5, 4), V(x0 - 0.1, wy, z1 + (i - 0.5) * (d / 3)), lit and dim(C.coolWindow, rng:NextNumber(0.2, 0.5)) or C.glassDark, lit and M.Neon or M.SmoothPlastic)
			decor(win)
		end
	end
	-- Lobby front.
	local lobby = k.block(hotel, "Lobby", V(w - 8, 9, 0.3), V(cx, club.floorY + 5.4, z0 + 0.1), dim(Color3.fromRGB(255, 214, 160), 0.35), M.Neon)
	decor(lobby)
	decor(k.block(hotel, "LobbyAwning", V(w - 6, 0.5, 5), V(cx, club.floorY + 11, z0 + 2.4), Color3.fromRGB(120, 30, 50), M.Fabric), true)
	local name = k.block(hotel, "HotelName", V(w - 10, 3, 0.5), V(cx, club.floorY + 13.6, z0 + 0.4), C.black, M.SmoothPlastic)
	decor(name)
	textSign(name, Enum.NormalId.Back, "HALFTIME HOTEL", Color3.fromRGB(255, 120, 150), { font = Enum.Font.Bangers, brightness = 2, pps = 26 })
	pointLight(hidden(hotel, "LobbyLight", V(cx, club.floorY + 6, z0 + 5)), Color3.fromRGB(255, 214, 160), 24, 0.9)
	-- Blade sign on the corner by the lane.
	local blade = k.block(hotel, "BladeSign", V(0.6, 24, 4.4), V(x0 + 2.6, 36, z0 + 2.6), C.black, M.SmoothPlastic)
	decor(blade, true)
	for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
		textSign(blade, face, "H\nO\nT\nE\nL", Color3.fromRGB(255, 90, 120), { font = Enum.Font.Bangers, brightness = 2.4, pps = 20 })
	end
	decor(k.block(hotel, "BladeTube", V(0.7, 24.6, 0.3), V(x0 + 2.6, 36, z0 + 4.9), Color3.fromRGB(255, 90, 120), M.Neon))
	-- Fire escape over the lane.
	for level = 1, 4 do
		local fy = 12 + level * 8.4
		decor(k.block(hotel, "FireEscape", V(3, 0.3, 12), V(x0 - 1.6, fy, cz - 2), C.metalDark, M.DiamondPlate), true)
		decor(k.block(hotel, "FireEscapeRail", V(0.2, 3, 12), V(x0 - 3, fy + 1.6, cz - 2), C.metalDark, M.Metal))
		if level < 4 then
			decor(k.strut(hotel, "FireEscapeStair", V(x0 - 1.6, fy, cz - 7), V(x0 - 1.6, fy + 8.4, cz + 3), 0.5, C.metalDark, M.Metal))
		end
	end
end

function ClubBuilder.build(world)
	local f = folder(world, "Overtime")
	f:SetAttribute("Venue", VENUE)
	buildShell(f)
	buildFacade(f)
	buildForecourt(f)
	buildStage(f)
	buildDanceFloor(f)
	buildColumnsAndWalls(f)
	buildBar(f)
	buildVip(f)
	buildDj(f)
	buildRig(f)
	buildAlley(f)
	buildHotel(f)
	return f
end

return ClubBuilder
