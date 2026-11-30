-- Brings the map to life on the client: dance floors, lights, speakers, lasers, balloons,
-- searchlights, flickering lamps, the chevrons that lead to the club, fireworks.
--
-- Everything the server tagged is collected into one effects group per venue (the "Venue"
-- attribute; untagged = the party). Each group shifts from its own colours to "locked in" orange
-- as more of its crowd starts HUSSing. Venues far from the camera update at a fraction of the rate.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Venues = require(ReplicatedStorage.Shared.Venues)
local Crowd = require(script.Parent.Crowd)
local VFX = require(script.Parent.VFX)

local WorldFX = {}

WorldFX.updateMs = 0 -- cost of the last update (dev perf readout)
-- The music's beat and how present it is, per venue (VenueMusic sets these): function(venueId,
-- serverNow) -> beat count or nil; function(venueId) -> 0..1.
WorldFX.beatOf = nil
WorldFX.pulseOf = nil

local PALETTE = {
	Color3.fromRGB(255, 70, 170), Color3.fromRGB(60, 225, 255), Color3.fromRGB(255, 205, 80),
	Color3.fromRGB(150, 100, 255), Color3.fromRGB(255, 130, 40), Color3.fromRGB(150, 255, 110),
}
local LOCKED_A = Color3.fromRGB(255, 140, 40)
local LOCKED_B = Color3.fromRGB(255, 236, 200)
local STAGE_CLOSED = Color3.fromRGB(150, 40, 60)
local RING_FLARE = Color3.fromRGB(255, 244, 214) -- the stage's ring on a landing that shakes it (showLights)
local DARK = Color3.fromRGB(26, 22, 40)
local BLACK = Color3.new(0, 0, 0)
local TILE_DIM = 0.5 -- neon tiles at full value blow out the whole floor
local FAR = 340 -- beyond this a venue's effects run at a quarter of the frame rate

local sin, cos, abs, floor, pi = math.sin, math.cos, math.abs, math.floor, math.pi

local groups = {} -- [venue id] = group
local groupList = {}
-- Not tied to a venue.
local searchlights, bobbers, floaters, silhouettes, flickers = {}, {}, {}, {}, {}
local chasers = {} -- [group name] = { count, items = { { part, index, base } } }
local fireworks = {}
local bobParts, bobCFrames = {}, {}
local lastChaseStep = -1

local function serverNow()
	return workspace:GetServerTimeNow()
end

local function hash(a: number, b: number): number
	local x = sin(a * 127.1 + b * 311.7) * 43758.5453
	return x - floor(x)
end

local function groupOf(instance)
	return groups[instance:GetAttribute("Venue") or "party"]
end

local function collect()
	for _, venue in Venues.list do
		local group = {
			id = venue.id,
			venue = venue,
			bpm = venue.bpm or Crowd.BPM,
			tiles = {}, bulbs = {}, eqBars = {}, cones = {}, discoLights = {}, spots = {}, lenses = {},
			windows = {}, glows = {}, lasers = {}, jets = {}, signs = {},
			lockedSmooth = 0,
			stageActive = false,
			stageClosed = false,
			townMode = false,
			flash = 0, -- 0..1 extra brightness after a show-off
			dim = 0, -- 0..1: the light shaft and the moving lights taken out of the sky (WorldFX.showLights)
			ringFlare = 0, -- 0..1: the stage's ring lit white-hot (WorldFX.showLights)
			lastStep = -1,
			frame = #groupList,
			carriedDt = 0,
		}
		groups[venue.id] = group
		table.insert(groupList, group)
	end

	local function each(tagName: string, add)
		for _, instance in CollectionService:GetTagged(tagName) do
			local group = groupOf(instance)
			if group then
				add(group, instance)
			end
		end
	end

	each("DanceTile", function(group, t)
		table.insert(group.tiles, { part = t, ix = t:GetAttribute("Ix"), iz = t:GetAttribute("Iz") })
	end)
	each("Bulb", function(group, b)
		table.insert(group.bulbs, { part = b, index = b:GetAttribute("Index"), base = b.Color })
	end)
	each("EqBar", function(group, b)
		-- Remember where the bar stands so it can grow upwards whatever way the venue faces.
		table.insert(group.eqBars, { part = b, index = b:GetAttribute("Index"), bottom = b.CFrame * CFrame.new(0, -b.Size.Y / 2, 0), w = b.Size.X, d = b.Size.Z })
	end)
	each("SpeakerCone", function(group, c)
		table.insert(group.cones, { part = c, size = c.Size, phase = c:GetAttribute("Phase") })
	end)
	each("DiscoLight", function(group, d)
		table.insert(group.discoLights, { part = d, index = d:GetAttribute("Index"), light = d:FindFirstChildOfClass("SpotLight") })
	end)
	each("PartySpot", function(group, s)
		table.insert(group.spots, { part = s, index = s:GetAttribute("Index"), origin = s.Position, light = s:FindFirstChildOfClass("SpotLight"), cone = s:FindFirstChild("Cone") })
	end)
	each("PartySpotLens", function(group, l)
		group.lenses[l:GetAttribute("Index")] = l
	end)
	each("WindowGlow", function(group, w)
		table.insert(group.windows, { part = w, index = w:GetAttribute("Index") })
	end)
	each("VenueGlow", function(group, g)
		table.insert(group.glows, { part = g, index = g:GetAttribute("Index") or 0, base = g.Color })
	end)
	each("Laser", function(group, l)
		local frame = group.venue.cframe or CFrame.identity
		table.insert(group.lasers, { part = l, index = l:GetAttribute("Index"), localPosition = frame:PointToObjectSpace(l.Position), ray = l:FindFirstChild("Ray"), base = l:FindFirstChild("Ray") and l.Ray.Color })
	end)
	each("Co2Jet", function(group, j)
		table.insert(group.jets, j:FindFirstChildOfClass("ParticleEmitter"))
	end)
	each("PartySign", function(group, sign)
		local gui = sign:FindFirstChild("Sign")
		local label = gui and gui:FindFirstChild("Label")
		if label then
			table.insert(group.signs, {
				label = label,
				normal = sign:GetAttribute("SignNormal") or "PARTY",
				locked = sign:GetAttribute("SignLocked") or "LOCKED IN",
				color = sign:GetAttribute("SignColor") or label.TextColor3,
			})
		end
	end)
	each("DiscoBall", function(group, ball)
		group.discoBall = ball
	end)
	each("StageRing", function(group, ring)
		group.stageRing = ring
	end)
	each("StageBeam", function(group, beam)
		group.stageBeam = beam
		group.stageShaft = beam:FindFirstChild("Shaft")
	end)
	each("FloorGlow", function(group, glow)
		group.floorGlow = glow:FindFirstChildOfClass("PointLight")
	end)
	each("ConfettiSource", function(group, source)
		group.confettiSource = source
	end)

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
	for _, f in CollectionService:GetTagged("Flicker") do
		local lights = {}
		for _, child in f:GetChildren() do
			if child:IsA("Light") then
				table.insert(lights, { light = child, brightness = child.Brightness })
			end
		end
		table.insert(flickers, { part = f, style = f:GetAttribute("FlickerStyle"), phase = f:GetAttribute("Phase") or 0, lights = lights, color = f.Color, nextAt = 0, on = true })
	end
	for _, c in CollectionService:GetTagged("Chase") do
		local name = c:GetAttribute("Group") or "default"
		local list = chasers[name]
		if not list then
			list = { count = 0, items = {} }
			chasers[name] = list
		end
		local index = c:GetAttribute("Index") or 1
		list.count = math.max(list.count, index)
		table.insert(list.items, { part = c, index = index, base = c.Color })
	end
end

-- Fireworks: over the mansion on a normal night, over whichever venue just locked in.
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
			local celebrating
			for _, group in groupList do
				if group.townMode then
					celebrating = group
				end
			end
			task.wait(celebrating and math.random(4, 12) / 10 or math.random(50, 130) / 10)
			local fw = fireworks[math.random(1, #fireworks)]
			local color = PALETTE[math.random(1, #PALETTE)]
			if celebrating and celebrating.id ~= "party" then
				local focus = celebrating.venue.focus
				fw.part.CFrame = CFrame.new(focus.X + math.random(-90, 90), math.random(105, 160), focus.Z + math.random(-90, 90))
			else
				fw.part.CFrame = CFrame.new(math.random(-150, 150), math.random(95, 150), math.random(-330, -270))
			end
			fw.emitter.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
			fw.emitter:Emit(celebrating and 90 or 55)
			fw.light.Color = color
			fw.light.Brightness = 6
			task.delay(0.35, function()
				fw.light.Brightness = 0
			end)
		end
	end)
end

local function updateTiles(group, step: number, locked: number)
	local venue = group.venue
	local tilesX, tilesZ = venue.tilesX, venue.tilesZ
	local midX, midZ = (tilesX + 1) / 2, (tilesZ + 1) / 2
	local pattern = floor(step / 16) % 4
	local townMode = group.townMode
	for _, t in group.tiles do
		local ix, iz = t.ix, t.iz
		-- Tiles nearest the stage (high iz) convert first as the crowd locks in.
		local order = (tilesZ - iz) / tilesZ + hash(ix, iz) * 0.25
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
				local ring = floor(math.sqrt((ix - midX) ^ 2 + (iz - midZ) ^ 2) + 0.5)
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

-- Things that change on the half-beat.
local function stepGroup(group, step: number, beat: number, locked: number)
	updateTiles(group, step, locked)
	for _, b in group.bulbs do
		local lit = (b.index + step) % 3 ~= 0
		b.part.Color = lit and (locked > 0.9 and LOCKED_A or b.base) or DARK
	end
	for _, w in group.windows do
		local c = PALETTE[(w.index + floor(step / 8)) % #PALETTE + 1]
		w.part.Color = c:Lerp(LOCKED_A, locked * 0.85):Lerp(BLACK, 0.25)
	end
	-- Accent lighting: slow colour drift, a pulse on the beat, orange once the venue locks in.
	local phrase = floor(step / 8)
	local on = step % 2 == 0
	for _, g in group.glows do
		local color = g.base
		if g.index % 3 == phrase % 3 then
			color = PALETTE[(g.index + phrase) % #PALETTE + 1]
		end
		g.part.Color = color:Lerp(LOCKED_A, locked):Lerp(BLACK, on and 0.05 or 0.35)
	end
	for _, sign in group.signs do
		if locked > 0.985 then
			sign.label.Text = sign.locked
			sign.label.TextColor3 = (step % 2 == 0) and LOCKED_A or LOCKED_B
		else
			sign.label.Text = sign.normal
			sign.label.TextColor3 = sign.color
		end
	end
	-- Spotlight colours (and their visible cones) change every other beat.
	for _, spot in group.spots do
		local color = PALETTE[(spot.index + floor(beat / 2)) % #PALETTE + 1]:Lerp(LOCKED_A, locked)
		spot.color = color
		if spot.cone then
			spot.cone.Color = ColorSequence.new(color)
		end
	end
	-- Lasers rest for one phrase in four, and go orange with everything else.
	local lasersOn = (floor(beat / 8) % 4 ~= 3 or locked > 0.5) and group.dim < 0.5
	for _, laser in group.lasers do
		if laser.ray then
			laser.ray.Enabled = lasersOn
			laser.ray.Color = locked > 0.5 and ColorSequence.new(LOCKED_A) or laser.base
		end
	end
end

local function updateGroup(group, dt: number, now: number, clock: number, cameraPosition: Vector3)
	local venue = group.venue
	local far = (cameraPosition - venue.focus).Magnitude > FAR
	group.frame += 1
	group.carriedDt += dt
	local every = (far and 4 or 1) * (Crowd.lite and 2 or 1)
	if group.frame % every ~= 0 then
		return
	end
	dt = group.carriedDt
	group.carriedDt = 0

	-- On the music's beat where it has one (VenueMusic), else the venue's own tempo; through a
	-- breakdown the lights stop pulsing with the kick that has dropped out.
	local beat = WorldFX.beatOf and WorldFX.beatOf(group.id, now) or now * group.bpm / 60
	local beatFrac = beat % 1
	local step = floor(beat * 2)
	local targetLocked = group.townMode and 1 or Crowd.inspiredFraction(group.id)
	group.lockedSmooth += (targetLocked - group.lockedSmooth) * math.min(1, dt * 2.5)
	local locked = group.lockedSmooth
	group.flash = math.max(0, group.flash - dt * 1.4)
	local flash = group.flash
	local kick = math.max(0, 1 - beatFrac * 3.2) * (WorldFX.pulseOf and WorldFX.pulseOf(group.id) or 1)

	if step ~= group.lastStep then
		group.lastStep = step
		stepGroup(group, step, beat, locked)
	end

	-- Stage: glows brighter when you are ready to show off, dull red while it is closed to you.
	local ring = group.stageRing
	if ring then
		if group.stageClosed then
			ring.Color = STAGE_CLOSED
			ring.Transparency = 0.45
		else
			local active = group.stageActive
			local pulse = 0.5 + 0.5 * sin(clock * (active and 6 or 2))
			ring.Color = (active and LOCKED_B or LOCKED_A):Lerp(LOCKED_A, pulse)
			ring.Transparency = active and 0 or 0.35
		end
		if group.ringFlare > 0 then
			ring.Color = ring.Color:Lerp(RING_FLARE, group.ringFlare)
			ring.Transparency *= 1 - group.ringFlare
		end
	end
	if group.stageShaft then
		local base = group.stageClosed and 0.95 or (group.stageActive and (0.55 + 0.1 * sin(clock * 5)) or 0.86)
		if group.dim > 0 then
			base += (1 - base) * group.dim
		end
		if base ~= group.shaftLevel then
			group.shaftLevel = base
			group.stageShaft.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, base), NumberSequenceKeypoint.new(1, 1) })
		end
	end
	if group.floorGlow then
		group.floorGlow.Color = PALETTE[floor(beat / 4) % #PALETTE + 1]:Lerp(LOCKED_A, locked)
		group.floorGlow.Brightness = 1.3 + kick * 0.9 + flash * 3
	end
	if far then
		return -- from across town the rest is too small to see
	end

	-- DJ equaliser and speakers.
	for _, bar in group.eqBars do
		local level = 0.5 + hash(bar.index, floor(beat * 4)) * 2.6 * (0.45 + kick * 0.55)
		bar.part.Size = Vector3.new(bar.w, level, bar.d)
		bar.part.CFrame = bar.bottom * CFrame.new(0, level / 2, 0)
	end
	for _, cone in group.cones do
		local s = 1 + kick * 0.16
		cone.part.Size = Vector3.new(cone.size.X, cone.size.Y * s, cone.size.Z * s)
	end

	-- Disco ball and its lights.
	local discoBall = group.discoBall
	if discoBall then
		local center = discoBall.Position
		discoBall.CFrame = CFrame.new(center) * CFrame.Angles(0, clock * 0.6, 0)
		for _, d in group.discoLights do
			d.part.CFrame = CFrame.new(center) * CFrame.Angles(0, clock * 0.9 + d.index * (pi / 3), 0) * CFrame.Angles(math.rad(-38 - (d.index % 3) * 11), 0, 0)
			if d.light then
				d.light.Brightness = 5 + kick * 4
			end
		end
	end

	-- Spotlights sweep the floor; once the crowd locks in they all snap to the stage.
	local floorCFrame, sweep = venue.floorCFrame, venue.sweep
	local stageFlat = Vector3.new(venue.stage.X, 0, venue.stage.Z)
	for _, spot in group.spots do
		local i = spot.index
		local wander = floorCFrame:PointToWorldSpace(Vector3.new(
			sin(clock * 0.7 + i * 1.3) * sweep.x,
			0,
			sweep.offsetZ + cos(clock * 0.55 + i * 0.9) * sweep.z
		))
		local aim = Vector3.new(wander.X, 0, wander.Z):Lerp(stageFlat, locked * locked)
		local cf = CFrame.lookAt(spot.origin, aim)
		spot.part.CFrame = cf
		local color = spot.color or PALETTE[1]
		if spot.light then
			spot.light.Color = color
			spot.light.Brightness = (5 + kick * 3 + flash * 8) * (1 - group.dim)
		end
		local lens = group.lenses[i]
		if lens then
			lens.CFrame = cf * CFrame.new(0, 0, -1.05)
			lens.Color = color
		end
	end

	-- Lasers fan out over the crowd from the back of the room.
	if #group.lasers > 0 then
		local frame = venue.cframe or CFrame.identity
		local count = #group.lasers
		for _, laser in group.lasers do
			local i = laser.index
			local yaw = (i - (count + 1) / 2) * 0.13 + sin(clock * 0.8 + i * 1.1) * 0.42
			local pitch = -(0.2 + 0.13 * sin(clock * 1.3 + i * 0.7)) - locked * 0.1
			laser.part.CFrame = frame * CFrame.new(laser.localPosition) * CFrame.Angles(0, pi + yaw, 0) * CFrame.Angles(pitch, 0, 0)
		end
	end
end

local liteFrame = 0

local function update(dt: number)
	local started = os.clock()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local now = serverNow()
	local clock = os.clock()
	local cameraPosition = camera.CFrame.Position
	for _, group in groupList do
		updateGroup(group, dt, now, clock, cameraPosition)
	end

	-- The rest is cheap; on a struggling device it still only runs every other frame.
	liteFrame += 1
	if Crowd.lite and liteFrame % 2 == 0 then
		WorldFX.updateMs = (os.clock() - started) * 1000
		return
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
	local partyBeat = now * Crowd.BPM / 60
	for _, s in silhouettes do
		s.model:PivotTo(s.base * CFrame.new(0, abs(sin(pi * partyBeat * 0.5 + s.phase)) * 0.55, 0))
	end

	-- Chasing lights: the chevrons run towards the club, the marquee bulbs alternate.
	local chaseStep = floor(clock * 6)
	if chaseStep ~= lastChaseStep then
		lastChaseStep = chaseStep
		for name, list in chasers do
			if name == "way" then
				local head = chaseStep % (list.count + 3)
				for _, c in list.items do
					local behind = head - c.index
					local level = (behind >= 0 and behind < 3) and (1 - behind * 0.3) or 0
					c.part.Color = c.base:Lerp(Color3.fromRGB(255, 226, 150), level)
				end
			else
				local slow = floor(chaseStep / 2)
				for _, c in list.items do
					c.part.Color = (c.index + slow) % 2 == 0 and c.base or c.base:Lerp(BLACK, 0.72)
				end
			end
		end
	end

	-- Lamps.
	for _, f in flickers do
		if clock >= f.nextAt then
			local level
			local style = f.style
			if style == "rare" then
				if f.on then
					f.on = false
					level = 0.25
					f.nextAt = clock + math.random(4, 12) / 100
				else
					f.on = true
					level = 1
					f.nextAt = clock + (math.random() < 0.3 and math.random(8, 20) / 100 or math.random(600, 1600) / 100)
				end
			elseif style == "broken" then
				f.on = not f.on
				level = f.on and math.random(40, 100) / 100 or 0.05
				f.nextAt = clock + (f.on and math.random(5, 60) / 100 or math.random(10, 220) / 100)
			elseif style == "blink" then -- warning lights: steady on / off
				f.on = (clock + f.phase) % 1.2 < 0.6
				level = f.on and 1 or 0.08
				f.nextAt = clock + 0.1
			elseif style == "fire" then
				level = math.random(62, 100) / 100
				f.nextAt = clock + math.random(5, 12) / 100
			else -- tv glow in a window
				level = math.random(35, 100) / 100
				f.nextAt = clock + math.random(8, 45) / 100
			end
			if level ~= f.level then
				f.level = level
				for _, entry in f.lights do
					entry.light.Brightness = entry.brightness * level
				end
				f.part.Color = f.color:Lerp(Color3.fromRGB(30, 26, 22), 1 - level)
			end
		end
	end
	WorldFX.updateMs = (os.clock() - started) * 1000
end

-- Public ------------------------------------------------------------------------------------------
-- active: you could show off here right now. closed: you are not on this venue's list yet.
function WorldFX.setStage(venueId: string, active: boolean, closed: boolean)
	local group = groups[venueId]
	if group then
		group.stageActive = active
		group.stageClosed = closed
	end
end

function WorldFX.setTownMode(venueId: string, active: boolean)
	local group = groups[venueId]
	if group then
		group.townMode = active
		Crowd.setTownSync(venueId, active)
	end
end

function WorldFX.lockedFraction(venueId: string?): number
	local group = groups[venueId or "party"]
	return group and group.lockedSmooth or 0
end

-- A show-off that leaves the stage (the Meteor Dunk pilot, MeteorFX) clears the sky above it:
-- `dim` 0..1 fades the stage's light shaft and the moving lights' beams (spots, lasers, the club's
-- searchlights) while the performer is up there, and `flare` 0..1 lights the stage's ring white-hot
-- on the landing. Both 0 is the venue as it always is.
function WorldFX.showLights(venueId: string, dim: number, flare: number)
	local group = groups[venueId]
	if not group then
		return
	end
	group.dim = math.clamp(dim, 0, 1)
	group.ringFlare = math.clamp(flare, 0, 1)
	local off = group.dim >= 0.5
	if off ~= (group.beamsOff == true) then
		group.beamsOff = off
		for _, spot in group.spots do
			if spot.cone then
				spot.cone.Enabled = not off
			end
		end
		for _, laser in group.lasers do
			if laser.ray and off then
				laser.ray.Enabled = false -- (they come back on the venue's next step)
			end
		end
		for _, s in searchlights do
			local beam = s.part:FindFirstChild("Beam")
			if beam then
				beam.Enabled = not off
			end
		end
	end
end

-- Venue-wide reaction to a show-off's big moment.
function WorldFX.burst(venueId: string?, strength: number)
	local group = groups[venueId or "party"]
	if not group then
		return
	end
	group.flash = math.max(group.flash, math.clamp(strength, 0, 1))
	if VFX.quiet then
		return -- effects off (the animation lab, a camera-only recording): the lights, no particles
	end
	if group.confettiSource then
		for _, emitter in group.confettiSource:GetChildren() do
			if emitter:IsA("ParticleEmitter") then
				emitter:Emit(math.floor(20 + strength * 70))
			end
		end
	end
	for _, jet in group.jets do
		jet:Emit(math.floor(10 + strength * 16))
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
