-- ASCENSION, "THE MIRROR BALL", move 8 (the Ascension clip, a pilot: Moves.luau), its effects and sound,
-- in the shape of MeteorFX: begin(ctx) as the clip starts, events (handlers by the clip's event names),
-- wave(clip) (the shockwave the crowd reacts to, or nil).
--
-- Everything hangs off the clip's own timeline (assets/blender/animations/ascension.py) and the real
-- ball (which follows his real hands and soles):
--   0-11     THE HUSH     the venue's lights go down (ShowDim, the performer's own client only)
--   13/22/33             a low drum and a ring of dust at each stage of the lift (the ball swells)
--   41       LOCKOUT     the ball becomes the party's mirror ball (the party's own prop's metal,
--                         colour and reflectance, plus facets that glint and turn with it); a shimmer;
--                         a pin spot straight down onto it, the venue's lights out; twelve thin beams
--                         leave it in a fixed lattice that turns with it, each ending in a soft spot
--                         where it meets the venue
--   50-83                a drum roll through the hang and the mount; the ball turns a quarter turn a
--                         second, and rolls under his feet as he runs up it
--   91-101   THE CALL    the beams tilt up with his hands and meet above him
--   102-104  THE JUMP    the beams go out (he keeps his own key light: he is never dark)
--   105-108              a streak on the fall
--   108      THE DROP    every light comes back at once, twice the beams (two lattices turning against
--                         each other), a thin ring of light out through the crowd and a second one 4
--                         frames later, one sub hit and the crowd; the game's impact fires the
--                         confetti cannons and the CO2 jets (ShowOffController, WorldFX.burst)
--   129/147/161          a floor ring and a swell of light on each landing
--   166-178              the beams fold back into the ball one after another; the ball is a basketball
--                         again as it shrinks; one dry slap as it lands in his hand
--
-- Rules: no beam crosses the space between the lens and his body (each client tests its own camera,
-- every frame), none points at the lens, no full-frame flash or wash; Reduce Effects keeps half the
-- beams; DevFlags.ascensionCameraOnly (and VFX.quiet) leave out every picture made here and quiet the
-- shared ones (the sounds stay). Every sound is one the game already has (Audio, SoundBank).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DevFlags = require(ReplicatedStorage.Shared.DevFlags)
local Audio = require(script.Parent.Audio)
local ShowDim = require(script.Parent.ShowDim)
local VFX = require(script.Parent.VFX)

local AscensionFX = {}

local FPS = 30
-- The party's DiscoBall is Metal with a high reflectance; under the pin spot and the bloom that reads as a
-- white disc, so the ball itself is dark and the light is in its glints, its beams and their spots.
local MIRROR = { color = Color3.fromRGB(128, 134, 150), material = Enum.Material.Metal, reflectance = 0.45 }
local GOLD = Color3.fromRGB(255, 236, 190)
local HUES = { GOLD, Color3.fromRGB(255, 120, 220), Color3.fromRGB(110, 230, 255), GOLD, Color3.fromRGB(190, 140, 255), Color3.fromRGB(255, 255, 255) }

-- The clip's frames (ascension.py).
local F = { stage1 = 13, lap = 22, shoulder = 33, lockout = 41, toes = 50, mount = 79, ontop = 84, call = 91,
	jump = 102, stomp = 105, impact = 108, huss1 = 129, huss2 = 147, huss3 = 161, shrink = 166, catch = 178 }

local quieting, quietBefore = 0, false

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function lazy(name: string)
	local module = script.Parent:FindFirstChild(name)
	if not module then
		return nil
	end
	local ok, result = pcall(require, module)
	return ok and result or nil
end

local function skipped(): boolean
	local controller = lazy("ShowOffController")
	local run = controller and controller.run
	return run ~= nil and run.skipped == true
end

local function loud(ctx): number
	return ctx.isLocal and 1 or math.clamp(1 - (ctx.cameraDistance or 0) / 140, 0, 1)
end

local function play(ctx, name: string, volume: number, pitch: number?)
	local level = loud(ctx) * volume
	if level > 0.03 then
		Audio.play(name, { volume = level, pitch = pitch })
	end
end

local function cue(ctx, name: string, volume: number, pitch: number?)
	if Audio.classic then
		return
	end
	local level = loud(ctx) * volume
	if level > 0.03 then
		Audio.cue(name, { volume = level, pitch = pitch })
	end
end

local function dim(show, level: number, seconds: number)
	if show.ctx.isLocal and not skipped() then
		ShowDim.set(show.ctx.venue or "party", level, seconds)
	end
end

-- The ball's turn (degrees about the vertical) and its roll under his feet in the mount.
local function yawOf(f: number): number
	return f < F.lockout and 0 or -3 * (math.min(f, 168) - F.lockout)
end

local function rollOf(f: number): number
	-- he runs up its far side (the crowd's side): its surface goes down under his feet
	return 140 * smooth(73, 84, f)
end

-- The lattice: unit directions in the ball's own frame. Rows of six, each row offset half a step.
local function lattice(rows, offset: number)
	local out = {}
	for r, elevation in rows do
		for i = 0, 5 do
			local azimuth = math.rad(i * 60 + (r - 1) * 30 + offset)
			local e = math.rad(elevation)
			table.insert(out, Vector3.new(math.cos(e) * math.sin(azimuth), math.sin(e), -math.cos(e) * math.cos(azimuth)))
		end
	end
	return out
end

-- Distance between segments p0-p1 and q0-q1.
local function segmentDistance(p0: Vector3, p1: Vector3, q0: Vector3, q1: Vector3): number
	local d1, d2, r = p1 - p0, q1 - q0, p0 - q0
	local a, e, f = d1:Dot(d1), d2:Dot(d2), d2:Dot(r)
	local s, t
	if a < 1e-6 and e < 1e-6 then
		return r.Magnitude
	end
	if a < 1e-6 then
		s, t = 0, math.clamp(f / e, 0, 1)
	else
		local c = d1:Dot(r)
		if e < 1e-6 then
			t, s = 0, math.clamp(-c / a, 0, 1)
		else
			local b = d1:Dot(d2)
			local denom = a * e - b * b
			s = denom ~= 0 and math.clamp((b * f - c * e) / denom, 0, 1) or 0
			t = (b * s + f) / e
			if t < 0 then
				t, s = 0, math.clamp(-c / a, 0, 1)
			elseif t > 1 then
				t, s = 1, math.clamp((b - c) / a, 0, 1)
			end
		end
	end
	return ((p0 + d1 * s) - (q0 + d2 * t)).Magnitude
end

local function part(show, name: string, shape: Enum.PartType?, color: Color3, material: Enum.Material?)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Shape = shape or Enum.PartType.Block
	p.Material = material or Enum.Material.Neon
	p.Color = color
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Parent = show.folder
	return p
end

local function makeBeam(show, color: Color3)
	local a0 = Instance.new("Attachment")
	local a1 = Instance.new("Attachment")
	a0.Parent, a1.Parent = show.anchor, show.anchor
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Segments = 1
	beam.Width0, beam.Width1 = 0.33 * show.s, 0.33 * show.s
	beam.Color = ColorSequence.new(GOLD:Lerp(color, 0.25), color)
	beam.Enabled = false
	beam.Parent = show.anchor
	local spot = part(show, "MirrorSpot", Enum.PartType.Cylinder, color)
	spot.Size = Vector3.new(0.05, 3 * show.s, 3 * show.s)
	spot.Transparency = 1
	return { beam = beam, a0 = a0, a1 = a1, spot = spot, color = color, fade = -1 }
end

local function build(show)
	local ctx = show.ctx
	local s = show.s
	local folder = Instance.new("Folder")
	folder.Name = "AscensionFX"
	folder.Parent = VFX.folder()
	show.folder = folder
	show.anchor = part(show, "MirrorAnchor", nil, Color3.new(), Enum.Material.SmoothPlastic)
	show.anchor.Transparency = 1
	-- The facets that glint and turn with it.
	show.glints = {}
	for row, elevation in { -62, -38, -14, 10, 34, 58 } do
		for i = 0, 7 do
			local azimuth = math.rad(i * 45 + (row % 2) * 22.5)
			local e = math.rad(elevation)
			local dir = Vector3.new(math.cos(e) * math.sin(azimuth), math.sin(e), -math.cos(e) * math.cos(azimuth))
			local tile = part(show, "MirrorFacet", nil, Color3.new(1, 1, 1))
			tile.Transparency = 1
			table.insert(show.glints, { part = tile, dir = dir, phase = row * 1.7 + i })
		end
	end
	-- The tiles' grid: thin dark discs just larger than the ball (as the basketball's seams are made),
	-- four through its poles and three across, turning with it.
	show.grid = {}
	for i = 0, 3 do
		table.insert(show.grid, { part = part(show, "MirrorGrid", Enum.PartType.Cylinder, Color3.fromRGB(40, 42, 52), Enum.Material.SmoothPlastic), turn = CFrame.Angles(0, math.rad(i * 45), 0), lat = nil })
	end
	for _, lat in { -38, 0, 38 } do
		table.insert(show.grid, { part = part(show, "MirrorGrid", Enum.PartType.Cylinder, Color3.fromRGB(40, 42, 52), Enum.Material.SmoothPlastic), turn = CFrame.Angles(0, 0, math.rad(90)), lat = math.rad(lat) })
	end
	for _, g in show.grid do
		g.part.Transparency = 1
	end
	-- Beams: the lattice of twelve, and from the drop the second lattice that turns the other way.
	show.lattices = {
		{ dirs = lattice({ -22, -52 }, 0), sign = 1, beams = {} },
		{ dirs = lattice({ -24, -58 }, 15), sign = -1, beams = {} },
	}
	for index, l in show.lattices do
		for i in l.dirs do
			table.insert(l.beams, makeBeam(show, HUES[(i + index) % #HUES + 1]))
		end
	end
	-- The pin spot: a light straight down onto the ball, and its soft shaft above it.
	show.pin = part(show, "PinSpot", nil, Color3.new(), Enum.Material.SmoothPlastic)
	show.pin.Transparency = 1
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Bottom
	light.Angle = 22
	light.Range = 34 * s
	light.Brightness = 0
	light.Color = Color3.fromRGB(255, 244, 220)
	light.Shadows = false
	light.Parent = show.pin
	show.pinLight = light
	show.shaft = part(show, "PinShaft", Enum.PartType.Cylinder, Color3.fromRGB(255, 244, 220))
	show.shaft.Transparency = 1
	-- His rim light (step places it, above and behind him from the lens).
	show.rim = part(show, "RimLight", nil, Color3.new(), Enum.Material.SmoothPlastic)
	show.rim.Transparency = 1
	local rimLight = Instance.new("PointLight")
	rimLight.Range = 9 * s
	rimLight.Brightness = 0
	rimLight.Color = Color3.fromRGB(255, 240, 220)
	rimLight.Shadows = false
	rimLight.Parent = show.rim
	show.rimLight = rimLight
	-- A light on the ball for the swells on the landings and the drop.
	local glow = Instance.new("PointLight")
	glow.Range = 26 * s
	glow.Brightness = 0
	glow.Color = GOLD
	glow.Shadows = false
	glow.Parent = show.anchor
	show.glow = glow
	-- The streak on the fall.
	local t0, t1 = Instance.new("Attachment"), Instance.new("Attachment")
	t0.Parent, t1.Parent = show.anchor, show.anchor
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = t0, t1
	trail.Lifetime = 0.16
	trail.LightEmission = 1
	trail.FaceCamera = true
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1), GOLD)
	trail.Transparency = NumberSequence.new(0.5, 1)
	trail.Enabled = false
	trail.Parent = show.anchor
	show.trail, show.trail0, show.trail1 = trail, t0, t1
end

-- The ball's own look is kept to give back as it shrinks (the game gives it back at the end anyway).
local function keepLook(show)
	local ball = show.ctx.ball
	show.ballLook = { color = ball.Color, material = ball.Material, reflectance = ball.Reflectance }
	show.seams = {}
	for _, other in ball.Parent:GetChildren() do
		if other:IsA("BasePart") and other.Name == "Seam" and (other.Position - ball.Position).Magnitude < 0.3 then
			table.insert(show.seams, { part = other, transparency = other.Transparency })
		end
	end
end

local function mirrorLook(show, on: boolean)
	if (show.mirror == true) == on then
		return
	end
	show.mirror = on
	local ball = show.ctx.ball
	if on then
		ball.Color, ball.Material, ball.Reflectance = MIRROR.color, MIRROR.material, MIRROR.reflectance
	else
		ball.Color, ball.Material, ball.Reflectance = show.ballLook.color, show.ballLook.material, show.ballLook.reflectance
	end
	for _, seam in show.seams do
		seam.part.Transparency = on and 1 or seam.transparency
	end
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

-- How strongly the beams shine on frame f (0 = off), how many lattices, and their lift (0..1: up with
-- his hands).
local function beamState(f: number)
	if f < F.lockout then
		return 0, 1, 0
	end
	local on = smooth(F.lockout, F.lockout + 3, f)
	if f >= F.jump and f < F.impact then
		on = 0 -- the blackout
	end
	local lift = f < F.jump and smooth(F.call, F.call + 10, f) or 0
	return on, (f >= F.impact and f < F.impact + 6) and 2 or 1, lift -- twenty-four only for the drop itself
end

-- How much the room is dimmed for this client (ShowDim: its exposure goes down by boost()): 0 with the
-- lights up, 1 at full dark. While it is dark the beams, their spots and the glints are overbright, so
-- they, not the venue, light the room; with the lights up they are as they were.
local function dark(boost: number): number
	return math.clamp((boost - 1) / 2, 0, 1)
end

local function setFade(b, fade: number, boost: number)
	fade = math.floor(fade * 20 + 0.5) / 20
	local d = math.floor(dark(boost) * 10 + 0.5) / 10
	if b.fade == fade and b.dark == d then
		return
	end
	b.fade, b.dark = fade, d
	local clear = 0.2 * d -- less see-through in the dark
	b.beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.62 - clear + (0.38 + clear) * fade), NumberSequenceKeypoint.new(0.8, 0.8 - clear + (0.2 + clear) * fade),
		NumberSequenceKeypoint.new(1, 0.92 - clear * 0.5 + (0.08 + clear * 0.5) * fade),
	})
	b.beam.Brightness = 1 + (boost - 1) * 0.9
	local c = b.color
	local k = 1 + (boost - 1) * 0.8
	b.spot.Color = Color3.new(c.R * k, c.G * k, c.B * k)
end

local function stepBeams(show, f: number, centre: Vector3, radius: number, frame: CFrame)
	local on, lattices, lift = beamState(f)
	local boost = ShowDim.boost()
	local camera = workspace.CurrentCamera
	local lens = camera and camera.CFrame.Position or centre
	local body = show.torso and show.torso.Parent and show.torso.Position or centre
	local keep = VFX.reduceEffects and 2 or 1
	local s = show.s
	rayParams.FilterDescendantsInstances = { show.folder, show.ctx.character, show.ctx.ball }
	for li, l in show.lattices do
		local turn = frame * CFrame.Angles(0, math.rad(yawOf(f) * (l.sign - 1)), 0) -- the second lattice turns the other way
		for i, b in l.beams do
			local visible = on > 0 and li <= lattices and i % keep == 0
			-- the fold: beam i goes back into the ball at its own moment
			local out = 1
			if f >= F.shrink then
				local at = F.shrink + (F.catch - 3 - F.shrink) * (i - 1) / #l.beams
				out = 1 - smooth(at, at + 3, f)
			end
			local dir
			if visible and out > 0.02 then
				local d = turn:VectorToWorldSpace(l.dirs[i])
				if lift > 0 then
					-- the call: every beam rises toward straight up with his hands, about the world's up
					local flat = Vector3.new(d.X, 0, d.Z)
					local across = flat.Magnitude > 1e-3 and flat.Unit or Vector3.xAxis
					local e = math.asin(math.clamp(d.Y, -1, 1))
					local e2 = e + (math.rad(84) - e) * lift
					d = across * math.cos(e2) + Vector3.yAxis * math.sin(e2)
				end
				dir = d
			end
			local shown = false
			if dir then
				local from = centre + dir * radius
				local hit = workspace:Raycast(from, dir * 160 * s, rayParams)
				local to = from + ((hit and hit.Position or (from + dir * 160 * s)) - from) * out
				-- not toward the lens, and never across the space between the lens and his body
				local toLens = lens - from
				local bad = toLens.Magnitude > 0.1 and dir:Dot(toLens.Unit) > 0.2
				if not bad then
					bad = segmentDistance(from, to, lens, body) < 1.6 * s
				end
				if not bad then
					shown = true
					b.a0.WorldPosition, b.a1.WorldPosition = from, to
					b.beam.Enabled = true
					setFade(b, 1 - on, boost)
					if hit and out >= 1 then
						b.spot.CFrame = CFrame.lookAt(hit.Position + hit.Normal * 0.06, hit.Position + hit.Normal * 2) * CFrame.Angles(0, math.rad(90), 0)
						b.spot.Transparency = 0.5 - 0.2 * dark(boost) + (0.5 + 0.2 * dark(boost)) * (1 - on)
					else
						b.spot.Transparency = 1
					end
				end
			end
			if not shown then
				b.beam.Enabled = false
				b.spot.Transparency = 1
			end
		end
	end
end

local function step(show)
	local ctx = show.ctx
	local u = ctx.progress()
	local ball = ctx.ball
	if not u or not ball or not ball.Parent then
		return false
	end
	local f = u * show.clip.duration * FPS
	local centre = ball.Position
	local radius = ball.Size.X / 2
	local s = show.s
	-- the ball's own frame: its roll under his feet in the mount, and its turn
	local rollAxis = ctx.origin:VectorToWorldSpace(Vector3.new(-1, 0, 0)) -- his right while he faces the back
	local frame = CFrame.new(centre) * CFrame.fromAxisAngle(rollAxis, math.rad(rollOf(f))) * CFrame.Angles(0, math.rad(yawOf(f)), 0)
	if show.anchor then
		show.anchor.CFrame = CFrame.new(centre)
	end

	if show.visual and not show.trailOff then
		-- the ball's own trail would draw its path through the beams: off for this move (CharacterFX
		-- turns it on as the move starts, after begin, and gives it back when the move ends)
		show.trailOff = true
		local trail = ball:FindFirstChildOfClass("Trail")
		if trail then
			trail.Enabled = false
		end
	end
	local mirror = show.visual and f >= F.lockout - 1 and f < F.shrink + 2
	mirrorLook(show, mirror)
	if show.visual then
		local boost = ShowDim.boost()
		-- facets
		local camera = workspace.CurrentCamera
		local lens = camera and camera.CFrame.Position or centre
		for _, g in show.glints do
			if mirror then
				local n = frame:VectorToWorldSpace(g.dir)
				local spot = centre + n * (radius * 1.002)
				g.part.Size = Vector3.new(radius * 0.17, radius * 0.17, 0.04 * s)
				g.part.CFrame = CFrame.lookAt(spot, spot + n)
				-- a facet glints when it throws the light from above, or a coloured one from the room, into
				-- the lens: as the ball turns the glints travel across it
				local toLens = lens - spot
				local l = toLens.Magnitude > 0 and toLens.Unit or n
				local fromAbove = Vector3.new(0, -1, 0)
				local r = fromAbove - n * (2 * fromAbove:Dot(n))
				local fromRoom = CFrame.Angles(0, f * 0.05, 0):VectorToWorldSpace(Vector3.new(0.6, -0.3, 0.74).Unit)
				local r2 = fromRoom - n * (2 * fromRoom:Dot(n))
				local glint = math.max(math.clamp((r:Dot(l) - 0.80) / 0.12, 0, 1), math.clamp((r2:Dot(l) - 0.86) / 0.1, 0, 1) * 0.8)
				glint *= 0.75 + 0.25 * math.sin(f * 1.3 + g.phase)
				g.part.Transparency = 1 - glint
				local gk = 1 + (boost - 1) * 0.8
				g.part.Color = Color3.new(gk, gk, gk)
			else
				g.part.Transparency = 1
			end
		end
		-- the grid of tiles
		for _, g in show.grid do
			if mirror then
				if g.lat then
					local y = radius * math.sin(g.lat)
					local d = 2 * radius * math.cos(g.lat) * 1.012
					g.part.Size = Vector3.new(0.05 * s, d, d)
					g.part.CFrame = frame * CFrame.new(0, y, 0) * g.turn
				else
					g.part.Size = Vector3.new(0.05 * s, radius * 2.024, radius * 2.024)
					g.part.CFrame = frame * g.turn
				end
				g.part.Transparency = 0.15
			else
				g.part.Transparency = 1
			end
		end
		-- the pin spot and its shaft: from the lockout until he climbs onto it
		local pin = smooth(F.lockout - 1, F.lockout + 2, f) - smooth(78, 82, f)
		show.pin.CFrame = CFrame.new(centre + Vector3.new(0, radius + 12 * s, 0))
		show.pinLight.Brightness = 2.2 * pin * boost
		local shaftLength = 40 * s
		show.shaft.Size = Vector3.new(shaftLength, radius * 1.5, radius * 1.5)
		show.shaft.CFrame = CFrame.new(centre + Vector3.new(0, radius + shaftLength / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
		show.shaft.Transparency = 1 - 0.1 * pin
		-- the streak on the fall
		if f >= F.stomp - 0.5 and f < F.impact then
			show.trail0.WorldPosition = centre + Vector3.new(radius * 0.8, 0, 0)
			show.trail1.WorldPosition = centre - Vector3.new(radius * 0.8, 0, 0)
			show.trail.Enabled = true
		else
			show.trail.Enabled = false
		end
		-- the swell on the drop and each landing
		local swell = 0
		for _, at in { F.impact, F.huss1, F.huss2, F.huss3 } do
			local k = f - at
			if k >= 0 and k < 16 then
				swell = math.max(swell, (k < 4 and k / 4 or math.exp(-(k - 4) / 4)) * (at == F.impact and 1.4 or 0.8))
			end
		end
		show.glow.Brightness = 2.5 * swell * boost
		-- his own rim light from the lockout to the drop (the blackout included): above and behind him
		-- from the lens, so he is never dark whatever the venue does
		local rim = smooth(F.lockout, F.lockout + 4, f) * (1 - smooth(F.impact, F.impact + 3, f))
		local torso = show.torso
		if torso and torso.Parent then
			local camera2 = workspace.CurrentCamera
			local away = camera2 and (torso.Position - camera2.CFrame.Position) * Vector3.new(1, 0, 1) or Vector3.zero
			away = away.Magnitude > 0.1 and away.Unit or Vector3.zero
			show.rim.CFrame = CFrame.new(torso.Position + away * 2.5 * s + Vector3.new(0, 3 * s, 0))
		end
		show.rimLight.Brightness = 1.6 * rim * boost
		stepBeams(show, f, centre, radius, frame)
	end
	-- the venue's own lights (the performer's client only)
	if not show.dimmed and f >= 1 then
		show.dimmed = true
		dim(show, 0.55, 0.35)
	end
	if not show.dark and f >= F.lockout then
		show.dark = true
		dim(show, 1, 0.3)
	end
	return true
end

local function finish(show)
	if show.finished then
		return
	end
	show.finished = true
	RunService:UnbindFromRenderStep(show.bind)
	if show.mirror then
		mirrorLook(show, false)
	end
	if show.folder then
		show.folder:Destroy()
	end
	if show.ctx.isLocal then
		ShowDim.release(0.3)
	end
	if show.quieted then
		quieting -= 1
		if quieting == 0 then
			VFX.quiet = quietBefore
		end
	end
end

local count = 0

function AscensionFX.begin(ctx)
	local clip = ctx.clip
	if not clip or not ctx.ball or not ctx.ball.Parent then
		return
	end
	local show = { ctx = ctx, clip = clip, s = ctx.reach or 1 }
	ctx.ascension = show
	if DevFlags.ascensionCameraOnly then
		-- Camera only: every effect in the game is off for the move (VFX.quiet: the shared impact, the
		-- crowd's confetti, the CO2 jets, the ball's trail), as MeteorFX does it. Sound stays.
		if quieting == 0 then
			quietBefore = VFX.quiet
		end
		quieting += 1
		show.quieted = true
		VFX.quiet = true
	end
	show.visual = not (DevFlags.ascensionCameraOnly or VFX.quiet)
	show.torso = ctx.character and ctx.character:FindFirstChild("UpperTorso")
	keepLook(show)
	if show.visual then
		build(show)
	end
	count += 1
	show.bind = "AscensionFX" .. count
	-- After CharacterFX has placed the ball for the frame (RenderStep, Character + 1).
	RunService:BindToRenderStep(show.bind, Enum.RenderPriority.Character.Value + 4, function()
		if show.finished then
			return
		end
		local ok, alive = pcall(step, show)
		if not ok then
			warn("[AscensionFX] " .. tostring(alive))
			finish(show)
		elseif not alive then
			finish(show)
		end
	end)
end

-- The clip's events (CharacterFX calls them on its timeline) ----------------------------------------
local function shown(ctx)
	local show = ctx.ascension
	return show and show.visual and not show.finished and show or nil
end

local function dust(ctx, scale: number)
	local show = shown(ctx)
	local ball = ctx.ball
	if not show or not ball or not ball.Parent then
		return
	end
	local spot = Vector3.new(ball.Position.X, ctx.ground.Y + 0.25, ball.Position.Z)
	local s = show.s
	VFX.ring(spot, Color3.fromRGB(225, 220, 210), ball.Size.X * 0.8, ball.Size.X * 0.8 + 6 * s * scale, 0.45, 0.15)
	VFX.burst(spot, "smoke", Color3.fromRGB(205, 200, 195), VFX.count(math.floor(8 * scale)), { speed = 9 * s, spread = 88, size = 1.2 * s, grow = 2, lifetime = 0.5, alpha = 0.6, accel = Vector3.new(0, 1, 0) })
end

local function landing(ctx, radius: number, pitch: number)
	local show = shown(ctx)
	local ball = ctx.ball
	if ball and ball.Parent then
		ctx.bounce(Vector3.new(ball.Position.X, ctx.ground.Y, ball.Position.Z))
	end
	play(ctx, "punch", 0.45, pitch)
	if show and ball and ball.Parent then
		local spot = Vector3.new(ball.Position.X, ctx.ground.Y + 0.3, ball.Position.Z)
		VFX.ring(spot, GOLD, ball.Size.X, radius * 2 * show.s, 0.55, 0.15)
	end
end

AscensionFX.events = {
	takeoff = function(ctx)
		cue(ctx, "notice", 0.5)
	end,
	stage1 = function(ctx)
		cue(ctx, "kick", 0.9, 0.55)
		play(ctx, "punch", 0.35, 0.6)
		dust(ctx, 1)
	end,
	lap = function(ctx)
		cue(ctx, "kick", 0.9, 0.6)
		dust(ctx, 0.7)
	end,
	shoulder = function(ctx)
		cue(ctx, "kick", 1, 0.5)
		cue(ctx, "stomp", 0.6, 0.8)
		dust(ctx, 0.6)
	end,
	lockout = function(ctx)
		play(ctx, "shimmer", 0.8, 0.9)
		play(ctx, "chime", 0.35, 0.8)
	end,
	toes = function(ctx)
		cue(ctx, "drumRoll", 0.9)
		play(ctx, "rise", 0.5, 0.45)
	end,
	mount = function(ctx)
		cue(ctx, "drumRoll", 0.8, 1.06)
	end,
	call = function(ctx)
		play(ctx, "rise", 0.55, 0.6)
	end,
	jump = function(ctx)
		-- the blackout: silence (the drum roll has run out), one breath of air
		cue(ctx, "whoosh", 0.35, 0.7)
	end,
	stomp = function(ctx)
		cue(ctx, "whoosh", 0.7, 0.6)
	end,
	impact = function(ctx)
		play(ctx, "sub", 1)
		cue(ctx, "erupt", 0.8)
		local show = ctx.ascension
		if show and ctx.isLocal then
			ShowDim.release(0.05) -- every light comes back at once
		end
		show = shown(ctx)
		local ball = ctx.ball
		if show and ball and ball.Parent then
			local spot = Vector3.new(ball.Position.X, ctx.ground.Y + 0.3, ball.Position.Z)
			local s = show.s
			VFX.ring(spot, GOLD, ball.Size.X, 140 * s, 1.1, 0.18)
			task.delay(4 / FPS * ((ctx.duration or show.clip.duration) / show.clip.duration), VFX.ring, spot, Color3.new(1, 1, 1), ball.Size.X, 110 * s, 1.1, 0.12)
			VFX.burst(spot, "smoke", Color3.fromRGB(215, 210, 205), VFX.count(16), { speed = 16 * s, spread = 88, size = 2 * s, grow = 2.4, lifetime = 0.8, alpha = 0.55, accel = Vector3.new(0, 1, 0) })
			if ctx.isLocal then
				VFX.shake(0.5, 0.4)
			end
		end
	end,
	huss1 = function(ctx)
		landing(ctx, 25, 0.8)
	end,
	huss2 = function(ctx)
		landing(ctx, 20, 0.9)
	end,
	huss3 = function(ctx)
		landing(ctx, 15, 1)
	end,
	shrink = function(ctx)
		cue(ctx, "powerDown", 0.3, 1.4)
	end,
	catch = function(ctx)
		-- one dry slap as it lands in his hand
		ctx.slap()
		cue(ctx, "ball", 0.9, 1.15)
	end,
}

-- The crowd's wave from where the ball hits the stage at THE DROP (under him, on the mark), in the
-- move's own space, as Moves.crowdScript reads it.
function AscensionFX.wave(_clip)
	return { right = 0, back = 0, speed = 40 }
end

return AscensionFX
