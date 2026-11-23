-- The east end of town: Main Street's shops, the junction with Buzzer Boulevard, the roadworks
-- where the boulevard carries on towards venues that are not built yet, and everything that
-- leads a player from the party to the club (signs, the billboard, the chevrons in the pavement).
-- The club itself is ClubBuilder's.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local BuildKit = require(script.Parent.BuildKit)

local Downtown = {}

local M = Enum.Material
local rad = math.rad
local C = BuildKit.COLORS
local world = BuildKit.world
local decor, pointLight, spotLight, textSign, tag, folder = BuildKit.decor, BuildKit.pointLight, BuildKit.spotLight, BuildKit.textSign, BuildKit.tag, BuildKit.folder
local linesSign = BuildKit.linesSign

local rng = Random.new(1717)
local SIDEWALK_Y = 0.5

local function dim(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(0, 0, 0), amount)
end

-- Shared props ------------------------------------------------------------------------------------
-- A parked car in the frame `cf` (nose towards -Z). kind: "car" | "taxi" | "limo"
local function car(parent, cf: CFrame, color: Color3, kind: string?)
	local k = BuildKit.framed(cf)
	local model = Instance.new("Model")
	model.Name = kind == "taxi" and "Taxi" or (kind == "limo" and "Limo" or "ParkedCar")
	model.Parent = parent
	local length = kind == "limo" and 21 or 11
	k.block(model, "Body", Vector3.new(5, 2.1, length), Vector3.new(0, 1.75, 0), color, M.SmoothPlastic)
	local cabin = k.block(model, "Cabin", Vector3.new(4.6, 1.8, length - 5), Vector3.new(0, 3.7, 0.4), Color3.fromRGB(24, 28, 38), M.Glass)
	cabin.Reflectance = 0.2
	for _, wz in { -(length / 2 - 2.1), length / 2 - 2.1 } do
		for _, wx in { -2.3, 2.3 } do
			local wheel = k.newPart(model, "Wheel", Vector3.new(0.9, 2.1, 2.1), CFrame.new(wx, 1.35, wz), C.black, M.SmoothPlastic)
			wheel.Shape = Enum.PartType.Cylinder
		end
	end
	for _, lx in { -1.7, 1.7 } do
		decor(k.block(model, "Tail", Vector3.new(1, 0.5, 0.2), Vector3.new(lx, 2.1, length / 2 + 0.05), Color3.fromRGB(255, 40, 40), M.Neon))
		decor(k.block(model, "Head", Vector3.new(1, 0.5, 0.2), Vector3.new(lx, 2.1, -length / 2 - 0.05), Color3.fromRGB(255, 250, 220), M.SmoothPlastic))
	end
	if kind == "taxi" then
		local sign = k.block(model, "TaxiSign", Vector3.new(2.2, 0.8, 1), Vector3.new(0, 5, 0.4), dim(Color3.fromRGB(255, 220, 120), 0.45), M.Neon)
		decor(sign)
		decor(k.block(model, "Checker", Vector3.new(5.06, 0.45, length - 1.5), Vector3.new(0, 2.2, 0), C.black, M.SmoothPlastic))
	elseif kind == "limo" then
		decor(k.block(model, "Chrome", Vector3.new(5.06, 0.2, length - 1), Vector3.new(0, 1.3, 0), Color3.fromRGB(200, 205, 215), M.Metal))
		local glow = k.block(model, "UnderGlow", Vector3.new(4, 0.15, length - 3), Vector3.new(0, 0.55, 0), C.magenta, M.Neon)
		decor(glow)
		pointLight(glow, C.magenta, 14, 1.2)
	end
	return model
end
Downtown.car = car

-- Street lamp like the ones on Main Street. `dirZ` = which way the arm reaches (+1 / -1 on Z) or,
-- with `alongX`, on X.
local function lamp(parent, base: Vector3, direction: Vector3)
	world.pole(parent, "LampPole", 22, 0.7, base, C.metal, M.Metal)
	world.strut(parent, "LampArm", base + Vector3.new(0, 21.6, 0), base + Vector3.new(0, 22.2, 0) + direction * 7, 0.5, C.metal, M.Metal)
	local head = world.newPart(parent, "LampHead", Vector3.new(1.6, 0.4, 3), CFrame.lookAt(base + Vector3.new(0, 21.9, 0) + direction * 7.5, base + Vector3.new(0, 21.9, 0) + direction * 9), C.coldLamp, M.Neon)
	decor(head)
	spotLight(head, C.coldLamp, 46, 110, 2.2, Enum.NormalId.Bottom)
	return head
end

local function streetTree(parent, spot: Vector3, height: number)
	decor(world.block(parent, "TreeGrate", Vector3.new(4.4, 0.08, 4.4), spot + Vector3.new(0, SIDEWALK_Y + 0.04, 0), C.metalDark, M.DiamondPlate))
	local trunk = world.pole(parent, "TreeTrunk", height, 0.9, spot, Color3.fromRGB(56, 42, 34), M.Wood)
	trunk.CastShadow = false
	for i = 1, 3 do
		local leaf = world.ball(parent, "TreeLeaves", rng:NextNumber(5.5, 7.5), spot + Vector3.new(rng:NextNumber(-1.4, 1.4), height + rng:NextNumber(-0.5, 2.2), rng:NextNumber(-1.4, 1.4)), Color3.fromRGB(24 + i * 3, 62 + i * 6, 44), M.Grass)
		decor(leaf, true)
	end
end

local function bin(parent, spot: Vector3)
	world.pole(parent, "Bin", 3, 1.9, spot + Vector3.new(0, SIDEWALK_Y, 0), Color3.fromRGB(40, 52, 48), M.Metal)
	decor(world.pole(parent, "BinRim", 0.25, 2.1, spot + Vector3.new(0, SIDEWALK_Y + 3, 0), C.metalDark, M.Metal))
end

local function bench(parent, cf: CFrame)
	local k = BuildKit.framed(cf)
	k.block(parent, "BenchSeat", Vector3.new(8, 0.35, 2), Vector3.new(0, 1.9, 0), C.wood, M.WoodPlanks)
	k.block(parent, "BenchBack", Vector3.new(8, 1.5, 0.35), Vector3.new(0, 3, 0.9), C.wood, M.WoodPlanks)
	for _, dx in { -3.4, 3.4 } do
		k.block(parent, "BenchLeg", Vector3.new(0.35, 1.5, 1.8), Vector3.new(dx, 1.05, 0), C.metalDark, M.Metal)
	end
end

-- Buildings ---------------------------------------------------------------------------------------
-- Everything is written in the building's own frame: the origin is the middle of the front edge on
-- the ground, the front faces -Z and the body runs back along +Z.
--
-- spec: width, depth, height, color, material, groundHeight (height of the street-level storey),
--       floors (storeys above it), windows = { front = n, back = n, xNeg = n, xPos = n } columns
--       per face, lit (0..1 share of lit windows), trim
local function building(parent, cf: CFrame, spec)
	local k = BuildKit.framed(cf)
	local w, d, h = spec.width, spec.depth, spec.height
	local model = Instance.new("Model")
	model.Name = spec.name or "Building"
	model.Parent = parent
	k.block(model, "Body", Vector3.new(w, h, d), Vector3.new(0, h / 2, d / 2), spec.color, spec.material or M.Brick)
	local trim = spec.trim or dim(spec.color, 0.35)
	decor(k.block(model, "Cornice", Vector3.new(w + 1.2, 1.2, d + 1.2), Vector3.new(0, h + 0.4, d / 2), trim, M.Concrete), true)
	decor(k.block(model, "Parapet", Vector3.new(w + 0.4, 1.6, d + 0.4), Vector3.new(0, h + 1.7, d / 2), dim(spec.color, 0.2), spec.material or M.Brick), true)

	local ground = spec.groundHeight or 0
	local floors = spec.floors or 0
	if floors > 0 then
		local storey = (h - ground - 2) / floors
		local winH = math.min(storey * 0.58, 7)
		decor(k.block(model, "Belt", Vector3.new(w + 0.5, 0.6, d + 0.5), Vector3.new(0, ground + 0.6, d / 2), trim, M.Concrete))
		local faces = spec.windows or {}
		local function column(count: number, span: number, i: number): (number, number)
			local pitch = span / count
			return -span / 2 + pitch * (i - 0.5), math.min(pitch * 0.6, 5.5)
		end
		for floor = 1, floors do
			local y = ground + 1 + (floor - 0.5) * storey
			for face, count in faces do
				for i = 1, count do
					local lit = rng:NextNumber() < (spec.lit or 0.35)
					local color = lit and dim(rng:NextNumber() < 0.75 and C.warmWindow or C.coolWindow, rng:NextNumber(0.1, 0.4)) or C.glassDark
					local size, position
					if face == "front" or face == "back" then
						local x, winW = column(count, w - 3, i)
						size = Vector3.new(winW, winH, 0.3)
						position = Vector3.new(x, y, face == "front" and -0.1 or d + 0.1)
					else
						local z, winW = column(count, d - 3, i)
						size = Vector3.new(0.3, winH, winW)
						position = Vector3.new(face == "xNeg" and -w / 2 - 0.1 or w / 2 + 0.1, y, d / 2 + z)
					end
					local win = k.block(model, "Window", size, position, color, lit and M.Neon or M.SmoothPlastic)
					decor(win)
					if not lit then
						win.Reflectance = 0.12
					end
				end
			end
		end
	end
	return k, model
end

-- Street-level shopfront on a building's front face. options: sign, signColor, signFont, open,
-- awning (colour), door ("left" | "right"), glow (interior colour), tagline
local function shopfront(k, model, width: number, options)
	local open = options.open
	local glow = options.glow or C.warmWindow
	local doorSide = options.door == "left" and -1 or 1
	local windowW = width - 11
	local windowX = -doorSide * 3.2
	-- Display window.
	decor(k.block(model, "WindowFrame", Vector3.new(windowW + 1, 8.6, 0.5), Vector3.new(windowX, 5.6, -0.15), C.metalDark, M.Metal), true)
	if open then
		local pane = k.block(model, "ShopWindow", Vector3.new(windowW, 7.6, 0.3), Vector3.new(windowX, 5.6, -0.35), dim(glow, 0.62), M.Neon)
		decor(pane)
		for i = 1, 3 do -- shelves and stock in silhouette
			decor(k.block(model, "Shelf", Vector3.new(windowW * 0.26, rng:NextNumber(2.5, 5.5), 0.2), Vector3.new(windowX - windowW / 2 + windowW * (i - 0.5) / 3, 3.2 + rng:NextNumber(0, 1), -0.55), dim(glow, 0.9), M.SmoothPlastic))
		end
		local light = k.block(model, "ShopLight", Vector3.new(1, 1, 1), Vector3.new(windowX, 6, -5), C.black, M.SmoothPlastic)
		decor(light)
		light.Transparency = 1
		pointLight(light, glow, 26, 1.1)
	else
		local shutter = k.block(model, "Shutter", Vector3.new(windowW, 7.6, 0.3), Vector3.new(windowX, 5.6, -0.35), Color3.fromRGB(72, 76, 86), M.Metal)
		decor(shutter, true)
		if options.graffiti then
			textSign(shutter, Enum.NormalId.Front, options.graffiti, options.graffitiColor or C.orange, { font = Enum.Font.PermanentMarker, lightInfluence = 0.8, transparency = 0.15, pps = 18 })
		end
	end
	-- Door.
	local doorX = doorSide * (width / 2 - 4.2)
	decor(k.block(model, "DoorFrame", Vector3.new(5.4, 9.6, 0.5), Vector3.new(doorX, 5.1, -0.15), C.metalDark, M.Metal), true)
	decor(k.block(model, "Door", Vector3.new(4.4, 8.8, 0.3), Vector3.new(doorX, 4.9, -0.35), open and dim(glow, 0.72) or Color3.fromRGB(34, 30, 34), open and M.Neon or M.Wood))
	local openSign = k.block(model, "OpenSign", Vector3.new(3, 1.1, 0.2), Vector3.new(doorX, 7.6, -0.55), C.black, M.SmoothPlastic)
	decor(openSign)
	textSign(openSign, Enum.NormalId.Front, open and "OPEN" or "CLOSED", open and C.lime or Color3.fromRGB(255, 80, 80), { font = Enum.Font.GothamBlack, brightness = open and 2 or 0.6, pps = 30 })
	-- Awning.
	if options.awning then
		local awning = k.newPart(model, "Awning", Vector3.new(width - 3, 0.4, 5), CFrame.new(0, 10.6, -2.3) * CFrame.Angles(rad(-16), 0, 0), options.awning, M.Fabric)
		decor(awning, true)
		decor(k.block(model, "AwningValance", Vector3.new(width - 3, 0.9, 0.3), Vector3.new(0, 9.5, -4.7), dim(options.awning, 0.25), M.Fabric))
	end
	-- Sign.
	local signColor = options.signColor or C.pink
	local board = k.block(model, "SignBoard", Vector3.new(width - 5, 3.6, 0.6), Vector3.new(0, 13.4, -0.5), C.black, M.SmoothPlastic)
	decor(board, true)
	textSign(board, Enum.NormalId.Front, options.sign, signColor, { font = options.signFont or Enum.Font.Bangers, brightness = open and 2.2 or 1.3, pps = 26, stroke = dim(signColor, 0.75), strokeThickness = 2 })
	for _, y in { 11.5, 15.3 } do
		decor(k.block(model, "SignTrim", Vector3.new(width - 4.6, 0.22, 0.8), Vector3.new(0, y, -0.5), open and signColor or dim(signColor, 0.5), M.Neon))
	end
	if options.tagline then
		local tagBoard = k.block(model, "Tagline", Vector3.new(windowW - 2, 1.3, 0.2), Vector3.new(windowX, 1.2, -0.6), C.black, M.SmoothPlastic)
		decor(tagBoard)
		tagBoard.Transparency = 1
		textSign(tagBoard, Enum.NormalId.Front, options.tagline, Color3.fromRGB(240, 240, 250), { font = Enum.Font.GothamBold, lightInfluence = 0.3, pps = 26 })
	end
end

local function roofClutter(k, model, width: number, depth: number, height: number)
	local top = height + 2.5
	for _ = 1, rng:NextInteger(1, 3) do
		decor(k.block(model, "AcUnit", Vector3.new(rng:NextNumber(3, 5), 2.2, rng:NextNumber(3, 4.5)), Vector3.new(rng:NextNumber(-width / 2 + 4, width / 2 - 4), top + 1.1, rng:NextNumber(depth * 0.3, depth - 4)), Color3.fromRGB(84, 88, 98), M.Metal), true)
	end
	decor(k.pole(model, "Vent", 3.4, 0.9, Vector3.new(rng:NextNumber(-width / 2 + 3, width / 2 - 3), top, rng:NextNumber(depth * 0.4, depth - 3)), C.metal, M.Metal), true)
end

-- Main Street's south side: three shops and the arcade on the corner ----------------------------------
local function buildShops(f)
	local frontZ = WorldSpec.Street.farSidewalkZ - 6 -- -86

	world.block(f, "ShopApron", Vector3.new(124, SIDEWALK_Y, 2.4), Vector3.new(160, SIDEWALK_Y / 2, frontZ + 1), C.concrete, M.Concrete)

	local function shopFrame(centerX: number): CFrame
		-- Faces the street (+Z); the body runs back towards -Z.
		return CFrame.new(centerX, 0, frontZ) * CFrame.Angles(0, math.pi, 0)
	end

	-- 24H MART: the only place open besides the party and the club.
	local k1, mart = building(f, shopFrame(115), { name = "Mart", width = 30, depth = 30, height = 17, color = Color3.fromRGB(86, 96, 92), material = M.Concrete })
	shopfront(k1, mart, 30, { sign = "24H MART", signColor = C.lime, open = true, awning = Color3.fromRGB(40, 120, 84), door = "right", glow = Color3.fromRGB(230, 255, 220), tagline = "SNACKS  ·  SPORTS DRINKS  ·  SPARE LUNGS" })
	roofClutter(k1, mart, 30, 30, 17)
	-- Vending machine and an ice box outside.
	local vend = k1.block(mart, "Vending", Vector3.new(4, 7, 3), Vector3.new(-12.8, SIDEWALK_Y + 3.5, -2), Color3.fromRGB(40, 90, 200), M.SmoothPlastic)
	local vendFace = k1.block(mart, "VendingFace", Vector3.new(3.2, 4.4, 0.2), Vector3.new(-12.8, SIDEWALK_Y + 4.4, -3.55), dim(C.cyan, 0.3), M.Neon)
	decor(vendFace)
	textSign(vendFace, Enum.NormalId.Front, "HUSS\nCOLA", C.white, { font = Enum.Font.Bangers, pps = 30, stroke = Color3.fromRGB(20, 40, 120), strokeThickness = 2 })
	pointLight(vendFace, C.cyan, 12, 0.8)
	vend.CastShadow = false
	k1.block(mart, "IceBox", Vector3.new(5, 3.2, 2.6), Vector3.new(-6.6, SIDEWALK_Y + 1.6, -1.6), C.white, M.SmoothPlastic)

	-- Gated service alley between the mart and the sneaker shop.
	local gateX = 132
	for _, dx in { -1.7, 1.7 } do
		world.pole(f, "AlleyGatePost", 10, 0.4, Vector3.new(gateX + dx, 0, frontZ - 1.5), Color3.fromRGB(110, 114, 124), M.Metal)
	end
	local gate = world.block(f, "AlleyGate", Vector3.new(3.6, 9.6, 0.15), Vector3.new(gateX, 5, frontZ - 1.5), Color3.fromRGB(110, 114, 124), M.DiamondPlate)
	gate.Transparency = 0.5
	gate.CastShadow = false
	world.pole(f, "TrashCan", 3.2, 1.8, Vector3.new(gateX - 0.3, 0, frontZ - 6), Color3.fromRGB(70, 74, 82), M.Metal)

	-- ANKLE BREAKERS: closed. Everyone who works here is at the club.
	local k2, kicks = building(f, shopFrame(147), { name = "Sneakers", width = 26, depth = 30, height = 21, color = C.brick, material = M.Brick, groundHeight = 16, floors = 0 })
	shopfront(k2, kicks, 26, { sign = "ANKLE BREAKERS", signColor = C.orange, open = false, door = "left", graffiti = "gone 2 OVERTIME", graffitiColor = C.pink, tagline = "SNEAKERS  ·  RESTOCK NEVER" })
	roofClutter(k2, kicks, 26, 30, 21)
	-- A sale that never ended.
	local sale = k2.block(kicks, "SaleSign", Vector3.new(14, 2.6, 0.3), Vector3.new(0, 18.2, -0.4), C.black, M.SmoothPlastic)
	decor(sale)
	textSign(sale, Enum.NormalId.Front, "EVERYTHING MUST GO  ·  (everyone did)", dim(C.orange, 0.1), { font = Enum.Font.Bangers, brightness = 1.5, pps = 26 })

	-- FULL COURT PIZZA: open late.
	local k3, pizza = building(f, shopFrame(173), { name = "Pizza", width = 26, depth = 30, height = 17, color = Color3.fromRGB(118, 70, 54), material = M.Brick })
	shopfront(k3, pizza, 26, { sign = "FULL COURT PIZZA", signColor = Color3.fromRGB(255, 96, 70), open = true, awning = Color3.fromRGB(170, 40, 40), door = "right", glow = Color3.fromRGB(255, 190, 120), tagline = "OPEN LATE  ·  SLICES THE SIZE OF A BACKBOARD" })
	roofClutter(k3, pizza, 26, 30, 17)
	-- A neon slice on the roof edge, and two tables nobody is sitting at.
	local slice = k3.newPart(pizza, "NeonSlice", Vector3.new(0.5, 6, 5), CFrame.new(-8, 21.4, 1) * CFrame.Angles(0, rad(90), rad(180)), dim(C.gold, 0.1), M.Neon, "WedgePart")
	decor(slice)
	for _, spot in { Vector3.new(-1.6, 21.6, 0.6), Vector3.new(0.2, 20.4, 0.6), Vector3.new(-0.6, 22.6, 0.6) } do
		decor(k3.ball(pizza, "Pepperoni", 0.9, spot + Vector3.new(-7.6, 0, 0), Color3.fromRGB(230, 50, 40), M.Neon))
	end
	for i, tx in { -6, 2 } do
		k3.pole(pizza, "TableLeg", 2.6, 0.4, Vector3.new(tx, SIDEWALK_Y, -2.6), C.metal, M.Metal)
		decor(k3.disc(pizza, "TableTop", 0.3, 3.2, Vector3.new(tx, SIDEWALK_Y + 2.75, -2.6), i == 1 and Color3.fromRGB(200, 60, 50) or C.white, M.SmoothPlastic), true)
		for _, cz in { -1.9, 1.9 } do
			decor(k3.block(pizza, "Chair", Vector3.new(1.6, 1.8, 1.6), Vector3.new(tx + cz * 1.3, SIDEWALK_Y + 0.9, -2.6), C.metalDark, M.Metal), true)
		end
	end

	-- The corner: BUZZER BEATER ARCADE with flats above it.
	local k4, arcade = building(f, shopFrame(204), {
		name = "Arcade", width = 36, depth = 34, height = 40, color = C.brickDark, material = M.Brick,
		groundHeight = 16, floors = 3, windows = { front = 5, xNeg = 4 }, lit = 0.4,
	})
	shopfront(k4, arcade, 36, { sign = "BUZZER BEATER ARCADE", signColor = C.cyan, open = true, door = "left", glow = Color3.fromRGB(150, 110, 255), tagline = "INSERT COIN  ·  HIGH SCORE: NOT YOURS" })
	roofClutter(k4, arcade, 36, 34, 40)
	-- Cabinets glowing behind the glass.
	for i = 1, 5 do
		local screen = k4.block(arcade, "ArcadeScreen", Vector3.new(2.6, 2.2, 0.2), Vector3.new(-9 + i * 4.4, 5.2, -0.6), dim(BuildKit.PARTY_PALETTE[i], 0.2), M.Neon)
		decor(screen)
		tag(screen, "Flicker")
		screen:SetAttribute("FlickerStyle", "tv")
	end
	-- Fire escape on the boulevard side (the frame's -X is east here).
	for level = 1, 3 do
		local y = 16 + level * 7.3 - 2
		decor(k4.block(arcade, "FireEscape", Vector3.new(3.2, 0.3, 12), Vector3.new(-19.7, y, 14), C.metalDark, M.DiamondPlate), true)
		decor(k4.block(arcade, "FireEscapeRail", Vector3.new(0.2, 3, 12), Vector3.new(-21.2, y + 1.6, 14), C.metalDark, M.Metal))
		if level < 3 then
			decor(k4.strut(arcade, "FireEscapeStair", Vector3.new(-19.7, y, 9), Vector3.new(-19.7, y + 7.3, 19), 0.5, C.metalDark, M.Metal))
		end
	end
	-- Water tank.
	k4.pole(arcade, "WaterTank", 7, 7, Vector3.new(8, 45.5, 22), Color3.fromRGB(92, 70, 56), M.WoodPlanks)
	for _, leg in { Vector3.new(5.6, 42.5, 19.6), Vector3.new(10.4, 42.5, 19.6), Vector3.new(5.6, 42.5, 24.4), Vector3.new(10.4, 42.5, 24.4) } do
		decor(k4.pole(arcade, "TankLeg", 3, 0.4, leg, C.metalDark, M.Metal))
	end
end

-- Main Street's north side: the bus stop, the diner on the corner -------------------------------------
local function buildNorthSide(f)
	local frontZ = WorldSpec.Street.nearSidewalkZ + 6 -- -34

	world.block(f, "DinerApron", Vector3.new(44, SIDEWALK_Y, 2.4), Vector3.new(201, SIDEWALK_Y / 2, frontZ - 1), C.concrete, M.Concrete)

	-- THE BENCH: a diner for people who are not at the club.
	local k, diner = building(f, CFrame.new(201, 0, frontZ), {
		name = "Diner", width = 42, depth = 40, height = 44, color = Color3.fromRGB(84, 62, 66), material = M.Brick,
		groundHeight = 16, floors = 3, windows = { front = 6, xPos = 5 }, lit = 0.32,
	})
	shopfront(k, diner, 42, { sign = "THE BENCH  ·  DINER", signColor = Color3.fromRGB(255, 120, 150), open = true, awning = Color3.fromRGB(150, 46, 70), door = "left", glow = Color3.fromRGB(255, 214, 170), tagline = "ALL-NIGHT BREAKFAST FOR BENCHWARMERS" })
	roofClutter(k, diner, 42, 40, 44)
	-- Booth silhouettes in the window.
	for i = 1, 3 do
		decor(k.ball(diner, "Customer", 1.7, Vector3.new(-6 + i * 6.5, 4.4, -0.62), Color3.fromRGB(30, 24, 28), M.SmoothPlastic))
	end
	-- Faded mural on the wall you walk towards on the way to the club.
	local mural = k.block(diner, "Mural", Vector3.new(0.2, 18, 32), Vector3.new(-21.12, 30, 20), C.black, M.SmoothPlastic)
	decor(mural)
	mural.Transparency = 1
	textSign(mural, Enum.NormalId.Left, "EVERYBODY'S\nAT OVERTIME", Color3.fromRGB(236, 226, 206), { font = Enum.Font.Bangers, lightInfluence = 1, transparency = 0.25, pps = 12 })

	-- Hoarding along the boulevard north of the diner: the lot behind it is a building site.
	local hoardX = WorldSpec.Avenue.sidewalkWestX - 0.5
	local hoard = world.block(f, "Hoarding", Vector3.new(1, 11, 56), Vector3.new(hoardX, 5.5, 34), Color3.fromRGB(70, 96, 120), M.WoodPlanks)
	decor(world.block(f, "HoardingCap", Vector3.new(1.4, 0.4, 56), Vector3.new(hoardX, 11.2, 34), C.amber, M.SmoothPlastic), true)
	for i, z in { 16, 28 } do
		local poster = world.block(f, "Poster", Vector3.new(0.15, 6, 8), Vector3.new(hoardX + 0.58, 5.5, z), i == 1 and Color3.fromRGB(240, 236, 220) or C.black, M.SmoothPlastic)
		decor(poster)
		if i == 1 then
			linesSign(poster, Enum.NormalId.Right, {
				{ text = "LOST:", color = Color3.fromRGB(200, 40, 50), height = 0.26 },
				{ text = "MY FRIENDS", color = Color3.fromRGB(30, 24, 30), height = 0.36 },
				{ text = "last seen at OVERTIME", color = Color3.fromRGB(30, 24, 30), height = 0.2, font = Enum.Font.GothamBold },
			}, { lightInfluence = 0.5, pps = 22 })
		else
			linesSign(poster, Enum.NormalId.Right, {
				{ text = "DJ LUNGS", color = C.gold, height = 0.52 },
				{ text = "ALL NIGHT  ·  EVERY NIGHT", color = C.white, height = 0.22 },
			}, { lightInfluence = 0.5, pps = 22 })
		end
	end
	local blocker = world.block(f, "HoardingBlocker", Vector3.new(1, 70, 56), Vector3.new(hoardX, 46, 34), C.black, M.SmoothPlastic)
	blocker.Transparency = 1
	blocker.CanQuery = false
	blocker.CastShadow = false
	hoard.CastShadow = false

	-- Bus stop: the last bus left hours ago.
	local sx, sz = 122, -39.5
	local stop = folder(f, "BusStop")
	world.block(stop, "ShelterRoof", Vector3.new(14, 0.4, 5), Vector3.new(sx, 9.6, sz + 0.5), C.metalDark, M.Metal)
	local back = world.block(stop, "ShelterGlass", Vector3.new(14, 7.6, 0.25), Vector3.new(sx, 5.2, sz + 2.6), C.cyan, M.Glass)
	back.Transparency = 0.7
	for _, dx in { -6.8, 6.8 } do
		world.pole(stop, "ShelterPost", 9.2, 0.35, Vector3.new(sx + dx, SIDEWALK_Y, sz + 2.6), C.metalDark, M.Metal)
		world.pole(stop, "ShelterPost", 9.2, 0.35, Vector3.new(sx + dx, SIDEWALK_Y, sz - 1.6), C.metalDark, M.Metal)
	end
	bench(stop, CFrame.new(sx - 2, SIDEWALK_Y - 0.3, sz + 1.4))
	local ad = world.block(stop, "AdPanel", Vector3.new(0.4, 6.4, 4.2), Vector3.new(sx + 6.8, 4.9, sz + 0.5), Color3.fromRGB(250, 246, 235), M.Neon)
	decor(ad)
	ad.Color = dim(Color3.fromRGB(250, 246, 235), 0.5)
	linesSign(ad, Enum.NormalId.Left, {
		{ text = "OVERTIME", color = Color3.fromRGB(30, 20, 40), height = 0.34 },
		{ text = "the club at the end", color = Color3.fromRGB(30, 20, 40), height = 0.16, font = Enum.Font.GothamBold },
		{ text = "of Main Street", color = Color3.fromRGB(30, 20, 40), height = 0.16, font = Enum.Font.GothamBold },
		{ text = ">>>", color = Color3.fromRGB(200, 40, 110), height = 0.24 },
	}, { pps = 30 })
	pointLight(ad, Color3.fromRGB(255, 240, 220), 14, 0.7)
	local busSign = world.block(stop, "BusSign", Vector3.new(2.2, 2.2, 0.2), Vector3.new(sx - 8.6, 10.2, sz + 2.6), Color3.fromRGB(40, 90, 200), M.SmoothPlastic)
	decor(busSign)
	world.pole(stop, "BusSignPost", 11, 0.3, Vector3.new(sx - 8.6, SIDEWALK_Y, sz + 2.6), C.metal, M.Metal)
	linesSign(busSign, Enum.NormalId.Front, {
		{ text = "BUS", color = C.white, height = 0.56, font = Enum.Font.GothamBlack },
		{ text = "last one left", color = C.white, height = 0.26, font = Enum.Font.GothamBold },
	}, { pps = 30, lightInfluence = 0.4 })

	streetTree(f, Vector3.new(170, 0, -37.5), 8.5)
end

-- Buzzer Boulevard and the junction ---------------------------------------------------------------
local function buildAvenue(f)
	local a = WorldSpec.Avenue
	local street = WorldSpec.Street
	local midX = (a.westX + a.eastX) / 2
	local roadW = a.eastX - a.westX
	local av = folder(f, "Boulevard")

	-- The road runs well past the roadworks, so the town visibly carries on into the dark.
	local road = world.block(av, "Road", Vector3.new(roadW, 0.3, 440), Vector3.new(midX, 0.15, -30), C.road, M.Asphalt)
	road.CastShadow = false
	world.block(av, "SidewalkWestNorth", Vector3.new(8, 0.5, 216), Vector3.new(a.sidewalkWestX + 4, 0.25, street.nearSidewalkZ + 4 + 108), C.concrete, M.Concrete)
	world.block(av, "SidewalkWestSouth", Vector3.new(8, 0.5, 166), Vector3.new(a.sidewalkWestX + 4, 0.25, street.farSidewalkZ - 4 - 83), C.concrete, M.Concrete)
	-- East side: dark stone in front of the club, plain concrete beyond it.
	local eastW = a.forecourtEastX - a.eastX
	world.block(av, "Forecourt", Vector3.new(eastW, 0.5, 122), Vector3.new(a.eastX + eastW / 2, 0.25, street.roadZ), Color3.fromRGB(46, 46, 58), M.Slate)
	world.block(av, "SidewalkEastNorth", Vector3.new(eastW, 0.5, 190), Vector3.new(a.eastX + eastW / 2, 0.25, 1 + 95), C.concrete, M.Concrete)
	world.block(av, "SidewalkEastSouth", Vector3.new(eastW, 0.5, 130), Vector3.new(a.eastX + eastW / 2, 0.25, -121 - 65), C.concrete, M.Concrete)
	-- Brass edge with a line of light along the forecourt kerb.
	decor(world.block(av, "ForecourtEdge", Vector3.new(0.5, 0.06, 122), Vector3.new(a.eastX + 0.6, SIDEWALK_Y + 0.03, street.roadZ), dim(C.gold, 0.2), M.Neon))

	local y = 0.32
	for z = -232, 176, 14 do -- dashed centre line, left out across the junction
		if z < -92 or z > -28 then
			world.groundLine(av, Vector3.new(midX, 0, z - 3.5), Vector3.new(midX, 0, z + 3.5), 0.5, Color3.fromRGB(200, 170, 70), y)
		end
	end
	-- Zebra crossing from Main Street straight to the club's door.
	for x = a.westX + 3, a.eastX - 3, 4.3 do
		decor(world.newPart(av, "Crosswalk", Vector3.new(2.2, 0.04, 18), CFrame.new(x, y, street.roadZ), C.line, M.SmoothPlastic))
	end
	-- ... and across the mouth of Main Street.
	for z = street.roadZ - 13.5, street.roadZ + 13.5, 4.5 do
		decor(world.newPart(av, "Crosswalk", Vector3.new(8, 0.04, 2.2), CFrame.new(a.westX - 9, y, z), C.line, M.SmoothPlastic))
	end
	-- Manholes, one of them steaming.
	for i, spot in { Vector3.new(244, 0, -24), Vector3.new(250, 0, -92), Vector3.new(188, 0, -66) } do
		local cover = world.disc(av, "Manhole", 0.05, 4.2, Vector3.new(spot.X, 0.325, spot.Z), Color3.fromRGB(52, 54, 62), M.DiamondPlate)
		decor(cover)
		if i == 1 then
			local steam = Instance.new("ParticleEmitter")
			steam.Name = "Steam"
			steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
			steam.Color = ColorSequence.new(Color3.fromRGB(200, 205, 225))
			steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 6) })
			steam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(0.5, 0.86), NumberSequenceKeypoint.new(1, 1) })
			steam.Lifetime = NumberRange.new(3, 4.5)
			steam.Rate = 4
			steam.Speed = NumberRange.new(2.5, 4)
			steam.SpreadAngle = Vector2.new(14, 14)
			steam.EmissionDirection = Enum.NormalId.Right -- the disc's axis is its X: straight up
			steam.Rotation = NumberRange.new(0, 360)
			steam.RotSpeed = NumberRange.new(-20, 20)
			steam.LightInfluence = 1
			steam.Parent = cover
		end
	end

	-- Traffic signals, blinking amber at this hour, and the street names.
	local function signalHead(position: Vector3, facing: Vector3, phase: number)
		local cf = CFrame.lookAt(position, position + facing)
		decor(world.newPart(av, "SignalHead", Vector3.new(1.7, 4.8, 1.3), cf, C.black, M.SmoothPlastic), true)
		for i, color in { Color3.fromRGB(60, 16, 16), C.amber, Color3.fromRGB(14, 50, 24) } do
			local lens = world.newPart(av, "SignalLens", Vector3.new(1, 1, 0.2), cf * CFrame.new(0, 1.5 - (i - 1) * 1.5, -0.72), color, i == 2 and M.Neon or M.SmoothPlastic)
			decor(lens)
			if i == 2 then
				tag(lens, "Flicker")
				lens:SetAttribute("FlickerStyle", "blink")
				lens:SetAttribute("Phase", phase)
				pointLight(lens, C.amber, 16, 1.4)
			end
		end
	end
	local corner = Vector3.new(a.sidewalkWestX + 4, SIDEWALK_Y, street.nearSidewalkZ + 2)
	world.pole(av, "SignalPole", 21, 0.8, corner, C.metalDark, M.Metal)
	world.strut(av, "SignalArm", corner + Vector3.new(0, 20, 0), corner + Vector3.new(20, 20.6, 0), 0.5, C.metalDark, M.Metal)
	signalHead(corner + Vector3.new(11, 18, 0), Vector3.new(0, 0, 1), 0)
	signalHead(corner + Vector3.new(19, 18, 0), Vector3.new(0, 0, -1), 0)
	signalHead(corner + Vector3.new(-0.2, 14, -1.2), Vector3.new(-1, 0, 0), 0.5)
	local southCorner = Vector3.new(a.sidewalkWestX + 4, SIDEWALK_Y, street.farSidewalkZ - 2)
	world.pole(av, "SignalPole", 15, 0.7, southCorner, C.metalDark, M.Metal)
	signalHead(southCorner + Vector3.new(0, 12.5, 1.2), Vector3.new(-1, 0, 0), 0.5)
	for i, entry in { { "MAIN ST", Vector3.new(1, 0, 0) }, { "BUZZER BLVD", Vector3.new(0, 0, 1) } } do
		local base = corner + Vector3.new(0, 15.6 + i * 1.5, 0)
		local blade = world.newPart(av, "StreetName", Vector3.new(0.2, 1.3, 7.5), CFrame.lookAt(base, base + entry[2]), Color3.fromRGB(24, 110, 70), M.SmoothPlastic)
		decor(blade)
		for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
			textSign(blade, face, entry[1], C.white, { font = Enum.Font.GothamBlack, lightInfluence = 0.35, pps = 30 })
		end
	end

	lamp(av, Vector3.new(a.sidewalkWestX + 2.5, 0, -100), Vector3.new(1, 0, 0))
	lamp(av, Vector3.new(a.sidewalkWestX + 2.5, 0, 9), Vector3.new(1, 0, 0))
end

-- Roadworks: the boulevard carries on to venues that are not built yet ---------------------------------
local function buildRoadworks(f, z: number, direction: number, eastX: number, withDigger: boolean)
	local a = WorldSpec.Avenue
	local rw = folder(f, "Roadworks")
	local westX = a.sidewalkWestX
	local width = eastX - westX
	local midX = (westX + eastX) / 2
	local fenceColor = Color3.fromRGB(110, 114, 124)
	local fenceZ = z + direction * 2

	-- Site fence (and an invisible wall above it: this is the edge of the map for now).
	local posts = math.floor(width / 9 + 0.5)
	for i = 0, posts do
		world.pole(rw, "SitePost", 11, 0.35, Vector3.new(westX + width * i / posts, 0, fenceZ), fenceColor, M.Metal)
	end
	local mesh = world.block(rw, "SiteFence", Vector3.new(width, 10.4, 0.12), Vector3.new(midX, 5.6, fenceZ), fenceColor, M.DiamondPlate)
	mesh.Transparency = 0.62
	mesh.CastShadow = false
	local blocker = world.block(rw, "SiteBlocker", Vector3.new(width + 4, 90, 1), Vector3.new(midX, 45, fenceZ), C.black, M.SmoothPlastic)
	blocker.Transparency = 1
	blocker.CanQuery = false
	blocker.CastShadow = false

	-- Barriers, barrels and flashing lights on the road.
	for i = 0, 2 do
		local bx = a.westX + 5.4 + i * 10.6
		local barrier = world.block(rw, "Barrier", Vector3.new(9.6, 3, 2.2), Vector3.new(bx, 1.8, z), Color3.fromRGB(196, 196, 200), M.Concrete)
		decor(world.block(rw, "BarrierStripe", Vector3.new(9.7, 0.8, 2.3), Vector3.new(bx, 2.4, z), C.amber, M.SmoothPlastic), true)
		local beacon = world.ball(rw, "Beacon", 0.9, Vector3.new(bx, 3.8, z), C.amber, M.Neon)
		decor(beacon)
		tag(beacon, "Flicker")
		beacon:SetAttribute("FlickerStyle", "blink")
		beacon:SetAttribute("Phase", i * 0.33)
		pointLight(beacon, C.amber, 14, 1.6)
		barrier.CastShadow = false
	end
	local barrelXs = { a.westX - 4, a.eastX + 2 }
	if eastX > a.eastX + 14 then
		table.insert(barrelXs, a.eastX + 11)
	end
	for i, bx in barrelXs do
		local base = Vector3.new(bx, SIDEWALK_Y, z - direction * (0.5 + (i % 2)))
		world.pole(rw, "Barrel", 3.6, 2.3, base, C.orange, M.SmoothPlastic)
		decor(world.pole(rw, "BarrelBand", 0.5, 2.36, base + Vector3.new(0, 2.2, 0), C.white, M.SmoothPlastic))
		decor(world.pole(rw, "BarrelBand", 0.5, 2.36, base + Vector3.new(0, 1, 0), C.white, M.SmoothPlastic))
	end

	-- Signs, facing the junction.
	local facing = Vector3.new(0, 0, -direction)
	local closed = world.newPart(rw, "RoadClosed", Vector3.new(12, 3.6, 0.3), CFrame.lookAt(Vector3.new(midX - 6, 6.2, z + direction * 1.2), Vector3.new(midX - 6, 6.2, z + direction * 1.2) + facing), C.amber, M.SmoothPlastic)
	decor(closed, true)
	textSign(closed, Enum.NormalId.Front, "ROAD CLOSED", C.black, { font = Enum.Font.GothamBlack, lightInfluence = 0.5, pps = 26 })
	for _, dx in { -5, 5 } do
		world.pole(rw, "SignLeg", 4.6, 0.3, Vector3.new(midX - 6 + dx, 0, z + direction * 1.2), C.metalDark, M.Metal)
	end
	local soonCenter = Vector3.new(midX + 9, 9.5, fenceZ - direction * 0.3)
	local soon = world.newPart(rw, "ComingSoon", Vector3.new(20, 7, 0.4), CFrame.lookAt(soonCenter, soonCenter + facing), C.black, M.SmoothPlastic)
	decor(soon, true)
	linesSign(soon, Enum.NormalId.Front, {
		{ text = "NEW VENUE", color = C.pink, height = 0.5 },
		{ text = "UNDER CONSTRUCTION  ·  COMING SOON", color = C.white, height = 0.22 },
	}, { brightness = 1.8, pps = 22, stroke = Color3.fromRGB(110, 10, 60), strokeThickness = 2 })
	for i = 0, 9 do -- hazard stripes along the bottom of the board
		local stripeCF = CFrame.lookAt(soonCenter, soonCenter + facing) * CFrame.new(-9 + i * 2, -3.9, -0.05)
		decor(world.newPart(rw, "Hazard", Vector3.new(1, 0.7, 0.42), stripeCF, i % 2 == 0 and C.amber or C.black, M.SmoothPlastic))
	end

	-- What is being built is still a pile of dirt and a digger.
	local beyond = z + direction * 16
	for _ = 1, 3 do
		local pile = world.ball(rw, "DirtPile", rng:NextNumber(8, 13), Vector3.new(rng:NextNumber(a.westX + 4, a.eastX - 4), -1.5, beyond + direction * rng:NextNumber(0, 18)), Color3.fromRGB(64, 52, 44), M.Ground)
		decor(pile, true)
	end
	if withDigger then
		local k = BuildKit.framed(CFrame.new(midX + 4, 0, beyond + direction * 4) * CFrame.Angles(0, rad(direction > 0 and 150 or -40), 0))
		local digger = Instance.new("Model")
		digger.Name = "Digger"
		digger.Parent = rw
		decor(k.block(digger, "Tracks", Vector3.new(7, 2, 11), Vector3.new(0, 1, 0), C.metalDark, M.Metal), true)
		decor(k.block(digger, "Cab", Vector3.new(6, 5, 7), Vector3.new(0, 4.5, 1.5), C.taxi, M.SmoothPlastic), true)
		decor(k.block(digger, "CabGlass", Vector3.new(4.6, 2.6, 0.2), Vector3.new(0, 5.3, -2.02), C.glassDark, M.Glass))
		decor(k.strut(digger, "Boom", Vector3.new(0, 6, -2), Vector3.new(0, 13, -9), 1.2, C.taxi, M.SmoothPlastic), true)
		decor(k.strut(digger, "Stick", Vector3.new(0, 13, -9), Vector3.new(0, 4, -13), 0.9, C.taxi, M.SmoothPlastic), true)
		decor(k.block(digger, "Bucket", Vector3.new(3, 2.4, 2.4), Vector3.new(0, 3, -13.6), C.metalDark, M.Metal), true)
	end
end

-- The way to the club -------------------------------------------------------------------------------
local function buildWayfinding(f)
	local street = WorldSpec.Street
	local way = folder(f, "Wayfinding")
	local club = Config.getVenue("overtime")

	-- Fingerpost by the party's gate.
	local postBase = Vector3.new(38, SIDEWALK_Y, street.farSidewalkZ + 2.6)
	world.pole(way, "Fingerpost", 13, 0.5, postBase, C.metalDark, M.Metal)
	decor(world.ball(way, "FingerpostCap", 1, postBase + Vector3.new(0, 13.2, 0), C.gold, M.Neon))
	local arms = {
		{ name = "OVERTIME", direction = Vector3.new(1, 0, 0), color = club.color, y = 11.4, glow = true },
		{ name = "THE PARTY", direction = Vector3.new(-1, 0, -0.3).Unit, color = C.pink, y = 9.6 },
		{ name = "THE COURT", direction = Vector3.new(-0.45, 0, 0.9).Unit, color = C.sodium, y = 7.8 },
	}
	for _, arm in arms do
		local center = postBase + Vector3.new(0, arm.y, 0) + arm.direction * 4.6
		-- The board's long side follows the arm; the text reads from both sides.
		local board = world.newPart(way, "FingerpostArm", Vector3.new(0.3, 1.5, 8.6), CFrame.lookAt(center, center + arm.direction), C.black, M.SmoothPlastic)
		decor(board, true)
		-- Seen from its right side a board reads towards its tip, from the left side away from it.
		textSign(board, Enum.NormalId.Right, arm.name .. "  >>", arm.color, { font = Enum.Font.Bangers, brightness = arm.glow and 2 or 1.2, pps = 28 })
		textSign(board, Enum.NormalId.Left, "<<  " .. arm.name, arm.color, { font = Enum.Font.Bangers, brightness = arm.glow and 2 or 1.2, pps = 28 })
		if arm.glow then
			decor(world.newPart(way, "FingerpostGlow", Vector3.new(0.34, 0.16, 8.8), CFrame.lookAt(center - Vector3.new(0, 0.86, 0), center - Vector3.new(0, 0.86, 0) + arm.direction), club.color, M.Neon))
		end
	end

	-- Chevrons set into the south pavement, pulsing towards the club.
	local index = 0
	for x = 56, 216, 20 do
		index += 1
		for _, sign in { -1, 1 } do
			local stroke = world.newPart(way, "Chevron", Vector3.new(0.45, 0.05, 2.9), CFrame.new(x - 0.75, SIDEWALK_Y + 0.03, street.farSidewalkZ + sign * 0.95) * CFrame.Angles(0, rad(-sign * 42), 0), dim(club.color, 0.55), M.Neon)
			decor(stroke)
			tag(stroke, "Chase")
			stroke:SetAttribute("Index", index)
			stroke:SetAttribute("Group", "way")
		end
	end
	Downtown.chevronCount = index

	-- Billboard over the mart, turned towards the party's gate.
	local center = Vector3.new(114, 26.5, -101)
	local toward = Vector3.new(-1, 0, 0.2).Unit
	local boardCF = CFrame.lookAt(center, center + toward)
	local board = world.newPart(way, "Billboard", Vector3.new(30, 12, 0.6), boardCF, C.black, M.SmoothPlastic)
	decor(board, true)
	linesSign(board, Enum.NormalId.Front, {
		{ text = "OVERTIME", color = club.color, height = 0.52 },
		{ text = "THE CLUB AT THE END OF MAIN STREET   >>>", color = C.white, height = 0.17 },
		{ text = string.format("x%s HUSS POWER  ·  PERFORMERS: %s HUSS POWER", tostring(club.powerMult), string.upper(Format.number(club.requirement.totalPower or club.requirement.runPower or 0))), color = C.cyan, height = 0.14 },
	}, { brightness = 2.2, pps = 20, stroke = Color3.fromRGB(110, 70, 0), strokeThickness = 2 })
	for _, edge in { { Vector3.new(30.6, 0.3, 0.8), Vector3.new(0, 6.15, 0) }, { Vector3.new(30.6, 0.3, 0.8), Vector3.new(0, -6.15, 0) }, { Vector3.new(0.3, 12.6, 0.8), Vector3.new(15.15, 0, 0) }, { Vector3.new(0.3, 12.6, 0.8), Vector3.new(-15.15, 0, 0) } } do
		decor(world.newPart(way, "BillboardFrame", edge[1], boardCF * CFrame.new(edge[2]), club.color, M.Neon))
	end
	for _, dx in { -10, 10 } do
		decor(world.newPart(way, "BillboardLeg", Vector3.new(0.8, 9, 0.8), boardCF * CFrame.new(dx, -10.4, 0.4), C.metalDark, M.Metal), true)
		local spot = world.newPart(way, "BillboardSpot", Vector3.new(0.8, 0.6, 1.2), boardCF * CFrame.new(dx, -7.4, -3.2) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(rad(50), 0, 0), C.metalDark, M.Metal)
		decor(spot)
		spotLight(spot, Color3.fromRGB(255, 236, 200), 26, 70, 1.6, Enum.NormalId.Front)
	end

	-- Banners on two of Main Street's lamps.
	for _, lampSpot in { Vector3.new(70, 0, -37.5), Vector3.new(128, 0, -82.5) } do
		local banner = world.block(way, "LampBanner", Vector3.new(0.15, 7.5, 2.6), lampSpot + Vector3.new(0, 14.5, lampSpot.Z > -60 and -1.9 or 1.9), C.charcoal, M.Fabric)
		decor(banner)
		decor(world.block(way, "BannerRod", Vector3.new(0.2, 0.2, 3), lampSpot + Vector3.new(0, 18.4, lampSpot.Z > -60 and -1.7 or 1.7), C.metal, M.Metal))
		for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
			local gui = Instance.new("SurfaceGui")
			gui.Name = "Sign"
			gui.Face = face
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 30
			gui.LightInfluence = 0.3
			local label = Instance.new("TextLabel")
			label.AnchorPoint = Vector2.new(0.5, 0.5)
			label.Position = UDim2.fromScale(0.5, 0.5)
			label.Size = UDim2.fromOffset(7.5 * 30, 2.6 * 30) -- sideways: the banner is tall and narrow
			label.Rotation = 90
			label.BackgroundTransparency = 1
			label.Font = Enum.Font.Bangers
			label.TextScaled = true
			label.Text = "OVERTIME"
			label.TextColor3 = club.color
			label.Parent = gui
			gui.Parent = banner
		end
	end
end

-- Street furniture -------------------------------------------------------------------------------------
local function buildStreetLife(f)
	local street = WorldSpec.Street
	local life = folder(f, "StreetLife")
	local southCurbZ = street.roadZ - street.roadWidth / 2 + 3.2
	local northCurbZ = street.roadZ + street.roadWidth / 2 - 3.2

	lamp(life, Vector3.new(133, 0, -37.5), Vector3.new(0, 0, -1))
	lamp(life, Vector3.new(184, 0, -37.5), Vector3.new(0, 0, -1))
	lamp(life, Vector3.new(196, 0, -82.5), Vector3.new(0, 0, 1))

	-- Cars: more of them the closer you get to the club.
	car(life, CFrame.new(112, 0, southCurbZ) * CFrame.Angles(0, rad(90), 0), Color3.fromRGB(60, 70, 120))
	car(life, CFrame.new(150, 0, southCurbZ) * CFrame.Angles(0, rad(90), 0), Color3.fromRGB(190, 40, 50))
	car(life, CFrame.new(168, 0, southCurbZ) * CFrame.Angles(0, rad(90), 0), Color3.fromRGB(230, 230, 235))
	car(life, CFrame.new(136, 0, northCurbZ) * CFrame.Angles(0, rad(-90), 0), Color3.fromRGB(40, 150, 160))
	car(life, CFrame.new(204, 0, northCurbZ) * CFrame.Angles(0, rad(-90), 0), C.taxi, "taxi")

	for _, x in { 142, 190 } do
		streetTree(life, Vector3.new(x, 0, street.farSidewalkZ + 2.4), 8)
	end
	bin(life, Vector3.new(101, 0, street.farSidewalkZ - 2.4))
	bin(life, Vector3.new(161, 0, street.farSidewalkZ - 2.6))
	bin(life, Vector3.new(214, 0, street.nearSidewalkZ + 2.4))
	bench(life, CFrame.new(154, SIDEWALK_Y - 0.3, street.farSidewalkZ + 2.4) * CFrame.Angles(0, math.pi, 0))
	-- Newspaper box and mailbox.
	local news = world.block(life, "NewsBox", Vector3.new(2.2, 3.8, 2), Vector3.new(180, SIDEWALK_Y + 1.9, street.farSidewalkZ + 2.6), Color3.fromRGB(200, 50, 40), M.Metal)
	linesSign(news, Enum.NormalId.Back, {
		{ text = "TOWN HERALD", color = C.white, height = 0.3, font = Enum.Font.GothamBlack },
		{ text = "WHERE IS", color = C.white, height = 0.2, font = Enum.Font.GothamBold },
		{ text = "EVERYONE?", color = C.white, height = 0.2, font = Enum.Font.GothamBold },
	}, { lightInfluence = 0.5, pps = 30 })
	world.block(life, "Mailbox", Vector3.new(2.4, 4, 2.4), Vector3.new(216, SIDEWALK_Y + 2, street.farSidewalkZ + 2.4), Color3.fromRGB(40, 70, 150), M.Metal)
	world.pole(life, "Hydrant", 2.2, 1.1, Vector3.new(176, SIDEWALK_Y, street.nearSidewalkZ + 2.6), Color3.fromRGB(200, 50, 40), M.Metal)
	world.ball(life, "HydrantCap", 1.2, Vector3.new(176, SIDEWALK_Y + 2.4, street.nearSidewalkZ + 2.6), Color3.fromRGB(200, 50, 40), M.Metal)
	-- Bollards on the corners of the junction.
	for _, spot in { Vector3.new(223.4, 0, -37.5), Vector3.new(223.4, 0, -82.5) } do
		world.pole(life, "Bollard", 3, 0.8, spot + Vector3.new(0, SIDEWALK_Y, 0), C.metalDark, M.Metal)
		decor(world.pole(life, "BollardBand", 0.3, 0.86, spot + Vector3.new(0, SIDEWALK_Y + 2.3, 0), C.amber, M.Neon))
	end
	-- Puddles catching the neon.
	for _, spot in { Vector3.new(128, 0, -66), Vector3.new(208, 0, -54), Vector3.new(244, 0, -50) } do
		local puddle = world.disc(life, "Puddle", 0.04, rng:NextNumber(5, 8), Vector3.new(spot.X, 0.325, spot.Z), Color3.fromRGB(30, 40, 70), M.Glass)
		decor(puddle)
		puddle.Reflectance = 0.5
		puddle.Transparency = 0.25
	end
end

-- Backdrop: blocks you cannot reach, so the club sits in a city instead of on a lawn ------------------
local function buildBackdrop(f)
	local back = folder(f, "Backdrop")
	local blocks = {
		-- position (centre of the footprint), width (X), depth (Z), height
		{ Vector3.new(196, 0, -150), 44, 40, 58 },
		{ Vector3.new(150, 0, -146), 36, 34, 34 },
		{ Vector3.new(318, 0, -158), 60, 50, 66 },
		{ Vector3.new(392, 0, -164), 54, 56, 96 },
		{ Vector3.new(452, 0, -84), 56, 64, 118 },
		{ Vector3.new(446, 0, 2), 50, 60, 74 },
		{ Vector3.new(382, 0, 92), 66, 44, 88 },
		{ Vector3.new(306, 0, 98), 54, 48, 60 },
		{ Vector3.new(196, 0, 104), 48, 50, 76 },
		{ Vector3.new(140, 0, 100), 40, 36, 30 },
	}
	local tones = { Color3.fromRGB(26, 28, 44), Color3.fromRGB(34, 30, 42), Color3.fromRGB(22, 30, 40), Color3.fromRGB(38, 34, 40) }
	for i, b in blocks do
		local position, w, d, h = b[1], b[2], b[3], b[4]
		local tower = world.block(back, "Block", Vector3.new(w, h, d), position + Vector3.new(0, h / 2, 0), tones[i % #tones + 1], M.SmoothPlastic)
		decor(tower, true)
		-- Lit windows on the two faces that look at the streets.
		local rows = math.floor(h / 11)
		for row = 1, rows do
			local y = row * 11 - 4
			for _, face in { "x", "z" } do
				local span = face == "x" and d or w
				local count = math.floor(span / 10)
				for c = 1, count do
					if rng:NextNumber() < 0.34 then
						local along = -span / 2 + (c - 0.5) * (span / count)
						local color = dim(rng:NextNumber() < 0.7 and C.warmWindow or C.coolWindow, rng:NextNumber(0.15, 0.45))
						local win
						if face == "x" then
							local side = position.X > 246 and -1 or 1 -- towards the boulevard
							win = world.block(back, "BlockWindow", Vector3.new(0.3, 4, 5), Vector3.new(position.X + side * (w / 2 + 0.1), y, position.Z + along), color, M.Neon)
						else
							local side = position.Z > -60 and -1 or 1 -- towards Main Street
							win = world.block(back, "BlockWindow", Vector3.new(5, 4, 0.3), Vector3.new(position.X + along, y, position.Z + side * (d / 2 + 0.1)), color, M.Neon)
						end
						decor(win)
					end
				end
			end
		end
		if h > 70 then -- aircraft warning light
			local beacon = world.ball(back, "RoofBeacon", 1.4, position + Vector3.new(0, h + 1.5, 0), Color3.fromRGB(255, 50, 50), M.Neon)
			decor(beacon)
			tag(beacon, "Flicker")
			beacon:SetAttribute("FlickerStyle", "blink")
			beacon:SetAttribute("Phase", i * 0.17)
		end
	end

	-- A crane over whatever is being built down the boulevard.
	local base = Vector3.new(252, 0, -214)
	decor(world.block(back, "CraneMast", Vector3.new(4, 120, 4), base + Vector3.new(0, 60, 0), Color3.fromRGB(200, 150, 40), M.DiamondPlate), true)
	decor(world.block(back, "CraneJib", Vector3.new(4, 3, 96), base + Vector3.new(0, 121, 26), Color3.fromRGB(200, 150, 40), M.DiamondPlate), true)
	decor(world.strut(back, "CraneCable", base + Vector3.new(0, 119, 62), base + Vector3.new(0, 70, 62), 0.3, C.metalDark, M.Metal))
	decor(world.block(back, "CraneHook", Vector3.new(2, 3, 2), base + Vector3.new(0, 68.5, 62), C.metalDark, M.Metal))
	local craneLight = world.ball(back, "CraneBeacon", 1.6, base + Vector3.new(0, 124, 0), Color3.fromRGB(255, 50, 50), M.Neon)
	decor(craneLight)
	tag(craneLight, "Flicker")
	craneLight:SetAttribute("FlickerStyle", "blink")
	craneLight:SetAttribute("Phase", 0.4)
end

function Downtown.build(world_)
	local f = folder(world_, "Downtown")
	buildAvenue(f)
	buildShops(f)
	buildNorthSide(f)
	buildRoadworks(f, WorldSpec.Avenue.northBarrierZ, 1, 266, true)
	buildRoadworks(f, WorldSpec.Avenue.southBarrierZ, -1, WorldSpec.Avenue.forecourtEastX, false)
	buildWayfinding(f)
	buildStreetLife(f)
	buildBackdrop(f)
	return f
end

return Downtown
