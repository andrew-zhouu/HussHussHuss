-- GALAXY DRIBBLE, move 7 (the GalaxyDribble clip, a pilot: Moves.luau), its effects and sound, in the
-- shape of MeteorFX: begin(ctx) as the clip starts, events (handlers by the clip's event names),
-- wave(clip) (the ring the crowd reacts to). Everything hangs off the clip's own timeline
-- (assets/blender/animations/galaxy_dribble.py): its events, its frames and where the ball really is.
--
-- One family, STARS, the lead's brief (review/showoff-advanced/production/BRIEF_GALAXY.md):
--   THREE STARS  star1-3      a star is born where the ball hits the floor: a ring of dust closing on
--                             the point, a flare, then a small steady point with a four-pointed glint;
--                             the venue's lights go down a step per bounce (ShowDim, his own picture)
--   THE STOP     stop         the stars hold their breath (their twinkle stops); the ball's streak ends
--   THE SWING    grab-release the three stars lift off the floor and circle the still ball
--   THE THROW    release-throw they wind into the ball as it comes away with him
--   FIRST LIGHT  impact       the stage becomes the galaxy: two arms of overbright star points, one and a
--                             half turns each inside the rim, unroll flat along the floor round a warm
--                             core, a faint scatter past the rim; the dark holds to 118, then the lights
--                             come back slowly with a violet tint
--   ORION'S BELT huss1-3      a star at each pound, three in a row
-- Sound (Audio's own sounds only): a rising note per bounce, silence at the stop, a deep note and a
-- bloom on FIRST LIGHT, the pounds' dry bounces (the HUSS chant is CharacterFX's, on huss1-3).
--
-- Rules: nothing stands between the lens and him (a star in front of his body for the camera of the
-- client drawing it is hidden while it is), no full-frame flash or wash, Reduce Effects keeps the
-- shapes and thins the points (VFX.density), DevFlags.galaxyCameraOnly leaves out every picture made
-- here (and the shared ones: VFX.quiet), sounds stay. Whatever ends the move (its end, a skip, a
-- reset) ends the effects: the step sees ctx.progress() go nil.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local DevFlags = require(ReplicatedStorage.Shared.DevFlags)
local Audio = require(script.Parent.Audio)
local ShowDim = require(script.Parent.ShowDim)
local VFX = require(script.Parent.VFX)

local GalaxyFX = {}

local TAU = math.pi * 2
local kp = NumberSequenceKeypoint.new

local STAR = Color3.fromRGB(235, 242, 255)
local BLUE = Color3.fromRGB(170, 205, 255)
local DUST = Color3.fromRGB(205, 200, 215)
local WARM = Color3.fromRGB(255, 214, 140)
local VIOLET = Color3.fromRGB(232, 220, 255)

-- What the clip's events are when a clip lacks one (galaxy_dribble.py's frames, 30 a second).
local EVENT_FRAMES = { takeoff = 10, star1 = 14, star2 = 25, star3 = 38, stop = 46, grab = 63, swing = 67, handstand = 90,
	release = 97, land = 100, throw = 103, impact = 105, catch = 120, huss1 = 124, huss2 = 136, huss3 = 148 }

local SPIRAL_POINTS = 45 -- per arm, inside the stage
local SPIRAL_TURNS = 1.5
local RIM_IN, RIM_OUT = 1.5, 11.5 -- studs from the stage's centre (the stage's rim is at 12)
local SCATTER = 10 -- fainter points per arm past the rim
local OVERBRIGHT = 5 -- the stars' glow, times a normal light (LightInfluence 0)
local MIN_SCREEN = 0.011 -- a point is never smaller than this share of the picture's height
local STAGE_RADIUS = 12 -- WorldSpec: both venues' show-off stages -- a point is never smaller than this share of the picture's height

local quieting, quietBefore = 0, false
local SUN = 4.5 -- the still ball's light
local DIM_BACK, DIM_FULL = 118, 150 -- frames: the venue's lights come back over these

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function loudness(ctx): number
	return ctx.isLocal and 1 or math.clamp(1 - (ctx.cameraDistance or 0) / 140, 0, 1)
end

local function sound(ctx, name: string, volume: number, pitch: number?)
	local level = loudness(ctx) * volume
	if level > 0.03 then
		Audio.play(name, { volume = level, pitch = pitch })
	end
end

local function keep(show, instance)
	table.insert(show.parts, instance)
	return instance
end

local function ghost(show, size: Vector3, cframe: CFrame, color: Color3): BasePart
	local part = VFX.ghostPart(size, cframe, color)
	part.Name = "GalaxyFX"
	return keep(show, part)
end

-- The floor under a point (the venue's own, past the stage's edge too), or the stage's height.
local function floorUnder(show, p: Vector3): number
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
	-- On the stage itself its top is the floor: the stage's own parts may not take a raycast (CanQuery
	-- off), and a ray would find the lawn under it and bury the points.
	if (Vector3.new(p.X, 0, p.Z) - Vector3.new(show.ctx.ground.X, 0, show.ctx.ground.Z)).Magnitude < STAGE_RADIUS * 1.02 then
		return show.floorY
	end
	local hit = workspace:Raycast(Vector3.new(p.X, show.floorY + 6, p.Z), Vector3.new(0, -14, 0), params)
	return hit and math.max(hit.Position.Y, show.floorY - 3) or show.floorY
end

-- An overbright glow on a part: one particle that lives as long as the part, the four-pointed sparkle
-- texture facing the lens at OVERBRIGHT x a normal light, so it survives the performer's darkened
-- picture (ShowDim). Its Size can be changed while it lives.
local function glowOn(part: BasePart, size: number, color: Color3, brightness: number?): ParticleEmitter
	local a = Instance.new("Attachment")
	a.Parent = part
	local e = Instance.new("ParticleEmitter")
	e.Texture = VFX.TEXTURES.spark
	e.Enabled = false
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Brightness = brightness or OVERBRIGHT
	e.LockedToPart = true
	e.Speed = NumberRange.new(0)
	e.Lifetime = NumberRange.new(30)
	e.Rotation = NumberRange.new(0)
	e.Size = NumberSequence.new(size)
	e.Transparency = NumberSequence.new(0)
	e.Color = ColorSequence.new(color)
	e.ZOffset = 0.3
	e.Parent = a
	e:Emit(1)
	return e
end

-- A star: a small round core and a four-pointed glint (two thin bars that face the lens).
local function newStar(show, position: Vector3, size: number)
	local s = show.s
	local core = ghost(show, Vector3.one * size * s, CFrame.new(position), STAR)
	core.Shape = Enum.PartType.Ball
	local bars = {}
	for _ = 1, 2 do
		local bar = ghost(show, Vector3.new(size * 4.2 * s, size * 0.16 * s, size * 0.16 * s), CFrame.new(position), STAR)
		bar.Transparency = 0.15
		table.insert(bars, bar)
	end
	local light = Instance.new("PointLight")
	light.Color = BLUE
	light.Range = 5 * s
	light.Brightness = 0
	light.Shadows = false
	light.Parent = core
	local glow = glowOn(core, size * 3.2 * s, STAR)
	local star = { glow = glow, core = core, bars = bars, light = light, pos = position, home = position, size = size,
		phase = math.random() * TAU, flare = 0 }
	table.insert(show.stars, star)
	return star
end

local function placeStar(show, star, camera: Camera?, twinkle: number)
	local s = show.s
	local k = 1 + 3 * star.flare
	local glint = (0.8 + 0.35 * math.sin(star.phase + twinkle * 7)) * k
	star.core.Size = Vector3.one * star.size * s * (1 + 2.5 * star.flare)
	star.core.CFrame = CFrame.new(star.pos)
	local look = camera and CFrame.lookAt(star.pos, camera.CFrame.Position) or CFrame.new(star.pos)
	star.bars[1].Size = Vector3.new(star.size * 4.2 * s * glint, star.size * 0.16 * s, star.size * 0.16 * s)
	star.bars[2].Size = star.bars[1].Size
	star.bars[1].CFrame = look * CFrame.Angles(0, 0, math.rad(45))
	star.bars[2].CFrame = look * CFrame.Angles(0, 0, math.rad(-45))
	star.light.Brightness = (0.8 + 6 * star.flare) * ShowDim.boost()
	-- Never between the lens and him: hidden while his body is right behind it for this camera.
	local hidden = false
	if camera and show.ctx.character then
		local away = star.pos - camera.CFrame.Position
		if away.Magnitude > 0.1 then
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = { show.ctx.character }
			hidden = workspace:Raycast(star.pos, away.Unit * 14 * s, params) ~= nil
		end
	end
	star.core.Transparency = hidden and 1 or 0
	star.glow.Size = NumberSequence.new(star.size * s * 3.2 * (1 + 1.5 * star.flare))
	star.glow.Transparency = NumberSequence.new(hidden and 1 or 0)
	star.bars[1].Transparency = hidden and 1 or 0.15
	star.bars[2].Transparency = hidden and 1 or 0.15
end

-- A ring of dust closing on a point on the floor (the engine's shockwave texture, one flat particle).
local function closingRing(show, position: Vector3)
	local s = show.s
	local holder = VFX.ghostPart(Vector3.new(0.2, 0.2, 0.2), CFrame.new(position), DUST)
	holder.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/explosion01_shockwave_main.dds"
	e.Enabled = false
	e.LightEmission = 0.4
	e.LightInfluence = 0.2
	e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	e.EmissionDirection = Enum.NormalId.Top
	e.Speed = NumberRange.new(0.01)
	e.Lifetime = NumberRange.new(0.12)
	e.Brightness = 2
	e.Size = NumberSequence.new({ kp(0, 6 * s), kp(1, 0.4 * s) })
	e.Transparency = NumberSequence.new({ kp(0, 0.35), kp(0.75, 0.1), kp(1, 1) })
	e.Color = ColorSequence.new(DUST, STAR)
	e.Parent = holder
	e:Emit(1)
	Debris:AddItem(holder, 0.4)
end

-- A star is born where the ball hit the floor (and the ball's bounce sounds there).
local function starAt(show, ctx, size: number)
	local ball = ctx.ball
	if not ball or not ball.Parent then
		return nil
	end
	local floorY = show and show.floorY or ctx.ground.Y
	local spot = Vector3.new(ball.Position.X, floorY, ball.Position.Z)
	ctx.bounce(spot)
	if not show or not show.visual then
		return nil
	end
	closingRing(show, spot + Vector3.new(0, 0.08, 0))
	local star = newStar(show, spot + Vector3.new(0, 0.22 * show.s, 0), size)
	star.flareAt = show.f + 3 -- the dust closes in three frames, then the flare (two), then the point
	return star
end

-- FIRST LIGHT: two arms of points unrolling along the floor from the contact point.
local function firstLight(show, ctx)
	-- The stage is the galaxy: two arms of about one and a half turns each, from radius RIM_IN to RIM_OUT
	-- round the stage's centre (he lands at its edge), closer together near the core, the arms
	-- separated by dark lanes, and a thin, fainter scatter past the rim. Stage units: the stage does not
	-- grow with him. The throw's contact point gets its own flare and dust ring.
	local ball = ctx.ball
	local contact = ball and Vector3.new(ball.Position.X, show.floorY, ball.Position.Z) or show.slam
	local center = Vector3.new(ctx.ground.X, show.floorY, ctx.ground.Z)
	local s = show.s
	closingRing(show, contact + Vector3.new(0, 0.08, 0))
	show.core = ghost(show, Vector3.one * 0.9 * s, CFrame.new(center + Vector3.new(0, 0.3 * s, 0)), WARM)
	show.core.Shape = Enum.PartType.Ball
	local light = Instance.new("PointLight")
	light.Color = WARM
	light.Range = 18 * s
	light.Brightness = 3
	light.Shadows = false
	light.Parent = show.core
	show.coreLight = light
	show.coreBorn = os.clock()
	glowOn(show.core, 2.4 * s, WARM)
	local count = math.max(20, math.floor(SPIRAL_POINTS * VFX.density() + 0.5))
	local turns = SPIRAL_TURNS * TAU
	local pitch = math.log(RIM_OUT / RIM_IN) / turns
	-- the arms start pointing away from the lens, so the first points never lie between him and it
	local camera = workspace.CurrentCamera
	local toLens = camera and (camera.CFrame.Position - center) * Vector3.new(1, 0, 1) or Vector3.new(0, 0, 1)
	local a0 = math.atan2(-toLens.Z, -toLens.X)
	show.points = {}
	for arm = 0, 1 do
		for i = 1, count do
			local u = (i - 1) / (count - 1)
			local theta = turns * u
			local r = RIM_IN * math.exp(pitch * theta)
			local a = a0 + arm * math.pi + theta
			local jitter = (math.random() - 0.5) * 0.12 * r / RIM_OUT
			local p = center + Vector3.new(math.cos(a) * (r + jitter), 0, math.sin(a) * (r + jitter))
			p = Vector3.new(p.X, show.floorY + 0.18 * s, p.Z)
			local size = (0.34 - 0.12 * u + (math.random() - 0.5) * 0.05) * s
			table.insert(show.points, { pos = p, size = size, at = 12 / 30 * u ^ 0.85, phase = math.random() * TAU })
		end
		-- the faint scatter past the rim, along the arm's continuation
		for i = 1, math.floor(SCATTER * VFX.density() + 0.5) do
			local theta = turns + (i + math.random()) * 0.35
			local r = RIM_IN * math.exp(pitch * theta) * (1 + (math.random() - 0.5) * 0.15)
			local a = a0 + arm * math.pi + theta
			local p = center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			p = Vector3.new(p.X, floorUnder(show, p) + 0.18 * s, p.Z)
			table.insert(show.points, { pos = p, size = 0.2 * s, at = 12 / 30 + i * 0.03, phase = math.random() * TAU, faint = true })
		end
	end
	show.lightAt = os.clock()
end

local function stepPoints(show, now: number)
	if not show.points then
		return
	end
	local age = now - show.lightAt
	for _, point in show.points do
		if not point.part and age >= point.at then
			local part = ghost(show, Vector3.one * point.size, CFrame.new(point.pos), STAR)
			part.Shape = Enum.PartType.Ball
			part.Color = STAR:Lerp(BLUE, 0.35 + 0.3 * math.sin(point.phase))
			point.part, point.t0 = part, now
			-- an overbright glow round each point, so it stays the brightest thing with the exposure down
			point.glow = glowOn(part, point.size * 3, part.Color, point.faint and 1.6 or nil)
			if point.glint then
				point.bars = {}
				for _ = 1, 2 do
					table.insert(point.bars, ghost(show, Vector3.new(point.size * 4, point.size * 0.14, point.size * 0.14), CFrame.new(point.pos), STAR))
				end
			end
		end
		if point.part then
			local a = now - point.t0
			local pop = 1 + 0.8 * (1 - smooth(0, 0.1, a))
			local tw = 0.8 + 0.25 * math.sin(point.phase + now * 4)
			-- small, but never smaller on screen than MIN_SCREEN of the picture's height: readable at 40 studs
			local camera = workspace.CurrentCamera
			local floor = 0
			if camera then
				local d = (camera.CFrame.Position - point.pos).Magnitude
				floor = d * 2 * math.tan(math.rad(camera.FieldOfView) / 2) * MIN_SCREEN
			end
			point.part.Size = Vector3.one * math.max(point.size, floor) * pop * tw
			point.glow.Size = NumberSequence.new(point.part.Size.X * 3.2)
			if point.bars then
				local camera = workspace.CurrentCamera
				local look = camera and CFrame.lookAt(point.pos, camera.CFrame.Position) or CFrame.new(point.pos)
				local length = math.max(point.size, floor) * 4 * pop * tw
				for j, bar in point.bars do
					bar.Size = Vector3.new(length, length * 0.035, length * 0.035)
					bar.CFrame = look * CFrame.Angles(0, 0, math.rad(j == 1 and 45 or -45))
				end
			end
		end
	end
	if show.core then
		local a = now - show.coreBorn
		show.core.Size = Vector3.one * (0.9 - 0.5 * smooth(0, 1.0, a)) * show.s
		show.core.Color = WARM:Lerp(STAR, smooth(0.4, 1.4, a))
		show.coreLight.Brightness = (3 - 1.8 * smooth(0, 1.2, a)) * ShowDim.boost()
	end
end

local function finish(show)
	if show.finished then
		return
	end
	show.finished = true
	if show.connection then
		show.connection:Disconnect()
	end
	if show.quieted then
		quieting -= 1
		if quieting == 0 then
			VFX.quiet = quietBefore
		end
	end
	if show.graded then
		VFX.grade(0, 0, 0, 0.6)
	end
	if show.trail and show.trail.Parent then
		show.trail.Enabled = show.trailWas
	end
	-- Everything fades for a moment, then goes.
	local parts = show.parts
	for _, part in parts do
		if part:IsA("BasePart") then
			TweenService:Create(part, TweenInfo.new(0.6), { Transparency = 1 }):Play()
		end
	end
	task.delay(0.7, function()
		for _, part in parts do
			part:Destroy()
		end
	end)
end

local function step(show)
	local ctx = show.ctx
	local u = ctx.progress()
	if not u then
		finish(show)
		return
	end
	local f = u * show.clip.duration * show.fps
	show.f = f
	local at = show.at
	local now = os.clock()
	local camera = workspace.CurrentCamera
	local ball = ctx.ball
	-- from the stop the stars hold their breath: their twinkle stops where it is
	if f >= at.stop and not show.heldAt then
		show.heldAt = now
	end
	local breath = show.heldAt and (f < at.impact) and show.heldAt or now
	local still = show.still
	for i, star in show.stars do
		if star.flareAt then
			star.flare = (f >= star.flareAt and f < star.flareAt + 3) and 1 or math.max(0, star.flare - 0.2)
		end
		if star.orbit and still and not star.gone then
			-- THE SWING: up off the floor and round the ball; THE THROW: wound into the ball
			local rise = smooth(at.grab, at.swing + 3, f)
			local wind = smooth(at.release, at.throw - 1, f)
			local spin = (f - at.grab) / 30 * TAU * 0.6 + (i - 1) * TAU / 3
			local r = 2.4 * show.s * (1 - wind)
			local centre = still:Lerp(ball and ball.Position or still, wind)
			local orbit = centre + Vector3.new(math.cos(spin) * r, 0.4 * show.s * math.sin(spin * 2), math.sin(spin) * r)
			star.pos = star.home:Lerp(orbit, rise)
			if f >= at.throw - 0.5 then
				star.gone = true
				star.core.Transparency, star.bars[1].Transparency, star.bars[2].Transparency = 1, 1, 1
				star.light.Brightness = 0
				star.glow:Clear()
			end
		end
		if not star.gone then
			placeStar(show, star, camera, breath)
		end
	end
	stepPoints(show, now)
	-- the ball's sun: its own light, raised with the exposure ShowDim takes down (ShowDim's header)
	if show.sun and not show.sunOff then
		show.sun.Brightness = SUN * math.min(1, (now - show.sunAt) / 0.25) * ShowDim.boost()
	end
	-- the dark holds through FIRST LIGHT; the venue comes back slowly from DIM_BACK, fully before the last pound
	if f >= DIM_BACK and not show.released then
		show.released = true
		if ctx.isLocal then
			ShowDim.release((DIM_FULL - DIM_BACK) / show.fps)
		end
	end
end

-- Starts the move's effects as its clip starts (Moves: begin). ctx is CharacterFX's.
function GalaxyFX.begin(ctx)
	local clip = ctx.clip
	if not clip then
		return
	end
	local show = { ctx = ctx, clip = clip, parts = {}, stars = {}, fps = clip.fps, f = 0 }
	ctx.galaxy = show
	if DevFlags.galaxyCameraOnly then
		-- Camera only: every effect in the game is off for the move (VFX.quiet), sounds stay.
		if quieting == 0 then
			quietBefore = VFX.quiet
		end
		quieting += 1
		show.quieted = true
		VFX.quiet = true
	end
	show.visual = not (DevFlags.galaxyCameraOnly or VFX.quiet)
	show.s = ctx.reach or 1
	show.at = {}
	for name, frame in EVENT_FRAMES do
		local seconds = clip:eventTime(name)
		show.at[name] = seconds and seconds * clip.fps or frame
	end
	show.floorY = ctx.ground.Y
	show.slam = ctx.ground
	show.connection = RunService.Heartbeat:Connect(function()
		step(show)
	end)
end

local function showOf(ctx)
	local show = ctx.galaxy
	return show and not show.finished and show or nil
end

local function dim(ctx, level: number, seconds: number)
	if ctx.isLocal then
		ShowDim.set(ctx.venue or "party", level, seconds)
	end
end

-- A star per bounce: the bounce, a rising note, the lights a step down.
local function bounceStar(ctx, n: number)
	sound(ctx, "ding", 0.55, 0.84 * 1.12 ^ (2 * (n - 1)))
	dim(ctx, 0.3 + 0.233 * n, 0.25)
	starAt(showOf(ctx), ctx, 0.3)
end

local function beltStar(ctx)
	starAt(showOf(ctx), ctx, 0.36)
end

GalaxyFX.events = {
	takeoff = function(ctx)
		dim(ctx, 0.3, 0.35) -- LIGHTS DOWN: his hand presses the venue down a first step
	end,
	star1 = function(ctx)
		bounceStar(ctx, 1)
	end,
	star2 = function(ctx)
		bounceStar(ctx, 2)
	end,
	star3 = function(ctx)
		bounceStar(ctx, 3)
	end,
	stop = function(ctx)
		-- THE STOP: the ball and its streak end on the same frame; the stars hold their breath. The
		-- still ball is the sun of the move: a warm light of its own on him as he goes round it, until
		-- the throw. Its glow sits behind the ball (ZOffset), never over it.
		local show = showOf(ctx)
		local ball = ctx.ball
		if show and ball then
			show.still = ball.Position
			if show.visual then
				local holder = keep(show, Instance.new("Attachment"))
				holder.Name = "GalaxySun"
				holder.Parent = ball
				local light = Instance.new("PointLight")
				light.Color = WARM
				light.Range = 16 * show.s
				light.Brightness = 0
				light.Shadows = false
				light.Parent = holder
				show.sunAt = os.clock() -- its Brightness is set every frame (step), times ShowDim.boost()
				local glow = Instance.new("ParticleEmitter")
				glow.Texture = VFX.TEXTURES.smoke
				glow.LightEmission = 1
				glow.LightInfluence = 0
				glow.Rate = 10
				glow.LockedToPart = true
				glow.Speed = NumberRange.new(0)
				glow.Lifetime = NumberRange.new(0.5, 0.7)
				glow.Size = NumberSequence.new(2.6 * show.s, 3.2 * show.s)
				glow.Transparency = NumberSequence.new({ kp(0, 1), kp(0.3, 0.72), kp(1, 1) })
				glow.Color = ColorSequence.new(WARM)
				glow.ZOffset = -2
				glow.Parent = holder
				show.sun, show.sunGlow = light, glow
			end
			local trail = ball:FindFirstChildOfClass("Trail")
			if trail then
				show.trail, show.trailWas = trail, trail.Enabled
				trail.Enabled = false
			end
		end
	end,
	grab = function(ctx)
		sound(ctx, "punch", 0.25, 1.3)
		local show = showOf(ctx)
		if show then
			for _, s in show.stars do
				s.orbit = true
			end
		end
	end,
	release = function(ctx)
		sound(ctx, "whoosh", 0.5, 0.75)
		local show = showOf(ctx)
		if show and show.trail and show.trail.Parent then
			show.trail.Enabled = show.trailWas
		end
	end,
	throw = function(ctx)
		sound(ctx, "whoosh", 0.7, 0.9)
		local show = showOf(ctx)
		if show and show.sun then
			show.sunOff = true
			TweenService:Create(show.sun, TweenInfo.new(0.12), { Brightness = 0 }):Play()
			show.sunGlow.Enabled = false
		end
	end,
	impact = function(ctx)
		-- FIRST LIGHT: one deep note and a bloom; the lights come back slowly, a little violet
		sound(ctx, "sub", 0.9, 0.85)
		sound(ctx, "chime", 0.6, 0.62)
		sound(ctx, "shimmer", 0.5, 0.8)
		local ball = ctx.ball
		if ball then
			ctx.bounce(Vector3.new(ball.Position.X, ctx.ground.Y, ball.Position.Z))
		end
		local show = showOf(ctx)
		if show and show.visual then
			firstLight(show, ctx)
			if ctx.isLocal then
				VFX.grade(0.04, 0.05, 0, 2.2, VIOLET)
				show.graded = true
			end
		end
	end,
	huss1 = beltStar,
	huss2 = beltStar,
	huss3 = beltStar,
}

-- The ring the crowd reacts to: from the throw's contact point.
function GalaxyFX.wave(clip)
	if not clip or not clip.ball then
		return nil
	end
	local at = clip:eventTime("impact")
	if not at then
		return nil
	end
	local p = clip.ball.pos[math.clamp(math.floor(at * clip.fps + 0.5) + 1, 1, clip.frames)]
	return { right = p.X, back = p.Z, speed = 30 }
end

return GalaxyFX
