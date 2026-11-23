-- Transformations: what a character visibly gains from LOCK IN levels (rebirths).
-- Created on the server so every player sees them. Level 1 sweatband, level 2+ steam,
-- level 3+ flames, level 5+ sparks, level 8+ halo, level 12 final-form glow.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formulas = require(ReplicatedStorage.Shared.Formulas)

local Cosmetics = {}

local FOLDER_NAME = "HussTransformation"

local function weldTo(part: BasePart, target: BasePart, offset: CFrame)
	part.CFrame = target.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = target
	weld.Part1 = part
	weld.Parent = part
end

local function cosmeticPart(folder: Instance, name: string, size: Vector3, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = folder
	return part
end

local function emitter(parent: Instance, texture: string, color: Color3, rate: number, size: number, speed: number, lifetime: number)
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture
	e.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	e.Rate = rate
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, size * 0.2) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	e.Speed = NumberRange.new(speed * 0.6, speed)
	e.Lifetime = NumberRange.new(lifetime * 0.6, lifetime)
	e.SpreadAngle = Vector2.new(25, 25)
	e.EmissionDirection = Enum.NormalId.Top
	e.LightEmission = 0.9
	e.LightInfluence = 0
	e.Rotation = NumberRange.new(0, 360)
	e.Parent = parent
	return e
end

function Cosmetics.apply(character: Model, rebirths: number)
	local old = character:FindFirstChild(FOLDER_NAME)
	if old then
		old:Destroy()
	end
	if rebirths <= 0 then
		return
	end
	local head = character:FindFirstChild("Head")
	local torso = character:FindFirstChild("UpperTorso")
	if not head or not head:IsA("BasePart") or not torso or not torso:IsA("BasePart") then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = character
	local width = head.Size.X

	-- Level 1: the sweatband. Training arc accessory number one.
	local band = cosmeticPart(folder, "Sweatband", Vector3.new(width * 0.2, width * 1.08, width * 1.08), Color3.fromRGB(235, 50, 60), Enum.Material.Fabric)
	band.Shape = Enum.PartType.Cylinder
	weldTo(band, head, CFrame.new(0, head.Size.Y * 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)))
	for _, side in { -1, 1 } do
		local tail = cosmeticPart(folder, "BandTail", Vector3.new(width * 0.14, width * 0.55, width * 0.06), Color3.fromRGB(235, 50, 60), Enum.Material.Fabric)
		weldTo(tail, head, CFrame.new(side * width * 0.12, head.Size.Y * 0.02, width * 0.56) * CFrame.Angles(math.rad(-25), 0, math.rad(side * 16)))
	end

	if rebirths >= 2 then
		local steam = emitter(torso, "rbxasset://textures/particles/smoke_main.dds", Color3.fromRGB(230, 240, 255), 8, 2.2, 4, 1.4)
		steam.Name = "TransformSteam"
		steam.LightEmission = 0.2
		steam.Parent = folder
		steam.Parent = torso
		steam:SetAttribute("Transformation", true)
	end
	if rebirths >= 3 then
		local flames = emitter(torso, "rbxasset://textures/particles/fire_main.dds", Color3.fromRGB(255, 120, 40), 14 + math.min(rebirths, 12), 2, 7, 0.9)
		flames.Name = "TransformFlames"
		flames:SetAttribute("Transformation", true)
	end
	if rebirths >= 5 then
		local sparks = emitter(torso, "rbxasset://textures/particles/sparkles_main.dds", Color3.fromRGB(140, 220, 255), 16, 0.9, 12, 0.6)
		sparks.Name = "TransformSparks"
		sparks.SpreadAngle = Vector2.new(180, 180)
		sparks:SetAttribute("Transformation", true)
	end
	if rebirths >= 8 then
		-- Halo: a ring of little lights above the head.
		local radius = width * 0.7
		for i = 1, 10 do
			local a = i / 10 * math.pi * 2
			local bead = cosmeticPart(folder, "Halo", Vector3.new(0.22, 0.22, 0.22) * width, Color3.fromRGB(255, 226, 120), Enum.Material.Neon)
			bead.Shape = Enum.PartType.Ball
			weldTo(bead, head, CFrame.new(math.cos(a) * radius, head.Size.Y * 0.95, math.sin(a) * radius))
		end
	end
	if rebirths >= 12 then
		local glow = Instance.new("PointLight")
		glow.Name = "FinalFormGlow"
		glow.Color = Color3.fromRGB(255, 200, 120)
		glow.Range = 22
		glow.Brightness = 2.2
		glow.Parent = folder
		glow.Parent = torso
		glow:SetAttribute("Transformation", true)
	end
end

-- Removes emitters/lights added to the torso by a previous apply (they live outside the folder).
function Cosmetics.clear(character: Model)
	for _, d in character:GetDescendants() do
		if d:GetAttribute("Transformation") then
			d:Destroy()
		end
	end
	local folder = character:FindFirstChild(FOLDER_NAME)
	if folder then
		folder:Destroy()
	end
end

-- Scale + transformation for the given LOCK IN level.
function Cosmetics.refresh(character: Model, rebirths: number)
	Cosmetics.clear(character)
	pcall(function()
		character:ScaleTo(Formulas.characterScale(rebirths))
	end)
	Cosmetics.apply(character, rebirths)
end

return Cosmetics
