-- The opening for brand-new players (the tutorial, 2026-12-01): no black card. The three lines that set up
-- the whole joke appear over the live game in the upper middle, one at a time, while the camera eases from a
-- wide view (high and far behind him: the dark court in front of him, the lit party beyond) into the ordinary
-- play camera. He has full control from the first frame: nothing here takes or blocks input, and his first
-- HUSS or first step (or a turn of the camera) sends the camera home within a third of a second and fades the
-- lines. A soft light keeps him visible until his first HUSS turns the HUSS light on. It plays only on a first
-- join. Intro.active while it runs. REDUCE EFFECTS / Reduce Motion: no camera move and no pops, the lines
-- fade in and out over the play camera.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local HussController = require(script.Parent.Parent.HussController)
local State = require(script.Parent.Parent.State)
local VFX = require(script.Parent.Parent.VFX)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Theme = require(script.Parent.Theme)

local Intro = {}

Intro.active = false

local C = Theme.colors

-- y: the line's centre as a share of the screen's height (the upper middle, over the sky and the party's glow,
-- clear of him: he stands in the lower half of every frame of the camera's way in).
local LINES = {
	{ text = "IN THIS TOWN...", size = 40, color = Color3.fromRGB(235, 238, 255), at = 0.2, y = 0.17 },
	{ text = "EVERYONE'S OUT PARTYING.", size = 46, color = C.pink, at = 1.25, y = 0.25 },
	{ text = "EXCEPT ME.", size = 78, color = C.orange, at = 2.45, y = 0.355 },
}
local HOLD_UNTIL = 4.2 -- the lines fade from here when nobody did anything
local EASE = 3.0 -- the wide view to the play camera, untouched
local HURRY = 0.3 -- the rest of the way home after his first HUSS or step
-- The wide view, from his focus: this far back from him (away from the party), this high, looking at a point this
-- far toward the party; the lens a little narrower than the play camera's.
local WIDE = { back = 22, up = 8.5, ahead = 21, aimUp = -3, fov = 60 } -- (from the spawn: over the court's end, him at about 0.6 of the height)

local runId = 0
local softLight: PointLight? = nil

local function smooth(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

-- The soft light on him: on until his first HUSS (the HUSS light takes over from there).
local function lightHim(root: BasePart)
	if softLight and softLight.Parent then
		return
	end
	local light = Instance.new("PointLight")
	light.Name = "IntroSoftLight"
	light.Range = 16
	light.Brightness = 1.1
	light.Color = Color3.fromRGB(255, 236, 214)
	light.Shadows = false
	light.Parent = root -- this client's own: it is not replicated
	softLight = light
	local connection
	connection = HussController.tapped:Connect(function()
		connection:Disconnect()
		if light.Parent then
			Kit.tween(light, 0.5, { Brightness = 0 })
			task.delay(0.55, function()
				light:Destroy()
			end)
		end
	end)
end

local function play()
	runId += 1
	local myRun = runId
	local STEP = "HussIntroCamera_" .. myRun
	Intro.active = true
	Intro.homeAt, Intro.linesGoneAt = nil, nil -- (seconds after it began: the dev link's `intro status`)
	local reduced = Motion.reduced()

	-- The lines, over the live game.
	local root = Hud.elements().root
	local holder = Kit.frame({ Name = "Intro", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 100, Parent = root })
	local labels = {}
	for _, line in LINES do
		local label = Kit.text({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, line.y),
			Size = UDim2.new(0.94, 0, 0, line.size + 16),
			Font = Theme.fontComic,
			Text = line.text,
			TextSize = line.size,
			TextColor3 = line.color,
			TextTransparency = 1,
			ZIndex = 101,
			Parent = holder,
		})
		local constraint = Instance.new("UITextSizeConstraint")
		constraint.MaxTextSize = line.size
		constraint.MinTextSize = 14
		constraint.Parent = label
		label.TextScaled = true -- a phone's narrow screen: the long line shrinks to fit rather than run off it
		local stroke = Kit.textStroke(label, C.stroke, 4)
		stroke.Transparency = 1
		table.insert(labels, { label = label, stroke = stroke, line = line })
	end

	-- The camera: from the wide view into the play camera, on the player's own character.
	local camera = workspace.CurrentCamera
	local character = Players.LocalPlayer.Character or Players.LocalPlayer.CharacterAdded:Wait()
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local hrp = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if hrp then
		lightHim(hrp)
	end
	local hurried: number? = nil -- os.clock() of his first HUSS or step
	local hurryFrom: CFrame? = nil
	local hurryFov = 70
	local cameraDone = reduced or not (camera and humanoid and hrp)
	local connections = {}
	local function hurry()
		if not hurried then
			hurried = os.clock()
		end
	end
	if not cameraDone then
		-- Wait for the play camera to be on him (it is on the frame he spawns, normally), then measure it: where it
		-- stands relative to the point it looks at, and that point relative to him.
		local deadline = os.clock() + 3
		while os.clock() < deadline and not (camera.CameraType == Enum.CameraType.Custom and camera.CameraSubject == humanoid) do
			RunService.RenderStepped:Wait()
		end
		RunService.RenderStepped:Wait()
		local home = camera.CFrame
		local homeFov = VFX.baseFov -- (VFX puts baseFov on the camera every frame, after this)
		local lift = camera.Focus.Position - hrp.Position
		local homeOffset = home.Position - camera.Focus.Position
		local function target(): CFrame
			return CFrame.new(hrp.Position + lift + homeOffset) * home.Rotation
		end
		-- Toward the party's stage, flat.
		local toward = (WorldSpec.Party.stage - hrp.Position) * Vector3.new(1, 0, 1)
		toward = toward.Magnitude > 1 and toward.Unit or -Vector3.zAxis
		local focus = hrp.Position + lift
		local wide = CFrame.lookAt(focus - toward * WIDE.back + Vector3.new(0, WIDE.up, 0), focus + toward * WIDE.ahead + Vector3.new(0, WIDE.aimUp, 0))
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = wide
		VFX.baseFov = WIDE.fov
		local started = os.clock()
		local function finish(giveBack: boolean)
			cameraDone = true
			pcall(function()
				RunService:UnbindFromRenderStep(STEP)
			end)
			if not Hud.cinematic then
				VFX.baseFov = homeFov -- (a show-off that took the camera sets its own lens)
			end
			if giveBack then
				camera.CFrame = target()
				camera.CameraType = Enum.CameraType.Custom
				if humanoid.Parent then
					camera.CameraSubject = humanoid
				end
			end
			Intro.homeAt = os.clock() - started
			Intro.hurriedAt = hurried and (hurried - started) or nil
		end
		RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, function()
			if runId ~= myRun then
				finish(false)
				return
			end
			if Hud.cinematic or camera.CameraType ~= Enum.CameraType.Scriptable or not hrp.Parent then
				-- Something else has the camera now (a show-off, a respawn, a dev command): let it.
				finish(false)
				return
			end
			local now = os.clock()
			if hurried then
				if not hurryFrom then
					hurryFrom = camera.CFrame
					hurryFov = VFX.baseFov
				end
				local k = (now - hurried) / HURRY
				if k >= 1 then
					finish(true)
					return
				end
				local e = smooth(k)
				camera.CFrame = hurryFrom:Lerp(target(), e)
				VFX.baseFov = hurryFov + (homeFov - hurryFov) * e
				return
			end
			local k = (now - started) / EASE
			if k >= 1 then
				finish(true)
				return
			end
			local e = smooth(k)
			camera.CFrame = wide:Lerp(target(), e)
			VFX.baseFov = WIDE.fov + (homeFov - WIDE.fov) * e
		end)
		-- Turning the camera counts as taking over too (the camera is the game's again at once, near enough).
		table.insert(connections, UserInputService.InputBegan:Connect(function(input, processed)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.MouseButton2 or (kind == Enum.UserInputType.Touch and not processed) then
				hurry()
			end
		end))
		table.insert(connections, UserInputService.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseWheel or (input.KeyCode == Enum.KeyCode.Thumbstick2 and input.Position.Magnitude > 0.3) then
				hurry()
			end
		end))
	end
	table.insert(connections, HussController.tapped:Connect(hurry))
	if humanoid and hrp then
		-- His first step (the controls' move direction, or his feet carrying him: a jump, a walk by other means) also
		-- takes over, with or without the camera move.
		table.insert(connections, RunService.Heartbeat:Connect(function()
			local flat = hrp.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
			if humanoid.MoveDirection.Magnitude > 0.1 or humanoid.Jump or flat.Magnitude > 3 then
				hurry()
			end
		end))
	end

	local start = os.clock()
	local shown = 0
	while runId == myRun and not hurried and os.clock() - start < HOLD_UNTIL do
		local t = os.clock() - start
		for index, entry in labels do
			if index > shown and t >= entry.line.at then
				shown = index
				Kit.tween(entry.label, 0.25, { TextTransparency = 0 })
				Kit.tween(entry.stroke, 0.25, { Transparency = 0 })
				Kit.pop(entry.label, index == #labels and 0.5 or 0.15, 0.3) -- (Kit.pop holds still with REDUCE EFFECTS)
			end
		end
		RunService.RenderStepped:Wait()
	end
	Intro.linesGoneAt = os.clock() - start
	for _, entry in labels do
		Kit.tween(entry.label, hurried and 0.25 or 0.5, { TextTransparency = 1 })
		Kit.tween(entry.stroke, hurried and 0.25 or 0.5, { Transparency = 1 })
	end
	task.wait(hurried and 0.3 or 0.55)
	holder:Destroy()
	-- The camera finishes on its own clock (it may still be easing home when the lines have gone).
	while runId == myRun and not cameraDone do
		RunService.RenderStepped:Wait()
	end
	for _, connection in connections do
		connection:Disconnect()
	end
	if runId == myRun then
		Intro.active = false
	end
end

function Intro.init()
	State.onReady(function()
		local counters = State.get("counters") or {}
		if (State.get("tutorial") or Config.Tutorial.DONE) == Config.Tutorial.HUSS and (counters.showOffs or 0) == 0 then
			task.spawn(play)
		end
	end)
end

-- Studio only (the lab: a recording starts after the playtest does, so it always misses the join): the opening
-- again, exactly as on a first join, from the wide view with the lines. Safe at any time: a running one gives way.
function Intro.replay(): boolean
	if not RunService:IsStudio() then
		return false
	end
	runId += 1 -- a running opening lets go of the camera and its lines at its next frame
	for _, item in Hud.elements().root:GetChildren() do
		if item.Name == "Intro" then
			item:Destroy()
		end
	end
	local camera = workspace.CurrentCamera
	if camera.CameraType == Enum.CameraType.Scriptable and not Hud.cinematic then
		camera.CameraType = Enum.CameraType.Custom
	end
	if softLight then
		softLight:Destroy()
		softLight = nil
	end
	task.defer(play)
	return true
end

return Intro
