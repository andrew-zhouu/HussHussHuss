-- SHOW OFF on the client: sends the request, and when anyone shows off plays the move, the crowd
-- wave, the party reaction and (for the performer) the cinematic camera and the payout card.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Audio = require(script.Parent.Audio)
local CharacterFX = require(script.Parent.CharacterFX)
local Crowd = require(script.Parent.Crowd)
local HussController = require(script.Parent.HussController)
local Moves = require(script.Parent.Moves)
local State = require(script.Parent.State)
local VFX = require(script.Parent.VFX)
local WorldFX = require(script.Parent.WorldFX)
local Hud = require(script.Parent.UI.Hud)
local Results = require(script.Parent.UI.Results)

local ShowOffController = {}

ShowOffController.busy = false
ShowOffController.finished = Signal.new() -- (result) after the local player's cinematic ends

local localPlayer = Players.LocalPlayer
local requestEvent = Net.event("ShowOffRequest")
local cheerEvent = Net.event("Cheer")
local lastRequest = 0

local function serverNow()
	return workspace:GetServerTimeNow()
end

local function lerp(a, b, t)
	return a + (b - a) * t
end

function ShowOffController.request()
	if ShowOffController.busy or not State.ready then
		return
	end
	local derived = State.derived()
	if not Hud.inShowZone then
		Hud.toast("Step onto the SHOW OFF stage at the party first!", "warn")
		return
	end
	if State.get("energy") < derived.capacity * Config.SHOWOFF_MIN_FRACTION then
		Hud.toast(string.format("You need at least %d%% HUSS Energy. Go HUSS on the court!", math.floor(Config.SHOWOFF_MIN_FRACTION * 100)), "warn")
		return
	end
	local clock = os.clock()
	if clock - lastRequest < 0.6 then
		return
	end
	lastRequest = clock
	requestEvent:FireServer()
end

-- Camera path for the performer, in the performer's local space (they face -Z, the crowd).
local function cameraFor(u: number, origin: CFrame, torso: Vector3, moveId: number, scale: number)
	local function L(x, y, z)
		return origin:PointToWorldSpace(Vector3.new(x * scale, y * scale, z * scale))
	end
	if u < 0.44 then
		-- Front three-quarter, low: the move, with the dark street and court behind.
		local k = Moves.smooth(0, 1, u / 0.44)
		return L(lerp(7.5, -6.5, k), lerp(-0.6, 1.2, k), -12.5), torso, 58
	elseif u < 0.8 then
		-- Behind and above: the shockwave rolling through the crowd.
		local k = (u - 0.44) / 0.36
		local height = Moves.heightAt(moveId, u, scale)
		return L(4.5 - k * 2, 8.5 + k * 3 + math.min(height, 14) * 0.35, 17 + k * 5), L(0, 0.5 + math.min(height, 20) * 0.4, -24), 72
	end
	-- Over the shoulder: you, HUSSing, and everyone HUSSing back.
	local k = (u - 0.8) / 0.2
	return L(7.5 - k * 2.5, 2.2 + k * 0.8, 8 + k * 1.5), L(-1.5, 1.4, -8), 60
end

local function runCinematic(info, origin: CFrame, result)
	local camera = workspace.CurrentCamera
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rig = CharacterFX.getRig(localPlayer)
	if not camera or not humanoid then
		return
	end
	ShowOffController.busy = true
	HussController.enabled = false
	WorldFX.setStageActive(false)
	local move = Config.Moves[info.move]
	Hud.setCinematic(true, string.upper(move.name) .. "!")
	humanoid.AutoRotate = false
	local scale = rig and rig.scale or 1
	camera.CameraType = Enum.CameraType.Scriptable

	RunService:BindToRenderStep("HussCinematic", Enum.RenderPriority.Camera.Value + 1, function()
		local u = math.clamp((serverNow() - info.t0) / info.duration, 0, 1)
		local torsoPart = character:FindFirstChild("UpperTorso")
		local torso = torsoPart and torsoPart.Position or origin.Position
		local position, lookAt, fov = cameraFor(u, origin, torso, info.move, scale)
		camera.CFrame = CFrame.lookAt(position, lookAt)
		VFX.baseFov = fov
	end)

	local function restore()
		RunService:UnbindFromRenderStep("HussCinematic")
		VFX.baseFov = 70
		camera.CameraType = Enum.CameraType.Custom
		local currentCharacter = localPlayer.Character
		local currentHumanoid = currentCharacter and currentCharacter:FindFirstChildOfClass("Humanoid")
		if currentHumanoid then
			currentHumanoid.AutoRotate = true
			camera.CameraSubject = currentHumanoid
		end
		ShowOffController.busy = false
		HussController.enabled = true
		Hud.setCinematic(false)
	end

	task.delay(math.max(0.1, info.t0 + info.duration - serverNow()), function()
		restore()
		if result then
			Results.show(result, info)
		end
		ShowOffController.finished:Fire(result)
	end)
end

local function onShowOff(info, result)
	local performer = Players:GetPlayerByUserId(info.uid)
	local isLocal = performer == localPlayer
	local character = performer and performer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local position = root and root.Position or info.origin
	local origin = CharacterFX.showOrigin(position)

	if isLocal and root then
		-- Face the crowd. (The owner sets this; it replicates to everyone.)
		root.CFrame = origin
		root.AssemblyLinearVelocity = Vector3.zero
		runCinematic(info, origin, result)
	end
	if performer then
		CharacterFX.playMove(performer, info, origin)
	end

	-- The crowd wave, and the performer's "INSPIRED n / 42" counter riding it.
	local schedule = Crowd.onShowOff(info)
	local total = Crowd.count()
	if isLocal and #schedule > 0 then
		task.spawn(function()
			local count = 0
			for _, entry in schedule do
				local wait = entry.time - serverNow()
				if wait > 0 then
					task.wait(wait)
				end
				count += 1
				if not ShowOffController.busy then
					break
				end
				Hud.setInspireCounter(count, total)
				Audio.play("ding", { pitch = 0.8 + math.min(count, 40) * 0.03, volume = 0.8 })
			end
		end)
	end

	local myRoot = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
	local distance = myRoot and (myRoot.Position - info.origin).Magnitude or 999
	local loudness = isLocal and 1 or math.clamp(1 - distance / 220, 0, 1)

	if isLocal then
		Audio.play("whistle")
		Audio.play("rise", { pitch = 3 / math.max(info.duration * Moves.IMPACT, 1) })
	end
	local impactDelay = info.t0 + info.duration * Moves.IMPACT - serverNow()
	task.delay(math.max(0, impactDelay), function()
		local strength = info.inspired / math.max(1, total)
		WorldFX.burst(0.3 + strength * 0.7)
		if loudness > 0.05 then
			Audio.play(info.move >= 4 and "impact" or "punch", { volume = loudness, pitch = info.move >= 4 and 1 or 0.85 })
			if info.move >= 6 then
				Audio.play("boom", { volume = loudness })
			end
			if info.inspired > 0 then
				-- Record scratch: the party stops dead for a beat and everyone stares.
				Audio.play("scratch", { volume = loudness })
				Audio.play("gasp", { volume = loudness * math.clamp(0.45 + strength, 0, 1) })
				Audio.duckParty(1.0 + strength * 0.6)
			end
		end
	end)
	task.delay(math.max(0, info.t0 + info.duration * 0.86 - serverNow()), function()
		if loudness > 0.05 and info.inspired >= 3 then
			local strength = info.inspired / math.max(1, total)
			Audio.play(strength > 0.45 and "roar" or "cheer", { volume = loudness * math.clamp(0.4 + strength, 0, 1) })
		end
	end)

	-- Spectators nearby can hype the performer up.
	if not isLocal and distance <= Config.CHEER_RANGE then
		Hud.onCheerPressed = function()
			cheerEvent:FireServer()
		end
		Hud.showCheer(info.duration * 0.85)
		Hud.toast(string.format("%s is showing off! Hype them up for bonus energy.", info.name), "good")
	end
end

-- Studio test hook: run the client side of a show-off without the server.
ShowOffController.simulate = onShowOff

function ShowOffController.init()
	Hud.onShowOffPressed = ShowOffController.request
	Net.event("ShowOff").OnClientEvent:Connect(onShowOff)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonY then
			if Hud.inShowZone then
				ShowOffController.request()
			end
		end
	end)

	-- Finisher sounds and the stage glow.
	CharacterFX.hussBeat:Connect(function(player, big, isFinisher)
		if isFinisher and (player == localPlayer or ShowOffController.busy) then
			Audio.play(big and "hussBig" or "huss", { pitch = big and 0.85 or 1, volume = 1.3 })
		end
	end)
	-- Triple HUSS: the third bounce cracks the air a little.
	local lastTripleClock = 0
	HussController.tapped:Connect(function(_, triple)
		if triple then
			lastTripleClock = os.clock()
		end
	end)
	CharacterFX.bounced:Connect(function(player, position)
		if player == localPlayer and os.clock() - lastTripleClock < 0.4 then
			VFX.ring(position - Vector3.new(0, 0.5, 0), Moves.color(1), 1.5, 11 + (State.get("focus") or 0) * 7, 0.4)
		end
	end)
	-- Ball bounces: your own always, other players' when they are close.
	CharacterFX.bounced:Connect(function(player, position)
		local camera = workspace.CurrentCamera
		local distance = camera and (camera.CFrame.Position - position).Magnitude or 0
		local volume = player == localPlayer and 1 or math.clamp(1 - distance / 70, 0, 1) * 0.7
		if volume > 0.05 then
			Audio.play("bounce", { volume = volume, pitch = 0.92 + math.random() * 0.16 })
		end
	end)
	RunService.Heartbeat:Connect(function()
		local derived = State.derived()
		if derived and not ShowOffController.busy then
			WorldFX.setStageActive(State.get("energy") >= derived.capacity * Config.SHOWOFF_MIN_FRACTION)
		end
	end)
end

return ShowOffController
