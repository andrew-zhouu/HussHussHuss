-- The partygoers. Built and animated entirely on the client from WorldSpec's deterministic slots:
-- the server only tracks until when each one stays inspired.
--
-- Each partygoer is a classic blocky figure made of anchored parts that are posed procedurally
-- every frame (one BulkMoveTo for the whole crowd). States: party (dancing on the beat) ->
-- shock (someone just showed off) -> huss (locked in: HUSS HUSS HUSS) -> back to party.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Audio = require(script.Parent.Audio)

local Crowd = {}

Crowd.BPM = 140
Crowd.updateMs = 0 -- cost of the last update (dev perf readout)
Crowd.lite = false -- true while the device is struggling
Crowd.inspiredChanged = Signal.new() -- (count, total)
Crowd.npcInspired = Signal.new() -- (npc, rehyped) fired the moment a partygoer gets shocked

local npcs = {}
local folder
local moveParts, moveCFrames = {}, {}
local inspiredCount = 0
local frameCounter = 0
local townSync = false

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

local function buildNpc(slot)
	local rng = Random.new(slot.seed)
	local scale = rng:NextNumber(0.98, 1.16)
	local skin = SKIN[rng:NextInteger(1, #SKIN)]
	local shirt = SHIRT[rng:NextInteger(1, #SHIRT)]
	local pants = PANTS[rng:NextInteger(1, #PANTS)]
	local model = Instance.new("Model")
	model.Name = "Partygoer" .. slot.index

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
	local armL = makePart("ArmL", Vector3.new(1, 2, 1) * scale, skin)
	local armR = makePart("ArmR", Vector3.new(1, 2, 1) * scale, skin)
	local legL = makePart("LegL", Vector3.new(1, 2, 1) * scale, pants)
	local legR = makePart("LegR", Vector3.new(1, 2, 1) * scale, pants)

	local npc = {
		slot = slot,
		index = slot.index,
		kind = slot.kind,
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
		extras = {}, -- { part, relativeTo = "head" | "armR" | "armL", offset = CFrame }
		style = rng:NextInteger(1, 5),
		phase = rng:NextNumber(0, 1),
		speed = rng:NextInteger(1, 2) == 1 and 1 or 0.5,
		state = "party",
		stateSince = 0,
		inspiredUntil = 0,
		shockAt = nil,
		shockFrom = nil,
		hype = 1,
		pose = { bounce = 0, lean = 0, twist = 0, sway = 0, headPitch = 0, headYaw = 0, armLx = 0, armLz = 0, armRx = 0, armRz = 0, legLx = 0, legRx = 0, spread = 0, offsetX = 0 },
		lastPumpIndex = -1,
	}

	-- Sleeves (shirt colour on the upper arm) are implied by a short torso-coloured cap.
	local function extra(part, relativeTo, offset)
		table.insert(npc.extras, { part = part, relativeTo = relativeTo, offset = offset })
		part.Parent = model
	end

	local hairColor = HAIR[rng:NextInteger(1, #HAIR)]
	local headgear = rng:NextInteger(1, 6)
	if slot.kind == "dj" then
		-- Headphones.
		extra(makePart("Band", Vector3.new(1.5, 0.22, 0.3) * scale, Color3.fromRGB(20, 20, 26)), "head", CFrame.new(0, 0.66 * scale, 0))
		extra(makePart("CupL", Vector3.new(0.3, 0.7, 0.7) * scale, Color3.fromRGB(255, 70, 170), Enum.Material.Neon), "head", CFrame.new(-0.72 * scale, 0.1 * scale, 0))
		extra(makePart("CupR", Vector3.new(0.3, 0.7, 0.7) * scale, Color3.fromRGB(255, 70, 170), Enum.Material.Neon), "head", CFrame.new(0.72 * scale, 0.1 * scale, 0))
	elseif headgear <= 3 then
		extra(makePart("Hair", Vector3.new(1.34, 0.5, 1.34) * scale, hairColor), "head", CFrame.new(0, 0.5 * scale, 0.02 * scale))
		extra(makePart("HairBack", Vector3.new(1.34, 0.7, 0.4) * scale, hairColor), "head", CFrame.new(0, 0.1 * scale, 0.5 * scale))
	elseif headgear == 4 then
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
	elseif headgear == 5 then
		-- Cap.
		local capColor = SHIRT[rng:NextInteger(1, #SHIRT)]
		extra(makePart("Cap", Vector3.new(1.36, 0.42, 1.36) * scale, capColor), "head", CFrame.new(0, 0.52 * scale, 0))
		extra(makePart("Brim", Vector3.new(1.2, 0.12, 0.7) * scale, capColor), "head", CFrame.new(0, 0.36 * scale, -0.92 * scale))
	end
	if rng:NextNumber() < 0.3 or slot.kind == "vip" then
		extra(makePart("Shades", Vector3.new(1.16, 0.3, 0.16) * scale, Color3.fromRGB(12, 12, 16)), "head", CFrame.new(0, 0.12 * scale, -0.62 * scale))
	end
	if slot.kind == "dancer" and rng:NextNumber() < 0.45 then
		local stickColor = SHIRT[rng:NextInteger(1, 6)]
		local stick = makePart("GlowStick", Vector3.new(0.18, 1.5, 0.18) * scale, stickColor, Enum.Material.Neon)
		extra(stick, "armR", CFrame.new(0, -1.5 * scale, -0.2 * scale))
	end
	if slot.kind == "bar" or slot.kind == "pool" or slot.kind == "vip" then
		local cup = makePart("Cup", Vector3.new(0.55, 0.7, 0.55) * scale, SHIRT[rng:NextInteger(1, 6)], Enum.Material.Neon)
		extra(cup, "armL", CFrame.new(0, -1.25 * scale, -0.35 * scale))
		npc.holdsCup = true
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
	model.Parent = folder
	return npc
end

-- Overhead text pops ("!", "HUSS") shared by the whole crowd.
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
	target.legLx, target.legRx, target.spread, target.offsetX = 0, 0, 0, 0
end

local function partyPose(npc, beat)
	local b = beat * npc.speed + npc.phase
	local kind = npc.kind
	if kind == "dj" then
		target.bounce = abs(sin(pi * beat)) * 0.3
		target.armRx = 2.7 + sin(TAU * beat) * 0.35
		target.armRz = 0.2
		target.armLx = 0.9
		target.headPitch = -0.2 * abs(sin(pi * beat))
		target.twist = sin(pi * beat * 0.5) * 0.15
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
local function hussPose(npc, beat, big)
	local intensity = 0.8 + npc.hype * 0.25
	local phase = townSync and 0 or npc.phase
	local t = (beat + phase) % 1 -- one pump per beat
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

local function setState(npc, state)
	if npc.state == state then
		return
	end
	local wasHuss = npc.state == "huss" or npc.state == "shock"
	npc.state = state
	npc.stateSince = os.clock()
	local isHuss = state == "huss" or state == "shock"
	if isHuss ~= wasHuss then
		inspiredCount += isHuss and 1 or -1
		Crowd.inspiredChanged:Fire(inspiredCount, #npcs)
	end
	npc.ball.Transparency = state == "huss" and 0 or 1
	for _, e in npc.extras do
		if e.part.Name == "Cup" or e.part.Name == "GlowStick" then
			e.part.Transparency = isHuss and 1 or 0
		end
	end
end

-- Rolling frame time; below ~40 fps the crowd drops to every other frame.
local smoothedDt = 1 / 60
local carriedDt = 0
local lastChantBeat = -1

local function update(dt)
	local started = os.clock()
	frameCounter += 1
	smoothedDt += (math.min(dt, 0.1) - smoothedDt) * 0.05
	Crowd.lite = smoothedDt > 1 / 40
	if Crowd.lite and frameCounter % 2 == 0 then
		carriedDt = dt
		return
	end
	dt += carriedDt
	carriedDt = 0
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local party = WorldSpec.Party
	local distance = (camera.CFrame.Position - party.floorCenter).Magnitude
	if distance > 320 and frameCounter % 3 ~= 0 then
		return -- far away: animate at a third of the frame rate
	end
	local now = serverNow()
	local clock = os.clock()
	local beat = now * Crowd.BPM / 60
	local beatIndex = math.floor(beat)
	local blend = math.min(1, dt * 18 * (distance > 320 and 3 or 1))
	local n = 0

	for _, npc in npcs do
		-- State transitions.
		if npc.shockAt and now >= npc.shockAt then
			npc.shockAt = nil
			local rehyped = npc.state == "huss"
			npc.hype = rehyped and 2 or 1
			npc.state = rehyped and "huss" or npc.state
			if not rehyped then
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
		if npc.state == "shock" and clock - npc.stateSince > 0.9 then
			setState(npc, "huss")
		end
		if (npc.state == "huss" or npc.state == "shock") and now >= npc.inspiredUntil and not npc.shockAt then
			setState(npc, "party")
			npc.hype = 1
			npc.targetYaw = npc.baseYaw
		end

		-- Target pose.
		clearTarget()
		local isHuss = npc.state == "huss"
		local pumpT
		if isHuss then
			local phase = townSync and 0 or npc.phase
			local pumpIndex = math.floor(beat + phase)
			local big = pumpIndex % 3 == 2
			pumpT = hussPose(npc, beat, big)
			if npc.rehypeUntil and clock < npc.rehypeUntil then
				target.bounce += sin((1 - (npc.rehypeUntil - clock) / 0.9) * pi) * 1.3
			end
			if pumpIndex ~= npc.lastPumpIndex then
				npc.lastPumpIndex = pumpIndex
				if distance < 230 then
					npc.puff:Emit(big and 4 or 2)
					if big and (townSync or math.random() < 0.3) then
						showPop(npc, "HUSS", Color3.fromRGB(255, 255, 255), 0.5, false)
					end
				end
			end
		elseif npc.state == "shock" then
			shockPose(npc, clock - npc.stateSince)
		else
			partyPose(npc, beat)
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
		if bounce < 0 then
			spread = math.max(spread, math.acos(math.clamp((2 + bounce) / 2, 0.55, 1)))
		end
		local rootCF = CFrame.new(npc.position.X + pose.offsetX, npc.position.Y, npc.position.Z) * CFrame.Angles(0, npc.yaw, 0)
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
			local base = e.relativeTo == "head" and headCF or (e.relativeTo == "armR" and armRCF or armLCF)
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

	-- HUSS. HUSS. HUSS! from the crowd, louder the more of them have locked in.
	if beatIndex ~= lastChantBeat then
		lastChantBeat = beatIndex
		if inspiredCount >= 3 and distance < 240 then
			local fraction = inspiredCount / #npcs
			local big = beatIndex % 3 == 2
			Audio.play(big and "hussBig" or "huss", {
				volume = (0.2 + 0.8 * fraction) * math.clamp(1 - distance / 240, 0, 1) * (big and 0.9 or 0.6),
				pitch = big and 0.74 or 0.8,
			})
		end
	end
	Crowd.updateMs = (os.clock() - started) * 1000
end

-- Public ------------------------------------------------------------------------------------------
function Crowd.count(): number
	return #npcs
end

function Crowd.inspiredCount(): number
	return inspiredCount
end

function Crowd.inspiredFraction(): number
	if #npcs == 0 then
		return 0
	end
	return inspiredCount / #npcs
end

function Crowd.getNpc(index: number)
	return npcs[index]
end

function Crowd.setTownSync(enabled: boolean)
	townSync = enabled
end

-- Snapshot from the server (join / town event): who is inspired right now.
function Crowd.applySnapshot(snapshot)
	local now = serverNow()
	for index, untilTime in snapshot.inspiredUntil do
		local npc = npcs[index]
		if npc then
			npc.inspiredUntil = math.max(npc.inspiredUntil, untilTime)
			if untilTime > now and npc.state == "party" and not npc.shockAt then
				local d = WorldSpec.Party.stage - npc.position
				npc.targetYaw = math.atan2(-d.X, -d.Z)
				setState(npc, "huss")
			end
		end
	end
end

-- A show-off happened: schedule the wave of reactions. Returns { { index, time } } in order.
function Crowd.onShowOff(info)
	local schedule = {}
	local impact = info.t0 + info.duration * 0.58 -- the move's big moment
	local tail = info.duration * 0.36 -- everyone has reacted before the show ends
	local farthest = 1
	for index = 1, info.inspired do
		local npc = npcs[index]
		if npc then
			farthest = math.max(farthest, (npc.position - info.origin).Magnitude)
		end
	end
	for index = 1, info.inspired do
		local npc = npcs[index]
		if npc then
			local distance = (npc.position - info.origin).Magnitude
			local at = impact + (distance / farthest) * tail
			npc.shockAt = at
			npc.shockFrom = info.origin
			npc.inspiredUntil = math.max(npc.inspiredUntil, info.npcUntil)
			table.insert(schedule, { index = index, time = at })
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

	for _, slot in WorldSpec.getNpcSlots() do
		table.insert(npcs, buildNpc(slot))
	end
	for _ = 1, 12 do
		table.insert(popPool, makePop())
	end
	RunService.Heartbeat:Connect(update)
end

return Crowd
