-- One-shot visual effects: shockwave rings, light pillars, particle bursts, screen flash and
-- camera shake. Everything is local and cleans itself up.

local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local VFX = {}

VFX.baseFov = 70 -- cinematics change this; punches are added on top

-- The animation lab turns every effect off to look at bare motion. Nothing in the game sets this.
VFX.quiet = false

-- Comfort. Roblox has a Reduce Motion setting of its own (in the player's Roblox menu): for anyone
-- who has it on, everything that knocks the camera or flashes the screen is cut to this fraction.
-- Nothing else changes: the moves, the cuts and the effects in the world are the same.
VFX.REDUCED_MOTION = 0.25
VFX.reducedMotion = nil :: boolean? -- true / false to force it (dev tools); nil = the player's setting

-- Reduce Effects, the game's own setting (SETTINGS, saved with the player): the same comfort cut
-- for the camera and the screen, and fewer particles everywhere (VFX.density). Set from the
-- player's settings in VFX.init; the UI lab can force it.
VFX.reduceEffects = false
VFX.REDUCED_DENSITY = 0.4

-- HUSS POP-UPS, the game's own setting (SETTINGS, saved with the player; Andrew, 2026-11-30: "Effects/popups
-- toggle"): off, HUSSing shows no floating words or numbers (Hud) and no rings or sparks where the ball meets the
-- floor (HussFeel). What it covers is VFX.HUSS_POPUPS, the lead's default until Andrew says otherwise: the sounds,
-- the breath, the HUD's own feedback, show-offs, the crowd and announcements are not part of it. On by default.
VFX.hussPopups = true
VFX.HUSS_POPUPS = { words = true, numbers = true, floor = true }

-- However fast the HUSSes come, no more than this many of the player's own floating words and numbers are on
-- screen at once (Andrew, 2026-12-01: "around three or four"): a new one sends the oldest off early (Hud). Nine
-- quick HUSSes showed seven at once before it.
VFX.HUSS_POP_LIMIT = 4

-- Whether a HUSS's `kind` of decoration shows: always, unless HUSS POP-UPS is off and covers it.
function VFX.popup(kind: string): boolean
	return VFX.hussPopups or VFX.HUSS_POPUPS[kind] ~= true
end

-- The player's own camera during their own show-off (a skipped cinematic, or SHOW-OFF CINEMATICS
-- off): the move's screen-only treatment is not applied to it. While this holds, shake, jolt,
-- field-of-view punches, flashes and grades do nothing (a grade back to neutral still applies).
-- The effects in the world are untouched. ShowOffController sets it until the move ends.
VFX.screenHeld = false

local function comfort(): number
	local reduced = VFX.reducedMotion
	if reduced == nil then
		local ok, value = pcall(function()
			return GuiService.ReducedMotionEnabled
		end)
		reduced = ok and value == true
	end
	return (reduced or VFX.reduceEffects) and VFX.REDUCED_MOTION or 1
end
VFX.comfort = comfort

-- How many particles to make, as a fraction of the full amount: fewer with Reduce Effects on.
function VFX.density(): number
	return VFX.reduceEffects and VFX.REDUCED_DENSITY or 1
end

-- `count` particles, scaled by VFX.density, never fewer than one.
function VFX.count(count: number): number
	return math.max(1, math.floor(count * VFX.density() + 0.5))
end

local folder
local flashEffect
local gradeEffect
local shakeAmplitude, shakeUntil, shakeDuration = 0, 0, 0
local fovKick = 0
local joltStart, joltDuration, joltOffset, joltRoll = 0, 0, Vector3.zero, 0

local TEXTURES = {
	spark = "rbxasset://textures/particles/sparkles_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	square = "rbxasset://textures/particles/SquareParticle.png",
}
VFX.TEXTURES = TEXTURES

local function getFolder()
	if folder and folder.Parent then
		return folder
	end
	local clientFx = workspace:FindFirstChild("ClientFX")
	if not clientFx then
		clientFx = Instance.new("Folder")
		clientFx.Name = "ClientFX"
		clientFx.Parent = workspace
	end
	folder = clientFx:FindFirstChild("VFX")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "VFX"
		folder.Parent = clientFx
	end
	return folder
end
VFX.folder = getFolder

local function ghostPart(size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = getFolder()
	return p
end
VFX.ghostPart = ghostPart

-- Expanding shockwave on the ground: a soft ring (the engine's shockwave texture as one flat
-- particle) over a faint glow disc.
function VFX.ring(position: Vector3, color: Color3, fromDiameter: number, toDiameter: number, duration: number, thickness: number?)
	if VFX.quiet then
		return
	end
	local disc = ghostPart(Vector3.new(thickness or 0.2, fromDiameter, fromDiameter), CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)), color)
	disc.Shape = Enum.PartType.Cylinder
	disc.Transparency = 0.72
	TweenService:Create(disc, TweenInfo.new(duration * 0.8, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = Vector3.new(thickness or 0.2, toDiameter * 0.92, toDiameter * 0.92),
		Transparency = 1,
	}):Play()
	Debris:AddItem(disc, duration + 0.1)

	local holder = ghostPart(Vector3.new(0.2, 0.2, 0.2), CFrame.new(position + Vector3.new(0, 0.25, 0)), color)
	holder.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Texture = "rbxasset://textures/particles/explosion01_shockwave_main.dds"
	e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	e.EmissionDirection = Enum.NormalId.Top
	e.Speed = NumberRange.new(0.01)
	e.Lifetime = NumberRange.new(duration)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, fromDiameter * 0.5),
		NumberSequenceKeypoint.new(0.35, toDiameter * 0.42),
		NumberSequenceKeypoint.new(1, toDiameter * 0.6),
	})
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.25), NumberSequenceKeypoint.new(1, 1) })
	e.Color = ColorSequence.new(Color3.new(1, 1, 1):Lerp(color, 0.55), color)
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Brightness = 3
	e.Parent = holder
	e:Emit(1)
	Debris:AddItem(holder, duration + 0.2)
	return disc
end

-- A shockwave that TRAVELS: its radius grows at a steady speed (studs per second) so that other
-- things, the crowd above all, can react as the front reaches them. Returns nothing; VFX.waveTime
-- says when the front arrives at a distance.
function VFX.wave(position: Vector3, color: Color3, speed: number, reach: number, height: number?)
	if VFX.quiet then
		return
	end
	local duration = reach / speed
	local holder = ghostPart(Vector3.new(0.2, 0.2, 0.2), CFrame.new(position + Vector3.new(0, 0.3, 0)), color)
	holder.Transparency = 1
	for layer = 1, 2 do
		local e = Instance.new("ParticleEmitter")
		e.Enabled = false
		e.Texture = "rbxasset://textures/particles/explosion01_shockwave_main.dds"
		e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
		e.EmissionDirection = Enum.NormalId.Top
		e.Speed = NumberRange.new(0.01)
		e.Lifetime = NumberRange.new(duration)
		-- The ring in this texture sits at about 0.83 of the particle's half size.
		e.Size = NumberSequence.new(1.2, reach * 2.4)
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, layer == 1 and 0 or 0.4),
			NumberSequenceKeypoint.new(0.6, layer == 1 and 0.35 or 0.7),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.Color = ColorSequence.new(layer == 1 and Color3.new(1, 1, 1) or color, color)
		e.LightEmission = 1
		e.LightInfluence = 0
		e.Brightness = layer == 1 and 2.2 or 1.4
		e.ZOffset = layer
		e.Parent = holder
		e:Emit(1)
	end
	if height and height > 0 then
		-- A low wall of dust riding the front, thin enough to see through. It starts a few studs
		-- out: the first ring of it used to rise exactly where the performer stands, between him
		-- and a camera that is still on his landing.
		local steps = 5
		for i = 2, steps do
			task.delay(duration * (i - 0.5) / steps * 0.55, function()
				local radius = reach * (i - 0.5) / steps * 0.55
				for k = 1, 10 do
					local angle = (k / 10 + i * 0.37) * math.pi * 2
					VFX.burst(position + Vector3.new(math.cos(angle) * radius, 0.4, math.sin(angle) * radius), "smoke", Color3.fromRGB(215, 215, 228), 2, {
						speed = 5, spread = 40, size = height, grow = 1.8, lifetime = 0.45, alpha = 0.72, accel = Vector3.new(0, 3, 0),
					})
				end
			end)
		end
	end
	Debris:AddItem(holder, duration + 0.3)
end

-- Seconds after a VFX.wave starts that its front reaches `distance`.
function VFX.waveTime(distance: number, speed: number): number
	return distance / speed
end

-- Where something hit the floor hard: a glowing disc and cracks that cool and fade.
function VFX.crater(position: Vector3, color: Color3, radius: number, duration: number)
	if VFX.quiet then
		return
	end
	local hot = Color3.new(1, 1, 1):Lerp(color, 0.7)
	local disc = ghostPart(Vector3.new(0.08, radius * 2, radius * 2), CFrame.new(position + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90)), hot)
	disc.Shape = Enum.PartType.Cylinder
	disc.Transparency = 0.35
	TweenService:Create(disc, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1, Color = color }):Play()
	Debris:AddItem(disc, duration + 0.1)
	local rng = Random.new(math.floor(position.X * 13 + position.Z * 7))
	for i = 1, 9 do
		local angle = (i + rng:NextNumber(-0.3, 0.3)) / 9 * math.pi * 2
		local length = radius * rng:NextNumber(1.6, 3.4)
		local crack = ghostPart(
			Vector3.new(length, 0.07, rng:NextNumber(0.1, 0.24)),
			CFrame.new(position + Vector3.new(0, 0.07, 0)) * CFrame.Angles(0, angle, 0) * CFrame.new(length / 2 + radius * 0.5, 0, 0),
			hot
		)
		crack.Transparency = 0.05
		TweenService:Create(crack, TweenInfo.new(duration * rng:NextNumber(0.7, 1), Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Color = color }):Play()
		Debris:AddItem(crack, duration + 0.1)
	end
end

-- Expanding translucent sphere (air blast).
function VFX.blast(position: Vector3, color: Color3, toDiameter: number, duration: number)
	if VFX.quiet then
		return
	end
	local sphere = ghostPart(Vector3.new(2, 2, 2), CFrame.new(position), color, Enum.Material.ForceField)
	sphere.Shape = Enum.PartType.Ball
	sphere.Transparency = 0.2
	TweenService:Create(sphere, TweenInfo.new(duration, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = Vector3.new(toDiameter, toDiameter, toDiameter),
		Transparency = 1,
	}):Play()
	Debris:AddItem(sphere, duration + 0.1)
	return sphere
end

-- Vertical pillar of light.
function VFX.pillar(position: Vector3, color: Color3, diameter: number, height: number, duration: number)
	if VFX.quiet then
		return
	end
	local pillar = ghostPart(Vector3.new(height, diameter, diameter), CFrame.new(position + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), color)
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Transparency = 0.55
	TweenService:Create(pillar, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Size = Vector3.new(height, diameter * 0.15, diameter * 0.15),
		Transparency = 1,
	}):Play()
	Debris:AddItem(pillar, duration + 0.1)
	return pillar
end

-- Brief point light.
function VFX.lightPop(position: Vector3, color: Color3, range: number, brightness: number, duration: number)
	if VFX.quiet then
		return
	end
	local holder = ghostPart(Vector3.new(0.2, 0.2, 0.2), CFrame.new(position), color)
	holder.Transparency = 1
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Parent = holder
	TweenService:Create(light, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
	Debris:AddItem(holder, duration + 0.1)
end

-- Particle burst. kind: spark | smoke | fire | square. options: speed, lifetime, size, spread, accel, drag.
function VFX.burst(position: Vector3, kind: string, color: Color3, count: number, options)
	if VFX.quiet then
		return
	end
	options = options or {}
	local holder = ghostPart(Vector3.new(0.2, 0.2, 0.2), CFrame.new(position) * (options.orientation or CFrame.new()), color)
	holder.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Texture = TEXTURES[kind] or TEXTURES.spark
	e.Color = ColorSequence.new(color, options.color2 or color)
	local size = options.size or 1.2
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, size * (options.grow or 0.3)) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, options.alpha or 0), NumberSequenceKeypoint.new(0.7, 0.3), NumberSequenceKeypoint.new(1, 1) })
	local lifetime = options.lifetime or 0.8
	e.Lifetime = NumberRange.new(lifetime * 0.6, lifetime)
	local speed = options.speed or 20
	e.Speed = NumberRange.new(speed * 0.4, speed)
	local spread = options.spread or 180
	e.SpreadAngle = Vector2.new(spread, spread)
	e.Drag = options.drag or 3
	e.Acceleration = options.accel or Vector3.new(0, -6, 0)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-180, 180)
	e.LightEmission = options.emission or (kind == "smoke" and 0.1 or 0.9)
	e.LightInfluence = kind == "smoke" and 0.6 or 0
	e.EmissionDirection = Enum.NormalId.Top
	e.Parent = holder
	e:Emit(VFX.count(count))
	Debris:AddItem(holder, lifetime + 0.3)
end

-- Screen flash (brightness + tint pulse).
function VFX.flash(color: Color3, strength: number, duration: number)
	if VFX.quiet or VFX.screenHeld then
		return
	end
	if not flashEffect or not flashEffect.Parent then
		flashEffect = Instance.new("ColorCorrectionEffect")
		flashEffect.Name = "HussFlash"
		flashEffect.Parent = Lighting
	end
	flashEffect.Brightness = strength * comfort()
	flashEffect.TintColor = Color3.new(1, 1, 1):Lerp(color, 0.35)
	TweenService:Create(flashEffect, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Brightness = 0,
		TintColor = Color3.new(1, 1, 1),
	}):Play()
end

function VFX.shake(amplitude: number, duration: number)
	if VFX.quiet or VFX.screenHeld then
		return
	end
	amplitude *= comfort()
	if amplitude >= shakeAmplitude or os.clock() > shakeUntil then
		shakeAmplitude = amplitude
		shakeDuration = duration
		shakeUntil = os.clock() + duration
	end
end

-- One hard knock to the camera in a direction (camera space: X right, Y up, Z towards the viewer),
-- which swings back and settles. Unlike shake it has a direction and it is over in a moment.
function VFX.jolt(offset: Vector3, duration: number, rollDegrees: number?)
	if VFX.quiet or VFX.screenHeld then
		return
	end
	local k = comfort()
	joltStart = os.clock()
	joltDuration = duration
	joltOffset = offset * k
	joltRoll = math.rad(rollDegrees or 0) * k
end

-- Colour grade for a dramatic beat: tweens the picture's contrast, saturation and brightness to
-- these values over `seconds`. VFX.grade(0, 0, 0, 0.3) lets go of it.
function VFX.grade(contrast: number, saturation: number, brightness: number, seconds: number, tint: Color3?)
	local neutral = contrast == 0 and saturation == 0 and brightness == 0 and (tint == nil or tint == Color3.new(1, 1, 1))
	if VFX.quiet and not neutral then
		return -- (a grade back to neutral still applies, so nothing outlives a move)
	end
	if VFX.screenHeld and (contrast ~= 0 or saturation ~= 0 or brightness ~= 0 or (tint and tint ~= Color3.new(1, 1, 1))) then
		return
	end
	if not gradeEffect or not gradeEffect.Parent then
		gradeEffect = Instance.new("ColorCorrectionEffect")
		gradeEffect.Name = "HussGrade"
		gradeEffect.Parent = Lighting
	end
	TweenService:Create(gradeEffect, TweenInfo.new(math.max(seconds, 0.01), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
		Contrast = contrast,
		Saturation = saturation,
		Brightness = brightness,
		TintColor = tint or Color3.new(1, 1, 1),
	}):Play()
end

-- Quick field-of-view punch (degrees), decays on its own.
function VFX.fovPunch(degrees: number)
	if VFX.quiet or VFX.screenHeld then
		return
	end
	fovKick = math.max(fovKick, degrees * comfort())
end

-- Holds the screen (VFX.screenHeld) or lets it go. Holding also stops at once whatever knock,
-- punch, flash or grade is already running.
function VFX.holdScreen(on: boolean)
	VFX.screenHeld = on
	if not on then
		return
	end
	shakeAmplitude, shakeUntil = 0, 0
	joltDuration = 0
	fovKick = 0
	if flashEffect and flashEffect.Parent then
		TweenService:Create(flashEffect, TweenInfo.new(0.01), { Brightness = 0, TintColor = Color3.new(1, 1, 1) }):Play()
	end
	if gradeEffect and gradeEffect.Parent then
		TweenService:Create(gradeEffect, TweenInfo.new(0.3, Enum.EasingStyle.Sine), { Contrast = 0, Saturation = 0, Brightness = 0, TintColor = Color3.new(1, 1, 1) }):Play()
	end
end

function VFX.currentFovKick(): number
	return fovKick
end

function VFX.init()
	getFolder()
	-- Reduce Effects follows the player's saved setting.
	local State = require(script.Parent.State)
	State.observe("settings", function(settings)
		VFX.reduceEffects = type(settings) == "table" and settings.reduceEffects == true
		-- (A profile from before the setting has no value for it: on.)
		VFX.hussPopups = not (type(settings) == "table" and settings.popups == false)
	end)
	local rng = Random.new()
	RunService:BindToRenderStep("HussCameraFX", Enum.RenderPriority.Camera.Value + 2, function(dt)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local clock = os.clock()
		if clock < shakeUntil and shakeAmplitude > 0 then
			local falloff = (shakeUntil - clock) / math.max(shakeDuration, 0.01)
			local a = shakeAmplitude * falloff * falloff
			camera.CFrame = camera.CFrame
				* CFrame.new(rng:NextNumber(-a, a), rng:NextNumber(-a, a), 0)
				* CFrame.Angles(0, 0, rng:NextNumber(-a, a) * 0.03)
		else
			shakeAmplitude = 0
		end
		local sinceJolt = clock - joltStart
		if sinceJolt < joltDuration then
			-- A damped swing: out hard, back past centre once, then still.
			local k = sinceJolt / joltDuration
			local swing = math.cos(k * math.pi * 2.5) * (1 - k) * (1 - k)
			camera.CFrame = camera.CFrame * CFrame.new(joltOffset * swing) * CFrame.Angles(0, 0, joltRoll * swing)
		end
		if fovKick > 0.01 then
			fovKick = math.max(0, fovKick - dt * math.max(30, fovKick * 5))
		else
			fovKick = 0
		end
		camera.FieldOfView = VFX.baseFov + fovKick
	end)
end

return VFX
