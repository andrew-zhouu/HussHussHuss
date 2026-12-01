-- GALAXY DRIBBLE "SOLAR", move 7 (the GalaxySolar clip, a pilot: Moves.luau), its effects and sound, in
-- the shape of MeteorFX: begin(ctx) as the clip starts, events (handlers by the clip's event names),
-- wave(clip) (the ring the crowd reacts to). The brief: review/showoff-advanced/production/BRIEF_SOLAR.md.
--
-- Every time is one of the clip's own event frames (read at begin, with EVENT_FRAMES as the fallback),
-- the sun IS his ball (where the clip and his hands put it, as big as its size track makes it), an orb
-- follows his real hand while he sweeps it up, and the eclipse is drawn for the camera of the client
-- that draws it.
--   born1-3       a little ball of light with one seam line hangs at knee height where each bounce hit
--   takeoff       the venue goes dark (ShowDim, the performer only); the motes drift to a hang; stars
--   ignite-sun    the ball becomes the SUN: a white-gold core, two shells turning against each other, a
--                 pale corona, a real light on him
--   launch1-3     each orb follows the hand's sweep (the third rises on the nod) and becomes its planet:
--                 ICE (pale cyan, haze), the RINGED giant (violet), the OCEAN world (deep blue, a moon)
--   grow          the orbits widen (per venue: TUNE.venues, checked against the venues' parts)
--   align         the planets slow and fall into one line with the sun, toward this client's lens
--   totality      the nearest planet becomes a black disc over the sun; a pearly blue-white corona
--   impact        THE SNAP: a spark at his fingertips, the disc slides off, the DIAMOND RING, the light
--                 comes back from the sun outward, a thin ring along the floor; the motes drift again
--   huss1-3       a planet spirals into the sun at each bounce; the sun cools to his own ball by settle
--
-- Rules: nothing stands between the lens and him (a planet or mote in front of his body for this
-- client's camera fades while it is), no full-frame flash or wash, Reduce Effects keeps every shape and
-- thins the stars and motes (VFX.density), DevFlags.galaxyCameraOnly leaves out every picture made here
-- (and the shared ones: VFX.quiet), sounds stay. Whatever ends the move (its end, a skip, a reset) ends
-- the effects: the step sees ctx.progress() go nil.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local DevFlags = require(ReplicatedStorage.Shared.DevFlags)
local Audio = require(script.Parent.Audio)
local ShowDim = require(script.Parent.ShowDim)
local VFX = require(script.Parent.VFX)

local SolarFX = {}

local TAU = math.pi * 2
local kp = NumberSequenceKeypoint.new
local rgb = Color3.fromRGB

-- Every look value, in one place: change them live in a playtest (require(SolarFX).TUNE.x = y), replay.
-- Distances are studs at character scale 1 (times his reach, ctx.reach).
local TUNE = {
	-- the orbits: radii while he sets them, radii once grown, seconds per turn
	orbitSmall = { 2.5, 4, 6 },
	orbitBig = { 6, 10, 16 },
	period = { 1.9, 3.0, 4.6 },
	launchFrames = 8, -- an orb becomes its planet over these frames as it flies into orbit
	gatherFrames = 9, -- before its launch an orb flies to the hand that sweeps it
	-- per venue: the orbits' size (x the radii above), their depth (an ellipse: x the radii along his
	-- front-back line), their tilt (degrees about his left-right axis; negative lowers the crowd's side)
	-- while he sets them and once grown. Checked against the venue dumps over the clip's sun path at
	-- scale 1.0 and 1.6 (the party's strings of bulbs at 16.8-22 over the crowd, its gate sign at
	-- 18.4 behind him, 20-27 up): no part within a planet's reach.
	venues = {
		party = { radius = 1, depth = 0.65, tiltStart = -5, tiltEnd = -15, stars = 80 },
		overtime = { radius = 1, depth = 1, tiltStart = -12, tiltEnd = -8, stars = 34 },
		default = { radius = 1, depth = 0.65, tiltStart = -5, tiltEnd = -15, stars = 50 },
	},
	-- the three planets: radius, core, material, atmosphere
	planets = {
		{ name = "ice", radius = 0.7, core = rgb(130, 222, 255), material = Enum.Material.Glacier, shell = rgb(235, 248, 255), shellAlpha = 0.72, shellSize = 1.22, glow = rgb(190, 235, 255), seam = rgb(120, 170, 205), trail = rgb(200, 240, 255) },
		{ name = "ringed", radius = 1.2, core = rgb(132, 84, 236), material = Enum.Material.Marble, shell = rgb(206, 182, 255), shellAlpha = 0.8, shellSize = 1.12, glow = rgb(190, 160, 255), seam = rgb(96, 64, 160), trail = rgb(196, 170, 255), ring = rgb(226, 214, 255) },
		{ name = "ocean", radius = 0.8, core = rgb(22, 66, 205), material = Enum.Material.Slate, shell = rgb(60, 220, 215), shellAlpha = 0.74, shellSize = 1.2, glow = rgb(70, 210, 230), seam = rgb(14, 30, 92), trail = rgb(80, 200, 235), moon = rgb(205, 210, 225) },
	},
	planetGlow = 1.0,
	planetGlowAlpha = 0.82,
	night = { size = 1.1, offset = 0.68, alpha = 0.3 }, -- a planet's dark side (x its radius), how see-through -- how see-through a planet's glow is once it is a planet (an orb's is 0.25)
	ringRadius = 1.9, ringTilt = { 24, -18 }, ringAlpha = 0.15, -- the ringed giant's ring (x its radius) -- the soft glow round a planet (x a normal light: survives the lowered exposure)
	nearLens = { 3, 7 }, -- a planet fades out between these distances from the lens (x reach)
	minScreen = 1 / 14, -- a planet's diameter is never smaller than this share of the picture's height
	maxScreen = 1 / 10,
	worldCap = 2.4, -- ... and never more than this radius in the world (studs x reach)
	starCap = 1.2, -- a star's largest size in the world (studs x reach)
	farLimit = 140, -- a client whose camera is farther than this from the performer draws none of it
	-- the re-entry: radius of each tight orbit round the falling sun (studs x reach), phases, turns a
	-- second, how far behind the sun from the lens, how fast they follow (per frame), frames to catch
	-- up after the snap, frames of the final dive before each one's bounce
	chase = { radius = { 1.6, 2.1, 2.6 }, phase = { 0.4, 2.5, 4.5 }, turns = 1.3, behind = 0.8, follow = 0.35, catchFrames = 7, dive = 5 }, -- ... and never bigger
	specular = rgb(255, 255, 255), -- the ice world's hard highlight
	orb = { radius = 0.26, color = rgb(255, 214, 160), seam = rgb(110, 60, 30), glow = 5, knee = 0.95 },
	-- the sun (on the ball): core, two turning shells, a corona glow, a light
	sun = {
		core = Color3.new(1, 0.86, 0.56), inner = rgb(255, 196, 110), outer = rgb(255, 236, 200),
		innerSize = 1.06, outerSize = 1.14, corona = 3.2, coronaColor = rgb(255, 170, 70), coronaEdge = rgb(110, 160, 255),
		glow = 6, glowAlpha = 0, haloAlpha = 0, light = 5, lightRange = 14, lightAfter = 0.08, -- (x after the snap: no wash over the floor)
		-- the living corona: additive smoke particles locked to it (diameter x its radius, brightness, rate)
		living = { size = 4.6, brightness = 2.4, rate = 12, lifetime = 1, from = rgb(255, 214, 110), to = rgb(255, 160, 40), alpha = 0.3 },
		-- a bloom of our own for his picture while the sun exists, when Lighting has none
		bloom = { Intensity = 1.1, Size = 30, Threshold = 0.92 },
		discs = {},
		-- the colour as it cools after the snap (heat 1 > 0): white-gold, gold, orange, his own ball
		cooling = { rgb(255, 236, 180), rgb(255, 196, 90), rgb(255, 130, 40) },
		rays = 7, rayLength = { 2.2, 3.4 }, rayWidth = 0.12, rayColor = rgb(255, 140, 30), rayBrightness = 2.4, rayTurn = 0.12,
		range = 22, lightColor = rgb(255, 226, 180), spin = 0.7,
		glowTexture = "rbxasset://textures/particles/explosion01_core_main.dds", -- a soft round bright core
	},
	-- the eclipse: the disc's share of the picture's height at least; the ring and corona round it
	eclipse = {
		minScreen = 1 / 11, maxRadii = 3, cover = 1.05, ring = 1.045, ringColor = rgb(240, 247, 255),
		streamers = 9, streamerLength = { 2.3, 3.2 }, streamerWidth = 0.95, streamerEnd = 0.4, corona = rgb(196, 218, 255),
		coronaGlow = 2.3, coronaBrightness = 6, livingFrom = rgb(255, 255, 255), livingTo = rgb(176, 204, 255),
		livingSize = 4.4, livingBrightness = 2.2, ringGlowSize = 1.3, ringGlowBrightness = 7, rim = rgb(190, 214, 255), rimLight = 5, rimRange = 30, shimmer = 0.07, slide = 1.25, slideFrames = 6,
		near = 0.42, -- the covering planet sits at most this share of the way from the sun to the lens
		skew = 0.3, rise = 0.22, -- the far planets' line, sideways and up in the picture (share of their distance)
		farShare = { 0.75, 0.62 }, -- the far planets' distance behind the sun (share of their orbit)
	},
	diamond = { frames = 5, length = 4.2, glow = 10, color = rgb(255, 255, 255) },
	snapSpark = { frames = 4, length = 0.9, glow = 9, screen = 1 / 9 },
	-- the space
	starSize = 0.18, starGlow = 3, starMinScreen = 0.006, starPush = 0.35,
	motes = 18, moteSize = 0.06, moteGlow = 1.1, moteSpeed = 0.7,
	-- the performer's own grade (his client only), as deep as ShowDim's dark: the venue becomes a dim
	-- blue-violet ghost of itself, deepest in totality (the lead's call, 2026-12-01, over the brief's 8%)
	grade = { saturation = -0.6, contrast = 0.1, brightness = -0.03, tint = rgb(232, 230, 255),
		totality = { saturation = -0.32, brightness = -0.06, tint = rgb(212, 216, 255) } },
	dimSeconds = 0.45,
	-- how dark ShowDim goes (1 = its darkest). Below 1 on purpose: at a lower graphics quality (a phone,
	-- or Studio while it records) the engine drops point lights, and in ShowDim's full dark he and the
	-- crowd go black; the grade (below) does the rest of the night
	dark = 0.7,
	-- a fill light of our own on the side of him this camera sees, through the dark (he is readable in
	-- every frame): brightness (x ShowDim.boost()), range, distance toward the lens, colour
	fill = { brightness = 1.2, range = 14, toward = 4, color = rgb(168, 186, 232) },
	-- and a soft fill that does not depend on the engine's lights at all (a Highlight's fill over him,
	-- his client only): how opaque at the full dark, its colour (the moon-white of the sky)
	glowOnHim = { opacity = 0.14, color = rgb(140, 160, 210) },
	-- the venue's own coloured round things in the sky (the party's bulbs and balloons) fade for the
	-- performer's picture as deep as ShowDim's dark (LocalTransparencyModifier: his client only)
	mute = { Bulb = 0.9, Balloon = 0.85, BalloonString = 0.85 },
	-- and by tag (the club's LED strips, rings and chasers)
	muteTags = { VenueGlow = 0.85, Chase = 0.85 },
	releaseFrames = 10,
	trailLife = 0.45,
}
SolarFX.TUNE = TUNE

-- What the clip's events are when a clip lacks one (BRIEF_SOLAR's contract, 30 a second).
local EVENT_FRAMES = { born1 = 6, born2 = 13, born3 = 20, takeoff = 22, ignite = 36, sun = 50, launch1 = 52, launch2 = 60,
	launch3 = 67, lounge = 70, grow = 76, align = 96, totality = 108, cock = 114, impact = 118, huss1 = 124, huss2 = 136,
	huss3 = 148, settle = 150 }

local quieting, quietBefore = 0, false
local count = 0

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

-- The height of the picture at `distance` from this camera.
local function viewHeight(camera: Camera, distance: number): number
	return 2 * distance * math.tan(math.rad(camera.FieldOfView) / 2)
end

-- Parts ---------------------------------------------------------------------------------------------------
local function part(show, shape: Enum.PartType?, color: Color3, material: Enum.Material?): BasePart
	local p = VFX.ghostPart(Vector3.one * 0.2, CFrame.new(show.home), color, material)
	p.Name = "SolarFX"
	if shape then
		p.Shape = shape
	end
	p.Parent = show.folder
	return p
end

-- An overbright glow: one particle that lives as long as the part, facing the lens, at `brightness` x
-- a normal light (LightInfluence 0) so it survives the performer's darkened picture. Size it later.
local function glowOn(p: BasePart, color: Color3, brightness: number, texture: string?): ParticleEmitter
	local a = Instance.new("Attachment")
	a.Parent = p
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture or VFX.TEXTURES.spark
	e.Enabled = false
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Brightness = brightness
	e.LockedToPart = true
	e.Speed = NumberRange.new(0)
	e.Lifetime = NumberRange.new(60)
	e.Rotation = NumberRange.new(0)
	e.RotSpeed = NumberRange.new(0)
	e.Size = NumberSequence.new(1)
	e.Transparency = NumberSequence.new(1)
	e.Color = ColorSequence.new(color)
	e.ZOffset = -0.5
	e.Parent = a
	e:Emit(1)
	return e
end

-- A living, stepless glow: a dozen soft additive smoke puffs alive at a time, locked to the part, turning
-- slowly. Its Size, Brightness and Enabled are set every frame.
local function livingGlow(p: BasePart, from: Color3, to: Color3, rate: number, lifetime: number, alpha: number): ParticleEmitter
	local a = Instance.new("Attachment")
	a.Parent = p
	local e = Instance.new("ParticleEmitter")
	e.Texture = VFX.TEXTURES.smoke
	e.LightEmission = 1
	e.LightInfluence = 0
	e.LockedToPart = true
	e.Speed = NumberRange.new(0)
	e.Rate = rate
	e.Lifetime = NumberRange.new(lifetime * 0.8, lifetime * 1.2)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-25, 25)
	e.Size = NumberSequence.new(1)
	e.Transparency = NumberSequence.new({ kp(0, 1), kp(0.25, alpha), kp(0.7, alpha + (1 - alpha) * 0.4), kp(1, 1) })
	e.Color = ColorSequence.new(from, to)
	e.ZOffset = -1
	e.Enabled = false
	e.Parent = a
	return e
end

local glowWas = setmetatable({}, { __mode = "k" }) -- emitter -> { size, alpha } last written
local function setGlow(e: ParticleEmitter, size: number, alpha: number)
	if not e.Parent then
		return
	end
	size, alpha = math.max(size, 0.01), math.clamp(alpha, 0, 1)
	local was = glowWas[e]
	if not was then
		was = {}
		glowWas[e] = was
	end
	if not was[1] or math.abs(was[1] - size) > size * 0.005 then
		was[1] = size
		e.Size = NumberSequence.new(size)
	end
	if was[2] ~= alpha and (not was[2] or math.abs(was[2] - alpha) > 0.003 or alpha == 1 or alpha == 0) then
		was[2] = alpha
		e.Transparency = NumberSequence.new(alpha)
	end
end

-- A four-pointed flare: two thin bars facing the lens and an overbright glow (the diamond ring, the snap).
local function newFlare(show, color: Color3, brightness: number)
	local core = part(show, Enum.PartType.Ball, color)
	local bars = { part(show, nil, color), part(show, nil, color) }
	local glow = glowOn(core, color, brightness)
	return { core = core, bars = bars, glow = glow }
end

local function placeFlare(flare, position: Vector3, camera: Camera, length: number, alpha: number)
	local look = CFrame.lookAt(position, camera.CFrame.Position)
	local thin = length * 0.045
	flare.core.Size = Vector3.one * length * 0.16
	flare.core.CFrame = CFrame.new(position)
	flare.core.Transparency = alpha
	flare.bars[1].Size = Vector3.new(length, thin, thin)
	flare.bars[2].Size = Vector3.new(thin, length, thin)
	flare.bars[1].CFrame, flare.bars[2].CFrame = look, look
	flare.bars[1].Transparency, flare.bars[2].Transparency = alpha, alpha
	setGlow(flare.glow, length * 0.9, alpha)
end

-- A SpotLight of ours that lights HIM and the floor under him and nothing else: its own holder part,
-- aimed from `from` at his chest, its reach ending just past his feet, its cone just wider than his body
-- (no light of SOLAR's may reach the venue's structures: the party's gate, OVERTIME's columns and bar).
local function newSpot(show, color: Color3): SpotLight
	local holder = part(show, nil, color)
	holder.Transparency = 1
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Front
	spot.Color = color
	spot.Brightness = 0
	spot.Range = 0
	spot.Shadows = false
	spot.Parent = holder
	return spot
end

local function aimSpot(show, spot: SpotLight, from: Vector3, beyond: number, minAngle: number)
	local torso = show.torso and show.torso.Parent and show.torso
	local chest = torso and torso.Position or (show.home + Vector3.new(0, 3 * show.s, 0))
	local feet = Vector3.new(chest.X, show.floorY, chest.Z)
	local d = (chest - from).Magnitude
	if d < 0.05 then
		return
	end
	spot.Parent.CFrame = CFrame.lookAt(from, chest)
	spot.Range = math.min(60, math.max((feet - from).Magnitude, d) + beyond * show.s)
	-- a cone that covers him: about 3.8 studs of body (x reach) seen from d
	spot.Angle = math.clamp(math.deg(2 * math.atan(1.9 * show.s / d)), minAngle, 120)
end

-- Whether his body is right behind `position` for this camera (a thing there would cover him).
local function overBody(show, position: Vector3, camera: Camera): boolean
	local character = show.ctx.character
	if not character then
		return false
	end
	local away = position - camera.CFrame.Position
	if away.Magnitude < 0.1 then
		return false
	end
	return workspace:Raycast(position, away.Unit * 16 * show.s, show.bodyRay) ~= nil
end

-- The sun ----------------------------------------------------------------------------------------------
local function buildSun(show)
	local S = TUNE.sun
	local sun = {}
	sun.core = part(show, Enum.PartType.Ball, S.core)
	sun.inner = part(show, Enum.PartType.Ball, S.inner, Enum.Material.ForceField)
	sun.outer = part(show, Enum.PartType.Ball, S.outer, Enum.Material.ForceField)
	sun.glow = glowOn(sun.core, S.coronaColor, S.glow, S.glowTexture)
	sun.halo = glowOn(sun.core, S.coronaEdge, S.glow * 0.6, S.glowTexture)
	sun.halo.ZOffset = -1
	local Lv = S.living
	sun.living = livingGlow(sun.core, Lv.from, Lv.to, Lv.rate * VFX.density() + 4 * (1 - VFX.density()), Lv.lifetime, Lv.alpha)
	sun.living.ZOffset = 1
	-- soft rays that breathe (beams from its centre, the smoke texture stretched along them)
	sun.rayHolder = part(show, nil, S.rayColor)
	sun.rayHolder.Transparency = 1
	sun.rayCentre = Instance.new("Attachment")
	sun.rayCentre.Parent = sun.rayHolder
	sun.rays = {}
	for j = 1, S.rays do
		local tip = Instance.new("Attachment")
		tip.Parent = sun.rayHolder
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = sun.rayCentre, tip
		b.FaceCamera = true
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Brightness = S.rayBrightness
		b.Segments = 4
		b.Texture = VFX.TEXTURES.smoke
		b.TextureMode = Enum.TextureMode.Stretch
		b.Color = ColorSequence.new(rgb(255, 200, 90), S.rayColor)
		b.Transparency = NumberSequence.new(1)
		b.Parent = sun.rayHolder
		table.insert(sun.rays, { beam = b, tip = tip, angle = (j - 1) / S.rays * TAU + (math.random() - 0.5) * 0.4,
			length = S.rayLength[1] + (S.rayLength[2] - S.rayLength[1]) * math.random(), phase = math.random() * TAU })
	end
	-- its streak as it falls after the snap
	local t0, t1 = Instance.new("Attachment"), Instance.new("Attachment")
	t0.Parent, t1.Parent = sun.core, sun.core
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = t0, t1
	trail.Lifetime = 0.18
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.FaceCamera = true
	trail.Color = ColorSequence.new(rgb(255, 240, 200), rgb(255, 170, 80))
	trail.Transparency = NumberSequence.new({ kp(0, 0.2), kp(1, 1) })
	trail.Enabled = false
	trail.Parent = sun.core
	sun.trail, sun.t0, sun.t1 = trail, t0, t1
	sun.discs = {}
	for _, d in S.discs do
		local disc = part(show, Enum.PartType.Cylinder, d[3])
		disc.Transparency = 1
		table.insert(sun.discs, disc)
	end
	sun.light = newSpot(show, S.lightColor) -- (aimed at him from the sun every frame: placeSun)
	for _, p in { sun.core, sun.inner, sun.outer } do
		p.Transparency = 1
	end
	show.sun = sun
end

-- heat: 0 = his ball, 1 = the sun. covered: 0..1 while the eclipse hides it.
local function placeSun(show, f: number, centre: Vector3, radius: number, heat: number, covered: number, now: number)
	local sun = show.sun
	local S = TUNE.sun
	local spin = now * S.spin
	local visible = heat * (1 - covered)
	sun.core.Size = Vector3.one * radius * 2 * 1.015
	sun.core.CFrame = CFrame.new(centre)
	local C = S.cooling
	local cool = heat >= 0.66 and C[2]:Lerp(C[1], (heat - 0.66) / 0.34) or heat >= 0.33 and C[3]:Lerp(C[2], (heat - 0.33) / 0.33) or rgb(200, 110, 60):Lerp(C[3], heat / 0.33)
	sun.core.Color = show.cooling and cool or rgb(255, 170, 90):Lerp(S.core, smooth(0.3, 1, heat))
	sun.core.Transparency = 1 - smooth(0.3, 0.75, visible)
	sun.inner.Size = Vector3.one * radius * 2 * S.innerSize
	sun.inner.CFrame = CFrame.new(centre) * CFrame.Angles(spin, spin * 0.6, 0)
	sun.inner.Transparency = 1 - 0.85 * smooth(0.2, 1, visible)
	sun.outer.Size = Vector3.one * radius * 2 * S.outerSize
	sun.outer.CFrame = CFrame.new(centre) * CFrame.Angles(-spin * 0.7, -spin, spin * 0.3)
	sun.outer.Transparency = 1 - 0.7 * smooth(0.3, 1, visible)
	local pulse = 1 + 0.04 * math.sin(now * 5.3) + 0.35 * (show.arrival or 0)
	setGlow(sun.glow, radius * 2 * S.corona * pulse, 1 - S.glowAlpha * visible)
	sun.living.Enabled = visible > 0.05
	sun.living.Size = NumberSequence.new({ kp(0, radius * S.living.size * 0.8), kp(1, radius * S.living.size * pulse) })
	-- (not x ShowDim.boost(): at a high graphics quality the bloom would blow it out over him)
	sun.living.Brightness = S.living.brightness * visible * (1 + (show.arrival or 0))
	local camera = workspace.CurrentCamera
	if camera then
		local camPos = camera.CFrame.Position
		local back = (centre - camPos).Unit
		for j, disc in sun.discs do
			local d = S.discs[j]
			local at = d[4] and centre - back * radius * (1.01 + 0.01 * j) or centre + back * radius * (1.05 + 0.05 * j)
			disc.Size = Vector3.new(0.02, radius * 2 * d[1] * pulse, radius * 2 * d[1] * pulse)
			disc.CFrame = CFrame.lookAt(at, camPos) * CFrame.Angles(0, math.rad(90), 0)
			disc.Color = d[3]
			disc.Transparency = 1 - math.min(1, d[2] * visible * (1 + 1.5 * (show.arrival or 0)))
		end
		local face = CFrame.lookAt(centre, camPos)
		sun.rayCentre.WorldPosition = centre + back * radius * 1.3
		for _, ray in sun.rays do
			local breathe = 1 + 0.12 * math.sin(now * 1.6 + ray.phase)
			local turn = ray.angle + now * S.rayTurn
			local dir = face:VectorToWorldSpace(Vector3.new(math.cos(turn), math.sin(turn), 0))
			ray.tip.WorldPosition = centre + back * radius * 1.3 + dir * radius * ray.length * breathe * pulse
			ray.beam.Width0 = radius * S.rayWidth * 2
			ray.beam.Width1 = radius * 0.1
			ray.beam.Transparency = NumberSequence.new({ kp(0, 1 - 0.5 * visible), kp(0.5, 1 - 0.25 * visible), kp(1, 1) })
		end
		sun.t0.Position = Vector3.new(0, radius * 0.7, 0)
		sun.t1.Position = Vector3.new(0, -radius * 0.7, 0)
		sun.trail.Enabled = show.cooling == true and visible > 0.3
	end
	setGlow(sun.halo, radius * 2 * S.corona * 1.5 * pulse, 1 - S.haloAlpha * visible)
	-- the light: down to a glimmer in totality, back from the snap
	-- its real light on him: strong from the ignition (before the dark is full), a glimmer in totality
	aimSpot(show, sun.light, centre, 0.6, 20)
	sun.light.Brightness = S.light * math.max(heat, show.lit or 0) * (1 - 0.9 * covered) * ShowDim.boost() * (show.cooling and S.lightAfter or 1)
end

-- Planets ----------------------------------------------------------------------------------------------
-- A circle of eight curved beams (Bezier eighths) in a part's own XZ plane: a planet's ring.
local function ringBeams(holder: BasePart, color: Color3)
	local ring = { attachments = {}, beams = {} }
	for j = 1, 8 do
		local a = Instance.new("Attachment")
		a.Parent = holder
		ring.attachments[j] = a
	end
	for j = 1, 8 do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = ring.attachments[j], ring.attachments[j % 8 + 1]
		b.FaceCamera = true
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Brightness = 2
		b.Segments = 6
		b.Color = ColorSequence.new(color)
		b.Transparency = NumberSequence.new(1)
		b.Parent = holder
		ring.beams[j] = b
	end
	return ring
end

local function placeRingBeams(ring, radius: number, width: number, alpha: number)
	local handle = radius * 4 / 3 * math.tan(TAU / 32)
	for j = 1, 8 do
		local angle = (j - 1) * TAU / 8
		local p = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
		ring.attachments[j].CFrame = CFrame.fromMatrix(p, Vector3.new(-math.sin(angle), 0, math.cos(angle)), Vector3.yAxis)
	end
	local t = NumberSequence.new(math.clamp(alpha, 0, 1))
	for _, b in ring.beams do
		b.CurveSize0, b.CurveSize1 = handle, handle
		b.Width0, b.Width1 = width, width
		b.Transparency = t
	end
end

local function buildPlanet(show, index: number)
	local P = TUNE.planets[index]
	local O = TUNE.orb
	local planet = { index = index, spec = P, hide = 0, theta = 0, spin = math.random() * TAU, seamTilt = math.rad(12 + index * 9) }
	planet.core = part(show, Enum.PartType.Ball, O.color)
	planet.shell = part(show, Enum.PartType.Ball, P.shell)
	planet.seam = part(show, Enum.PartType.Cylinder, O.seam, Enum.Material.SmoothPlastic)
	planet.glow = glowOn(planet.core, O.color, O.glow)
	if P.ring then
		-- a thin ring: a circle of eight curved beams round the planet, tilted against its orbit
		local holder = part(show, nil, P.ring)
		holder.Transparency = 1
		planet.ringHolder, planet.ring = holder, ringBeams(holder, P.ring)
	end
	if P.moon then
		planet.moon = part(show, Enum.PartType.Ball, P.moon, Enum.Material.Slate)
	end
	-- its night side: a dark sphere a little off its centre, away from the sun, so it shows a lit side,
	-- a terminator and crescents as it goes round (against the dark sky its outer edge is not seen)
	planet.night = part(show, Enum.PartType.Ball, Color3.new(0, 0, 0), Enum.Material.SmoothPlastic)
	planet.night.Transparency = 1
	if P.name == "ice" then
		planet.glint = part(show, Enum.PartType.Ball, TUNE.specular)
		planet.glint.Transparency = 1
	end
	-- a thin trail
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = planet.core, planet.core
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = TUNE.trailLife
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.FaceCamera = true
	trail.Color = ColorSequence.new(P.trail)
	trail.Transparency = NumberSequence.new({ kp(0, 0.45), kp(1, 1) })
	trail.Enabled = false
	trail.Parent = planet.core
	planet.trail, planet.a0, planet.a1 = trail, a0, a1
	for _, p in { planet.core, planet.shell, planet.seam } do
		p.Transparency = 1
	end
	if planet.moon then
		planet.moon.Transparency = 1
	end
	setGlow(planet.glow, 0.01, 1)
	return planet
end

-- k: 0 = the orb it was born as, 1 = the planet. alpha: 0 = shown, 1 = gone. black: 0..1 the night side
-- that covers the sun (its size then is `forced`).
local function placePlanet(show, planet, position: Vector3, k: number, alpha: number, camera: Camera?, now: number, black: number, forced: number?)
	local P, O = planet.spec, TUNE.orb
	local r = O.radius + (P.radius - O.radius) * k
	r *= show.s
	if camera and not forced then
		-- never smaller in the picture than minScreen of its height, never bigger than maxScreen
		local d = (camera.CFrame.Position - position).Magnitude
		local h = viewHeight(camera, d)
		r = math.min(math.max(r, h * TUNE.minScreen / 2 * k), h * TUNE.maxScreen / 2)
		r = math.min(r, TUNE.worldCap * show.s) -- (a far camera never makes a planet huge in the world)
		r *= planet.shrink or 1
	end
	if forced then
		r = r + (forced - r) * black
	end
	planet.r = r
	-- fade while it would cover his body for this camera (never while it is the eclipse's disc)
	local cover = camera and black < 0.5 and overBody(show, position, camera)
	planet.hide += ((cover and 1 or 0) - planet.hide) * 0.35
	-- and never a blob on the lens: gone as it comes within a few studs of this camera
	local near = 0
	if camera and black <= 0.5 then -- (never while it is the eclipse's disc)
		local d = (camera.CFrame.Position - position).Magnitude
		near = 1 - smooth(TUNE.nearLens[1] * show.s, TUNE.nearLens[2] * show.s, d)
	end
	local a = math.clamp(math.max(alpha, planet.hide, near), 0, 1)
	local core = O.color:Lerp(P.core, smooth(0.25, 0.9, k)):Lerp(Color3.new(0, 0, 0), black)
	planet.spin += 0.02
	local turn = CFrame.new(position) * CFrame.Angles(planet.seamTilt, planet.spin, 0)
	planet.core.Size = Vector3.one * r * 2
	planet.core.CFrame = turn
	planet.core.Color = core
	planet.core.Material = (k > 0.5 and black < 0.5) and P.material or Enum.Material.Neon
	if black > 0.5 then
		planet.core.Material = Enum.Material.SmoothPlastic
	end
	planet.core.Transparency = a
	planet.shell.Size = Vector3.one * r * 2 * (1 + (P.shellSize - 1) * k)
	planet.shell.CFrame = turn
	local shellAlpha = 0.85 + (P.shellAlpha - 0.85) * k
	planet.shell.Transparency = 1 - (1 - shellAlpha) * (1 - a) * (1 - black)
	-- the seam: a thin band round the equator, the one trace of the basketball
	planet.seam.Size = Vector3.new(r * 0.07, r * 2.03, r * 2.03)
	planet.seam.CFrame = turn * CFrame.Angles(0, 0, math.rad(90))
	planet.seam.Color = O.seam:Lerp(P.seam, k)
	planet.seam.Transparency = math.max(a, black)
	local glowColor = O.color:Lerp(P.glow, k)
	planet.glow.Color = ColorSequence.new(glowColor)
	planet.glow.Brightness = (O.glow + (TUNE.planetGlow - O.glow) * k) * (1 - black)
	local glowAlpha = 0.25 + (TUNE.planetGlowAlpha - 0.25) * k
	setGlow(planet.glow, r * (3.2 - 0.9 * k), glowAlpha + (1 - glowAlpha) * math.max(a, black))
	if planet.ring then
		planet.ringHolder.CFrame = CFrame.new(position) * CFrame.Angles(math.rad(TUNE.ringTilt[1]), 0, math.rad(TUNE.ringTilt[2]))
		placeRingBeams(planet.ring, r * TUNE.ringRadius * smooth(0.3, 1, k), r * 0.14, math.max(a, black, 1 - smooth(0.4, 1, k), TUNE.ringAlpha))
	end
	if planet.moon then
		local m = now * 4.2
		local tilt = CFrame.Angles(math.rad(25), 0, 0)
		planet.moon.Size = Vector3.one * r * 0.5
		planet.moon.CFrame = CFrame.new(position) * tilt * CFrame.new(math.cos(m) * r * 1.9, 0, math.sin(m) * r * 1.9)
		planet.moon.Transparency = math.max(a, black, 1 - smooth(0.5, 1, k))
	end
	if show.sunPos then
		local away = position - show.sunPos
		local night = away.Magnitude > 1e-3 and math.max(a, black, 1 - smooth(0.7, 1, k)) or 1
		planet.night.Size = Vector3.one * r * 2 * TUNE.night.size
		planet.night.CFrame = CFrame.new(position + (away.Magnitude > 1e-3 and away.Unit or Vector3.yAxis) * r * TUNE.night.offset)
		planet.night.Transparency = night + (1 - night) * TUNE.night.alpha
	end
	if planet.glint then
		-- a hard bright highlight where the sun's light would glint toward this lens
		local toSun = show.sunPos and (show.sunPos - position) or Vector3.yAxis
		local toLens = camera and (camera.CFrame.Position - position) or Vector3.zAxis
		local n = (toSun.Unit + toLens.Unit)
		n = n.Magnitude > 1e-3 and n.Unit or toLens.Unit
		planet.glint.Size = Vector3.one * r * 0.34
		planet.glint.CFrame = CFrame.new(position + n * r * 0.86)
		planet.glint.Transparency = math.max(a, black, 1 - smooth(0.5, 1, k))
	end
	planet.a0.Position = Vector3.new(0, r * 0.55, 0)
	planet.a1.Position = Vector3.new(0, -r * 0.55, 0)
	planet.trail.Enabled = k > 0.2 and a < 0.5 and black < 0.2
	planet.position = position
end

-- The orbits' plane at frame f: through the sun, tilted about his left-right axis (TUNE.venues).
local function planeAt(show, f: number, centre: Vector3): CFrame
	local V, at = show.venueTune, show.at
	local grown = smooth(at.grow, at.align - 4, f)
	local tilt = V.tiltStart + (V.tiltEnd - V.tiltStart) * grown
	return CFrame.new(centre) * show.ctx.origin.Rotation * CFrame.Angles(math.rad(tilt), 0, 0)
end

local function radiusAt(show, i: number, f: number): number
	local grown = smooth(show.at.grow, show.at.align - 4, f)
	local r = TUNE.orbitSmall[i] + (TUNE.orbitBig[i] - TUNE.orbitSmall[i]) * grown
	return r * show.s * show.venueTune.radius
end

-- Orbit lines: eight curved beams per orbit (a circle of Bezier eighths), drawn through the plane.
local function buildOrbitLines(show)
	show.lines = {}
	local holder = part(show, nil, Color3.new(1, 1, 1))
	holder.Transparency = 1
	for i = 1, 3 do
		local line = { attachments = {}, beams = {} }
		for j = 1, 8 do
			local a = Instance.new("Attachment")
			a.Parent = holder
			line.attachments[j] = a
		end
		for j = 1, 8 do
			local b = Instance.new("Beam")
			b.Attachment0 = line.attachments[j]
			b.Attachment1 = line.attachments[j % 8 + 1]
			b.FaceCamera = true
			b.LightEmission = 1
			b.LightInfluence = 0
			b.Segments = 8
			b.Color = ColorSequence.new(TUNE.planets[i].trail)
			b.Transparency = NumberSequence.new(1)
			b.Parent = holder
			line.beams[j] = b
		end
		show.lines[i] = line
	end
	-- the alignment: one faint straight line through the planets and the sun as they fall into it
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = holder, holder
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.FaceCamera = true
	b.LightEmission = 1
	b.LightInfluence = 0
	b.Segments = 1
	b.Color = ColorSequence.new(rgb(215, 225, 255))
	b.Transparency = NumberSequence.new(1)
	b.Parent = holder
	show.alignLine = { a0 = a0, a1 = a1, beam = b }
end

local function placeOrbitLine(show, i: number, plane: CFrame, r: number, alpha: number)
	local line = show.lines[i]
	local handle = r * 4 / 3 * math.tan(TAU / 32)
	local depth = show.venueTune.depth
	local width = 0.05 * show.s
	local sizes = {}
	for j = 1, 8 do
		-- an ellipse: the circle's Bezier eighths, squeezed along his front-back line
		local angle = (j - 1) * TAU / 8
		local p = plane * Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r * depth)
		local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle) * depth)
		sizes[j] = handle * tangent.Magnitude
		line.attachments[j].WorldCFrame = CFrame.fromMatrix(p, plane:VectorToWorldSpace(tangent.Unit), plane.UpVector)
	end
	for j, b in line.beams do
		b.CurveSize0 = sizes[j]
		b.CurveSize1 = sizes[j % 8 + 1]
		b.Width0, b.Width1 = width, width
		b.Transparency = NumberSequence.new(math.clamp(alpha, 0, 1))
	end
end

-- The eclipse's ring and corona (round the sun, for this camera) -----------------------------------------
local function buildEclipse(show)
	local E = TUNE.eclipse
	local e = {}
	e.ring = part(show, Enum.PartType.Cylinder, E.ringColor)
	e.ring.Transparency = 1
	e.ringGlow = glowOn(e.ring, E.ringColor, E.ringGlowBrightness, VFX.TEXTURES.smoke)
	e.coronaGlow = glowOn(e.ring, E.corona, E.coronaBrightness, VFX.TEXTURES.smoke)
	e.coronaGlow.ZOffset = -2
	e.living = livingGlow(e.ring, E.livingFrom, E.livingTo, 9 * VFX.density() + 3 * (1 - VFX.density()), 1.2, 0.5)
	-- a cool rim light on him from the corona's side
	e.rim = newSpot(show, E.rim) -- (a narrow spot from the corona's side onto him: placeEclipse)
	e.holder = part(show, nil, E.corona)
	e.holder.Transparency = 1
	e.centre = Instance.new("Attachment")
	e.centre.Parent = e.holder
	e.streamers = {}
	for j = 1, E.streamers do
		local tip = Instance.new("Attachment")
		tip.Parent = e.holder
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = e.centre, tip
		b.FaceCamera = true
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Brightness = E.coronaBrightness
		b.Segments = 6
		-- soft and pearly: the engine's smoke texture stretched along each streamer, blurred at its end
		b.Texture = VFX.TEXTURES.smoke
		b.TextureMode = Enum.TextureMode.Stretch
		b.TextureLength = 1
		b.TextureSpeed = 0.05
		b.Color = ColorSequence.new(rgb(255, 255, 255), E.corona)
		b.Transparency = NumberSequence.new(1)
		b.Parent = e.holder
		-- uneven: lengths, widths and angles of their own; none points straight down at him
		local angle = (j - 1) / E.streamers * TAU + (math.random() - 0.5) * 0.5
		local down = math.abs(math.atan2(math.sin(angle + math.pi / 2), math.cos(angle + math.pi / 2)))
		if down < math.rad(28) then
			angle += (angle > -math.pi / 2 and 1 or -1) * math.rad(30)
		end
		local L = E.streamerLength
		table.insert(e.streamers, { beam = b, tip = tip, angle = angle, length = L[1] + (L[2] - L[1]) * math.random(),
			width = E.streamerWidth * (0.7 + 0.6 * math.random()), phase = math.random() * TAU })
	end
	show.eclipse = e
end

-- k: 0 = no corona, 1 = full. discRadius: the disc's radius as seen at the sun's distance (studs).
local function placeEclipse(show, camera: Camera, sun: Vector3, discRadius: number, k: number, now: number)
	local e, E = show.eclipse, TUNE.eclipse
	local camPos = camera.CFrame.Position
	local toLens = (camPos - sun).Unit
	local face = CFrame.lookAt(sun, camPos)
	-- the thin bright ring: a lens-facing disc just behind the sun, a little wider than the black disc
	local behind = sun - toLens * discRadius * 0.15
	e.ring.Size = Vector3.new(0.02, discRadius * 2 * E.ring, discRadius * 2 * E.ring)
	e.ring.CFrame = CFrame.lookAt(behind, camPos) * CFrame.Angles(0, math.rad(90), 0)
	e.ring.Transparency = 1 - k
	-- brightest right at the limb: a tight bright glow, then a fainter crown, then the living smoke
	setGlow(e.ringGlow, discRadius * 2 * E.ringGlowSize, 1 - 0.75 * k)
	aimSpot(show, e.rim, behind, 0.4, 15)
	e.rim.Brightness = E.rimLight * k * ShowDim.boost()
	setGlow(e.coronaGlow, discRadius * 2 * E.coronaGlow, 1 - 0.45 * k)
	-- the living pearly corona: white at the limb going to pale blue outward, about three disc radii
	e.living.Enabled = k > 0.05
	e.living.Size = NumberSequence.new({ kp(0, discRadius * E.livingSize * 0.75), kp(1, discRadius * E.livingSize) })
	e.living.Brightness = E.livingBrightness * k
	e.holder.CFrame = CFrame.new(behind)
	e.centre.WorldPosition = behind
	for _, st in e.streamers do
		local shimmer = 1 + E.shimmer * math.sin(now * 1.7 + st.phase)
		local dir = face:VectorToWorldSpace(Vector3.new(math.cos(st.angle), math.sin(st.angle), 0))
		st.tip.WorldPosition = behind + dir * discRadius * st.length * shimmer
		st.beam.Width0 = discRadius * 2 * st.width
		st.beam.Width1 = discRadius * 2 * st.width * E.streamerEnd
		st.beam.Transparency = NumberSequence.new({ kp(0, 1 - 0.8 * k), kp(0.35, 1 - 0.6 * k), kp(0.75, 1 - 0.2 * k), kp(1, 1) })
	end
end

-- The space: stars and motes ------------------------------------------------------------------------------
local function buildStars(show)
	show.stars = {}
	local n = math.max(12, math.floor(show.venueTune.stars * VFX.density() + 0.5))
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip = { VFX.folder() }
	if show.ctx.character then
		table.insert(skip, show.ctx.character)
	end
	local clientFx = workspace:FindFirstChild("ClientFX")
	if clientFx then
		table.insert(skip, clientFx)
	end
	params.FilterDescendantsInstances = skip
	local from = show.home + Vector3.new(0, 14 * show.s, 0)
	for _ = 1, n do
		local azimuth = math.random() * TAU
		local elevation = math.rad(12 + 70 * math.random() ^ 0.8)
		local dir = Vector3.new(math.cos(azimuth) * math.cos(elevation), math.sin(elevation), math.sin(azimuth) * math.cos(elevation))
		local distance = 55 + 35 * math.random()
		-- inside the venue's roof and walls: pulled in where they stand
		local hit = workspace:Raycast(from, dir * distance, params)
		if hit then
			distance = math.max(8, hit.Distance * 0.88)
		end
		local p = part(show, Enum.PartType.Ball, rgb(232, 238, 255))
		p.Transparency = 1
		local size = TUNE.starSize * (0.6 + 0.8 * math.random())
		local hue = rgb(235, 240, 255):Lerp(rgb(190, 200, 255), math.random())
		table.insert(show.stars, { part = p, home = from + dir * distance, size = size, glow = glowOn(p, hue, TUNE.starGlow), phase = math.random() * TAU })
	end
end

local function placeStars(show, camera: Camera, k: number, push: number, sun: Vector3?, now: number)
	local camPos = camera.CFrame.Position
	local toSun = sun and (sun - camPos).Unit
	for _, star in show.stars do
		local pos = star.home
		if push > 0 and toSun then
			-- bent space: a star close to the eclipse in the picture is pushed a little outward from it
			local v = pos - camPos
			local d = v.Magnitude
			local along = v.Unit:Dot(toSun)
			if along > 0.9 then
				local side = (v.Unit - toSun * along)
				if side.Magnitude > 1e-3 then
					pos += side.Unit * d * TUNE.starPush * 0.1 * push * smooth(0.9, 0.99, along)
				end
			end
		end
		local d = (pos - camPos).Magnitude
		local size = math.min(math.max(star.size * show.s, viewHeight(camera, d) * TUNE.starMinScreen), TUNE.starCap * show.s)
		local tw = 0.85 + 0.2 * math.sin(star.phase + now * 2.3)
		star.part.Size = Vector3.one * size
		star.part.CFrame = CFrame.new(pos)
		star.part.Transparency = 1 - k
		setGlow(star.glow, size * 3.4 * tw, 1 - 0.8 * k)
	end
end

local function buildMotes(show)
	show.motes = {}
	local n = math.max(8, math.floor(TUNE.motes * VFX.density() + 0.5))
	for _ = 1, n do
		local p = part(show, Enum.PartType.Ball, rgb(220, 226, 255))
		p.Transparency = 1
		local a = math.random() * TAU
		local r = (3 + 7 * math.random()) * show.s
		table.insert(show.motes, {
			part = p, glow = glowOn(p, rgb(210, 220, 255), TUNE.moteGlow),
			pos = show.home + Vector3.new(math.cos(a) * r, (0.6 + 6.5 * math.random()) * show.s, math.sin(a) * r),
			vel = Vector3.new(math.random() - 0.5, (math.random() - 0.5) * 0.4, math.random() - 0.5).Unit * TUNE.moteSpeed * show.s * (0.5 + math.random()),
			hide = 0, phase = math.random() * TAU,
		})
	end
end

local function placeMotes(show, camera: Camera, dt: number, flow: number, k: number, check: boolean)
	for _, m in show.motes do
		m.pos += m.vel * dt * flow
		-- they wander round the stage, never far
		local flat = (m.pos - show.home) * Vector3.new(1, 0, 1)
		if flat.Magnitude > 11 * show.s then
			m.vel = Vector3.new(-m.vel.X, m.vel.Y, -m.vel.Z)
		end
		if m.pos.Y < show.home.Y + 0.4 * show.s or m.pos.Y > show.home.Y + 8 * show.s then
			m.vel = Vector3.new(m.vel.X, -m.vel.Y, m.vel.Z)
		end
		if check then
			m.cover = overBody(show, m.pos, camera)
		end
		m.hide += ((m.cover and 1 or 0) - m.hide) * 0.4
		local size = TUNE.moteSize * show.s
		m.part.Size = Vector3.one * size
		m.part.CFrame = CFrame.new(m.pos)
		local a = 1 - k * (1 - m.hide)
		m.part.Transparency = a
		setGlow(m.glow, size * 4, 1 - 0.7 * (1 - a))
	end
end

-- The step -------------------------------------------------------------------------------------------------
local function finish(show)
	if show.finished then
		return
	end
	show.finished = true
	if show.bind then
		RunService:UnbindFromRenderStep(show.bind)
	end
	if show.quieted then
		quieting -= 1
		if quieting == 0 then
			VFX.quiet = quietBefore
		end
	end
	-- (cut short by an error, not ended: the move still plays, so let go of what is ours to let go of;
	-- when the move has ended, ShowDim and the ball's trail are CharacterFX's and ShowDim's again)
	local cut = show.ctx.progress() ~= nil
	if show.bloom then
		show.bloom:Destroy()
	end
	-- the grade and the muted parts ease back with the lighting rather than jump
	local grade, muted = show.grade, show.muted
	if grade or muted then
		local from = {}
		for p in muted or {} do
			from[p] = p.LocalTransparencyModifier
		end
		if grade then
			TweenService:Create(grade, TweenInfo.new(0.3), { Saturation = 0, Contrast = 0, Brightness = 0, TintColor = Color3.new(1, 1, 1) }):Play()
		end
		local t0 = os.clock()
		local connection
		connection = RunService.Heartbeat:Connect(function()
			local k = math.min(1, (os.clock() - t0) / 0.3)
			for p, v in from do
				p.LocalTransparencyModifier = v * (1 - k)
			end
			if k >= 1 then
				connection:Disconnect()
				if grade then
					grade:Destroy()
				end
			end
		end)
	end
	if cut and show.ctx.isLocal and show.dimmed and not show.released then
		ShowDim.release(0.3)
	end
	if cut and show.trailOff and show.trail and show.trail.Parent then
		show.trail.Enabled = show.trailWas
	end
	local folder = show.folder
	if folder then
		for _, p in folder:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 then
				TweenService:Create(p, TweenInfo.new(0.4), { Transparency = 1 }):Play()
			elseif p:IsA("ParticleEmitter") then
				p.Enabled = false
				p:Clear()
			elseif p:IsA("Beam") or p:IsA("Trail") then
				p.Enabled = false
			elseif p:IsA("Light") then
				p.Enabled = false
			end
		end
		task.delay(0.45, function()
			folder:Destroy()
		end)
	end
end

local function handOf(show, name: string): Vector3?
	local character = show.ctx.character
	local hand = character and (character:FindFirstChild(name) or character:FindFirstChild(name == "RightHand" and "Right Arm" or "Left Arm"))
	return hand and hand:IsA("BasePart") and hand.Position or nil
end

-- Where a planet is on its orbit at frame f (theta accumulated in step), and its aligned place.
local function orbitPosition(show, i: number, f: number, centre: Vector3, theta: number): Vector3
	local plane = planeAt(show, f, centre)
	local r = radiusAt(show, i, f)
	return plane * Vector3.new(math.cos(theta) * r, 0, math.sin(theta) * r * show.venueTune.depth)
end

local function alignedPosition(show, i: number, f: number, centre: Vector3, camera: Camera): Vector3
	local E = TUNE.eclipse
	local camPos = camera.CFrame.Position
	local toLens = camPos - centre
	local dist = toLens.Magnitude
	toLens = toLens.Unit
	local r = radiusAt(show, i, f)
	if i == 1 then
		-- the covering planet: exactly on the line from the sun to this lens
		return centre + toLens * math.min(r, dist * E.near)
	end
	-- the far ones: behind the sun, rising up and to the side in this picture: one line with it
	local share = E.farShare[i - 1] * r
	return centre - toLens * share + (camera.CFrame.RightVector * E.skew + camera.CFrame.UpVector * E.rise) * share
end

local function step(show, dt: number): boolean
	local ctx = show.ctx
	local u = ctx.progress()
	if not u then
		return false
	end
	local f = u * show.clip.duration * show.fps
	show.f = f
	local at = show.at
	local now = os.clock()
	local camera = workspace.CurrentCamera
	local ball = ctx.ball
	if not camera or not ball or not ball.Parent then
		return true
	end
	local sunPos = ball.Position
	show.sunPos = sunPos
	local sunRadius = ball.Size.X / 2
	-- the dark (performer only), from LIFT-OFF; back from the snap
	if not show.dimmed and f >= at.takeoff then
		show.dimmed = true
		if ctx.isLocal and not skipped() then
			-- slowly: full only at `sun`, by when the sun's own light is on him
			ShowDim.set(ctx.venue or "party", TUNE.dark, math.max(TUNE.dimSeconds, (at.sun - at.takeoff) / show.fps))
		end
	end
	if not show.released and f >= at.impact + TUNE.diamond.frames then
		show.released = true
		if ctx.isLocal then
			ShowDim.release(TUNE.releaseFrames / show.fps)
		end
	end
	if not show.visual then
		return true
	end
	-- the grade: follows ShowDim's level, so it lets go whenever the dark does (end, skip, reset)
	if show.grade then
		local G = TUNE.grade
		local L = math.min(1, ShowDim.level() / TUNE.dark)
		local deep = L * smooth(at.totality - 4, at.totality, f) * (1 - smooth(at.impact + 2, at.impact + TUNE.releaseFrames, f))
		show.grade.Saturation = G.saturation * L + G.totality.saturation * deep
		show.grade.Contrast = G.contrast * L
		show.grade.Brightness = G.brightness * L + G.totality.brightness * deep
		show.grade.TintColor = Color3.new(1, 1, 1):Lerp(G.tint, L):Lerp(G.totality.tint, deep)
		if show.muted and math.abs(L - (show.mutedAt or -1)) > 0.01 then
			show.mutedAt = L
			for p, k in show.muted do
				p.LocalTransparencyModifier = k * L
			end
		end
	end
	-- the ball's own streak would be a comet's tail on the sun: off from LIFT-OFF to the settle
	if show.trail and show.trail.Parent then
		local off = f >= at.takeoff and f < at.settle
		if off and not show.trailOff then
			show.trailOff, show.trailWas = true, show.trail.Enabled
			show.trail.Enabled = false
		elseif not off and show.trailOff then
			show.trailOff = false
			show.trail.Enabled = show.trailWas
		end
	end
	-- the sun's heat: 0 (his ball) to 1, cooling a step a bounce after the snap
	local heat = smooth(at.ignite, at.sun, f)
	show.cooling = f > at.impact
	show.lit = f < at.impact and smooth(at.ignite, at.ignite + 4, f) or 0
	if f > at.impact then
		-- a step cooler at each bounce: white-gold, gold, orange, his own ball
		heat = 1 - 0.34 * smooth(at.huss1 - 1, at.huss1 + 2, f) - 0.33 * smooth(at.huss2 - 1, at.huss2 + 2, f) - 0.33 * smooth(at.huss3 - 1, at.huss3 + 3, f)
	end
	show.arrival = show.arrivalAt and (1 - smooth(show.arrivalAt, show.arrivalAt + 6, f)) or 0
	-- the eclipse's cover: the disc in front from totality, sliding off on the snap
	local slide = smooth(at.impact, at.impact + TUNE.eclipse.slideFrames, f)
	local inTotality = f >= at.totality - 1 and slide < 1
	-- the disc's radius as seen at the sun's distance (this camera), never under minScreen of the picture
	local camPos = camera.CFrame.Position
	local sunDist = (sunPos - camPos).Magnitude
	local discAtSun = math.max(sunRadius * 1.1 * TUNE.eclipse.cover, math.min(viewHeight(camera, sunDist) * TUNE.eclipse.minScreen / 2, sunRadius * TUNE.eclipse.maxRadii))
	-- corona: rises at totality, holds, fades with the light coming back
	local corona = smooth(at.totality - 2, at.totality + 2, f) * (1 - smooth(at.impact + 2, at.impact + TUNE.releaseFrames, f))
	local slideEnd = at.impact + math.max(TUNE.eclipse.slideFrames, TUNE.diamond.frames)
	local covered = smooth(at.totality - 2, at.totality, f) * (1 - smooth(slideEnd - 1, slideEnd + 3, f))
	placeSun(show, f, sunPos, sunRadius, heat, covered, now)
	if show.fill and show.torso and show.torso.Parent then
		local F = TUNE.fill
		local body = show.torso.Position
		local toLens = camPos - body
		toLens = toLens.Magnitude > 0.1 and toLens.Unit or Vector3.zAxis
		aimSpot(show, show.fill, body + toLens * F.toward * show.s + Vector3.new(0, 1, 0) * show.s, 0.5, 40)
		if show.onHim then
			show.onHim.FillTransparency = 1 - TUNE.glowOnHim.opacity * math.min(1, ShowDim.level() / TUNE.dark) * (1 - smooth(at.settle, at.settle + 8, f))
		end
		show.fill.Brightness = F.brightness * (0.5 + 0.5 * ShowDim.level()) * ShowDim.boost() * (1 - smooth(at.settle, at.settle + 8, f))
	end
	if show.bloom then
		show.bloom.Enabled = heat > 0.2
	end
	if corona > 0.001 then
		placeEclipse(show, camera, sunPos, discAtSun, corona, now)
		show.eclipseShown = true
	elseif show.eclipseShown then
		placeEclipse(show, camera, sunPos, discAtSun, 0, now)
		show.eclipseShown = false
	end
	-- the planets
	local align = smooth(at.align, at.totality - 1, f) * (1 - smooth(at.impact, at.impact + 4, f))
	local speedK = 1 - 0.92 * smooth(at.align, at.totality - 2, f) * (1 - smooth(at.impact, at.impact + 3, f))
	local df = math.max(0, f - (show.lastF or f))
	show.lastF = f
	for i, planet in show.planets do
		local born = at["born" .. i]
		local launch = at["launch" .. i]
		local back = at["huss" .. i]
		if f < born then
			continue -- (built transparent; nothing to place or test until it is born)
		end
		if not planet.hang then
			-- born where the bounce hit: on the floor under the ball, risen to knee height
			planet.hang = Vector3.new(sunPos.X, show.floorY + TUNE.orb.knee * show.s, sunPos.Z)
			planet.spot = Vector3.new(sunPos.X, show.floorY + sunRadius * 0.4, sunPos.Z)
		end
		local hand = i == 1 and handOf(show, "RightHand") or i == 2 and handOf(show, "LeftHand") or nil
		local position, k, alpha, black, forced = planet.hang, 0, 0, 0, nil
		if f < launch then
			-- hanging, then gathered by the hand that sweeps it
			local risen = smooth(born, born + 4, f)
			position = planet.spot:Lerp(planet.hang, risen) + Vector3.new(0, 0.06 * show.s * math.sin(now * 2 + i), 0)
			if hand then
				local g = smooth(launch - TUNE.gatherFrames, launch, f)
				position = position:Lerp(hand, g)
				planet.lastHand = planet.handNow
				planet.handNow = hand
			end
			planet.release = position
			alpha = 1 - smooth(born, born + 2, f)
		elseif f < back then
			-- in flight to its orbit, then on it; aligned; spiralling home after the snap
			if not planet.launched then
				planet.launched = true
				local release = planet.release or position
				local vel = (planet.handNow and planet.lastHand) and (planet.handNow - planet.lastHand) or Vector3.new(0, 0.4 * show.s, 0)
				if vel.Magnitude < 0.05 * show.s then
					vel = Vector3.new(0, 0.4 * show.s, 0)
				end
				planet.p0 = release
				planet.p1 = release + vel.Unit * math.clamp(vel.Magnitude * TUNE.launchFrames * 0.6, 1.5 * show.s, 5 * show.s)
				-- the orbit picks it up where it is heading: its angle round the sun in the plane
				local plane = planeAt(show, f, sunPos)
				local local_ = plane:PointToObjectSpace(planet.p1)
				planet.theta = math.atan2(local_.Z / show.venueTune.depth, local_.X)
				planet.spiral = nil
			end
			local omega = TAU / TUNE.period[i] / show.fps
			if f > at.impact then
				-- re-entry: faster as it falls in
				planet.theta += omega * df * (1 + 3 * smooth(at.impact, back, f))
			else
				planet.theta += omega * df * speedK
			end
			local onOrbit = orbitPosition(show, i, f, sunPos, planet.theta)
			local fly = smooth(launch, launch + TUNE.launchFrames, f)
			k = smooth(launch, launch + TUNE.launchFrames, f)
			if fly < 1 then
				local t = (f - launch) / TUNE.launchFrames
				local a = planet.p0:Lerp(planet.p1, t)
				local b = planet.p1:Lerp(onOrbit, t)
				position = a:Lerp(b, fly)
			else
				position = onOrbit
			end
			-- (the covering planet holds its line until the disc has slid off, so it never drops over him)
			local held = i == 1 and smooth(at.align, at.totality - 1, f) * (1 - smooth(slideEnd, slideEnd + 4, f)) or align
			if held > 0 then
				position = position:Lerp(alignedPosition(show, i, f, sunPos, camera), held)
			end
			if i == 1 and f >= at.totality - 5 then
				-- the nearest planet turns its night side to the lens and covers the sun exactly
				black = smooth(at.totality - 5, at.totality - 1, f) * (1 - smooth(at.impact + 2, at.impact + TUNE.eclipse.slideFrames + 2, f))
				local d = (position - camPos).Magnitude
				forced = discAtSun * d / sunDist
				if slide > 0 then
					-- THE SNAP: the disc slides off, across the picture
					local dir = (camera.CFrame.RightVector * 0.8 + camera.CFrame.UpVector * 0.6).Unit
					position += dir * forced * 2 * TUNE.eclipse.slide * slide
				end
			end
			if f > at.impact then
				-- THE CHASE: released by the snap, they follow the falling sun like a comet's tail into
				-- tight orbits round it, turning in this camera's picture plane a little behind it (beside
				-- and behind him, never between the lens and him); each dives in on its own bounce
				local R = TUNE.chase
				local inK = smooth(back - R.dive, back, f)
				local phi = R.phase[i] + (f - at.impact) / show.fps * TAU * R.turns
				local cf = camera.CFrame
				local r = R.radius[i] * show.s * (1 - inK)
				local target = sunPos + (cf.RightVector * math.cos(phi) + cf.UpVector * math.sin(phi)) * r + cf.LookVector * R.behind * show.s * (1 - inK)
				planet.chase = planet.chase or position
				planet.chase = planet.chase:Lerp(target, 1 - (1 - R.follow) ^ math.max(df, 0.01))
				local from = i == 1 and slideEnd or at.impact + 1
				position = position:Lerp(planet.chase, smooth(from, from + R.catchFrames, f))
				planet.shrink = 1 - 0.6 * inK
				if inK > 0 and not planet.diving then
					planet.diving = true
					planet.trail.Transparency = NumberSequence.new({ kp(0, 0.05), kp(1, 1) })
					planet.trail.Lifetime = 0.3
				end
			end
		else
			-- taken back into the sun: a pulse of its light as it arrives
			if not planet.arrived then
				planet.arrived = true
				show.arrivalAt = f
			end
			alpha = 1
			position = sunPos
		end
		placePlanet(show, planet, position, k, alpha, camera, now, black, forced)
	end
	-- the alignment's line, from the covering planet out through the far ones
	local lineAlign = smooth(at.align + 4, at.totality, f) * (1 - smooth(at.impact - 1, at.impact + 1, f))
	local L = show.alignLine
	if lineAlign > 0.001 and show.planets[1].position and show.planets[3].position then
		local p1, p3 = show.planets[1].position, show.planets[3].position
		L.a0.WorldPosition = p1
		L.a1.WorldPosition = p3 + (p3 - p1).Unit * 2 * show.s
		L.beam.Width0, L.beam.Width1 = 0.05 * show.s, 0.05 * show.s
		L.beam.Transparency = NumberSequence.new({ kp(0, 1), kp(0.15, 1 - 0.55 * lineAlign), kp(0.85, 1 - 0.55 * lineAlign), kp(1, 1) })
		show.alignShown = true
	elseif show.alignShown then
		L.beam.Transparency = NumberSequence.new(1)
		show.alignShown = false
	end
	-- the orbit lines: while the planets are on them
	local lineK = smooth(at.launch1 + 4, at.lounge, f) * (1 - smooth(at.align, at.align + 6, f))
	local linesOn = f >= at.launch1 and f < at.align + 7
	for i = 1, linesOn and 3 or 0 do
		local plane = planeAt(show, f, sunPos)
		local onIt = f >= at["launch" .. i] + 2 and 1 or 0
		placeOrbitLine(show, i, plane, radiusAt(show, i, f), 1 - 0.7 * lineK * onIt)
	end
	-- the diamond ring: a white point at the disc's edge where the sun comes out first, for a few frames
	local Dm = TUNE.diamond
	local grow = smooth(at.impact - 0.5, at.impact + Dm.frames, f)
	local dK = smooth(at.impact - 0.5, at.impact + 0.5, f) * (1 - smooth(at.impact + Dm.frames, at.impact + Dm.frames + 3, f))
	-- (the light comes back with the grade and ShowDim letting go, the floor ring and the pulses: no
	-- light of ours floods the venue)
	if dK > 0.001 then
		local dir = (camera.CFrame.RightVector * 0.8 + camera.CFrame.UpVector * 0.6).Unit
		local point = sunPos - dir * discAtSun * 0.98 + (camPos - sunPos).Unit * sunRadius
		local d = (point - camPos).Magnitude
		local length = Dm.length * viewHeight(camera, d) / 12 * (0.25 + 0.75 * grow)
		placeFlare(show.diamond, point, camera, length, 1 - dK)
		show.diamondShown = true
	elseif show.diamondShown then
		placeFlare(show.diamond, sunPos, camera, 0.1, 1)
		show.diamondShown = false
	end
	-- the snap's spark at his fingertips
	local sK = smooth(at.impact - 0.5, at.impact, f) * (1 - smooth(at.impact + TUNE.snapSpark.frames - 1, at.impact + TUNE.snapSpark.frames + 1, f))
	if sK > 0.001 then
		local hand = handOf(show, "RightHand") or sunPos
		local at = hand + camera.CFrame.UpVector * 0.25 * show.s
		local size = math.max(TUNE.snapSpark.length * show.s, viewHeight(camera, (at - camPos).Magnitude) * TUNE.snapSpark.screen)
		placeFlare(show.spark, at, camera, size * (0.6 + 0.4 * sK), 1 - sK)
		show.sparkShown = true
	elseif show.sparkShown then
		placeFlare(show.spark, sunPos, camera, 0.1, 1)
		show.sparkShown = false
	end
	-- the space: stars from LIFT-OFF to the light's return; the motes hang through the suspended time
	local starK = smooth(at.takeoff, at.ignite, f) * (1 - smooth(at.impact + 4, at.huss2, f))
	if f >= at.takeoff and f < at.huss2 + 1 then
		placeStars(show, camera, starK, corona, sunPos, now)
	end
	local flow = 1 - 0.97 * smooth(at.takeoff, at.takeoff + 10, f) * (1 - smooth(at.impact, at.impact + 8, f))
	show.moteFrame = (show.moteFrame or 0) + 1
	local moteK = smooth(0, 4, f) * (1 - smooth(at.huss3, at.settle + 8, f))
	placeMotes(show, camera, dt, flow, moteK, show.moteFrame % 3 == 0)
	return true
end

-- Starts the move's effects as its clip starts (Moves: begin). ctx is CharacterFX's.
function SolarFX.begin(ctx)
	local clip = ctx.clip
	if not clip then
		return
	end
	local show = { ctx = ctx, clip = clip, fps = clip.fps, f = 0, s = ctx.reach or 1 }
	ctx.solar = show
	if DevFlags.galaxyCameraOnly then
		-- Camera only: every effect in the game is off for the move (VFX.quiet), sounds stay.
		if quieting == 0 then
			quietBefore = VFX.quiet
		end
		quieting += 1
		show.quieted = true
		VFX.quiet = true
	end
	-- (a client far from the performer draws none of it: its size floors would make it huge)
	show.visual = not (DevFlags.galaxyCameraOnly or VFX.quiet) and (ctx.isLocal or (ctx.cameraDistance or 0) <= TUNE.farLimit)
	show.at = {}
	for name, frame in EVENT_FRAMES do
		local seconds = clip:eventTime(name)
		show.at[name] = seconds and seconds * clip.fps or frame
	end
	show.floorY = ctx.ground.Y
	show.home = ctx.ground
	show.venueTune = TUNE.venues[ctx.venue or ""] or TUNE.venues.default
	show.bodyRay = RaycastParams.new()
	show.bodyRay.FilterType = Enum.RaycastFilterType.Include
	show.bodyRay.FilterDescendantsInstances = ctx.character and { ctx.character } or {}
	local built, why = pcall(function()
		if show.visual then
			local folder = Instance.new("Folder")
			folder.Name = "SolarFX"
			folder.Parent = VFX.folder()
			show.folder = folder
			buildSun(show)
			show.planets = { buildPlanet(show, 1), buildPlanet(show, 2), buildPlanet(show, 3) }
			buildOrbitLines(show)
			buildEclipse(show)
			show.diamond = newFlare(show, TUNE.diamond.color, TUNE.diamond.glow)
			show.spark = newFlare(show, Color3.new(1, 1, 1), TUNE.snapSpark.glow)
			placeFlare(show.diamond, show.home, workspace.CurrentCamera, 0.1, 1)
			placeFlare(show.spark, show.home, workspace.CurrentCamera, 0.1, 1)
			buildStars(show)
			buildMotes(show)
			show.torso = ctx.character and (ctx.character:FindFirstChild("UpperTorso") or ctx.character:FindFirstChild("Torso"))
			if ctx.isLocal then
				show.fill = newSpot(show, TUNE.fill.color)
				if ctx.character then
					local h = Instance.new("Highlight")
					h.Name = "SolarFill"
					h.Adornee = ctx.character
					h.DepthMode = Enum.HighlightDepthMode.Occluded
					h.FillColor = TUNE.glowOnHim.color
					h.FillTransparency = 1
					h.OutlineTransparency = 1
					h.Parent = show.folder
					show.onHim = h
				end
			end
			if ctx.isLocal then
				local grade = Instance.new("ColorCorrectionEffect")
				grade.Name = "SolarGrade"
				grade.Parent = game:GetService("Lighting")
				show.grade = grade
				if not game:GetService("Lighting"):FindFirstChildOfClass("BloomEffect") then
					local bloom = Instance.new("BloomEffect")
					bloom.Name = "SolarBloom"
					for key, value in TUNE.sun.bloom do
						bloom[key] = value
					end
					bloom.Enabled = false
					bloom.Parent = game:GetService("Lighting")
					show.bloom = bloom
				end
				local world = workspace:FindFirstChild("World")
				show.muted = {}
				for _, p in world and world:GetDescendants() or {} do
					local k = p:IsA("BasePart") and TUNE.mute[p.Name]
					if k and (p.Position - ctx.ground).Magnitude < 160 then
						show.muted[p] = k
					end
				end
				local CollectionService = game:GetService("CollectionService")
				for tag, k in TUNE.muteTags do
					for _, p in CollectionService:GetTagged(tag) do
						if p:IsA("BasePart") and (p.Position - ctx.ground).Magnitude < 160 then
							show.muted[p] = k
						end
					end
				end
			end
			-- the ball's own streak would be a comet's tail on the sun: off for the move
			local ball = ctx.ball
			show.trail = ball and ball:FindFirstChildOfClass("Trail")
		end
	end)
	if not built then
		warn("[SolarFX] " .. tostring(why))
		finish(show)
		return
	end
	count += 1
	show.bind = "SolarFX" .. count
	-- After CharacterFX has placed the ball (Character + 1) and the cinematic its camera.
	RunService:BindToRenderStep(show.bind, Enum.RenderPriority.Character.Value + 5, function(dt)
		if show.finished then
			return
		end
		local ok, alive = pcall(step, show, dt)
		if not ok then
			warn("[SolarFX] " .. tostring(alive))
			finish(show)
		elseif not alive then
			finish(show)
		end
	end)
end

local function showOf(ctx)
	local show = ctx.solar
	return show and not show.finished and show or nil
end

local function bounceAt(ctx)
	local ball = ctx.ball
	if ball and ball.Parent then
		ctx.bounce(Vector3.new(ball.Position.X, ctx.ground.Y, ball.Position.Z))
	end
end

local function born(n: number)
	return function(ctx)
		bounceAt(ctx)
		play(ctx, "ding", 0.45, 1.0 * 1.12 ^ (2 * (n - 1)))
	end
end

local function launch(n: number)
	return function(ctx)
		play(ctx, "whoosh", 0.3, 0.7 + 0.1 * n)
		play(ctx, "ding", 0.3, 1.5 + 0.2 * n)
	end
end

local function home(n: number)
	return function(ctx)
		bounceAt(ctx)
		play(ctx, "chime", 0.35, 0.9 - 0.12 * (n - 1))
		if n == 1 then
			play(ctx, "sub", 0.7, 0.9) -- the blazing sun hits the stage
		end
		local show = showOf(ctx)
		local ball = ctx.ball
		if show and show.visual and ball and ball.Parent then
			local spot = Vector3.new(ball.Position.X, ctx.ground.Y + 0.25, ball.Position.Z)
			VFX.ring(spot, TUNE.planets[n].glow, ball.Size.X, ball.Size.X + 5 * show.s, 0.4, 0.12)
			if n == 1 then
				-- the blazing sun's first hit: a pale ring of light runs out along the floor
				VFX.ring(spot, rgb(255, 240, 215), ball.Size.X, 70 * show.s, 0.9, 0.1)
			end
		end
	end
end

SolarFX.events = {
	born1 = born(1),
	born2 = born(2),
	born3 = born(3),
	takeoff = function(ctx)
		-- time hangs: the venue's music steps back for the performer (its volume only)
		if ctx.isLocal then
			local show = showOf(ctx)
			local at = show and show.at
			local seconds = at and (at.impact - at.takeoff) / show.fps or 3
			Audio.musicDip(ctx.venue or "party", 0.35, seconds, "solar")
		end
		play(ctx, "shimmer", 0.35, 0.7)
	end,
	ignite = function(ctx)
		play(ctx, "sub", 0.55, 0.6)
		play(ctx, "chime", 0.4, 0.45)
	end,
	sun = function(ctx)
		play(ctx, "shimmer", 0.3, 0.55)
	end,
	launch1 = launch(1),
	launch2 = launch(2),
	launch3 = launch(3),
	align = function(ctx)
		if ctx.isLocal then
			local show = showOf(ctx)
			local at = show and show.at
			local seconds = at and (at.impact - at.align) / show.fps or 0.8
			Audio.musicDip(ctx.venue or "party", 0.08, seconds, "solar")
		end
	end,
	totality = function(ctx)
		play(ctx, "chime", 0.2, 0.35)
	end,
	impact = function(ctx)
		-- THE SNAP: a dry click, then the diamond ring and the crowd
		play(ctx, "click", 0.9, 0.75)
		play(ctx, "punch", 0.25, 2.2)
		task.delay(2 / 30, function()
			play(ctx, "shimmer", 0.6, 1.1)
			play(ctx, "chime", 0.5, 1.2)
			cue(ctx, "erupt", 0.7)
		end)
	end,
	huss1 = home(1),
	huss2 = home(2),
	huss3 = home(3),
	settle = function(ctx)
		ctx.slap()
	end,
}

-- The ring the crowd reacts to: from under him at the snap.
function SolarFX.wave(_clip)
	return { right = 0, back = 0, speed = 34 }
end

return SolarFX
