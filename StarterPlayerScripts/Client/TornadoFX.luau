-- TORNADO HANDLES "THE EYE", move 5 (the TornadoHandles clip, a pilot: Moves.luau), its effects and
-- sound, in the shape of MeteorFX: begin(ctx) as the clip starts, events, wave(clip).
-- The lead's sheet: review/showoff-advanced/production/tornado/TORNADO_FX_AUDIO.md. One family, WIND
-- MADE VISIBLE, laid by the ball:
--   the ball's ribbon         15-54   a pale streak behind the ball, longer as it speeds up
--   the drop                  14      a low ring of dust jumps out from the bounce and starts to turn
--   the seven rings           27-61   one laid by each lap (ring1..ring5), two thrown up by his spin;
--                                     born where the ball was, they breathe out into a funnel
--   the floor                 27-87   clear inside 3.2 (the eye), dust under ring 1, two spiral bands
--                                     from 5.5 to 12 that wind out from `tuck` to `brake`
--   confetti                  36-87   drawn in low, circling
--   the lights                43-87   a third down for the performer (ShowDim), back on the pound
--   the brake and the EYE     63-81   a puff from the stamp; then NOTHING new: the funnel turns on
--   the wind-up               82-86   the storm inhales: tighter, higher, faster
--   the pound                 87      the rings fall one by one and run out along the floor as fronts,
--                                     sixteen streaks of dust, the confetti thrown out, one knock
--   the rebound               87-98   the ball's bright streak
--   the catch, the strokes    98-128  a small flat ring; three gust rings
-- Rules: nothing stands between the lens and him (each client hides the bits of an arc that cross his
-- body from its own camera), no flash, wash or fog, Reduce Effects keeps the shapes and thins them
-- (three rings, no confetti, dust at a third). DevFlags.tornadoCameraOnly leaves out every picture
-- made here and every shared effect (VFX.quiet), as MeteorFX does it; the sounds stay. Every sound is
-- one the game already has; the wind bed is a looped, filtered spinWhoosh.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local DevFlags = require(ReplicatedStorage.Shared.DevFlags)
local Audio = require(script.Parent.Audio)
local ShowDim = require(script.Parent.ShowDim)
local VFX = require(script.Parent.VFX)

local TornadoFX = {}

local TAU = math.pi * 2
local kp = NumberSequenceKeypoint.new

local WHITE = Color3.fromRGB(236, 250, 255)
local DUST = Color3.fromRGB(196, 178, 150)
local CONFETTI = { Color3.fromRGB(255, 92, 160), Color3.fromRGB(92, 220, 255), Color3.fromRGB(255, 220, 70), Color3.fromRGB(140, 255, 120), Color3.fromRGB(190, 120, 255) }

-- The sheet's frames (30 a second) where they are not events of the clip. Events are read from it.
local EVENT_FRAMES = { drop = 14, ring1 = 27, ring2 = 36, ring3 = 43, ring4 = 49, ring5 = 54, tuck = 55, brake = 63, eye = 67, windup = 82, impact = 87, catch = 98, huss1 = 102, huss2 = 115, huss3 = 128, forecast = 134 }

-- The funnel (performer space at character scale 1, studs). born / funnel: radius, height.
local RINGS = {
	{ at = "ring1", born = { 1.9, 0.9 }, funnel = { 3.5, 0.9 }, rate = 420 },
	{ at = "ring2", born = { 2.0, 1.9 }, funnel = { 3.8, 1.9 }, rate = 380 },
	{ at = "ring3", born = { 1.9, 3.3 }, funnel = { 4.2, 3.3 }, rate = 340 },
	{ at = "ring4", born = { 3.3, 6.3 }, funnel = { 5.0, 5.6 }, rate = 290, wobble = true },
	{ at = "ring5", born = { 3.2, 6.7 }, funnel = { 6.2, 8.0 }, rate = 240, wobble = true },
	{ at = "tuck", plus = 3, born = { 6.2, 8.0 }, funnel = { 7.6, 11.0 }, rate = 190 },
	{ frame = 61, born = { 7.6, 11.0 }, funnel = { 9.0, 14.0 }, rate = 150 },
}
local REDUCED_RINGS = { [1] = true, [4] = true, [7] = true } -- Reduce Effects: three rings
local ARC_DEGREES, GAP_DEGREES = 150, 30
local SEGMENTS = 9 -- per arc
local BREATHE = 15 -- frames from birth to the funnel
local EYE = 3.2 -- the clear air round him
local FRONT_REACH, FRONT_SECONDS = 35, 0.5 -- the pound's fronts
TornadoFX.WAVE_SPEED = 50 -- studs a second: the front the crowd reacts to

local quieting, quietBefore = 0, false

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

local function pointing(direction: Vector3): CFrame
	local side = math.abs(direction.Unit.Y) < 0.95 and Vector3.yAxis or Vector3.xAxis
	return CFrame.fromMatrix(Vector3.zero, side:Cross(direction).Unit, direction.Unit)
end

local function keep(show, instance)
	table.insert(show.parts, instance)
	return instance
end

local function piece(show, color: Color3): BasePart
	local part = keep(show, VFX.ghostPart(Vector3.new(0.1, 0.1, 0.1), CFrame.new(0, -1000, 0), color))
	part.Transparency = 1
	return part
end

-- A flat ring of air running out along the floor (the engine's shockwave texture as one flat
-- particle, without VFX.ring's filled disc, as MeteorFX does it).
local function airRing(position: Vector3, color: Color3, fromDiameter: number, toDiameter: number, seconds: number, alpha: number?)
	if VFX.quiet then
		return
	end
	local holder = VFX.ghostPart(Vector3.new(0.2, 0.2, 0.2), CFrame.new(position), color)
	holder.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/explosion01_shockwave_main.dds"
	e.Enabled = false
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	e.EmissionDirection = Enum.NormalId.Top
	e.Speed = NumberRange.new(0.01)
	e.Lifetime = NumberRange.new(seconds)
	e.Size = NumberSequence.new({ kp(0, fromDiameter * 1.2), kp(0.35, (fromDiameter + (toDiameter - fromDiameter) * 0.75) * 1.2), kp(1, toDiameter * 1.2) })
	e.Transparency = NumberSequence.new({ kp(0, alpha or 0.05), kp(0.6, 0.45), kp(1, 1) })
	e.Color = ColorSequence.new(WHITE, color)
	e.Parent = holder
	e:Emit(1)
	Debris:AddItem(holder, seconds + 0.2)
end

-- Dust thrown flat along the floor from `spot` toward `direction` (flat), or all round when nil.
local function dust(spot: Vector3, count: number, speed: number, size: number, lifetime: number, direction: Vector3?)
	if VFX.quiet then
		return
	end
	local n = VFX.count(count)
	if VFX.reduceEffects then
		n = math.max(1, math.floor(count / 3 + 0.5))
	end
	VFX.burst(spot, "smoke", DUST, n, {
		speed = speed, spread = direction and 12 or 88, size = size, grow = 1.8, lifetime = lifetime, alpha = 0.55, drag = 3,
		accel = Vector3.new(0, 0.6, 0), orientation = direction and pointing(direction) or nil,
	})
end

-- How loud this viewer hears the move: full for the performer, fading with distance for others.
local function loudness(show): number
	local ctx = show.ctx
	if ctx.isLocal then
		return 1
	end
	local camera = workspace.CurrentCamera
	local distance = camera and (camera.CFrame.Position - ctx.origin.Position).Magnitude or 999
	return math.clamp(1 - distance / 140, 0, 1)
end

-- What sounded when (the performer's client): _G.TornadoSoundLog, for checking the sheet's timing.
local function logSound(show, kind: string, name: string, level: number, pitch: number?)
	if show.ctx.isLocal and show.log then
		table.insert(show.log, string.format("%6.1f %s %s vol %.2f pitch %.2f", show.f or 0, kind, name, level, pitch or 1))
	end
end

local function cue(show, name: string, volume: number, pitch: number?)
	local level = loudness(show) * volume
	logSound(show, "cue", name, level, pitch)
	if level > 0.03 then
		Audio.cue(name, { volume = level, pitch = pitch })
	end
end

local function play(show, name: string, volume: number, pitch: number?)
	local level = loudness(show) * volume
	logSound(show, "play", name, level, pitch)
	if level > 0.03 then
		Audio.play(name, { volume = level, pitch = pitch })
	end
end

-- The wind bed: one spinWhoosh, looped on its middle and filtered, its level and pitch set every frame.
local function windBed(show)
	local sound = Instance.new("Sound")
	sound.Name = "TornadoWind"
	sound.SoundId = "rbxassetid://9119226861"
	sound.Looped = true
	sound.PlaybackRegionsEnabled = true
	sound.LoopRegion = NumberRange.new(0.35, 1.25)
	sound.Volume = 0
	local group = SoundService:FindFirstChild("SFX")
	if group and group:IsA("SoundGroup") then
		sound.SoundGroup = group
	end
	local eq = Instance.new("EqualizerSoundEffect")
	eq.LowGain, eq.MidGain, eq.HighGain = 2, 0, -4
	eq.Parent = sound
	sound.Parent = SoundService
	show.bed, show.bedEq = sound, eq
	keep(show, sound)
end

-- Where a point of the stage is in the world (x = his right, y = up from the floor, z = behind him,
-- as the stage faced when the move began), at this character's size.
local function at(show, right: number, up: number, back: number): Vector3
	return show.stage:PointToWorldSpace(Vector3.new(right, up, back) * show.s)
end

-- The angle of a world point round the mark, in the clip's lap convention (0 = his right, 90 = in
-- front of him, counter-clockwise seen from above).
local function lapAngle(show, point: Vector3): number
	local l = show.stage:PointToObjectSpace(point)
	return math.deg(math.atan2(-l.Z, l.X))
end

-- Whether a world point sits between this client's lens and his body (head, chest or pelvis), with
-- `margin` studs of clearance round them: those bits of an arc are not drawn.
local function covers(show, point: Vector3, lens: Vector3, margin: number): boolean
	for _, part in show.body do
		if part.Parent then
			local target = part.Position
			local toTarget = target - lens
			local length = toTarget.Magnitude
			if length > 0.01 then
				local along = (point - lens):Dot(toTarget / length)
				if along > 0 and along < length then
					local closest = lens + toTarget / length * along
					if (point - closest).Magnitude < margin then
						return true
					end
				end
			end
		end
	end
	return false
end

-- A ring of the funnel: two open arcs of thin segments, the head of each bright, its tail fading.
-- Every ring's parts are made as the move starts, hidden (nothing is created on a beat).
local function makeRing(show, index: number)
	local ring = { index = index, spec = RINGS[index], segments = {} }
	for arc = 0, 1 do
		for k = 0, SEGMENTS - 1 do
			-- The move's colour, pale toward white only at the arc's leading end.
			local part = piece(show, show.color:Lerp(WHITE, 0.7 * (1 - k / SEGMENTS) ^ 3))
			table.insert(ring.segments, { part = part, arc = arc, k = k })
		end
	end
	show.spareRings[index] = ring
end

local function buildRing(show, index: number)
	local ring = show.spareRings[index]
	ring.phase, ring.born = show.ballAngle or 0, show.f
	table.insert(show.rings, ring)
	return ring
end

local function placeRing(show, ring, lens: Vector3, dt: number)
	local spec, s, f = ring.spec, show.s, show.f
	local k = smooth(ring.born, ring.born + BREATHE, f)
	local radius = lerp(spec.born[1], spec.funnel[1], k)
	local height = lerp(spec.born[2], spec.funnel[2], k)
	-- The pirouette: every ring turns half as fast again as he spins (55-62), back within two frames
	-- of the brake; the wind-up's inhale: 8% tighter, half a stud up, half as fast again (82-86).
	local spin = smooth(show.at.tuck, show.at.brake - 1, f) * (1 - smooth(show.at.brake, show.at.brake + 2, f))
	local inhale = smooth(show.at.windup, show.at.impact - 1, f)
	radius *= 1 - 0.08 * inhale
	height += 0.5 * inhale
	local rate = spec.rate * (1 + 0.5 * spin + 0.5 * inhale)
	ring.phase += rate * dt
	-- The fall: from the pound, bottom ring first, two frames apart, down to the floor in three.
	local alpha = 0
	if ring.fallAt then
		local fall = smooth(ring.fallAt, ring.fallAt + 3, f)
		height = lerp(height, 0.25, fall)
		alpha = fall
		if fall >= 1 and not ring.fronted then
			ring.fronted = true
			local center = at(show, 0, 0.25, 0)
			if ring.index > 1 then -- (ring 1's front is the leader: leaderFront)
				airRing(center, show.color, radius * 2 * s, FRONT_REACH * 2 * s, FRONT_SECONDS, 0.6 + 0.04 * ring.index)
			end
			for n = 0, 7 do
				local a = math.rad(ring.phase + n * 45)
				local dir = show.stage:VectorToWorldSpace(Vector3.new(math.cos(a), 0, -math.sin(a)))
				dust(center + dir * radius * s, 1, FRONT_REACH * s / FRONT_SECONDS * 0.8, 0.8 * s, FRONT_SECONDS * 0.8, dir)
			end
		end
	end
	-- (The wobble holds still in the eye: nothing pulses there.)
	local calm = smooth(show.at.brake, show.at.brake + 2, f) * (1 - smooth(show.at.windup, show.at.windup + 2, f))
	ring.wobbleTime = (ring.wobbleTime or f) + (f - (ring.lastF or f)) * (1 - calm)
	ring.lastF = f
	local tilt = spec.wobble and math.rad(4) * math.sin(ring.wobbleTime / 6 + ring.index) or 0
	local step = ARC_DEGREES / SEGMENTS
	local width = lerp(0.25, 0.4, ring.index / #RINGS) * s
	for _, seg in ring.segments do
		local part = seg.part
		if ring.fronted or radius < EYE then
			part.Transparency = 1
			continue
		end
		local head = ring.phase + seg.arc * (ARC_DEGREES + GAP_DEGREES)
		local a0 = math.rad(head - seg.k * step)
		local a1 = math.rad(head - (seg.k + 1) * step)
		local y0 = height + math.sin(a0) * tilt * radius
		local y1 = height + math.sin(a1) * tilt * radius
		local p0 = at(show, math.cos(a0) * radius, y0, -math.sin(a0) * radius)
		local p1 = at(show, math.cos(a1) * radius, y1, -math.sin(a1) * radius)
		local mid = (p0 + p1) / 2
		local length = (p1 - p0).Magnitude
		part.Size = Vector3.new(0.06 * s, width, length + 0.05)
		part.CFrame = CFrame.lookAt(mid, p1)
		local fade = 0.35 + 0.65 * (seg.k / SEGMENTS) ^ 0.8
		-- The eye is calm: a third dimmer from the brake; the inhale brightens them again.
		fade = 1 - (1 - fade) * math.min(1, 1 - 0.35 * calm + 0.2 * inhale)
		-- Nothing near the lens: gone within 5 studs of it, full beyond 9 (x his size).
		fade = 1 - (1 - fade) * smooth(5 * s, 9 * s, (mid - lens).Magnitude)
		fade = lerp(fade, 1, alpha)
		if covers(show, mid, lens, 1.3 * s) then
			fade = 1
		end
		part.Transparency = fade
	end
end

-- The floor's spiral bands: two arms from radius 5.5 to 12, winding out from `tuck` to `brake`.
local function buildBands(show)
	show.bands = {}
	for arm = 0, 1 do
		for k = 0, 13 do
			local part = piece(show, DUST:Lerp(show.color, 0.35))
			part.Material = Enum.Material.SmoothPlastic
			table.insert(show.bands, { part = part, arm = arm, k = k })
		end
	end
	show.bandPhase = 0
end

local function placeBands(show, dt: number)
	local f, s = show.f, show.s
	show.bandPhase += 90 * dt
	local grown = smooth(show.at.tuck, show.at.brake, f)
	local swept = show.sweptRadius or math.huge
	for _, band in show.bands do
		local t0, t1 = band.k / 14, (band.k + 1) / 14
		local part = band.part
		if t1 > grown or f >= show.at.impact + 18 then
			part.Transparency = 1
			continue
		end
		local function point(t)
			local r = lerp(5.5, 12, t)
			local a = math.rad(show.bandPhase + band.arm * 180 + t * 270)
			return r, at(show, math.cos(a) * r, 0.22, -math.sin(a) * r)
		end
		local r0, p0 = point(t0)
		local _, p1 = point(t1)
		if r0 * s < swept then
			part.Size = Vector3.new(0.6 * s * lerp(1, 0.4, t0), 0.05, (p1 - p0).Magnitude + 0.1)
			part.CFrame = CFrame.lookAt((p0 + p1) / 2, p1)
			part.Transparency = lerp(0.55, 0.85, t0)
		else
			part.Transparency = 1 -- swept away by the pound's first front
		end
	end
end

-- Confetti drawn in low, circling, then thrown out through the crowd on the pound.
local function buildConfetti(show)
	show.confetti = {}
	local rng = Random.new(5)
	for i = 1, 26 do
		local part = piece(show, CONFETTI[i % #CONFETTI + 1])
		part.Material = Enum.Material.SmoothPlastic
		part.Size = Vector3.new(0.28, 0.04, 0.18) * show.s
		table.insert(show.confetti, {
			part = part, radius = rng:NextNumber(4, 6), height = rng:NextNumber(0.4, 3.2), phase = rng:NextNumber(0, 360),
			rate = rng:NextNumber(160, 260), spin = rng:NextUnitVector() * 8, start = show.at.ring3 + rng:NextNumber(0, 10), odd = i % 2 == 1,
		})
	end
end

local function placeConfetti(show, dt: number)
	local f, s = show.f, show.s
	for _, c in show.confetti do
		local part = c.part
		if f < c.start then
			part.Transparency = 1
			continue
		end
		if c.thrown then
			c.velocity += Vector3.new(0, -60, 0) * dt
			c.position += c.velocity * dt
			c.life -= dt
			part.CFrame = CFrame.new(c.position) * CFrame.Angles(c.spin.X * c.life, c.spin.Y * c.life, c.spin.Z * c.life)
			part.Transparency = c.life > 0 and (1 - math.min(1, c.life / 0.4)) or 1
			continue
		end
		c.phase += c.rate * dt
		local inward = smooth(c.start, c.start + 12, f)
		local r = lerp(c.radius + 4, c.radius, inward)
		local a = math.rad(c.phase)
		local p = at(show, math.cos(a) * r, c.height, -math.sin(a) * r)
		part.CFrame = CFrame.new(p) * CFrame.Angles(c.spin.X * f / 30, c.spin.Y * f / 30, c.spin.Z * f / 30)
		-- The eye: none inside radius 4, every other one outside it.
		local calm = f >= show.at.brake and f < show.at.windup
		part.Transparency = (calm and (r < 4 or c.odd)) and 1 or 0.1
		if f >= show.at.impact then
			c.thrown = true
			local out = flat(p - show.center)
			out = out.Magnitude > 0.01 and out.Unit or Vector3.xAxis
			c.position = p
			c.velocity = out * Random.new():NextNumber(30, 55) * s + Vector3.new(0, Random.new():NextNumber(18, 30) * s, 0)
			c.life = 1.6
		end
	end
end

local function trailOn(show, width: number, lifetime: number, color: ColorSequence, transparency: NumberSequence)
	local part = piece(show, WHITE)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, -width / 2, 0)
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, width / 2, 0)
	a1.Parent = part
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = lifetime
	trail.FaceCamera = true
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Color = color
	trail.Transparency = transparency
	trail.WidthScale = NumberSequence.new(1, 0.1)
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
	if show.log and RunService:IsStudio() and workspace:GetAttribute("TornadoSoundLog") then -- (a test switch)
		print("[TornadoSound] " .. table.concat(show.log, " | "))
	end
	for _, instance in show.parts do
		instance:Destroy()
	end
	if show.ctx.tornado == show then
		show.ctx.tornado = nil
	end
	if show.quieted then
		quieting -= 1
		if quieting == 0 then
			VFX.quiet = quietBefore
		end
	end
end

-- Things that happen once, on a frame.
local function once(show, name: string, frame: number): boolean
	if show.f >= frame and not show.done[name] then
		show.done[name] = true
		return true
	end
	return false
end

local function step(show, dt: number)
	local ctx = show.ctx
	local u = ctx.progress()
	if not u then
		finish(show)
		return
	end
	local f = u * show.clip.duration * show.fps
	local frameDt = math.max(f - (show.f or f), 0) / show.fps -- clip seconds since the last step
	if show.log and f >= 50 and f <= 90 then
		table.insert(show.log, string.format("%6.1f dt %.1f ms", f, dt * 1000))
	end
	show.f = f
	local A = show.at
	local s = show.s
	local ball = ctx.ball
	local ballPos = ball and ball.Parent and ball.Position
	local speed = 0
	if ballPos then
		if show.lastBall and dt > 0 then
			speed = (ballPos - show.lastBall).Magnitude / dt / s
		end
		show.lastBall = ballPos
		show.ballAngle = lapAngle(show, ballPos)
	end
	show.speed = lerp(show.speed or 0, speed, math.min(1, dt * 12))

	-- SOUND (every mode) ----------------------------------------------------------------------------
	if once(show, "breath", 5) then
		cue(show, "breath", 0.35, 1.1)
	end
	if once(show, "drop", A.drop) then
		play(show, "bounce", 1.1, 0.72)
		play(show, "punch", 0.35, 0.7)
	end
	for _, w in show.whooshes do
		if once(show, "whoosh" .. w[1], w[1]) then
			cue(show, "whoosh", w[2], w[3])
		end
	end
	if once(show, "squeak1", 42) then
		cue(show, "squeak", 0.8, 1)
	end
	if once(show, "squeak2", 50) then
		cue(show, "squeak", 0.9, 0.92)
	end
	if once(show, "stomp", A.brake) then
		cue(show, "stomp", 1, 0.9)
		local venue = ctx.venue or "party"
		if ctx.isLocal then
			pcall(Audio.duck, venue, (A.windup - A.brake) / show.fps * show.timeScale)
		end
	end
	if f >= A.eye and f < A.windup then
		local tick = math.floor((f - A.eye) / 5)
		if tick ~= show.tick then
			show.tick = tick
			play(show, "click", 0.12, 1.6)
		end
	end
	if once(show, "swell", A.windup) then
		cue(show, "spinWhoosh", 0.9, 1.25)
	end
	if once(show, "crack", A.impact) then
		play(show, "punch", 1, 1.35)
		play(show, "sub", 1, 0.8)
		play(show, "boom", 0.55, 0.9)
	end
	if once(show, "slap", A.catch) then
		play(show, "bounce", 0.5, 1.4)
		ctx.slap()
	end
	for i, name in { "huss1", "huss2", "huss3" } do
		if once(show, "fwip" .. i, A[name] - 1) then
			cue(show, "whoosh", 0.55, 1.35 + 0.12 * (i - 1))
		end
	end
	if once(show, "arm", 132) then
		play(show, "bounce", 0.35, 1.2)
	end
	if once(show, "forecast", A.forecast) then
		play(show, "chime", 0.25, 0.75)
	end
	-- The wind bed: from the drop, its pitch and level following the ball 27-63, loudest on 62; cut to
	-- a fifth and muffled within two frames of the brake; a swell on the wind-up; gone on the pound.
	local bed = show.bed
	if bed then
		local level, pitch, muffle = 0, 0.8, 0
		if f >= A.drop and f < A.brake then
			local drive = math.clamp(show.speed / 40, 0, 1)
			local build = smooth(A.drop, A.ring1, f) * 0.25 + smooth(A.ring1, A.brake - 1, f) * 0.6
			level = 0.15 + build + 0.25 * drive
			pitch = 0.75 + 0.45 * smooth(A.ring1, A.brake - 1, f) + 0.15 * drive
		elseif f >= A.brake and f < A.impact then
			local cut = smooth(A.brake, A.brake + 2, f)
			level = lerp(1, 0.2, cut)
			pitch = lerp(1.3, 0.8, cut)
			muffle = cut
			local inhale = smooth(A.windup, A.impact - 1, f)
			level = lerp(level, 0.75, inhale)
			pitch = lerp(pitch, 1.2, inhale)
			muffle = lerp(muffle, 0.3, inhale)
		end
		level *= loudness(show) * 0.9
		bed.Volume = level
		local beat = math.floor(f / 3)
		if show.log and beat ~= show.bedBeat then
			show.bedBeat = beat
			table.insert(show.log, string.format("%6.1f bed vol %.2f pitch %.2f muffle %.2f", f, level, pitch, muffle))
		end
		bed.PlaybackSpeed = pitch
		show.bedEq.HighGain = lerp(-4, -36, muffle)
		show.bedEq.MidGain = lerp(0, -14, muffle)
		if level > 0.01 and not bed.IsPlaying then
			bed:Play()
		elseif level <= 0.01 and bed.IsPlaying then
			bed:Stop()
		end
	end

	-- THE LIGHTS (the performer's client only: ShowDim) ------------------------------------------------
	if ctx.isLocal and show.visual then
		if once(show, "dim", A.ring3) then
			ShowDim.set(ctx.venue or "party", 0.33, (A.ring5 - A.ring3) / show.fps * show.timeScale)
		end
		if once(show, "undim", A.impact) then
			ShowDim.release(4 / show.fps * show.timeScale)
		end
	end

	if not show.visual then
		return
	end

	-- THE PICTURE ----------------------------------------------------------------------------------------
	local camera = workspace.CurrentCamera
	local lens = camera and camera.CFrame.Position or show.center

	-- The ball's ribbon (15-54), then its streak up out of the pound (87-98).
	local ribbon = show.ribbon
	if ballPos then
		ribbon.part.CFrame = CFrame.new(ballPos)
	end
	local riding = f >= A.drop + 1 and f < A.ring5
	local rising = f >= A.impact and f < A.catch
	ribbon.trail.Enabled = riding and ballPos ~= nil
	if riding then
		ribbon.trail.Lifetime = lerp(0.05, 0.3, smooth(A.drop, A.ring5, f))
	end
	-- The rebound's streak: the brightest line in the picture, narrow and straight.
	local streak = show.streak
	if ballPos then
		streak.part.CFrame = CFrame.new(ballPos)
	end
	streak.trail.Enabled = rising and ballPos ~= nil

	-- The drop: a low ring of dust jumps out from the bounce and starts to turn.
	if once(show, "dropDust", A.drop) and ballPos then
		local spot = Vector3.new(ballPos.X, show.floorY + 0.25, ballPos.Z)
		airRing(spot, DUST, 0.6 * s, 5 * s, 4 / show.fps * show.timeScale * 2, 0.25)
		dust(spot, 8, 9 * s, 0.9 * s, 0.6)
	end

	-- The rings: born on their laps (and thrown up by his spin), falling on the pound.
	for index, spec in RINGS do
		local frame = spec.frame or ((A[spec.at] or 0) + (spec.plus or 0))
		if once(show, "ring" .. index, frame) and not (VFX.reduceEffects and not REDUCED_RINGS[index]) then
			buildRing(show, index)
		end
	end
	for _, ring in show.rings do
		if not ring.fallAt and f >= A.impact then
			ring.fallAt = A.impact + 2 * (ring.index - 1)
		end
		placeRing(show, ring, lens, frameDt)
	end

	-- The floor: dust under ring 1 (outside the eye), the bands, then swept away by the first front.
	if f >= A.ring1 and f < A.impact then
		local beat = math.floor(f / 4)
		if beat ~= show.dustBeat and not (f >= A.eye and f < A.windup) then
			show.dustBeat = beat
			local a = math.rad((show.ballAngle or 0) + 180)
			dust(at(show, math.cos(a) * 3.5, 0.25, -math.sin(a) * 3.5), 1, 2 * s, 1 * s, 0.5)
		end
	end
	if f >= A.impact then
		local t = (f - A.impact) / show.fps -- (the leader's radius, as below)
		show.sweptRadius = (t < 0.2 and lerp(3.5, 12, t / 0.2) or lerp(12, 40, 1 - (1 - math.clamp((t - 0.2) / 0.8, 0, 1)) ^ 2)) * s
	end
	placeBands(show, frameDt)
	if show.confetti then
		placeConfetti(show, frameDt)
	end

	-- The brake: one flat puff from the stamping foot. Nothing else.
	if once(show, "stampDust", A.brake) then
		local foot = ctx.character and ctx.character:FindFirstChild("RightFoot")
		if foot then
			dust(Vector3.new(foot.Position.X, show.floorY + 0.2, foot.Position.Z), 6, 6 * s, 0.7 * s, 0.4)
		end
	end

	-- The pound: sixteen streaks of dust out from radius 3 with the first front, and one knock.
	if once(show, "starburst", A.impact) then
		show.burst, show.leader = show.spareBurst, show.spareLeader
		if ctx.isLocal then
			VFX.jolt(Vector3.new(0, 0.28, 0.3), 0.25, 0.8)
		end
	end
	if show.leader then
		-- The leader: a thin bright edge from the funnel's foot across the stage's rim within six frames
		-- (radius 12), then on through the crowd to 40, slowing; a darker dust band behind it.
		local t = (f - A.impact) / show.fps
		local radius = t < 0.2 and lerp(3.5, 12, t / 0.2) or lerp(12, 40, 1 - (1 - math.clamp((t - 0.2) / 0.8, 0, 1)) ^ 2)
		local fade = smooth(0.7, 1.0, t)
		local chord = 2 * math.sin(math.pi / 48) * radius * s
		for _, seg in show.leader do
			local dir = show.stage:VectorToWorldSpace(Vector3.new(math.cos(seg.angle), 0, -math.sin(seg.angle)))
			local p = show.center + dir * radius * s + Vector3.new(0, 0.3, 0)
			seg.part.Size = Vector3.new(0.3 * s, 0.05, chord + 0.1)
			seg.part.CFrame = CFrame.lookAt(p, p + Vector3.yAxis:Cross(dir))
			local near = smooth(5 * s, 9 * s, (p - lens).Magnitude)
			seg.part.Transparency = 1 - (1 - (0.05 + 0.95 * fade)) * near
		end
		local beat = math.floor(f / 2)
		if t < 0.6 and beat ~= show.leaderBeat then
			show.leaderBeat = beat
			for n = 0, 7 do
				local a = n / 8 * TAU + beat
				local dir = show.stage:VectorToWorldSpace(Vector3.new(math.cos(a), 0, -math.sin(a)))
				dust(show.center + dir * math.max(radius - 1.5, 3) * s + Vector3.new(0, 0.2, 0), 1, 6 * s, 0.7 * s, 0.35, dir)
			end
		end
		-- The sixteen streaks: straight lines out from radius 3, to 16 studs in six frames, gone by 14.
		local grow = smooth(0, 0.2, t)
		for _, ray in show.burst do
			local dir = show.stage:VectorToWorldSpace(Vector3.new(math.cos(ray.angle), 0, -math.sin(ray.angle)))
			local length = (13 * grow + 0.1) * s
			local p = show.center + dir * (3 * s + length / 2) + Vector3.new(0, 0.28, 0)
			ray.part.Size = Vector3.new(0.22 * s, 0.05, length)
			ray.part.CFrame = CFrame.lookAt(p, p + dir)
			ray.part.Transparency = 0.15 + 0.85 * smooth(0.25, 0.47, t)
		end
	end

	-- The catch, and the three strokes' gust rings at the ball's height.
	if once(show, "catchRing", A.catch) and ballPos then
		airRing(ballPos, WHITE, 0.4 * s, 4 * s, 4 / show.fps * show.timeScale, 0.2)
	end
	for i, name in { "huss1", "huss2", "huss3" } do
		if once(show, "gust" .. i, A[name]) and ballPos then
			airRing(Vector3.new(show.center.X, ballPos.Y, show.center.Z), show.color, 1.5 * s, (4 + 2 * i) * 2 * s, 8 / show.fps * show.timeScale, 0.3)
		end
	end
end

-- Starts the move's effects as its clip starts (Moves: begin). ctx is CharacterFX's.
function TornadoFX.begin(ctx)
	local clip = ctx.clip
	if not clip then
		return
	end
	local show = { ctx = ctx, clip = clip, parts = {}, rings = {}, done = {}, fps = clip.fps }
	ctx.tornado = show
	show.visual = not (DevFlags.tornadoCameraOnly or VFX.quiet)
	if DevFlags.tornadoCameraOnly then
		if quieting == 0 then
			quietBefore = VFX.quiet
		end
		quieting += 1
		show.quieted = true
		VFX.quiet = true
	end
	show.s = ctx.reach or 1
	show.timeScale = (ctx.duration or clip.duration) / clip.duration
	show.at = {}
	for name, frame in EVENT_FRAMES do
		local seconds = clip:eventTime(name)
		show.at[name] = seconds and seconds * clip.fps or frame
	end
	show.color = ctx.color or Color3.fromRGB(120, 255, 210)
	show.stage = CFrame.new(ctx.ground) * ctx.origin.Rotation
	show.center = ctx.ground
	show.floorY = ctx.ground.Y
	show.body = {}
	for _, name in { "Head", "UpperTorso", "LowerTorso" } do
		local part = ctx.character and ctx.character:FindFirstChild(name)
		if part then
			table.insert(show.body, part)
		end
	end
	-- The whooshes of the laps and the lasso: each a semitone up on the last.
	show.whooshes = { { 17, 0.55, 0.9 }, { 29, 0.6, 0.95 }, { 38, 0.65, 1.01 }, { 45, 0.75, 1.07 }, { 50, 0.8, 1.13 } }
	windBed(show)
	if ctx.isLocal then
		show.log = {}
		_G.TornadoSoundLog = show.log
	end
	if show.visual then
		show.ribbon = trailOn(show, 0.35 * show.s, 0.1, ColorSequence.new(WHITE, show.color), NumberSequence.new({ kp(0, 0.25), kp(1, 1) }))
		show.streak = trailOn(show, 0.3 * show.s, 0.14, ColorSequence.new(WHITE), NumberSequence.new({ kp(0, 0), kp(1, 1) }))
		buildBands(show)
		show.spareRings = {}
		for index in RINGS do
			makeRing(show, index)
		end
		show.spareBurst, show.spareLeader = {}, {}
		for n = 0, 15 do
			table.insert(show.spareBurst, { part = piece(show, DUST:Lerp(WHITE, 0.45)), angle = n / 16 * TAU + 0.1 })
		end
		for n = 0, 47 do
			table.insert(show.spareLeader, { part = piece(show, WHITE:Lerp(show.color, 0.25)), angle = n / 48 * TAU })
		end
		if not VFX.reduceEffects then
			buildConfetti(show)
		end
	end
	show.connection = RunService.Heartbeat:Connect(function(dt)
		step(show, dt)
	end)
end

-- Everything hangs on the clip's frames (step); the events carry nothing of their own.
TornadoFX.events = {}

-- Everything the move plays or draws is loaded before anyone performs it, so the first show-off of a
-- session is the same as the fourth: its sounds (made once through Audio at volume 0, which builds
-- their voices), the bed's loop and the textures.
local SOUNDS_PLAYED = { "bounce", "punch", "click", "sub", "boom", "chime" }
local CUES_PLAYED = { "breath", "whoosh", "squeak", "stomp", "spinWhoosh" }
if RunService:IsClient() then
	task.delay(3, function()
		for _, name in SOUNDS_PLAYED do
			pcall(Audio.play, name, { volume = 0 })
		end
		for _, name in CUES_PLAYED do
			pcall(Audio.cue, name, { volume = 0 })
		end
		local bed = Instance.new("Sound")
		bed.SoundId = "rbxassetid://9119226861"
		local assets = { bed, "rbxasset://textures/particles/explosion01_shockwave_main.dds" }
		for _, texture in VFX.TEXTURES do
			table.insert(assets, texture)
		end
		local SoundService = game:GetService("SoundService")
		for _, sound in SoundService:GetDescendants() do
			if sound:IsA("Sound") then
				table.insert(assets, sound)
			end
		end
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(assets)
		end)
	end)
end

-- The front the crowd reacts to: from the mark, at the fronts' speed.
function TornadoFX.wave(clip)
	if not clip then
		return nil
	end
	return { right = 0, back = 0, speed = TornadoFX.WAVE_SPEED }
end

return TornadoFX
