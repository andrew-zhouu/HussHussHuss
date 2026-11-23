-- Brings the map to life on the client: dance floor, lights, speakers, balloons, searchlights,
-- flickering lamps, fireworks. Also shifts the whole party from "party" colours to "locked in"
-- orange as more of the crowd starts HUSSing.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local Crowd = require(script.Parent.Crowd)

local WorldFX = {}

WorldFX.updateMs = 0 -- cost of the last update (dev perf readout)

local PALETTE = {
	Color3.fromRGB(255, 70, 170), Color3.fromRGB(60, 225, 255), Color3.fromRGB(255, 205, 80),
	Color3.fromRGB(150, 100, 255), Color3.fromRGB(255, 130, 40), Color3.fromRGB(150, 255, 110),
}
local LOCKED_A = Color3.fromRGB(255, 140, 40)
local LOCKED_B = Color3.fromRGB(255, 236, 200)
local DARK = Color3.fromRGB(26, 22, 40)
local BLACK = Color3.new(0, 0, 0)
local TILE_DIM = 0.5 -- neon tiles at full value blow out the whole floor

local sin, cos, abs, floor, pi = math.sin, math.cos, math.abs, math.floor, math.pi

local tiles, bulbs, eqBars, cones, discoLights, spots, lenses = {}, {}, {}, {}, {}, {}, {}
local searchlights, bobbers, floaters, silhouettes, windows, flickers = {}, {}, {}, {}, {}, {}
local discoBall, stageRing, stageBeam, stageShaft, floorGlow, partySignLabel, confettiSource
local fireworks = {}
local lockedSmooth = 0
local stageActive = false
local lastStep = -1
local townMode = false
local flash = 0 -- 0..1 extra brightness after a show-off
local bobParts, bobCFrames = {}, {}

local function serverNow()
	return workspace:GetServerTimeNow()
end

local function hash(a: number, b: number): number
	local x = sin(a * 127.1 + b * 311.7) * 43758.5453
	return x - floor(x)
end

local function collect()
	for _, t in CollectionService:GetTagged("DanceTile") do
		table.insert(tiles, { part = t, ix = t:GetAttribute("Ix"), iz = t:GetAttribute("Iz") })
	end
	for _, b in CollectionService:GetTagged("Bulb") do
		table.insert(bulbs, { part = b, index = b:GetAttribute("Index"), base = b.Color })
	end
	for _, b in CollectionService:GetTagged("EqBar") do
		table.insert(eqBars, { part = b, index = b:GetAttribute("Index"), baseY = b:GetAttribute("BaseY"), x = b.Position.X, z = b.Position.Z, w = b.Size.X, d = b.Size.Z })
	end
	for _, c in CollectionService:GetTagged("SpeakerCone") do
		table.insert(cones, { part = c, size = c.Size, phase = c:GetAttribute("Phase") })
	end
	for _, d in CollectionService:GetTagged("DiscoLight") do
		table.insert(discoLights, { part = d, index = d:GetAttribute("Index"), light = d:FindFirstChildOfClass("SpotLight") })
	end
	for _, s in CollectionService:GetTagged("PartySpot") do
		table.insert(spots, { part = s, index = s:GetAttribute("Index"), origin = s.Position, light = s:FindFirstChildOfClass("SpotLight") })
	end
	for _, l in CollectionService:GetTagged("PartySpotLens") do
		lenses[l:GetAttribute("Index")] = l
	end
	for _, s in CollectionService:GetTagged("Searchlight") do
		table.insert(searchlights, { part = s, position = s.Position, phase = s:GetAttribute("Phase") })
	end
	for _, b in CollectionService:GetTagged("Bob") do
		table.insert(bobbers, { part = b, base = b.CFrame, phase = b:GetAttribute("Phase") or 0, amp = b:GetAttribute("Amp") or 0.3 })
	end
	for _, m in CollectionService:GetTagged("FloatModel") do
		table.insert(floaters, { model = m, base = m:GetPivot(), phase = m:GetAttribute("Phase") or 0 })
	end
	for _, m in CollectionService:GetTagged("Silhouette") do
		table.insert(silhouettes, { model = m, base = m:GetPivot(), phase = m:GetAttribute("Phase") or 0 })
	end
	for _, w in CollectionService:GetTagged("WindowGlow") do
		table.insert(windows, { part = w, index = w:GetAttribute("Index") })
	end
	for _, f in CollectionService:GetTagged("Flicker") do
		local lights = {}
		for _, child in f:GetChildren() do
			if child:IsA("Light") then
				table.insert(lights, { light = child, brightness = child.Brightness })
			end
		end
		table.insert(flickers, { part = f, style = f:GetAttribute("FlickerStyle"), lights = lights, color = f.Color, nextAt = 0, on = true })
	end
	discoBall = CollectionService:GetTagged("DiscoBall")[1]
	stageRing = CollectionService:GetTagged("StageRing")[1]
	stageBeam = CollectionService:GetTagged("StageBeam")[1]
	stageShaft = stageBeam and stageBeam:FindFirstChild("Shaft")
	floorGlow = CollectionService:GetTagged("FloorGlow")[1]
	confettiSource = CollectionService:GetTagged("ConfettiSource")[1]
	local sign = CollectionService:GetTagged("PartySign")[1]
	if sign then
		local gui = sign:FindFirstChild("Sign")
		partySignLabel = gui and gui:FindFirstChild("Label")
	end
end

-- Fireworks over the mansion: the rest of town is having a great night.
local function buildFireworks()
	local clientFx = workspace:FindFirstChild("ClientFX") or Instance.new("Folder")
	clientFx.Name = "ClientFX"
	clientFx.Parent = workspace
	for i = 1, 4 do
		local part = Instance.new("Part")
		part.Name = "Firework"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Transparency = 1
		part.Size = Vector3.new(1, 1, 1)
		part.CFrame = CFrame.new((i - 2.5) * 70, 120, -300)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Enabled = false
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.Lifetime = NumberRange.new(1.4, 2.4)
		emitter.Speed = NumberRange.new(26, 60)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Drag = 2.2
		emitter.Acceleration = Vector3.new(0, -14, 0)
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 5), NumberSequenceKeypoint.new(1, 1.5) })
		emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
		emitter.LightEmission = 1
		emitter.LightInfluence = 0
		emitter.Parent = part
		local light = Instance.new("PointLight")
		light.Range = 60
		light.Brightness = 0
		light.Parent = part
		part.Parent = clientFx
		table.insert(fireworks, { part = part, emitter = emitter, light = light })
	end
	task.spawn(function()
		while true do
			task.wait(townMode and math.random(4, 12) / 10 or math.random(50, 130) / 10)
			local fw = fireworks[math.random(1, #fireworks)]
			local color = PALETTE[math.random(1, #PALETTE)]
			fw.part.CFrame = CFrame.new(math.random(-150, 150), math.random(95, 150), math.random(-330, -270))
			fw.emitter.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
			fw.emitter:Emit(townMode and 90 or 55)
			fw.light.Color = color
			fw.light.Brightness = 6
			task.delay(0.35, function()
				fw.light.Brightness = 0
			end)
		end
	end)
end

local function updateTiles(step: number, locked: number)
	local party = WorldSpec.Party
	local pattern = floor(step / 16) % 4
	for _, t in tiles do
		local ix, iz = t.ix, t.iz
		-- Tiles nearest the stage (high iz) convert first as the crowd locks in.
		local order = (party.tilesZ - iz) / party.tilesZ + hash(ix, iz) * 0.25
		local color
		local dim = TILE_DIM
		if locked > 0.02 and order < locked * 1.25 then
			local pulse = (step + (townMode and 0 or ix + iz)) % 2 == 0
			color = pulse and LOCKED_A or LOCKED_B:Lerp(LOCKED_A, 0.45)
			dim = pulse and 0.3 or 0.5
		else
			local on
			if pattern == 0 then
				on = (ix + iz + step) % 3 ~= 0
				color = PALETTE[(ix + iz + step) % #PALETTE + 1]
			elseif pattern == 1 then
				on = (iz + step) % 4 < 2
				color = PALETTE[(iz + floor(step / 2)) % #PALETTE + 1]
			elseif pattern == 2 then
				local ring = floor(math.sqrt((ix - 5.5) ^ 2 + (iz - 4) ^ 2) + 0.5)
				on = (ring - step) % 3 ~= 0
				color = PALETTE[(ring + step) % #PALETTE + 1]
			else
				on = hash(ix * 7 + step, iz * 3) > 0.35
				color = PALETTE[floor(hash(ix + step * 3, iz) * #PALETTE) + 1]
			end
			if not on then
				color = DARK
			end
		end
		t.part.Color = color:Lerp(BLACK, dim)
	end
end

local liteFrame = 0
local liteCarry = 0

local function update(dt: number)
	local started = os.clock()
	if Crowd.lite then
		liteFrame += 1
		if liteFrame % 2 == 0 then
			liteCarry = dt
			return
		end
		dt += liteCarry
		liteCarry = 0
	end
	local now = serverNow()
	local clock = os.clock()
	local beat = now * Crowd.BPM / 60
	local beatFrac = beat % 1
	local step = floor(beat * 2)
	local targetLocked = townMode and 1 or Crowd.inspiredFraction()
	lockedSmooth += (targetLocked - lockedSmooth) * math.min(1, dt * 2.5)
	local locked = lockedSmooth
	flash = math.max(0, flash - dt * 1.4)
	local kick = math.max(0, 1 - beatFrac * 3.2)

	if step ~= lastStep then
		lastStep = step
		updateTiles(step, locked)
		for _, b in bulbs do
			local lit = (b.index + step) % 3 ~= 0
			b.part.Color = lit and (locked > 0.9 and LOCKED_A or b.base) or DARK
		end
		for _, w in windows do
			local c = PALETTE[(w.index + floor(step / 8)) % #PALETTE + 1]
			w.part.Color = c:Lerp(LOCKED_A, locked * 0.85):Lerp(Color3.new(0, 0, 0), 0.25)
		end
		if partySignLabel then
			if locked > 0.985 then
				partySignLabel.Text = "LOCKED IN"
				partySignLabel.TextColor3 = (step % 2 == 0) and LOCKED_A or LOCKED_B
			else
				partySignLabel.Text = "PARTY"
				partySignLabel.TextColor3 = PALETTE[1]
			end
		end
	end

	-- DJ equaliser and speakers.
	for _, bar in eqBars do
		local level = 0.5 + hash(bar.index, floor(beat * 4)) * 2.6 * (0.45 + kick * 0.55)
		bar.part.Size = Vector3.new(bar.w, level, bar.d)
		bar.part.CFrame = CFrame.new(bar.x, bar.baseY + level / 2, bar.z)
	end
	for _, cone in cones do
		local s = 1 + kick * 0.16
		cone.part.Size = Vector3.new(cone.size.X, cone.size.Y * s, cone.size.Z * s)
	end

	-- Disco ball and its lights.
	if discoBall then
		local center = discoBall.Position
		discoBall.CFrame = CFrame.new(center) * CFrame.Angles(0, clock * 0.6, 0)
		for _, d in discoLights do
			d.part.CFrame = CFrame.new(center) * CFrame.Angles(0, clock * 0.9 + d.index * (pi / 3), 0) * CFrame.Angles(math.rad(-38 - (d.index % 3) * 11), 0, 0)
			if d.light then
				d.light.Brightness = 5 + kick * 4
			end
		end
	end

	-- Truss spotlights sweep the floor; once the crowd locks in they all snap to the stage.
	local party = WorldSpec.Party
	for _, spot in spots do
		local i = spot.index
		local sweep = Vector3.new(
			party.floorCenter.X + sin(clock * 0.7 + i * 1.3) * 26,
			0,
			party.floorCenter.Z + 4 + cos(clock * 0.55 + i * 0.9) * 16
		)
		local aim = sweep:Lerp(Vector3.new(party.stage.X, 0, party.stage.Z), locked * locked)
		local cf = CFrame.lookAt(spot.origin, aim)
		spot.part.CFrame = cf
		local color = PALETTE[(i + floor(beat / 2)) % #PALETTE + 1]:Lerp(LOCKED_A, locked)
		if spot.light then
			spot.light.Color = color
			spot.light.Brightness = 5 + kick * 3 + flash * 8
		end
		local lens = lenses[i]
		if lens then
			lens.CFrame = cf * CFrame.new(0, 0, -1.05)
			lens.Color = color
		end
	end

	for _, s in searchlights do
		s.part.CFrame = CFrame.new(s.position) * CFrame.Angles(0, clock * 0.28 + s.phase, 0) * CFrame.Angles(math.rad(52 + sin(clock * 0.4 + s.phase) * 14), 0, 0)
	end

	-- Bobbing balloons / pool toys.
	local n = 0
	for _, b in bobbers do
		n += 1
		bobParts[n] = b.part
		bobCFrames[n] = b.base * CFrame.new(sin(clock * 0.7 + b.phase) * b.amp * 0.5, sin(clock * 1.1 + b.phase) * b.amp, 0)
	end
	workspace:BulkMoveTo(bobParts, bobCFrames, Enum.BulkMoveMode.FireCFrameChanged)
	for _, f in floaters do
		f.model:PivotTo(f.base * CFrame.new(0, sin(clock * 0.9 + f.phase) * 0.18, 0) * CFrame.Angles(sin(clock * 0.6) * 0.04, sin(clock * 0.25) * 0.5, 0))
	end
	for _, s in silhouettes do
		s.model:PivotTo(s.base * CFrame.new(0, abs(sin(pi * beat * 0.5 + s.phase)) * 0.55, 0))
	end

	-- Lamps.
	for _, f in flickers do
		if clock >= f.nextAt then
			local level
			if f.style == "rare" then
				if f.on then
					f.on = false
					level = 0.25
					f.nextAt = clock + math.random(4, 12) / 100
				else
					f.on = true
					level = 1
					f.nextAt = clock + (math.random() < 0.3 and math.random(8, 20) / 100 or math.random(600, 1600) / 100)
				end
			elseif f.style == "broken" then
				f.on = not f.on
				level = f.on and math.random(40, 100) / 100 or 0.05
				f.nextAt = clock + (f.on and math.random(5, 60) / 100 or math.random(10, 220) / 100)
			else -- tv glow in a window
				level = math.random(35, 100) / 100
				f.nextAt = clock + math.random(8, 45) / 100
			end
			for _, entry in f.lights do
				entry.light.Brightness = entry.brightness * level
			end
			f.part.Color = f.color:Lerp(Color3.fromRGB(30, 26, 22), 1 - level)
		end
	end

	-- Stage: glows brighter when you are ready to show off.
	if stageRing then
		local pulse = 0.5 + 0.5 * sin(clock * (stageActive and 6 or 2))
		stageRing.Color = (stageActive and LOCKED_B or LOCKED_A):Lerp(LOCKED_A, pulse)
		stageRing.Transparency = stageActive and 0 or 0.35
	end
	if stageShaft then
		local base = stageActive and (0.55 + 0.1 * sin(clock * 5)) or 0.86
		stageShaft.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, base), NumberSequenceKeypoint.new(1, 1) })
	end
	if floorGlow then
		local light = floorGlow:FindFirstChildOfClass("PointLight")
		if light then
			light.Color = PALETTE[floor(beat / 4) % #PALETTE + 1]:Lerp(LOCKED_A, locked)
			light.Brightness = 1.3 + kick * 0.9 + flash * 3
		end
	end
	WorldFX.updateMs = (os.clock() - started) * 1000
end

-- Public ------------------------------------------------------------------------------------------
function WorldFX.setStageActive(active: boolean)
	stageActive = active
end

function WorldFX.setTownMode(active: boolean)
	townMode = active
	Crowd.setTownSync(active)
end

function WorldFX.lockedFraction(): number
	return lockedSmooth
end

-- Party-wide reaction to a show-off's big moment.
function WorldFX.burst(strength: number)
	flash = math.max(flash, math.clamp(strength, 0, 1))
	if confettiSource then
		for _, emitter in confettiSource:GetChildren() do
			if emitter:IsA("ParticleEmitter") then
				emitter:Emit(math.floor(20 + strength * 70))
			end
		end
	end
end

function WorldFX.init()
	local world = workspace:WaitForChild("World")
	while not world:GetAttribute("Ready") do
		world:GetAttributeChangedSignal("Ready"):Wait()
	end
	collect()
	buildFireworks()
	RunService.Heartbeat:Connect(update)

	-- Client-side grading: a touch of depth haze so the party glows through the dark.
	local dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "PartyDof"
	dof.FarIntensity = 0.12
	dof.NearIntensity = 0
	dof.FocusDistance = 40
	dof.InFocusRadius = 70
	dof.Parent = Lighting
end

return WorldFX
