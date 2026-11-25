-- The crowds. Built and animated entirely on the client from WorldSpec's deterministic slots:
-- the server only tracks until when each person stays inspired.
--
-- Every venue has its own crowd (the people you can convert, in toughness order) plus a few
-- ambient extras (the line outside the club, the paparazzi) who only join in when the whole
-- venue locks in.
--
-- Each figure is a classic blocky character made of anchored parts that are posed procedurally
-- (one BulkMoveTo per crowd). States: party (doing their thing on the beat) -> shock (someone just
-- showed off) -> huss (locked in: HUSS HUSS HUSS) -> back to party. Crowds far from the camera
-- animate at a fraction of the frame rate.
--
-- A show-off is choreographed, not switched on:
--   notice   figures near the stage turn to it, their dancing dies down and their heads follow the
--            performer, wherever the move takes them
--   react    when the move's big moment reaches a figure it plays one of several reaction clips
--            (CrowdClips.luau), mirrored and scaled per figure. A move with a shockwave says where
--            it starts and how fast it travels, and each figure reacts as the front arrives
--   lock in  the converted drop into the HUSS stance and pump together on the performer's own beats,
--            then carry on in their own time
-- Figures the move did not convert still notice and flinch; they just go back to the party.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Signal = require(ReplicatedStorage.Shared.Signal)
local Venues = require(ReplicatedStorage.Shared.Venues)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local Audio = require(script.Parent.Audio)
local CrowdClips = require(script.Parent.CrowdClips)

local Crowd = {}

Crowd.BPM = 140 -- the party's tempo (each venue has its own: Crowd.bpm(id))
Crowd.updateMs = 0 -- cost of the last update (dev perf readout)
Crowd.lite = false -- true while the device is struggling
Crowd.inspiredChanged = Signal.new() -- (venueId, count, total)
Crowd.npcInspired = Signal.new() -- (npc, rehyped) fired the moment someone gets shocked
Crowd.clearCamera = false -- during a cinematic: hide any figure the camera is standing in
-- How far apart the converted HUSS, as a fraction of a beat: each guest's own phase scaled by this.
-- 1 was everyone on their own beat; at 0.3 they HUSS roughly together, close enough to read as one
-- chant (ShowFeel's), loose enough to look like people. A locked-in venue is exact (0).
Crowd.HUSS_LOOSENESS = 0.3
-- The music's beat at a venue, for those dancing to it (VenueMusic sets this): function(venueId,
-- serverNow) -> beat count, or nil to dance on the venue's own tempo. The converted HUSS on the
-- venue's tempo whatever the music does: the chant keeps its cadence (Andrew, 2026-11-25).
Crowd.danceBeatOf = nil
-- The DJs' gestures (VenueMusic): [venue id] = { name, from, to } (os.clock), blended over the DJ's
-- own dancing while it lasts. Names: raise, reach, headphones, hype, point, pump.
Crowd.djGestures = {}

local NOTICE_RANGE = 75 -- studs from the performer within which the crowd watches a show-off
local CLEAR_RADIUS = 5.5 -- a figure this close to the cinematic camera is hidden

local crowds = {} -- [venue id] = crowd
local crowdList = {}
local folder
local frameCounter = 0

local SKIN = {
	Color3.fromRGB(255, 219, 172), Color3.fromRGB(241, 194, 125), Color3.fromRGB(224, 172, 105),
	Color3.fromRGB(198, 134, 66), Color3.fromRGB(141, 85, 36), Color3.fromRGB(104, 62, 34),
}
local SHIRT = {
	Color3.fromRGB(255, 70, 170), Color3.fromRGB(60, 225, 255), Color3.fromRGB(255, 205, 80), Color3.fromRGB(150, 100, 255),
	Color3.fromRGB(255, 130, 40), Color3.fromRGB(150, 255, 110), Color3.fromRGB(245, 245, 250), Color3.fromRGB(255, 80, 95),
	Color3.fromRGB(40, 200, 150), Color3.fromRGB(30, 30, 40),
}
local PANTS = {
	Color3.fromRGB(34, 44, 84), Color3.fromRGB(20, 20, 26), Color3.fromRGB(236, 236, 240), Color3.fromRGB(70, 52, 40),
	Color3.fromRGB(60, 70, 90), Color3.fromRGB(150, 60, 160),
}
local HAIR = {
	Color3.fromRGB(24, 20, 20), Color3.fromRGB(70, 44, 26), Color3.fromRGB(230, 190, 90), Color3.fromRGB(255, 90, 180),
	Color3.fromRGB(80, 200, 255), Color3.fromRGB(190, 60, 40), Color3.fromRGB(240, 240, 240),
}

-- Club looks: darker, sharper, more shine.
local CLUB_SHIRT = {
	Color3.fromRGB(18, 18, 24), Color3.fromRGB(240, 240, 246), Color3.fromRGB(90, 40, 160), Color3.fromRGB(30, 110, 255),
	Color3.fromRGB(255, 60, 150), Color3.fromRGB(220, 176, 70), Color3.fromRGB(190, 196, 210), Color3.fromRGB(200, 30, 50),
	Color3.fromRGB(20, 160, 150),
}
local CLUB_PANTS = {
	Color3.fromRGB(14, 14, 18), Color3.fromRGB(26, 28, 40), Color3.fromRGB(236, 236, 240), Color3.fromRGB(44, 30, 60),
}
local NEON = {
	Color3.fromRGB(255, 70, 170), Color3.fromRGB(60, 225, 255), Color3.fromRGB(255, 205, 80), Color3.fromRGB(150, 255, 110),
	Color3.fromRGB(190, 110, 255),
}
local SUIT = Color3.fromRGB(16, 16, 22)
local GOLD = Color3.fromRGB(226, 180, 76)

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

local function makePart(name, size, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

local function buildNpc(slot, crowd)
	local rng = Random.new(slot.seed)
	local look = slot.look or "party"
	local kind = slot.kind
	local scale = rng:NextNumber(0.98, 1.16)
	local skin = SKIN[rng:NextInteger(1, #SKIN)]
	local shirt = SHIRT[rng:NextInteger(1, #SHIRT)]
	local pants = PANTS[rng:NextInteger(1, #PANTS)]
	local sleeves = skin
	if look == "club" then
		shirt = CLUB_SHIRT[rng:NextInteger(1, #CLUB_SHIRT)]
		pants = CLUB_PANTS[rng:NextInteger(1, #CLUB_PANTS)]
		sleeves = rng:NextNumber() < 0.5 and shirt or skin
	elseif look == "vip" then
		shirt = rng:NextNumber() < 0.5 and Color3.fromRGB(244, 242, 236) or SUIT
		pants = shirt
		sleeves = shirt
	elseif look == "bouncer" then
		scale = 1.34
		shirt, pants, sleeves = SUIT, SUIT, SUIT
	elseif look == "bartender" then
		shirt, pants, sleeves = Color3.fromRGB(28, 28, 36), SUIT, Color3.fromRGB(240, 240, 246)
	elseif look == "dj" then
		shirt, pants, sleeves = SUIT, SUIT, SUIT
	end
	local model = Instance.new("Model")
	model.Name = string.format("%s_%s%d", crowd.id, slot.ambient and "Extra" or "Guest", slot.index)

	local torso = makePart("Torso", Vector3.new(2, 2, 1) * scale, shirt)
	local head = makePart("Head", Vector3.new(2, 1, 1) * scale, skin)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.new(1.25, 1.25, 1.25)
	mesh.Parent = head
	local face = Instance.new("Decal")
	face.Name = "Face"
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = head
	local armL = makePart("ArmL", Vector3.new(1, 2, 1) * scale, sleeves)
	local armR = makePart("ArmR", Vector3.new(1, 2, 1) * scale, sleeves)
	local legL = makePart("LegL", Vector3.new(1, 2, 1) * scale, pants)
	local legR = makePart("LegR", Vector3.new(1, 2, 1) * scale, pants)

	local npc = {
		crowd = crowd,
		slot = slot,
		index = slot.index,
		kind = kind,
		look = look,
		ambient = slot.ambient == true,
		sit = slot.sit == true,
		position = slot.position,
		baseYaw = slot.yaw,
		yaw = slot.yaw,
		scale = scale,
		model = model,
		torso = torso,
		head = head,
		armL = armL,
		armR = armR,
		legL = legL,
		legR = legR,
		extras = {}, -- { part, relativeTo = "head" | "torso" | "armR" | "armL", offset = CFrame }
		style = rng:NextInteger(1, 5),
		phase = rng:NextNumber(0, 1),
		speed = rng:NextInteger(1, 2) == 1 and 1 or 0.5,
		state = "party",
		stateSince = 0,
		inspiredUntil = 0,
		shockAt = nil,
		shockFrom = nil,
		hype = 1,
		pose = { bounce = 0, lean = 0, twist = 0, sway = 0, headPitch = 0, headYaw = 0, armLx = 0, armLz = 0, armRx = 0, armRz = 0, legLx = 0, legRx = 0, spread = 0, offsetX = 0, offsetZ = 0 },
		lastPumpIndex = -1,
		-- How this one behaves at a show-off: fixed per figure, so the crowd is a cast, not a mob.
		reactionKind = CrowdClips.converting[rng:NextInteger(1, #CrowdClips.converting)],
		reactionMirror = rng:NextNumber() < 0.5,
		watchGesture = rng:NextInteger(1, 4),
		watch = 0,
	}

	local function extra(part, relativeTo, offset)
		table.insert(npc.extras, { part = part, relativeTo = relativeTo, offset = offset })
		part.Parent = model
		return part
	end

	local hairColor = HAIR[rng:NextInteger(1, #HAIR)]
	local headgear = rng:NextInteger(1, 6)
	if look == "bouncer" or look == "bartender" then
		headgear = 1 -- neat hair, nothing silly
		hairColor = HAIR[1]
	elseif look == "vip" and headgear >= 4 then
		headgear = 6 -- no party hats in the VIP booths
	end
	if kind == "dj" and look == "dj" then
		-- DJ LUNGS: LED helmet.
		extra(makePart("Helmet", Vector3.new(1.56, 1.5, 1.56) * scale, Color3.fromRGB(14, 14, 20)), "head", CFrame.new(0, 0.14 * scale, 0))
		extra(makePart("Visor", Vector3.new(1.34, 0.42, 0.14) * scale, Color3.fromRGB(60, 225, 255), Enum.Material.Neon), "head", CFrame.new(0, 0.12 * scale, -0.78 * scale))
		extra(makePart("CupL", Vector3.new(0.3, 0.8, 0.8) * scale, Color3.fromRGB(255, 196, 70), Enum.Material.Neon), "head", CFrame.new(-0.9 * scale, 0.1 * scale, 0))
		extra(makePart("CupR", Vector3.new(0.3, 0.8, 0.8) * scale, Color3.fromRGB(255, 196, 70), Enum.Material.Neon), "head", CFrame.new(0.9 * scale, 0.1 * scale, 0))
		-- Glowing gloves: in the club's dark his hands are what the floor sees him do (VenueMusic's
		-- gestures: a hand up on a build, hands up on a drop).
		extra(makePart("GloveL", Vector3.new(1.08, 0.42, 1.08) * scale, Color3.fromRGB(60, 225, 255), Enum.Material.Neon), "armL", CFrame.new(0, -0.82 * scale, 0))
		extra(makePart("GloveR", Vector3.new(1.08, 0.42, 1.08) * scale, Color3.fromRGB(60, 225, 255), Enum.Material.Neon), "armR", CFrame.new(0, -0.82 * scale, 0))
	elseif kind == "dj" then
		-- Headphones.
		extra(makePart("Band", Vector3.new(1.5, 0.22, 0.3) * scale, Color3.fromRGB(20, 20, 26)), "head", CFrame.new(0, 0.66 * scale, 0))
		extra(makePart("CupL", Vector3.new(0.3, 0.7, 0.7) * scale, Color3.fromRGB(255, 70, 170), Enum.Material.Neon), "head", CFrame.new(-0.72 * scale, 0.1 * scale, 0))
		extra(makePart("CupR", Vector3.new(0.3, 0.7, 0.7) * scale, Color3.fromRGB(255, 70, 170), Enum.Material.Neon), "head", CFrame.new(0.72 * scale, 0.1 * scale, 0))
	elseif headgear <= 3 then
		extra(makePart("Hair", Vector3.new(1.34, 0.5, 1.34) * scale, hairColor), "head", CFrame.new(0, 0.5 * scale, 0.02 * scale))
		extra(makePart("HairBack", Vector3.new(1.34, 0.7, 0.4) * scale, hairColor), "head", CFrame.new(0, 0.1 * scale, 0.5 * scale))
	elseif headgear == 4 and look == "party" then
		-- Party hat: stacked discs and a pom-pom.
		local hatColor = SHIRT[rng:NextInteger(1, 6)]
		for i = 0, 2 do
			local d = (1.0 - i * 0.3) * scale
			local disc = makePart("PartyHat", Vector3.new(0.45 * scale, d, d), hatColor)
			disc.Shape = Enum.PartType.Cylinder
			extra(disc, "head", CFrame.new(0, (0.78 + i * 0.42) * scale, 0) * CFrame.Angles(0, 0, math.rad(90)))
		end
		local pom = makePart("Pom", Vector3.new(0.4, 0.4, 0.4) * scale, Color3.fromRGB(255, 255, 255), Enum.Material.Neon)
		pom.Shape = Enum.PartType.Ball
		extra(pom, "head", CFrame.new(0, 2.05 * scale, 0))
	elseif headgear == 5 or headgear == 4 then
		-- Cap.
		local capColor = look == "party" and SHIRT[rng:NextInteger(1, #SHIRT)] or CLUB_SHIRT[rng:NextInteger(1, #CLUB_SHIRT)]
		extra(makePart("Cap", Vector3.new(1.36, 0.42, 1.36) * scale, capColor), "head", CFrame.new(0, 0.52 * scale, 0))
		extra(makePart("Brim", Vector3.new(1.2, 0.12, 0.7) * scale, capColor), "head", CFrame.new(0, 0.36 * scale, -0.92 * scale))
	end
	local shadesChance = look == "party" and 0.3 or 0.5
	if rng:NextNumber() < shadesChance or kind == "vip" or look == "bouncer" then
		if look ~= "dj" then
			extra(makePart("Shades", Vector3.new(1.16, 0.3, 0.16) * scale, Color3.fromRGB(12, 12, 16)), "head", CFrame.new(0, 0.12 * scale, -0.62 * scale))
		end
	end
	if kind == "dancer" and rng:NextNumber() < 0.45 then
		if look == "party" then
			local stickColor = SHIRT[rng:NextInteger(1, 6)]
			local stick = makePart("GlowStick", Vector3.new(0.18, 1.5, 0.18) * scale, stickColor, Enum.Material.Neon)
			extra(stick, "armR", CFrame.new(0, -1.5 * scale, -0.2 * scale))
		else
			-- Glow bracelets and a necklace.
			local glow = NEON[rng:NextInteger(1, #NEON)]
			extra(makePart("Bracelet", Vector3.new(1.1, 0.22, 1.1) * scale, glow, Enum.Material.Neon), "armR", CFrame.new(0, -0.62 * scale, 0))
			extra(makePart("Bracelet", Vector3.new(1.1, 0.22, 1.1) * scale, glow, Enum.Material.Neon), "armL", CFrame.new(0, -0.62 * scale, 0))
			extra(makePart("Necklace", Vector3.new(1.3, 0.16, 0.14) * scale, glow, Enum.Material.Neon), "torso", CFrame.new(0, 0.62 * scale, -0.53 * scale))
		end
	end
	if kind == "bar" or kind == "pool" or kind == "vip" then
		local cup = makePart("Cup", Vector3.new(0.55, 0.7, 0.55) * scale, look == "party" and SHIRT[rng:NextInteger(1, 6)] or NEON[rng:NextInteger(1, #NEON)], Enum.Material.Neon)
		extra(cup, "armL", CFrame.new(0, -1.25 * scale, -0.35 * scale))
		npc.holdsCup = true
	end
	if look == "vip" then
		extra(makePart("Chain", Vector3.new(0.95, 0.16, 0.14) * scale, GOLD, Enum.Material.Metal), "torso", CFrame.new(0, 0.5 * scale, -0.53 * scale))
	elseif look == "bouncer" then
		extra(makePart("Collar", Vector3.new(0.8, 0.5, 0.1) * scale, Color3.fromRGB(240, 240, 246)), "torso", CFrame.new(0, 0.75 * scale, -0.51 * scale))
		extra(makePart("Tie", Vector3.new(0.3, 1.2, 0.1) * scale, Color3.fromRGB(120, 16, 36)), "torso", CFrame.new(0, 0.2 * scale, -0.53 * scale))
		extra(makePart("Earpiece", Vector3.new(0.14, 0.3, 0.3) * scale, Color3.fromRGB(60, 225, 255), Enum.Material.Neon), "head", CFrame.new(0.66 * scale, 0, 0.1 * scale))
	elseif look == "bartender" then
		extra(makePart("ShirtFront", Vector3.new(0.8, 1.6, 0.1) * scale, Color3.fromRGB(240, 240, 246)), "torso", CFrame.new(0, 0.1 * scale, -0.51 * scale))
		extra(makePart("BowTie", Vector3.new(0.6, 0.26, 0.12) * scale, Color3.fromRGB(200, 30, 50)), "torso", CFrame.new(0, 0.8 * scale, -0.53 * scale))
		extra(makePart("Shaker", Vector3.new(0.5, 1.1, 0.5) * scale, Color3.fromRGB(200, 205, 215), Enum.Material.Metal), "armR", CFrame.new(0, -1.4 * scale, -0.3 * scale))
	end
	if kind == "paparazzi" then
		extra(makePart("Camera", Vector3.new(1, 0.7, 0.6) * scale, Color3.fromRGB(16, 16, 20)), "armR", CFrame.new(-0.3 * scale, -1.25 * scale, -0.4 * scale))
		local flash = makePart("Flash", Vector3.new(0.45, 0.3, 0.2) * scale, Color3.fromRGB(255, 255, 255), Enum.Material.Neon)
		flash.Transparency = 1
		extra(flash, "armR", CFrame.new(-0.3 * scale, -1.25 * scale, -0.78 * scale))
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(235, 240, 255)
		light.Range = 30
		light.Brightness = 0
		light.Parent = flash
		npc.flash = { part = flash, light = light, nextAt = os.clock() + rng:NextNumber(1, 5), untilTime = 0 }
	elseif kind == "queue" and rng:NextNumber() < 0.45 then
		extra(makePart("Phone", Vector3.new(0.45, 0.8, 0.1) * scale, Color3.fromRGB(150, 220, 255), Enum.Material.Neon), "armR", CFrame.new(0, -1.2 * scale, -0.45 * scale))
		npc.phone = true
	end

	-- The little basketball that appears once they lock in.
	local ball = makePart("Ball", Vector3.new(1.1, 1.1, 1.1) * scale, Color3.fromRGB(235, 120, 40))
	ball.Shape = Enum.PartType.Ball
	ball.Transparency = 1
	npc.ball = ball

	-- Breath puff.
	local puff = Instance.new("ParticleEmitter")
	puff.Name = "Puff"
	puff.Enabled = false
	puff.Texture = "rbxasset://textures/particles/smoke_main.dds"
	puff.Color = ColorSequence.new(Color3.fromRGB(235, 245, 255))
	puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 * scale), NumberSequenceKeypoint.new(1, 1.9 * scale) })
	puff.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	puff.Lifetime = NumberRange.new(0.45, 0.7)
	puff.Speed = NumberRange.new(5, 8)
	puff.SpreadAngle = Vector2.new(14, 14)
	puff.EmissionDirection = Enum.NormalId.Front
	puff.Rotation = NumberRange.new(0, 360)
	puff.LightEmission = 0.3
	puff.LightInfluence = 0.4
	puff.Parent = head
	npc.puff = puff

	for _, part in { torso, head, armL, armR, legL, legR, ball } do
		part.Parent = model
	end
	model.Parent = crowd.folder
	return npc
end

-- Overhead text pops ("!", "HUSS") shared by every crowd.
local popPool = {}
local popCursor = 0
local function makePop()
	local gui = Instance.new("BillboardGui")
	gui.Name = "CrowdPop"
	gui.Size = UDim2.fromScale(5, 2.2)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.6, 0)
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.MaxDistance = 260
	gui.Enabled = false
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Bangers
	label.TextScaled = true
	label.Text = "HUSS"
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Color = Color3.fromRGB(20, 10, 30)
	stroke.Parent = label
	local scale = Instance.new("UIScale")
	scale.Parent = label
	gui.Parent = folder
	return { gui = gui, label = label, scale = scale, busyUntil = 0 }
end

local function showPop(npc, text, color, duration, big)
	popCursor = popCursor % #popPool + 1
	local pop = popPool[popCursor]
	local clock = os.clock()
	if pop.busyUntil > clock and not big then
		return
	end
	pop.busyUntil = clock + duration
	pop.gui.Adornee = npc.head
	pop.gui.Size = big and UDim2.fromScale(7, 3) or UDim2.fromScale(4.4, 1.9)
	pop.label.Text = text
	pop.label.TextColor3 = color
	pop.label.TextTransparency = 0
	pop.label.Rotation = math.random(-12, 12)
	pop.gui.Enabled = true
	pop.scale.Scale = 0.3
	local token = pop.busyUntil
	task.spawn(function()
		local start = os.clock()
		while os.clock() - start < duration do
			local a = (os.clock() - start) / duration
			pop.scale.Scale = a < 0.25 and (0.3 + a / 0.25 * 1.0) or (1.3 - (a - 0.25) * 0.4)
			pop.label.TextTransparency = a < 0.6 and 0 or (a - 0.6) / 0.4
			RunService.Heartbeat:Wait()
		end
		if pop.busyUntil == token then
			pop.gui.Enabled = false
		end
	end)
end

-- Poses -------------------------------------------------------------------------------------------
local sin, cos, abs, pi = math.sin, math.cos, math.abs, math.pi
local TAU = pi * 2

local target = {} -- reused scratch table

local function clearTarget()
	target.bounce, target.lean, target.twist, target.sway = 0, 0, 0, 0
	target.headPitch, target.headYaw = 0, 0
	target.armLx, target.armLz, target.armRx, target.armRz = 0, 0.08, 0, 0.08
	target.legLx, target.legRx, target.spread, target.offsetX, target.offsetZ = 0, 0, 0, 0, 0
end

-- Watching a show-off: the dance dies down, the head finds the performer, and each figure has
-- its own way of standing there. w is 0..1; focus is where the performer is right now.
local function watchPose(npc, w: number, focus: Vector3?)
	local keep = 1 - 0.8 * w
	target.bounce *= keep
	target.twist *= keep
	target.sway *= keep
	target.offsetX *= keep
	target.legLx *= keep
	target.legRx *= keep
	local pitch = 0.08
	if focus then
		local d = focus - (npc.position + Vector3.new(0, 4.4 * npc.scale, 0))
		pitch = math.clamp(math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z)), -0.3, 1.15)
	end
	local gesture = npc.watchGesture
	local high = pitch > 0.45 -- the performer is far above them
	if gesture == 1 then -- points
		target.armRx += (1.3 + pitch * 0.85 - target.armRx) * w
		target.armRz += (0.05 - target.armRz) * w
	elseif gesture == 2 and high then -- hands to the head
		target.armRx += (2.8 - target.armRx) * w
		target.armLx += (2.8 - target.armLx) * w
		target.armRz += (-0.4 - target.armRz) * w
		target.armLz += (-0.4 - target.armLz) * w
		target.lean += (0.16 - target.lean) * w
	elseif gesture == 3 then -- leans in, arms forgotten
		target.lean += (-0.14 - target.lean) * w
		target.armRx *= keep
		if not npc.holdsCup then
			target.armLx *= keep
		end
	else -- stopped mid-move
		target.armRx *= 1 - 0.45 * w
		if not npc.holdsCup then
			target.armLx *= 1 - 0.45 * w
		end
	end
	-- The head is posed relative to the torso, so take the lean back out.
	target.headPitch += (pitch - target.lean - target.headPitch) * w
	target.headYaw *= 1 - w
end

-- A DJ's gesture over his dancing: eases in over 0.2 s and out over 0.35 s after it ends.
local function djGesture(npc, beat, clock)
	local venueId = npc.crowd and npc.crowd.id
	local g = venueId and Crowd.djGestures[venueId]
	if not g then
		return
	end
	if clock >= g.to + 0.35 then
		Crowd.djGestures[venueId] = nil
		return
	end
	local w = math.clamp((clock - g.from) / 0.2, 0, 1) * math.clamp((g.to + 0.35 - clock) / 0.35, 0, 1)
	local function to(key, value)
		target[key] += (value - target[key]) * w
	end
	local name = g.name
	if name == "raise" then -- one hand up, pumping with the build; the other on the deck
		to("armRx", 3.05 + sin(TAU * beat) * 0.12)
		to("armRz", 0.12)
		to("armLx", 1.0)
		to("bounce", abs(sin(pi * beat * 2)) * 0.22)
		to("headPitch", 0.12)
	elseif name == "reach" then -- both hands down to the decks, leaning in over them
		to("armRx", 1.05)
		to("armRz", 0.3)
		to("armLx", 1.05)
		to("armLz", 0.3)
		to("lean", -0.22)
		to("headPitch", -0.45)
		to("bounce", 0)
		to("twist", 0)
	elseif name == "headphones" then -- a cup to his ear, the other hand on the deck, nodding
		to("armLx", 2.35)
		to("armLz", 0.62)
		to("armRx", 1.1)
		to("armRz", 0.25)
		to("headPitch", -0.18 - abs(sin(pi * beat)) * 0.16)
		to("twist", 0.12)
		to("bounce", abs(sin(pi * beat)) * 0.12)
	elseif name == "hype" then -- both arms up and out, jumping
		to("armRx", 2.95)
		to("armLx", 2.95)
		to("armRz", 0.55)
		to("armLz", 0.55)
		to("bounce", abs(sin(pi * beat)) * 0.6)
		to("headPitch", 0.2)
	elseif name == "point" then -- pointing out at the crowd, in time
		to("armRx", 1.75 + sin(TAU * beat) * 0.15)
		to("armRz", 0.05)
		to("armLx", 1.0)
		to("headPitch", 0)
	elseif name == "pump" then -- a fist up with the crowd's big HUSS
		local k = math.clamp((clock - g.from) / 0.12, 0, 1)
		to("armRx", 1.2 + 1.9 * k)
		to("armRz", 0.1)
		to("bounce", 0.25 * k)
	end
end

function Crowd.setDjGesture(venueId: string, name: string?, seconds: number?)
	if not name then
		Crowd.djGestures[venueId] = nil
		return
	end
	local clock = os.clock()
	local current = Crowd.djGestures[venueId]
	if current and current.name == name and clock < current.to then
		current.to = math.max(current.to, clock + (seconds or 1)) -- the same again: it lasts longer
		return
	end
	Crowd.djGestures[venueId] = { name = name, from = clock, to = clock + (seconds or 1) }
end

local function partyPose(npc, beat, clock)
	local b = beat * npc.speed + npc.phase
	local kind = npc.kind
	if kind == "dj" then
		target.bounce = abs(sin(pi * beat)) * 0.3
		target.armRx = 2.7 + sin(TAU * beat) * 0.35
		target.armRz = 0.2
		target.armLx = 0.9
		target.headPitch = -0.2 * abs(sin(pi * beat))
		target.twist = sin(pi * beat * 0.5) * 0.15
		djGesture(npc, beat, clock)
		return
	elseif kind == "bouncer" then
		-- Arms crossed, scanning the street.
		target.armLx, target.armRx = 1.15, 1.2
		target.armLz, target.armRz = -0.62, -0.62
		target.headYaw = sin(clock * 0.42 + npc.phase * 6) * 0.55
		target.bounce = sin(clock * 1.3 + npc.phase * 6) * 0.03
		return
	elseif kind == "bartender" then
		-- Shaking something up.
		target.armRx = 2.0 + sin(TAU * beat * 2) * 0.3
		target.armRz = -0.25
		target.armLx = 1.5
		target.armLz = -0.3
		target.sway = sin(pi * beat) * 0.05
		target.headYaw = sin(clock * 0.5) * 0.35
		return
	elseif kind == "queue" then
		-- Shuffling in line; some of them are on their phones.
		local t = clock * 0.6 + npc.phase * 20
		target.sway = sin(t) * 0.07
		target.bounce = abs(sin(pi * b)) * 0.05
		if npc.phone then
			target.armRx = 1.35
			target.armRz = -0.2
			target.headPitch = 0.28
		else
			target.headYaw = sin(t * 0.7) * 0.4
			target.headPitch = -0.08
			target.armLx = sin(t * 0.5) > 0.7 and 0.5 or 0
		end
		return
	elseif kind == "walker" then
		-- On their way to the club.
		local swing = sin(npc.stride)
		target.legLx, target.legRx = swing * 0.75, -swing * 0.75
		target.armLx, target.armRx = -swing * 0.55, swing * 0.55
		target.bounce = abs(swing) * 0.1
		target.lean = -0.06
		return
	elseif kind == "paparazzi" then
		-- Camera up, slightly crouched, tracking the carpet.
		target.armRx, target.armLx = 1.65, 1.55
		target.armRz, target.armLz = -0.3, -0.38
		target.bounce = -0.16
		target.lean = -0.12
		target.headYaw = sin(clock * 0.9 + npc.phase * 9) * 0.25
		return
	end
	if npc.sit then
		-- Lounging on a sofa with a drink.
		target.legLx, target.legRx = 1.5, 1.42
		target.bounce = -1.02
		target.lean = 0.16
		target.armLx = 1.2 + sin(pi * b * 0.5) * 0.08
		target.armRz = 0.5
		target.headPitch = -0.1 * abs(sin(pi * b))
		return
	end
	if kind ~= "dancer" then
		-- Chilling with a drink, nodding along.
		target.sway = sin(pi * b) * 0.06
		target.headPitch = -0.12 * abs(sin(pi * b))
		target.armLx = 1.25 + sin(pi * b * 0.5) * 0.08
		target.armRx = sin(pi * b) * 0.12
		target.bounce = abs(sin(pi * b)) * 0.08
		return
	end
	local style = npc.style
	if style == 1 then -- fist pump
		target.bounce = abs(sin(pi * b)) * 0.55
		target.armRx = 2.75 + sin(TAU * b) * 0.3
		target.armLx = 0.35 + sin(TAU * b) * 0.25
		target.twist = sin(pi * b) * 0.22
		target.headPitch = -0.1
	elseif style == 2 then -- two-step
		local s = sin(pi * b)
		target.offsetX = s * 0.55
		target.sway = s * 0.14
		target.armLx = sin(TAU * b) * 0.7
		target.armRx = -sin(TAU * b) * 0.7
		target.legLx = math.max(0, s) * 0.5
		target.legRx = math.max(0, -s) * 0.5
		target.bounce = abs(s) * 0.2
	elseif style == 3 then -- hands in the air
		target.bounce = abs(sin(pi * b)) * 0.45
		target.armLx = 2.75 + sin(TAU * b + 1) * 0.28
		target.armRx = 2.75 + sin(TAU * b) * 0.28
		target.armLz = 0.25 + sin(pi * b) * 0.2
		target.armRz = 0.25 - sin(pi * b) * 0.2
		target.sway = sin(pi * b) * 0.1
	elseif style == 4 then -- twist
		target.twist = sin(TAU * b * 0.5) * 0.65
		target.armLz = 1.15
		target.armRz = 1.15
		target.armLx = sin(TAU * b * 0.5) * 0.4
		target.armRx = -sin(TAU * b * 0.5) * 0.4
		target.bounce = abs(sin(pi * b)) * 0.22
		target.spread = 0.15
	else -- side-to-side sway with pointing
		local s = sin(pi * b)
		target.sway = s * 0.22
		target.armRx = 1.6 + s * 0.5
		target.armRz = 0.4 + s * 0.4
		target.armLx = 0.5
		target.bounce = abs(s) * 0.3
		target.headYaw = s * 0.3
	end
end

local function shockPose(npc, elapsed)
	-- 0..1 over ~0.9s: flinch up and back, hands on head, then drop into the stance.
	local a = math.clamp(elapsed / 0.9, 0, 1)
	local hop = sin(math.min(a / 0.45, 1) * pi) * 1.1
	target.bounce = hop
	target.lean = 0.3 * (1 - a)
	target.armLx = 2.6
	target.armRx = 2.6
	target.armLz = 0.55
	target.armRz = 0.55
	target.headPitch = 0.25 * (1 - a)
	target.spread = 0.2
end

-- HUSS HUSS HUSS: wide stance, forward lean, pumping arms, every third pump is the big one.
-- forcedT: where in the pump to be (0..1), for pumps called from outside the venue's own beat.
local function hussPose(npc, beat, big, forcedT: number?)
	local intensity = 0.8 + npc.hype * 0.25
	local phase = npc.crowd.townSync and 0 or npc.phase * Crowd.HUSS_LOOSENESS
	local t = forcedT or (beat + phase) % 1 -- one pump per beat
	local pump = t < 0.3 and (t / 0.3) or (1 - (t - 0.3) / 0.7) -- sharp exhale, slow recover
	pump = pump * pump
	local strength = (big and 1.35 or 1) * intensity
	target.bounce = -0.26 - pump * 0.14 * strength
	target.spread = 0 -- derived from bounce below
	target.lean = -0.42 - pump * 0.28 * strength
	target.headPitch = 0.3 - pump * 0.25
	target.armRx = 0.55 + pump * 0.75 * strength
	target.armRz = 0.12
	target.armLx = 1.25 - pump * 0.95 * strength
	target.armLz = 0.25
	target.twist = (pump - 0.3) * 0.12
	return t, pump
end

local HIDE_WHEN_HUSSING = { Cup = true, GlowStick = true, Shaker = true, Camera = true, Phone = true }

local function setState(npc, state)
	if npc.state == state then
		return
	end
	local crowd = npc.crowd
	local wasHuss = npc.state == "huss" or npc.state == "shock"
	npc.state = state
	npc.stateSince = os.clock()
	local isHuss = state == "huss" or state == "shock"
	if isHuss ~= wasHuss and not npc.ambient then
		crowd.inspired += isHuss and 1 or -1
		Crowd.inspiredChanged:Fire(crowd.id, crowd.inspired, #crowd.npcs)
	end
	npc.ball.Transparency = state == "huss" and 0 or 1
	for _, e in npc.extras do
		if HIDE_WHEN_HUSSING[e.part.Name] then
			e.part.Transparency = isHuss and 1 or 0
		end
	end
end

-- Moves a walker along its path; at the end it disappears for a moment and starts over.
local function advanceWalker(npc, dt: number)
	local slot = npc.slot
	if npc.restUntil then
		if os.clock() < npc.restUntil then
			return
		end
		npc.restUntil = nil
		npc.travelled = 0
	end
	npc.travelled += slot.speed * dt
	npc.stride += slot.speed * dt * 0.62
	local remaining = npc.travelled
	local path = slot.path
	for i = 2, #path do
		local a, b = path[i - 1], path[i]
		local segment = (b - a).Magnitude
		if remaining <= segment then
			local direction = (b - a) / segment
			npc.position = a + direction * remaining
			local yaw = math.atan2(-direction.X, -direction.Z)
			local delta = (yaw - npc.yaw + math.pi) % (math.pi * 2) - math.pi
			npc.yaw += delta * math.min(1, dt * 6)
			return
		end
		remaining -= segment
	end
	-- Through the door: out of sight until the next lap.
	npc.position = path[1] - Vector3.new(0, 60, 0)
	npc.restUntil = os.clock() + 2 + (slot.seed % 50) / 10
end

-- Rolling frame time; below ~40 fps everything drops a level of detail.
local smoothedDt = 1 / 60

local function updateCrowd(crowd, dt: number, now: number, clock: number, cameraPosition: Vector3)
	local distance = crowd.followCamera and 0 or (cameraPosition - crowd.focus).Magnitude
	crowd.distance = distance
	-- Level of detail: the crowd you are standing in gets every frame, the one across town a few.
	local every = distance < 150 and 1 or (distance < 280 and 2 or (distance < 440 and 4 or 8))
	if Crowd.lite then
		every *= 2
	end
	crowd.frame += 1
	crowd.carriedDt += dt
	if crowd.frame % every ~= 0 then
		return
	end
	dt = crowd.carriedDt
	crowd.carriedDt = 0

	local beat = now * crowd.bpm / 60
	-- Dancing follows the music's beat where there is one; the HUSS keeps the venue's.
	local danceBeat = Crowd.danceBeatOf and Crowd.danceBeatOf(crowd.id, now) or beat
	local beatIndex = math.floor(beat)
	local blend = math.min(1, dt * 18)
	local townSync = crowd.townSync
	local near = distance < 230
	local moveParts, moveCFrames = crowd.moveParts, crowd.moveCFrames
	local n = 0
	local focus = nil -- where the performer of the current show-off is, if there is one
	if crowd.focusFn then
		if now < crowd.focusUntil then
			focus = crowd.focusFn()
		else
			crowd.focusFn = nil
		end
	end
	local period = 60 / crowd.bpm
	local clearCamera = Crowd.clearCamera

	for _, npc in crowd.all do
		if npc.slot.path then
			advanceWalker(npc, dt)
		end
		-- State transitions.
		if npc.ambient then
			-- Extras only join in while the whole venue is locked in.
			if townSync and npc.state == "party" then
				npc.targetYaw = nil
				setState(npc, "huss")
			elseif not townSync and npc.state ~= "party" then
				setState(npc, "party")
			end
		else
			if npc.shockAt and now >= npc.shockAt then
				npc.shockAt = nil
				local rehyped = npc.state == "huss"
				npc.hype = rehyped and 2 or 1
				npc.flinchSince = nil
				if not rehyped then
					-- Seated guests keep the simple jump; everyone else has a reaction of their own.
					npc.reaction = not npc.sit and CrowdClips[npc.reactionKind] or nil
					npc.shockLength = npc.reaction and npc.reaction.length or 0.9
					setState(npc, "shock")
				else
					npc.stateSince = clock
					npc.rehypeUntil = clock + 0.9
				end
				if npc.shockFrom then
					local d = npc.shockFrom - npc.position
					npc.targetYaw = math.atan2(-d.X, -d.Z)
				end
				showPop(npc, rehyped and "!!" or "!", Color3.fromRGB(255, 225, 80), 0.75, false)
				Crowd.npcInspired:Fire(npc, rehyped)
			end
			if npc.state == "shock" and clock - npc.stateSince > (npc.shockLength or 0.9) then
				setState(npc, "huss")
			end
			if npc.flinchAt and now >= npc.flinchAt then
				npc.flinchAt = nil
				if npc.state == "party" and not npc.sit then
					npc.flinchSince = clock
				end
			end
			-- Watching: turn to the stage when it starts, back to the party when it ends.
			local watching = npc.watchFrom ~= nil and now >= npc.watchFrom and now < npc.watchUntil and npc.state == "party"
			if watching ~= (npc.watching == true) then
				npc.watching = watching
				if watching then
					npc.targetYaw = npc.watchYaw
				elseif npc.state == "party" then
					npc.targetYaw = npc.baseYaw
				end
			end
			npc.watch += ((watching and 1 or 0) - npc.watch) * math.min(1, dt * 7)
			if (npc.state == "huss" or npc.state == "shock") and now >= npc.inspiredUntil and not npc.shockAt then
				setState(npc, "party")
				npc.hype = 1
				npc.targetYaw = npc.baseYaw
			end
		end

		-- Target pose.
		clearTarget()
		local isHuss = npc.state == "huss"
		local pumpT
		if isHuss then
			local phase = townSync and 0 or npc.phase * Crowd.HUSS_LOOSENESS
			local pumpIndex = math.floor(beat + phase)
			local big = pumpIndex % 3 == 2
			-- The performer's own beats come first: the converted pump WITH them, and wait coiled
			-- in between, before going back to the venue's beat.
			local syncT, syncIndex = nil, nil
			local beats = npc.syncBeats
			if beats then
				if now > beats[#beats] + period * 0.7 then
					npc.syncBeats = nil
				else
					for i, at in beats do
						local t = (now - at) / period + 0.3
						if t >= 0 and t < 1 then
							syncT, syncIndex = t, i
							break
						end
					end
					syncT = syncT or 0
				end
			end
			if syncT then
				pumpT = hussPose(npc, beat, true, syncT)
				if syncIndex and syncT >= 0.3 and npc.lastSync ~= syncIndex then
					npc.lastSync = syncIndex
					if near then
						npc.puff:Emit(5)
						if syncIndex == #beats or math.random() < 0.35 then
							showPop(npc, syncIndex == #beats and "HUSS!" or "HUSS", Color3.fromRGB(255, 255, 255), 0.55, false)
						end
					end
				end
			else
				pumpT = hussPose(npc, beat, big)
				if pumpIndex ~= npc.lastPumpIndex then
					npc.lastPumpIndex = pumpIndex
					if near then
						npc.puff:Emit(big and 4 or 2)
						if big and (townSync or math.random() < 0.3) then
							showPop(npc, "HUSS", Color3.fromRGB(255, 255, 255), 0.5, false)
						end
					end
				end
			end
			if npc.rehypeUntil and clock < npc.rehypeUntil then
				target.bounce += sin((1 - (npc.rehypeUntil - clock) / 0.9) * pi) * 1.3
			end
		elseif npc.state == "shock" then
			if npc.reaction then
				CrowdClips.sample(npc.reaction, clock - npc.stateSince, target, npc.reactionMirror, npc.reactScale)
			else
				shockPose(npc, clock - npc.stateSince)
			end
		else
			partyPose(npc, danceBeat, clock)
			if npc.watch > 0.01 then
				watchPose(npc, npc.watch, focus)
			end
			if npc.flinchSince then
				local elapsed = clock - npc.flinchSince
				if elapsed > CrowdClips.flinch.length then
					npc.flinchSince = nil
				else
					CrowdClips.sample(CrowdClips.flinch, elapsed, target, npc.reactionMirror, 1)
				end
			end
		end

		-- Paparazzi: the odd camera flash.
		local flash = npc.flash
		if flash then
			if clock >= flash.nextAt and npc.state == "party" then
				flash.nextAt = clock + 1.2 + math.random() * 4.5
				flash.untilTime = clock + 0.11
				if near then
					Audio.play("shutter", { volume = math.clamp(1 - distance / 120, 0, 1) * 0.5, pitch = 0.9 + math.random() * 0.3 })
				end
			end
			local on = clock < flash.untilTime and near
			flash.light.Brightness = on and 9 or 0
			flash.part.Transparency = on and 0 or 1
		end

		-- Smooth towards the target pose.
		local pose = npc.pose
		for key, value in target do
			pose[key] += (value - pose[key]) * blend
		end
		if npc.targetYaw then
			local delta = (npc.targetYaw - npc.yaw + pi) % TAU - pi
			npc.yaw += delta * math.min(1, dt * 7)
		end

		-- Pose -> part CFrames.
		local s = npc.scale
		local bounce = pose.bounce
		local spread = pose.spread
		if bounce < 0 and not (npc.sit and npc.state == "party") then
			spread = math.max(spread, math.acos(math.clamp((2 + bounce) / 2, 0.55, 1)))
		end
		local rootCF = CFrame.new(npc.position.X, npc.position.Y, npc.position.Z) * CFrame.Angles(0, npc.yaw, 0) * CFrame.new(pose.offsetX, 0, pose.offsetZ)
		if clearCamera or npc.hidden then
			-- The cinematic camera goes where it likes; nobody gets to stand in front of the lens.
			local dx, dz = npc.position.X - cameraPosition.X, npc.position.Z - cameraPosition.Z
			local hide = clearCamera and dx * dx + dz * dz < CLEAR_RADIUS * CLEAR_RADIUS and cameraPosition.Y - npc.position.Y < 9
			if hide ~= (npc.hidden == true) then
				npc.hidden = hide
				for _, part in npc.model:GetChildren() do
					if part:IsA("BasePart") then
						part.LocalTransparencyModifier = hide and 1 or 0
					end
				end
			end
		end
		local hipCF = rootCF * CFrame.new(0, (2 + bounce) * s, 0)
		local torsoCF = hipCF * CFrame.Angles(pose.lean, pose.twist, pose.sway) * CFrame.new(0, s, 0)
		local headCF = torsoCF * CFrame.new(0, 1.5 * s, 0) * CFrame.Angles(pose.headPitch, pose.headYaw, 0)
		local armRCF = torsoCF * CFrame.new(1.5 * s, 0.75 * s, 0) * CFrame.Angles(pose.armRx, 0, pose.armRz) * CFrame.new(0, -0.75 * s, 0)
		local armLCF = torsoCF * CFrame.new(-1.5 * s, 0.75 * s, 0) * CFrame.Angles(pose.armLx, 0, -pose.armLz) * CFrame.new(0, -0.75 * s, 0)
		local legRCF = hipCF * CFrame.new(0.5 * s, 0, 0) * CFrame.Angles(pose.legRx, 0, spread) * CFrame.new(0, -s, 0)
		local legLCF = hipCF * CFrame.new(-0.5 * s, 0, 0) * CFrame.Angles(pose.legLx, 0, -spread) * CFrame.new(0, -s, 0)

		n += 1
		moveParts[n], moveCFrames[n] = npc.torso, torsoCF
		n += 1
		moveParts[n], moveCFrames[n] = npc.head, headCF
		n += 1
		moveParts[n], moveCFrames[n] = npc.armR, armRCF
		n += 1
		moveParts[n], moveCFrames[n] = npc.armL, armLCF
		n += 1
		moveParts[n], moveCFrames[n] = npc.legR, legRCF
		n += 1
		moveParts[n], moveCFrames[n] = npc.legL, legLCF
		for _, e in npc.extras do
			local relativeTo = e.relativeTo
			local base = relativeTo == "head" and headCF or (relativeTo == "torso" and torsoCF or (relativeTo == "armR" and armRCF or armLCF))
			n += 1
			moveParts[n], moveCFrames[n] = e.part, base * e.offset
		end
		if isHuss and pumpT then
			-- Dribble: the ball leaves the hand on the exhale, hits the floor, comes back.
			local hand = armRCF * CFrame.new(0, -1.2 * s, -0.3 * s)
			local groundY = npc.position.Y + 0.55 * s
			local drop = pumpT < 0.3 and (pumpT / 0.3) or (1 - (pumpT - 0.3) / 0.7)
			drop = 1 - (1 - drop) * (1 - drop)
			local y = hand.Position.Y + (groundY - hand.Position.Y) * drop
			n += 1
			moveParts[n], moveCFrames[n] = npc.ball, CFrame.new(hand.Position.X, math.max(groundY, y), hand.Position.Z)
		end
	end

	for i = n + 1, #moveParts do
		moveParts[i] = nil
		moveCFrames[i] = nil
	end
	workspace:BulkMoveTo(moveParts, moveCFrames, Enum.BulkMoveMode.FireCFrameChanged)

	-- HUSS. HUSS. HUSS! from the crowd, louder the more of them have locked in. (The classic chant:
	-- ShowFeel's chant replaces it, Audio.classic.)
	if beatIndex ~= crowd.lastChantBeat then
		crowd.lastChantBeat = beatIndex
		if Audio.classic and crowd.inspired >= 3 and distance < 240 then
			local fraction = crowd.inspired / #crowd.npcs
			local big = beatIndex % 3 == 2
			Audio.play(big and "hussBig" or "huss", {
				volume = (0.2 + 0.8 * fraction) * math.clamp(1 - distance / 240, 0, 1) * (big and 0.9 or 0.6),
				pitch = big and 0.74 or 0.8,
			})
		end
	end
end

local function update(dt)
	local started = os.clock()
	frameCounter += 1
	smoothedDt += (math.min(dt, 0.1) - smoothedDt) * 0.05
	Crowd.lite = smoothedDt > 1 / 40
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local now = serverNow()
	local clock = os.clock()
	local cameraPosition = camera.CFrame.Position
	for _, crowd in crowdList do
		updateCrowd(crowd, dt, now, clock, cameraPosition)
	end
	Crowd.updateMs = (os.clock() - started) * 1000
end

-- Public ------------------------------------------------------------------------------------------
local function crowdOf(venueId: string?)
	return crowds[venueId or "party"]
end

function Crowd.count(venueId: string?): number
	local crowd = crowdOf(venueId)
	return crowd and #crowd.npcs or 0
end

function Crowd.inspiredCount(venueId: string?): number
	local crowd = crowdOf(venueId)
	return crowd and crowd.inspired or 0
end

function Crowd.inspiredFraction(venueId: string?): number
	local crowd = crowdOf(venueId)
	if not crowd or #crowd.npcs == 0 then
		return 0
	end
	return crowd.inspired / #crowd.npcs
end

function Crowd.bpm(venueId: string?): number
	local crowd = crowdOf(venueId)
	return crowd and crowd.bpm or Crowd.BPM
end

-- How far the camera was from this crowd on its last update.
function Crowd.distance(venueId: string?): number
	local crowd = crowdOf(venueId)
	return crowd and crowd.distance or math.huge
end

function Crowd.getNpc(venueId: string?, index: number)
	local crowd = crowdOf(venueId)
	return crowd and crowd.npcs[index]
end

-- Everyone of a kind ("bouncer", "dj", "queue"...) at a venue, extras included.
function Crowd.findKind(venueId: string, kind: string)
	local found = {}
	local crowd = crowdOf(venueId)
	if crowd then
		for _, npc in crowd.all do
			if npc.kind == kind then
				table.insert(found, npc)
			end
		end
	end
	return found
end

function Crowd.setTownSync(venueId: string, enabled: boolean)
	local crowd = crowdOf(venueId)
	if crowd then
		crowd.townSync = enabled
	end
end

-- Whether a venue is locked in: its whole crowd HUSSing on one beat.
function Crowd.isTownSync(venueId: string?): boolean
	local crowd = crowdOf(venueId)
	return crowd ~= nil and crowd.townSync == true
end

-- For the sound lab: how many of a venue's guests are partying, watching, in shock and HUSSing.
function Crowd.stateCounts(venueId: string?)
	local counts = { party = 0, watching = 0, shock = 0, huss = 0 }
	local crowd = crowdOf(venueId)
	if crowd then
		for _, npc in crowd.npcs do
			local key = npc.state == "party" and (npc.watching and "watching" or "party") or npc.state
			counts[key] = (counts[key] or 0) + 1
		end
	end
	return counts
end

-- Where a chant comes from: up to `count` of a venue's HUSSing guests, taken evenly through the
-- crowd, at about head height. The chant's voices stand there (ShowFeel), so a crowd sounds as wide
-- as it is. With `turning`, guests still in their moment of shock count too: they are joining in.
function Crowd.chantSpots(venueId: string, count: number, turning: boolean?): { Vector3 }
	local crowd = crowdOf(venueId)
	local spots = {}
	if not crowd or count <= 0 then
		return spots
	end
	local hussing = {}
	for _, npc in crowd.npcs do
		if npc.state == "huss" or (turning and npc.state == "shock") then
			table.insert(hussing, npc)
		end
	end
	local n = #hussing
	local take = math.min(count, n)
	for k = 1, take do
		local npc = hussing[math.floor((k - 0.5) * n / take) + 1]
		local part = npc.torso
		table.insert(spots, (part and part.Position or npc.position) + Vector3.new(0, 1.5, 0))
	end
	return spots
end

-- The UI lab: the first `count` guests of a venue HUSSing for `seconds`, as if a show-off had just
-- converted them, and the rest back to the party. Returns how many are HUSSing.
function Crowd.labInspire(venueId: string, count: number, seconds: number): number
	local crowd = crowdOf(venueId)
	if not crowd then
		return 0
	end
	local now = serverNow()
	for index, npc in crowd.npcs do
		if index <= count then
			npc.inspiredUntil = now + seconds
			if npc.state == "party" and not npc.shockAt then
				local d = crowd.venue.stage - npc.position
				npc.targetYaw = math.atan2(-d.X, -d.Z)
				setState(npc, "huss")
			end
		else
			npc.inspiredUntil = 0
		end
	end
	return crowd.inspired
end

-- Snapshot from the server (join / venue lock-in): who is inspired right now.
function Crowd.applySnapshot(snapshot)
	local now = serverNow()
	for venueId, data in snapshot.venues or {} do
		local crowd = crowds[venueId]
		if crowd then
			for index, untilTime in data.inspiredUntil do
				local npc = crowd.npcs[index]
				if npc then
					npc.inspiredUntil = math.max(npc.inspiredUntil, untilTime)
					if untilTime > now and npc.state == "party" and not npc.shockAt then
						local d = crowd.venue.stage - npc.position
						npc.targetYaw = math.atan2(-d.X, -d.Z)
						setState(npc, "huss")
					end
				end
			end
		end
	end
end

-- A show-off happened: schedule what every figure does about it. Returns { { index, time } } in
-- order: when each converted figure reacts (the performer's INSPIRED counter rides it).
--
-- script says how this move wants its crowd (all optional; a bare number is taken as impactAt):
--   impactAt   when the big moment lands, as a fraction of the move's length
--   noticeAt   when the crowd starts to watch, same units
--   beats      the performer's HUSS beats, same units: the converted pump on these
--   wave       { origin = Vector3, speed = studs per second }: a shockwave from that point. Each
--              figure reacts when the front reaches it. Without one, reactions spread over the
--              tail of the move by distance, as they always have
--   focus      function returning where the performer is, for heads to follow
function Crowd.onShowOff(info, script)
	if typeof(script) == "number" then
		script = { impactAt = script }
	end
	script = script or {}
	local schedule = {}
	local crowd = crowdOf(info.venue)
	if not crowd then
		return schedule
	end
	local npcs = crowd.npcs
	local impactAt = script.impactAt or 0.58
	local impact = info.t0 + info.duration * impactAt -- the move's big moment
	local tail = info.duration * 0.36 -- everyone has reacted before the show ends
	local noticeFrom = info.t0 + info.duration * (script.noticeAt or math.max(impactAt - 0.4, 0.06))
	local wave = script.wave
	local beats = nil
	if script.beats then
		beats = {}
		for _, fraction in script.beats do
			table.insert(beats, info.t0 + info.duration * fraction)
		end
	end
	crowd.focusFn = script.focus
	crowd.focusUntil = info.t0 + info.duration + 0.5
	local farthest = 1
	for index = 1, info.inspired do
		local npc = npcs[index]
		if npc then
			farthest = math.max(farthest, (npc.position - info.origin).Magnitude)
		end
	end
	for index, npc in npcs do
		local away = npc.position - info.origin
		local distance = away.Magnitude
		local inspired = index <= info.inspired
		if not inspired and distance > NOTICE_RANGE then
			continue
		end
		local at
		if wave then
			local flat = npc.position - wave.origin
			at = impact + math.sqrt(flat.X * flat.X + flat.Z * flat.Z) / wave.speed
		else
			at = impact + (math.min(distance, farthest) / farthest) * tail
		end
		-- Nearest first, and never all on the same frame.
		npc.watchFrom = noticeFrom + math.min(distance / 70, 0.45) + (npc.slot.seed % 13) / 13 * 0.3
		npc.watchUntil = inspired and at or at + 1.3
		npc.watchYaw = math.atan2(away.X, away.Z)
		if inspired then
			npc.shockAt = at
			npc.shockFrom = info.origin
			npc.inspiredUntil = math.max(npc.inspiredUntil, info.npcUntil)
			npc.syncBeats = beats
			npc.lastSync = nil
			npc.reactScale = math.clamp(1.25 - distance / 80, 0.82, 1.25)
			table.insert(schedule, { index = index, time = at })
		else
			npc.flinchAt = at
		end
	end
	table.sort(schedule, function(a, b)
		return a.time < b.time
	end)
	return schedule
end

function Crowd.init()
	folder = Instance.new("Folder")
	folder.Name = "Crowd"
	local clientFx = workspace:FindFirstChild("ClientFX")
	if not clientFx then
		clientFx = Instance.new("Folder")
		clientFx.Name = "ClientFX"
		clientFx.Parent = workspace
	end
	folder.Parent = clientFx

	for _, venue in Venues.list do
		local crowdFolder = Instance.new("Folder")
		crowdFolder.Name = venue.id
		crowdFolder.Parent = folder
		local crowd = {
			id = venue.id,
			venue = venue,
			folder = crowdFolder,
			npcs = {}, -- the people you can convert, by index (toughness order)
			all = {}, -- npcs + ambient extras
			inspired = 0,
			townSync = false,
			lastChantBeat = -1,
			bpm = venue.bpm or Crowd.BPM,
			focus = venue.focus,
			distance = math.huge,
			frame = #crowdList, -- staggers the crowds' off-frames
			carriedDt = 0,
			moveParts = {},
			moveCFrames = {},
		}
		for _, slot in WorldSpec.getNpcSlots(venue.id) do
			local npc = buildNpc(slot, crowd)
			table.insert(crowd.npcs, npc)
			table.insert(crowd.all, npc)
		end
		for _, slot in WorldSpec.getAmbientSlots(venue.id) do
			table.insert(crowd.all, buildNpc(slot, crowd))
		end
		crowds[venue.id] = crowd
		table.insert(crowdList, crowd)
	end
	-- The people walking to the club belong to no venue: their crowd follows the camera.
	local streetFolder = Instance.new("Folder")
	streetFolder.Name = "street"
	streetFolder.Parent = folder
	local street = {
		id = "street",
		folder = streetFolder,
		npcs = {},
		all = {},
		inspired = 0,
		townSync = false,
		lastChantBeat = -1,
		bpm = Crowd.BPM,
		focus = Vector3.zero,
		followCamera = true,
		distance = 0,
		frame = 0,
		carriedDt = 0,
		moveParts = {},
		moveCFrames = {},
	}
	for _, slot in WorldSpec.getStreetWalkers() do
		local npc = buildNpc(slot, street)
		npc.travelled = slot.offset % slot.length
		npc.stride = slot.seed % 7
		table.insert(street.all, npc)
	end
	table.insert(crowdList, street)

	for _ = 1, 12 do
		table.insert(popPool, makePop())
	end
	RunService.Heartbeat:Connect(update)
end

return Crowd
