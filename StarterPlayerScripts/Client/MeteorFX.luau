-- METEOR DUNK, move 6 (the MeteorDunk clip; DevFlags.meteorDunkLegacy rolls it back), its effects
-- and sound. They play on every client that sees the move: for the performer through the move's
-- own camera, for anyone else through their own; whatever has a side facing the lens reads the
-- camera of the client drawing it.
-- Everything here hangs off the clip's own timeline (assets/blender/animations/meteor_dunk.py):
-- its events, its frame times and where the body actually is. What each effect is for and when is
-- the lead's sheet (review/showoff-advanced/meteor/FX_AUDIO.md) with the ring's accents and the
-- heavy impact of DESIGN_V4.md (4a, 4b).
--
-- One family, FIRE on the BALL, in nine states:
--   1 EMBER      frames 2-33      the ball's light warms, a few sparks rise from it
--   2 GATHER     15-30            a ring of light closes on his feet, embers slide in, the floor glows
--   3 LAUNCH     `takeoff`        a ring out along the floor, a skirt of dust, a scorch mark, a streak
--                                 up from his feet; the stage's shaft and the moving lights go out
--   4 RING UP    his pelvis crossing the ring's plane going up: the party's ring of fire is born,
--                OVERTIME's gold ring flares in a chase; a ripple in its plane
--   5 IGNITE     58-68 (`ignite`) a white point, then a flame round the ball; its light on him
--   6 METEOR     `dive`-`impact`  a tail behind his feet, streaks off his shoulders, smoke on his
--                                 path, a bow shock ahead of the ball, a pool of light where it lands
--   7 RING DOWN  his pelvis crossing it coming down: the party's ring is pulled into his wake,
--                OVERTIME's flares white; a ripple
--   8 IMPACT     `impact`         flash, shockwave, crown of fire, crater, cracks, plates, debris
--   9 AFTERMATH  93-156           the crater cools, embers; `huss1` the pound, `huss2` the breath
--                                 that puts the fire out
--
-- Rules (FX_AUDIO): nothing stands between the lens and him (an effect with a side facing the lens
-- takes the lens from the real camera at that moment), no full-frame wash (the shared impact() of
-- Moves is not used), and Reduce Effects keeps the shapes and thins the particles (VFX.density).
-- Every sound is one the game already has. DevFlags.meteorCameraOnly leaves out every picture
-- made here (the sounds stay): the body, the ball, the camera and the venue alone.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local DevFlags = require(ReplicatedStorage.Shared.DevFlags)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local VFX = require(script.Parent.VFX)

local MeteorFX = {}

-- The venue's own lights (WorldFX), handed over by ShowOffController. The animation lab has no
-- venue, and then they are left alone.
MeteorFX.world = nil :: any

-- Moves' own helpers (sound, signature, felt, floorAt): Moves hands them over (MeteorFX.use).
local helpers = nil :: any

-- Camera-only moves playing now, and VFX.quiet as it was before the first of them.
local quieting, quietBefore = 0, false

function MeteorFX.use(given)
	helpers = given
end

local TAU = math.pi * 2
local kp = NumberSequenceKeypoint.new
local ckp = ColorSequenceKeypoint.new

-- The sheet's palette.
local WHITE_HOT = Color3.fromRGB(255, 244, 214)
local FLAME = Color3.fromRGB(255, 196, 84)
local ORANGE = Color3.fromRGB(255, 110, 40)
local EMBER = Color3.fromRGB(214, 52, 18)
local SMOKE = Color3.fromRGB(38, 34, 40)
local GOLD = Color3.fromRGB(255, 211, 77)
local WHITE_GOLD = Color3.fromRGB(255, 240, 196)

-- The sheet's frames (30 a second) for what is not an event of the clip. Events are read from it.
local FRAME = {
	ember = 2, -- EMBER starts
	gather = 15, -- GATHER, until the squeeze
	gathered = 30,
	spark = 58, -- the white point on the ball, before `ignite`
	flame = 68, -- the flame has grown by here
	pool = 70, -- the pool of light starts to grow where the ball will land
	quiet = 126, -- the stage's light shaft and the moving lights are back
	cooled = 150, -- the crater's light and its embers are gone
}
-- What the clip's events are when a clip lacks one (the sheet's frames).
local EVENT_FRAMES = { takeoff = 33, ignite = 60, dive = 68, impact = 90, huss1 = 109, huss2 = 125 }

-- The ring: OVERTIME's oculus ring is where ClubBuilder put it; the party's ring of fire is the same
-- size at the same height above its stage.
local RING_RADIUS = 13
local RING_SEGMENTS = 20
local RING_HEIGHT = WorldSpec.Club.height - 0.2 - WorldSpec.Club.stageLocal.Y
-- The impact's shockwave (DESIGN_V4 4b): a thick ring 3 -> 150 studs across in 0.45 s, and a thinner
-- one at half its speed, which is the wave the crowd reacts to (Moves: wave).
local SHOCK_DIAMETER, SHOCK_SECONDS = 150, 0.45
local SHOCK_SPEED = (SHOCK_DIAMETER - 3) / 2 / SHOCK_SECONDS -- studs a second, outward
MeteorFX.WAVE_SPEED = SHOCK_SPEED / 2
local GRAVITY = 160 -- studs/s2 on the impact's debris: heavier than the game's, so it lands by frame 120

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function tween(instance: Instance, seconds: number, goal, style: Enum.EasingStyle?, direction: Enum.EasingDirection?)
	TweenService:Create(instance, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal):Play()
end

-- A rotation whose up axis is `direction` (an emitter's Top face, VFX.burst's orientation).
local function pointing(direction: Vector3): CFrame
	local side = math.abs(direction.Unit.Y) < 0.95 and Vector3.yAxis or Vector3.xAxis
	return CFrame.fromMatrix(Vector3.zero, side:Cross(direction).Unit, direction.Unit)
end

-- A flat disc lying on the floor.
local function disc(center: Vector3, radius: number, thickness: number, color: Color3, material: Enum.Material?): BasePart
	local part = VFX.ghostPart(Vector3.new(thickness, radius * 2, radius * 2), CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90)), color, material)
	part.Shape = Enum.PartType.Cylinder
	return part
end

local function holderAt(cframe: CFrame): BasePart
	local part = VFX.ghostPart(Vector3.new(0.2, 0.2, 0.2), cframe, WHITE_HOT)
	part.Transparency = 1
	return part
end

local function emitter(parent: Instance, texture: string, properties): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = VFX.TEXTURES[texture] or VFX.TEXTURES.spark
	e.LightEmission = 1
	e.LightInfluence = 0
	e.EmissionDirection = Enum.NormalId.Top
	for key, value in properties do
		(e :: any)[key] = value
	end
	e.Parent = parent
	return e
end

-- Along the floor from `point`, the direction of the real camera (zero if it is straight above).
local function lensFrom(point: Vector3): Vector3
	local camera = workspace.CurrentCamera
	local d = camera and flat(camera.CFrame.Position - point) or Vector3.zero
	return d.Magnitude > 0.01 and d.Unit or Vector3.zero
end

-- Whether a direction along the floor lies in the quarter that faces the lens.
local function towardLens(direction: Vector3, toLens: Vector3): boolean
	return toLens.Magnitude > 0 and direction:Dot(toLens) > math.cos(math.rad(45))
end

-- A ring of light running along the floor: the engine's shockwave texture as one flat particle,
-- which is VFX.ring's ring without its filled disc (from a lens near the floor that disc reads as a
-- white floor). Diameters in studs; the ring in the texture sits at 0.83 of the particle's size.
local function shockRing(position: Vector3, color: Color3, fromDiameter: number, toDiameter: number, seconds: number)
	if VFX.quiet then
		return
	end
	local holder = holderAt(CFrame.new(position))
	local e = emitter(holder, "spark", {
		Texture = "rbxasset://textures/particles/explosion01_shockwave_main.dds",
		Enabled = false,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Speed = NumberRange.new(0.01),
		Lifetime = NumberRange.new(seconds),
		Size = NumberSequence.new({ kp(0, fromDiameter * 1.2), kp(0.35, (fromDiameter + (toDiameter - fromDiameter) * 0.8) * 1.2), kp(1, toDiameter * 1.2) }),
		Transparency = NumberSequence.new({ kp(0, 0), kp(0.5, 0.25), kp(1, 1) }),
		Color = ColorSequence.new(WHITE_HOT, color),
		Brightness = 3,
	})
	e:Emit(1)
	Debris:AddItem(holder, seconds + 0.2)
end

local function keep(show, instance)
	table.insert(show.parts, instance)
	return instance
end

-- Where the clip's ball meets the floor on the impact, in its own space (right, back).
function MeteorFX.slam(clip): (number, number)
	local at = clip and clip:eventTime("impact")
	local ball = clip and clip.ball
	if not at or not ball then
		return 0, 0
	end
	local p = ball.pos[math.clamp(math.floor(at * clip.fps + 0.5) + 1, 1, clip.frames)]
	return p.X, p.Z
end

-- The shockwave the crowd reacts to (Moves: wave): from the slam spot, at the slower ring's speed.
function MeteorFX.wave(clip)
	if not clip then
		return nil
	end
	local right, back = MeteorFX.slam(clip)
	return { right = right, back = back, speed = MeteorFX.WAVE_SPEED }
end

-- How far along the floor from `spot` the stage's edge is, in `direction`.
local function toEdge(show, spot: Vector3, direction: Vector3): number
	local rel = flat(spot - show.stageCenter)
	local b = rel:Dot(direction)
	local c = rel:Dot(rel) - show.stageRadius * show.stageRadius
	local d = b * b - c
	return d > 0 and math.max(0, -b + math.sqrt(d)) or show.stageRadius
end

-- OVERTIME's oculus ring (ClubBuilder: tagged VenueGlow, named OculusRing), in order round it.
local function findOculus(venueId: string?)
	if venueId ~= "overtime" then
		return nil, nil
	end
	local parts = {}
	for _, part in CollectionService:GetTagged("VenueGlow") do
		if part:IsA("BasePart") and part.Name == "OculusRing" and part:GetAttribute("Venue") == "overtime" then
			table.insert(parts, part)
		end
	end
	if #parts == 0 then
		return nil, nil
	end
	table.sort(parts, function(a, b)
		return (a:GetAttribute("Index") or 0) < (b:GetAttribute("Index") or 0)
	end)
	local sum = Vector3.zero
	for _, part in parts do
		sum += part.Position
	end
	return parts, sum / #parts
end

-- 4 and 7: the ring ----------------------------------------------------------------------------------
-- The bearing (degrees, 0..180) between a direction along the floor and the lens's.
local function fromLens(direction: Vector3, toLens: Vector3): number
	if toLens.Magnitude == 0 then
		return 180
	end
	return math.deg(math.acos(math.clamp(direction:Dot(toLens), -1, 1)))
end

-- A ripple in the ring's plane that leaves out the 120 degrees nearest the lens: short segments of a
-- circle growing from fromR to toR and fading.
local function ripple(center: Vector3, fromR: number, toR: number, seconds: number, color: Color3)
	local toLens = lensFrom(center)
	local count = 24
	local chord = TAU / count
	for i = 1, count do
		local a = (i - 0.5) / count * TAU
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local camera = workspace.CurrentCamera
		local nearLens = camera and (camera.CFrame.Position - (center + d * (fromR + toR) / 2)).Magnitude < 8
		if fromLens(d, toLens) >= 60 and not nearLens then
			local along = d:Cross(Vector3.yAxis)
			local seg = VFX.ghostPart(Vector3.new(0.35, 0.12, fromR * chord), CFrame.lookAt(center + d * fromR, center + d * fromR + along), color)
			seg.Transparency = 0.45
			tween(seg, seconds, { Size = Vector3.new(0.15, 0.12, toR * chord), CFrame = CFrame.lookAt(center + d * toR, center + d * toR + along), Transparency = 1 })
			Debris:AddItem(seg, seconds + 0.1)
		end
	end
end

-- Sparks from the ring, from the three quarters that do not face the lens: nothing from the ring
-- may cross him in the picture.
local function ringSparks(show, color: Color3)
	local center = show.ringCenter
	local toLens = lensFrom(center)
	for i = 1, RING_SEGMENTS, 2 do
		local a = (i - 0.5) / RING_SEGMENTS * TAU
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		if not towardLens(d, toLens) then
			VFX.burst(center + d * RING_RADIUS, "spark", color, 3, { speed = 8, size = 0.45, lifetime = 0.45, drag = 2, accel = Vector3.new(0, -12, 0) })
		end
	end
end

-- The party's ring of fire: twenty struts, built as ClubBuilder builds the oculus ring.
local function buildRing(show, color: Color3)
	local struts = {}
	local center = show.ringCenter
	for i = 1, RING_SEGMENTS do
		local a0, a1 = (i - 1) / RING_SEGMENTS * TAU, i / RING_SEGMENTS * TAU
		local p0 = center + Vector3.new(math.cos(a0), 0, math.sin(a0)) * RING_RADIUS
		local p1 = center + Vector3.new(math.cos(a1), 0, math.sin(a1)) * RING_RADIUS
		local strut = keep(show, VFX.ghostPart(Vector3.new(0.5, 0.5, (p1 - p0).Magnitude), CFrame.lookAt((p0 + p1) / 2, p1), color))
		table.insert(struts, strut)
	end
	return struts
end

-- OVERTIME's ring lights up: "chase" goes round it once in white-gold, "flash" is all of it white.
local function flareOculus(show, kind: string, color: Color3)
	local base = {}
	for i, part in show.oculus do
		base[i] = show.flare and show.flare.base[i] or part.Color
	end
	show.flare = { kind = kind, color = color, t0 = os.clock(), base = base }
end

local function stepOculus(show)
	local flare = show.flare
	if not flare then
		return
	end
	local age = os.clock() - flare.t0
	local count = #show.oculus
	for i, part in show.oculus do
		local k
		if flare.kind == "chase" then
			k = math.clamp(1 - math.abs(age - (i - 1) / count * 0.2) / 0.12, 0, 1)
		else
			k = 1 - smooth(0.12, 0.3, age)
		end
		part.Color = flare.base[i]:Lerp(flare.color, k)
	end
	if age > 0.35 then
		-- Back to the colour it had: the venue's lights take it over again on their next step.
		for i, part in show.oculus do
			part.Color = flare.base[i]
		end
		show.flare = nil
	end
end

-- His pelvis has gone up through the ring's plane (or, for an avatar too small to reach it, the
-- hang has begun: `ignite`).
local function ringUp(show)
	if show.upDone then
		return
	end
	show.upDone = true
	local ctx = show.ctx
	helpers.sound(ctx, "chime", 0.7, 1.25)
	if not show.visual then
		return
	end
	ripple(show.ringCenter, 3, 20, 8 / 30 * show.timeScale, FLAME)
	if show.oculus then
		flareOculus(show, "chase", WHITE_GOLD)
	else
		-- Born white-hot; two frames later it settles to its own colour, a little see-through.
		local struts = buildRing(show, WHITE_HOT)
		show.struts = struts
		task.delay(2 / 30, function()
			for _, strut in struts do
				if strut.Parent then
					tween(strut, 0.1, { Color = show.ringColor, Transparency = 0.4 })
				end
			end
		end)
	end
	ringSparks(show, FLAME)
end

-- Pieces of the ring pulled down and inward into his wake: from where each is to a point 2 to 6
-- above his trailing end and 1.8 to 3.2 out on its own side, faster and faster, gone by frame 88.
-- Pieces in the quarter nearest the lens fade where they are instead.
local function intoWake(show, pieces, trailing: Vector3)
	local toLens = lensFrom(show.ringCenter)
	local rng = Random.new(7)
	for _, piece in pieces do
		local out = flat(piece.Position - trailing)
		out = out.Magnitude > 0.01 and out.Unit or Vector3.xAxis
		if towardLens(flat(piece.Position - show.ringCenter).Unit, toLens) then
			tween(piece, 0.2 * show.timeScale, { Transparency = 1 })
		else
			local target = trailing + Vector3.new(0, rng:NextNumber(2, 6), 0) + out * rng:NextNumber(1.8, 3.2)
			task.delay(2 / 30 * show.timeScale, function()
				if piece.Parent then
					tween(piece, 0.3 * show.timeScale, { CFrame = CFrame.lookAt(target, target + (target - piece.Position)), Size = piece.Size * Vector3.new(0.6, 0.6, 0.5), Transparency = 0.6 },
						Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				end
			end)
		end
		Debris:AddItem(piece, 0.4 * show.timeScale)
	end
end

-- ... and down through it.
local function ringDown(show, pelvis: Vector3?)
	if show.downDone then
		return
	end
	show.downDone = true
	local ctx = show.ctx
	helpers.sound(ctx, "chime", 0.7, 0.8)
	helpers.sound(ctx, "zap", 0.35)
	if not show.visual then
		return
	end
	ripple(show.ringCenter, 3, 23, 7 / 30 * show.timeScale, WHITE_HOT)
	-- His trailing end, head-down: his feet.
	local character = ctx.character
	local left, right = character and character:FindFirstChild("LeftFoot"), character and character:FindFirstChild("RightFoot")
	local trailing = (left and right) and (left.Position + right.Position) / 2 or pelvis or show.ringCenter
	if show.oculus then
		flareOculus(show, "flash", WHITE_HOT)
		-- White-gold sparks leave the gold ring and follow him down.
		local sparks = {}
		for i, part in show.oculus do
			if i % 2 == 0 then
				local spark = VFX.ghostPart(Vector3.new(0.4, 0.4, 1.2), part.CFrame, WHITE_GOLD)
				table.insert(sparks, spark)
			end
		end
		intoWake(show, sparks, trailing)
	elseif show.struts then
		for _, strut in show.struts do
			strut.Color = WHITE_HOT
			strut.Transparency = 0
		end
		intoWake(show, show.struts, trailing)
		show.struts = nil
	end
	ringSparks(show, WHITE_HOT)
end

-- 2: GATHER -------------------------------------------------------------------------------------------
local function gather(show)
	local ctx = show.ctx
	local ground = ctx.ground
	local seconds = (FRAME.gathered - FRAME.gather) / show.fps * show.timeScale
	-- A thin ring on the floor closing in on his feet, 24 studs across to 3.
	shockRing(ground + Vector3.new(0, 0.3, 0), FLAME, 24 * show.s, 3 * show.s, seconds)
	-- Ten embers sliding in along the floor.
	for i = 1, 10 do
		local a = i / 10 * TAU
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		VFX.burst(ground + out * 11 * show.s + Vector3.new(0, 0.3, 0), "spark", FLAME, 1, {
			speed = 20 * show.s, spread = 4, size = 0.3, lifetime = seconds, drag = 0.5, accel = Vector3.zero, orientation = pointing(-out),
		})
	end
	-- The floor under him glows.
	local glow = keep(show, disc(ground + Vector3.new(0, 0.04, 0), 3 * show.s, 0.05, FLAME))
	glow.Transparency = 1
	show.glow = glow
end

-- 3: LAUNCH -------------------------------------------------------------------------------------------
local function launch(show)
	local ctx = show.ctx
	local ground = ctx.ground
	local s = show.s
	if show.glow then
		show.glow:Destroy()
		show.glow = nil
	end
	shockRing(ground + Vector3.new(0, 0.3, 0), FLAME, 3, 36, 0.35 * show.timeScale)
	-- A low skirt of dust that stays under 1.6 studs.
	VFX.burst(ground + Vector3.new(0, 0.4, 0), "smoke", Color3.fromRGB(200, 196, 206), 16, {
		speed = 13, spread = 86, size = 1.2, grow = 1.8, lifetime = 0.55, alpha = 0.6, drag = 4, accel = Vector3.new(0, 0.5, 0),
	})
	VFX.lightPop(ground + Vector3.new(0, 2, 0), FLAME, 18, 3, 0.3)
	-- The mark he leaves: a dark disc that stays until the impact, with a rim that cools.
	local rim = keep(show, disc(ground + Vector3.new(0, 0.04, 0), 2.8 * s, 0.05, ORANGE))
	tween(rim, 0.8, { Color = EMBER, Transparency = 1 })
	local scorch = keep(show, disc(ground + Vector3.new(0, 0.06, 0), 2.5 * s, 0.05, SMOKE, Enum.Material.SmoothPlastic))
	scorch.Transparency = 0.25
	show.scorch = scorch
	-- The streak follows him up from the floor and shortens as he slows (step).
	if show.streak then
		show.streak.trail.Enabled = true
	end
	if ctx.isLocal then
		VFX.jolt(Vector3.new(0, 0.2, 0), 0.25)
	end
end

-- 5: IGNITE -------------------------------------------------------------------------------------------
local function whitePoint(show)
	local ball = show.ctx.ball
	if ball and ball.Parent then
		VFX.burst(ball.Position, "spark", WHITE_HOT, 6, { speed = 0.5, size = 1.1, grow = 0.2, lifetime = 0.15, accel = Vector3.zero })
	end
end

local function ignite(show)
	local ctx = show.ctx
	local ball = ctx.ball
	-- (The flame itself is the fire behind him from the lens, in step: not the ball's own emitter,
	-- which would burn on the ball, in front of him whenever the ball is.)
	if ball and ball.Parent then
		VFX.burst(ball.Position, "spark", FLAME, 8, { speed = 9, size = 0.4, lifetime = 0.5, drag = 2, accel = Vector3.zero })
	end
end

-- 8: IMPACT -------------------------------------------------------------------------------------------
-- Heavy, and everything runs AWAY from the lens (the real camera on the hit): out along the floor,
-- up on the far side, forward into the crowd. Sizes follow the effects agent's stand-ins
-- (FX_STANDINS.md state 8): what sits beside his body scales with him (show.s); what belongs to the
-- venue (the shockwave, the spokes, the cracks' reach, the throw of the debris) does not.

-- Where a camera-facing light on him (the core, the ball's fire) can stand without covering any of
-- him: pushed back along the lens's line until it is behind the farthest part of him, and grown to
-- keep its apparent size. Returns the place and the growth.
local function behindHim(show, point: Vector3, lens: Vector3): (Vector3, number)
	local character = show.ctx.character
	local dir = point - lens
	local depth = dir.Magnitude
	if not character or depth < 0.1 then
		return point, 1
	end
	dir = dir.Unit
	local farthest = depth
	for _, part in character:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Transparency < 1 then
			farthest = math.max(farthest, (part.Position - lens):Dot(dir) + part.Size.Magnitude / 2)
		end
	end
	local push = math.max(0, farthest - depth + 0.3)
	return point + dir * push, (depth + push) / depth
end

local function lensPosition(spot: Vector3): Vector3
	local camera = workspace.CurrentCamera
	return camera and camera.CFrame.Position or spot + Vector3.new(0, 10, 10)
end

-- The ground: a char disc and a hot disc 9 across cooling to ember red by frame 150, and twelve
-- cracks 8 to 18 long racing out in a tenth of a second, out to and just over the stage's edge.
local function crater(show, spot: Vector3)
	local s = show.s
	local cool = (FRAME.cooled - show.at.impact) / show.fps * show.timeScale
	local char = disc(spot + Vector3.new(0, 0.05, 0), 5.1 * s, 0.06, SMOKE, Enum.Material.SmoothPlastic)
	char.Transparency = 0.15
	task.delay(cool, function()
		if char.Parent then
			tween(char, 0.8, { Transparency = 1 })
		end
	end)
	Debris:AddItem(char, cool + 0.9)
	local hot = disc(spot + Vector3.new(0, 0.08, 0), 4.5 * s, 0.06, WHITE_HOT)
	hot.Transparency = 0.15
	tween(hot, cool * 0.3, { Color = FLAME })
	task.delay(cool * 0.3, function()
		if hot.Parent then
			tween(hot, cool * 0.7, { Color = EMBER, Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end)
	Debris:AddItem(hot, cool + 0.1)
	local rng = Random.new(math.floor(spot.X * 13 + spot.Z * 7))
	for i = 1, 12 do
		local a = (i + rng:NextNumber(-0.3, 0.3)) / 12 * TAU
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local start = 1.5 * s
		local length = math.max(3, math.min(rng:NextNumber(8, 18), toEdge(show, spot, d) + 0.5 - start))
		local width = rng:NextNumber(0.25, 0.45)
		local base = CFrame.new(spot + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, -a, 0)
		local crack = VFX.ghostPart(Vector3.new(0.2, 0.07, width), base * CFrame.new(start + 0.1, 0, 0), WHITE_HOT)
		tween(crack, 0.1 * show.timeScale, { Size = Vector3.new(length, 0.07, width), CFrame = base * CFrame.new(start + length / 2, 0, 0) })
		task.delay(0.1 * show.timeScale, function()
			if crack.Parent then
				tween(crack, cool * 0.3, { Color = ORANGE })
				task.delay(cool * 0.3, function()
					if crack.Parent then
						tween(crack, cool * 0.6, { Color = EMBER, Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					end
				end)
			end
		end)
		Debris:AddItem(crack, cool + 0.2)
	end
end

-- Sixteen floor plates round the crater, hinged on their outer edge: up 16 to 28 degrees on 90-93,
-- down by 100 with a small bounce, gone back into the stage by 103.
local function plates(show, spot: Vector3)
	local s = show.s
	local k = show.timeScale
	local rng = Random.new(math.floor(spot.X * 7 + spot.Z * 11))
	for i = 1, 16 do
		local a = (i + rng:NextNumber(-0.25, 0.25)) / 16 * TAU
		local r = rng:NextNumber(4.9, 6.2) * s
		local size = Vector3.new(rng:NextNumber(1.5, 2.1) * s, 0.22, rng:NextNumber(1.1, 1.6) * s)
		local rest = CFrame.new(spot + Vector3.new(math.cos(a) * r, 0.12, math.sin(a) * r)) * CFrame.Angles(0, -a, 0)
		local plate = VFX.ghostPart(size, rest, Color3.fromRGB(34, 30, 38), Enum.Material.SmoothPlastic)
		local half = size.X / 2
		local tilted = rest * CFrame.new(half, 0, 0) * CFrame.Angles(0, 0, -math.rad(rng:NextNumber(16, 28))) * CFrame.new(-half, 0, 0)
		tween(plate, 0.1 * k, { CFrame = tilted })
		task.delay(0.1 * k, function()
			if plate.Parent then
				tween(plate, 0.3 * k, { CFrame = rest }, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
				task.delay(0.33 * k, function()
					if plate.Parent then
						tween(plate, 0.08 * k, { Transparency = 1 })
					end
				end)
			end
		end)
		Debris:AddItem(plate, 0.6 * k)
	end
end

-- The crown: fourteen tongues of fire on the crater's rim, leaning out. 14 to 18 tall where the
-- bearing is 120 degrees or more from the lens (taller toward the crowd), under 2 within 45 degrees
-- of it, eased between; a skirt of flame under 0.9 round the whole rim. Up 90-93, peak 93-95, gone by
-- 100, before the camera starts round him. One tongue runs 30 studs along the floor to the crowd.
local function crown(show, spot: Vector3)
	local s = show.s
	local k = show.timeScale
	local toLens = lensFrom(spot)
	local life = 0.12
	local rng = Random.new(3)
	for i = 1, 14 do
		local a = (i - 0.5) / 14 * TAU
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local away = smooth(45, 120, fromLens(d, toLens))
		local height = lerp(1.5, 14 + 4 * math.max(0, d:Dot(show.crowd)), away) * s
		local lean = math.rad(rng:NextNumber(14, 26))
		local up = Vector3.yAxis * math.cos(lean) + d * math.sin(lean)
		local width = lerp(0.9, 4.6, away * rng:NextNumber(0.6, 1)) * s
		local holder = holderAt(CFrame.new(spot + d * 4.5 * s + Vector3.new(0, 0.2, 0)) * pointing(up))
		local tongue = emitter(holder, "fire", {
			Rate = 120 * VFX.density(),
			Lifetime = NumberRange.new(life * 0.8, life),
			Speed = NumberRange.new(height / life * 0.85, height / life),
			SpreadAngle = Vector2.new(5, 5),
			Size = NumberSequence.new({ kp(0, width), kp(1, width * 0.3) }),
			Transparency = NumberSequence.new({ kp(0, 0.1), kp(0.7, 0.35), kp(1, 1) }),
			Color = ColorSequence.new({ ckp(0, WHITE_HOT), ckp(0.35, FLAME), ckp(1, EMBER) }),
			Drag = 0,
			Acceleration = Vector3.zero,
		})
		local skirtHeight = (towardLens(d, toLens) and 0.45 or 0.9) * s
		local skirt = emitter(holder, "fire", {
			Rate = 30 * VFX.density(),
			Lifetime = NumberRange.new(0.15, 0.2),
			Speed = NumberRange.new(skirtHeight / 0.2, skirtHeight / 0.15),
			SpreadAngle = Vector2.new(30, 30),
			Size = NumberSequence.new({ kp(0, 1.2 * s), kp(1, 0.4 * s) }),
			Transparency = NumberSequence.new({ kp(0, 0.2), kp(1, 1) }),
			Color = ColorSequence.new(FLAME, EMBER),
			Acceleration = Vector3.zero,
		})
		task.delay(0.16 * k, function()
			tongue.Enabled = false
		end)
		task.delay(0.25 * k, function()
			skirt.Enabled = false
		end)
		Debris:AddItem(holder, 0.6 * k)
	end
	local runner = holderAt(CFrame.new(spot + Vector3.new(0, 0.4, 0)))
	local e = emitter(runner, "fire", {
		Rate = 90 * VFX.density(),
		Lifetime = NumberRange.new(0.2, 0.3),
		Speed = NumberRange.new(4, 8),
		SpreadAngle = Vector2.new(15, 15),
		Size = NumberSequence.new({ kp(0, 1.8), kp(1, 0.4) }),
		Transparency = NumberSequence.new({ kp(0, 0.15), kp(1, 1) }),
		Color = ColorSequence.new({ ckp(0, FLAME), ckp(1, EMBER) }),
		Acceleration = Vector3.zero,
	})
	tween(runner, 0.2 * k, { CFrame = CFrame.new(spot + show.crowd * 30 + Vector3.new(0, 0.4, 0)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	task.delay(0.2 * k, function()
		e.Enabled = false
	end)
	Debris:AddItem(runner, 0.7 * k)
end

-- Two dozen chunks of the stage thrown from the rim on bearings 150 to 290 degrees in his own space
-- (his left, the far side and the crowd: never his right, where every lens of 90-113 is), 12-34
-- studs a second out and 26-80 up under heavy gravity: the highest reach 20 and land by frame 120.
local function debris(show, spot: Vector3)
	local s = show.s
	local origin = show.ctx.origin
	local rng = Random.new()
	-- The bearings (root space, from the slam spot) of the clip's camera over 90-113.
	local clip, right, back = show.clip, MeteorFX.slam(show.clip)
	local lenses = {}
	if clip.camera then
		for f = math.floor(show.at.impact), math.floor(show.at.impact) + 23 do
			local i = math.clamp(f + 1, 1, clip.frames)
			local eye = clip:cameraAt(i, i, 0, show.ctx.venue)
			local d = Vector3.new(eye.X - right, 0, eye.Z - back)
			if d.Magnitude > 0.1 then
				table.insert(lenses, d.Unit)
			end
		end
	end
	local function nearALens(d: Vector3): boolean
		for _, lens in lenses do
			if d:Dot(lens) > math.cos(math.rad(60)) then
				return true
			end
		end
		return false
	end
	for _ = 1, VFX.count(24) do
		local bearing = math.rad(rng:NextNumber(150, 290))
		for _ = 1, 8 do
			if not nearALens(Vector3.new(math.cos(bearing), 0, math.sin(bearing))) then
				break
			end
			bearing = math.rad(rng:NextNumber(0, 360))
		end
		if nearALens(Vector3.new(math.cos(bearing), 0, math.sin(bearing))) then
			continue
		end
		local d = origin:VectorToWorldSpace(Vector3.new(math.cos(bearing), 0, math.sin(bearing)))
		local size = rng:NextNumber(0.45, 1.15) * s
		local part = VFX.ghostPart(Vector3.new(size, size * 0.7, size), CFrame.new(spot + d * 4.5 * s + Vector3.new(0, 0.6, 0)), Color3.fromRGB(46, 40, 44), Enum.Material.SmoothPlastic)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, size * 0.25, 0)
		a0.Parent = part
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -size * 0.25, 0)
		a1.Parent = part
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Lifetime = 0.2
		trail.FaceCamera = true
		trail.LightEmission = 1
		trail.LightInfluence = 0
		trail.Color = ColorSequence.new(ORANGE, EMBER)
		trail.Transparency = NumberSequence.new(0.2, 1)
		trail.Parent = part
		table.insert(show.chunks, {
			part = part,
			half = size / 2,
			velocity = d * rng:NextNumber(12, 34) + Vector3.new(0, rng:NextNumber(26, 80), 0),
			spin = Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-8, 8), rng:NextNumber(-8, 8)),
			age = 0,
		})
	end
end

local function stepChunks(show, dt: number)
	for i = #show.chunks, 1, -1 do
		local chunk = show.chunks[i]
		chunk.age += dt
		chunk.velocity += Vector3.new(0, -GRAVITY * dt, 0)
		local p = chunk.part.Position + chunk.velocity * dt
		if (chunk.velocity.Y < 0 and p.Y < show.floorY + chunk.half) or chunk.age > 1.2 then
			-- Landed: it fades out in five frames.
			local part = chunk.part
			tween(part, 5 / 30, { Transparency = 1 })
			Debris:AddItem(part, 0.2)
			table.remove(show.chunks, i)
		else
			local spin = chunk.spin * chunk.age
			chunk.part.CFrame = CFrame.new(p) * CFrame.Angles(spin.X, spin.Y, spin.Z)
		end
	end
end

-- The dust wall behind the first ring: ankle high near him, 4 high by 30 out; none where it would
-- stand in the lens's view of him.
local function dustWall(show, spot: Vector3)
	for r = 6, 30, 4 do
		task.delay(r / SHOCK_SPEED * show.timeScale + 0.04, function()
			local lens = lensPosition(spot)
			local pelvis = show.pelvis and show.pelvis.Parent and show.pelvis.Position or spot + Vector3.new(0, 2, 0)
			local height = lerp(0.4, 4, (r - 6) / 24)
			for n = 1, 10 do
				local a = (n / 10 + r * 0.13) * TAU
				local p = spot + Vector3.new(math.cos(a) * r, 0.3, math.sin(a) * r)
				-- distance from the sight line lens -> him
				local ab = pelvis - lens
				local t = math.clamp((p - lens):Dot(ab) / ab:Dot(ab), 0, 1)
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				if fromLens(out, lensFrom(spot)) > 90 and (lens + ab * t - p).Magnitude > height + 0.8 then
					VFX.burst(p, "smoke", Color3.fromRGB(205, 200, 210), 1, {
						speed = 3, spread = 30, size = height, grow = 1.5, lifetime = 0.5, alpha = 0.55, accel = Vector3.new(0, 1, 0),
					})
				end
			end
		end)
	end
end

local function impact(show)
	local ctx = show.ctx
	local s = show.s
	local spot = show.slam
	local k = show.timeScale
	-- What the move and its build-up left on the stage gives way to the crater.
	for _, name in { "scorch", "pool", "poolLight" } do
		if show[name] then
			show[name]:Destroy()
			show[name] = nil
		end
	end
	for _, trail in { show.streak, show.tail, show.left, show.right } do
		if trail then
			trail.trail.Enabled = false
		end
	end
	if show.bow then
		show.bow.emitter.Enabled = false
	end
	-- Flash, 90-91: a white-hot core and a star at the ball, behind him from the lens; eight spokes
	-- along the floor to the stage's edge; a light 12 up that reaches the venue, and a near one.
	local ball = ctx.ball
	local at = ball and ball.Parent and ball.Position or spot + Vector3.new(0, 1, 0)
	local place, grow = behindHim(show, at, lensPosition(spot))
	local core = VFX.ghostPart(Vector3.new(2, 2, 2) * s * grow, CFrame.new(place), WHITE_HOT)
	core.Shape = Enum.PartType.Ball
	Debris:AddItem(core, 2 / 30 * k)
	VFX.burst(place, "spark", WHITE_HOT, 4, { speed = 0.1, size = 4 * s * grow, grow = 0.6, lifetime = 2 / 30 * k, accel = Vector3.zero })
	for i = 1, 8 do
		local a = (i - 0.5) / 8 * TAU + 0.2
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local length = math.max(4, toEdge(show, spot, d) + 0.6 - 1)
		local base = CFrame.new(spot + Vector3.new(0, 0.11, 0)) * CFrame.Angles(0, -a, 0)
		local spoke = VFX.ghostPart(Vector3.new(length, 0.05, 0.9), base * CFrame.new(1 + length / 2, 0, 0), WHITE_HOT)
		tween(spoke, 0.12 * k, { Size = Vector3.new(length, 0.05, 0.15), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(spoke, 0.2 * k)
	end
	VFX.lightPop(spot + Vector3.new(0, 12, 0), WHITE_HOT, 60, 10, 0.1 * k)
	VFX.lightPop(at, WHITE_HOT, 30, 5, 0.1 * k)
	-- The shockwave: thick and bright off the stage and through the crowd; the slower one the
	-- crowd reacts to; the dust wall behind the first.
	shockRing(spot + Vector3.new(0, 0.3, 0), FLAME, 3, SHOCK_DIAMETER, SHOCK_SECONDS * k)
	VFX.wave(spot, ORANGE, MeteorFX.WAVE_SPEED, SHOCK_DIAMETER / 2)
	dustWall(show, spot)
	crater(show, spot)
	plates(show, spot)
	crown(show, spot)
	debris(show, spot)
	-- The crater's light and its embers, fading out with the aftermath (step).
	local hold = keep(show, holderAt(CFrame.new(spot + Vector3.new(0, 0.3, 0))))
	local light = Instance.new("PointLight")
	light.Color = ORANGE
	light.Range = 14
	light.Brightness = 2
	light.Shadows = false
	light.Parent = hold
	show.craterLight = light
	show.embers = emitter(hold, "square", {
		Rate = 0,
		Lifetime = NumberRange.new(1, 1.6),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(35, 35),
		Size = NumberSequence.new(0.2 * s, 0.05 * s),
		Color = ColorSequence.new(FLAME, EMBER),
		Acceleration = Vector3.new(0, 2, 0),
		Drag = 1,
	})
	-- The picture: one frame of white at most 0.1, the lens punched open and knocked.
	local strength = helpers.felt(ctx)
	if strength > 0 then
		VFX.grade(0, 0.25, 0.02, 0.05) -- the colour comes back with the hit, a touch hot
		task.delay(0.35, VFX.grade, 0, 0, 0, 0.5)
		VFX.flash(WHITE_HOT, 0.1 * strength, 1 / 30)
		-- (The lens punch on 90 and the kick on 77 are in the clip's own camera.)
		VFX.jolt(Vector3.new(0, 0.5 * strength, 0), 0.3)
	end
end

-- The show-off's life --------------------------------------------------------------------------------
-- A Trail on an anchored part that step() keeps at a point of his body. It is as wide as `width`
-- and tapers; its length is `lifetime` seconds of his travel, so it shortens as he slows.
local function trailOn(show, width: number, lifetime: number, color: ColorSequence, transparency: NumberSequence)
	local part = keep(show, holderAt(CFrame.new()))
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(-width / 2, 0, 0)
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(width / 2, 0, 0)
	a1.Parent = part
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = lifetime
	trail.FaceCamera = true
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Color = color
	trail.Transparency = transparency
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.MinLength = 0.05
	trail.Enabled = false
	trail.Parent = part
	return { part = part, trail = trail }
end

local function finish(show)
	if show.finished then
		return
	end
	show.finished = true
	if show.connection then
		show.connection:Disconnect()
	end
	if MeteorFX.world then
		MeteorFX.world.showLights(show.ctx.venue or "party", 0, 0)
	end
	if show.flare then
		for i, part in show.oculus do
			part.Color = show.flare.base[i]
		end
		show.flare = nil
	end
	for _, chunk in show.chunks do
		chunk.part:Destroy()
	end
	for _, instance in show.parts do
		instance:Destroy()
	end
	if show.ctx.meteor == show then
		show.ctx.meteor = nil
	end
	if show.quieted then
		quieting -= 1
		if quieting == 0 then
			VFX.quiet = quietBefore
		end
	end
end

local function step(show, dt: number)
	local ctx = show.ctx
	local u = ctx.progress()
	if not u then
		finish(show)
		return
	end
	local at = show.at
	local f = u * show.clip.duration * show.fps
	local character = ctx.character
	local pelvis = show.pelvis

	-- 4 and 7: the ring fires when his pelvis actually crosses its plane (his travel is scaled to
	-- his size, the ring is not). Sound plays in every mode.
	if pelvis and pelvis.Parent then
		local y = pelvis.Position.Y
		local last = show.lastY
		if last and f >= at.takeoff then
			if not show.upDone and last < show.ringY and y >= show.ringY then
				ringUp(show)
			elseif show.upDone and not show.downDone and last > show.ringY and y <= show.ringY then
				ringDown(show, pelvis.Position)
			end
		end
		show.speed = (last and dt > 0) and math.abs(y - last) / dt or 0
		show.lastY = y
	end
	if not show.visual then
		return
	end
	local s = show.s

	-- The venue's lights: out from the launch until he has landed, back by FRAME.quiet; the stage's
	-- own ring flares on the hit.
	if MeteorFX.world then
		local dim = smooth(at.takeoff, at.takeoff + 9, f) * (1 - smooth(at.impact, FRAME.quiet, f))
		local flare = f >= at.impact and 1 - smooth(at.impact, at.impact + 15, f) or 0
		MeteorFX.world.showLights(ctx.venue or "party", dim, flare)
	end

	-- Things that start on a frame of the sheet rather than on an event.
	if f >= FRAME.ember and not show.embered then
		show.embered = true
		if ctx.ballEffect then
			ctx.ballEffect("spark", FLAME, 4 * VFX.density(), (at.takeoff - FRAME.ember) / show.fps * show.timeScale)
		end
	end
	if f >= FRAME.gather and f < at.takeoff and not show.gathered then
		show.gathered = true
		gather(show)
	end
	if show.glow then
		show.glow.Transparency = 1 - 0.5 * smooth(FRAME.gather, FRAME.gathered, f)
	end
	if f >= FRAME.spark and f < at.impact and not show.sparked then
		show.sparked = true
		whitePoint(show)
	end

	-- 1, 5, 6, 9: the ball's light and flame.
	local light, flame = show.ballLight, show.flame
	if light and flame then
		local brightness, range, size, rate = 0, 12, 0, 0
		if f < at.ignite then
			brightness = 1.2 * smooth(FRAME.ember, at.takeoff, f)
		elseif f < at.impact then
			local grown = smooth(at.ignite, FRAME.flame, f)
			brightness, range = lerp(1.2, 4, grown), lerp(12, 18, grown)
			size = f < FRAME.flame and lerp(1.5, 3, grown) or 2.4
			rate = 40
		elseif f < at.huss2 then
			brightness, size, rate = 1.5, 1.2, 15
		end
		light.Brightness = brightness
		light.Range = range
		flame.Rate = rate * VFX.density()
		if size > 0 then
			local ball = ctx.ball
			local grow = 1
			if ball and ball.Parent then
				local place
				place, grow = behindHim(show, ball.Position, lensPosition(ball.Position))
				show.fireHolder.CFrame = CFrame.new(place)
			end
			flame.Size = NumberSequence.new({ kp(0, size * s * grow), kp(1, size * s * grow * 0.3) })
		end
		show.ballSmoke.Rate = (f >= at.impact and f < at.huss2) and 3 or 0
	end

	-- 3 and 6: the streak up from his feet, then the tail behind them and the streaks off his
	-- shoulders, with smoke left along the path.
	local left, right = character and character:FindFirstChild("LeftFoot"), character and character:FindFirstChild("RightFoot")
	local chest = character and character:FindFirstChild("UpperTorso")
	if left and right then
		local feet = (left.Position + right.Position) / 2
		-- A trail that points at the lens slides aside off his body: the streak by up to 1.6 when
		-- the lens is under him, the tail by up to 2.8 when it is above its root.
		local lens = lensPosition(feet)
		local view = feet - lens
		local along = view.Magnitude > 0.01 and math.abs(view.Unit.Y) or 0
		local side = Vector3.yAxis:Cross(view)
		side = side.Magnitude > 0.01 and side.Unit or Vector3.xAxis
		local below = view.Y > 0 -- the lens looks up at his feet
		show.streak.part.CFrame = CFrame.new(feet + side * (below and 1.6 * s * smooth(0.6, 0.9, along) or 0))
		-- The tail starts at his trailing end, whichever is highest: his feet in the dive, his head
		-- once the fold has turned him (it must never run back through his body).
		local head = character:FindFirstChild("Head")
		local trailing = (head and head.Position.Y > feet.Y) and head.Position + Vector3.new(0, 0.8 * s, 0) or feet
		show.tail.part.CFrame = CFrame.new(trailing + side * ((not below) and 2.8 * s * smooth(0.6, 0.9, along) or 0))
		if show.streak.trail.Enabled and f > at.takeoff + 6 and show.speed < 20 then
			show.streak.trail.Enabled = false
		end
		local falling = f >= at.dive and f < at.impact
		-- Seen end-on (the lens close above or below its root) a trail is a wide flat board beside
		-- him, even slid aside: it stops drawing there and its last stretch fades out.
		local endOn = along > 0.8
		show.tail.trail.Enabled = falling and not endOn
		if falling and math.floor(f / 2) ~= show.smokeStep then
			show.smokeStep = math.floor(f / 2)
			VFX.burst(feet, "smoke", Color3.fromRGB(170, 164, 172), 1, { speed = 0.5, size = 1, grow = 2.5, lifetime = 25 / 30, alpha = 0.6, accel = Vector3.zero })
		end
		if chest then
			show.left.part.CFrame = CFrame.new(chest.Position - chest.CFrame.RightVector * 0.9 * s)
			show.right.part.CFrame = CFrame.new(chest.Position + chest.CFrame.RightVector * 0.9 * s)
			show.left.trail.Enabled = falling and not endOn
			show.right.trail.Enabled = falling and not endOn
		end
	end

	-- 6: a bow shock three studs ahead of the falling ball, and the pool of light it falls toward.
	local ball = ctx.ball
	if show.bow then
		local falling = f >= at.dive + 3 and f < at.impact and ball and ball.Parent
		show.bow.emitter.Enabled = falling and true or false
		if falling then
			show.bow.part.CFrame = CFrame.new(ball.Position - Vector3.new(0, 3 * s, 0))
		end
	end
	if f >= FRAME.pool and f < at.impact then
		if not show.pool then
			local pool = keep(show, disc(show.slam + Vector3.new(0, 0.05, 0), 1, 0.05, FLAME))
			pool.Transparency = 1
			local glow = Instance.new("PointLight")
			glow.Color = FLAME
			glow.Shadows = false
			glow.Parent = pool
			show.pool, show.poolLight = pool, glow
		end
		local k = smooth(FRAME.pool, at.impact, f)
		local radius = lerp(1.5, 3.5, k) * s
		show.pool.Size = Vector3.new(0.05, radius * 2, radius * 2)
		show.pool.Transparency = 1 - 0.45 * k
		show.poolLight.Brightness = 2 * k
		show.poolLight.Range = lerp(6, 16, k)
	end

	-- 4 and 7 at OVERTIME: its own ring's flare.
	stepOculus(show)

	-- 8 and 9: debris, then the crater's light and embers dying away.
	stepChunks(show, dt)
	if show.craterLight then
		local remaining = 1 - smooth(at.impact + 3, FRAME.cooled, f)
		show.craterLight.Brightness = 2 * remaining
		show.embers.Rate = (f >= at.impact + 3 and f < FRAME.cooled) and 8 * VFX.density() * remaining or 0
	end
end

-- Starts the move's effects as its clip starts (Moves: begin). ctx is CharacterFX's.
function MeteorFX.begin(ctx)
	local clip = ctx.clip
	if not clip or not helpers then
		return
	end
	local show = { ctx = ctx, clip = clip, parts = {}, chunks = {}, fps = clip.fps, speed = 0 }
	ctx.meteor = show
	show.visual = not (DevFlags.meteorCameraOnly or VFX.quiet)
	if DevFlags.meteorCameraOnly then
		-- Camera only: every effect in the game is off for the move (VFX.quiet: the shared impact,
		-- the crowd's confetti, the CO2 jets, the ball's trail), so nothing can hide a camera
		-- problem. Sound stays. It is put back as it was when the last such move ends (moves can
		-- overlap: a new one replaces a playing one, or two performers).
		if quieting == 0 then
			quietBefore = VFX.quiet
		end
		quieting += 1
		show.quieted = true
		VFX.quiet = true
	end
	show.s = ctx.reach or 1
	show.timeScale = (ctx.duration or clip.duration) / clip.duration -- real seconds per second of clip
	show.at = {}
	for name, frame in EVENT_FRAMES do
		local seconds = clip:eventTime(name)
		show.at[name] = seconds and seconds * clip.fps or frame
	end
	show.crowd = flat(ctx.origin.LookVector).Unit
	local right, back = MeteorFX.slam(clip)
	show.slam = helpers.floorAt(ctx, right, back)
	show.floorY = ctx.ground.Y
	-- The stage he is on (in the lab there is none: one of the party's size round him).
	local venue = WorldSpec.Venues[ctx.venue or "party"]
	if venue and flat(ctx.ground - venue.stage).Magnitude <= venue.stageRadius + 2 then
		show.stageCenter, show.stageRadius = venue.stage, venue.stageRadius
	else
		show.stageCenter, show.stageRadius = ctx.ground, WorldSpec.Party.stageRadius
	end
	-- The ring: OVERTIME's own where the building has it; anywhere else one of fire on his line.
	local oculus, center = findOculus(ctx.venue)
	if oculus then
		show.oculus, show.ringCenter = oculus, center
	else
		show.ringCenter = ctx.ground + Vector3.new(0, RING_HEIGHT, 0)
		show.ringColor = ctx.venue == "overtime" and GOLD or FLAME
	end
	show.ringY = show.ringCenter.Y
	show.pelvis = ctx.character and ctx.character:FindFirstChild("LowerTorso")

	if show.visual then
		local s = show.s
		local ball = ctx.ball
		if ball then
			local holder = keep(show, Instance.new("Attachment"))
			holder.Name = "MeteorFX"
			holder.Parent = ball
			local light = Instance.new("PointLight")
			light.Color = ORANGE
			light.Brightness = 0
			light.Range = 12
			light.Shadows = false
			light.Parent = holder
			show.ballLight = light
			-- The ball's fire is a camera-facing light: it burns behind him from the lens (step), so
			-- it never covers him, whatever side the ball is on.
			local fireHolder = keep(show, holderAt(CFrame.new(ball.Position)))
			show.fireHolder = fireHolder
			show.flame = emitter(fireHolder, "fire", {
				Rate = 0,
				LockedToPart = true,
				Lifetime = NumberRange.new(0.2, 0.3),
				Speed = NumberRange.new(0.5, 1.5),
				SpreadAngle = Vector2.new(180, 180),
				Color = ColorSequence.new({ ckp(0, WHITE_HOT), ckp(0.4, FLAME), ckp(1, ORANGE) }),
				Transparency = NumberSequence.new({ kp(0, 0.15), kp(1, 1) }),
				ZOffset = 1,
			})
			show.ballSmoke = emitter(holder, "smoke", {
				Rate = 0,
				Lifetime = NumberRange.new(0.8, 1.2),
				Speed = NumberRange.new(1, 2),
				SpreadAngle = Vector2.new(10, 10),
				Size = NumberSequence.new(0.3 * s, 1.2 * s),
				Color = ColorSequence.new(Color3.fromRGB(120, 114, 122)),
				Transparency = NumberSequence.new(0.6, 1),
				LightEmission = 0,
				LightInfluence = 0.6,
			})
		end
		-- (Seen from the move's own close cameras, white-hot opaque roots read as boards beside
		-- him: the roots are flame-coloured and see-through, as the stand-ins' strengths are.)
		local white = ColorSequence.new({ ckp(0, FLAME), ckp(0.5, ORANGE), ckp(1, ORANGE) })
		show.streak = trailOn(show, 1 * s, 0.3, white, NumberSequence.new({ kp(0, 0.45), kp(0.6, 0.75), kp(1, 1) }))
		local fire = ColorSequence.new({ ckp(0, FLAME), ckp(0.3, ORANGE), ckp(1, EMBER) })
		show.tail = trailOn(show, 2.6 * s, 0.18, fire, NumberSequence.new({ kp(0, 0.35), kp(0.7, 0.7), kp(1, 1) }))
		show.left = trailOn(show, 0.4 * s, 0.1, fire, NumberSequence.new(0.3, 1))
		show.right = trailOn(show, 0.4 * s, 0.1, fire, NumberSequence.new(0.3, 1))
		-- The bow shock: flat rings shed ahead of the ball, across its fall.
		local bowPart = keep(show, holderAt(CFrame.new()))
		show.bow = {
			part = bowPart,
			emitter = emitter(bowPart, "spark", {
				Texture = "rbxasset://textures/particles/explosion01_shockwave_main.dds",
				Enabled = false,
				Rate = 18,
				LockedToPart = true,
				Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
				EmissionDirection = Enum.NormalId.Bottom,
				Speed = NumberRange.new(0.01),
				Lifetime = NumberRange.new(0.12),
				Size = NumberSequence.new(1.6 * s, 2.6 * s),
				Transparency = NumberSequence.new(0.55, 1),
				Color = ColorSequence.new(WHITE_HOT, FLAME),
			}),
		}
	end
	show.connection = RunService.Heartbeat:Connect(function(dt)
		step(show, dt)
	end)
end

-- The clip's events (CharacterFX calls them on its timeline) ----------------------------------------
local function visualOf(ctx)
	local show = ctx.meteor
	return show and show.visual and not show.finished and show or nil
end

MeteorFX.events = {
	takeoff = function(ctx)
		if not helpers.signature(ctx, "fireWhoosh", 1, 1.2) then
			helpers.sound(ctx, "whoosh", 0.8, 0.9)
		end
		helpers.sound(ctx, "punch", 0.5, 0.85)
		local show = visualOf(ctx)
		if show then
			launch(show)
		end
	end,
	ignite = function(ctx)
		helpers.signature(ctx, "fireWhoosh", 0.5, 0.8)
		local show = ctx.meteor
		-- An avatar too small to reach the ring's plane: its accents go on the hang and the fall.
		if show and not show.upDone then
			show.fallback = true
			ringUp(show)
		end
		show = visualOf(ctx)
		if show then
			ignite(show)
		end
	end,
	dive = function(ctx)
		helpers.sound(ctx, "whoosh", 0.8, 0.8)
		if visualOf(ctx) and ctx.isLocal then
			VFX.grade(0.12, -0.3, -0.04, 0.3) -- the dive: the world goes a little colder until the hit
		end
	end,
	ringdown = function(ctx)
		local show = ctx.meteor
		if show and show.fallback then
			ringDown(show, nil)
		end
	end,
	impact = function(ctx)
		helpers.sound(ctx, "sub", 0.9)
		local show = visualOf(ctx)
		if show then
			impact(show)
		end
	end,
	huss1 = function(ctx)
		-- THE POUND: the ball on the hot floor throws up embers.
		local ball = ctx.ball
		if not ball or not ball.Parent then
			return
		end
		local spot = Vector3.new(ball.Position.X, ctx.ground.Y, ball.Position.Z)
		ctx.bounce(spot)
		if visualOf(ctx) then
			VFX.burst(spot + Vector3.new(0, 0.3, 0), "spark", ORANGE, 12, { speed = 14, spread = 40, size = 0.2, lifetime = 0.6, drag = 2, accel = Vector3.new(0, -10, 0) })
		end
	end,
	huss2 = function(ctx)
		-- THE BLOW: his HUSS puts the fire out; a puff of smoke leaves the ball toward the crowd.
		helpers.sound(ctx, "hussBig", 0.6, 0.9)
		local show = visualOf(ctx)
		local ball = ctx.ball
		if show and ball and ball.Parent then
			VFX.burst(ball.Position, "smoke", Color3.fromRGB(160, 154, 162), 3, {
				speed = 6, spread = 15, size = 1, grow = 3, lifetime = 0.6, alpha = 0.4, drag = 2, accel = Vector3.zero, orientation = pointing(show.crowd),
			})
		end
	end,
}

return MeteorFX
