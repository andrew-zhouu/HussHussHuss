-- The opening for brand-new players (the tutorial, 2026-12-01): no black card. The three lines that set up
-- the whole joke appear over the live game in the sky at the top of the screen, one at a time, while the camera eases from a
-- wide view (high and far behind him: the dark court in front of him, the lit party beyond) into the ordinary
-- play camera. He has full control from the first frame and nothing he does cancels it: nothing here takes or
-- blocks input, a HUSS lets the ease run on (home within a second of it), a step or a turn of the camera brings it
-- home within a third of a second, and the lines keep their schedule; Intro.finish() ends it. Alone under one light: a soft pool on the court round him and a light on him keep his outline and his
-- ball readable from the wide view, until his first HUSS turns the HUSS light on (it fades, no pop). It plays only on a first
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

-- The caption block stands in the sky above the horizon: the top band of the screen (BLOCK: from 3% to 18% of the
-- height, above the party's roof in the wide view and in the play camera), centred and narrow enough to stay clear of
-- Roblox's own buttons at the top left of a phone, never over the party's building or him. Each line takes `share`
-- of the block's height and its type shrinks to fit (never above `size` points); EXCEPT ME. is the largest.
local BLOCK = { top = 0.03, height = 0.15, width = 0.6 }
local LINES = {
	{ text = "IN THIS TOWN...", size = 28, share = 0.27, color = Color3.fromRGB(235, 238, 255), at = 0.2 },
	{ text = "EVERYONE'S OUT PARTYING.", size = 32, share = 0.31, color = C.pink, at = 0.9 },
	{ text = "EXCEPT ME.", size = 52, share = 0.42, color = C.orange, at = 1.6 },
}
local HOLD_UNTIL = 2.7 -- the lines fade from here when nobody did anything: gone (FADE) before the camera is home at EASE,
-- so no line is ever on screen with the play camera's tilt, where the party's roof would reach them
local FADE = 0.35
local EASE = 3.0 -- the wide view to the play camera, untouched
local HURRY = 0.3 -- the rest of the way home after his first step (or a turn of the camera, or Intro.finish)
local HUSS_HOME = 1.0 -- after his first HUSS the ease runs on and is home within this (or at EASE, if sooner)
-- The wide view, from his focus: this far back from him (away from the party), this high, looking at a point this
-- far toward the party; the lens a little narrower than the play camera's.
local WIDE = { back = 18, up = 4.4, ahead = 40, aimUp = -2.1, fov = 60 } -- (from the spawn: inside the court's fence, nearly level, so the party sits under the caption band and he at about 0.55-0.73 of the height)

local runId = 0
local current = nil -- the opening running now: { run, finish }
local lights: { Light }? = nil -- the light on him while the opening's light is on

local function smooth(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

-- Alone under one light: a soft pool on the court round him (a spot high over him, looking down) and a fill on him,
-- both riding with him (attachments in his root; this client's own, never replicated). On until his first HUSS, then
-- they fade as the HUSS light comes up; with effects reduced they simply go off.
local LIGHT = { poolHeight = 14, poolAngle = 70, poolRange = 30, poolBrightness = 6, fillBrightness = 3, fillRange = 12, color = Color3.fromRGB(255, 232, 200) }
local function lightHim(root: BasePart)
	if lights and lights[1].Parent then
		return
	end
	local high = Instance.new("Attachment")
	high.Name = "IntroPool"
	high.Position = Vector3.new(0, LIGHT.poolHeight, 0)
	high.Parent = root
	local pool = Instance.new("SpotLight")
	pool.Face = Enum.NormalId.Bottom
	pool.Angle = LIGHT.poolAngle
	pool.Range = LIGHT.poolRange
	pool.Brightness = LIGHT.poolBrightness
	pool.Color = LIGHT.color
	pool.Shadows = false
	pool.Parent = high
	local front = Instance.new("Attachment")
	front.Name = "IntroFill"
	front.Position = Vector3.new(0, 2.5, 3) -- a little up and behind him, where the camera comes from
	front.Parent = root
	local fill = Instance.new("PointLight")
	fill.Range = LIGHT.fillRange
	fill.Brightness = LIGHT.fillBrightness
	fill.Color = LIGHT.color
	fill.Shadows = false
	fill.Parent = front
	local mine = { pool, fill }
	lights = mine
	local connection
	connection = HussController.tapped:Connect(function()
		connection:Disconnect()
		local fade = Motion.reduced() and 0 or 0.6
		for _, light in mine do
			if fade > 0 then
				Kit.tween(light, fade, { Brightness = 0 })
			else
				light.Brightness = 0
			end
		end
		task.delay(fade + 0.05, function()
			high:Destroy()
			front:Destroy()
		end)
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
	local holder = Kit.frame({
		Name = "Intro",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, BLOCK.top),
		Size = UDim2.fromScale(BLOCK.width, BLOCK.height),
		BackgroundTransparency = 1,
		ZIndex = 100,
		Parent = root,
	})
	local labels = {}
	local y = 0
	for _, line in LINES do
		local label = Kit.text({
			Name = "Line",
			Position = UDim2.fromScale(0, y),
			Size = UDim2.fromScale(1, line.share),
			Font = Theme.fontComic,
			Text = line.text,
			TextSize = line.size,
			TextColor3 = line.color,
			TextTransparency = 1,
			ZIndex = 101,
			Parent = holder,
		})
		y += line.share
		local constraint = Instance.new("UITextSizeConstraint")
		constraint.MaxTextSize = line.size
		constraint.MinTextSize = 10
		constraint.Parent = label
		label.TextScaled = true -- the type fits the band on every screen
		local stroke = Kit.textStroke(label, C.stroke, line.size >= 40 and 3.5 or 2.5)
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
	-- What he does never cancels the opening (Andrew: "Let the camera establish the venue while the player is already
	-- able to move or HUSS"). A HUSS lets the camera's ease run on, faster, home within HUSS_HOME of it; a step (or a turn
	-- of the camera) needs the play camera: home in HURRY. The lines keep their own schedule either way; only
	-- Intro.finish() (the tutorial's next prompt) cuts them short.
	local hurried: number? = nil -- os.clock() of his first step or camera turn
	local hussedAt: number? = nil -- os.clock() of his first HUSS
	local finishing = false -- Intro.finish(): the lines go now
	local hurryFrom: CFrame? = nil
	local hurryFov = 70
	local cameraDone = reduced or not (camera and humanoid and hrp)
	local connections = {}
	local function hurry()
		if not hurried then
			hurried = os.clock()
		end
	end
	local function hussed()
		if not hussedAt then
			hussedAt = os.clock()
		end
	end
	current = {
		run = myRun,
		finish = function()
			finishing = true
			hurry()
		end,
	}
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
			Intro.hussedAt = hussedAt and (hussedAt - started) or nil
		end
		local k = 0 -- how far along the ease is, 0..1: 1/EASE a second, or faster after a HUSS
		RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, function(dt)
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
			local rate = 1 / EASE
			if hussedAt then
				-- After a HUSS the ease runs on at whatever pace lands it HUSS_HOME after the HUSS (never slower).
				local left = HUSS_HOME - (now - hussedAt)
				rate = left > 0.02 and math.max(rate, (1 - k) / left) or math.huge
			end
			k = math.min(1, k + dt * rate)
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
	table.insert(connections, HussController.tapped:Connect(hussed))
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
	while runId == myRun and not finishing and os.clock() - start < HOLD_UNTIL do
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
		Kit.tween(entry.label, finishing and 0.25 or FADE, { TextTransparency = 1 })
		Kit.tween(entry.stroke, finishing and 0.25 or FADE, { Transparency = 1 })
	end
	task.wait(finishing and 0.3 or FADE + 0.05)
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
		current = nil
	end
end

-- Ends the opening now, if it is running: the lines fade within 0.25 s and the camera comes home (HURRY) if it is not
-- there yet. TUT-A's flow calls it when the tutorial's first prompt changes, so the lines never share the screen with it.
function Intro.finish()
	if current and current.run == runId then
		current.finish()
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
	if lights then
		for _, light in lights do
			if light.Parent then
				light.Parent:Destroy() -- its attachment
			end
		end
		lights = nil
	end
	task.defer(play)
	return true
end

return Intro
