-- SHOW OFF on the client: sends the request, and when anyone shows off at any venue plays the
-- move, the crowd wave, the venue's reaction and (for the performer) the cinematic camera and the
-- payout card. Spectators get the hype button and see what the performer earned.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Venues = require(ReplicatedStorage.Shared.Venues)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local Audio = require(script.Parent.Audio)
local CharacterFX = require(script.Parent.CharacterFX)
local ClipPlayer = require(script.Parent.ClipPlayer)
local Crowd = require(script.Parent.Crowd)
local HussController = require(script.Parent.HussController)
local MeteorFX = require(script.Parent.MeteorFX)
local Moves = require(script.Parent.Moves)
local State = require(script.Parent.State)
local VenueScene = require(script.Parent.VenueScene)
local VFX = require(script.Parent.VFX)
local WorldFX = require(script.Parent.WorldFX)
local Hud = require(script.Parent.UI.Hud)
local Results = require(script.Parent.UI.Results)

local ShowOffController = {}

ShowOffController.busy = false
ShowOffController.finished = Signal.new() -- (result) after the local player's cinematic ends
-- (show) as anyone's show-off starts playing here. show: info (the server's payload), venue,
-- isLocal, schedule (when each converted guest reacts, Crowd.onShowOff), total (the crowd's size),
-- impactAt (server time of the move's big moment), loudness (0..1 for this listener). ShowFeel
-- gives it its sound.
ShowOffController.started = Signal.new()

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

-- After a clip ends, its camera glides back to where the player's camera was, so getting control
-- back is not a cut. The move itself keeps the screen until its last frame.
local HANDBACK_SECONDS = 0.38

-- What the crowd should do about this show-off: the move's own script, with its shockwave placed
-- in the world and a way to find the performer so heads can follow them.
local function crowdScript(info, origin: CFrame, performer: Player?)
	local script = Moves.crowdScript(info.move)
	local rig = performer and CharacterFX.getRig(performer)
	local clip = Moves.clipOf(info.move)
	if script.wave then
		local reach = rig and clip and rig.humanoid.HipHeight / clip.hipHeight or 1
		script.wave = {
			origin = origin:PointToWorldSpace(Vector3.new(script.wave.right * reach, 0, script.wave.back * reach)),
			speed = script.wave.speed,
		}
	end
	script.focus = function(): Vector3?
		local character = performer and performer.Character
		local chest = character and character:FindFirstChild("UpperTorso")
		return chest and chest.Position or nil
	end
	return script
end
ShowOffController.crowdScript = crowdScript

function ShowOffController.request()
	if ShowOffController.busy or not State.ready then
		return
	end
	local derived = State.derived()
	local venue = Hud.venue
	if not venue then
		-- The HUD has already asked VenueUI to guide the player there (Hud.onGuideToStage).
		Hud.toast("Follow the marker to a SHOW OFF stage!", "warn")
		return
	end
	if not Venues.unlocked(venue, State.data) then
		Hud.lockedNudge(venue)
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
-- frontUntil: for a move performed from choreography (ShowAnim), how long the front view holds,
-- 0..1. The whole of the move is seen from the front, in one slow drift and no cuts, and the camera
-- only goes round to the crowd for the HUSSes at the end.
local function cameraFor(u: number, origin: CFrame, torso: Vector3, moveId: number, scale: number, venueId: string, frontUntil: number?)
	local function L(x, y, z)
		-- Indoors the camera has to stay inside the room.
		return WorldSpec.clampCamera(venueId, origin:PointToWorldSpace(Vector3.new(x * scale, y * scale, z * scale)))
	end
	local first = frontUntil or 0.44
	local second = frontUntil and (first + (1 - first) * 0.55) or 0.8
	if u < first then
		-- Front three-quarter, low: the move, with the dark street and court behind.
		local k = Moves.smooth(0, 1, u / first)
		if frontUntil then
			return L(lerp(4.5, -4.5, k), lerp(0.2, 1.0, k), -13.5), torso, 54
		end
		return L(lerp(7.5, -6.5, k), lerp(-0.6, 1.2, k), -12.5), torso, 58
	elseif u < second then
		-- Behind and above: the shockwave rolling through the crowd.
		local k = (u - first) / (second - first)
		local height = Moves.heightAt(moveId, u, scale)
		-- (It looks at the near crowd, 12 in front of him: with the camera kept on the stage's
		-- side of the party's gate, an aim further out dropped him, or the ball, below the picture
		-- for big avatars; review/showoff-advanced/stopgap/sweep_aim.txt.)
		return L(4.5 - k * 2, 8.5 + k * 3 + math.min(height, 14) * 0.35, 17 + k * 5), L(0, 0.5 + math.min(height, 20) * 0.4, -12), 72
	end
	-- Over the shoulder: you, HUSSing, and everyone HUSSing back.
	local k = (u - second) / (1 - second)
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
	local venueId = info.venue or "party"
	WorldFX.setStage(venueId, false, false)
	local move = Config.Moves[info.move]
	Hud.setCinematic(true, string.upper(move.name) .. "!")
	humanoid.AutoRotate = false
	local scale = rig and rig.scale or 1
	-- A move made in Blender brings its own camera: shots, cuts and lens, in the move's own space
	-- (X = the performer's right, Y = up from the floor, Z = behind them).
	local clip = Moves.clipOf(info.move)
	local show = Moves.showOf(info.move)
	local frontUntil = show and (show.handover / show.length) or nil
	local shots = clip and clip.camera and rig and clip or nil
	local reach = shots and rig.humanoid.HipHeight / clip.hipHeight or 1
	local floorY = rig and (rig.root.Position.Y - rig.humanoid.HipHeight - rig.root.Size.Y / 2) or origin.Position.Y
	local stage = CFrame.new(origin.Position.X, floorY, origin.Position.Z) * origin.Rotation
	local home = camera.CFrame -- where the player's own camera was: the last frames ease back to it
	local homeFov = camera.FieldOfView
	camera.CameraType = Enum.CameraType.Scriptable
	Crowd.clearCamera = true -- nobody stands in front of the lens

	RunService:BindToRenderStep("HussCinematic", Enum.RenderPriority.Camera.Value + 1, function()
		local u = math.clamp((serverNow() - info.t0) / info.duration, 0, 1)
		if CharacterFX.freezeTime then
			u = math.clamp(CharacterFX.freezeTime / move.duration, 0, 0.9999)
		end
		if shots then
			-- This venue's track where the clip has one per venue, held to every limit of the venue
			-- when it was made per venue (WorldSpec.limitClipCamera), and lowered with a clip that
			-- keeps its altitude (ClipPlayer:drop). A lens the venue moved looks at the clip's aim
			-- point and closes to keep his size (ClipPlayer.aimed); otherwise exactly as exported.
			local i0, i1, a = clip:at(u * clip.duration)
			if clip.venueCameras then
				-- The instant the body is showing (CharacterFX poses it once a frame, before the
				-- simulation, so a fresh time here would put the lens a frame ahead of him): camera,
				-- aim and drop from that same instant.
				local shown = rig.move
				if shown and shown.clip == clip and shown.i0 then
					i0, i1, a = shown.i0, shown.i1, shown.a
				end
			end
			local position, rotation, fov, aim = clip:cameraAt(i0, i1, a, venueId)
			local down = Vector3.new(0, clip:drop(i0, i1, a, reach), 0)
			local wanted = stage:PointToWorldSpace(position * reach) - down
			local world = clip.venueCameras and WorldSpec.limitClipCamera(venueId, wanted, floorY) or WorldSpec.clampCamera(venueId, wanted)
			camera.CFrame, VFX.baseFov = ClipPlayer.aimed(wanted, world, stage.Rotation * rotation, aim and stage:PointToWorldSpace(aim * reach) - down, fov)
			return
		end
		local torsoPart = character:FindFirstChild("UpperTorso")
		local torso = torsoPart and torsoPart.Position or origin.Position
		local position, lookAt, fov = cameraFor(u, origin, torso, info.move, scale, venueId, frontUntil)
		camera.CFrame = CFrame.lookAt(position, lookAt)
		VFX.baseFov = fov
	end)

	local function releaseCamera()
		pcall(function()
			RunService:UnbindFromRenderStep("HussCinematic")
		end)
		VFX.baseFov = 70
		camera.CameraType = Enum.CameraType.Custom
		local currentCharacter = localPlayer.Character
		local currentHumanoid = currentCharacter and currentCharacter:FindFirstChildOfClass("Humanoid")
		if currentHumanoid then
			camera.CameraSubject = currentHumanoid
		end
		Crowd.clearCamera = false
	end

	local function restore()
		-- Control comes back the moment the move ends...
		local currentCharacter = localPlayer.Character
		local currentHumanoid = currentCharacter and currentCharacter:FindFirstChildOfClass("Humanoid")
		if currentHumanoid then
			currentHumanoid.AutoRotate = true
		end
		ShowOffController.busy = false
		HussController.enabled = true
		Hud.setCinematic(false)
		VFX.grade(0, 0, 0, 0.4) -- a move may have graded the picture; it never outlives the move
		if not shots then
			releaseCamera()
			return
		end
		-- ...and a clip's camera, which held the last pose to the end, glides home just after.
		local from, fromFov, started = camera.CFrame, VFX.baseFov, os.clock()
		local rootAtStart = rig.root.Position
		RunService:UnbindFromRenderStep("HussCinematic")
		RunService:BindToRenderStep("HussCinematicHome", Enum.RenderPriority.Camera.Value + 1, function()
			local k = (os.clock() - started) / HANDBACK_SECONDS
			if ShowOffController.busy then
				-- Another show-off has started: its cinematic owns the camera now.
				RunService:UnbindFromRenderStep("HussCinematicHome")
				return
			end
			if k >= 1 or rig.root.Parent == nil then
				RunService:UnbindFromRenderStep("HussCinematicHome")
				releaseCamera()
				return
			end
			local eased = Moves.smooth(0, 1, k)
			-- The player may already be walking: keep the destination with them.
			camera.CFrame = from:Lerp(home + (rig.root.Position - rootAtStart), eased)
			VFX.baseFov = fromFov + (homeFov - fromFov) * eased
		end)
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
	local venue = Venues.get(info.venue) or Venues.list[1]
	info.venue = venue.id
	local performer = Players:GetPlayerByUserId(info.uid)
	local isLocal = performer == localPlayer
	local character = performer and performer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local position = root and root.Position or info.origin
	local origin = CharacterFX.showOrigin(position, venue)

	if isLocal and root then
		-- Face the crowd. (The owner sets this; it replicates to everyone.)
		root.CFrame = origin
		root.AssemblyLinearVelocity = Vector3.zero
		if result then
			-- The server has just paid; the counter shows it when the payout lands (Results).
			Hud.holdPower()
		end
		runCinematic(info, origin, result)
	end
	if performer then
		CharacterFX.playMove(performer, info, origin)
	end
	VenueScene.showPerformer(venue, info)

	-- The crowd wave, and the performer's "INSPIRED n / 54" counter riding it.
	local impactAt = Moves.impactAt(info.move) -- when the move's big moment lands, 0..1
	local schedule = Crowd.onShowOff(info, crowdScript(info, origin, performer))
	local total = Crowd.count(venue.id)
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
				if Audio.classic then -- (ShowFeel: a run of rising ticks instead of one ding each)
					Audio.play("ding", { pitch = 0.8 + math.min(count, 40) * 0.03, volume = 0.8 })
				end
			end
		end)
	end

	local myRoot = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
	local distance = myRoot and (myRoot.Position - info.origin).Magnitude or 999
	local loudness = isLocal and 1 or math.clamp(1 - distance / 220, 0, 1)
	ShowOffController.started:Fire({
		info = info,
		venue = venue,
		isLocal = isLocal,
		schedule = schedule,
		total = total,
		impactAt = info.t0 + info.duration * impactAt,
		loudness = loudness,
	})

	if isLocal then
		Audio.play("whistle")
		Audio.play("rise", { pitch = 3 / math.max(info.duration * impactAt, 1) })
	end
	local impactDelay = info.t0 + info.duration * impactAt - serverNow()
	task.delay(math.max(0, impactDelay), function()
		local strength = info.inspired / math.max(1, total)
		WorldFX.burst(venue.id, 0.3 + strength * 0.7)
		if loudness > 0.05 then
			Audio.play(info.move >= 4 and "impact" or "punch", { volume = loudness, pitch = info.move >= 4 and 1 or 0.85 })
			if info.move >= 6 then
				Audio.play("boom", { volume = loudness })
			end
			if venue.jets then
				Audio.play("co2", { volume = loudness })
			end
			if info.inspired > 0 then
				-- Record scratch: the music stops dead for a beat and everyone stares.
				Audio.play("scratch", { volume = loudness })
				Audio.play("gasp", { volume = loudness * math.clamp(0.45 + strength, 0, 1) })
				Audio.duck(venue.id, 1.0 + strength * 0.6)
			end
		end
	end)
	task.delay(math.max(0, info.t0 + info.duration * 0.86 - serverNow()), function()
		if loudness > 0.05 and info.inspired >= 3 then
			local strength = info.inspired / math.max(1, total)
			Audio.play(strength > 0.45 and "roar" or "cheer", { volume = loudness * math.clamp(0.4 + strength, 0, 1) })
		end
		-- Everyone watching sees what the show was worth.
		if not isLocal and distance < 260 then
			VenueScene.payoutPop(character, info)
		end
	end)

	-- Spectators nearby can hype the performer up, whether or not they could perform here.
	if not isLocal and distance <= Config.CHEER_RANGE then
		Hud.onCheerPressed = function()
			cheerEvent:FireServer()
		end
		Hud.showCheer(info.duration * 0.85)
		Hud.toast(string.format("%s is showing off at %s! Hype them up for bonus energy.", info.name, venue.name), "good")
	end
end

-- Studio test hook: run the client side of a show-off without the server.
ShowOffController.simulate = onShowOff

function ShowOffController.init()
	Hud.onShowOffPressed = ShowOffController.request
	MeteorFX.world = WorldFX -- the Meteor Dunk clears the venue's sky while he is up there
	Net.event("ShowOff").OnClientEvent:Connect(onShowOff)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		-- (Y belongs to a window that has taken the gamepad: the Foil collection switches its view.)
		if input.KeyCode == Enum.KeyCode.E or (input.KeyCode == Enum.KeyCode.ButtonY and not Hud.gamepadCaptured) then
			if Hud.venue then
				ShowOffController.request()
			end
		end
	end)

	-- The classic HUSS sounds (Audio.classic; HussFeel plays the HUSS otherwise).
	-- Finisher sounds and the stage glow.
	CharacterFX.hussBeat:Connect(function(player, big, isFinisher)
		if Audio.classic and isFinisher and (player == localPlayer or ShowOffController.busy) then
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
		if Audio.classic and player == localPlayer and os.clock() - lastTripleClock < 0.4 then
			VFX.ring(position - Vector3.new(0, 0.5, 0), Moves.color(1), 1.5, 11 + (State.get("focus") or 0) * 7, 0.4)
		end
	end)
	-- Ball bounces: your own always, other players' when they are close.
	CharacterFX.bounced:Connect(function(player, position)
		if not Audio.classic then
			return
		end
		local camera = workspace.CurrentCamera
		local distance = camera and (camera.CFrame.Position - position).Magnitude or 0
		local volume = player == localPlayer and 1 or math.clamp(1 - distance / 70, 0, 1) * 0.7
		if volume > 0.05 then
			Audio.play("bounce", { volume = volume, pitch = 0.92 + math.random() * 0.16 })
		end
	end)
	-- Stage glow: bright when you could show off there right now, dull red while it is closed.
	local stageTimer = 0
	RunService.Heartbeat:Connect(function(dt)
		stageTimer += dt
		if stageTimer < 0.2 then
			return
		end
		stageTimer = 0
		local derived = State.derived()
		if derived and not ShowOffController.busy then
			local enough = State.get("energy") >= derived.capacity * Config.SHOWOFF_MIN_FRACTION
			for _, venue in Venues.list do
				local open = Venues.unlocked(venue, State.data)
				WorldFX.setStage(venue.id, open and enough, not open)
			end
		end
	end)
end

return ShowOffController
