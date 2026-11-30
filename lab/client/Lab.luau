-- The animation lab's client: fixed cameras, one-key triggers and a small panel. See
-- lab/LabServer.server.luau for what the lab is.
--
-- By hand:   F or click = one HUSS tap     1-8 = play that show-off move     R = replay the last thing
--            C = next camera               X = effects on/off                H = hide/show the panel
--            F8 = move 6 as the old procedural Meteor Dunk (the rollback) or the new clip
-- By script: node tools/devlink.js send client <command> ...
--   tap [count] [interval]        that many HUSS taps, `interval` seconds apart (default 0.3)
--   stream <per second> <seconds> taps at a steady rate
--   pattern <gap> <gap> ...       taps with exactly those gaps in seconds: a rhythm
--   move <id> [slow]              play show-off move <id>; slow 2 = half speed
--   replay                        do the last tap/stream/pattern/move again
--   cam <name> | cam x y z lx ly lz [fov]     names: game, back, front, side, left, q, qback, top, wide,
--                                 ground, flight, free, and clip: the playing clip's own camera
--   venue party|overtime          the venue a move is played for: which of a clip's cameras `cam clip`
--                                 uses and which venue its effects are made for; at overtime the clip's
--                                 camera is kept inside the club as if this stage were OVERTIME's
--   meteor old|new | meteor camera on|off     move 6 old (DevFlags.meteorDunkLegacy) or new, and camera-only
--   fx on|off                     the effects around the motion (the motion must stand without them)
--   clips on|off                  moves from their authored clips, or the old procedural way
--   shows on|off                  moves from their choreography (ShowAnim), or the old procedural way
--   premove <id> [taps] [gap]     HUSS that many times and go straight into the move
--   walk <x> <z> [rate] [seconds] walk to that spot, HUSSing on the way if a rate is given
--   label <text...>               caption burned into the corner, for recordings
--   sync on|off                   flash a white square in the top-left corner when an action starts
--   panel on|off                  the button panel
--   music on|off
--   freeze <seconds>|off          hold a playing move at that moment
--   slow <factor>                 the HUSS in slow motion, with the taps spaced out to match
--   stance on|off                 stay in the HUSS stance without tapping
--   pose <0..1> [right|left] [big] | pose off      freeze a HUSS rep part-way through
--   rig                           one-line summary of the performer's rig
--   style <name>                  which HUSS animation set is used (see CharacterFX)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local DevFlags = require(ReplicatedStorage.Shared.DevFlags)
local Net = require(ReplicatedStorage.Shared.Net)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)

local Client = script.Parent.Parent:WaitForChild("Client")
local Audio = require(Client.Audio)
local CharacterFX = require(Client.CharacterFX)
local ClipPlayer = require(Client.ClipPlayer)
local HussAnim = require(Client.HussAnim)
local Moves = require(Client.Moves)
local VFX = require(Client.VFX)

local Lab = {}

local localPlayer = Players.LocalPlayer
local commands = {}

-- ---- cameras --------------------------------------------------------------------------------------
-- The performer stands at the origin facing -Z. Every preset is a fixed camera: eye, target, lens.
-- "game" is where the default follow camera sits while a player HUSSes, which is the view that
-- matters most: the player watches their own back.
-- The close ones fill the picture with a character standing on the mark, for HUSSing; the
-- "stage" ones leave room for a move that travels or jumps.
local CAMERAS = {
	game = { Vector3.new(0, 8.8, 12.2), Vector3.new(0, 3.6, 0), 70 },
	back = { Vector3.new(0, 4.4, 11), Vector3.new(0, 2.7, 0), 40 },
	front = { Vector3.new(0, 3.8, -11), Vector3.new(0, 2.7, 0), 40 },
	side = { Vector3.new(11, 3.8, 0), Vector3.new(0, 2.7, 0), 40 },
	left = { Vector3.new(-11, 3.8, 0), Vector3.new(0, 2.7, 0), 40 },
	q = { Vector3.new(7.2, 4.4, -8.3), Vector3.new(0, 2.7, 0), 40 },
	qback = { Vector3.new(6.4, 5.2, 9), Vector3.new(0, 2.7, 0), 40 },
	top = { Vector3.new(0, 16, 0.01), Vector3.new(0, 0, 0), 40 },
	stage = { Vector3.new(10.5, 5, -12.5), Vector3.new(0, 3.6, 0), 46 },
	stageback = { Vector3.new(0, 6, 17), Vector3.new(0, 3.6, 0), 46 },
	stageside = { Vector3.new(17, 4.6, 0), Vector3.new(0, 3.6, 0), 46 },
	wide = { Vector3.new(20, 7, -24), Vector3.new(0, 7, 0), 50 },
	-- Two fixed cameras for a move that flies (the Meteor Dunk's reference videos): at the stage's
	-- edge, where the body is large, and side-on holding the whole flight, where it is small.
	ground = { Vector3.new(7.4, 3.2, -10.6), Vector3.new(0.6, 3.5, -1.2), 30 },
	flight = { Vector3.new(90, 28, -1.5), Vector3.new(0, 28, -1.5), 40 },
}
local CAMERA_ORDER = { "game", "back", "qback", "side", "q", "front" }
local cameraName = "game"
local cameraLock: CFrame? = nil
local cameraFov = 70

local labVenue = "party" -- lab command: venue

local function setCamera(name: string, eye: Vector3?, target: Vector3?, fov: number?)
	local camera = workspace.CurrentCamera
	if name == "clip" then
		-- The playing clip's own camera (the render step below), held where it was between moves.
		cameraLock = nil
		cameraName = "clip"
		camera.CameraType = Enum.CameraType.Scriptable
		return "camera clip (" .. labVenue .. ")"
	end
	if name == "free" then
		cameraLock = nil
		cameraName = "free"
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
		return "camera free"
	end
	local preset = CAMERAS[name]
	if preset then
		eye, target, fov = preset[1], preset[2], preset[3]
	end
	if not eye or not target then
		return "no such camera: " .. tostring(name)
	end
	cameraName = name
	cameraLock = CFrame.lookAt(eye, target)
	cameraFov = fov or 40
	camera.CameraType = Enum.CameraType.Scriptable
	return "camera " .. name
end

function commands.cam(a, b, c, lx, ly, lz, fov)
	if type(a) == "string" and tonumber(a) == nil then
		return setCamera(a)
	end
	return setCamera("custom", Vector3.new(tonumber(a) or 0, tonumber(b) or 5, tonumber(c) or 15), Vector3.new(tonumber(lx) or 0, tonumber(ly) or 3, tonumber(lz) or 0), tonumber(fov))
end

-- ---- overlay: caption, sync flash, panel --------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "LabGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 50

local flash = Instance.new("Frame")
flash.Name = "Sync"
flash.Size = UDim2.fromOffset(28, 28)
flash.Position = UDim2.fromOffset(0, 0)
flash.BorderSizePixel = 0
flash.BackgroundColor3 = Color3.new(1, 1, 1)
flash.Visible = false
flash.Parent = gui

local caption = Instance.new("TextLabel")
caption.Name = "Caption"
caption.AnchorPoint = Vector2.new(0, 1)
caption.Position = UDim2.new(0, 16, 1, -12)
caption.Size = UDim2.fromOffset(900, 30)
caption.BackgroundTransparency = 1
caption.Font = Enum.Font.GothamBold
caption.TextSize = 22
caption.TextColor3 = Color3.new(1, 1, 1)
caption.TextStrokeTransparency = 0.4
caption.TextXAlignment = Enum.TextXAlignment.Left
caption.Text = ""
caption.Parent = gui

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Position = UDim2.fromOffset(12, 60)
panel.Size = UDim2.fromOffset(190, 10)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
panel.BackgroundTransparency = 0.15
panel.BorderSizePixel = 0
panel.Parent = gui
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 4)
layout.Parent = panel
local padding = Instance.new("UIPadding")
padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
padding.Parent = panel

local syncEnabled = false
local function syncFlash()
	if not syncEnabled then
		return
	end
	flash.Visible = true
	task.delay(0.1, function()
		flash.Visible = false
	end)
end

local function button(text: string, action: () -> ())
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 26)
	b.BackgroundColor3 = Color3.fromRGB(52, 56, 70)
	b.BorderSizePixel = 0
	b.Font = Enum.Font.GothamMedium
	b.TextSize = 14
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Text = text
	b.Parent = panel
	b.Activated:Connect(action)
	return b
end

function commands.label(...)
	caption.Text = table.concat({ ... }, " ")
	return "label: " .. caption.Text
end

function commands.sync(mode)
	syncEnabled = mode == "on" or mode == true
	return "sync flash " .. (syncEnabled and "on" or "off")
end

function commands.panel(mode)
	panel.Visible = not (mode == "off" or mode == false)
	return "panel " .. (panel.Visible and "on" or "off")
end

function commands.music(mode)
	local group = SoundService:FindFirstChild("Music")
	if group then
		group.Volume = (mode == "on" or mode == true) and 1 or 0
	end
	return "music " .. tostring(mode)
end

-- ---- HUSS taps ---------------------------------------------------------------------------------------
-- The same rhythm rule as HussController (every third tap of a streak is the big one), without the
-- energy, the rate limit or the server.
local slow = 1 -- lab command: slow <factor>
local streak, lastTap = 0, 0
local lastAction: (() -> ())? = nil

function Lab.tap()
	local clock = os.clock()
	if clock - lastTap > Config.STREAK_TIMEOUT * slow then
		streak = 0
	end
	lastTap = clock
	streak += 1
	local triple = streak % Config.TRIPLE_EVERY == 0
	local beat = (streak - 1) % Config.TRIPLE_EVERY + 1
	CharacterFX.huss(localPlayer, triple)
	Audio.play(triple and "hussBig" or "huss", { pitch = 0.92 + beat * 0.06 + math.random() * 0.04 })
end

local function tapsWithGaps(gaps: { number })
	syncFlash()
	Lab.tap()
	for _, gap in gaps do
		task.wait(gap * slow)
		Lab.tap()
	end
end

-- slow <factor>: the HUSS in slow motion (2 = half speed). Taps keep their rhythm: they are spaced
-- out by the same factor, so a slowed take is the real motion with more frames to look at.
function commands.slow(factor)
	slow = math.clamp(tonumber(factor) or 1, 1, 20)
	HussAnim.timeScale = 1 / slow
	CharacterFX.holdStance = slow > 1 -- slowed taps are far apart: do not stand up between them
	return string.format("slow motion x%g", slow)
end

function commands.tap(count, interval)
	count = math.floor(tonumber(count) or 1)
	if count < 1 then
		return "no taps"
	end
	interval = tonumber(interval) or 0.3
	lastAction = function()
		tapsWithGaps(table.create(count - 1, interval))
	end
	task.spawn(lastAction)
	return string.format("%d tap(s), %.2fs apart", count, interval)
end

function commands.stream(rate, seconds)
	rate = math.clamp(tonumber(rate) or 4, 0.5, 20)
	seconds = tonumber(seconds) or 3
	local count = math.max(1, math.floor(rate * seconds))
	lastAction = function()
		tapsWithGaps(table.create(count - 1, 1 / rate))
	end
	task.spawn(lastAction)
	return string.format("%d taps at %.1f per second", count, rate)
end

function commands.pattern(...)
	local gaps = {}
	for _, value in { ... } do
		table.insert(gaps, tonumber(value) or 0.3)
	end
	lastAction = function()
		tapsWithGaps(gaps)
	end
	task.spawn(lastAction)
	return string.format("%d taps in a pattern", #gaps + 1)
end

-- ---- show-off moves -----------------------------------------------------------------------------------
local function rootPart(): BasePart?
	local character = localPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function playMove(moveId: number, slow: number?)
	local root = rootPart()
	if not root then
		return "no character"
	end
	moveId = math.clamp(math.floor(moveId), 1, #Config.Moves)
	local move = Config.Moves[moveId]
	local now = workspace:GetServerTimeNow()
	local duration = move.duration * (slow or 1)
	-- The performer faces -Z, wherever they are standing.
	local origin = CFrame.lookAt(root.Position, root.Position + Vector3.new(0, 0, -1))
	local humanoid = localPlayer.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		root.CFrame = CFrame.new(root.Position) * origin.Rotation
	end
	syncFlash()
	CharacterFX.playMove(localPlayer, {
		uid = -1,
		name = localPlayer.DisplayName,
		venue = labVenue,
		move = moveId,
		ball = 1,
		t0 = now,
		duration = duration,
		origin = root.Position,
		inspired = 0,
		npcUntil = now + duration,
		full = true,
		town = false,
		chain = 0,
		payout = 0,
	}, origin)
	return "playing " .. move.name
end

function commands.move(moveId, slow)
	local id, factor = tonumber(moveId) or 1, tonumber(slow)
	lastAction = function()
		playMove(id, factor)
	end
	return playMove(id, factor)
end

-- premove <id> [taps] [interval]: HUSS that many times, then go straight into the move, the way a
-- player does. An odd number of taps leaves the ball in the left hand, so the move plays mirrored.
function commands.premove(moveId, taps, interval)
	local id = tonumber(moveId) or 1
	local count = math.max(1, math.floor(tonumber(taps) or 3))
	local gap = tonumber(interval) or 0.3
	lastAction = function()
		tapsWithGaps(table.create(count - 1, gap))
		task.wait(gap * 1.1)
		playMove(id)
	end
	task.spawn(lastAction)
	return string.format("%d taps, then move %d", count, id)
end

-- walk <x> <z> [rate] [seconds]: walk to that spot on the floor (the mark is 0 0), HUSSing on the
-- way if a rate is given.
function commands.walk(x, z, rate, seconds)
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = rootPart()
	if not humanoid or not root then
		return "no character"
	end
	local target = Vector3.new(tonumber(x) or 0, root.Position.Y, tonumber(z) or 0)
	local perSecond = tonumber(rate)
	lastAction = function()
		syncFlash()
		task.spawn(function()
			local deadline = os.clock() + 8
			while os.clock() < deadline do
				humanoid:MoveTo(target)
				if ((root.Position - target) * Vector3.new(1, 0, 1)).Magnitude < 1 then
					break
				end
				task.wait(0.15)
			end
		end)
		if perSecond then
			local count = math.max(1, math.floor(perSecond * (tonumber(seconds) or 2)))
			Lab.tap()
			for _ = 2, count do
				task.wait(1 / perSecond)
				Lab.tap()
			end
		end
	end
	task.spawn(lastAction)
	return "walking"
end

function commands.replay()
	if not lastAction then
		return "nothing to replay"
	end
	task.spawn(lastAction)
	return "replaying"
end

-- ---- switches -----------------------------------------------------------------------------------------
function commands.fx(mode)
	VFX.quiet = mode == "off" or mode == false
	return "effects " .. (VFX.quiet and "off" or "on")
end

function commands.clips(mode)
	if mode ~= nil then
		Moves.useClips = not (mode == "off" or mode == false)
	end
	return "clips " .. (Moves.useClips and "on" or "off")
end

function commands.shows(mode)
	if mode ~= nil then
		Moves.useShows = not (mode == "off" or mode == false)
	end
	return "shows " .. (Moves.useShows and "on" or "off")
end

function commands.venue(name)
	if name ~= nil then
		if not WorldSpec.Venues[name] then
			return "no such venue: " .. tostring(name)
		end
		labVenue = name
	end
	return "venue " .. labVenue
end

function commands.meteor(a, b)
	if a == "camera" then
		DevFlags.meteorCameraOnly = b == "on" or b == true
	elseif a ~= nil then
		DevFlags.meteorDunkLegacy = a == "old" or a == "legacy"
	end
	return string.format("meteor dunk: %s | camera only %s | move 6 plays %s", DevFlags.meteorDunkLegacy and "OLD (rollback on)" or "new",
		DevFlags.meteorCameraOnly and "on" or "off", Moves.clipOf(6) and "the clip" or "the original")
end

function commands.freeze(seconds)
	CharacterFX.freezeTime = tonumber(seconds)
	return CharacterFX.freezeTime and string.format("frozen at %.3fs", CharacterFX.freezeTime) or "running"
end

function commands.rig()
	return CharacterFX.describe(localPlayer)
end

function commands.style(name)
	if name ~= nil and CharacterFX.setHussStyle then
		return CharacterFX.setHussStyle(tostring(name))
	end
	return "huss style: " .. tostring(CharacterFX.hussStyle or "classic")
end

-- stance on|off: stay in the HUSS stance without tapping, to look at it.
function commands.stance(mode)
	CharacterFX.holdStance = mode == "on" or mode == true
	return "stance held: " .. tostring(CharacterFX.holdStance)
end

-- pose <0..1> [right|left] [big] | pose off: freeze a rep at that point of its length (0 = the tap,
-- see HussStyle for where the floor and the catch fall), starting from that hand.
function commands.pose(u, side, big)
	if u == "off" or u == nil then
		HussAnim.scrub = nil
		return "pose: running"
	end
	CharacterFX.holdStance = true
	HussAnim.scrub = { u = math.clamp(tonumber(u) or 0, 0, 0.999), from = side == "left" and -1 or 1, big = big == "big" or big == true }
	return string.format("pose: frozen at %.2f from the %s hand%s", HussAnim.scrub.u, side == "left" and "left" or "right", HussAnim.scrub.big and " (big)" or "")
end

function commands.where()
	local root = rootPart()
	return root and string.format("%.1f, %.1f, %.1f | camera %s", root.Position.X, root.Position.Y, root.Position.Z, cameraName) or "no character"
end

-- Stand the performer back on the mark, facing -Z.
function commands.home()
	local root = rootPart()
	if root then
		root.CFrame = CFrame.new(0, root.Position.Y, 0)
	end
	-- Every take starts the same way round: ball in the right hand.
	local rig = CharacterFX.getRig(localPlayer)
	if rig and rig.hussAnim and not rig.move then
		rig.hussAnim.side = 1
		rig.hussAnim.rep = nil
	end
	return "home"
end

-- ---- the clip's own camera ---------------------------------------------------------------------------
-- The lab's stage is in no venue. The clip's camera is limited as the venue would limit it if this
-- stage were that venue's (WorldSpec.clampCamera inside OVERTIME; every limit of limitClipCamera for
-- a clip made per venue), through the real stage's frame, so a camera they move, and its re-aim,
-- can be seen here.
local function clampAsVenue(stage: CFrame, point: Vector3, perVenue: boolean): Vector3
	local venue = WorldSpec.Venues[labVenue]
	if not venue then
		return point
	end
	local floor = venue.floorCenter
	local real = CFrame.lookAt(venue.stage, Vector3.new(floor.X, venue.stage.Y, floor.Z))
	local there = real:PointToWorldSpace(stage:PointToObjectSpace(point))
	local clamped = perVenue and WorldSpec.limitClipCamera(labVenue, there, venue.stage.Y) or WorldSpec.clampCamera(labVenue, there)
	return stage:PointToWorldSpace(real:PointToObjectSpace(clamped))
end

-- As ShowOffController plays a clip's camera, for the performer's move that is playing.
local function clipCamera()
	local rig = CharacterFX.getRig(localPlayer)
	local move = rig and rig.move
	local clip = move and move.clip
	if not clip or not clip.camera then
		return
	end
	local u = math.clamp((workspace:GetServerTimeNow() - move.t0) / move.duration, 0, 1)
	if CharacterFX.freezeTime then
		u = math.clamp(CharacterFX.freezeTime / Config.Moves[move.id].duration, 0, 0.9999)
	end
	local stage = CFrame.new(move.ctx.ground) * move.ctx.origin.Rotation
	local reach = rig.humanoid.HipHeight / clip.hipHeight
	local i0, i1, a = clip:at(u * clip.duration)
	if clip.venueCameras and move.i0 then
		i0, i1, a = move.i0, move.i1, move.a -- the instant the body is showing (as ShowOffController)
	end
	local position, rotation, fov, aim = clip:cameraAt(i0, i1, a, labVenue)
	local down = Vector3.new(0, clip:drop(i0, i1, a, reach), 0)
	local wanted = stage:PointToWorldSpace(position * reach) - down
	local world = clampAsVenue(stage, wanted, clip.venueCameras == true)
	workspace.CurrentCamera.CFrame, VFX.baseFov = ClipPlayer.aimed(wanted, world, stage.Rotation * rotation, aim and stage:PointToWorldSpace(aim * reach) - down, fov)
end

-- ---- start --------------------------------------------------------------------------------------------
function Lab.run(command: string, ...)
	local handler = commands[command]
	if not handler then
		return false, "unknown lab command: " .. tostring(command)
	end
	local ok, result = pcall(handler, ...)
	return ok, ok and (result == nil and "ok" or result) or tostring(result)
end

function Lab.init()
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	-- In the game ShowOffController gives a bounce its sound. It is not loaded here.
	CharacterFX.bounced:Connect(function(_, position: Vector3, big: boolean?)
		Audio.play("bounce", { volume = big and 1.2 or 0.9, pitch = (big and 0.82 or 0.95) + math.random() * 0.12 })
		if big then
			VFX.ring(position - Vector3.new(0, 0.5, 0), Color3.fromRGB(255, 255, 255), 1.5, 12, 0.35)
		end
	end)
	commands.music("off")
	setCamera("game")

	button("HUSS  (F)", Lab.tap)
	button("HUSS x3", function()
		commands.tap(3, 0.32)
	end)
	button("HUSS stream 2/s", function()
		commands.stream(2, 4)
	end)
	button("HUSS stream 5/s", function()
		commands.stream(5, 3)
	end)
	button("HUSS stream 10/s", function()
		commands.stream(10, 3)
	end)
	for id, move in Config.Moves do
		button(string.format("%d  %s", id, move.name), function()
			commands.move(id)
		end)
	end
	button("Replay  (R)", commands.replay)
	local cameraButton
	cameraButton = button("Camera: game  (C)", function()
		local index = (table.find(CAMERA_ORDER, cameraName) or 0) % #CAMERA_ORDER + 1
		setCamera(CAMERA_ORDER[index])
		cameraButton.Text = "Camera: " .. cameraName .. "  (C)"
	end)
	local fxButton
	fxButton = button("Effects: on  (X)", function()
		commands.fx(VFX.quiet and "on" or "off")
		fxButton.Text = "Effects: " .. (VFX.quiet and "off" or "on") .. "  (X)"
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local key = input.KeyCode
		if key == Enum.KeyCode.F or input.UserInputType == Enum.UserInputType.MouseButton1 then
			Lab.tap()
		elseif key == Enum.KeyCode.R then
			commands.replay()
		elseif key == Enum.KeyCode.C then
			local index = (table.find(CAMERA_ORDER, cameraName) or 0) % #CAMERA_ORDER + 1
			setCamera(CAMERA_ORDER[index])
			cameraButton.Text = "Camera: " .. cameraName .. "  (C)"
		elseif key == Enum.KeyCode.X then
			commands.fx(VFX.quiet and "on" or "off")
			fxButton.Text = "Effects: " .. (VFX.quiet and "off" or "on") .. "  (X)"
		elseif key == Enum.KeyCode.H then
			panel.Visible = not panel.Visible
		elseif key == Enum.KeyCode.F8 then
			print("[Lab] " .. commands.meteor(DevFlags.meteorDunkLegacy and "new" or "old"))
		else
			local digit = key.Value - Enum.KeyCode.One.Value + 1
			if digit >= 1 and digit <= #Config.Moves then
				commands.move(digit)
			end
		end
	end)

	RunService:BindToRenderStep("LabCamera", Enum.RenderPriority.Camera.Value + 3, function()
		if cameraLock then
			local camera = workspace.CurrentCamera
			camera.CFrame = cameraLock
			VFX.baseFov = cameraFov
		elseif cameraName == "clip" then
			clipCamera()
		end
	end)

	-- Data modules reloaded from disk by the lab's server (server command: reload).
	local dataEvent = ReplicatedStorage:WaitForChild("LabData", 5)
	if dataEvent then
		dataEvent.OnClientEvent:Connect(function(name: string, data)
			if name == "huss" then
				table.clear(HussAnim.style)
				for key, value in data do
					HussAnim.style[key] = value
				end
			elseif string.sub(name, 1, 4) == "show" then
				Moves.setShow(tonumber(string.sub(name, 5)) or 1, data)
			end
		end)
	end

	local devEvent = Net.devEvent()
	if devEvent then
		devEvent.OnClientEvent:Connect(function(id, command, args)
			local ok, result = Lab.run(command, table.unpack(args or {}))
			devEvent:FireServer("__result", id, ok, result)
		end)
	end
end

return Lab
