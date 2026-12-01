-- ASCENSION "GLORY", move 8 (the AscensionGlory clip, a pilot: Moves.luau), its effects and sound, in
-- the shape of MeteorFX: begin(ctx) as the clip starts, events (handlers by the clip's event names),
-- wave(clip) (the ring the crowd reacts to). The brief: review/showoff-advanced/production/BRIEF_GLORY.md.
--
-- Everything hangs off the clip's own event frames (read when the move begins; EVENT_FRAMES are the
-- fallbacks) and the real ball (its place and size every frame, as CharacterFX draws it):
--   0-44     THE STONE LIFT   the built lift's sounds and dust
--   gold     the ball turns luminous gold from his palms upward in four frames, its seams fine bright
--            lines; the venue sinks a little (ShowDim 0.25, the performer only); the chord's root
--   shiver   the ball shivers
--   unfurl   the WINGS (GloryWings) grow from its two sides and unfurl to `spread` (the third); a few
--            feathers shake loose
--   beat1    the first downstroke; `beat2` the second; a soft breath of air on each; a thin shaft of
--            light comes down onto the ball
--   letgo    the shaft widens into the column, behind both the disc and him for each client's lens;
--            gold motes rise and feathers hang in it (the fifth)
--   glory    the disc stands above his head (the clip's), the wings from its sides; thin gold rays of
--            uneven length open behind it; near silence; the octave
--   take     the rays fade; the wings half fold up and back into the V of the dive (`dive`)
--   brake    they open flat and beat down once, hard, onto
--   impact   the stage: a ring of gold light out along the floor through the crowd, feathers blast
--            outward and up, the column flares once and goes; the venue's lights are back
--   huss1-3  a downstroke four frames before each beat, a gold pulse and a shed of feathers; on huss3
--            the wings flex with him
--   fold     the wings fold in reverse order and go in a last puff of feathers; the gold drains back
--   catch    the slap; one last feather comes down past him
--
-- Rules: nothing of ours between the lens and his body (wings, feathers and motes are hidden where
-- they cross it or come close to the lens, for the client drawing them; the column, its feathers and
-- the rays stand behind whichever of the disc and him is farther from that lens); the wings' span is
-- limited by the venue round them (they fade if there is no room); no full-frame flash, wash or fog;
-- Reduce Effects keeps the wings and the shapes, fewer loose feathers, thinner rays; DevFlags.ascensionCameraOnly (and VFX.quiet) leave out every picture
-- made here; every sound is one the game already has (Audio, SoundBank). Every look value is in TUNE
-- (live: require(GloryFX).TUNE.x = y).

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DevFlags = require(ReplicatedStorage.Shared.DevFlags)
local Audio = require(script.Parent.Audio)
local GloryWings = require(script.Parent.GloryWings)
local ShowDim = require(script.Parent.ShowDim)
local VFX = require(script.Parent.VFX)

local GloryFX = {}

local TUNE = {
	-- the ball
	gold = Color3.fromRGB(200, 146, 48), -- a shaded metal body with a real highlight, not a flat neon disc
	goldMaterial = Enum.Material.SmoothPlastic, -- (Metal and Foil render as a flat disc under the venue's lights)
	goldReflectance = 0,
	glint = 0.25, -- the highlight on the disc (transparency), up and to the left for the lens
	shade = Color3.fromRGB(96, 58, 12), -- the shadowed side of the disc (painted: a soft band inside it)
	shadeLight = Color3.fromRGB(200, 146, 48),
	shadeAlpha = 0.45, -- its transparency at the darkest
	seam = Color3.fromRGB(240, 196, 110), -- fine bright lines (Neon; a pale one reads as a white band at low quality)
	ballLight = 1.4, -- its own warm light (x ShowDim.boost()); kept low so the wings never blow out
	ballLightRange = 4, -- x ball diameter
	ballGlow = 0.82, -- the soft glow AROUND the disc, drawn behind it (transparency at its heart)
	ballGlowSize = 2.3, -- x ball diameter
	floodFrames = 4,
	shiver = 0.05, -- x diameter
	-- the wings
	wingRest = 0.08, -- the stroke between beats (just above level: the winged sun)
	hangTilt = -0.45, -- the surface toward the floor while he hangs under them (beat1 .. rise)
	beatAmp = 1,
	brakeAmp = 1.25,
	hussAmp = 0.8,
	hussLead = 4, -- frames: the stroke on a HUSS beat starts this much before it
	diveSweep = 1,
	diveStroke = 0.35,
	faceLens = 1, -- how far the wings turn to face this client's lens (0: the crowd's way)
	faceSmooth = 0.25, -- seconds
	venueScale = { party = 1, overtime = 1 },
	-- the room: the wings' span is limited by what is round the ball (strings of bulbs, the gate's sign,
	-- walls, CO2 jets), eased; they grow to the full span as the ball rises clear
	roomMargin = 0.75, -- studs x scale kept clear
	spanMin = 0.3,
	turnWanted = 0.9, -- below this span the wings' axis turns instead (smallest of TUNE.turns that reaches it)
	turns = { 10, -10, 20, -20, 30, -30, 45, -45 },
	turnFrames = 8,
	glideMost = -34, -- degrees: the steepest glide (tips down) the wings take to pass under something
	edgeRise = 10, -- degrees the leading edge rises from the root to the wrist
	spanGrow = 8, -- frames to grow to a larger span
	spanShrink = 2.5, -- frames to shrink to a smaller one
	hideRadius = 0.55, -- studs x scale round the line from the lens to his head and chest
	nearLens = 2.2, -- studs x scale: feathers this close to the lens are not drawn
	-- the second pair, of light
	lightPair = false, -- the optional second pair of pure light: off (it read as two cheap yellow cones)
	lightBack = 0.35, -- x diameter behind the first
	-- the column
	shaftWidth = 0.7, -- x ball diameter, the thin shaft onto the ball
	columnWidth = 4.6, -- studs x scale, the column round them both
	columnHeight = 70, -- studs x scale above the stage
	columnBack = 1.2, -- studs x scale behind the disc for the lens
	columnColor = Color3.fromRGB(255, 226, 160),
	columnAlpha = 0.3, -- (with its soft texture most of the band is clear: this is its heart) -- the transparency of each of its three nested bands at full
	poolAlpha = 0.72,
	poolLight = 2.2,
	motes = 34, -- a second
	rimLight = 0.9,
	-- the rays of the glory
	rays = 30,
	rayLength = { 2.0, 6.5 }, -- x ball radius, uneven
	rayWidth = 0.32, -- studs x scale at the root
	rayColor = Color3.fromRGB(255, 214, 120),
	rayAlpha = 0.08,
	-- feathers
	featherMax = 40,
	featherSize = Vector3.new(0.5, 0.16, 0.03), -- studs x scale
	featherFall = 1.6, -- studs a second x scale
	featherLife = 3.2,
	-- the landing
	ringReach = 140, -- studs x scale
	waveSpeed = 40,
	tint = 0.07, -- the warm tint while it lasts (at most 8%)
	tintColor = Color3.fromRGB(255, 196, 120),
	dim = 0.25,
	-- the heavenly light from above: it floods the stage and the nearest crowd with gold as he rises
	heaven = 2.5, -- its brightness at the glory (x ShowDim.boost())
	heavenHeight = 34, -- studs x scale above the stage
	heavenAngle = 62,
	heavenRange = 70,
	heavenColor = Color3.fromRGB(255, 206, 120),
	pulse = 6, -- the landing's gold pulse over the whole party
	pulseRange = 120,
}
GloryFX.TUNE = TUNE

-- What the clip's events are when a clip lacks one (BRIEF_GLORY.md's contract, 30 a second).
local EVENT_FRAMES = { takeoff = 12, stage1 = 13, lap = 22, shoulder = 33, lockout = 41, gold = 41, shiver = 45, unfurl = 47,
	spread = 55, beat1 = 56, toes = 60, beat2 = 72, letgo = 76, rise = 88, glory = 96, take = 104, dive = 110, brake = 122,
	impact = 127, huss1 = 138, huss2 = 150, huss3 = 162, fold = 166, catch = 178 }

local quieting, quietBefore = 0, false
local count = 0
local kp = NumberSequenceKeypoint.new

local function smooth(a: number, b: number, x: number): number
	if b <= a then
		return x >= b and 1 or 0
	end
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

local function part(show, name: string, shape: Enum.PartType?, color: Color3, material: Enum.Material?): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Shape = shape or Enum.PartType.Block
	p.Material = material or Enum.Material.Neon
	p.Color = color
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Transparency = 1
	p.Parent = show.folder
	return p
end

local function beam(show, holder: Instance, color: Color3): (Beam, Attachment, Attachment)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = holder, holder
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.FaceCamera = true
	b.LightEmission = 1
	b.LightInfluence = 0
	b.Segments = 1
	b.Color = ColorSequence.new(color)
	b.Enabled = false
	b.Parent = holder
	return b, a0, a1
end

-- Distance from point c to the segment a-b, and where along it (0..1).
local function toSegment(c: Vector3, a: Vector3, b: Vector3): (number, number)
	local d = b - a
	local len2 = d:Dot(d)
	if len2 < 1e-6 then
		return (c - a).Magnitude, 0
	end
	local k = math.clamp((c - a):Dot(d) / len2, 0, 1)
	return ((a + d * k) - c).Magnitude, k
end

-- Points of his body the lens must see (head, chest).
-- His parts the lens must see past (the upper arms and the hands too: he hangs by them).
local BODY_PARTS = { "Head", "UpperTorso", "LowerTorso", "RightUpperArm", "LeftUpperArm", "RightHand", "LeftHand" }

local function bodyPoints(show): { Vector3 }
	local out = {}
	for _, name in BODY_PARTS do
		local p = show.body[name]
		if p and p.Parent then
			table.insert(out, p.Position)
		end
	end
	return out
end

local function inFront(show, position: Vector3, lens: Vector3, points): boolean
	local r = TUNE.hideRadius * show.s
	for _, target in points do
		local d, k = toSegment(position, lens, target)
		if k < 0.97 and d < r then
			return true
		end
	end
	return false
end

-- The ball's look ---------------------------------------------------------------------------------------
-- The show that holds each ball's gold (a second GLORY on the same ball takes the first's saved look,
-- not the gold it is still wearing).
local active = {}

local function keepLook(show)
	local ball = show.ctx.ball
	local before = active[ball]
	if before and not before.finished and before.ballLook then
		show.ballLook, show.seams, show.extras = before.ballLook, before.seams, before.extras
	else
		show.ballLook = { color = ball.Color, material = ball.Material, reflectance = ball.Reflectance }
		show.seams = {}
		show.extras = {}
		for _, other in ball:GetChildren() do
			if other:IsA("BasePart") and other.Name == "Seam" then
				table.insert(show.seams, { part = other, color = other.Color, material = other.Material, transparency = other.Transparency })
			elseif other:IsA("ParticleEmitter") or other:IsA("Light") then
				-- the player's own ball look (its particles, its light) would show through the gold
				table.insert(show.extras, { item = other, enabled = other.Enabled })
			end
		end
	end
	active[ball] = show
end

-- k: 0 his own ball .. 1 gold
local function goldLook(show, k: number)
	k = math.floor(k * 20 + 0.5) / 20
	if show.goldK == k and k <= 0 then
		return
	end
	show.goldK = k
	local ball = show.ctx.ball
	local look = show.ballLook
	for _, extra in show.extras do
		if extra.item.Parent then
			extra.item.Enabled = k <= 0.5 and extra.enabled
		end
	end
	if k <= 0 then
		ball.Color, ball.Material, ball.Reflectance = look.color, look.material, look.reflectance
		for _, seam in show.seams do
			seam.part.Color, seam.part.Material, seam.part.Transparency = seam.color, seam.material, seam.transparency
		end
		return
	end
	ball.Color = look.color:Lerp(TUNE.gold, k)
	ball.Material = k > 0.5 and TUNE.goldMaterial or look.material
	ball.Reflectance = k > 0.5 and TUNE.goldReflectance or look.reflectance
	for _, seam in show.seams do
		seam.part.Color = seam.color:Lerp(TUNE.seam, k)
		seam.part.Material = k > 0.5 and Enum.Material.Neon or seam.material
		seam.part.Transparency = seam.transparency
	end
end

-- Feathers --------------------------------------------------------------------------------------------
local function feather(show, position: Vector3, velocity: Vector3, life: number?)
	if not show.visual or #show.feathers >= TUNE.featherMax then
		return
	end
	local s = show.s
	local p = part(show, "GloryFeather", nil, Color3.fromRGB(252, 246, 232):Lerp(Color3.fromRGB(246, 196, 104), math.random() * 0.7),
		Enum.Material.SmoothPlastic)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	local k = 0.7 + 0.6 * math.random()
	p.Size = TUNE.featherSize * s * k
	table.insert(show.feathers, { part = p, pos = position, vel = velocity, born = show.t, life = life or TUNE.featherLife * (0.8 + 0.4 * math.random()),
		phase = math.random() * math.pi * 2, rate = 2.2 + math.random() * 1.4, spin = math.random() * math.pi * 2 })
end

local function shed(show, n: number, speed: number?)
	if not show.wings then
		return
	end
	n = VFX.count(n)
	for _, at in show.wings:tips(n) do
		local out = (at - show.ballPos) * Vector3.new(1, 0.3, 1)
		out = out.Magnitude > 0.01 and out.Unit or Vector3.zero
		feather(show, at, out * (speed or 2) * show.s + Vector3.new(0, 0.5, 0) * show.s)
	end
end

local function stepFeathers(show, dt: number, lens: Vector3, points)
	local s = show.s
	local keep = {}
	local parts, cframes = {}, {}
	for _, fe in show.feathers do
		local age = show.t - fe.born
		if age > fe.life or not fe.part.Parent then
			fe.part:Destroy()
		else
			-- drag toward a slow fall, rocking from side to side
			local fall = Vector3.new(0, -TUNE.featherFall * s, 0)
			fe.vel = fe.vel + (fall - fe.vel) * math.min(1, dt * 1.8)
			local sway = math.sin(age * fe.rate + fe.phase)
			local side = Vector3.new(math.cos(fe.spin), 0, math.sin(fe.spin))
			fe.pos = fe.pos + (fe.vel + side * sway * 1.2 * s) * dt
			if fe.pos.Y < show.floorY + 0.05 then
				fe.pos = Vector3.new(fe.pos.X, show.floorY + 0.05, fe.pos.Z)
				fe.vel = Vector3.zero
			end
			local cf = CFrame.new(fe.pos) * CFrame.Angles(0, fe.spin + age * 0.6, 0) * CFrame.Angles(sway * 0.6, 0, sway * 0.35)
			table.insert(parts, fe.part)
			table.insert(cframes, cf)
			local fade = math.clamp((fe.life - age) / 0.6, 0, 1)
			local hidden = inFront(show, fe.pos, lens, points)
			fe.part.Transparency = hidden and 1 or (1 - fade)
			table.insert(keep, fe)
		end
	end
	show.feathers = keep
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Build -----------------------------------------------------------------------------------------------
local function build(show)
	local s = show.s
	local folder = Instance.new("Folder")
	folder.Name = "GloryFX"
	folder.Parent = VFX.folder()
	show.folder = folder
	show.feathers = {}
	show.wings = GloryWings.new({ parent = folder })
	if TUNE.lightPair and not VFX.reduceEffects then
		show.lightWings = GloryWings.new({ parent = folder, light = true })
	end
	-- the ball's light and its soft glow behind the disc
	show.anchor = part(show, "GloryAnchor", nil, Color3.new(), Enum.Material.SmoothPlastic)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 214, 140)
	light.Brightness = 0
	light.Shadows = false
	light.Parent = show.anchor
	show.ballLight = light
	local glowAt = Instance.new("Attachment")
	glowAt.Parent = show.anchor
	local glow = Instance.new("ParticleEmitter")
	glow.Texture = VFX.TEXTURES.smoke
	glow.LightEmission = 1
	glow.LightInfluence = 0
	glow.Rate = 0
	glow.LockedToPart = true
	glow.Speed = NumberRange.new(0)
	glow.Lifetime = NumberRange.new(0.5, 0.7)
	glow.Transparency = NumberSequence.new({ kp(0, 1), kp(0.3, TUNE.ballGlow), kp(1, 1) })
	glow.Color = ColorSequence.new(Color3.fromRGB(255, 222, 150))
	glow.ZOffset = -2
	glow.Parent = glowAt
	show.glow = glow
	-- the flood: a bright latitude that runs up the ball
	show.flood = part(show, "GloryFlood", Enum.PartType.Cylinder, Color3.fromRGB(255, 240, 200))
	-- the gold disc's shading, its highlight and its seams (the ball's own seams do not grow with it)
	local function blob(name: string, color: Color3, material: Enum.Material): BasePart
		local b = part(show, name, nil, color, material)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = b
		return b
	end
	show.glint = blob("GloryGlint", Color3.fromRGB(255, 240, 200), Enum.Material.Neon)
	show.shade = blob("GloryShade", TUNE.shade, Enum.Material.SmoothPlastic) -- (off: two spheres cut a sawtooth edge)
	-- the disc's painted turn from light to shadow: one soft camera-facing band inside the disc (a soft
	-- round texture stretched over it), clear on the lit side, dark gold on the other. At the lowest
	-- graphics quality the engine shades the ball not at all; at high quality it sits lightly on top.
	do
		local b, a0, a1 = beam(show, show.anchor, TUNE.shade)
		b.Texture = VFX.TEXTURES.smoke
		b.TextureMode = Enum.TextureMode.Stretch
		b.TextureLength = 1
		b.LightEmission = 0
		b.LightInfluence = 0
		b.Segments = 1
		b.Color = ColorSequence.new(TUNE.shadeLight, TUNE.shade)
		b.Transparency = NumberSequence.new({ kp(0, 1), kp(0.45, 1 - (1 - TUNE.shadeAlpha) * 0.35), kp(1, TUNE.shadeAlpha) })
		show.shadeBeam, show.shadeA0, show.shadeA1 = b, a0, a1
	end
	show.goldSeams = {}
	for i = 1, 2 do
		show.goldSeams[i] = part(show, "GlorySeam", Enum.PartType.Cylinder, TUNE.seam)
	end
	-- the column: three nested camera-facing bands behind him, the pool at its foot, the motes
	show.column = {}
	for i = 1, 2 do
		local b, a0, a1 = beam(show, show.anchor, TUNE.columnColor)
		b.Segments = 2
		-- soft edges: one soft blob stretched over the whole band
		b.Texture = VFX.TEXTURES.smoke
		b.TextureMode = Enum.TextureMode.Stretch
		b.TextureLength = 1
		table.insert(show.column, { beam = b, a0 = a0, a1 = a1, k = ({ 1.3, 0.6 })[i] })
	end
	show.pool = part(show, "GloryPool", Enum.PartType.Cylinder, TUNE.columnColor)
	local poolLight = Instance.new("SpotLight")
	poolLight.Face = Enum.NormalId.Bottom
	poolLight.Angle = 85
	poolLight.Brightness = 0
	poolLight.Color = TUNE.columnColor
	poolLight.Shadows = false
	show.poolHolder = part(show, "GloryPoolLight", nil, Color3.new(), Enum.Material.SmoothPlastic)
	poolLight.Parent = show.poolHolder
	show.poolLight = poolLight
	show.moteBox = part(show, "GloryMotes", nil, Color3.new(), Enum.Material.SmoothPlastic)
	local motes = Instance.new("ParticleEmitter")
	motes.Texture = VFX.TEXTURES.spark
	motes.LightEmission = 1
	motes.LightInfluence = 0
	motes.Brightness = 5
	motes.Rate = 0
	motes.Speed = NumberRange.new(2 * s, 4 * s)
	motes.EmissionDirection = Enum.NormalId.Top
	motes.SpreadAngle = Vector2.new(6, 6)
	motes.Acceleration = Vector3.new(0, 0.6 * s, 0)
	motes.Lifetime = NumberRange.new(2.2, 3.4)
	motes.Size = NumberSequence.new({ kp(0, 0), kp(0.15, 0.22 * s), kp(1, 0.12 * s) })
	motes.Transparency = NumberSequence.new({ kp(0, 1), kp(0.2, 0.1), kp(1, 1) })
	motes.Color = ColorSequence.new(Color3.fromRGB(255, 236, 180), Color3.fromRGB(255, 196, 90))
	motes.ZOffset = -2.5 * s -- drawn behind him (never over his body)
	motes.Parent = show.moteBox
	show.motes = motes
	-- the heavenly light from above, and the landing's pulse
	show.heavenHolder = part(show, "GloryHeaven", nil, Color3.new(), Enum.Material.SmoothPlastic)
	local heaven = Instance.new("SpotLight")
	heaven.Face = Enum.NormalId.Front
	heaven.Angle = TUNE.heavenAngle
	heaven.Brightness = 0
	heaven.Color = TUNE.heavenColor
	heaven.Shadows = false
	heaven.Parent = show.heavenHolder
	show.heaven = heaven
	local pulseLight = Instance.new("PointLight")
	pulseLight.Brightness = 0
	pulseLight.Color = TUNE.heavenColor
	pulseLight.Shadows = false
	pulseLight.Parent = show.poolHolder -- low, on the floor: it lights the stage and the crowd, not the wings above
	show.pulseLight = pulseLight
	-- his rim light
	show.rim = part(show, "GloryRim", nil, Color3.new(), Enum.Material.SmoothPlastic)
	local rim = Instance.new("PointLight")
	rim.Range = 6 * s
	rim.Brightness = 0
	rim.Color = Color3.fromRGB(255, 226, 170)
	rim.Shadows = false
	rim.Parent = show.rim
	show.rimLight = rim
	-- the rays of the glory
	show.rays = {}
	local n = VFX.reduceEffects and math.floor(TUNE.rays / 2) or TUNE.rays
	local rng = Random.new(8)
	for i = 1, n do
		local b, a0, a1 = beam(show, show.anchor, TUNE.rayColor)
		local angle = (i - 0.5) / n * math.pi * 2 + rng:NextNumber(-0.12, 0.12)
		table.insert(show.rays, { beam = b, a0 = a0, a1 = a1, angle = angle, length = rng:NextNumber(TUNE.rayLength[1], TUNE.rayLength[2]),
			phase = rng:NextNumber(0, math.pi * 2), width = rng:NextNumber(0.6, 1.2) })
	end
end

-- The wings' driving values on frame f ------------------------------------------------------------------
local function wingPose(show, f: number)
	local at = show.at
	local T = TUNE
	local starts = {
		{ at = at.beat1, amp = T.beatAmp },
		{ at = at.beat2, amp = T.beatAmp },
		{ at = at.brake, amp = T.brakeAmp },
		{ at = at.huss1 - T.hussLead, amp = T.hussAmp },
		{ at = at.huss2 - T.hussLead, amp = T.hussAmp },
	}
	local st = GloryWings.strokes(f, starts, T.wingRest)
	local pose = { stroke = st.stroke, wrist = st.wrist, part = st.part, fan = 1 }
	-- the folded wings come out of the ball's flanks on the shiver (a ruffle of coverts), then unfurl
	pose.size = (0.8 + 0.2 * smooth(at.shiver, at.unfurl + 2, f)) * smooth(at.shiver - 1, at.shiver + 1, f) * (1 - smooth(at.fold + 5, at.fold + 9, f))
	pose.ruffle = smooth(at.shiver - 1, at.shiver + 1, f) * (1 - smooth(at.unfurl, at.unfurl + 4, f))
	-- the slow swell of a held spread: the glory
	pose.breathe = smooth(at.glory - 2, at.glory + 2, f) * (1 - smooth(at.take - 2, at.take, f))
	pose.open = smooth(at.unfurl, at.spread, f) * (1 - smooth(at.fold, at.fold + 6, f))
	-- under them while he hangs: their faces turned a little to the floor
	pose.tilt = T.hangTilt * smooth(at.beat1 - 6, at.beat1, f) * (1 - smooth(at.letgo, at.rise, f))
	-- the V of the dive: half folded, up and back
	local v = smooth(at.take, at.dive + 2, f) * (1 - smooth(at.brake - 3, at.brake, f))
	pose.sweep = T.diveSweep * v
	if v > 0 then
		pose.stroke = pose.stroke + (T.diveStroke - pose.stroke) * v * (f < at.brake - 3 and 1 or 0.5)
		pose.wrist = math.max(pose.wrist, 0.3 * v)
		pose.fan = 1 - 0.35 * v
	end
	-- the flex on the third beat, held into the fold
	local flex = smooth(at.huss3 - 4, at.huss3, f) * (1 - smooth(at.fold + 1, at.fold + 4, f))
	pose.flex = flex
	if flex > 0 then
		pose.stroke = pose.stroke * (1 - flex)
	end
	return pose
end

-- The room ------------------------------------------------------------------------------------------
-- What the wings could touch round the stage: at the party its strings of bulbs (wires and bulbs) and the
-- gate; at OVERTIME its walls, columns, CO2 jets, the truss and its spots, the ceiling and the oculus. Each part is kept as points along its longest
-- side, a stud or less apart, with the radius of its other two.
local ROOM = {
	party = { "Wire", "Bulb", "Gate", "Sign" },
	overtime = { "Wall", "Column", "Co2", "Led", "Truss", "Oculus", "Ceiling", "Spot", "HouseRule", "Emblem", "Lintel", "Cornice" },
}

local roomCache = {}

local function collectRoom(venue: string, centre: Vector3): { any }
	local out = {}
	local world = workspace:FindFirstChild("World")
	local root = world and world:FindFirstChild(venue == "overtime" and "Overtime" or "Party")
	if not root then
		return out
	end
	local names = ROOM[venue]
	local reach = 100
	for _, item in root:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 0.95 then
			local wanted = false
			for _, name in names do
				if string.find(item.Name, name, 1, true) then
					wanted = true
					break
				end
			end
			local cf, size = item.CFrame, item.Size
			if wanted and (Vector3.new(cf.Position.X - centre.X, 0, cf.Position.Z - centre.Z)).Magnitude - size.Magnitude / 2 < reach then
				-- over its two longest sides (a grid; a line for a wire), with the radius of the third
				local axes = { { cf.RightVector, size.X }, { cf.UpVector, size.Y }, { cf.LookVector, size.Z } }
				table.sort(axes, function(x, y)
					return x[2] > y[2]
				end)
				local r = axes[3][2] / 2
				local spacing = math.max(0.75, math.sqrt(axes[1][2] * axes[2][2] / 400))
				local n1 = math.max(1, math.ceil(axes[1][2] / spacing))
				local n2 = axes[2][2] > 1.5 * spacing and math.ceil(axes[2][2] / spacing) or 0
				for i = 0, n1 do
					for j = 0, n2 do
						local v = axes[1][1] * (axes[1][2] * (i / n1 - 0.5))
						if n2 > 0 then
							v += axes[2][1] * (axes[2][2] * (j / n2 - 0.5))
						end
						table.insert(out, { name = item.Name, p = cf.Position + v, r = n2 > 0 and math.max(r, spacing * 0.5) or math.max(r, axes[2][2] / 2) })
					end
				end
			end
		end
	end
	return out
end

-- The venue's points (cached per venue: they do not move), kept only near the move's ball path.
local function gatherRoom(show)
	local ctx = show.ctx
	local venue = ctx.venue == "overtime" and "overtime" or "party"
	local all = roomCache[venue]
	if not all then
		all = collectRoom(venue, ctx.ground)
		roomCache[venue] = all
	end
	local path = {}
	local clip = show.clip
	local track = clip.ball
	if track and track.pos then
		local flatOrigin = ctx.origin
		for i = 1, clip.frames, 4 do
			local q = track.pos[i]
			local flat = flatOrigin:VectorToWorldSpace(Vector3.new(q.X * show.s, 0, q.Z * show.s))
			table.insert(path, Vector3.new(flatOrigin.Position.X + flat.X, ctx.ground.Y + q.Y * show.s, flatOrigin.Position.Z + flat.Z))
		end
	end
	local near = (GloryWings.TUNE.reach * 1.5 * 3.2 + 4) * show.s -- the full half-span at the largest ball, and some
	show.room = {}
	for _, o in all do
		local keep = #path == 0
		for _, p in path do
			if (o.p - p).Magnitude < near + o.r then
				keep = true
				break
			end
		end
		if keep then
			table.insert(show.room, o)
		end
	end
end

-- The share of the full span the room allows this frame: the wings' ENVELOPE (GloryWings: envelope,
-- the union of every pose the right wing has taken this move, in the ball's frame at full span, so it
-- does not pump with the strokes) against the room's points with a margin. For each point the largest
-- scale about the wing's root at which the point is still outside the scaled envelope on some axis;
-- the least over the points. It may be below spanMin (or 0): the wings then fade (step).
local function roomFor(show, base: CFrame, D: number): (number, number, number)
	local T = TUNE
	local env = show.wings and show.wings.envelope
	if not env or not show.room then
		return 1, math.huge, -math.huge
	end
	local root = env.root
	local margin = T.roomMargin * show.s
	local reach = math.max(env.xmax, -env.ymin, env.ymax, math.abs(env.zmin), env.zmax) + 2 * margin
	local c = base.Position
	-- the points near the wings, in the ball's frame
	local near = {}
	for _, o in show.room do
		local d = o.p - c
		if d:Dot(d) < (reach + o.r) ^ 2 then
			table.insert(near, { q = base:PointToObjectSpace(o.p), m = margin + o.r, name = o.name })
		end
	end
	-- a great bird in a low room beats shallower, and glides under what it cannot clear: for each thing
	-- over the wings' footprint the steepest the leading edge may rise from the root and still pass
	-- under it (degrees; negative: a glide with the tips down); the least over them caps the stroke.
	-- The highest thing below caps the downstroke.
	local edge = 0.14 * D -- the leading edge's thickness over its line
	local theta = 90
	local roomBottom = env.ymin
	local passable = {}
	for i, n in near do
		local q, m = n.q, n.m
		local qx = math.abs(q.X)
		if qx > root.X + 0.2 * D and qx < env.xmax + m and q.Z > env.zmin - m and q.Z < env.zmax + m then
			local need = math.deg(math.atan2(q.Y - m - edge - root.Y, qx - root.X))
			if need >= T.glideMost then
				theta = math.min(theta, need)
				passable[i] = true
			elseif q.Y < root.Y then
				roomBottom = math.max(roomBottom, q.Y + m)
			end
		end
	end
	roomBottom = math.min(roomBottom, root.Y - 1.1 * D)
	-- then the span, with what the glide passes under left out and the bottom held to its cap
	local ymin, ymax = math.max(env.ymin, roomBottom), env.ymax
	local allowed = 1
	show.limit = nil
	for i, n in near do
		if passable[i] then
			continue
		end
		local q, m = n.q, n.m
		local k = 0 -- the largest scale at which the point is outside
		local function side(v: number, lo: number, hi: number, r0: number)
			if hi > r0 + 1e-3 then
				k = math.max(k, (v - m - r0) / (hi - r0))
			end
			if lo < r0 - 1e-3 then
				k = math.max(k, (r0 - v - m) / (r0 - lo))
			end
		end
		side(math.abs(q.X), env.xmin, env.xmax, root.X)
		side(q.Y, ymin, ymax, root.Y)
		side(q.Z, env.zmin, env.zmax, root.Z)
		if k < allowed then
			allowed = k
			show.limit = n.name
		end
	end
	-- the leading edge's steepest rise (degrees) and the room's floor as a height over the root
	return math.clamp(allowed, 0, 1), theta, roomBottom - root.Y
end

-- Light, column, rays ---------------------------------------------------------------------------------
local function stepLight(show, f: number, lens: Vector3)
	local at = show.at
	local s = show.s
	local ball = show.ctx.ball
	local centre, D = show.ballPos, ball.Size.X
	local boost = ShowDim.boost()
	local torso = show.body.UpperTorso
	local him = torso and torso.Parent and torso.Position or centre
	local away = (him - lens) * Vector3.new(1, 0, 1)
	away = away.Magnitude > 0.05 and away.Unit or Vector3.new(0, 0, 1)
	-- the ball's light and glow
	local gold = smooth(at.gold, at.gold + TUNE.floodFrames, f) * (1 - smooth(at.fold, at.fold + 6, f))
	show.ballLight.Range = TUNE.ballLightRange * D
	show.ballLight.Brightness = TUNE.ballLight * gold * boost
	show.glow.Size = NumberSequence.new(TUNE.ballGlowSize * D)
	show.glow.ZOffset = -(D * 0.5 + 0.6 * s) -- behind the disc, never over it
	show.glow.Rate = gold > 0.3 and 4 or 0
	-- the heavenly light: from the shaft, full by the glory, through the descent; the landing's pulse
	local heaven = smooth(at.beat1, at.glory, f) * (1 - smooth(at.impact, at.impact + 3, f))
	local pulse = f >= at.impact and math.exp(-(f - at.impact) / 7) or 0
	show.heavenHolder.CFrame = CFrame.lookAt(Vector3.new(him.X, show.floorY + TUNE.heavenHeight * s, him.Z), Vector3.new(him.X, show.floorY, him.Z))
	show.heaven.Range = TUNE.heavenRange * s
	show.heaven.Brightness = (TUNE.heaven * heaven * (show.visual and 1 or 0)) * boost
	show.pulseLight.Range = TUNE.pulseRange * s
	show.pulseLight.Brightness = TUNE.pulse * pulse * (show.visual and 1 or 0) * boost
	-- the flood
	local fk = (f - at.gold) / TUNE.floodFrames
	if fk >= 0 and fk <= 1 then
		local r = D / 2
		local y = -r + 2 * r * fk
		local d = 2 * math.sqrt(math.max(0, r * r - y * y)) * 1.03 + 0.02
		show.flood.Size = Vector3.new(0.08 * s, d, d)
		show.flood.CFrame = CFrame.new(centre + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90))
		show.flood.Transparency = 0.35
	else
		show.flood.Transparency = 1
	end
	-- the shaft (beat1 .. letgo: thin, onto the ball from above) widening to the column round them both
	local shaft = smooth(at.beat1, at.beat1 + 6, f)
	local column = smooth(at.letgo, at.rise, f)
	local flare = f >= at.impact and math.exp(-(f - at.impact) / 3) or 0
	local out = 1 - smooth(at.impact + 2, at.huss1, f)
	local on = shaft * out
	local width = (TUNE.shaftWidth * D) + (TUNE.columnWidth * s - TUNE.shaftWidth * D) * column
	width *= 1 + 0.5 * flare
	local foot = show.floorY + (centre.Y + D * 0.5 - show.floorY) * (1 - column)
	local top = show.floorY + TUNE.columnHeight * s
	-- the column stands behind BOTH the disc and him for this client's lens (for the cinematic lens the
	-- disc is behind him; for the crowd he is behind the disc)
	local extra = math.max(0, (him - centre):Dot(away))
	local axis = Vector3.new(centre.X, 0, centre.Z) + away * (extra + D / 2 + TUNE.columnBack * s) * column
	if not show.visual or on <= 0.01 then
		for _, c in show.column do
			c.beam.Enabled = false
		end
		show.pool.Transparency = 1
		show.poolLight.Brightness = 0
		show.motes.Rate = 0
	else
		for _, c in show.column do
			c.a0.WorldPosition = Vector3.new(axis.X, foot, axis.Z)
			c.a1.WorldPosition = Vector3.new(axis.X, top, axis.Z)
			c.beam.Width0, c.beam.Width1 = width * c.k, width * c.k * 1.25
			local a = 1 - (1 - TUNE.columnAlpha) * on * (1 + flare)
			c.beam.Transparency = NumberSequence.new({ kp(0, math.min(1, a + 0.05)), kp(0.12, a), kp(0.7, a + (1 - a) * 0.4), kp(1, 1) })
			c.beam.Brightness = 1 + (boost - 1) * 0.8
			c.beam.Enabled = true
		end
		local pool = column * out
		show.pool.Size = Vector3.new(0.05 * s, width * 1.3, width * 1.3)
		show.pool.CFrame = CFrame.new(Vector3.new(him.X, show.floorY + 0.06, him.Z)) * CFrame.Angles(0, 0, math.rad(90))
		show.pool.Transparency = 1 - (1 - TUNE.poolAlpha) * pool * (1 + flare)
		show.poolHolder.CFrame = CFrame.new(Vector3.new(him.X, show.floorY + 1.6 * s, him.Z)) -- low: it lights the floor, not the ball or the wings
		show.poolLight.Range = 6 * s
		show.poolLight.Brightness = TUNE.poolLight * pool * (1 + 2 * flare) * boost
		show.moteBox.Size = Vector3.new(width * 0.8, 0.2, width * 0.8)
		show.moteBox.CFrame = CFrame.new(Vector3.new(axis.X, foot + 0.3, axis.Z))
		show.motes.Rate = TUNE.motes * column * out * VFX.density()
	end
	-- his rim light, above and behind him from the lens
	local rimOn = smooth(at.gold, at.gold + 4, f) * (1 - smooth(at.impact, at.impact + 4, f))
	show.rim.CFrame = CFrame.new(him + away * 1.6 * s - Vector3.new(0, 0.5 * s, 0)) -- behind his back, below the ball
	show.rimLight.Brightness = TUNE.rimLight * rimOn * boost
	-- the rays: from behind the disc, in the plane facing this lens
	local rays = smooth(at.glory, at.glory + 4, f) * (1 - smooth(at.take, at.take + 6, f))
	local toLens = lens - centre
	local look = toLens.Magnitude > 0.05 and toLens.Unit or Vector3.new(0, 0, 1)
	local frame = CFrame.lookAt(centre, centre + look)
	local r = D / 2
	local thin = VFX.reduceEffects and 0.6 or 1
	for _, ray in show.rays do
		if not show.visual or rays <= 0.01 then
			ray.beam.Enabled = false
		else
			local shimmer = 0.82 + 0.18 * math.sin(show.t * 1.1 + ray.phase)
			local dir = frame:VectorToWorldSpace(Vector3.new(math.cos(ray.angle), math.sin(ray.angle), 0))
			-- behind the disc and behind him, whichever is farther from this lens
			local back = -look * (r * 0.6 + math.max(0, (him - centre):Dot(-look)) + 0.4 * s)
			ray.a0.WorldPosition = centre + back + dir * r * 0.75
			ray.a1.WorldPosition = centre + back + dir * r * (0.75 + ray.length * rays * shimmer)
			ray.beam.Width0 = TUNE.rayWidth * s * ray.width * thin
			ray.beam.Width1 = 0.02 * s
			local a = 1 - (1 - TUNE.rayAlpha) * rays
			ray.beam.Transparency = NumberSequence.new({ kp(0, a), kp(0.6, a + (1 - a) * 0.5), kp(1, 1) })
			ray.beam.Brightness = (2.2 + 0.8 * shimmer) * (1 + (boost - 1) * 0.8)
			ray.beam.Enabled = true
		end
	end
end

-- Every frame -----------------------------------------------------------------------------------------
local function step(show, dt: number)
	local ctx = show.ctx
	local u = ctx.progress()
	local ball = ctx.ball
	if not u or not ball or not ball.Parent then
		return false
	end
	local f = u * show.clip.duration * show.fps
	show.f = f
	show.t = u * show.clip.duration
	local at = show.at
	local humanoid = ctx.character and ctx.character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health <= 0 then
		return false
	end
	-- the shiver (after CharacterFX has placed the ball this frame)
	if show.visual and f >= at.shiver and f < at.shiver + 2.5 then
		local j = TUNE.shiver * ball.Size.X
		ball.CFrame = ball.CFrame + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * j
	end
	show.ballPos = ball.Position
	local camera = workspace.CurrentCamera
	local lens = camera and camera.CFrame.Position or show.ballPos + Vector3.new(0, 0, 20)
	if show.visual then
		local trail = ball:FindFirstChildOfClass("Trail")
		if trail and trail.Enabled and f >= at.gold - 1 then
			trail.Enabled = false
		end
		local goldK = smooth(at.gold, at.gold + TUNE.floodFrames, f) * (1 - smooth(at.fold, at.fold + 6, f))
		goldLook(show, goldK)
		do
			-- the disc's highlight (toward this lens, up and to the left), its shadowed side, its seams
			local c, r = show.ballPos, ball.Size.X / 2
			local face = CFrame.lookAt(c, lens)
			local on = goldK > 0.5
			local dir = face:VectorToWorldSpace(Vector3.new(-0.35, 0.45, -0.82).Unit)
			show.glint.Size = Vector3.new(r * 0.5, r * 0.32, r * 0.08)
			show.glint.CFrame = CFrame.lookAt(c + dir * r, c + dir * r * 2) * CFrame.Angles(0, 0, math.rad(35))
			show.glint.Transparency = on and TUNE.glint or 1
			show.shade.Size = Vector3.one * r * 2.02
			show.shade.CFrame = CFrame.new(c + face:VectorToWorldSpace(Vector3.new(0.12, -0.16, 0.06)) * r)
			show.shade.Transparency = 1
			local front = c + (lens - c).Unit * (r * 1.02)
			local across = face:VectorToWorldSpace(Vector3.new(0.55, -0.7, 0).Unit)
			show.shadeA0.WorldPosition = front - across * r * 0.95
			show.shadeA1.WorldPosition = front + across * r * 0.95
			show.shadeBeam.Width0, show.shadeBeam.Width1 = r * 1.9, r * 1.9
			show.shadeBeam.Enabled = on
			local turn = ball.CFrame - ball.Position
			for i, seam in show.goldSeams do
				seam.Size = Vector3.new(0.03 * r + 0.02, r * 2.015, r * 2.015)
				seam.CFrame = CFrame.new(c) * turn * (i == 1 and CFrame.Angles(0, math.rad(90), 0) or CFrame.Angles(0, 0, math.rad(90)))
				seam.Transparency = on and 0 or 1
			end
		end
		show.anchor.CFrame = CFrame.new(show.ballPos)
		local points = bodyPoints(show)
		-- the wings' frame: on the ball, facing the crowd's way turned toward this lens
		local front = show.front
		local toLens = (lens - show.ballPos) * Vector3.new(1, 0, 1)
		if toLens.Magnitude > 0.1 then
			local want = front:Lerp(toLens.Unit, TUNE.faceLens)
			want = want.Magnitude > 0.01 and want.Unit or front
			local k = math.min(1, dt / TUNE.faceSmooth)
			show.facing = show.facing and (show.facing:Lerp(want, k)) or want
			if show.facing.Magnitude > 0.01 then
				show.facing = show.facing.Unit
			end
		end
		local facing = show.facing or front
		local base = CFrame.lookAt(show.ballPos, show.ballPos + facing)
		local D = ball.Size.X * (TUNE.venueScale[ctx.venue or "party"] or 1)
		local pose = wingPose(show, f)
		-- when the room limits the span sideways, TURN the wings' axis a little (the smallest turn that
		-- gives them their span back) rather than shorten them; eased over TUNE.turnFrames
		local want, top, bottom = roomFor(show, base, D)
		local turnTo = 0
		if want < TUNE.turnWanted then
			local best, bestWant = 0, want
			for _, a in TUNE.turns do
				local w = roomFor(show, base * CFrame.Angles(0, math.rad(a), 0), D)
				if w >= TUNE.turnWanted then
					best, bestWant = a, w
					break
				elseif w > bestWant + 0.05 then
					best, bestWant = a, w
				end
			end
			turnTo = best
		end
		local stepTurn = math.max(math.abs(turnTo - (show.turn or 0)) * math.min(1, dt * show.fps / TUNE.turnFrames), 0)
		show.turn = (show.turn or 0) + math.sign(turnTo - (show.turn or 0)) * stepTurn
		if math.abs(show.turn) > 0.01 then
			base = base * CFrame.Angles(0, math.rad(show.turn), 0)
			want, top, bottom = roomFor(show, base, D)
		end
		-- the stroke capped to the room's height: how far the tips may rise (and fall) at full reach
		local W = GloryWings.TUNE
		local env = show.wings.envelope
		local R = env and (env.xmax - env.root.X) or W.reach * D
		local function strokeFor(height: number, perStroke: number): number
			local sine = math.clamp(height / math.max(R, 0.1), -1, 1)
			return (math.deg(math.asin(sine)) - W.shoulderSpread) / perStroke
		end
		-- the leading edge rises a little from the root to the wrist: allow for it
		local rise = math.min(90, top) - W.shoulderSpread - TUNE.edgeRise
		local capUp = top >= 90 and 1 or (rise >= 0 and rise / W.strokeUp or rise / W.strokeDown)
		local capDown = bottom > -math.huge and strokeFor(bottom + 1.05 * D, W.strokeDown) or -1
		local k = math.min(1, dt * show.fps / 4)
		show.capUp = (show.capUp or capUp) + (capUp - (show.capUp or capUp)) * (capUp < (show.capUp or capUp) and 1 or k)
		show.capDown = (show.capDown or capDown) + (capDown - (show.capDown or capDown)) * (capDown > (show.capDown or capDown) and 1 or k)
		local up, down = math.clamp(show.capUp, -1, 1), math.clamp(show.capDown, -1, 0.6)
		if up < 0.25 then
			-- the glide: tips down below the cap, the stroke riding shallowly on top of it
			pose.stroke = math.min(up, up - 0.25 + pose.stroke * 0.25)
		elseif pose.stroke > 0 then
			pose.stroke = pose.stroke * math.clamp(up, 0, 1)
		end
		if pose.stroke < 0 and down > -1 then
			pose.stroke = math.max(pose.stroke, down)
		end
		if want < 0.15 then
			want = 0 -- no room even for a folded wing: they fade instead of passing through
		end
		local frames = dt * show.fps
		local span = show.span or want
		if want > span then
			span = math.min(want, span + frames / TUNE.spanGrow)
		else
			span = math.max(want, span - frames / TUNE.spanShrink)
		end
		show.span = span
		pose.span = math.max(span, 0.15)
		pose.alpha = smooth(0, 0.15, span)
		if f >= at.spread and f < at.fold then
			local v = math.floor(span * 100 + 0.5) / 100
			if v < (show.spans.least or 1) then
				show.spans.least = v
				show.spans.leastAt = string.format("f%d:%s", math.floor(f), tostring(show.limit))
			end
			if math.abs(show.turn or 0) > (show.spans.turnMax or 0) then
				show.spans.turnMax = math.floor(math.abs(show.turn) + 0.5)
			end
			if up < (show.spans.capLeast or 1) then
				show.spans.capLeast = math.floor(up * 100 + 0.5) / 100
			end
		end
		for _, name in { "spread", "glory", "impact", "huss1", "huss2", "huss3" } do
			if not show.spans[name] and f >= at[name] then
				show.spans[name] = math.floor(span * 100 + 0.5) / 100
			end
		end
		show.wings:occlude(lens, points, TUNE.hideRadius * show.s, TUNE.nearLens * show.s)
		show.wings:step(show.t, pose, base, D)
		if show.lightWings then
			local lp = smooth(at.rise, at.glory, f)
			local fade = 1 - smooth(at.glory + 2, at.take + 2, f)
			show.lightWings:occlude(lens, points, TUNE.hideRadius * show.s, TUNE.nearLens * show.s)
			show.lightWings:step(show.t, { open = lp, size = lp > 0 and 1 or 0, alpha = smooth(at.rise, at.rise + 4, f) * fade, stroke = 0.18, fan = 1, span = span, breathe = 1 },
				base * CFrame.new(0, 0, TUNE.lightBack * D), D)
		end
		stepLight(show, f, lens)
		stepFeathers(show, dt, lens, points)
		-- feathers hang and drift in the column behind him from the letting go to the taking
		if f >= at.letgo and f < at.take and show.t - (show.columnFeather or 0) > 0.22 / VFX.density() then
			show.columnFeather = show.t
			local away = (show.ballPos - lens) * Vector3.new(1, 0, 1)
			away = away.Magnitude > 0.05 and away.Unit or Vector3.zero
			local side = Vector3.yAxis:Cross(away)
			local s = show.s
			local torso = show.body.UpperTorso
			local extra = torso and torso.Parent and math.max(0, (torso.Position - show.ballPos):Dot(away)) or 0
			local at2 = show.ballPos + away * (extra + ball.Size.X * 0.6 + 1.2 * s) + side * (math.random() - 0.5) * 6 * s
				+ Vector3.new(0, (math.random() - 0.3) * 7 * s, 0)
			feather(show, at2, Vector3.new(0, 0.4 * s, 0), 3.4)
		end
		-- the last feather comes down past him
		if not show.lastFeather and f >= at.catch - 4 then
			show.lastFeather = true
			local head = show.body.Head
			if head and head.Parent then
				local side = camera and camera.CFrame.RightVector or Vector3.xAxis
				feather(show, head.Position + Vector3.new(0, 4 * show.s, 0) + side * 0.9 * show.s, Vector3.zero, 2.6)
			end
		end
	end
	-- the venue sinks a little from the gold, and its lights are back on the landing (the performer only)
	if not show.dimmed and f >= at.gold then
		show.dimmed = true
		if ctx.isLocal and not skipped() then
			ShowDim.set(ctx.venue or "party", TUNE.dim, 0.3)
			if show.visual then
				VFX.grade(0, 0.04, 0.01, 0.4, Color3.new(1, 1, 1):Lerp(TUNE.tintColor, TUNE.tint))
				show.graded = true
			end
		end
	end
	if not show.released and f >= at.impact then
		show.released = true
		if ctx.isLocal then
			ShowDim.release(0.1)
		end
	end
	if show.graded and not show.ungraded and f >= at.fold then
		show.ungraded = true
		VFX.grade(0, 0, 0, 0.5)
	end
	return true
end

local function finish(show)
	if show.finished then
		return
	end
	show.finished = true
	RunService:UnbindFromRenderStep(show.bind)
	if show.ctx.isLocal and show.spans and RunService:IsStudio() then
		-- the span the room allowed at the beats (Studio only: for the venue checks)
		local parts = {}
		for _, name in { "spread", "glory", "impact", "huss1", "huss2", "huss3", "least", "leastAt", "capLeast", "turnMax" } do
			table.insert(parts, name .. " " .. tostring(show.spans[name]))
		end
		print(string.format("[GloryFX] span at scale %.2f %s: %s", show.s, tostring(show.ctx.venue), table.concat(parts, ", ")))
	end
	if show.goldK and show.goldK > 0 and show.ctx.ball and show.ctx.ball.Parent then
		goldLook(show, 0)
	end
	if show.ctx.ball and active[show.ctx.ball] == show then
		active[show.ctx.ball] = nil
	end
	if show.wings then
		show.wings:destroy()
	end
	if show.lightWings then
		show.lightWings:destroy()
	end
	if show.folder then
		show.folder:Destroy()
	end
	if show.ctx.isLocal and show.dimmed and not show.released then
		ShowDim.release(0.3)
	end
	if show.graded and not show.ungraded then
		VFX.grade(0, 0, 0, 0.3)
	end
	if show.quieted then
		quieting -= 1
		if quieting == 0 then
			VFX.quiet = quietBefore
		end
	end
end

function GloryFX.begin(ctx)
	local clip = ctx.clip
	if not clip or not ctx.ball or not ctx.ball.Parent then
		return
	end
	local show = { ctx = ctx, clip = clip, s = ctx.reach or 1, fps = clip.fps or 30, f = 0, t = 0, feathers = {} }
	ctx.glory = show
	if DevFlags.ascensionCameraOnly then
		if quieting == 0 then
			quietBefore = VFX.quiet
		end
		quieting += 1
		show.quieted = true
		VFX.quiet = true
	end
	show.visual = not (DevFlags.ascensionCameraOnly or VFX.quiet)
	show.at = {}
	for name, frame in EVENT_FRAMES do
		local seconds = clip:eventTime(name)
		show.at[name] = seconds and seconds * show.fps or frame
	end
	show.floorY = ctx.ground.Y
	local look = ctx.origin.LookVector * Vector3.new(1, 0, 1)
	show.front = look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1)
	show.body = {}
	for _, name in BODY_PARTS do
		show.body[name] = ctx.character and ctx.character:FindFirstChild(name)
	end
	show.ballPos = ctx.ball.Position
	show.spans = { scale = show.s, venue = ctx.venue }
	GloryFX.lastSpans = show.spans
	keepLook(show)
	if show.visual then
		gatherRoom(show)
	end
	if show.visual then
		build(show)
	end
	count += 1
	show.bind = "GloryFX" .. count
	local last = os.clock()
	-- After CharacterFX has placed the ball for the frame (RenderStep, Character + 1).
	RunService:BindToRenderStep(show.bind, Enum.RenderPriority.Character.Value + 4, function()
		if show.finished then
			return
		end
		local now = os.clock()
		local dt = math.min(0.1, now - last)
		last = now
		local ok, alive = pcall(step, show, dt)
		if not ok then
			warn("[GloryFX] " .. tostring(alive))
			finish(show)
		elseif not alive then
			finish(show)
		end
	end)
end

-- The clip's events (CharacterFX calls them on its timeline) ----------------------------------------
local function shown(ctx)
	local show = ctx.glory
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

-- A downstroke: a soft breath of air (and a feather or two).
local function stroke(ctx, volume: number, feathers: number)
	cue(ctx, "whoosh", volume, 0.62)
	local show = shown(ctx)
	if show then
		shed(show, feathers, 1.5)
	end
end

-- A HUSS beat: the downstroke landed four frames ago; a gold pulse out through the crowd, a shed.
local function hussBeat(ctx, reach: number)
	cue(ctx, "whoosh", 0.35, 0.6) -- the downstroke's breath of air
	local show = shown(ctx)
	local ball = ctx.ball
	if show and ball and ball.Parent then
		local spot = Vector3.new(ball.Position.X, ctx.ground.Y + 0.3, ball.Position.Z)
		VFX.ring(spot, TUNE.gold, ball.Size.X, reach * show.s, 0.7, 0.12)
		shed(show, 3, 2.5)
	end
end

GloryFX.events = {
	-- THE STONE LIFT keeps its built sounds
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
	-- the rising chord: root, third, fifth, octave (one pitched sound, left ringing)
	gold = function(ctx)
		play(ctx, "chime", 0.45, 1)
		play(ctx, "shimmer", 0.35, 1.1)
	end,
	unfurl = function(ctx)
		local show = shown(ctx)
		if show then
			task.delay(4 / 30, function()
				if not show.finished then
					shed(show, 3, 1)
				end
			end)
		end
		cue(ctx, "whoosh", 0.3, 0.8)
	end,
	spread = function(ctx)
		play(ctx, "ding", 0.4, 1.26)
	end,
	beat1 = function(ctx)
		stroke(ctx, 0.45, 2)
	end,
	beat2 = function(ctx)
		stroke(ctx, 0.45, 2)
	end,
	letgo = function(ctx)
		play(ctx, "ding", 0.4, 1.5)
	end,
	glory = function(ctx)
		play(ctx, "chime", 0.5, 2)
		local show = shown(ctx)
		if show and show.wings then
			-- feathers hang in the column
			for _, p in show.wings:tips(VFX.count(4)) do
				feather(show, p, Vector3.new(0, 0.3, 0) * show.s, 4)
			end
		end
	end,
	dive = function(ctx)
		cue(ctx, "whoosh", 0.4, 0.55)
	end,
	brake = function(ctx)
		stroke(ctx, 0.7, 2)
	end,
	impact = function(ctx)
		play(ctx, "sub", 1)
		cue(ctx, "erupt", 0.8)
		local show = ctx.glory
		if show and ctx.isLocal then
			ShowDim.release(0.1) -- the venue's lights are back
			show.released = true
		end
		show = shown(ctx)
		local ball = ctx.ball
		if show and ball and ball.Parent then
			local spot = Vector3.new(ball.Position.X, ctx.ground.Y + 0.3, ball.Position.Z)
			local s = show.s
			VFX.ring(spot, TUNE.gold, ball.Size.X, 40 * s, 0.5, 0.15)
			VFX.wave(spot, TUNE.gold, TUNE.waveSpeed, TUNE.ringReach * s, 0.8)
			-- feathers blast outward and up
			local n = VFX.count(12)
			for i = 1, n do
				local a = (i / n) * math.pi * 2 + math.random() * 0.4
				local dir = Vector3.new(math.cos(a), 0, math.sin(a))
				feather(show, spot + dir * ball.Size.X * 0.6 + Vector3.new(0, 0.6 * s, 0), (dir * (9 + 5 * math.random()) + Vector3.new(0, 7 + 4 * math.random(), 0)) * s)
			end
			if ctx.isLocal then
				VFX.shake(0.35, 0.35)
			end
		end
	end,
	huss1 = function(ctx)
		hussBeat(ctx, 50)
	end,
	huss2 = function(ctx)
		hussBeat(ctx, 42)
	end,
	huss3 = function(ctx)
		-- the flex: the wings curl with his arms
		hussBeat(ctx, 34)
		play(ctx, "punch", 0.3, 1.2)
	end,
	fold = function(ctx)
		cue(ctx, "powerDown", 0.35, 1.3)
		local show = shown(ctx)
		if show then
			task.delay(7 / 30, function()
				if not show.finished then
					shed(show, 8, 3)
				end
			end)
		end
	end,
	catch = function(ctx)
		ctx.slap()
		cue(ctx, "ball", 0.9, 1.15)
	end,
}

-- The ring the crowd reacts to: from under the ball on the landing.
function GloryFX.wave(clip)
	if not clip or not clip.ball then
		return { right = 0, back = 0, speed = TUNE.waveSpeed }
	end
	local at = clip:eventTime("impact")
	if not at then
		return { right = 0, back = 0, speed = TUNE.waveSpeed }
	end
	local p = clip.ball.pos[math.clamp(math.floor(at * clip.fps + 0.5) + 1, 1, clip.frames)]
	return { right = p.X, back = p.Z, speed = TUNE.waveSpeed }
end

return GloryFX
