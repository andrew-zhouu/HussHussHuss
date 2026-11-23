-- Part-building helpers shared by the map builders (WorldBuilder, Downtown, ClubBuilder).
--
-- BuildKit.framed(cframe) returns the helpers bound to a frame: every position you pass is in that
-- frame, so a whole building can be written facing -Z at the origin and then placed anywhere.
-- BuildKit.world is the same set bound to the world itself.

local CollectionService = game:GetService("CollectionService")

local BuildKit = {}

local M = Enum.Material
local rad = math.rad

BuildKit.COLORS = {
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
	-- Downtown.
	brick = Color3.fromRGB(96, 52, 46),
	brickDark = Color3.fromRGB(66, 40, 40),
	plaster = Color3.fromRGB(104, 100, 112),
	charcoal = Color3.fromRGB(24, 24, 32),
	glassDark = Color3.fromRGB(18, 22, 36),
	warmWindow = Color3.fromRGB(255, 200, 120),
	coolWindow = Color3.fromRGB(150, 200, 255),
	carpet = Color3.fromRGB(150, 22, 44),
	velvet = Color3.fromRGB(120, 16, 36),
	taxi = Color3.fromRGB(245, 190, 40),
	amber = Color3.fromRGB(255, 170, 40),
}
BuildKit.PARTY_PALETTE = {
	BuildKit.COLORS.pink,
	BuildKit.COLORS.cyan,
	BuildKit.COLORS.gold,
	BuildKit.COLORS.purple,
	BuildKit.COLORS.orange,
	BuildKit.COLORS.lime,
}

-- Frame-independent helpers ---------------------------------------------------------------------
-- Marks a part as pure decoration: no collisions, no queries, no shadow.
function BuildKit.decor(p, keepShadow)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	if not keepShadow then
		p.CastShadow = false
	end
	return p
end

function BuildKit.pointLight(parent, color, range, brightness, shadows)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = shadows or false
	l.Parent = parent
	return l
end

function BuildKit.spotLight(parent, color, range, angle, brightness, face, shadows)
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

function BuildKit.textSign(part, face, text, color, options)
	options = options or {}
	local gui = Instance.new("SurfaceGui")
	gui.Name = options.name or "Sign"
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

-- A sign made of separately scaled lines, top to bottom.
-- lines = { { text = "...", color = Color3, height = share of the board (0..1), font = Enum.Font? }, ... }
-- options: pps, lightInfluence, brightness, stroke, strokeThickness, font
function BuildKit.linesSign(part, face, lines, options)
	options = options or {}
	local gui = Instance.new("SurfaceGui")
	gui.Name = options.name or "Sign"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = options.pps or 24
	gui.LightInfluence = options.lightInfluence or 0
	gui.Brightness = options.brightness or 1
	local total = 0
	for _, line in lines do
		total += line.height
	end
	local y = (1 - total) / 2
	for index, line in lines do
		local label = Instance.new("TextLabel")
		label.Name = index == 1 and "Label" or ("Line" .. index)
		label.Position = UDim2.fromScale(0.04, y + line.height * 0.06)
		label.Size = UDim2.fromScale(0.92, line.height * 0.88)
		label.BackgroundTransparency = 1
		label.Text = line.text
		label.Font = line.font or options.font or Enum.Font.Bangers
		label.TextScaled = true
		label.TextColor3 = line.color
		label.TextTransparency = options.transparency or 0
		label.Parent = gui
		if options.stroke and index == 1 then
			local stroke = Instance.new("UIStroke")
			stroke.Color = options.stroke
			stroke.Thickness = options.strokeThickness or 3
			stroke.Parent = label
		end
		y += line.height
	end
	gui.Parent = part
	return gui
end

-- Tags an instance for the client's world effects. `venue` says whose effects group it joins
-- (untagged instances belong to the party).
function BuildKit.tag(instance, name, venue)
	CollectionService:AddTag(instance, name)
	if venue then
		instance:SetAttribute("Venue", venue)
	end
	return instance
end

function BuildKit.folder(parent, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- A light beam between a part and a point `length` studs along its look direction (or `offset`).
function BuildKit.beam(part, offset: Vector3, width0: number, width1: number, color: Color3, transparency: number)
	local a0 = Instance.new("Attachment")
	a0.Name = "BeamStart"
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Name = "BeamEnd"
	a1.Position = offset
	a1.Parent = part
	local beam = Instance.new("Beam")
	beam.Name = "Shaft"
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Width0 = width0
	beam.Width1 = width1
	beam.FaceCamera = true
	beam.Segments = 1
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Color = ColorSequence.new(color)
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, transparency), NumberSequenceKeypoint.new(1, 1) })
	beam.Parent = part
	return beam
end

-- Frame-bound helpers ---------------------------------------------------------------------------
function BuildKit.framed(frame: CFrame)
	local kit = {}

	kit.frame = frame

	function kit.point(x: number, y: number, z: number): Vector3
		return frame:PointToWorldSpace(Vector3.new(x, y, z))
	end

	function kit.newPart(parent, name, size, cframe, color, material, className)
		local p = Instance.new(className or "Part")
		p.Name = name
		p.Anchored = true
		p.Size = size
		p.CFrame = frame * cframe
		p.Color = color
		p.Material = material or M.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = parent
		return p
	end
	local newPart = kit.newPart

	function kit.block(parent, name, size, position, color, material)
		return newPart(parent, name, size, CFrame.new(position), color, material)
	end

	-- Vertical cylinder standing on `base`.
	function kit.pole(parent, name, height, diameter, base, color, material)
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
	function kit.disc(parent, name, height, diameter, center, color, material)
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

	function kit.ball(parent, name, diameter, position, color, material)
		local p = newPart(parent, name, Vector3.new(diameter, diameter, diameter), CFrame.new(position), color, material)
		p.Shape = Enum.PartType.Ball
		return p
	end

	-- Thin beam between two points.
	function kit.strut(parent, name, a, b, thickness, color, material)
		local length = (b - a).Magnitude
		if length < 0.01 then
			length = 0.01
		end
		return newPart(parent, name, Vector3.new(thickness, thickness, length), CFrame.lookAt((a + b) / 2, b), color, material)
	end

	-- Painted line on the ground between two points (y given separately).
	function kit.groundLine(parent, a, b, width, color, y)
		a = Vector3.new(a.X, y, a.Z)
		b = Vector3.new(b.X, y, b.Z)
		local p = newPart(parent, "Line", Vector3.new(width, 0.04, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), color, M.SmoothPlastic)
		return BuildKit.decor(p)
	end

	kit.decor = BuildKit.decor
	kit.pointLight = BuildKit.pointLight
	kit.spotLight = BuildKit.spotLight
	kit.textSign = BuildKit.textSign
	kit.linesSign = BuildKit.linesSign
	kit.tag = BuildKit.tag
	kit.folder = BuildKit.folder
	kit.beam = BuildKit.beam
	return kit
end

BuildKit.world = BuildKit.framed(CFrame.identity)

-- Training zones ------------------------------------------------------------------------------------
-- `zone` is a record from the TrainingZones module. Both pieces are tagged for the client, which
-- recolours them per player: lit while you train there, dark red while the zone is not yours yet.
local function zoneGlow(part, zone)
	BuildKit.decor(part)
	BuildKit.tag(part, "ZoneGlow")
	part:SetAttribute("Zone", zone.id)
	return part
end

local function idleGlow(color: Color3): Color3
	return Color3.new(color.R * 0.5, color.G * 0.5, color.B * 0.5)
end

-- A two-sided board naming the zone and its HUSS Energy multiplier, at zone.sign. The client
-- rewrites the text per player (their own multiplier, or what it takes to earn the zone).
function BuildKit.zoneSign(parent, zone)
	local kit = BuildKit.world
	local f = BuildKit.folder(parent, "ZoneSign")
	local cf = zone.sign
	local board = kit.newPart(f, "Board", Vector3.new(13, 4, 0.3), cf, Color3.fromRGB(14, 16, 28), M.SmoothPlastic)
	BuildKit.decor(board)
	for _, dy in { 2.15, -2.15 } do
		zoneGlow(kit.newPart(f, "Trim", Vector3.new(13.4, 0.3, 0.5), cf * CFrame.new(0, dy, 0), idleGlow(zone.color), M.Neon), zone)
	end
	for _, dx in { -3.2, 3.2 } do -- brackets down to the backboard
		BuildKit.decor(kit.newPart(f, "Bracket", Vector3.new(0.25, 1.2, 0.25), cf * CFrame.new(dx, -2.6, 0), BuildKit.COLORS.metalDark, M.Metal))
	end
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		BuildKit.linesSign(board, face, {
			{ text = "TRAINING ZONE", color = BuildKit.COLORS.white, height = 0.34, font = Enum.Font.GothamBlack },
			{ text = "HUSS ENERGY x" .. tostring(zone.energyMult), color = zone.color, height = 0.58 },
		}, { name = "Zone" .. face.Name, pps = 30, brightness = 1.5 })
	end
	BuildKit.tag(board, "ZoneSign")
	board:SetAttribute("Zone", zone.id)
	return board
end

-- Corner marks painted on the ground around the zone.
function BuildKit.zoneCorners(parent, zone)
	local kit = BuildKit.world
	local f = BuildKit.folder(parent, "ZoneCorners")
	local y = zone.surfaceY + 0.035
	local arm, width = 6, 0.4
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local corner = Vector3.new(zone.center.X + sx * zone.cornerHalfX, y, zone.center.Z + sz * zone.cornerHalfZ)
			zoneGlow(kit.newPart(f, "Corner", Vector3.new(arm, 0.05, width), CFrame.new(corner - Vector3.new(sx * arm / 2, 0, 0)), idleGlow(zone.color), M.Neon), zone)
			zoneGlow(kit.newPart(f, "Corner", Vector3.new(width, 0.05, arm), CFrame.new(corner - Vector3.new(0, 0, sz * arm / 2)), idleGlow(zone.color), M.Neon), zone)
		end
	end
	return f
end

return BuildKit
