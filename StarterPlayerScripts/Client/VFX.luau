-- One-shot visual effects: shockwave rings, light pillars, particle bursts, screen flash and
-- camera shake. Everything is local and cleans itself up.

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local VFX = {}

VFX.baseFov = 70 -- cinematics change this; punches are added on top

local folder
local flashEffect
local shakeAmplitude, shakeUntil, shakeDuration = 0, 0, 0
local fovKick = 0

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

-- Expanding translucent sphere (air blast).
function VFX.blast(position: Vector3, color: Color3, toDiameter: number, duration: number)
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
	e:Emit(count)
	Debris:AddItem(holder, lifetime + 0.3)
end

-- Screen flash (brightness + tint pulse).
function VFX.flash(color: Color3, strength: number, duration: number)
	if not flashEffect or not flashEffect.Parent then
		flashEffect = Instance.new("ColorCorrectionEffect")
		flashEffect.Name = "HussFlash"
		flashEffect.Parent = Lighting
	end
	flashEffect.Brightness = strength
	flashEffect.TintColor = Color3.new(1, 1, 1):Lerp(color, 0.35)
	TweenService:Create(flashEffect, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Brightness = 0,
		TintColor = Color3.new(1, 1, 1),
	}):Play()
end

function VFX.shake(amplitude: number, duration: number)
	if amplitude >= shakeAmplitude or os.clock() > shakeUntil then
		shakeAmplitude = amplitude
		shakeDuration = duration
		shakeUntil = os.clock() + duration
	end
end

-- Quick field-of-view punch (degrees), decays on its own.
function VFX.fovPunch(degrees: number)
	fovKick = math.max(fovKick, degrees)
end

function VFX.currentFovKick(): number
	return fovKick
end

function VFX.init()
	getFolder()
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
		if fovKick > 0.01 then
			fovKick = math.max(0, fovKick - dt * math.max(30, fovKick * 5))
		else
			fovKick = 0
		end
		camera.FieldOfView = VFX.baseFov + fovKick
	end)
end

return VFX
