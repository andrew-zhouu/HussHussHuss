-- Show-off moves. Each one is one of
--   * a show: choreography keyed on the body's controls and performed by ShowAnim.luau (Shows/),
--   * a clip animated in Blender and exported into Clips/ (see ClipPlayer.luau), or
--   * procedural animation: a function of normalised time u (0..1) that returns joint transforms
--     for an R15 rig plus where the ball is.
-- A move with a show or a clip keeps its procedural version as the fallback: set
-- Moves.useShows = false or Moves.useClips = false (DevTools: `shows off`, `clips off`) and it
-- plays the old way. No animation assets are uploaded.
-- A move whose clip replaced a procedural move can be rolled back: its entry names a `legacy`
-- switch in DevFlags, and while that is on the move plays the old way.
-- A move whose clip is still a pilot names a `pilot` switch instead: its clip plays only in Studio
-- while that switch is on, and otherwise the move is exactly the procedural one.
--
-- Shared timeline for every move:
--   u 0.00 - 0.58  the move itself (builds up)
--   u 0.58         IMPACT: the moment the crowd reacts (Crowd.luau uses the same fraction)
--   u 0.62 - 1.00  the finisher: HUSS. HUSS. HUSS. (CharacterFX blends into the HUSS stance)
--
-- pose fields (all optional): root, waist, neck, rs, ls (shoulders), re, le (elbows),
-- rh, lh (hips), rk, lk (knees), ra, la (ankles) as CFrames in joint space;
-- ball = Vector3(right, height above ground, back) relative to where the move started,
-- ballScale, ballSpin (radians/second). No ball field = carried in the right hand.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DevFlags = require(ReplicatedStorage.Shared.DevFlags)
local Audio = require(script.Parent.Audio)
local ClipPlayer = require(script.Parent.ClipPlayer)
local MeteorFX = require(script.Parent.MeteorFX)
local VFX = require(script.Parent.VFX)

local Moves = {}

Moves.IMPACT = 0.58
Moves.HUSS_BEATS = { 0.7, 0.8, 0.9 }
Moves.useClips = true
Moves.useShows = true

-- A show that is missing or broken must never take the game down either.
local function loadShow(name: string)
	local folder = script.Parent:FindFirstChild("Shows")
	local module = folder and folder:FindFirstChild(name)
	if not module then
		return nil
	end
	local ok, result = pcall(require, module)
	if not ok or type(result) ~= "table" or type(result.length) ~= "number" then
		warn(string.format("[Moves] show %s failed to load: %s", name, tostring(result)))
		return nil
	end
	return result
end

-- A clip that is missing or broken must never take the game down: the move falls back to its
-- procedural pose.
local function loadClip(name: string)
	local folder = script.Parent:FindFirstChild("Clips")
	local module = folder and folder:FindFirstChild(name)
	if not module then
		return nil
	end
	local ok, result = pcall(function()
		return ClipPlayer.load(require(module))
	end)
	if not ok then
		warn(string.format("[Moves] clip %s failed to load: %s", name, tostring(result)))
		return nil
	end
	return result
end

local A = CFrame.Angles
local T = CFrame.new
local sin, cos, abs, pi = math.sin, math.cos, math.abs, math.pi
local TAU = pi * 2
local LEG = 1.8

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
Moves.smooth = smooth

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Bends both legs so the feet stay under the hips; returns how far the pelvis drops.
local function legs(pose, bendR: number, bendL: number, scale: number): number
	pose.rh = A(bendR, 0, 0)
	pose.rk = A(-2 * bendR, 0, 0)
	pose.ra = A(bendR, 0, 0)
	pose.lh = A(bendL, 0, 0)
	pose.lk = A(-2 * bendL, 0, 0)
	pose.la = A(bendL, 0, 0)
	return LEG * scale * (1 - cos(math.min(bendR, bendL)))
end

local COLORS = {
	Color3.fromRGB(255, 170, 70),
	Color3.fromRGB(90, 220, 255),
	Color3.fromRGB(255, 90, 90),
	Color3.fromRGB(255, 140, 40),
	Color3.fromRGB(150, 255, 200),
	Color3.fromRGB(255, 110, 40),
	Color3.fromRGB(170, 120, 255),
	Color3.fromRGB(255, 244, 200),
}

-- (Each move's own colour: the interface lights the move's stage and card with it too.)
Moves.COLORS = COLORS

-- Shared impact: rings, dust, light, screen punch. strength 1..8 scales everything.
local function impact(ctx, strength: number)
	local ground = ctx.ground
	local color = ctx.color
	local scale = 1 + strength * 0.35
	VFX.ring(ground + Vector3.new(0, 0.3, 0), color, 4, 40 * scale, 0.7 + strength * 0.05)
	if strength >= 2 then
		task.delay(0.12, VFX.ring, ground + Vector3.new(0, 0.35, 0), Color3.new(1, 1, 1), 3, 62 * scale, 0.9)
	end
	if strength >= 4 then
		task.delay(0.24, VFX.ring, ground + Vector3.new(0, 0.4, 0), color, 3, 90 * scale, 1.1, 0.5)
		VFX.blast(ground + Vector3.new(0, 3, 0), color, 30 * scale, 0.6)
	end
	if strength >= 6 then
		VFX.pillar(ground, color, 9 * scale, 160, 1.2)
	end
	VFX.burst(ground + Vector3.new(0, 0.6, 0), "smoke", Color3.fromRGB(200, 200, 215), 14 + strength * 5, { speed = 16 + strength * 4, spread = 85, size = 2.4 + strength * 0.4, grow = 2.2, lifetime = 1.1, accel = Vector3.new(0, 2, 0), alpha = 0.5 })
	VFX.burst(ground + Vector3.new(0, 2, 0), "spark", color, 24 + strength * 10, { speed = 30 + strength * 6, size = 1.4 + strength * 0.2, lifetime = 0.9 })
	VFX.lightPop(ground + Vector3.new(0, 5, 0), color, 40 + strength * 8, 6 + strength, 0.6)
	local falloff = ctx.isLocal and 1 or math.clamp(1 - ctx.cameraDistance / 140, 0, 1)
	if falloff > 0 then
		VFX.shake((0.25 + strength * 0.12) * falloff, 0.35 + strength * 0.05)
		-- A tint of the move's colour, never enough to wash out the pose (it reached half the screen
		-- at strength 8 before the sound pass of 2026-11-24).
		VFX.flash(color, math.min(0.2, 0.08 + strength * 0.015) * falloff, 0.45)
		if ctx.isLocal then
			VFX.fovPunch(6 + strength * 2.2)
		end
	end
end

-- 1. Basic Crossover ------------------------------------------------------------------------------
local function crossover(u: number, ctx)
	local a = u / Moves.IMPACT
	local sc = ctx.scale
	local pose = {}
	if a < 1 then
		local drop = legs(pose, 0.55 * smooth(0, 0.15, a), 0.55 * smooth(0, 0.15, a), sc)
		local s = sin(a * 3 * TAU) * smooth(0, 0.12, a)
		pose.root = T(s * 1.3 * sc, -drop, 0) * A(0, 0, -s * 0.13)
		pose.waist = A(-0.36, s * 0.3, 0)
		pose.neck = A(0.22, -s * 0.2, 0)
		local right, left = math.max(0, s), math.max(0, -s)
		pose.rs = A(0.55 + right * 0.3, 0, 0.2 + right * 0.4)
		pose.re = A(0.5 + left * 0.7, 0, 0)
		pose.ls = A(0.55 + left * 0.3, 0, -(0.2 + left * 0.4))
		pose.le = A(0.5 + right * 0.7, 0, 0)
		pose.ball = Vector3.new(s * 1.75 * sc, ctx.ballRadius + 0.1 + (abs(s) ^ 1.6) * 1.75 * sc, -1.35 * sc)
		pose.ballSpin = 9
	else
		-- "Your turn." Ball out wide, other hand pointing at the crowd.
		local drop = legs(pose, 0.25, 0.1, sc)
		pose.root = T(0, -drop, 0) * A(0, 0.2, 0)
		pose.waist = A(0.06, 0.2, 0)
		pose.neck = A(0.05, -0.35, 0)
		pose.rs = A(0.25, 0, 1.3)
		pose.re = A(0.25, 0, 0)
		pose.ls = A(1.45, 0, -0.15)
		pose.le = A(0.1, 0, 0)
	end
	return pose
end

-- 2. Spin Cycle -----------------------------------------------------------------------------------
local function spinCycle(u: number, ctx)
	local a = u / Moves.IMPACT
	local sc = ctx.scale
	local pose = {}
	if a < 1 then
		local drop = legs(pose, 0.3, 0.3, sc)
		local spin = smooth(0.08, 0.96, a) * 2 * TAU
		pose.root = T(0, -drop + sin(a * pi) * 0.7 * sc, 0) * A(0, spin, 0)
		pose.waist = A(-0.1, 0, 0)
		pose.rs = A(0, 0, 1.3)
		pose.ls = A(0, 0, -1.3)
		pose.re = A(0.25, 0, 0)
		pose.le = A(0.25, 0, 0)
		local theta = a * 5 * TAU
		pose.ball = Vector3.new(cos(theta) * 2.5 * sc, (2.7 + sin(a * 3 * TAU) * 0.5) * sc, sin(theta) * 2.5 * sc)
		pose.ballSpin = 20
	else
		-- Ball spinning on one finger, other hand on the hip.
		local drop = legs(pose, 0.12, 0.2, sc)
		pose.root = T(0, -drop, 0)
		pose.waist = A(0.08, -0.15, 0)
		pose.neck = A(0.2, 0.15, 0)
		pose.rs = A(3.0, 0, 0.12)
		pose.re = A(0.1, 0, 0)
		pose.ls = A(-0.2, 0, -0.75)
		pose.le = A(1.5, 0, 0)
		pose.ball = Vector3.new(1.2 * sc, 6.75 * sc + ctx.ballRadius, -0.1 * sc)
		pose.ballSpin = 34
	end
	return pose
end

-- 3. Ankle Breaker --------------------------------------------------------------------------------
local function ankleBreaker(u: number, ctx)
	local a = u / Moves.IMPACT
	local sc = ctx.scale
	local pose = {}
	if a < 1 then
		local x, roll, ballX, ballH
		if a < 0.35 then -- hesitation dribbles on the right
			local k = a / 0.35
			x = sin(k * TAU) * 0.3
			roll = 0
			ballX = 1.5
			ballH = abs(sin(k * TAU)) * 1.9
		elseif a < 0.55 then -- hard jab left
			local k = smooth(0.35, 0.55, a)
			x = -2.4 * k
			roll = 0.32 * k
			ballX = lerp(1.5, -1.6, k)
			ballH = abs(sin(k * pi)) * 1.2 + 0.2
		elseif a < 0.82 then -- explode right
			local k = smooth(0.55, 0.82, a)
			x = lerp(-2.4, 3.4, k)
			roll = lerp(0.32, -0.5, k)
			ballX = lerp(-1.6, 2.2, k)
			ballH = abs(sin(k * pi)) * 0.9 + 0.2
		else -- step back to the middle
			local k = smooth(0.82, 1, a)
			x = lerp(3.4, 0, k)
			roll = lerp(-0.5, 0, k)
			ballX = lerp(2.2, 0.7, k)
			ballH = abs(sin(k * pi)) * 1.5
		end
		local drop = legs(pose, 0.75, 0.75, sc)
		pose.root = T(x * sc, -drop, 0) * A(0, 0, roll)
		pose.waist = A(-0.5, -roll * 0.6, 0)
		pose.neck = A(0.35, roll * 0.5, 0)
		pose.rs = A(0.7, 0, 0.3)
		pose.re = A(0.5, 0, 0)
		pose.ls = A(0.7, 0, -0.3)
		pose.le = A(0.5, 0, 0)
		pose.ball = Vector3.new((x + ballX) * sc, ctx.ballRadius + ballH * sc, -1.4 * sc)
		pose.ballSpin = 12
	else
		-- Too easy: foot on the ball, palms up.
		pose.rh = A(0.95, 0, 0.1)
		pose.rk = A(-1.25, 0, 0)
		pose.ra = A(0.3, 0, 0)
		pose.lh = A(0, 0, 0)
		pose.root = T(0, 0, 0) * A(0, -0.15, 0)
		pose.waist = A(0.1, 0, 0)
		pose.neck = A(0.1, 0.2, 0.1)
		pose.rs = A(0.4, 0, 0.95)
		pose.re = A(1.0, 0, 0)
		pose.ls = A(0.4, 0, -0.95)
		pose.le = A(1.0, 0, 0)
		pose.ball = Vector3.new(0.75 * sc, ctx.ballRadius, -1.25 * sc)
		pose.ballSpin = 0
	end
	return pose
end

-- 4. Windmill Dunk --------------------------------------------------------------------------------
local function jumpHeight(a: number, apex: number): number
	if a < 0.22 then
		return 0
	elseif a < 0.6 then
		local k = (a - 0.22) / 0.38
		return apex * (1 - (1 - k) * (1 - k))
	elseif a < 0.76 then
		return apex
	end
	local k = (a - 0.76) / 0.24
	return apex * (1 - k * k * k)
end

local function windmillDunk(u: number, ctx)
	local a = u / Moves.IMPACT
	local sc = ctx.scale
	local pose = {}
	if a < 1 then
		local h = jumpHeight(a, 13 * sc)
		local crouch = a < 0.22 and smooth(0, 0.2, a) or (1 - smooth(0.22, 0.34, a) * 0.3)
		local bend = 1.0 * crouch
		local drop = h > 0 and 0 or legs(pose, bend, bend, sc)
		if h > 0 then
			legs(pose, 0.9, 0.55, sc)
		end
		local air = smooth(0.22, 0.95, a)
		pose.root = T(0, h - drop, -air * 2 * sc) * A(lerp(0.15, -0.5, smooth(0.6, 1, a)), 0, 0)
		pose.waist = A(-0.2, 0, 0)
		-- Full windmill with the ball arm, ending overhead then slamming down.
		local arm
		if a < 0.22 then
			arm = lerp(0, -0.9, smooth(0, 0.2, a))
		elseif a < 0.78 then
			arm = lerp(-0.9, TAU + 2.9, smooth(0.22, 0.78, a))
		else
			arm = lerp(TAU + 2.9, TAU + 0.9, smooth(0.78, 1, a))
		end
		pose.rs = A(arm, 0, 0.1)
		pose.re = A(0.15, 0, 0)
		pose.ls = A(-0.4 + air * 0.5, 0, -0.9)
		pose.le = A(0.3, 0, 0)
		pose.neck = A(0.1, 0, 0)
		if a > 0.92 then -- the ball leaves the hand and hits the floor exactly on impact
			local k = (a - 0.92) / 0.08
			pose.ball = Vector3.new(0.7 * sc, lerp(h + 3 * sc, ctx.ballRadius, k), (-2 - air * 2) * sc)
		end
		pose.ballSpin = 16
	else
		local settle = smooth(Moves.IMPACT, Moves.IMPACT + 0.06, u)
		local bend = lerp(0.95, 0.35, settle)
		local drop = legs(pose, bend, bend, sc)
		pose.root = T(0, -drop, -4 * sc)
		pose.waist = A(lerp(-0.6, -0.05, settle), 0, 0)
		pose.rs = A(lerp(0.9, 0.3, settle), 0, 0.3)
		pose.ls = A(0.2, 0, -0.5)
		-- The ball rockets off the floor and comes back to the hand.
		local k = (u - Moves.IMPACT) / 0.1
		if k < 1 then
			pose.ball = Vector3.new(0.7 * sc, ctx.ballRadius + sin(k * pi) * 17 * sc, -6 * sc)
			pose.ballSpin = 30
		end
	end
	return pose
end

-- 5. Tornado Handles ------------------------------------------------------------------------------
local function tornado(u: number, ctx)
	local a = u / Moves.IMPACT
	local sc = ctx.scale
	local pose = {}
	if a < 1 then
		local h = 2.6 * sc * smooth(0, 0.3, a) * (1 - smooth(0.88, 1, a))
		local spin = a * a * 6 * TAU
		pose.root = T(0, h, 0) * A(0, spin, 0)
		pose.rh = A(1.0, 0, 0.2)
		pose.rk = A(-1.5, 0, 0)
		pose.lh = A(0.05, 0, 0)
		pose.la = A(-0.5, 0, 0)
		pose.waist = A(0.05, 0, 0)
		pose.neck = A(0.15, 0, 0)
		local lift = smooth(0, 0.4, a)
		pose.rs = A(0, 0, 1.2 + lift * 1.0)
		pose.ls = A(0, 0, -(1.2 + lift * 1.0))
		pose.re = A(0.3, 0, 0)
		pose.le = A(0.3, 0, 0)
		local theta = a * a * 9 * TAU + pi
		local radius = (3 + sin(a * pi) * 1.8) * sc
		local height = a < 0.86 and (1 + a * 8) * sc or lerp((1 + 0.86 * 8) * sc, 5 * sc, smooth(0.86, 1, a))
		pose.ball = Vector3.new(cos(theta) * radius, height, sin(theta) * radius)
		pose.ballSpin = 40
	else
		local drop = legs(pose, 0.2, 0.2, sc)
		pose.root = T(0, -drop, 0)
		pose.rs = A(2.9, 0, 0.35)
		pose.ls = A(2.9, 0, -0.35)
		pose.re = A(0.2, 0, 0)
		pose.le = A(0.2, 0, 0)
		pose.neck = A(0.35, 0, 0)
		pose.waist = A(0.12, 0, 0)
	end
	return pose
end

-- 6. Meteor Dunk ----------------------------------------------------------------------------------
local function meteorHeight(a: number, apex: number): number
	if a < 0.18 then
		return 0
	elseif a < 0.42 then
		local k = (a - 0.18) / 0.24
		return apex * (1 - (1 - k) ^ 3)
	elseif a < 0.72 then
		return apex
	end
	local k = (a - 0.72) / 0.28
	return apex * (1 - k * k)
end

local function meteorDunk(u: number, ctx)
	local a = u / Moves.IMPACT
	local sc = ctx.scale
	local pose = {}
	if a < 1 then
		local h = meteorHeight(a, 75 * sc)
		if h <= 0 then
			local bend = 1.05 * smooth(0, 0.16, a)
			local drop = legs(pose, bend, bend, sc)
			pose.root = T(0, -drop, 0)
			pose.waist = A(-0.45 * smooth(0, 0.16, a), 0, 0)
			pose.rs = A(-0.9, 0, 0.2)
			pose.ls = A(-0.9, 0, -0.2)
		else
			local diving = smooth(0.5, 0.72, a)
			legs(pose, 0.15 + diving * 0.5, 0.15, sc)
			pose.root = T(0, h, 0) * A(-diving * 2.2, 0, 0)
			pose.rs = A(3.0, 0, 0.05)
			pose.ls = A(lerp(0.1, -0.6, diving), 0, -0.4)
			pose.neck = A(0.3, 0, 0)
		end
		pose.ballSpin = 10
	else
		-- Three-point landing.
		pose.rh = A(1.45, 0, 0.1)
		pose.rk = A(-2.0, 0, 0)
		pose.lh = A(-0.35, 0, 0)
		pose.lk = A(-1.3, 0, 0)
		pose.root = T(0, -1.25 * sc, 0)
		pose.waist = A(-0.5, 0, 0)
		pose.neck = A(-0.35, 0, 0)
		pose.rs = A(0.75, 0, 0.15)
		pose.re = A(0.1, 0, 0)
		pose.ls = A(-0.5, 0, -1.15)
		pose.le = A(0.2, 0, 0)
	end
	return pose
end

-- 7. Galaxy Dribble -------------------------------------------------------------------------------
local function galaxy(u: number, ctx)
	local a = u / Moves.IMPACT
	local sc = ctx.scale
	local pose = {}
	local h = 4.2 * sc * smooth(0, 0.25, a) * (1 - smooth(0.6, 0.68, u))
	local floatBob = sin(u * 9) * 0.25 * sc
	pose.root = T(0, h + floatBob, 0) * A(0, smooth(0, 1, a) * TAU, 0)
	local sit = smooth(0.05, 0.3, a) * (1 - smooth(0.6, 0.66, u))
	pose.rh = A(1.35 * sit, 0, 0.65 * sit)
	pose.rk = A(-2.1 * sit, 0, 0)
	pose.lh = A(1.35 * sit, 0, -0.65 * sit)
	pose.lk = A(-2.1 * sit, 0, 0)
	pose.waist = A(0.05, 0, 0)
	pose.neck = A(0.12, 0, 0)
	pose.rs = A(0.55 * sit, 0, 0.75 * sit)
	pose.re = A(0.85 * sit, 0, 0)
	pose.ls = A(0.55 * sit, 0, -0.75 * sit)
	pose.le = A(0.85 * sit, 0, 0)
	if a < 1 then
		local theta = a * 4 * TAU
		local radius = lerp(2.4, 0.9, smooth(0.85, 1, a)) * sc
		pose.ball = Vector3.new(cos(theta) * radius, h + 3.4 * sc + sin(theta * 0.5) * 0.6 * sc, sin(theta) * radius)
		pose.ballSpin = 12
	end
	return pose
end

-- 8. ASCENSION ------------------------------------------------------------------------------------
local function ascension(u: number, ctx)
	local sc = ctx.scale
	local pose = {}
	local up = smooth(0.03, 0.4, u) * (1 - smooth(0.62, 0.72, u))
	local h = 10 * sc * up + sin(u * 11) * 0.3 * sc * up
	pose.root = T(0, h, 0) * A(-0.12 * up, 0, 0)
	pose.waist = A(0.28 * up, 0, 0)
	pose.neck = A(0.5 * up, 0, 0)
	pose.rs = A(0, 0, 1.95 * up)
	pose.ls = A(0, 0, -1.95 * up)
	pose.re = A(0.2 * up, 0, 0)
	pose.le = A(0.2 * up, 0, 0)
	pose.rh = A(0.1 * up, 0, 0.06)
	pose.lh = A(-0.1 * up, 0, -0.06)
	pose.ra = A(-0.6 * up, 0, 0)
	pose.la = A(-0.6 * up, 0, 0)
	if u < 0.66 then
		pose.ball = Vector3.new(0, h + (7.5 + sin(u * 14) * 0.3) * sc, 0)
		pose.ballScale = 1 + 3.4 * smooth(0.08, 0.56, u)
		pose.ballSpin = 3
	end
	return pose
end

-- Cues: { u, function(ctx) } fired once as the move passes u ----------------------------------------
local function dribbleDust(ctx, offset: Vector3)
	VFX.burst(ctx.ground + ctx.origin:VectorToWorldSpace(offset) + Vector3.new(0, 0.4, 0), "smoke", Color3.fromRGB(190, 190, 205), 4, { speed = 7, spread = 80, size = 1.2, grow = 2, lifetime = 0.5, alpha = 0.6, accel = Vector3.new(0, 1, 0) })
end

-- A point on the floor given in a clip's own space (studs right, studs behind the performer).
-- ctx.reach scales it the same way the clip's motion is scaled to the avatar.
local function floorAt(ctx, right: number, back: number): Vector3
	return ctx.ground + ctx.origin:VectorToWorldSpace(Vector3.new(right * ctx.reach, 0, back * ctx.reach))
end

-- How loud a move's own sounds are for this viewer: full for the performer, fading with distance
-- for everyone else.
local function loudness(ctx): number
	return ctx.isLocal and 1 or math.clamp(1 - ctx.cameraDistance / 140, 0, 1)
end

local function sound(ctx, name: string, volume: number, pitch: number?)
	local level = loudness(ctx) * volume
	if level > 0.03 then
		Audio.play(name, { volume = level, pitch = pitch })
	end
end

-- A move's signature: a cue from the sound palette (SoundBank). Every move sounds like itself, in
-- three families: the street moves (1-3) are the court, sneakers squeaking and the ball snapping
-- through; the power moves (4-6) are air and force, wind and fire; the sky moves (7-8) shimmer and
-- land on an orchestra. Returns false with the classic sounds on (Audio.classic), so the caller
-- plays what the move had before.
local function signature(ctx, name: string, volume: number, pitch: number?): boolean
	if Audio.classic then
		return false
	end
	local level = loudness(ctx) * volume
	if level > 0.03 then
		Audio.cue(name, { volume = level, pitch = pitch })
	end
	return true
end

-- Camera effects are for the performer, and softly for someone standing close.
local function felt(ctx): number
	return ctx.isLocal and 1 or math.clamp(1 - ctx.cameraDistance / 60, 0, 1) * 0.5
end

-- METEOR DUNK (clip; the previous procedural move is the rollback: DevFlags.meteorDunkLegacy).
-- Its effects and sound are MeteorFX's, made with these same helpers.
MeteorFX.use({ sound = sound, signature = signature, felt = felt, floorAt = floorAt })
local meteorClip = loadClip("MeteorDunk")
if meteorClip then
	-- Its flight is designed against the venues' heights (through the ring, under the roof): it
	-- keeps the clip's own altitude above the takeoff on every avatar (ClipPlayer:keepAltitude).
	meteorClip:keepAltitude("takeoff")
end

-- The pilots: moves rebuilt as clips that play only in Studio while their DevFlags switch is on
-- (`pilot`): TORNADO HANDLES (5), GALAXY DRIBBLE (7), ASCENSION (8). Each brings its clip, if the file
-- exists, and its effects module (begin, events, wave, in MeteorFX's shape), if that exists. Without
-- them, or with the switch off, the move is exactly the procedural one.
local function loadFX(name: string)
	local module = script.Parent:FindFirstChild(name)
	if not module then
		return nil
	end
	local ok, result = pcall(require, module)
	if not ok or type(result) ~= "table" then
		warn(string.format("[Moves] %s failed to load: %s", name, tostring(result)))
		return nil
	end
	return result
end

local function pilot(entry, switch: string, clipName: string, fxName: string)
	local clip = loadClip(clipName)
	local fx = loadFX(fxName)
	entry.pilot = switch
	entry.clip = clip
	if fx then
		entry.begin = fx.begin
		entry.events = fx.events
		entry.wave = fx.wave and fx.wave(clip) or nil
	end
	return entry
end

-- WINDMILL DUNK (clip). Event names are the markers in assets/blender/animations/windmill_dunk.py,
-- and the positions are where that file puts the ball and the feet. Everything here hangs off the
-- move's own timeline, so picture, sound and crowd stay together.
local WINDMILL_SLAM = { right = 0.85, back = -3.2 } -- where the ball is driven into the floor
Moves.WINDMILL_WAVE_SPEED = 36 -- studs per second: the shockwave the crowd reacts to
local WINDMILL_WAVE_REACH = 62

local windmillEvents = {
	pound = function(ctx)
		local spot = floorAt(ctx, 1.78, -1.44)
		VFX.burst(spot + Vector3.new(0, 0.3, 0), "smoke", Color3.fromRGB(190, 190, 205), 5, { speed = 8, spread = 80, size = 1.2, grow = 2, lifetime = 0.45, alpha = 0.6, accel = Vector3.new(0, 1, 0) })
		ctx.bounce(spot)
	end,
	land = function(ctx)
		VFX.burst(floorAt(ctx, 0, 1.5) + Vector3.new(0, 0.3, 0), "smoke", Color3.fromRGB(190, 190, 205), 6, { speed = 9, spread = 85, size = 1.4, grow = 2, lifetime = 0.5, alpha = 0.55, accel = Vector3.new(0, 1, 0) })
		sound(ctx, "punch", 0.35, 0.7)
	end,
	takeoff = function(ctx)
		local spot = floorAt(ctx, 0, 1.5)
		VFX.ring(spot + Vector3.new(0, 0.3, 0), Color3.new(1, 1, 1), 3, 24, 0.45)
		VFX.burst(spot + Vector3.new(0, 0.4, 0), "smoke", Color3.fromRGB(200, 200, 215), 10, { speed = 13, spread = 85, size = 1.8, grow = 2.2, lifetime = 0.7, alpha = 0.6, accel = Vector3.new(0, 2, 0) })
		if not signature(ctx, "whoosh", 0.8, 0.8) then
			sound(ctx, "whoosh", 0.8, 0.75)
		end
		signature(ctx, "squeak", 0.7, 0.9)
		if ctx.isLocal then
			VFX.jolt(Vector3.new(0, 0.2, 0), 0.25)
		end
	end,
	rise = function(ctx)
		-- A moon behind him from the moment he leaves the floor until the smash, so the whole flight
		-- is a clean shape whatever the avatar wears and however dark the venue is behind him.
		ctx.backlight(0.35, 0.96, 0.12)
	end,
	apex = function(ctx)
		-- The hang: the world goes quiet and grey for a moment. The colour comes back with the hit.
		if ctx.isLocal then
			VFX.grade(0.16, -0.45, -0.05, 0.35)
		end
	end,
	whip = function(ctx)
		if not signature(ctx, "spinWhoosh", 0.8, 1.2) then
			sound(ctx, "whoosh", 1, 1.25)
		end
	end,
	impact = function(ctx)
		local spot = floorAt(ctx, WINDMILL_SLAM.right, WINDMILL_SLAM.back)
		local color = ctx.color
		-- On the floor: a crater that cools, two tight rings, and the wave that travels to the crowd.
		-- The camera is a few studs from this spot, so everything here is small, low and short. The
		-- landing pose is the picture: nothing may cover it, and nothing may white the frame out.
		VFX.crater(spot, color, 1.3 * ctx.reach, 1.6)
		VFX.ring(spot + Vector3.new(0, 0.3, 0), Color3.new(1, 1, 1), 2, 22, 0.3)
		task.delay(0.07, VFX.ring, spot + Vector3.new(0, 0.32, 0), color, 3, 40, 0.5)
		VFX.wave(spot, color, Moves.WINDMILL_WAVE_SPEED, WINDMILL_WAVE_REACH, 1.2)
		-- Sparks go up, away from the lens, and are gone in a third of a second.
		VFX.burst(spot + Vector3.new(0, 0.6, 0), "spark", color, 18, { speed = 30, spread = 38, size = 0.7, lifetime = 0.4, drag = 2 })
		VFX.burst(spot + Vector3.new(0, 0.4, 0), "spark", Color3.new(1, 1, 1), 8, { speed = 40, spread = 60, size = 0.5, lifetime = 0.25, drag = 4 })
		VFX.pillar(spot, Color3.new(1, 1, 1):Lerp(color, 0.5), 0.4, 46, 0.22) -- the line the ball leaves on
		-- A skirt of dust that stays low and near the ball. The camera holds on him for a quarter of
		-- a second after this (he looks up), a few studs away: anything thicker, faster or brighter
		-- rolls over the lens and he is gone.
		VFX.burst(spot + Vector3.new(0, 0.3, 0), "smoke", Color3.fromRGB(215, 215, 228), 8, { speed = 9, spread = 82, size = 1.0, grow = 1.6, lifetime = 0.4, alpha = 0.4, drag = 5, accel = Vector3.new(0, 1, 0) })
		VFX.lightPop(spot + Vector3.new(0, 2, 0), color, 18, 2, 0.28)
		local strength = felt(ctx)
		if strength > 0 then
			VFX.grade(0, 0.25, 0.02, 0.05) -- colour snaps back, a touch hot
			task.delay(0.35, VFX.grade, 0, 0, 0, 0.5)
			VFX.flash(color, 0.1 * strength, 0.14)
			-- Up and back first, never down: the lens is close to the floor.
			VFX.jolt(Vector3.new(0, 0.32 * strength, 0.4 * strength), 0.32, 1.1 * strength)
			VFX.fovPunch(4 * strength)
		end
		sound(ctx, "sub", 0.9)
	end,
	catch = function(ctx)
		ctx.slap()
		sound(ctx, "bounce", 0.9, 1.35)
	end,
	stomp = function(ctx)
		local spot = floorAt(ctx, 0.8, -1.45)
		VFX.ring(spot + Vector3.new(0, 0.3, 0), ctx.color, 2.5, 22, 0.4)
		VFX.burst(spot + Vector3.new(0, 0.3, 0), "smoke", Color3.fromRGB(200, 200, 215), 6, { speed = 10, spread = 85, size = 1.5, grow = 2, lifetime = 0.45, alpha = 0.6, accel = Vector3.new(0, 1, 0) })
		sound(ctx, "punch", 0.7, 0.9)
		if ctx.isLocal then
			VFX.jolt(Vector3.new(0, 0.22, 0), 0.22)
		end
	end,
}

-- The big moment of a move performed by ShowAnim. The pose is the picture, so nothing here may
-- cover it: a ring on the floor, dust, a few sparks, a nudge of the camera. No flash, no white-out.
-- right/back: where it happens, in the move's own space (studs on the reference body).
local function accent(ctx, strength: number, right: number?, back: number?)
	local spot = ctx.ground + ctx.origin:VectorToWorldSpace(Vector3.new((right or 0) * (ctx.mirror or 1), 0, back or 0) * ctx.scale)
	local color = ctx.color
	-- Small: the camera is a few studs from this spot and low, and a wide ring rolls over the lens.
	VFX.ring(spot + Vector3.new(0, 0.3, 0), color, 2.5, 12 + strength * 3, 0.4)
	if strength >= 2 then
		task.delay(0.1, VFX.ring, spot + Vector3.new(0, 0.32, 0), Color3.new(1, 1, 1), 1.5, 16 + strength * 4, 0.5)
	end
	VFX.burst(spot + Vector3.new(0, 0.4, 0), "smoke", Color3.fromRGB(200, 200, 215), 6 + strength * 2, { speed = 10, spread = 84, size = 1.4, grow = 2, lifetime = 0.6, alpha = 0.45, drag = 4, accel = Vector3.new(0, 1, 0) })
	VFX.burst(spot + Vector3.new(0, 0.6, 0), "spark", color, 10 + strength * 4, { speed = 24, spread = 50, size = 0.7, lifetime = 0.35, drag = 3 })
	VFX.lightPop(spot + Vector3.new(0, 2, 0), color, 16, 1.5, 0.3)
	local strengthFelt = felt(ctx)
	if strengthFelt > 0 then
		VFX.shake((0.12 + strength * 0.05) * strengthFelt, 0.25)
		if ctx.isLocal then
			VFX.fovPunch(2 + strength)
		end
	end
end

Moves.list = {
	{
		pose = crossover,
		show = loadShow("BasicCrossover"),
		-- Bodies for the events the show names. Bounces and catches are announced by CharacterFX.
		-- The snap: the ball whips across low, sneakers bite the floor.
		trail = 0.2,
		showEvents = {
			cross = function(ctx)
				if not signature(ctx, "whoosh", 0.5, 1.35) then
					sound(ctx, "whoosh", 0.5, 1.5)
				end
				signature(ctx, "squeak", 0.75)
			end,
			impact = function(ctx) accent(ctx, 1, -2.4, -0.3) end,
		},
		cues = {
			{ 0.1, function(ctx) dribbleDust(ctx, Vector3.new(0, 0, -1.3)) end },
			{ 0.2, function(ctx) dribbleDust(ctx, Vector3.new(0, 0, -1.3)) end },
			{ 0.3, function(ctx) dribbleDust(ctx, Vector3.new(0, 0, -1.3)) end },
			{ 0.4, function(ctx) dribbleDust(ctx, Vector3.new(0, 0, -1.3)) end },
			{ 0.5, function(ctx) dribbleDust(ctx, Vector3.new(0, 0, -1.3)) end },
			{ Moves.IMPACT, function(ctx) impact(ctx, 1) end },
		},
	},
	{
		pose = spinCycle,
		show = loadShow("SpinCycle"),
		-- The swirl: a turn of air round him, a ring of it at his feet.
		trail = 0.32,
		showEvents = {
			spin = function(ctx)
				if not signature(ctx, "spinWhoosh", 0.65, 1.1) then
					sound(ctx, "whoosh", 0.6, 1.2)
				end
				signature(ctx, "squeak", 0.5, 1.1)
				VFX.ring(ctx.ground + Vector3.new(0, 0.3, 0), ctx.color, 2, 10 * ctx.scale, 0.35)
			end,
			impact = function(ctx) accent(ctx, 2) end,
		},
		cues = {
			{ 0.08, function(ctx) VFX.ring(ctx.ground + Vector3.new(0, 0.3, 0), ctx.color, 3, 16, 0.5) end },
			{ 0.3, function(ctx) VFX.ring(ctx.ground + Vector3.new(0, 0.3, 0), ctx.color, 3, 20, 0.5) end },
			{ Moves.IMPACT, function(ctx) impact(ctx, 2) end },
		},
	},
	{
		pose = ankleBreaker,
		show = loadShow("AnkleBreaker"),
		-- The cut: a burst, a long skid you can hear, and a landing with weight in it.
		trail = 0.26,
		showEvents = {
			burst = function(ctx)
				if not signature(ctx, "whoosh", 0.7, 1.1) then
					sound(ctx, "whoosh", 0.7, 1.1)
				end
				signature(ctx, "squeak", 0.8, 1.05)
			end,
			skid = function(ctx)
				dribbleDust(ctx, Vector3.new(2.5 * (ctx.mirror or 1), 0, -1.4))
				signature(ctx, "squeak", 1, 0.85)
			end,
			impact = function(ctx) accent(ctx, 3, 2.7, -1.4) end,
			land = function(ctx)
				dribbleDust(ctx, Vector3.zero)
				if not signature(ctx, "body", 0.9, 0.9) then
					sound(ctx, "punch", 0.35, 0.8)
				end
			end,
		},
		cues = {
			{ 0.2, function(ctx) dribbleDust(ctx, Vector3.new(-2.4, 0, -1)) VFX.shake(ctx.isLocal and 0.15 or 0, 0.2) end },
			{ 0.33, function(ctx) dribbleDust(ctx, Vector3.new(3.4, 0, -1)) VFX.ring(ctx.ground + ctx.origin:VectorToWorldSpace(Vector3.new(3.4, 0.3, 0)), ctx.color, 2, 18, 0.45) end },
			{ Moves.IMPACT, function(ctx) impact(ctx, 3) end },
		},
	},
	{
		pose = windmillDunk,
		clip = loadClip("WindmillDunk"),
		events = windmillEvents,
		trail = 0.4,
		-- The shockwave the crowd reacts to: where it starts (clip space) and how fast it travels.
		wave = { right = WINDMILL_SLAM.right, back = WINDMILL_SLAM.back, speed = Moves.WINDMILL_WAVE_SPEED },
		cues = {
			{ 0.13, function(ctx) VFX.ring(ctx.ground + Vector3.new(0, 0.3, 0), Color3.new(1, 1, 1), 3, 26, 0.5) dribbleDust(ctx, Vector3.zero) end },
			{ Moves.IMPACT, function(ctx)
				local spot = ctx.ground + ctx.origin:VectorToWorldSpace(Vector3.new(0, 0, -5 * ctx.scale))
				impact({ ground = spot, color = ctx.color, isLocal = ctx.isLocal, cameraDistance = ctx.cameraDistance, origin = ctx.origin, scale = ctx.scale }, 4)
			end },
		},
	},
	{
		pose = tornado,
		-- A pilot (below the list: pilot, clip, begin, events, wave). With the switch off, or no clip,
		-- the move is exactly the procedural one here (pose, cues, the shared camera, Moves.IMPACT,
		-- the crowd's script).
		-- The clip turns back to the crowd until frame 141 and holds the stance 141-143, so its
		-- end blend is those last two frames (CharacterFX: clipBlendOut, the rule for a turned body).
		clipBlendOut = 2 / 30,
		-- The storm: one long turn of wind that winds up to the hit.
		trail = 0.45,
		cues = {
			{ 0.05, function(ctx)
				signature(ctx, "spinWhoosh", 0.9, 0.8)
				-- Dust devil for the length of the spin.
				local base = VFX.ghostPart(Vector3.new(8, 0.4, 8), CFrame.new(ctx.ground + Vector3.new(0, 0.4, 0)), ctx.color)
				base.Transparency = 1
				local e = Instance.new("ParticleEmitter")
				e.Texture = VFX.TEXTURES.smoke
				e.Color = ColorSequence.new(Color3.fromRGB(220, 255, 240), ctx.color)
				e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 5) })
				e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
				e.Lifetime = NumberRange.new(0.8, 1.3)
				e.Rate = 60
				e.Speed = NumberRange.new(14, 22)
				e.SpreadAngle = Vector2.new(18, 18)
				e.RotSpeed = NumberRange.new(300, 500)
				e.EmissionDirection = Enum.NormalId.Top
				e.LightEmission = 0.4
				e.Parent = base
				task.delay(ctx.duration * 0.5, function()
					e.Enabled = false
					task.wait(1.5)
					base:Destroy()
				end)
			end },
			{ 0.25, function(ctx)
				VFX.ring(ctx.ground + Vector3.new(0, 0.3, 0), ctx.color, 4, 30, 0.6)
				signature(ctx, "whoosh", 0.6, 0.85)
			end },
			{ 0.4, function(ctx)
				VFX.ring(ctx.ground + Vector3.new(0, 0.3, 0), ctx.color, 4, 40, 0.6)
				signature(ctx, "spinWhoosh", 0.8, 1.15)
			end },
			{ Moves.IMPACT, function(ctx) impact(ctx, 5) end },
		},
	},
	{
		pose = meteorDunk,
		-- The clip with its own camera per venue, MeteorFX's effects from its first frame (begin)
		-- and events, and the shockwave the crowd reacts to. With DevFlags.meteorDunkLegacy on,
		-- everything below `trail` is the previous move instead (pose and cues).
		legacy = "meteorDunkLegacy",
		clip = meteorClip,
		begin = MeteorFX.begin,
		events = MeteorFX.events,
		wave = MeteorFX.wave(meteorClip),
		-- The meteor: the ball catches fire on the way up and comes down burning.
		trail = 0.5,
		cues = {
			{ 0.1, function(ctx)
				VFX.ring(ctx.ground + Vector3.new(0, 0.3, 0), Color3.new(1, 1, 1), 4, 46, 0.6)
				VFX.pillar(ctx.ground, ctx.color, 5, 150, 0.9)
				VFX.shake(ctx.isLocal and 0.5 or 0, 0.4)
				signature(ctx, "fireWhoosh", 0.9)
				if ctx.ballEffect then
					ctx.ballEffect("fire", ctx.color, 40, ctx.duration * 0.5)
				end
			end },
			{ 0.44, function(ctx)
				VFX.pillar(ctx.ground, Color3.fromRGB(255, 200, 120), 7, 170, 0.5)
				signature(ctx, "fireWhoosh", 1, 0.8)
			end },
			{ Moves.IMPACT, function(ctx)
				impact(ctx, 6)
				local crater = VFX.ghostPart(Vector3.new(0.1, 26, 26), CFrame.new(ctx.ground + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 120, 30))
				crater.Shape = Enum.PartType.Cylinder
				crater.Transparency = 0.25
				game:GetService("TweenService"):Create(crater, TweenInfo.new(2.6), { Transparency = 1 }):Play()
				game:GetService("Debris"):AddItem(crater, 2.8)
			end },
		},
	},
	{
		pose = galaxy,
		-- The pilot clip (GalaxyDribble) holds the exact stance on its last frames, facing the crowd:
		-- its end blend is the last two (CharacterFX: clipBlendOut).
		clipBlendOut = 2 / 30,
		-- The sky: planets come out with a shimmer, the stars chime, the hit is an orchestra.
		trail = 0.6,
		cues = {
			{ 0.06, function(ctx)
				ctx.spawnPlanets(8)
				if not Audio.classic then
					sound(ctx, "shimmer", 0.7)
				end
			end },
			{ 0.2, function(ctx)
				VFX.burst(ctx.ground + Vector3.new(0, 8, 0), "spark", ctx.color, 60, { speed = 26, size = 1, lifetime = 2.2, drag = 2, accel = Vector3.zero })
				if not Audio.classic then
					sound(ctx, "chime", 0.45, 1.2)
				end
			end },
			{ 0.4, function(ctx)
				VFX.burst(ctx.ground + Vector3.new(0, 8, 0), "spark", Color3.new(1, 1, 1), 60, { speed = 34, size = 0.9, lifetime = 2, drag = 2, accel = Vector3.zero })
				if not Audio.classic then
					sound(ctx, "chime", 0.5, 1.5)
				end
			end },
			{ Moves.IMPACT, function(ctx)
				impact(ctx, 7)
				VFX.blast(ctx.ground + Vector3.new(0, 8, 0), Color3.new(1, 1, 1), 120, 0.9)
				signature(ctx, "stab", 0.8)
			end },
		},
	},
	{
		pose = ascension,
		-- A pilot (below the list: pilot, clip, begin, events, wave). With the switch off, or no clip,
		-- the move is exactly the procedural one here. The clip holds the stance on its last three
		-- frames, so its end blend is two frames (CharacterFX: clipBlendOut).
		clipBlendOut = 2 / 30,
		-- The ascent: a drum roll all the way up, and the whole orchestra when he comes down.
		trail = 0.6,
		cues = {
			{ 0.04, function(ctx)
				local column = VFX.pillar(ctx.ground, ctx.color, 16, 220, ctx.duration * 0.62)
				column.Transparency = 0.8
				signature(ctx, "drumRoll", 0.8)
			end },
			{ 0.2, function(ctx) VFX.ring(ctx.ground + Vector3.new(0, 0.3, 0), ctx.color, 6, 70, 1) end },
			{ 0.32, function(ctx) VFX.ring(ctx.ground + Vector3.new(0, 0.3, 0), ctx.color, 6, 100, 1) VFX.shake(ctx.isLocal and 0.3 or 0, 0.5) end },
			{ 0.44, function(ctx) VFX.ring(ctx.ground + Vector3.new(0, 0.3, 0), ctx.color, 6, 130, 1) VFX.shake(ctx.isLocal and 0.45 or 0, 0.5) end },
			{ Moves.IMPACT, function(ctx)
				impact(ctx, 8)
				VFX.blast(ctx.ground + Vector3.new(0, 14, 0), Color3.new(1, 1, 1), 220, 1.1)
				-- The sky lights up in his colour. (A white flash at 0.9 used to wipe the screen here,
				-- pose and all, until the sound pass of 2026-11-24.)
				VFX.lightPop(ctx.ground + Vector3.new(0, 14, 0), ctx.color, 120, 10, 1.1)
				signature(ctx, "stab", 1)
			end },
		},
	},
}

-- The pilots (see pilot above): the clip and its effects module, each only if its file exists.
pilot(Moves.list[5], "tornadoPilot", "TornadoHandles", "TornadoFX")
-- Galaxy's pilot is SOLAR, or FIRST LIGHT while DevFlags.galaxyFirstLight is on (`galaxy firstlight on|off`).
local galaxyPilots = { [false] = pilot({}, "galaxyPilot", "GalaxySolar", "SolarFX"), [true] = pilot({}, "galaxyPilot", "GalaxyDribble", "GalaxyFX") }
local function galaxyPilot()
	local v, entry = galaxyPilots[DevFlags.galaxyFirstLight == true], Moves.list[7]
	entry.pilot, entry.clip, entry.begin, entry.events, entry.wave = v.pilot, v.clip, v.begin, v.events, v.wave
end
galaxyPilot()
-- ASCENSION's pilot is GLORY (AscensionGlory, GloryFX); DevFlags.ascensionMirrorBall makes it THE MIRROR
-- BALL (Ascension, AscensionFX) instead (`ascension mirrorball on|off`).
local function ascensionPilot()
	local entry = Moves.list[8]
	entry.begin, entry.events, entry.wave = nil, nil, nil
	if DevFlags.ascensionMirrorBall then
		pilot(entry, "ascensionPilot", "Ascension", "AscensionFX")
	else
		pilot(entry, "ascensionPilot", "AscensionGlory", "GloryFX")
	end
end
ascensionPilot()

-- The dev tools' view of the pilots (DevTools and the lab: `tornado|galaxy|ascension on|off|status`,
-- `... camera on|off`, F8 cycles them). For this session, on this client.
Moves.PILOTS = {
	{ command = "tornado", id = 5, title = "TORNADO HANDLES", switch = "tornadoPilot", camera = "tornadoCameraOnly" },
	{ command = "galaxy", id = 7, title = "GALAXY DRIBBLE", switch = "galaxyPilot", camera = "galaxyCameraOnly" },
	{ command = "ascension", id = 8, title = "ASCENSION", switch = "ascensionPilot", camera = "ascensionCameraOnly" },
}

function Moves.pilotCommand(command: string, a, b): string
	local entry
	for _, p in Moves.PILOTS do
		if p.command == command then
			entry = p
		end
	end
	if not entry then
		return "no such pilot: " .. tostring(command)
	end
	if a == "firstlight" and command == "galaxy" then
		DevFlags.galaxyFirstLight = b == "on" or b == true
		galaxyPilot()
	elseif a == "camera" then
		DevFlags[entry.camera] = b == "on" or b == true
	elseif a == "mirrorball" and command == "ascension" then
		DevFlags.ascensionMirrorBall = b == "on" or b == true
		ascensionPilot()
	elseif a == "on" or a == "new" or a == true then
		DevFlags[entry.switch] = true
	elseif a == "off" or a == "old" or a == false then
		DevFlags[entry.switch] = false
	end
	local definition = Moves.list[entry.id]
	local clip = definition.clip
	local venues = {}
	for venue in clip and clip.cameras or {} do
		table.insert(venues, venue)
	end
	table.sort(venues)
	return string.format("%s: %s | camera only %s | clip %s | cameras: %s | move %d plays %s", string.lower(entry.title),
		DevFlags[entry.switch] and "new (pilot on)" or "old (default)", DevFlags[entry.camera] and "on" or "off",
		clip and string.format("%s (%.2fs, %d frames)", clip.name, clip.duration, clip.frames) or "NOT LOADED",
		#venues > 0 and table.concat(venues, ", ") or (clip and "one for every venue" or "none"), entry.id,
		Moves.clipOf(entry.id) and "the clip" or "the original")
end

-- F8: all pilots off -> Tornado -> Galaxy -> ASCENSION -> all off, one at a time. Returns the line to show.
function Moves.cyclePilot(): string
	local current = 0
	for index, p in Moves.PILOTS do
		if DevFlags[p.switch] then
			current = index
		end
	end
	local nextIndex = (current + 1) % (#Moves.PILOTS + 1)
	for index, p in Moves.PILOTS do
		DevFlags[p.switch] = index == nextIndex
	end
	local on = Moves.PILOTS[nextIndex]
	return on and (on.title .. ": new (pilot)") or "PILOTS OFF: moves 5, 7, 8 old"
end

function Moves.get(id: number)
	return Moves.list[id] or Moves.list[1]
end

-- Whether a move's clip plays: not while its rollback switch (DevFlags, `legacy`) is on, and a
-- pilot's (DevFlags, `pilot`) only in Studio while its switch is on.
local function current(definition): boolean
	if definition.pilot ~= nil and not (DevFlags[definition.pilot] == true and RunService:IsStudio()) then
		return false
	end
	return definition.legacy == nil or DevFlags[definition.legacy] ~= true
end

-- The Blender clip this move plays, or nil when it is procedural (or clips are switched off, or it
-- is rolled back to its previous version, or it is a pilot that is switched off).
function Moves.clipOf(id: number)
	local definition = Moves.list[id]
	return Moves.useClips and definition and definition.clip and current(definition) and definition.clip or nil
end

-- The choreography this move is performed from (ShowAnim), or nil when it has none (or shows are
-- switched off). A show takes precedence over a clip.
function Moves.showOf(id: number)
	local definition = Moves.list[id]
	return Moves.useShows and definition and definition.show or nil
end

-- The animation lab swaps a show's data for a fresh copy read from disk while it is running.
function Moves.setShow(id: number, data)
	local definition = Moves.list[id]
	if definition and type(data) == "table" and type(data.length) == "number" then
		definition.show = data
		return true
	end
	return false
end

-- How this move wants its crowd (see Crowd.onShowOff): when to start watching, when the big moment
-- lands, the beats to pump on, and the shockwave if it has one. Fractions of the move's length; the
-- wave's origin is still in the move's own space (right, back). A new table every call.
function Moves.crowdScript(id: number)
	local definition = Moves.list[id] or Moves.list[1]
	local show = Moves.showOf(id)
	if show then
		local beats = {}
		for index, seconds in show.huss or {} do
			beats[index] = seconds / show.length
		end
		return {
			impactAt = (show.impact or show.length * Moves.IMPACT) / show.length,
			noticeAt = (show.notice or show.length * 0.14) / show.length,
			beats = beats,
		}
	end
	local clip = Moves.clipOf(id)
	if not clip then
		return { impactAt = Moves.IMPACT, noticeAt = 0.14, beats = table.clone(Moves.HUSS_BEATS) }
	end
	local function at(name: string, fallback: number): number
		local seconds = clip:eventTime(name)
		return seconds and seconds / clip.duration or fallback
	end
	local wave = definition.wave
	return {
		impactAt = at("impact", Moves.IMPACT),
		noticeAt = at("takeoff", 0.14),
		beats = { at("huss1", 0.7), at("huss2", 0.8), at("huss3", 0.9) },
		wave = wave and { right = wave.right, back = wave.back, speed = wave.speed } or nil,
	}
end

-- When the move's big moment lands, as a fraction of its length. Procedural moves share
-- Moves.IMPACT; a clip says so itself with its "impact" event.
function Moves.impactAt(id: number): number
	local show = Moves.showOf(id)
	if show then
		return (show.impact or show.length * Moves.IMPACT) / show.length
	end
	local clip = Moves.clipOf(id)
	local at = clip and clip:eventTime("impact")
	return at and at / clip.duration or Moves.IMPACT
end

function Moves.color(id: number): Color3
	return COLORS[id] or COLORS[1]
end

-- How high the performer leaves the ground at u (camera framing).
function Moves.heightAt(id: number, u: number, scale: number): number
	local a = u / Moves.IMPACT
	if id == 4 and a < 1 then
		return jumpHeight(a, 13 * scale)
	elseif id == 5 and a < 1 then
		return 2.6 * scale
	elseif id == 6 and a < 1 then
		return meteorHeight(a, 75 * scale)
	elseif id == 7 then
		return 4.2 * scale * smooth(0, 0.25, a) * (1 - smooth(0.6, 0.68, u))
	elseif id == 8 then
		return 10 * scale * smooth(0.03, 0.4, u) * (1 - smooth(0.62, 0.72, u))
	end
	return 0
end

return Moves
