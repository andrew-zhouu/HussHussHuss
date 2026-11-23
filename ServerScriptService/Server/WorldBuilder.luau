-- Builds the whole map from code at server start: the lonely court, the street and the party.
-- Nothing is stored in the place file, so the world is versioned with the source.
-- Animated bits (dance floor, lights, balloons...) are only tagged here; the client animates them.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)

local WorldBuilder = {}

local M = Enum.Material
local rad = math.rad

local COLORS = {
	asphalt = Color3.fromRGB(40, 42, 50),
	courtKey = Color3.fromRGB(34, 58, 104),
	line = Color3.fromRGB(196, 200, 208),
	concrete = Color3.fromRGB(92, 94, 104),
	curb = Color3.fromRGB(120, 122, 130),
	road = Color3.fromRGB(26, 27, 33),
	grassDark = Color3.fromRGB(22, 40, 34),
	grassParty = Color3.fromRGB(30, 78, 52),
	metal = Color3.fromRGB(66, 70, 80),
	metalDark = Color3.fromRGB(30, 32, 40),
	sodium = Color3.fromRGB(255, 190, 110),
	coldLamp = Color3.fromRGB(170, 205, 255),
	stone = Color3.fromRGB(224, 220, 212),
	hedge = Color3.fromRGB(26, 70, 44),
	wall = Color3.fromRGB(232, 226, 214),
	roof = Color3.fromRGB(46, 42, 50),
	wood = Color3.fromRGB(120, 86, 58),
	pink = Color3.fromRGB(255, 70, 170),
	magenta = Color3.fromRGB(220, 60, 255),
	cyan = Color3.fromRGB(60, 225, 255),
	gold = Color3.fromRGB(255, 205, 80),
	orange = Color3.fromRGB(255, 130, 40),
	purple = Color3.fromRGB(140, 90, 255),
	lime = Color3.fromRGB(150, 255, 110),
	black = Color3.fromRGB(14, 14, 18),
	white = Color3.fromRGB(245, 245, 250),
}
local PARTY_PALETTE = { COLORS.pink, COLORS.cyan, COLORS.gold, COLORS.purple, COLORS.orange, COLORS.lime }

local rng = Random.new(42)

-- Helpers -----------------------------------------------------------------------------------------
local function newPart(parent, name, size, cframe, color, material, className)
	local p = Instance.new(className or "Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Marks a part as pure decoration: no collisions, no queries, no shadow.
local function decor(p, keepShadow)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	if not keepShadow then
		p.CastShadow = false
	end
	return p
end

local function block(parent, name, size, position, color, material)
	return newPart(parent, name, size, CFrame.new(position), color, material)
end

-- Vertical cylinder standing on `base`.
local function pole(parent, name, height, diameter, base, color, material)
	local p = newPart(
		parent,
		name,
		Vector3.new(height, diameter, diameter),
		CFrame.new(base + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, rad(90)),
		color,
		material
	)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- Flat disc lying on the ground (cylinder axis up), centred at `center`.
local function disc(parent, name, height, diameter, center, color, material)
	local p = newPart(
		parent,
		name,
		Vector3.new(height, diameter, diameter),
		CFrame.new(center) * CFrame.Angles(0, 0, rad(90)),
		color,
		material
	)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function ball(parent, name, diameter, position, color, material)
	local p = newPart(parent, name, Vector3.new(diameter, diameter, diameter), CFrame.new(position), color, material)
	p.Shape = Enum.PartType.Ball
	return p
end

-- Thin beam between two points.
local function strut(parent, name, a, b, thickness, color, material)
	local length = (b - a).Magnitude
	if length < 0.01 then
		length = 0.01
	end
	return newPart(parent, name, Vector3.new(thickness, thickness, length), CFrame.lookAt((a + b) / 2, b), color, material)
end

-- Painted line on the ground between two points (y taken from a).
local function groundLine(parent, a, b, width, color, y)
	a = Vector3.new(a.X, y, a.Z)
	b = Vector3.new(b.X, y, b.Z)
	local p = newPart(parent, "Line", Vector3.new(width, 0.04, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), color, M.SmoothPlastic)
	return decor(p)
end

local function pointLight(parent, color, range, brightness, shadows)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = shadows or false
	l.Parent = parent
	return l
end

local function spotLight(parent, color, range, angle, brightness, face, shadows)
	local l = Instance.new("SpotLight")
	l.Color = color
	l.Range = range
	l.Angle = angle
	l.Brightness = brightness
	l.Face = face or Enum.NormalId.Front
	l.Shadows = shadows or false
	l.Parent = parent
	return l
end

local function textSign(part, face, text, color, options)
	options = options or {}
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = options.pps or 24
	gui.LightInfluence = options.lightInfluence or 0
	gui.Brightness = options.brightness or 1
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.Font = options.font or Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.TextTransparency = options.transparency or 0
	label.RichText = options.rich or false
	label.Parent = gui
	if options.stroke then
		local stroke = Instance.new("UIStroke")
		stroke.Color = options.stroke
		stroke.Thickness = options.strokeThickness or 3
		stroke.Parent = label
	end
	gui.Parent = part
	return label
end

local function tag(instance, name)
	CollectionService:AddTag(instance, name)
	return instance
end

local function folder(parent, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- Lighting ----------------------------------------------------------------------------------------
local function setupLighting()
	Lighting.ClockTime = 0.4
	Lighting.GeographicLatitude = 28
	Lighting.Brightness = 1.6
	Lighting.Ambient = Color3.fromRGB(62, 68, 102)
	Lighting.OutdoorAmbient = Color3.fromRGB(74, 84, 134)
	Lighting.ColorShift_Top = Color3.fromRGB(70, 90, 170)
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.7
	Lighting.ExposureCompensation = 0.15
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.35
	Lighting.FogEnd = 100000

	for _, child in Lighting:GetChildren() do
		if child:IsA("Sky") or child:IsA("Atmosphere") or child:IsA("PostEffect") then
			child:Destroy()
		end
	end

	local sky = Instance.new("Sky")
	sky.StarCount = 5000
	sky.MoonAngularSize = 13
	sky.SunAngularSize = 0
	sky.CelestialBodiesShown = true
	sky.Parent = Lighting

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.3
	atmosphere.Offset = 0.15
	atmosphere.Color = Color3.fromRGB(70, 72, 120)
	atmosphere.Decay = Color3.fromRGB(26, 28, 56)
	atmosphere.Glare = 0
	atmosphere.Haze = 1.4
	atmosphere.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.5
	bloom.Size = 24
	bloom.Threshold = 1.5
	bloom.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "Grade"
	cc.Contrast = 0.1
	cc.Saturation = 0.2
	cc.TintColor = Color3.fromRGB(238, 238, 255)
	cc.Parent = Lighting
end

-- Ground & street ---------------------------------------------------------------------------------
local function buildGround(world)
	local f = folder(world, "Ground")
	local ground = block(f, "Ground", Vector3.new(1100, 8, 1100), Vector3.new(0, -4, -90), COLORS.grassDark, M.Grass)
	ground.CastShadow = false

	local street = WorldSpec.Street
	block(f, "SidewalkNear", Vector3.new(460, 0.5, 8), Vector3.new(0, 0.25, street.nearSidewalkZ), COLORS.concrete, M.Concrete)
	block(f, "SidewalkFar", Vector3.new(460, 0.5, 8), Vector3.new(0, 0.25, street.farSidewalkZ), COLORS.concrete, M.Concrete)
	block(f, "Road", Vector3.new(460, 0.3, street.roadWidth), Vector3.new(0, 0.15, street.roadZ), COLORS.road, M.Asphalt)

	local y = 0.32
	for x = -220, 220, 14 do -- dashed centre line
		if math.abs(x) > 14 then
			groundLine(f, Vector3.new(x - 3.5, 0, street.roadZ), Vector3.new(x + 3.5, 0, street.roadZ), 0.5, Color3.fromRGB(200, 170, 70), y)
		end
	end
	for z = street.roadZ - 13.5, street.roadZ + 13.5, 4.5 do -- crosswalk
		local stripe = newPart(f, "Crosswalk", Vector3.new(18, 0.04, 2.2), CFrame.new(0, y, z), COLORS.line, M.SmoothPlastic)
		decor(stripe)
	end

	-- Path from the court to the crosswalk.
	block(f, "CourtPath", Vector3.new(14, 0.3, 4), Vector3.new(0, 0.15, -36.5), COLORS.concrete, M.Concrete)

	-- Street lamps (cold LED, unlike the court's old sodium lamp).
	for _, spot in { Vector3.new(-70, 0, -37.5), Vector3.new(70, 0, -37.5), Vector3.new(-128, 0, -82.5), Vector3.new(128, 0, -82.5) } do
		local dir = spot.Z > -60 and -1 or 1
		pole(f, "LampPole", 22, 0.7, spot, COLORS.metal, M.Metal)
		strut(f, "LampArm", spot + Vector3.new(0, 21.6, 0), spot + Vector3.new(0, 22.2, dir * 7), 0.5, COLORS.metal, M.Metal)
		local head = block(f, "LampHead", Vector3.new(1.6, 0.4, 3), spot + Vector3.new(0, 21.9, dir * 7.5), COLORS.coldLamp, M.Neon)
		decor(head)
		spotLight(head, COLORS.coldLamp, 46, 110, 2.2, Enum.NormalId.Bottom)
	end

	-- Parked cars: everyone drove to the party.
	local carColors = { Color3.fromRGB(190, 40, 50), Color3.fromRGB(230, 230, 235), Color3.fromRGB(40, 150, 160), Color3.fromRGB(30, 30, 36), Color3.fromRGB(240, 190, 50) }
	local carXs = { 28, 48, 68, -30, -52, -96 }
	for i, x in carXs do
		local z = street.roadZ - street.roadWidth / 2 + 3.2
		local color = carColors[(i - 1) % #carColors + 1]
		local car = Instance.new("Model")
		car.Name = "ParkedCar"
		car.Parent = f
		block(car, "Body", Vector3.new(11, 2.1, 5), Vector3.new(x, 1.75, z), color, M.SmoothPlastic)
		local cabin = block(car, "Cabin", Vector3.new(6, 1.8, 4.6), Vector3.new(x - 0.4, 3.7, z), Color3.fromRGB(24, 28, 38), M.Glass)
		cabin.Reflectance = 0.2
		for _, wx in { -3.4, 3.4 } do
			for _, wz in { -2.3, 2.3 } do
				local wheel = newPart(car, "Wheel", Vector3.new(0.9, 2.1, 2.1), CFrame.new(x + wx, 1.35, z + wz) * CFrame.Angles(0, rad(90), 0), COLORS.black, M.SmoothPlastic)
				wheel.Shape = Enum.PartType.Cylinder
			end
		end
		for _, lz in { -1.7, 1.7 } do
			decor(block(car, "Tail", Vector3.new(0.2, 0.5, 1), Vector3.new(x + 5.55, 2.1, z + lz), Color3.fromRGB(255, 40, 40), M.Neon))
			decor(block(car, "Head", Vector3.new(0.2, 0.5, 1), Vector3.new(x - 5.55, 2.1, z + lz), Color3.fromRGB(255, 250, 220), M.SmoothPlastic))
		end
	end
	-- Fire hydrant and a bin, because streets have those.
	pole(f, "Hydrant", 2.2, 1.1, Vector3.new(16, 0.5, -38), Color3.fromRGB(200, 50, 40), M.Metal)
	ball(f, "HydrantCap", 1.2, Vector3.new(16, 2.9, -38), Color3.fromRGB(200, 50, 40), M.Metal)
end

-- The lonely court --------------------------------------------------------------------------------
local function buildCourt(world)
	local f = folder(world, "Court")
	local court = WorldSpec.Court
	local hx, hz = court.halfX, court.halfZ
	local top = court.surfaceY
	local y = top + 0.02

	block(f, "Surface", Vector3.new(hx * 2 + 6, top, hz * 2 + 6), Vector3.new(0, top / 2, 0), COLORS.asphalt, M.Asphalt)

	-- Painted key, faded.
	local key = newPart(f, "Key", Vector3.new(16, 0.03, 19), CFrame.new(0, top + 0.012, -hz + 9.5), COLORS.courtKey, M.SmoothPlastic)
	decor(key)
	key.Transparency = 0.25

	local L = COLORS.line
	groundLine(f, Vector3.new(-hx, 0, -hz), Vector3.new(hx, 0, -hz), 0.5, L, y)
	groundLine(f, Vector3.new(-hx, 0, hz), Vector3.new(hx, 0, hz), 0.5, L, y)
	groundLine(f, Vector3.new(-hx, 0, -hz), Vector3.new(-hx, 0, hz), 0.5, L, y)
	groundLine(f, Vector3.new(hx, 0, -hz), Vector3.new(hx, 0, hz), 0.5, L, y)
	groundLine(f, Vector3.new(-8, 0, -hz), Vector3.new(-8, 0, -hz + 19), 0.4, L, y)
	groundLine(f, Vector3.new(8, 0, -hz), Vector3.new(8, 0, -hz + 19), 0.4, L, y)
	groundLine(f, Vector3.new(-8, 0, -hz + 19), Vector3.new(8, 0, -hz + 19), 0.4, L, y)

	local function arc(cx, cz, radius, fromDeg, toDeg, segments, width)
		local prev
		for i = 0, segments do
			local a = rad(fromDeg + (toDeg - fromDeg) * i / segments)
			local point = Vector3.new(cx + math.sin(a) * radius, 0, cz + math.cos(a) * radius)
			if prev then
				groundLine(f, prev, point, width, L, y)
			end
			prev = point
		end
	end
	arc(0, -hz + 19, 8, -90, 90, 14, 0.4) -- free-throw circle (court half)
	arc(0, court.hoopZ, 25, -74, 74, 26, 0.5) -- three-point arc
	local arcX = math.sin(rad(74)) * 25
	local arcZ = court.hoopZ + math.cos(rad(74)) * 25
	groundLine(f, Vector3.new(-arcX, 0, arcZ), Vector3.new(-arcX, 0, -hz), 0.5, L, y)
	groundLine(f, Vector3.new(arcX, 0, arcZ), Vector3.new(arcX, 0, -hz), 0.5, L, y)

	-- Faded centre-court graffiti.
	local logo = newPart(f, "CourtLogo", Vector3.new(30, 0.03, 12), CFrame.new(0, top + 0.014, 4), COLORS.asphalt, M.SmoothPlastic)
	decor(logo)
	logo.Transparency = 1
	textSign(logo, Enum.NormalId.Top, "LOCK IN", Color3.fromRGB(235, 130, 60), { font = Enum.Font.PermanentMarker, transparency = 0.62, lightInfluence = 1, pps = 20 })

	-- Cracks and puddles.
	for _ = 1, 9 do
		local point = Vector3.new(rng:NextNumber(-hx + 4, hx - 4), 0, rng:NextNumber(-hz + 6, hz - 4))
		local heading = rng:NextNumber(0, math.pi * 2)
		for _ = 1, rng:NextInteger(3, 6) do
			heading += rng:NextNumber(-0.9, 0.9)
			local nextPoint = point + Vector3.new(math.cos(heading), 0, math.sin(heading)) * rng:NextNumber(1.5, 3.6)
			groundLine(f, point, nextPoint, 0.12, Color3.fromRGB(18, 18, 22), y - 0.005)
			point = nextPoint
		end
	end
	for _, spot in { Vector3.new(15, 0, -9), Vector3.new(-17, 0, 22), Vector3.new(6, 0, 27) } do
		local puddle = disc(f, "Puddle", 0.04, rng:NextNumber(5, 8), Vector3.new(spot.X, top + 0.02, spot.Z), Color3.fromRGB(30, 40, 70), M.Glass)
		decor(puddle)
		puddle.Reflectance = 0.45
		puddle.Transparency = 0.25
	end

	-- Hoop.
	local hoopZ = court.hoopZ
	local rimY = 10.5
	-- The pole sits right on the walking line from the court to the party: no collision.
	pole(f, "HoopPole", 13.5, 0.9, Vector3.new(0, 0, -hz - 2.2), COLORS.metalDark, M.Metal).CanCollide = false
	strut(f, "HoopArm", Vector3.new(0, 13.2, -hz - 2.2), Vector3.new(0, 12.6, hoopZ - 1.3), 0.7, COLORS.metalDark, M.Metal)
	local board = block(f, "Backboard", Vector3.new(7.2, 4.6, 0.3), Vector3.new(0, rimY + 1.9, hoopZ - 1.25), Color3.fromRGB(225, 228, 235), M.SmoothPlastic)
	board.Transparency = 0.12
	for _, s in {
		{ Vector3.new(2.4, 0.14, 0.06), Vector3.new(0, rimY + 2.0, hoopZ - 1.07) },
		{ Vector3.new(2.4, 0.14, 0.06), Vector3.new(0, rimY + 0.35, hoopZ - 1.07) },
		{ Vector3.new(0.14, 1.79, 0.06), Vector3.new(-1.13, rimY + 1.18, hoopZ - 1.07) },
		{ Vector3.new(0.14, 1.79, 0.06), Vector3.new(1.13, rimY + 1.18, hoopZ - 1.07) },
	} do
		decor(block(f, "BoardMark", s[1], s[2], COLORS.orange, M.SmoothPlastic))
	end
	local rimCenter = Vector3.new(0, rimY, hoopZ)
	local rimRadius = 0.95
	local segments = 14
	for i = 1, segments do
		local a0 = (i - 1) / segments * math.pi * 2
		local a1 = i / segments * math.pi * 2
		local p0 = rimCenter + Vector3.new(math.cos(a0), 0, math.sin(a0)) * rimRadius
		local p1 = rimCenter + Vector3.new(math.cos(a1), 0, math.sin(a1)) * rimRadius
		decor(strut(f, "Rim", p0, p1, 0.16, COLORS.orange, M.Metal), true)
		if i % 2 == 0 then
			local low = rimCenter + Vector3.new(math.cos(a0 + 0.3) * 0.55, -1.7, math.sin(a0 + 0.3) * 0.55)
			decor(strut(f, "Net", p0, low, 0.05, COLORS.white, M.Fabric))
			local low2 = rimCenter + Vector3.new(math.cos(a0 - 0.3) * 0.55, -1.7, math.sin(a0 - 0.3) * 0.55)
			decor(strut(f, "Net", p0, low2, 0.05, COLORS.white, M.Fabric))
		end
	end
	decor(strut(f, "RimMount", Vector3.new(0, rimY, hoopZ - 0.95), Vector3.new(0, rimY, hoopZ - 1.2), 0.3, COLORS.orange, M.Metal))

	-- The one working streetlight: a pool of warm light and nothing else.
	local lampBase = Vector3.new(-hx - 3, 0, 4)
	pole(f, "CourtLampPole", 25, 0.9, lampBase, COLORS.metal, M.Metal)
	strut(f, "CourtLampArm", lampBase + Vector3.new(0, 24.5, 0), lampBase + Vector3.new(11, 25.6, 0), 0.6, COLORS.metal, M.Metal)
	local lamp = block(f, "CourtLamp", Vector3.new(3.4, 0.5, 1.8), lampBase + Vector3.new(12, 25.4, 0), COLORS.sodium, M.Neon)
	decor(lamp)
	tag(lamp, "Flicker")
	lamp:SetAttribute("FlickerStyle", "rare")
	spotLight(lamp, COLORS.sodium, 60, 104, 5, Enum.NormalId.Bottom, true)
	pointLight(lamp, COLORS.sodium, 22, 0.8)

	-- A second lamp at the back that never got fixed.
	local deadBase = Vector3.new(hx + 3, 0, hz - 6)
	pole(f, "DeadLampPole", 22, 0.8, deadBase, COLORS.metal, M.Metal)
	strut(f, "DeadLampArm", deadBase + Vector3.new(0, 21.6, 0), deadBase + Vector3.new(-8, 22.4, 0), 0.5, COLORS.metal, M.Metal)
	local dead = block(f, "DeadLamp", Vector3.new(3, 0.45, 1.6), deadBase + Vector3.new(-9, 22.2, 0), COLORS.coldLamp, M.Neon)
	decor(dead)
	tag(dead, "Flicker")
	dead:SetAttribute("FlickerStyle", "broken")
	spotLight(dead, COLORS.coldLamp, 40, 100, 1.8, Enum.NormalId.Bottom)

	-- Chain-link fence on the back and sides (the party side stays open: you can always see it).
	local fenceColor = Color3.fromRGB(110, 114, 124)
	local function fenceRun(a, b)
		local length = (b - a).Magnitude
		local posts = math.max(1, math.floor(length / 10 + 0.5))
		for i = 0, posts do
			local p = a:Lerp(b, i / posts)
			pole(f, "FencePost", 12, 0.35, p, fenceColor, M.Metal)
		end
		strut(f, "FenceRail", a + Vector3.new(0, 11.8, 0), b + Vector3.new(0, 11.8, 0), 0.25, fenceColor, M.Metal)
		strut(f, "FenceRail", a + Vector3.new(0, 0.6, 0), b + Vector3.new(0, 0.6, 0), 0.25, fenceColor, M.Metal)
		local mesh = newPart(f, "FenceMesh", Vector3.new(0.12, 11.2, length), CFrame.lookAt((a + b) / 2 + Vector3.new(0, 6.2, 0), b + Vector3.new(0, 6.2, 0)), fenceColor, M.DiamondPlate)
		mesh.Transparency = 0.62
		mesh.CastShadow = false
		return mesh
	end
	fenceRun(Vector3.new(-hx - 3, 0, hz + 3), Vector3.new(hx + 3, 0, hz + 3))
	fenceRun(Vector3.new(-hx - 3, 0, hz + 3), Vector3.new(-hx - 3, 0, -8))
	fenceRun(Vector3.new(hx + 3, 0, hz + 3), Vector3.new(hx + 3, 0, -8))

	-- Bench with the essentials.
	local benchX, benchZ = hx - 1.5, 12
	block(f, "BenchSeat", Vector3.new(2.2, 0.35, 9), Vector3.new(benchX, 1.9, benchZ), COLORS.wood, M.WoodPlanks)
	block(f, "BenchBack", Vector3.new(0.35, 1.6, 9), Vector3.new(benchX + 1.1, 3.1, benchZ), COLORS.wood, M.WoodPlanks)
	for _, dz in { -3.8, 3.8 } do
		block(f, "BenchLeg", Vector3.new(2, 1.5, 0.35), Vector3.new(benchX, 1.05, benchZ + dz), COLORS.metalDark, M.Metal)
	end
	decor(block(f, "GymBag", Vector3.new(1.4, 1.1, 2.6), Vector3.new(benchX, 2.65, benchZ + 2.4), Color3.fromRGB(30, 34, 60), M.Fabric), true)
	decor(pole(f, "WaterBottle", 1.1, 0.45, Vector3.new(benchX - 0.3, 2.08, benchZ - 0.5), COLORS.cyan, M.Glass))
	decor(block(f, "Towel", Vector3.new(1.3, 0.12, 1.8), Vector3.new(benchX - 0.2, 2.14, benchZ - 2.6), COLORS.white, M.Fabric))

	-- Training cones.
	for i = 0, 4 do
		local base = Vector3.new(-18 + i * 4.5, top, 24 + ((i % 2 == 0) and 0 or 3))
		decor(block(f, "ConeBase", Vector3.new(1.5, 0.12, 1.5), base + Vector3.new(0, 0.06, 0), COLORS.orange, M.SmoothPlastic))
		for level = 0, 4 do -- stacked discs taper into a cone; one white band
			local ring = pole(f, "Cone", 0.4, 1.15 - level * 0.2, base + Vector3.new(0, 0.12 + level * 0.4, 0), level == 2 and COLORS.white or COLORS.orange, M.SmoothPlastic)
			decor(ring, level == 0)
		end
	end

	-- Sign on the fence behind the court.
	local banner = newPart(f, "Banner", Vector3.new(26, 5, 0.2), CFrame.new(0, 8, hz + 2.7), Color3.fromRGB(20, 22, 32), M.Fabric)
	decor(banner)
	textSign(banner, Enum.NormalId.Front, "TRAINING ARC IN PROGRESS", Color3.fromRGB(255, 150, 60), { font = Enum.Font.Bangers, lightInfluence = 0.6, pps = 20 })
end

-- The party ---------------------------------------------------------------------------------------
local function buildParty(world)
	local f = folder(world, "Party")
	local party = WorldSpec.Party
	local gateZ = party.gateZ
	local lotX = party.lotHalfX
	local backZ = party.lotBackZ

	block(f, "Lawn", Vector3.new(lotX * 2, 0.4, gateZ - backZ), Vector3.new(0, 0.2, (gateZ + backZ) / 2), COLORS.grassParty, M.Grass)

	-- Low front wall (so the court can always see what it's missing) and tall side hedges.
	for _, side in { -1, 1 } do
		local wallLength = lotX - 14
		block(f, "FrontWall", Vector3.new(wallLength, 2.6, 1.6), Vector3.new(side * (14 + wallLength / 2), 1.3, gateZ), COLORS.stone, M.Concrete)
		for i = 0, 3 do
			local px = side * (14 + i * (wallLength / 3))
			block(f, "WallPillar", Vector3.new(2.4, 4.4, 2.4), Vector3.new(px, 2.2, gateZ), COLORS.stone, M.Concrete)
			local lantern = ball(f, "Lantern", 1.5, Vector3.new(px, 5.1, gateZ), COLORS.gold, M.Neon)
			decor(lantern)
			pointLight(lantern, COLORS.gold, 16, 1.1)
		end
		block(f, "SideHedge", Vector3.new(3.5, 8, gateZ - backZ), Vector3.new(side * (lotX + 1.75), 4, (gateZ + backZ) / 2), COLORS.hedge, M.Grass)
	end

	-- Gate arch with the sign.
	for _, side in { -1, 1 } do
		block(f, "GatePillar", Vector3.new(3.4, 18, 3.4), Vector3.new(side * 13.5, 9, gateZ), COLORS.stone, M.Marble)
		decor(block(f, "GateTrim", Vector3.new(3.8, 0.5, 3.8), Vector3.new(side * 13.5, 18.2, gateZ), COLORS.gold, M.Neon))
		-- Balloons.
		for i = 1, 6 do
			local color = PARTY_PALETTE[(i + (side > 0 and 2 or 0)) % #PARTY_PALETTE + 1]
			local anchor = Vector3.new(side * 13.5, 18.4, gateZ)
			local pos = anchor + Vector3.new(side * rng:NextNumber(0.5, 3.5), rng:NextNumber(3, 8), rng:NextNumber(-2.5, 2.5))
			local balloon = ball(f, "Balloon", rng:NextNumber(2.2, 2.9), pos, color, M.SmoothPlastic)
			decor(balloon)
			balloon.Reflectance = 0.15
			tag(balloon, "Bob")
			balloon:SetAttribute("Phase", rng:NextNumber(0, 6.28))
			balloon:SetAttribute("Amp", rng:NextNumber(0.2, 0.5))
			decor(strut(f, "BalloonString", anchor, pos - Vector3.new(0, 1.2, 0), 0.05, COLORS.white, M.Fabric))
		end
	end
	block(f, "GateBeam", Vector3.new(31, 2.6, 3), Vector3.new(0, 19.3, gateZ), COLORS.stone, M.Marble)
	local signBoard = newPart(f, "GateSign", Vector3.new(24, 6.5, 0.6), CFrame.new(0, 24.2, gateZ + 0.4), COLORS.black, M.SmoothPlastic)
	decor(signBoard, true)
	textSign(signBoard, Enum.NormalId.Back, "THE PARTY", COLORS.pink, { font = Enum.Font.Bangers, brightness = 2.2, stroke = Color3.fromRGB(120, 10, 70), pps = 28 })
	decor(block(f, "SignFrame", Vector3.new(24.8, 0.35, 0.8), Vector3.new(0, 27.6, gateZ + 0.4), COLORS.pink, M.Neon))
	decor(block(f, "SignFrame", Vector3.new(24.8, 0.35, 0.8), Vector3.new(0, 20.8, gateZ + 0.4), COLORS.pink, M.Neon))
	local smallSign = newPart(f, "InviteSign", Vector3.new(13, 3.2, 0.3), CFrame.new(21, 4.6, gateZ + 1.2) * CFrame.Angles(0, rad(-8), 0), Color3.fromRGB(250, 246, 235), M.SmoothPlastic)
	decor(smallSign, true)
	textSign(smallSign, Enum.NormalId.Back, "EVERYONE'S INVITED*\n<font size=\"30\">*except you</font>", Color3.fromRGB(40, 30, 50), { font = Enum.Font.FredokaOne, lightInfluence = 0.25, rich = true, pps = 26 })
	pole(f, "InvitePost", 3.2, 0.4, Vector3.new(21, 0, gateZ + 1.2), COLORS.metalDark, M.Metal)

	-- Red carpet from the street to the stage.
	local carpet = block(f, "Carpet", Vector3.new(10, 0.12, 12), Vector3.new(0, 0.46, gateZ - 4), Color3.fromRGB(170, 24, 44), M.Fabric)
	carpet.CanCollide = false
	for _, side in { -1, 1 } do
		for _, z in { gateZ - 0.5, gateZ - 8 } do
			pole(f, "RopePost", 3.4, 0.5, Vector3.new(side * 6, 0.4, z), COLORS.gold, M.Metal)
			decor(ball(f, "RopeCap", 0.8, Vector3.new(side * 6, 3.9, z), COLORS.gold, M.Metal))
		end
		decor(strut(f, "Rope", Vector3.new(side * 6, 3.3, gateZ - 0.5), Vector3.new(side * 6, 3.3, gateZ - 8), 0.3, Color3.fromRGB(150, 20, 40), M.Fabric))
	end

	-- The show-off stage.
	local stage = party.stage
	disc(f, "StageGlow", 0.5, party.stageRadius * 2 + 1.2, Vector3.new(stage.X, 0.45, stage.Z), Color3.fromRGB(200, 96, 24), M.Neon).CanCollide = false
	disc(f, "Stage", stage.Y - 0.4, party.stageRadius * 2, Vector3.new(stage.X, 0.4 + (stage.Y - 0.4) / 2, stage.Z), Color3.fromRGB(26, 26, 38), M.SmoothPlastic)
	local ring = disc(f, "StageRing", 0.04, party.stageRadius * 2 - 3, Vector3.new(stage.X, stage.Y + 0.02, stage.Z), COLORS.orange, M.Neon)
	decor(ring)
	tag(ring, "StageRing")
	decor(disc(f, "StageInner", 0.05, party.stageRadius * 2 - 4.2, Vector3.new(stage.X, stage.Y + 0.03, stage.Z), Color3.fromRGB(30, 30, 44), M.SmoothPlastic))
	local stageLabel = newPart(f, "StageLabel", Vector3.new(17, 0.02, 9), CFrame.new(stage.X, stage.Y + 0.07, stage.Z), COLORS.black, M.SmoothPlastic)
	decor(stageLabel)
	stageLabel.Transparency = 1
	textSign(stageLabel, Enum.NormalId.Top, "SHOW OFF", COLORS.orange, { font = Enum.Font.Bangers, brightness = 1.6, pps = 22 })
	-- Starts above head height so nobody ends up standing (or filming) inside it.
	local stageBeam = newPart(f, "StageBeam", Vector3.new(1, 1, 1), CFrame.new(stage.X, stage.Y + 16, stage.Z), COLORS.orange, M.SmoothPlastic)
	decor(stageBeam)
	stageBeam.Transparency = 1
	tag(stageBeam, "StageBeam")
	local beamLow = Instance.new("Attachment")
	beamLow.Parent = stageBeam
	local beamHigh = Instance.new("Attachment")
	beamHigh.Position = Vector3.new(0, 150, 0)
	beamHigh.Parent = stageBeam
	local shaft = Instance.new("Beam")
	shaft.Name = "Shaft"
	shaft.Attachment0 = beamLow
	shaft.Attachment1 = beamHigh
	shaft.Width0 = 13
	shaft.Width1 = 5
	shaft.FaceCamera = true
	shaft.Segments = 1
	shaft.LightEmission = 1
	shaft.LightInfluence = 0
	shaft.Color = ColorSequence.new(COLORS.orange, Color3.fromRGB(255, 220, 170))
	shaft.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 1) })
	shaft.Parent = stageBeam
	local stageLight = newPart(f, "StageLight", Vector3.new(1, 1, 1), CFrame.new(stage.X, 34, stage.Z), COLORS.black, M.SmoothPlastic)
	decor(stageLight)
	stageLight.Transparency = 1
	spotLight(stageLight, Color3.fromRGB(255, 200, 150), 46, 44, 4, Enum.NormalId.Bottom)

	-- Dance floor.
	local floor = party.floorCenter
	local tile = party.tileSize
	local floorW, floorD = party.tilesX * tile, party.tilesZ * tile
	block(f, "FloorFrame", Vector3.new(floorW + 4, 0.3, floorD + 4), Vector3.new(floor.X, 0.45, floor.Z), Color3.fromRGB(18, 18, 26), M.SmoothPlastic)
	local tiles = folder(f, "DanceTiles")
	for ix = 1, party.tilesX do
		for iz = 1, party.tilesZ do
			local x = floor.X + (ix - (party.tilesX + 1) / 2) * tile
			local z = floor.Z + (iz - (party.tilesZ + 1) / 2) * tile
			local t = block(tiles, "Tile", Vector3.new(tile - 0.35, 0.1, tile - 0.35), Vector3.new(x, 0.63, z), PARTY_PALETTE[(ix + iz) % #PARTY_PALETTE + 1], M.Neon)
			decor(t)
			t:SetAttribute("Ix", ix)
			t:SetAttribute("Iz", iz)
			tag(t, "DanceTile")
		end
	end
	local floorGlow = newPart(f, "FloorGlow", Vector3.new(floorW, 1, floorD), CFrame.new(floor.X, 3, floor.Z), COLORS.black, M.SmoothPlastic)
	decor(floorGlow)
	floorGlow.Transparency = 1
	tag(floorGlow, "FloorGlow")
	pointLight(floorGlow, COLORS.pink, 46, 1.6)

	-- DJ booth, speakers, truss.
	local dj = party.djPosition
	block(f, "DjPlatform", Vector3.new(28, 3, 10), Vector3.new(dj.X, 1.5, dj.Z), Color3.fromRGB(22, 22, 32), M.SmoothPlastic)
	decor(block(f, "DjTrim", Vector3.new(28, 0.3, 0.3), Vector3.new(dj.X, 3.05, dj.Z + 5), COLORS.magenta, M.Neon))
	decor(block(f, "DjTrim", Vector3.new(28, 0.3, 0.3), Vector3.new(dj.X, 0.5, dj.Z + 5.1), COLORS.cyan, M.Neon))
	block(f, "DjDesk", Vector3.new(13, 3.2, 3), Vector3.new(dj.X, 4.6, dj.Z + 1.5), COLORS.black, M.SmoothPlastic)
	for i = 1, 10 do
		local bar = block(f, "EqBar", Vector3.new(0.85, 1.4, 0.2), Vector3.new(dj.X - 5.5 + (i - 1) * 1.22, 4.2, dj.Z + 3.08), PARTY_PALETTE[i % #PARTY_PALETTE + 1], M.Neon)
		decor(bar)
		bar:SetAttribute("Index", i)
		bar:SetAttribute("BaseY", 3.5)
		tag(bar, "EqBar")
	end
	for _, side in { -1, 1 } do
		decor(disc(f, "Turntable", 0.2, 2.6, Vector3.new(dj.X + side * 3.4, 6.3, dj.Z + 1.5), Color3.fromRGB(40, 40, 52), M.Metal), true)
		decor(disc(f, "Record", 0.06, 2.1, Vector3.new(dj.X + side * 3.4, 6.44, dj.Z + 1.5), COLORS.black, M.SmoothPlastic))
		-- Speaker stacks.
		local sx = dj.X + side * 19
		block(f, "Speaker", Vector3.new(7, 13, 5.5), Vector3.new(sx, 6.9, dj.Z + 1), Color3.fromRGB(16, 16, 22), M.SmoothPlastic)
		for i, cy in { 4.2, 9.6 } do
			local cone = newPart(f, "SpeakerCone", Vector3.new(0.5, 4.4, 4.4), CFrame.new(sx, cy, dj.Z + 3.8) * CFrame.Angles(0, rad(90), 0), Color3.fromRGB(46, 46, 58), M.SmoothPlastic)
			cone.Shape = Enum.PartType.Cylinder
			decor(cone)
			cone:SetAttribute("Phase", i)
			tag(cone, "SpeakerCone")
			local cap = newPart(f, "SpeakerCap", Vector3.new(0.6, 1.6, 1.6), CFrame.new(sx, cy, dj.Z + 3.9) * CFrame.Angles(0, rad(90), 0), COLORS.black, M.SmoothPlastic)
			cap.Shape = Enum.PartType.Cylinder
			decor(cap)
		end
		decor(block(f, "SpeakerTrim", Vector3.new(7.2, 0.25, 0.25), Vector3.new(sx, 13.5, dj.Z + 3.8), COLORS.cyan, M.Neon))
		-- Truss towers.
		block(f, "Truss", Vector3.new(1.3, 27, 1.3), Vector3.new(dj.X + side * 25, 13.9, dj.Z - 3), COLORS.metal, M.DiamondPlate)
	end
	block(f, "TrussBeam", Vector3.new(52, 1.3, 1.3), Vector3.new(dj.X, 27, dj.Z - 3), COLORS.metal, M.DiamondPlate)
	for i = 1, 6 do
		local origin = Vector3.new(dj.X - 20 + (i - 1) * 8, 26, dj.Z - 3)
		local target = Vector3.new(floor.X + (i - 3.5) * 9, 0, floor.Z + 6)
		local fixture = newPart(f, "PartySpot", Vector3.new(1.4, 1.4, 2), CFrame.lookAt(origin, target), COLORS.black, M.Metal)
		decor(fixture)
		fixture:SetAttribute("Index", i)
		tag(fixture, "PartySpot")
		spotLight(fixture, PARTY_PALETTE[i], 80, 26, 6, Enum.NormalId.Front)
		local lens = newPart(f, "SpotLens", Vector3.new(1, 1, 0.2), CFrame.lookAt(origin, target) * CFrame.new(0, 0, -1.05), PARTY_PALETTE[i], M.Neon)
		decor(lens)
		lens:SetAttribute("Index", i)
		tag(lens, "PartySpotLens")
	end

	-- Corner poles, string lights and the disco ball.
	local corners = {
		Vector3.new(floor.X - floorW / 2 - 5, 0.4, floor.Z + floorD / 2 + 4),
		Vector3.new(floor.X + floorW / 2 + 5, 0.4, floor.Z + floorD / 2 + 4),
		Vector3.new(floor.X + floorW / 2 + 5, 0.4, floor.Z - floorD / 2 - 2),
		Vector3.new(floor.X - floorW / 2 - 5, 0.4, floor.Z - floorD / 2 - 2),
	}
	local poleHeight = 21
	for _, c in corners do
		pole(f, "LightPole", poleHeight, 0.7, c, COLORS.metalDark, M.Metal)
	end
	local bulbColors = { COLORS.gold, COLORS.pink, COLORS.cyan, COLORS.orange }
	local bulbIndex = 0
	local function stringLights(a, b, sag, bulbs)
		local prev = a
		for i = 1, bulbs + 1 do
			local t = i / (bulbs + 1)
			local point = a:Lerp(b, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0)
			decor(strut(f, "Wire", prev, point, 0.07, COLORS.black, M.SmoothPlastic))
			if i <= bulbs then
				bulbIndex += 1
				local bulb = ball(f, "Bulb", 0.85, point - Vector3.new(0, 0.4, 0), bulbColors[bulbIndex % #bulbColors + 1], M.Neon)
				decor(bulb)
				bulb:SetAttribute("Index", bulbIndex)
				tag(bulb, "Bulb")
			end
			prev = point
		end
	end
	local topOf = function(v)
		return v + Vector3.new(0, poleHeight, 0)
	end
	stringLights(topOf(corners[1]), topOf(corners[2]), 4, 11)
	stringLights(topOf(corners[2]), topOf(corners[3]), 3.5, 9)
	stringLights(topOf(corners[4]), topOf(corners[1]), 3.5, 9)
	local discoPos = Vector3.new(floor.X, 19, floor.Z)
	stringLights(topOf(corners[1]), discoPos + Vector3.new(0, 4, 0), 2.5, 8)
	stringLights(topOf(corners[2]), discoPos + Vector3.new(0, 4, 0), 2.5, 8)
	stringLights(topOf(corners[3]), discoPos + Vector3.new(0, 4, 0), 2.5, 8)
	stringLights(topOf(corners[4]), discoPos + Vector3.new(0, 4, 0), 2.5, 8)
	decor(strut(f, "DiscoCable", discoPos + Vector3.new(0, 4, 0), discoPos + Vector3.new(0, 2.4, 0), 0.12, COLORS.black, M.Metal))
	local disco = ball(f, "DiscoBall", 5, discoPos, Color3.fromRGB(215, 220, 235), M.Metal)
	decor(disco, true)
	disco.Reflectance = 0.55
	tag(disco, "DiscoBall")
	local discoColors = { COLORS.white, COLORS.pink, COLORS.cyan, COLORS.gold, COLORS.purple, COLORS.white }
	for i = 1, 6 do
		local holder = newPart(f, "DiscoLight", Vector3.new(0.4, 0.4, 0.4), CFrame.new(discoPos), COLORS.black, M.SmoothPlastic)
		decor(holder)
		holder.Transparency = 1
		holder:SetAttribute("Index", i)
		tag(holder, "DiscoLight")
		spotLight(holder, discoColors[i], 64, 14, 7, Enum.NormalId.Front)
	end

	-- Confetti over the dance floor.
	local confettiPart = newPart(f, "ConfettiSource", Vector3.new(floorW, 1, floorD), CFrame.new(floor.X, 24, floor.Z), COLORS.black, M.SmoothPlastic)
	decor(confettiPart)
	confettiPart.Transparency = 1
	tag(confettiPart, "ConfettiSource")
	for _, color in { COLORS.pink, COLORS.cyan, COLORS.gold, COLORS.lime } do
		local e = Instance.new("ParticleEmitter")
		e.Name = "Confetti"
		e.Texture = "rbxasset://textures/particles/SquareParticle.png"
		e.Color = ColorSequence.new(color)
		e.Size = NumberSequence.new(0.32)
		e.Lifetime = NumberRange.new(6, 9)
		e.Rate = 5
		e.Speed = NumberRange.new(2, 5)
		e.SpreadAngle = Vector2.new(40, 40)
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Acceleration = Vector3.new(0, -1.5, 0)
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-220, 220)
		e.LightEmission = 0.4
		e.LightInfluence = 0
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.85, 0), NumberSequenceKeypoint.new(1, 1) })
		e.Parent = confettiPart
	end

	-- The mansion.
	local frontZ = party.mansionFrontZ
	local depth = 48
	local bodyCenterZ = frontZ - depth / 2
	block(f, "MansionBody", Vector3.new(124, 36, depth), Vector3.new(0, 18.4, bodyCenterZ), COLORS.wall, M.SmoothPlastic)
	block(f, "MansionRoof", Vector3.new(132, 2, depth + 8), Vector3.new(0, 37.4, bodyCenterZ), COLORS.roof, M.Slate)
	block(f, "Penthouse", Vector3.new(58, 13, 26), Vector3.new(0, 44.9, bodyCenterZ - 6), COLORS.wall, M.SmoothPlastic)
	block(f, "PenthouseRoof", Vector3.new(64, 1.6, 32), Vector3.new(0, 52.2, bodyCenterZ - 6), COLORS.roof, M.Slate)
	decor(block(f, "RoofTrim", Vector3.new(132.4, 0.4, 0.4), Vector3.new(0, 38.2, frontZ + 3.9), COLORS.pink, M.Neon))

	local windowColors = { Color3.fromRGB(255, 196, 110), Color3.fromRGB(255, 110, 190), Color3.fromRGB(150, 120, 255), Color3.fromRGB(90, 220, 255) }
	local windowIndex = 0
	local windows = folder(f, "Windows")
	for _, wy in { 9.5, 27 } do
		for _, wx in { -52, -36, -20, 20, 36, 52 } do
			windowIndex += 1
			local win = block(windows, "Window", Vector3.new(11.5, 11, 0.4), Vector3.new(wx, wy, frontZ + 0.15), windowColors[windowIndex % #windowColors + 1], M.Neon)
			decor(win)
			win:SetAttribute("Index", windowIndex)
			tag(win, "WindowGlow")
			decor(block(windows, "Mullion", Vector3.new(0.4, 11, 0.5), Vector3.new(wx, wy, frontZ + 0.25), COLORS.roof, M.SmoothPlastic))
			decor(block(windows, "Mullion", Vector3.new(11.5, 0.4, 0.5), Vector3.new(wx, wy + 1.2, frontZ + 0.25), COLORS.roof, M.SmoothPlastic))
			if windowIndex % 2 == 1 then -- silhouettes of people having a great time
				for s = -1, 1, 2 do
					local sx = wx + s * rng:NextNumber(1.8, 3.6)
					local sy = wy - 5.5
					local sil = Instance.new("Model")
					sil.Name = "Silhouette"
					sil.Parent = windows
					local torso = block(sil, "Torso", Vector3.new(2.6, 4.2, 0.2), Vector3.new(sx, sy + 2.1, frontZ + 0.5), COLORS.black, M.SmoothPlastic)
					decor(torso)
					local head = ball(sil, "Head", 2.1, Vector3.new(sx, sy + 5.2, frontZ + 0.5), COLORS.black, M.SmoothPlastic)
					decor(head)
					local arm = newPart(sil, "Arm", Vector3.new(0.8, 3.4, 0.2), CFrame.new(sx + s * 1.9, sy + 4.9, frontZ + 0.5) * CFrame.Angles(0, 0, rad(-s * 28)), COLORS.black, M.SmoothPlastic)
					decor(arm)
					sil.PrimaryPart = torso
					sil:SetAttribute("Phase", rng:NextNumber(0, 6.28))
					tag(sil, "Silhouette")
				end
			end
		end
	end
	-- Grand door, porch, columns, balcony.
	block(f, "Porch", Vector3.new(66, 2, 8), Vector3.new(0, 1.4, frontZ + 4), COLORS.stone, M.Marble)
	block(f, "PorchStep", Vector3.new(66, 1, 2.5), Vector3.new(0, 0.9, frontZ + 9.2), COLORS.stone, M.Marble)
	decor(block(f, "DoorGlow", Vector3.new(11, 13.5, 0.4), Vector3.new(0, 9.1, frontZ + 0.15), Color3.fromRGB(255, 214, 150), M.Neon))
	decor(block(f, "DoorSplit", Vector3.new(0.4, 13.5, 0.5), Vector3.new(0, 9.1, frontZ + 0.25), COLORS.roof, M.SmoothPlastic))
	block(f, "DoorFrame", Vector3.new(13.4, 1.2, 1.2), Vector3.new(0, 16.4, frontZ + 0.4), COLORS.stone, M.Marble)
	for _, cx in { -30, -10, 10, 30 } do
		pole(f, "Column", 15.2, 1.9, Vector3.new(cx, 2.4, frontZ + 6.4), COLORS.stone, M.Marble)
	end
	local balconyY = party.balconyY
	block(f, "Balcony", Vector3.new(66, 1, 8), Vector3.new(0, balconyY - 0.5, frontZ + 4), COLORS.stone, M.Marble)
	local rail = block(f, "BalconyGlass", Vector3.new(66, 3.2, 0.3), Vector3.new(0, balconyY + 1.6, frontZ + 7.8), COLORS.cyan, M.Glass)
	rail.Transparency = 0.6
	decor(block(f, "BalconyRail", Vector3.new(66, 0.25, 0.4), Vector3.new(0, balconyY + 3.3, frontZ + 7.8), COLORS.pink, M.Neon))
	decor(block(f, "BalconyDoor", Vector3.new(12, 12, 0.4), Vector3.new(0, balconyY + 6.2, frontZ + 0.15), Color3.fromRGB(255, 150, 210), M.Neon))
	local porchLight = newPart(f, "PorchLight", Vector3.new(1, 1, 1), CFrame.new(0, 12, frontZ + 6), COLORS.black, M.SmoothPlastic)
	decor(porchLight)
	porchLight.Transparency = 1
	pointLight(porchLight, Color3.fromRGB(255, 190, 140), 40, 1.4)

	-- Roof sign: says PARTY until the whole town locks in.
	local roofSign = newPart(f, "RoofSign", Vector3.new(74, 13, 1), CFrame.new(0, 46, frontZ - 4), COLORS.black, M.SmoothPlastic)
	decor(roofSign, true)
	tag(roofSign, "PartySign")
	textSign(roofSign, Enum.NormalId.Back, "PARTY", COLORS.pink, { font = Enum.Font.Bangers, brightness = 2.6, stroke = Color3.fromRGB(110, 10, 60), strokeThickness = 5, pps = 14 })
	for _, sx in { -30, 30 } do
		block(f, "SignPost", Vector3.new(1.2, 4, 1.2), Vector3.new(sx, 40.2, frontZ - 4), COLORS.metalDark, M.Metal)
	end

	-- Searchlights on the roof corners.
	for i, sx in { -58, 58 } do
		local base = Vector3.new(sx, 38.4, frontZ - 6)
		pole(f, "SearchBase", 1.6, 3, base, COLORS.metalDark, M.Metal)
		local holder = newPart(f, "Searchlight", Vector3.new(1.5, 1.5, 1.5), CFrame.new(base + Vector3.new(0, 2.2, 0)), COLORS.white, M.Neon)
		holder.Shape = Enum.PartType.Ball
		decor(holder)
		holder:SetAttribute("Phase", i * 2.1)
		tag(holder, "Searchlight")
		local a0 = Instance.new("Attachment")
		a0.Parent = holder
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, 0, -340)
		a1.Parent = holder
		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Width0 = 2
		beam.Width1 = 44
		beam.FaceCamera = true
		beam.Segments = 1
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Color = ColorSequence.new(Color3.fromRGB(210, 225, 255))
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.72), NumberSequenceKeypoint.new(1, 1) })
		beam.Parent = holder
	end

	-- Pool (raised, glowing) on the right.
	local pool = party.poolCenter
	local poolW, poolD = 34, 44
	local poolFolder = folder(f, "Pool")
	block(poolFolder, "PoolFloor", Vector3.new(poolW, 0.2, poolD), Vector3.new(pool.X, 0.5, pool.Z), Color3.fromRGB(40, 190, 230), M.Neon)
	local water = block(poolFolder, "Water", Vector3.new(poolW, 1.2, poolD), Vector3.new(pool.X, 1.2, pool.Z), COLORS.cyan, M.Glass)
	water.Transparency = 0.45
	water.CanCollide = false
	water.CastShadow = false
	for _, e in {
		{ Vector3.new(poolW + 4, 2, 2), Vector3.new(pool.X, 1.4, pool.Z + poolD / 2 + 1) },
		{ Vector3.new(poolW + 4, 2, 2), Vector3.new(pool.X, 1.4, pool.Z - poolD / 2 - 1) },
		{ Vector3.new(2, 2, poolD), Vector3.new(pool.X + poolW / 2 + 1, 1.4, pool.Z) },
		{ Vector3.new(2, 2, poolD), Vector3.new(pool.X - poolW / 2 - 1, 1.4, pool.Z) },
	} do
		block(poolFolder, "PoolRim", e[1], e[2], COLORS.stone, M.Marble)
	end
	block(poolFolder, "PoolStep", Vector3.new(6, 1, 3), Vector3.new(pool.X - poolW / 2 - 3.5, 0.9, pool.Z + 10), COLORS.stone, M.Marble)
	local poolLight = newPart(poolFolder, "PoolLight", Vector3.new(1, 1, 1), CFrame.new(pool.X, 2.5, pool.Z), COLORS.black, M.SmoothPlastic)
	decor(poolLight)
	poolLight.Transparency = 1
	pointLight(poolLight, COLORS.cyan, 44, 1.8)
	-- Giant rubber duck and beach balls.
	local duckBase = Vector3.new(pool.X + 5, 2.6, pool.Z - 8)
	local duck = Instance.new("Model")
	duck.Name = "Duck"
	duck.Parent = poolFolder
	local duckBody = ball(duck, "Body", 6, duckBase, Color3.fromRGB(255, 214, 60), M.SmoothPlastic)
	decor(duckBody, true)
	decor(ball(duck, "Head", 3.6, duckBase + Vector3.new(-2.2, 3.2, 0), Color3.fromRGB(255, 214, 60), M.SmoothPlastic), true)
	decor(block(duck, "Beak", Vector3.new(1.6, 0.6, 1.4), duckBase + Vector3.new(-4.2, 3, 0), COLORS.orange, M.SmoothPlastic))
	decor(ball(duck, "Eye", 0.5, duckBase + Vector3.new(-3.3, 3.9, 1.1), COLORS.black, M.SmoothPlastic))
	decor(ball(duck, "Eye", 0.5, duckBase + Vector3.new(-3.3, 3.9, -1.1), COLORS.black, M.SmoothPlastic))
	duck.PrimaryPart = duckBody
	duck:SetAttribute("Phase", 1.3)
	tag(duck, "FloatModel")
	for i, offset in { Vector3.new(-8, 0, 9), Vector3.new(7, 0, 12), Vector3.new(-6, 0, -14) } do
		local beach = ball(poolFolder, "BeachBall", 2.6, Vector3.new(pool.X, 2.6, pool.Z) + offset, PARTY_PALETTE[i], M.SmoothPlastic)
		decor(beach, true)
		tag(beach, "Bob")
		beach:SetAttribute("Phase", i * 1.7)
		beach:SetAttribute("Amp", 0.25)
	end
	for i = 0, 2 do -- loungers
		local lx, lz = pool.X + poolW / 2 + 7, pool.Z - 12 + i * 12
		block(poolFolder, "Lounger", Vector3.new(7, 0.6, 3), Vector3.new(lx, 1.3, lz), COLORS.white, M.Fabric)
		newPart(poolFolder, "LoungerBack", Vector3.new(3, 0.6, 3), CFrame.new(lx + 4.3, 2.2, lz) * CFrame.Angles(0, 0, rad(40)), COLORS.white, M.Fabric)
	end

	-- Juice bar on the left.
	local barX = party.barX
	local barFolder = folder(f, "Bar")
	block(barFolder, "Counter", Vector3.new(4, 4, 32), Vector3.new(barX, 2.4, -133), COLORS.wood, M.WoodPlanks)
	block(barFolder, "CounterTop", Vector3.new(5, 0.4, 33), Vector3.new(barX, 4.6, -133), Color3.fromRGB(40, 30, 36), M.Marble)
	decor(block(barFolder, "CounterGlow", Vector3.new(0.2, 0.3, 32), Vector3.new(barX + 2.1, 0.8, -133), COLORS.lime, M.Neon))
	block(barFolder, "Shelf", Vector3.new(1.6, 10, 32), Vector3.new(barX - 6, 5.4, -133), Color3.fromRGB(34, 28, 40), M.Wood)
	for row = 0, 1 do
		block(barFolder, "ShelfBoard", Vector3.new(2.2, 0.3, 31), Vector3.new(barX - 5.4, 5 + row * 3, -133), COLORS.wood, M.Wood)
		for i = 0, 13 do
			local bottle = pole(barFolder, "Bottle", rng:NextNumber(1.3, 2), 0.65, Vector3.new(barX - 5.2, 5.15 + row * 3, -147.5 + i * 2.2), PARTY_PALETTE[rng:NextInteger(1, #PARTY_PALETTE)], M.Neon)
			decor(bottle)
			bottle.Transparency = 0.15
		end
	end
	local barSign = newPart(barFolder, "BarSign", Vector3.new(0.5, 4, 18), CFrame.new(barX - 5.6, 13, -133), COLORS.black, M.SmoothPlastic)
	decor(barSign, true)
	textSign(barSign, Enum.NormalId.Right, "JUICE BAR", COLORS.lime, { font = Enum.Font.Bangers, brightness = 2.2, pps = 22 })
	for i = 0, 4 do
		local sz = -146 + i * 6.5
		pole(barFolder, "StoolLeg", 2.6, 0.4, Vector3.new(barX + 4.2, 0.4, sz), COLORS.metal, M.Metal)
		decor(disc(barFolder, "StoolSeat", 0.5, 2.2, Vector3.new(barX + 4.2, 3.2, sz), COLORS.pink, M.SmoothPlastic), true)
	end
	local barLight = newPart(barFolder, "BarLight", Vector3.new(1, 1, 1), CFrame.new(barX + 2, 9, -133), COLORS.black, M.SmoothPlastic)
	decor(barLight)
	barLight.Transparency = 1
	pointLight(barLight, COLORS.lime, 30, 1.2)

	-- Palm trees with coloured uplights.
	local palms = {
		{ Vector3.new(-40, 0.4, -95), COLORS.pink },
		{ Vector3.new(40, 0.4, -95), COLORS.cyan },
		{ Vector3.new(-84, 0.4, -106), COLORS.purple },
		{ Vector3.new(88, 0.4, -96), COLORS.gold },
		{ Vector3.new(-86, 0.4, -172), COLORS.cyan },
		{ Vector3.new(88, 0.4, -168), COLORS.pink },
		{ Vector3.new(-42, 0.4, -170), COLORS.gold },
		{ Vector3.new(42, 0.4, -170), COLORS.purple },
	}
	for index, palm in palms do
		local base, lightColor = palm[1], palm[2]
		local lean = Vector3.new(rng:NextNumber(-0.5, 0.5), 0, rng:NextNumber(-0.5, 0.5))
		local point = base
		local segmentsCount = 6
		for i = 1, segmentsCount do
			local nextPoint = point + Vector3.new(lean.X * i * 0.35, 3.3, lean.Z * i * 0.35)
			local trunk = strut(f, "PalmTrunk", point, nextPoint, 1.9 - i * 0.13, COLORS.wood, M.Wood)
			trunk.CanCollide = i <= 2
			point = nextPoint
		end
		for i = 1, 9 do
			local yaw = (i / 9) * math.pi * 2 + index
			local frond = newPart(f, "PalmFrond", Vector3.new(2.2, 0.25, 10), CFrame.new(point) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(rad(-24 - (i % 3) * 7), 0, 0) * CFrame.new(0, 0, -5), Color3.fromRGB(36, 130, 76), M.Grass)
			decor(frond, true)
		end
		local up = newPart(f, "PalmUplight", Vector3.new(1, 0.4, 1), CFrame.new(base + Vector3.new(2, 0.2, 2)), lightColor, M.Neon)
		decor(up)
		spotLight(up, lightColor, 30, 70, 3.2, Enum.NormalId.Top)
	end

	-- Extra balloons around the yard.
	for i = 1, 14 do
		local anchor = Vector3.new(rng:NextNumber(-80, 80), 0.4, rng:NextNumber(-170, -92))
		if math.abs(anchor.X) < 34 and anchor.Z < -112 then
			anchor = Vector3.new(anchor.X + (anchor.X < 0 and -40 or 40), anchor.Y, anchor.Z)
		end
		local pos = anchor + Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(7, 11), rng:NextNumber(-1, 1))
		local balloon = ball(f, "Balloon", rng:NextNumber(2.2, 2.8), pos, PARTY_PALETTE[i % #PARTY_PALETTE + 1], M.SmoothPlastic)
		decor(balloon)
		balloon.Reflectance = 0.15
		tag(balloon, "Bob")
		balloon:SetAttribute("Phase", rng:NextNumber(0, 6.28))
		balloon:SetAttribute("Amp", rng:NextNumber(0.25, 0.6))
		decor(strut(f, "BalloonString", anchor, pos - Vector3.new(0, 1.2, 0), 0.05, COLORS.white, M.Fabric))
		decor(block(f, "BalloonWeight", Vector3.new(0.8, 0.5, 0.8), anchor + Vector3.new(0, 0.25, 0), COLORS.metalDark, M.Metal))
	end
end

-- The rest of town (dark, asleep, or at the party) -----------------------------------------------
local function buildSurroundings(world)
	local f = folder(world, "Town")

	local function house(position, yawDeg, width, depth, height, color, lit)
		local cf = CFrame.new(position) * CFrame.Angles(0, rad(yawDeg), 0)
		newPart(f, "House", Vector3.new(width, height, depth), cf * CFrame.new(0, height / 2, 0), color, M.SmoothPlastic)
		local roofH = height * 0.45
		local r1 = newPart(f, "Roof", Vector3.new(width + 2, roofH, depth / 2 + 1), cf * CFrame.new(0, height + roofH / 2, -depth / 4 - 0.5), COLORS.roof, M.Slate, "WedgePart")
		local r2 = newPart(f, "Roof", Vector3.new(width + 2, roofH, depth / 2 + 1), cf * CFrame.new(0, height + roofH / 2, depth / 4 + 0.5) * CFrame.Angles(0, math.pi, 0), COLORS.roof, M.Slate, "WedgePart")
		r1.CanCollide = false
		r2.CanCollide = false
		for i = -1, 1, 2 do
			local glow = lit and (i == 1) and Color3.fromRGB(110, 150, 255) or Color3.fromRGB(16, 18, 30)
			local win = newPart(f, "HouseWindow", Vector3.new(width * 0.22, height * 0.3, 0.3), cf * CFrame.new(i * width * 0.26, height * 0.58, -depth / 2 - 0.1), glow, lit and (i == 1) and M.Neon or M.SmoothPlastic)
			decor(win)
			if lit and i == 1 then
				tag(win, "Flicker")
				win:SetAttribute("FlickerStyle", "tv")
			end
		end
		decor(newPart(f, "HouseDoor", Vector3.new(width * 0.16, height * 0.5, 0.3), cf * CFrame.new(0, height * 0.25, -depth / 2 - 0.1), Color3.fromRGB(50, 34, 30), M.Wood))
	end
	local houseColors = { Color3.fromRGB(70, 74, 92), Color3.fromRGB(84, 70, 78), Color3.fromRGB(60, 78, 84), Color3.fromRGB(88, 84, 74) }
	-- Behind the court.
	for i, x in { -92, -46, 4, 52, 98 } do
		house(Vector3.new(x, 0, 96 + (i % 2) * 8), 0, 30, 26, 16, houseColors[i % #houseColors + 1], i == 2)
	end
	-- Either side of the court.
	for i, z in { 24, -8 } do
		house(Vector3.new(-88, 0, z), -90, 28, 24, 15, houseColors[(i + 1) % #houseColors + 1], false)
		house(Vector3.new(88, 0, z), 90, 28, 24, 15, houseColors[(i + 2) % #houseColors + 1], i == 2)
	end
	-- Far along the street.
	for i, x in { -190, -150, 150, 190 } do
		house(Vector3.new(x, 0, -8 - (i % 2) * 6), 180, 30, 26, 16, houseColors[i % #houseColors + 1], false)
	end

	-- Trees.
	local treeSpots = {
		Vector3.new(-48, 0, 52), Vector3.new(-18, 0, 58), Vector3.new(22, 0, 56), Vector3.new(50, 0, 50),
		Vector3.new(-62, 0, 30), Vector3.new(62, 0, 34), Vector3.new(-58, 0, -24), Vector3.new(60, 0, -22),
		Vector3.new(-120, 0, -30), Vector3.new(124, 0, -28), Vector3.new(-150, 0, 40), Vector3.new(150, 0, 44),
		Vector3.new(-128, 0, -120), Vector3.new(130, 0, -124), Vector3.new(-134, 0, -190), Vector3.new(136, 0, -196),
	}
	for i, spot in treeSpots do
		local h = rng:NextNumber(9, 14)
		local trunk = pole(f, "TreeTrunk", h, 1.6, spot, Color3.fromRGB(56, 42, 34), M.Wood)
		trunk.CastShadow = false
		for j = 1, 3 do
			local leaf = ball(f, "TreeLeaves", rng:NextNumber(9, 13), spot + Vector3.new(rng:NextNumber(-2.5, 2.5), h + rng:NextNumber(0, 4), rng:NextNumber(-2.5, 2.5)), Color3.fromRGB(20 + (i % 3) * 4, 48 + (j * 5), 36), M.Grass)
			decor(leaf, true)
		end
	end

	-- Distant skyline: low, far away and twinkling.
	for i = 1, 40 do
		local angle = rad(-205 + i * (230 / 40)) + rng:NextNumber(-0.03, 0.03)
		local distance = rng:NextNumber(600, 760)
		local pos = Vector3.new(math.cos(angle) * distance, 0, -110 + math.sin(angle) * distance)
		local w, h = rng:NextNumber(26, 52), rng:NextNumber(46, 150)
		local toCenter = (Vector3.new(0, 0, -100) - pos).Unit
		local facing = CFrame.lookAt(pos + Vector3.new(0, h / 2, 0), pos + Vector3.new(0, h / 2, 0) + toCenter)
		local tower = newPart(f, "Tower", Vector3.new(w, h, w), facing, Color3.fromRGB(15, 17, 30), M.SmoothPlastic)
		decor(tower)
		local rows = math.floor(h / 13)
		for row = 1, rows do
			for _ = 1, rng:NextInteger(1, 3) do
				if rng:NextNumber() < 0.62 then
					local wx = rng:NextNumber(-w / 2 + 4, w / 2 - 4)
					local wy = -h / 2 + row * 13 - 4
					local color = rng:NextNumber() < 0.72 and Color3.fromRGB(255, 208, 140) or Color3.fromRGB(150, 200, 255)
					local win = newPart(f, "TowerWindow", Vector3.new(rng:NextNumber(3, 6.5), 3, 0.4), facing * CFrame.new(wx, wy, -w / 2 - 0.25), color, M.Neon)
					decor(win)
					win.Transparency = 0.2
				end
			end
		end
	end
end

-- Leaderboards: two boards flanking the path from the court to the crosswalk ---------------------
local function buildBoards(world)
	local f = folder(world, "Boards")
	local specs = {
		{ name = "BoardPower", title = "TOP HUSSERS", x = -23, color = COLORS.gold },
		{ name = "BoardInspired", title = "MOST INSPIRING", x = 23, color = COLORS.pink },
	}
	for _, spec in specs do
		local z = -37.5
		for _, dx in { -6.6, 6.6 } do
			pole(f, "BoardPost", 13.5, 0.6, Vector3.new(spec.x + dx, 0.5, z), COLORS.metalDark, M.Metal)
		end
		local panel = newPart(f, spec.name, Vector3.new(14, 10.4, 0.5), CFrame.new(spec.x, 8.6, z), Color3.fromRGB(16, 18, 30), M.SmoothPlastic)
		panel.CanCollide = false
		decor(block(f, "BoardTrim", Vector3.new(14.5, 0.35, 0.7), Vector3.new(spec.x, 13.95, z), spec.color, M.Neon))
		decor(block(f, "BoardTrim", Vector3.new(14.5, 0.35, 0.7), Vector3.new(spec.x, 3.25, z), spec.color, M.Neon))
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Board"
		gui.Face = Enum.NormalId.Back
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 34
		gui.LightInfluence = 0
		gui.Brightness = 1.2
		local title = Instance.new("TextLabel")
		title.Name = "Title"
		title.Size = UDim2.new(1, 0, 0.17, 0)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.Bangers
		title.TextScaled = true
		title.Text = spec.title
		title.TextColor3 = spec.color
		title.Parent = gui
		local rows = Instance.new("Frame")
		rows.Name = "Rows"
		rows.Position = UDim2.new(0.04, 0, 0.19, 0)
		rows.Size = UDim2.new(0.92, 0, 0.78, 0)
		rows.BackgroundTransparency = 1
		rows.Parent = gui
		for index = 1, 10 do
			local row = Instance.new("Frame")
			row.Name = "Row" .. index
			row.Position = UDim2.new(0, 0, (index - 1) / 10, 0)
			row.Size = UDim2.new(1, 0, 0.1, 0)
			row.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			row.BackgroundTransparency = index % 2 == 0 and 0.94 or 1
			row.BorderSizePixel = 0
			row.Parent = rows
			local nameLabel = Instance.new("TextLabel")
			nameLabel.Name = "NameLabel"
			nameLabel.Size = UDim2.new(0.62, 0, 1, 0)
			nameLabel.BackgroundTransparency = 1
			nameLabel.Font = Enum.Font.FredokaOne
			nameLabel.TextScaled = true
			nameLabel.TextXAlignment = Enum.TextXAlignment.Left
			nameLabel.Text = index .. ".  ---"
			nameLabel.TextColor3 = index <= 3 and spec.color or Color3.fromRGB(235, 238, 250)
			nameLabel.Parent = row
			local scoreLabel = Instance.new("TextLabel")
			scoreLabel.Name = "ScoreLabel"
			scoreLabel.Position = UDim2.new(0.62, 0, 0, 0)
			scoreLabel.Size = UDim2.new(0.38, 0, 1, 0)
			scoreLabel.BackgroundTransparency = 1
			scoreLabel.Font = Enum.Font.GothamBlack
			scoreLabel.TextScaled = true
			scoreLabel.TextXAlignment = Enum.TextXAlignment.Right
			scoreLabel.Text = ""
			scoreLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
			scoreLabel.Parent = row
		end
		gui.Parent = panel
	end
end

-- Invisible walls around the playable area --------------------------------------------------------
local function buildBounds(world)
	local f = folder(world, "Bounds")
	local b = WorldSpec.Bounds
	local height = 120
	local cx, cz = (b.minX + b.maxX) / 2, (b.minZ + b.maxZ) / 2
	local sx, sz = b.maxX - b.minX, b.maxZ - b.minZ
	local walls = {
		{ Vector3.new(sx + 8, height, 4), Vector3.new(cx, height / 2, b.minZ - 2) },
		{ Vector3.new(sx + 8, height, 4), Vector3.new(cx, height / 2, b.maxZ + 2) },
		{ Vector3.new(4, height, sz + 8), Vector3.new(b.minX - 2, height / 2, cz) },
		{ Vector3.new(4, height, sz + 8), Vector3.new(b.maxX + 2, height / 2, cz) },
	}
	for _, w in walls do
		local wall = block(f, "Wall", w[1], w[2], COLORS.black, M.SmoothPlastic)
		wall.Transparency = 1
		wall.CastShadow = false
		wall.CanQuery = false
	end
end

function WorldBuilder.build()
	local started = os.clock()
	setupLighting()

	local world = Instance.new("Model")
	world.Name = "World"

	buildGround(world)
	buildCourt(world)
	buildParty(world)
	buildSurroundings(world)
	buildBoards(world)
	buildBounds(world)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "CourtSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 0.2, 8)
	spawn.CFrame = CFrame.new(WorldSpec.SpawnPosition + Vector3.new(0, 0.05, 0))
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.CanTouch = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = world

	world.Parent = workspace
	world:SetAttribute("Ready", true)

	local count = 0
	for _, d in world:GetDescendants() do
		if d:IsA("BasePart") then
			count += 1
		end
	end
	print(string.format("[World] built %d parts in %.0f ms", count, (os.clock() - started) * 1000))
	return world
end

return WorldBuilder
