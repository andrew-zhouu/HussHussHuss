-- Procedural character animation and cosmetics for every player's avatar (R15):
--   * the HUSS stance and pump (layered on top of the default animations via Motor6D.Transform)
--   * the basketball (carried, dribbled on every HUSS, flown around during show-off moves)
--   * breath puffs, rank aura, name plate, a soft fill light so avatars read at night
--   * show-off moves from Moves.luau: shows performed by ShowAnim.luau, clips made in Blender
--     (ClipPlayer.luau), or the first procedural poses
-- Everything here is local to this client; other players are animated from replicated attributes
-- and the ShowOff event.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Venues = require(ReplicatedStorage.Shared.Venues)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local Body = require(script.Parent.Body)
local HussAnim = require(script.Parent.HussAnim)
local Moves = require(script.Parent.Moves)
local ShowAnim = require(script.Parent.ShowAnim)
local VFX = require(script.Parent.VFX)

local CharacterFX = {}

CharacterFX.bounced = Signal.new() -- (player, position) ball hit the floor
CharacterFX.caught = Signal.new() -- (player, position) ball slapped into a hand during a move
CharacterFX.hussBeat = Signal.new() -- (player, big, isFinisher)
CharacterFX.moveFinished = Signal.new() -- (player)

local localPlayer = Players.LocalPlayer
local rigs = {}

local A, T = CFrame.Angles, CFrame.new
local IDENTITY = CFrame.new()
local LEG = 1.8
local cos = math.cos

local JOINT_MAP = {
	root = { "LowerTorso", "Root" },
	waist = { "UpperTorso", "Waist" },
	neck = { "Head", "Neck" },
	rs = { "RightUpperArm", "RightShoulder" },
	ls = { "LeftUpperArm", "LeftShoulder" },
	re = { "RightLowerArm", "RightElbow" },
	le = { "LeftLowerArm", "LeftElbow" },
	rh = { "RightUpperLeg", "RightHip" },
	lh = { "LeftUpperLeg", "LeftHip" },
	rk = { "RightLowerLeg", "RightKnee" },
	lk = { "LeftLowerLeg", "LeftKnee" },
	ra = { "RightFoot", "RightAnkle" },
	la = { "LeftFoot", "LeftAnkle" },
	rw = { "RightHand", "RightWrist" },
	lw = { "LeftHand", "LeftWrist" },
}

-- Clips take over the whole body. They ease in from whatever the avatar was doing and ease out
-- into the HUSS stance, so control comes back without a pop.
local CLIP_BLEND_IN = 0.12
local CLIP_BLEND_OUT = 0.2
local CLIP_BALL_RADIUS = 0.75 -- the ball the clips were authored with (tools/blender/huss_rig.py)
local SHOW_LIGHT = 1.7 -- brightness of the key light on the performer during a clip
local PLAY_LIGHT = 1.3 -- the same light during a show performed here (ShowAnim)
local HUSS_LIGHT = 0.9 -- and, softer, on anyone HUSSing: the town is dark and the motion has to be seen
local SHOW_LIGHT_IN_SILHOUETTE = 0.2 -- how much of it is left while the backlight is up: a silhouette is dark
local MOON_SIZE = 19 -- the backlight disc behind a performer in the air, studs across
local MOON_DISTANCE = 26 -- how far behind them it hangs

-- Studio only: hold every playing move at this many seconds into it (DevTools `freeze`).
CharacterFX.freezeTime = nil :: number?

-- How a HUSS is performed. "cross" is HussAnim: one crossover per tap, the whole body in it.
-- "classic" is the first version (a crouch and one pumping arm), kept as the fallback.
CharacterFX.hussStyle = "cross"
CharacterFX.holdStance = false -- lab: stay in the stance without tapping

local BALL_LOOKS = {
	{ color = Color3.fromRGB(176, 92, 44), material = Enum.Material.SmoothPlastic },
	{ color = Color3.fromRGB(236, 122, 40), material = Enum.Material.SmoothPlastic },
	{ color = Color3.fromRGB(198, 104, 56), material = Enum.Material.Leather },
	{ color = Color3.fromRGB(205, 210, 222), material = Enum.Material.Metal, reflectance = 0.55 },
	{ color = Color3.fromRGB(255, 200, 60), material = Enum.Material.Foil, reflectance = 0.35, light = Color3.fromRGB(255, 210, 110) },
	{ color = Color3.fromRGB(255, 96, 24), material = Enum.Material.Neon, light = Color3.fromRGB(255, 120, 40), particles = "fire", trail = true },
	{ color = Color3.fromRGB(150, 228, 255), material = Enum.Material.Ice, light = Color3.fromRGB(150, 220, 255), particles = "spark", trail = true },
	{ color = Color3.fromRGB(205, 90, 255), material = Enum.Material.Neon, light = Color3.fromRGB(200, 100, 255), particles = "spark", trail = true },
	{ color = Color3.fromRGB(66, 44, 140), material = Enum.Material.Neon, light = Color3.fromRGB(120, 100, 255), particles = "spark", trail = true },
	{ color = Color3.fromRGB(8, 8, 12), material = Enum.Material.SmoothPlastic, light = Color3.fromRGB(170, 80, 255), particles = "smoke", trail = true },
	{ color = Color3.fromRGB(255, 232, 130), material = Enum.Material.Neon, light = Color3.fromRGB(255, 220, 140), particles = "fire", trail = true },
	{ color = Color3.fromRGB(255, 255, 255), material = Enum.Material.Neon, light = Color3.fromRGB(255, 255, 255), particles = "spark", trail = true, rainbow = true },
}

local function serverNow()
	return workspace:GetServerTimeNow()
end

-- Ball -----------------------------------------------------------------------------------------------
local function makeBall(rig)
	local ball = Instance.new("Part")
	ball.Name = "HussBall"
	ball.Shape = Enum.PartType.Ball
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanTouch = false
	ball.CanQuery = false
	ball.CastShadow = false
	ball.Size = Vector3.new(1.5, 1.5, 1.5) * rig.scale
	ball.TopSurface = Enum.SurfaceType.Smooth
	ball.BottomSurface = Enum.SurfaceType.Smooth

	-- Seams: two thin dark hoops welded to the ball.
	local seams = {}
	for i = 1, 2 do
		local seam = Instance.new("Part")
		seam.Name = "Seam"
		seam.Shape = Enum.PartType.Cylinder
		seam.Size = Vector3.new(0.07, 1.53, 1.53) * rig.scale
		seam.Color = Color3.fromRGB(20, 16, 14)
		seam.Material = Enum.Material.SmoothPlastic
		seam.CanCollide = false
		seam.CanTouch = false
		seam.CanQuery = false
		seam.CastShadow = false
		seam.Massless = true
		seam.CFrame = ball.CFrame * (i == 1 and IDENTITY or A(0, 0, math.rad(90)))
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = ball
		weld.Part1 = seam
		weld.Parent = seam
		seam.Parent = ball
		seams[i] = seam
	end
	rig.seams = seams

	local light = Instance.new("PointLight")
	light.Range = 12
	light.Brightness = 0
	light.Parent = ball
	rig.ballLight = light

	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.6 * rig.scale, 0)
	a0.Parent = ball
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.6 * rig.scale, 0)
	a1.Parent = ball
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.35
	trail.LightEmission = 0.8
	trail.FaceCamera = true
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new(1, 0) -- a streak that tapers, not a ribbon
	trail.Enabled = false
	trail.Parent = ball
	rig.ballTrail = trail

	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "BallParticles"
	emitter.Enabled = false
	emitter.Rate = 14
	emitter.Lifetime = NumberRange.new(0.4, 0.8)
	emitter.Speed = NumberRange.new(1, 3)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1 * rig.scale), NumberSequenceKeypoint.new(1, 0.2) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	emitter.LightEmission = 0.9
	emitter.LightInfluence = 0
	emitter.Parent = ball
	rig.ballEmitter = emitter

	ball.Parent = VFX.folder()
	rig.ball = ball
	rig.ballBaseSize = ball.Size
end

local function applyBallLook(rig)
	local id = rig.player:GetAttribute("Ball") or 1
	local look = BALL_LOOKS[id] or BALL_LOOKS[1]
	rig.ballLook = look
	local ball = rig.ball
	ball.Color = look.color
	ball.Material = look.material
	ball.Reflectance = look.reflectance or 0
	local neon = look.material == Enum.Material.Neon
	for _, seam in rig.seams do
		seam.Transparency = neon and 0.6 or 0
	end
	rig.ballLight.Color = look.light or Color3.new(1, 1, 1)
	rig.ballLight.Brightness = look.light and 1.6 or 0
	rig.ballTrail.Color = ColorSequence.new(look.light or look.color)
	rig.ballEmitter.Enabled = look.particles ~= nil
	if look.particles then
		rig.ballEmitter.Texture = VFX.TEXTURES[look.particles]
		rig.ballEmitter.Color = ColorSequence.new(look.light or look.color)
	end
end

-- Aura / name plate ----------------------------------------------------------------------------------
local function makeEmitter(parent, texture, rate)
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture
	e.Rate = rate
	e.Enabled = false
	e.LightInfluence = 0
	e.LightEmission = 0.8
	e.Parent = parent
	return e
end

local function buildCosmetics(rig)
	local root = rig.root
	local head = rig.head

	local fill = Instance.new("PointLight")
	fill.Name = "HussFill"
	fill.Range = 13
	fill.Brightness = 0.75
	fill.Color = Color3.fromRGB(196, 208, 255)
	fill.Parent = root
	rig.fill = fill

	-- Show light: the fill sits in the root, which stays on the floor while a move throws the
	-- body many studs into a night sky. This one is a key light: it floats between the body and
	-- whoever is watching, so the side they see is the side that is lit.
	rig.chest = rig.character:FindFirstChild("UpperTorso")
	local key = VFX.ghostPart(Vector3.new(0.2, 0.2, 0.2), CFrame.new(root.Position), Color3.new(1, 1, 1))
	key.Name = "HussKeyLight"
	key.Transparency = 1
	local show = Instance.new("PointLight")
	show.Name = "HussShow"
	show.Range = 20
	show.Brightness = 0
	show.Color = Color3.fromRGB(255, 244, 224)
	show.Shadows = false
	show.Parent = key
	rig.keyPart = key
	rig.showLight = show

	-- Breath.
	local mouth = Instance.new("Attachment")
	mouth.Name = "HussMouth"
	mouth.Position = Vector3.new(0, -0.15 * rig.scale, -0.6 * rig.scale)
	mouth.Parent = head
	local puff = makeEmitter(mouth, VFX.TEXTURES.smoke, 0)
	puff.Color = ColorSequence.new(Color3.fromRGB(236, 246, 255))
	puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45 * rig.scale), NumberSequenceKeypoint.new(1, 2.2 * rig.scale) })
	puff.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	puff.Lifetime = NumberRange.new(0.45, 0.75)
	puff.Speed = NumberRange.new(6, 10)
	puff.SpreadAngle = Vector2.new(12, 12)
	puff.EmissionDirection = Enum.NormalId.Front
	puff.Rotation = NumberRange.new(0, 360)
	puff.LightEmission = 0.25
	puff.LightInfluence = 0.5
	rig.puff = puff

	-- Rank aura: steam -> flames -> sparks.
	local steam = makeEmitter(root, VFX.TEXTURES.smoke, 5)
	steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 2.6) })
	steam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(1, 1) })
	steam.Lifetime = NumberRange.new(1, 1.6)
	steam.Speed = NumberRange.new(2, 4)
	steam.EmissionDirection = Enum.NormalId.Top
	steam.LightEmission = 0.2
	steam.LightInfluence = 0.4
	rig.auraSteam = steam

	local flame = makeEmitter(root, VFX.TEXTURES.fire, 14)
	flame.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0.3) })
	flame.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	flame.Lifetime = NumberRange.new(0.6, 1)
	flame.Speed = NumberRange.new(4, 7)
	flame.SpreadAngle = Vector2.new(20, 20)
	flame.EmissionDirection = Enum.NormalId.Top
	rig.auraFlame = flame

	local sparks = makeEmitter(root, VFX.TEXTURES.spark, 10)
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
	sparks.Lifetime = NumberRange.new(0.5, 0.9)
	sparks.Speed = NumberRange.new(6, 12)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Drag = 3
	rig.auraSparks = sparks

	local auraLight = Instance.new("PointLight")
	auraLight.Name = "HussAura"
	auraLight.Range = 16
	auraLight.Brightness = 0
	auraLight.Parent = root
	rig.auraLight = auraLight

	-- Lock-In focus streaks (local player only, driven by the focus meter).
	local focus = makeEmitter(root, VFX.TEXTURES.spark, 0)
	focus.Color = ColorSequence.new(Color3.fromRGB(120, 235, 255), Color3.fromRGB(255, 255, 255))
	focus.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	focus.Lifetime = NumberRange.new(0.4, 0.7)
	focus.Speed = NumberRange.new(10, 16)
	focus.SpreadAngle = Vector2.new(25, 25)
	focus.EmissionDirection = Enum.NormalId.Top
	focus.Enabled = true
	rig.focusEmitter = focus

	-- Name plate: rank title + total HUSS Power.
	local plate = Instance.new("BillboardGui")
	plate.Name = "HussPlate"
	plate.Size = UDim2.fromScale(6.4 * rig.scale, 1.5 * rig.scale)
	plate.StudsOffsetWorldSpace = Vector3.new(0, 2.5 * rig.scale, 0)
	plate.AlwaysOnTop = false
	plate.LightInfluence = 0
	plate.MaxDistance = 150
	plate.Adornee = head
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.new(1, 0, 0.58, 0)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.Bangers
	title.TextScaled = true
	title.Text = ""
	title.Parent = plate
	local titleStroke = Instance.new("UIStroke")
	titleStroke.Thickness = 2
	titleStroke.Color = Color3.fromRGB(12, 10, 22)
	titleStroke.Parent = title
	local power = Instance.new("TextLabel")
	power.Name = "Power"
	power.Size = UDim2.new(1, 0, 0.42, 0)
	power.Position = UDim2.fromScale(0, 0.58)
	power.BackgroundTransparency = 1
	power.Font = Enum.Font.GothamBlack
	power.TextScaled = true
	power.TextColor3 = Color3.fromRGB(255, 214, 100)
	power.Text = ""
	power.Parent = plate
	local powerStroke = Instance.new("UIStroke")
	powerStroke.Thickness = 1.5
	powerStroke.Color = Color3.fromRGB(12, 10, 22)
	powerStroke.Parent = power
	plate.Enabled = not rig.isLocal
	plate.Parent = head
	rig.plate = plate

	-- Overhead "HUSS" pop for the finisher.
	local pop = Instance.new("BillboardGui")
	pop.Name = "HussPop"
	pop.Size = UDim2.fromScale(9, 4)
	pop.StudsOffsetWorldSpace = Vector3.new(0, 5.4 * rig.scale, 0)
	pop.AlwaysOnTop = true
	pop.LightInfluence = 0
	pop.MaxDistance = 220
	pop.Enabled = false
	pop.Adornee = head
	local popLabel = Instance.new("TextLabel")
	popLabel.Name = "Label"
	popLabel.Size = UDim2.fromScale(1, 1)
	popLabel.BackgroundTransparency = 1
	popLabel.Font = Enum.Font.Bangers
	popLabel.TextScaled = true
	popLabel.Text = "HUSS"
	popLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	popLabel.Parent = pop
	local popStroke = Instance.new("UIStroke")
	popStroke.Thickness = 4
	popStroke.Color = Color3.fromRGB(255, 110, 30)
	popStroke.Parent = popLabel
	local popScale = Instance.new("UIScale")
	popScale.Parent = popLabel
	pop.Parent = head
	rig.pop = pop
	rig.popLabel = popLabel
	rig.popScale = popScale
end

local function refreshPublic(rig)
	local player = rig.player
	local rankIndex = player:GetAttribute("Rank") or 1
	local rank = Config.Ranks[rankIndex] or Config.Ranks[1]
	local rebirths = player:GetAttribute("Rebirths") or 0
	local title = rig.plate.Title
	local prefix = player:GetAttribute("Vip") and "👑 " or ""
	title.Text = prefix .. string.upper(rank.name) .. (rebirths > 0 and ("  ★" .. rebirths) or "")
	title.TextColor3 = rank.color
	-- Where they are allowed to perform is part of who they are: it goes on the nameplate.
	local venue = Venues.list[player:GetAttribute("Venue") or 1]
	rig.plate.Power.Text = "⚡ " .. Format.number(player:GetAttribute("TotalPower") or 0) .. ((venue and venue.order > 1) and string.format("   %s %s", venue.icon, venue.name) or "")

	rig.auraSteam.Enabled = rankIndex >= 2
	rig.auraSteam.Color = ColorSequence.new(rank.color:Lerp(Color3.new(1, 1, 1), 0.6))
	rig.auraFlame.Enabled = rankIndex >= 4
	rig.auraFlame.Color = ColorSequence.new(rank.color, Color3.new(1, 1, 1))
	rig.auraFlame.Rate = 8 + rankIndex * 3
	rig.auraSparks.Enabled = rankIndex >= 6
	rig.auraSparks.Color = ColorSequence.new(rank.color)
	rig.auraSparks.Rate = rankIndex * 3
	rig.auraLight.Color = rank.color
	rig.auraLight.Brightness = rankIndex >= 4 and (0.6 + rankIndex * 0.15) or 0
	applyBallLook(rig)
end

-- Rig lifecycle --------------------------------------------------------------------------------------
local function destroyRig(player)
	local rig = rigs[player]
	if not rig then
		return
	end
	rigs[player] = nil
	for _, instance in rig.owned do
		instance:Destroy()
	end
	for _, connection in rig.connections do
		connection:Disconnect()
	end
	if rig.ball then
		rig.ball:Destroy()
	end
	if rig.planets then
		for _, planet in rig.planets do
			planet.part:Destroy()
		end
	end
	if rig.moon then
		rig.moon.part:Destroy()
	end
end

local function buildRig(player: Player, character: Model)
	destroyRig(player)
	local humanoid = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local head = character:WaitForChild("Head", 10)
	if not humanoid or not root or not head then
		return
	end
	if humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return -- procedural animation targets R15 joints
	end
	local joints = {}
	for key, path in JOINT_MAP do
		-- Avatars use either Motor6D or the newer AnimationConstraint joints; both expose Transform.
		local part = character:WaitForChild(path[1], 5)
		local motor = part and part:WaitForChild(path[2], 5)
		if motor and (motor:IsA("Motor6D") or motor:IsA("AnimationConstraint")) then
			joints[key] = motor
		end
	end
	if character.Parent == nil or player.Character ~= character then
		return
	end
	local rig = {
		player = player,
		character = character,
		humanoid = humanoid,
		root = root,
		head = head,
		rightHand = character:FindFirstChild("RightHand"),
		leftHand = character:FindFirstChild("LeftHand"),
		joints = joints,
		animator = humanoid:FindFirstChildOfClass("Animator"),
		scale = character:GetScale(),
		lastHuss = -100,
		hussStrength = 1,
		hussInterval = 0.3,
		stance = 0,
		bounceFired = true,
		ballPosition = root.Position,
		ballAngle = 0,
		move = nil,
		connections = {},
		owned = {}, -- instances we parented into the character (removed with the rig)
		isLocal = player == localPlayer,
		focus = 0,
		walking = 0,
	}
	rig.body = Body.new(character, humanoid, root, joints)
	rig.hussAnim = HussAnim.new(rig.body, 0.75 * rig.scale)
	makeBall(rig)
	buildCosmetics(rig)
	for _, instance in { rig.puff.Parent, rig.auraSteam, rig.auraFlame, rig.auraSparks, rig.auraLight, rig.focusEmitter, rig.plate, rig.pop, rig.fill, rig.keyPart } do
		table.insert(rig.owned, instance)
	end
	rigs[player] = rig
	refreshPublic(rig)
	for _, attribute in { "Rank", "Rebirths", "TotalPower", "Ball", "Vip", "Venue" } do
		table.insert(rig.connections, player:GetAttributeChangedSignal(attribute):Connect(function()
			if rigs[player] == rig then
				refreshPublic(rig)
			end
		end))
	end
	if not rig.isLocal then
		table.insert(rig.connections, player:GetAttributeChangedSignal("HussBeat"):Connect(function()
			CharacterFX.huss(player, false)
		end))
	end
end

-- HUSS -------------------------------------------------------------------------------------------------
-- Seconds until this player's latest HUSS puts the ball on the floor, by HussAnim's own timing; nil
-- when the body is not HussAnim's (the classic style, or a move holding it). HussFeel lands the
-- voice on it.
function CharacterFX.untilFloor(player: Player): number?
	local rig = rigs[player]
	if not rig or CharacterFX.hussStyle ~= "cross" or not rig.body.ok or (rig.move and not rig.move.handed) then
		return nil
	end
	return rig.hussAnim:untilFloor()
end

function CharacterFX.huss(player: Player, big: boolean, isFinisher: boolean?)
	local rig = rigs[player]
	if not rig then
		return
	end
	local clock = os.clock()
	local interval = clock - rig.lastHuss
	rig.hussInterval = math.clamp(interval * 0.9, 0.12, 0.32)
	rig.lastHuss = clock
	rig.hussStrength = big and 1.5 or 1
	rig.bounceFired = false
	-- A show-off that ends in HUSSes hands the body over for them (move.handed): those are real taps.
	if CharacterFX.hussStyle == "cross" and rig.body.ok and (not rig.move or rig.move.handed) then
		rig.hussAnim:tap(big, clock)
	end
	if VFX.quiet then
		-- The lab, with effects off: the motion alone.
		CharacterFX.hussBeat:Fire(player, big, isFinisher == true)
		return
	end
	-- Held or tapped fast, less breath each time: a run of HUSSes would otherwise fog the body.
	local quick = interval < 0.24
	rig.puff:Emit(VFX.count(big and (quick and 5 or 9) or (quick and 1 or 3)))
	if isFinisher then
		local label, scale = rig.popLabel, rig.popScale
		label.Text = big and "HUSS!" or "HUSS"
		label.Rotation = math.random(-10, 10)
		label.TextTransparency = 0
		rig.pop.Size = big and UDim2.fromScale(13, 5.5) or UDim2.fromScale(8, 3.5)
		rig.pop.Enabled = true
		scale.Scale = 0.4
		local token = clock
		rig.popToken = token
		task.spawn(function()
			local life = big and 0.75 or 0.4
			while os.clock() - token < life do
				local k = (os.clock() - token) / life
				scale.Scale = k < 0.2 and (0.4 + k / 0.2 * 0.9) or (1.3 - (k - 0.2) * 0.35)
				label.TextTransparency = k < 0.65 and 0 or (k - 0.65) / 0.35
				RunService.Heartbeat:Wait()
			end
			if rig.popToken == token then
				rig.pop.Enabled = false
			end
		end)
	end
	CharacterFX.hussBeat:Fire(player, big, isFinisher == true)
end

function CharacterFX.setLocalFocus(focus: number)
	local rig = rigs[localPlayer]
	if rig then
		rig.focus = focus
		rig.focusEmitter.Rate = focus > 0.15 and focus * 26 or 0
	end
end

function CharacterFX.getRig(player: Player)
	return rigs[player]
end

-- Debug summary of a rig (Studio dev tools).
function CharacterFX.describe(player: Player): string
	local rig = rigs[player]
	if not rig then
		return "no rig"
	end
	local count, classes = 0, {}
	for _, joint in rig.joints do
		count += 1
		classes[joint.ClassName] = (classes[joint.ClassName] or 0) + 1
	end
	local parts = {}
	for className, n in classes do
		table.insert(parts, className .. "x" .. n)
	end
	local moveText = "none"
	if rig.move then
		moveText = string.format("%d%s u=%.2f", rig.move.id, rig.move.clip and (" clip " .. rig.move.clip.name) or "", (workspace:GetServerTimeNow() - rig.move.t0) / rig.move.duration)
	end
	local lower = rig.character:FindFirstChild("LowerTorso")
	return string.format("joints %d (%s) | scale %.2f | stance %.2f | move %s | torsoY-rootY %.2f", count, table.concat(parts, ","), rig.scale, rig.stance, moveText, lower and (lower.Position.Y - rig.root.Position.Y) or 0)
end

-- Show-off moves ---------------------------------------------------------------------------------------
local function spawnPlanets(rig, count: number)
	rig.planets = {}
	local colors = { Color3.fromRGB(255, 120, 60), Color3.fromRGB(90, 200, 255), Color3.fromRGB(255, 220, 110), Color3.fromRGB(200, 120, 255), Color3.fromRGB(120, 255, 190), Color3.fromRGB(255, 90, 160) }
	for i = 1, count do
		local size = (0.7 + (i % 3) * 0.35) * rig.scale
		local part = VFX.ghostPart(Vector3.new(size, size, size), CFrame.new(rig.root.Position), colors[i % #colors + 1])
		part.Shape = Enum.PartType.Ball
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, size / 2, 0)
		a0.Parent = part
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -size / 2, 0)
		a1.Parent = part
		local trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.6
		trail.LightEmission = 1
		trail.FaceCamera = true
		trail.Color = ColorSequence.new(part.Color)
		trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		trail.Parent = part
		table.insert(rig.planets, { part = part, radius = (3.5 + i * 1.15) * rig.scale, speed = 5.5 - i * 0.4, phase = i * 0.9, tilt = (i % 4 - 1.5) * 0.25 })
	end
end

-- info: the ShowOff event payload. originCFrame: where the performer stands, facing the crowd.
function CharacterFX.playMove(player: Player, info, originCFrame: CFrame)
	local rig = rigs[player]
	if not rig then
		return false
	end
	local definition = Moves.get(info.move)
	local clip = Moves.clipOf(info.move)
	local showData = rig.body.ok and CharacterFX.hussStyle == "cross" and Moves.showOf(info.move) or nil
	if showData then
		clip = nil -- choreography performed here takes precedence
	end
	local groundY = rig.root.Position.Y - rig.humanoid.HipHeight - rig.root.Size.Y / 2
	local camera = workspace.CurrentCamera
	local ctx = {
		scale = rig.scale,
		origin = originCFrame,
		ground = Vector3.new(originCFrame.Position.X, groundY, originCFrame.Position.Z),
		ballRadius = rig.ballBaseSize.X / 2,
		color = Moves.color(info.move),
		isLocal = rig.isLocal,
		cameraDistance = camera and (camera.CFrame.Position - originCFrame.Position).Magnitude or 0,
		duration = info.duration,
	}
	ctx.spawnPlanets = function(count)
		spawnPlanets(rig, count)
	end
	-- How far this avatar's body travels compared with the rig a clip was authored on.
	ctx.reach = clip and (rig.humanoid.HipHeight / clip.hipHeight) or rig.scale
	-- For a clip's own effects (Moves: begin): the clip, the venue, the body and the ball as they are.
	ctx.clip = clip
	ctx.venue = info.venue
	ctx.character = rig.character
	ctx.ball = rig.ball
	-- How far into this move the body is (0..1, held where `freeze` holds it), or nil once it is over:
	-- ended, replaced by another move, or its performer gone (left the game, reset, respawned).
	ctx.progress = function(): number?
		local move = rig.move
		if not move or move.ctx ~= ctx or rigs[player] ~= rig or rig.root.Parent == nil then
			return nil
		end
		if CharacterFX.freezeTime then
			return math.clamp(CharacterFX.freezeTime / Config.Moves[move.id].duration, 0, 0.9999)
		end
		return math.clamp((serverNow() - move.t0) / move.duration, 0, 1)
	end
	-- The ball hit the floor at `position` (sound and listeners, as for a HUSS dribble).
	ctx.bounce = function(position: Vector3)
		CharacterFX.bounced:Fire(player, position)
	end
	-- The ball slapped into the hand.
	ctx.slap = function()
		CharacterFX.caught:Fire(player, rig.ball.Position)
	end
	-- A glowing disc behind the performer, seen from wherever this client is watching: it grows
	-- for `rise` seconds, stays for `hold`, and is gone in `fall`.
	ctx.backlight = function(rise: number, hold: number, fall: number)
		if rig.moon then
			rig.moon.part:Destroy()
		end
		local part = VFX.ghostPart(Vector3.new(1, 1, 1), CFrame.new(rig.root.Position), Color3.fromRGB(255, 214, 150))
		part.Name = "HussMoon"
		part.Shape = Enum.PartType.Ball
		part.Transparency = 0.3
		rig.moon = { part = part, t0 = os.clock(), rise = rise, hold = hold, fall = fall }
	end
	-- The ball gives off `kind` particles (VFX.TEXTURES) for `seconds`: the meteor's fire.
	ctx.ballEffect = function(kind: string, color: Color3, rate: number, seconds: number)
		if VFX.quiet then
			return
		end
		local emitter = rig.ballEmitter
		local move = rig.move
		emitter.Texture = VFX.TEXTURES[kind] or VFX.TEXTURES.spark
		emitter.Color = ColorSequence.new(Color3.fromRGB(255, 235, 170), color)
		emitter.Rate = rate
		emitter.Enabled = true
		task.delay(seconds, function()
			if rig.move == move and rig.ball.Parent then
				emitter.Rate = 14
				applyBallLook(rig)
			end
		end)
	end
	rig.move = {
		id = info.move,
		definition = definition,
		t0 = info.t0,
		duration = info.duration,
		ctx = ctx,
		nextCue = 1,
		nextBeat = 1,
		clip = clip, -- nil = the procedural pose function
		blend = 0,
	}
	-- A clip started while the cross HUSS is showing blends in from the pose drawn now (a rep in
	-- progress), not from the classic stance, which is not on screen: no pop on its first frame.
	if clip and CharacterFX.hussStyle == "cross" and rig.body.ok and rig.stance > 0.003 then
		local from = {}
		for key, motor in rig.joints do
			from[key] = motor.Transform
		end
		rig.move.from = from
	end
	if showData then
		-- Which hand has the ball decides which way round the show is played, and if the HUSS
		-- stance is on screen the show starts from exactly that pose.
		local anim = rig.hussAnim
		local fresh = os.clock() - anim.lastStep < 0.25
		local side = anim.side
		if fresh and anim.rep then
			side = anim.rep.u >= HussAnim.style.floorAt and -anim.rep.from or anim.rep.from
		end
		local show = ShowAnim.new(rig.body, showData, rig.ballBaseSize.X / 2, side < 0)
		if fresh and rig.stance > 0.5 then
			show:takeFrom(anim)
		end
		rig.move.show = show
		ctx.mirror = show.mirror and -1 or 1
	end
	-- A clip's effects that run with it from its first frame (MeteorFX), as well as on its events.
	if clip and definition.begin then
		task.spawn(definition.begin, ctx)
	end
	-- Each move draws the ball's path its own way: its colour, and a length that grows with the
	-- move's family (Moves: trail), from a street move's quick snap to the sky moves' long arcs.
	if definition.trail then
		rig.ballTrail.Lifetime = definition.trail
		rig.ballTrail.Color = ColorSequence.new(Color3.new(1, 1, 1):Lerp(ctx.color, 0.45), ctx.color)
	end
	rig.ballTrail.Enabled = not VFX.quiet
	return true
end

local function endMove(rig)
	rig.move = nil
	rig.hussAnim.rate = 1
	rig.showLight.Brightness = 0
	if rig.moon then
		rig.moon.part:Destroy()
		rig.moon = nil
	end
	-- The ball's own look again (a move may have recoloured its trail or set it alight).
	rig.ballTrail.Lifetime = 0.35
	rig.ballEmitter.Rate = 14
	applyBallLook(rig)
	rig.ballTrail.Enabled = rig.ballLook and rig.ballLook.trail == true
	rig.ball.Size = rig.ballBaseSize
	if rig.planets then
		for _, planet in rig.planets do
			planet.part:Destroy()
		end
		rig.planets = nil
	end
	CharacterFX.moveFinished:Fire(rig.player)
end

-- Per-frame --------------------------------------------------------------------------------------------
local hussPose = {}

local function computeHussPose(s: number, p: number, scale: number)
	local bend = 0.42 * s + 0.2 * p * s
	local drop = LEG * scale * (1 - cos(bend))
	hussPose.root = T(0, -drop, 0)
	hussPose.rh = A(bend, 0, 0.07 * s)
	hussPose.rk = A(-2 * bend, 0, 0)
	hussPose.ra = A(bend, 0, 0)
	hussPose.lh = A(bend, 0, -0.07 * s)
	hussPose.lk = A(-2 * bend, 0, 0)
	hussPose.la = A(bend, 0, 0)
	hussPose.waist = A(-(0.3 * s + 0.26 * p * s), 0, 0)
	hussPose.neck = A(0.24 * s - 0.12 * p * s, 0, 0)
	hussPose.rs = A(0.35 * s + 0.5 * p * s, 0, 0.12 * s)
	hussPose.re = A(0.85 * s - 0.6 * p * s, 0, 0)
	hussPose.ls = A(0.85 * s - 0.55 * p * s, 0, -0.15 * s)
	hussPose.le = A(1.45 * s, 0, 0)
end

-- A clip's joint Transform. The engine takes a rotation within a hair of an exact half turn as no
-- turn at all: CFrame:Lerp between two such frames can give a matrix whose axis cannot be recovered,
-- and the joint is then set to the identity (measured 2026-11-30 on AnimationConstraint joints: a
-- body facing the back flipped to the front for single drawn frames). A target that close to a half
-- turn is read back, and if the joint did not take it, it is turned back a little about the half
-- turn's own axis (a quarter of a degree, then a half, then one), which nothing can see; every write
-- is read back. Any other target is set exactly as before.
local HALF_TURN = math.rad(179.5)
local HALF_TURN_NUDGES = { math.rad(0.25), math.rad(0.5), math.rad(1) }

local function took(motor, written: CFrame): boolean
	local _, off = (written.Rotation:Inverse() * motor.Transform.Rotation):ToAxisAngle()
	return off < 0.01
end

-- The axis n of a rotation that is (nearly) a half turn: (R + I) / 2 = n n^T, so the column with the
-- largest diagonal element is n times a number that is not small.
local function halfTurnAxis(target: CFrame): Vector3
	local _, _, _, r00, r01, r02, r10, r11, r12, r20, r21, r22 = target:GetComponents()
	local column
	if r00 >= r11 and r00 >= r22 then
		column = Vector3.new(r00 + 1, r10, r20)
	elseif r11 >= r22 then
		column = Vector3.new(r01, r11 + 1, r21)
	else
		column = Vector3.new(r02, r12, r22 + 1)
	end
	local axis = column.Magnitude > 1e-6 and column.Unit or Vector3.yAxis
	-- Pointing the way it turns (the skew part is sin(angle) n), so turning back about it makes the
	-- angle smaller, never larger than a half turn.
	if Vector3.new(r21 - r12, r02 - r20, r10 - r01):Dot(axis) < 0 then
		axis = -axis
	end
	return axis
end

local function setTransform(motor, target: CFrame)
	motor.Transform = target
	local _, angle = target:ToAxisAngle()
	if not (angle >= HALF_TURN) then
		return
	end
	if took(motor, target) then
		return
	end
	local axis = halfTurnAxis(target) -- its own axis too: a turn about it keeps it a single turn
	for _, nudge in HALF_TURN_NUDGES do
		local written = target * CFrame.fromAxisAngle(axis, -nudge)
		motor.Transform = written
		if took(motor, written) then
			return
		end
	end
end

local function animate(dt: number)
	local clock = os.clock()
	local now = serverNow()
	for player, rig in rigs do
		local character = rig.character
		if character.Parent == nil or rig.root.Parent == nil then
			destroyRig(player)
			continue
		end
		-- HUSS pump envelope.
		local since = clock - rig.lastHuss
		local pump = 0
		if since < 1.5 then
			pump = since < 0.06 and (since / 0.06) or math.exp(-(since - 0.06) * 8)
			pump *= rig.hussStrength
		end
		local wantStance = (since < 1.4 or CharacterFX.holdStance) and 1 or 0

		local movePose, weight = nil, 0
		local move = rig.move
		if move then
			local u = (now - move.t0) / move.duration
			if CharacterFX.freezeTime then
				u = math.clamp(CharacterFX.freezeTime / Config.Moves[move.id].duration, 0, 0.9999)
			end
			if u >= 1 then
				endMove(rig)
			elseif u >= 0 and move.show then
				-- Choreography: ShowAnim performs it (below, with the joints), then the HUSS takes the
				-- body for the finishing beats, which are real taps.
				local show = move.show
				local data = show.data
				local t = u * data.length
				move.showTime = t
				wantStance = 1
				if t >= data.handover and not move.handed then
					move.handed = true
					local anim = rig.hussAnim
					show:handTo(anim, clock)
					anim.rate = data.length / move.duration
					local beats = data.huss
					if beats and #beats >= 2 then
						anim:expect(beats[2] - beats[1])
					end
				end
				local beats = data.huss
				while beats and move.nextBeat <= #beats and beats[move.nextBeat] <= t do
					local index = move.nextBeat
					move.nextBeat += 1
					CharacterFX.huss(player, index == #beats, true)
				end
			elseif u >= 0 and move.clip then
				-- A clip from Blender: remember which frames we are between; the joints and the
				-- ball are set from them below and in updateBalls.
				local clip = move.clip
				local t = u * clip.duration
				-- The instant the body (and the ball, updateBalls) is posed at: a clip's own camera
				-- reads it too (ShowOffController), so all of them show one instant on every frame.
				move.i0, move.i1, move.a = clip:at(t)
				move.clipTime = t
				-- The clip is blended in from the pose the body had and out to the HUSS stance, joint by
				-- joint the SHORT way round (CFrame:Lerp). So a clip must already face the stance's way
				-- (a whole number of turns) throughout its end blend, and from its first frame through
				-- its start blend: a body turned away during a blend unwinds the wrong way and then
				-- flips when its heading passes a half turn. A move's entry (Moves) may set the blends'
				-- lengths in seconds, clipBlendIn / clipBlendOut; otherwise CLIP_BLEND_IN / _OUT.
				local blendIn = move.definition.clipBlendIn or CLIP_BLEND_IN
				local blendOut = move.definition.clipBlendOut or CLIP_BLEND_OUT
				move.blend = math.min(Moves.smooth(0, blendIn, t), 1 - Moves.smooth(clip.duration - blendOut, clip.duration, t))
				wantStance = math.max(wantStance, Moves.smooth(clip.duration - blendOut - 0.15, clip.duration - blendOut, t))
				local events = clip.events
				local handlers = move.definition.events
				while move.nextCue <= #events and events[move.nextCue].time <= t do
					local event = events[move.nextCue]
					move.nextCue += 1
					local beat = string.match(event.name, "^huss(%d)$")
					if beat then
						CharacterFX.huss(player, tonumber(beat) == 3, true)
					end
					local handler = handlers and handlers[event.name]
					if handler then
						local camera = workspace.CurrentCamera
						move.ctx.cameraDistance = camera and (camera.CFrame.Position - move.ctx.origin.Position).Magnitude or 0
						task.spawn(handler, move.ctx)
					end
				end
			elseif u >= 0 then
				movePose = move.definition.pose(u, move.ctx)
				rig.movePose = movePose
				local finisher = Moves.smooth(0.62, 0.7, u)
				weight = 1 - finisher
				wantStance = math.max(wantStance, finisher)
				local cues = move.definition.cues
				while move.nextCue <= #cues and cues[move.nextCue][1] <= u do
					local cue = cues[move.nextCue]
					move.nextCue += 1
					local camera = workspace.CurrentCamera
					move.ctx.cameraDistance = camera and (camera.CFrame.Position - move.ctx.origin.Position).Magnitude or 0
					task.spawn(cue[2], move.ctx)
				end
				while move.nextBeat <= #Moves.HUSS_BEATS and Moves.HUSS_BEATS[move.nextBeat] <= u do
					local index = move.nextBeat
					move.nextBeat += 1
					CharacterFX.huss(player, index == #Moves.HUSS_BEATS, true)
				end
			end
		end
		if not rig.move then
			rig.movePose = nil
		end

		rig.stance += (wantStance - rig.stance) * math.min(1, dt * (wantStance > rig.stance and 12 or 4))
		local stance = rig.stance
		local clipMove = rig.move and rig.move.clip and rig.move.i0 and rig.move
		local showMove = rig.move and rig.move.show and rig.move.showTime and rig.move
		if showMove then
			if not (rig.animator and rig.animator.EvaluationThrottled) then
				local show = showMove.show
				local anim = rig.hussAnim
				local space = rig.body:space()
				if showMove.handed then
					anim:step(dt, clock)
					if anim.bounced then
						CharacterFX.bounced:Fire(rig.player, space * Vector3.new(anim.ball.X, anim.radius, anim.ball.Z), anim.bigBounce)
					end
				else
					show:step(dt * show.data.length / showMove.duration, showMove.showTime)
					if show.bounced then
						local spot = space * show.bouncePoint
						CharacterFX.bounced:Fire(rig.player, spot, false)
						VFX.burst(spot - Vector3.new(0, show.radius - 0.3, 0), "smoke", Color3.fromRGB(190, 190, 205), 4, { speed = 7, spread = 80, size = 1.2, grow = 2, lifetime = 0.5, alpha = 0.6, accel = Vector3.new(0, 1, 0) })
					end
					if show.caught then
						CharacterFX.caught:Fire(rig.player, space * show.ball)
					end
					local handlers = showMove.definition.showEvents
					for _, name in show.fired do
						local handler = handlers and handlers[name]
						if handler then
							local camera = workspace.CurrentCamera
							showMove.ctx.cameraDistance = camera and (camera.CFrame.Position - showMove.ctx.origin.Position).Magnitude or 0
							task.spawn(handler, showMove.ctx)
						end
					end
				end
				-- Eased in over whatever was playing; a show that began in the HUSS stance is in at once.
				rig.body:apply(stance)
				rig.showLight.Brightness = PLAY_LIGHT * stance
			end
			continue
		end
		if stance < 0.003 and not movePose and not clipMove then
			if not rig.move and rig.showLight.Brightness ~= 0 then
				rig.showLight.Brightness = 0
			end
			continue
		end
		if CharacterFX.hussStyle == "cross" and rig.body.ok and not movePose and not clipMove then
			-- The new HUSS takes the whole body, eased in and out over whatever was playing.
			if not (rig.animator and rig.animator.EvaluationThrottled) then
				local speed = rig.root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
				local walking = math.clamp((speed.Magnitude - 1.5) / 5, 0, 1)
				rig.walking += (walking - rig.walking) * math.min(1, dt * 10)
				local anim = rig.hussAnim
				anim:step(dt, clock, rig.walking > 0.01 and { walking = rig.walking, hips = rig.joints.root.Transform } or nil)
				rig.body:apply(stance, 1 - rig.walking)
				rig.showLight.Brightness = HUSS_LIGHT * stance
				if anim.bounced then
					local floorSpot = rig.body:space() * Vector3.new(anim.ball.X, anim.radius, anim.ball.Z)
					CharacterFX.bounced:Fire(rig.player, floorSpot, anim.bigBounce)
				end
			end
			continue
		end
		computeHussPose(stance, pump, rig.scale)
		if clipMove then
			-- Absolute: the clip replaces the default animation instead of riding on top of it.
			local clip = clipMove.clip
			local i0, i1, a, blend = clipMove.i0, clipMove.i1, clipMove.a, clipMove.blend
			local reach = rig.humanoid.HipHeight / clip.hipHeight
			-- (x ShowDim.boost(): his key light keeps its look while the performer's venue is dimmed.)
			local boost = rig.isLocal and require(script.Parent.ShowDim).boost() or 1
			rig.showLight.Brightness = SHOW_LIGHT * blend * (1 - (1 - SHOW_LIGHT_IN_SILHOUETTE) * (rig.moon and rig.moon.k or 0)) * boost
			-- (The start blend from the pose drawn as it began, when playMove kept one.)
			local from = clipMove.from and clipMove.clipTime < (clipMove.definition.clipBlendIn or CLIP_BLEND_IN) and clipMove.from
			for key, motor in rig.joints do
				local target = clip:joint(motor.Name, i0, i1, a)
				if key == "root" then
					-- (A clip that keeps its altitude comes down by ClipPlayer:drop; 0 for others.)
					target = CFrame.new(clip:root(i0, i1, a) * reach - Vector3.new(0, clip:drop(i0, i1, a, reach), 0)) * target
				end
				if blend >= 0.999 then
					setTransform(motor, target)
				else
					local base = from and from[key]
					if not base then
						base = motor.Transform
						if stance > 0.003 then
							base *= hussPose[key] or IDENTITY
						end
					end
					setTransform(motor, base:Lerp(target, blend))
				end
			end
			continue
		end
		-- Everything below multiplies onto what the Animator wrote this frame. On a frame the
		-- Animator skipped (a throttled, distant character) that would stack on our own last
		-- write, so leave the pose alone until it evaluates again.
		if rig.animator and rig.animator.EvaluationThrottled then
			continue
		end
		for key, motor in rig.joints do
			local extra = hussPose[key] or IDENTITY
			local poseCF = movePose and movePose[key]
			if poseCF then
				if weight < 0.999 then
					poseCF = IDENTITY:Lerp(poseCF, weight)
				end
				motor.Transform = motor.Transform * poseCF * extra
			elseif stance > 0.003 then
				motor.Transform = motor.Transform * extra
			end
		end
	end
end

local scaleCheckClock = 0

-- Where a ball of `radius` goes so that his soles stand on its top (a clip's ball.under): under the
-- midpoint of the two feet, with the lower sole on its surface. Read from the real feet as posed
-- this frame (the body is posed on PreSimulation, this runs before the frame is drawn).
-- A sole: where the foot's bottom face is (x, z), as low as the foot's box reaches (y): a tilted
-- foot (a deep squat) touches with an edge, not with the middle of its sole.
local function sole(foot: BasePart): Vector3
	local cf, size = foot.CFrame, foot.Size
	local low = cf.Position.Y - (math.abs(cf.RightVector.Y) * size.X + math.abs(cf.UpVector.Y) * size.Y + math.abs(cf.LookVector.Y) * size.Z) / 2
	local face = cf:PointToWorldSpace(Vector3.new(0, -size.Y / 2, 0))
	return Vector3.new(face.X, low, face.Z)
end

local function underSoles(character: Model, radius: number): Vector3?
	local right = character:FindFirstChild("RightFoot") :: BasePart?
	local left = character:FindFirstChild("LeftFoot") :: BasePart?
	if not right or not left then
		return nil
	end
	local a, b = sole(right), sole(left)
	local mid = (a + b) / 2
	local half = ((a - b) * Vector3.new(1, 0, 1)).Magnitude / 2
	return Vector3.new(mid.X, math.min(a.Y, b.Y) - math.sqrt(math.max(0, radius * radius - half * half)), mid.Z)
end

local function updateBalls(dt: number)
	local clock = os.clock()
	if clock - scaleCheckClock > 1 then
		scaleCheckClock = clock
		for player, rig in rigs do
			if not rig.move and math.abs(rig.character:GetScale() - rig.scale) > 0.01 then
				task.spawn(buildRig, player, rig.character)
			end
		end
	end
	for _, rig in rigs do
		local ball = rig.ball
		local root = rig.root
		local hand = rig.rightHand
		if not hand or hand.Parent == nil then
			hand = rig.character:FindFirstChild("RightHand")
			rig.rightHand = hand
			if not hand then
				continue
			end
		end
		local radius = rig.ballBaseSize.X / 2
		local groundY = root.Position.Y - rig.humanoid.HipHeight - root.Size.Y / 2
		local carry = (hand.CFrame * CFrame.new(0, -0.55 * rig.scale - radius * 0.35, -0.2 * rig.scale)).Position
		local targetPosition = carry
		local spin = 2
		local snap = 26
		local pose = rig.movePose
		local move = rig.move
		local clipRotation = nil
		local clipSize = nil -- a clip's ball size this frame, only when it has the track (ClipPlayer: ball.size)
		if move and move.clip and move.i0 and move.clip.ball then
			-- The ball as animated in Blender: on its own path, or riding in a hand. While a hand
			-- holds it, it follows the real hand, so it stays in the hand on any avatar.
			local clip, track = move.clip, move.clip.ball
			local i0, i1, a = move.i0, move.i1, move.a
			local origin = move.ctx.origin
			local reach = rig.humanoid.HipHeight / clip.hipHeight
			-- A clip may change the ball's size (track.size, 1 = the normal ball): its radius here and
			-- in the clip grow with it. A held ball's grip in the clip already allows for it. Eased in
			-- and out with the clip (move.blend), as the ball's place is; 1 for a clip without the track.
			local sized = 1
			if track.size then
				sized = 1 + (track.size[i0] + (track.size[i1] - track.size[i0]) * a - 1) * move.blend
				clipSize = sized -- the clip's own size wins over a procedural move's leftover ballScale
			end
			local sizedRadius = radius * sized
			local p = track.pos[i0]:Lerp(track.pos[i1], a)
			local flat = origin:VectorToWorldSpace(Vector3.new(p.X * reach, 0, p.Z * reach))
			local lift = (p.Y - CLIP_BALL_RADIUS * sized) * reach - clip:drop(i0, i1, a, reach)
			local target = Vector3.new(origin.Position.X + flat.X, move.ctx.ground.Y + sizedRadius + lift, origin.Position.Z + flat.Z)
			local holdRight = track.holdRight[i0] + (track.holdRight[i1] - track.holdRight[i0]) * a
			if holdRight > 0 then
				target = target:Lerp(hand.CFrame:PointToWorldSpace(track.inRight[i0]:Lerp(track.inRight[i1], a) * rig.scale), holdRight)
			end
			local holdLeft = track.holdLeft[i0] + (track.holdLeft[i1] - track.holdLeft[i0]) * a
			local leftHand = rig.leftHand
			if holdLeft > 0 and leftHand and leftHand.Parent then
				target = target:Lerp(leftHand.CFrame:PointToWorldSpace(track.inLeft[i0]:Lerp(track.inLeft[i1], a) * rig.scale), holdLeft)
			end
			-- A ball he stands on (track.under) follows his real feet, so the soles meet its top on any
			-- avatar; nothing else decides where it is while that is 1.
			local under = track.under and (track.under[i0] + (track.under[i1] - track.under[i0]) * a) or 0
			if under > 0 then
				local spot = underSoles(rig.character, sizedRadius)
				if spot then
					target = target:Lerp(spot, under)
				end
			end
			-- A held ball follows the real hand, and a real avatar's arm is not always as long as the
			-- one the clip was drawn on. Where the clip has the ball on the floor it is on the floor
			-- (as far as he does not stand on it: by 1 - under), and whatever the hand or the feet do it
			-- never goes through it.
			local floorY = move.ctx.ground.Y + sizedRadius
			local onFloor = p.Y <= CLIP_BALL_RADIUS * sized + 0.03
			if (onFloor and under <= 0) or target.Y < floorY then
				target = Vector3.new(target.X, floorY, target.Z)
			elseif onFloor and under < 1 then
				target = Vector3.new(target.X, target.Y + (floorY - target.Y) * (1 - under), target.Z)
			end
			targetPosition = carry:Lerp(target, move.blend)
			snap = 1e6 -- exactly where the clip says: any lag would pull it out of the hand
			if move.blend > 0.5 then
				clipRotation = origin.Rotation * track.rot[i0]:Lerp(track.rot[i1], a)
			end
		elseif move and move.show and move.showTime then
			-- A show says exactly where the ball is, and so does the HUSS it hands over to.
			local show = move.show
			local point = move.handed and rig.hussAnim.ball or show.ball
			if show.mirror and rig.leftHand and rig.leftHand.Parent then
				carry = (rig.leftHand.CFrame * CFrame.new(0, -0.55 * rig.scale - radius * 0.35, -0.2 * rig.scale)).Position
			end
			if point then
				targetPosition = carry:Lerp(rig.body:space() * point, math.min(1, rig.stance * 1.6))
			end
			spin = 12
			snap = 1e6
		elseif move and pose and pose.ball then
			local origin = move.ctx.origin
			local flat = origin:VectorToWorldSpace(Vector3.new(pose.ball.X, 0, pose.ball.Z))
			targetPosition = Vector3.new(origin.Position.X + flat.X, move.ctx.ground.Y + pose.ball.Y, origin.Position.Z + flat.Z)
			spin = pose.ballSpin or 8
			snap = 40
		elseif not move and CharacterFX.hussStyle == "cross" and rig.body.ok and rig.hussAnim.ball then
			-- The new HUSS says exactly where the ball is. Out of the stance it is carried in
			-- whichever hand had it last.
			local anim = rig.hussAnim
			if anim.side < 0 and rig.leftHand and rig.leftHand.Parent then
				carry = (rig.leftHand.CFrame * CFrame.new(0, -0.55 * rig.scale - radius * 0.35, -0.2 * rig.scale)).Position
			end
			targetPosition = rig.stance > 0.003 and carry:Lerp(rig.body:space() * anim.ball, math.min(1, rig.stance * 1.6)) or carry
			spin = anim.rep and 16 or 3
			snap = 1e6
		elseif not move then
			-- Dribble: one hard bounce per HUSS.
			local since = clock - rig.lastHuss
			local period = rig.hussInterval
			if since < period then
				local k = since / period
				local drop = 1 - (2 * k - 1) ^ 2
				local floorPoint = Vector3.new(carry.X, groundY + radius, carry.Z) + root.CFrame.LookVector * 0.5 * rig.scale
				targetPosition = carry:Lerp(floorPoint, drop)
				spin = 14
				snap = 60
				if k >= 0.5 and not rig.bounceFired then
					rig.bounceFired = true
					CharacterFX.bounced:Fire(rig.player, floorPoint)
				end
			end
		end
		rig.ballPosition = rig.ballPosition:Lerp(targetPosition, math.min(1, dt * snap))
		if (rig.ballPosition - targetPosition).Magnitude > 60 then
			rig.ballPosition = targetPosition
		end
		rig.ballAngle += spin * dt
		local scale = clipSize or (move and pose and pose.ballScale) or 1
		local size = rig.ballBaseSize * scale
		if ball.Size ~= size then
			ball.Size = size
		end
		ball.CFrame = CFrame.new(rig.ballPosition) * (clipRotation or CFrame.Angles(rig.ballAngle, rig.ballAngle * 0.4, 0))
		if rig.ballLook and rig.ballLook.rainbow then
			ball.Color = Color3.fromHSV((clock * 0.4) % 1, 0.75, 1)
		end

		-- The key light and the backlight are placed for THIS client's camera.
		local chest = rig.chest
		if chest and chest.Parent and (rig.showLight.Brightness > 0 or rig.moon) then
			local camera = workspace.CurrentCamera
			local eye = camera and camera.CFrame.Position or chest.Position + Vector3.new(0, 0, 10)
			local away = chest.Position - eye
			local toEye = away.Magnitude > 0.1 and -away.Unit or Vector3.zAxis
			rig.keyPart.CFrame = CFrame.new(chest.Position + toEye * 6 + Vector3.new(0, 3, 0))
			local moon = rig.moon
			if moon then
				local age = clock - moon.t0
				local k
				if age < moon.rise then
					k = 1 - (1 - age / moon.rise) ^ 3
				elseif age < moon.rise + moon.hold then
					k = 1
				else
					k = 1 - math.clamp((age - moon.rise - moon.hold) / moon.fall, 0, 1)
				end
				moon.k = k
				if age > moon.rise + moon.hold + moon.fall then
					moon.part:Destroy()
					rig.moon = nil
				else
					local size = MOON_SIZE * rig.scale * math.max(k, 0.02)
					moon.part.Size = Vector3.new(size, size, size)
					moon.part.CFrame = CFrame.new(chest.Position - toEye * MOON_DISTANCE)
				end
			end
		end

		if rig.planets and move then
			local u = (serverNow() - move.t0) / move.duration
			local collapse = Moves.smooth(Moves.IMPACT - 0.1, Moves.IMPACT, u)
			local center = rig.character:FindFirstChild("UpperTorso")
			local centerPosition = center and center.Position or root.Position
			for _, planet in rig.planets do
				local angle = clock * planet.speed + planet.phase
				local r = planet.radius * (1 - collapse)
				planet.part.CFrame = CFrame.new(centerPosition + Vector3.new(math.cos(angle) * r, math.sin(angle * 0.7 + planet.phase) * planet.tilt * r, math.sin(angle) * r))
				planet.part.Transparency = collapse > 0.98 and 1 or 0
			end
		end
	end
end

function CharacterFX.init()
	local function track(player: Player)
		player.CharacterAdded:Connect(function(character)
			task.spawn(buildRig, player, character)
		end)
		player.CharacterRemoving:Connect(function()
			destroyRig(player)
		end)
		if player.Character then
			task.spawn(buildRig, player, player.Character)
		end
	end
	for _, player in Players:GetPlayers() do
		track(player)
	end
	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(destroyRig)

	RunService.PreSimulation:Connect(animate)
	RunService:BindToRenderStep("HussBalls", Enum.RenderPriority.Character.Value + 1, updateBalls)
end

-- Where the performer should stand and face for a show-off at `position`: towards the venue's
-- dance floor.
function CharacterFX.showOrigin(position: Vector3, venue): CFrame
	local floor = (venue or WorldSpec.Party).floorCenter
	return CFrame.lookAt(position, Vector3.new(floor.X, position.Y, floor.Z))
end


-- Lab and dev tools: switch how a HUSS is performed.
function CharacterFX.setHussStyle(name: string): string
	if name == "cross" or name == "classic" then
		CharacterFX.hussStyle = name
	end
	return "huss style: " .. CharacterFX.hussStyle
end

return CharacterFX
