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
local CinematicSkip = require(script.Parent.UI.CinematicSkip)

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
-- closeFrom: where the close shot starts instead (the first show-off's timing, below), 0..1.
local function cameraFor(u: number, origin: CFrame, torso: Vector3, moveId: number, scale: number, venueId: string, frontUntil: number?, closeFrom: number?)
	local function L(x, y, z)
		-- Indoors the camera has to stay inside the room.
		return WorldSpec.clampCamera(venueId, origin:PointToWorldSpace(Vector3.new(x * scale, y * scale, z * scale)))
	end
	local first = frontUntil or 0.44
	local second = closeFrom or (frontUntil and (first + (1 - first) * 0.55) or 0.8)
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

-- The performer's FIRST show-off (result.firstShow; the tutorial, 2026-12-01): the same three shots, re-timed so
-- the three HUSSes and the crowd HUSSing back are filmed in the close shot, not from far away. Each cut is seconds
-- from one of the move's own beats (its choreography's `impact`, `handover` or first `huss`), so a timing holds for
-- any move performed from choreography. Which one plays: ShowOffController.firstCuts (DevTools `firstshow`);
-- "off" gives the first show-off the ordinary cuts. The times in brackets are the Basic Crossover's.
-- A timing whose two cuts fall together has no far shot: the front shot cuts straight to the close one.
ShowOffController.FIRST_CUTS = {
	-- Front until he has stood up (0.2 s before the HUSS takes over: the Basic Crossover's UP, 2.20), then one cut
	-- to the close shot to the end. The lead's call, 2026-12-01: two cuts a third of a second apart do not read.
	two = { far = { "handover", -0.20 }, close = { "handover", -0.20 } },
	-- Three shots: far when he starts back, close as he drops into the stance (1.92, 2.30); the far shot lasts 0.38 s.
	beats = { far = { "handover", -0.48 }, close = { "handover", -0.10 } },
}
ShowOffController.firstCuts = "two"

-- The first show-off's two cuts as fractions of the move (far, close), or nil for the ordinary ones.
local function firstCutsFor(show): (number?, number?)
	local timing = show and ShowOffController.FIRST_CUTS[ShowOffController.firstCuts]
	if not timing then
		return nil, nil
	end
	local function at(cut): number?
		local beat = cut[1] == "huss" and (show.huss and show.huss[1]) or show[cut[1]]
		return type(beat) == "number" and math.clamp((beat + cut[2]) / show.length, 0.05, 0.98) or nil
	end
	local far, close = at(timing.far), at(timing.close)
	if not far or not close or close < far then
		return nil, nil
	end
	return far, close
end

-- SHOW-OFF CINEMATICS (SETTINGS, saved with the player; on unless the player turned it off).
local function cinematicsOn(): boolean
	local settings = State.get("settings")
	return not (type(settings) == "table" and settings.cinematics == false)
end
ShowOffController.cinematicsOn = cinematicsOn

-- The local player's own show-off as it runs here: move, present (its camera presentation was put on
-- screen), skipped, skippedAt (0..1 of the move), skipSource, firstOfMove (the server's word), ended,
-- payoutAfter (seconds from info.t0 to the payout card: the timing log). `lastRun` keeps the last one.
ShowOffController.run = nil
ShowOffController.lastRun = nil
ShowOffController.timings = {} -- the last few runs' payout times, for the dev link

-- Seconds the point the freed camera follows takes, once the move has ended, to settle from the body
-- back onto the Humanoid's own focus, before the Humanoid gets the camera back: no jump at the end.
local FOLLOW_SETTLE = 0.3

-- What is skipped is the CAMERA PRESENTATION: the scripted camera, the letterbox and the screen-only
-- treatment. The PERFORMANCE (the move on the character, its effects in the world, the crowd, the
-- sound, the server's timing and the payout) is never skipped: busy, the HUSS input, AutoRotate, the
-- end of the move and the payout card all keep the move's own clock. Nothing is sent to the server.
-- Each run's render steps carry its own number, so an older run's releases never touch a newer one's.
local runCount = 0
-- Studio tests (DevTools `client skipfail pill|follow`): make the pill's show or the follow's start throw
-- once, to prove that a failure there costs the pill or the follow, never the end of the move.
ShowOffController.devFail = { pill = false, follow = false }

local function runCinematic(info, origin: CFrame, result, focusLift: Vector3)
	local camera = workspace.CurrentCamera
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rig = CharacterFX.getRig(localPlayer)
	if not camera or not humanoid then
		return
	end
	local previous = ShowOffController.run
	if previous and previous.dispose and not previous.disposed then
		previous.dispose()
	end
	runCount += 1
	local tag = "_" .. runCount
	local STEP_PRESENT = "HussCinematic" .. tag -- the scripted camera
	local STEP_HOME = "HussCinematicHome" .. tag -- a clip's camera gliding home after the move
	local STEP_SKIP = "HussCinematicSkip" .. tag -- a skip's glide home
	local STEP_FOLLOW = "HussCinematicFollow" .. tag -- the point the player's camera follows
	local function unbind(name: string)
		pcall(function()
			RunService:UnbindFromRenderStep(name)
		end)
	end

	ShowOffController.busy = true
	HussController.enabled = false
	-- The presentation plays with the setting on, and with it off the first time this player performs
	-- this move (the server counts and says so: result.firstOfMove; never this client's memory).
	local present = cinematicsOn() or (result ~= nil and result.firstOfMove == true)
	local run = {
		move = info.move,
		t0 = info.t0,
		duration = info.duration,
		present = present,
		skipped = false,
		firstOfMove = result and result.firstOfMove,
		ended = false,
		disposed = false,
		bodyWeight = 1,
		startedAt = serverNow(), -- when the cinematic started here (the pill arms CinematicSkip.ARM after it)
		id = runCount,
	}
	ShowOffController.run = run
	ShowOffController.lastRun = run

	local function currentHumanoid(): Humanoid?
		local currentCharacter = localPlayer.Character
		return currentCharacter and currentCharacter:FindFirstChildOfClass("Humanoid")
	end
	local function isCurrent(): boolean
		return ShowOffController.run == run
	end

	-- The end of the move is scheduled FIRST, before anything that could fail: whatever happens below, the
	-- move ends on time, the payout card shows and the player gets everything back. `restore` is filled
	-- in further down; if something failed before that, `fallback` puts the essentials back.
	local restore: (() -> ())? = nil
	local function fallback()
		run.ended = true
		if not isCurrent() then
			return
		end
		for _, name in { STEP_PRESENT, STEP_HOME, STEP_SKIP, STEP_FOLLOW } do
			unbind(name)
		end
		pcall(CinematicSkip.hide)
		ShowOffController.busy = false
		HussController.enabled = true
		pcall(Hud.setCinematic, false)
		VFX.holdScreen(false)
		VFX.baseFov = 70
		Crowd.clearCamera = false
		camera.CameraType = Enum.CameraType.Custom
		local now = currentHumanoid()
		if now then
			now.AutoRotate = true
			camera.CameraSubject = now
		end
	end
	task.delay(math.max(0.1, info.t0 + info.duration - serverNow()), function()
		local ok, err = pcall(restore or fallback)
		if not ok then
			warn("[ShowOff] restore failed (" .. tostring(err) .. "): putting the essentials back")
			fallback()
		end
		run.payoutAfter = serverNow() - info.t0
		if result then
			Results.show(result, info)
		end
		-- The timing log: a skip must not move the payout (to a frame). Kept for the dev link; printed in
		-- Studio only.
		local line = string.format(
			"[SHOWOFF] move %d | %s | payout %.3f s after t0 (length %.3f; started here %.3f after t0) | presented %s | skipped %s%s | firstOfMove %s | firstShow %s%s | shots %s",
			info.move, result and "real" or "preview", run.payoutAfter, info.duration, run.startedAt - info.t0, tostring(present), tostring(run.skipped),
			run.skipped and string.format(" at %.2f via %s", run.skippedAt or -1, tostring(run.skipSource)) or "", tostring(run.firstOfMove),
			tostring(run.firstShow), run.cuts and string.format(" (cuts %s %.2f %.2f)", run.cuts.timing, run.cuts.far, run.cuts.close) or "",
			run.shotLog and table.concat(run.shotLog, " ") or "-"
		)
		table.insert(ShowOffController.timings, line)
		if #ShowOffController.timings > 40 then
			table.remove(ShowOffController.timings, 1)
		end
		if RunService:IsStudio() then
			print(line)
		end
		ShowOffController.finished:Fire(result)
	end)

	local venueId = info.venue or "party"
	WorldFX.setStage(venueId, false, false)
	local move = Config.Moves[info.move]
	Hud.setCinematic(true, string.upper(move.name) .. "!", present)
	humanoid.AutoRotate = false
	local scale = rig and rig.scale or 1
	-- A move made in Blender brings its own camera: shots, cuts and lens, in the move's own space
	-- (X = the performer's right, Y = up from the floor, Z = behind them).
	local clip = Moves.clipOf(info.move)
	local show = Moves.showOf(info.move)
	local frontUntil = show and (show.handover / show.length) or nil
	local closeFrom = nil
	run.firstShow = result ~= nil and result.firstShow == true
	if run.firstShow then
		local far, close = firstCutsFor(show)
		if far then
			frontUntil, closeFrom = far, close
			run.cuts = { far = far * info.duration, close = close * info.duration, timing = ShowOffController.firstCuts }
		end
	end
	run.shotLog = {} -- when each shot of the shared camera began here, seconds after t0 (the dev link's check)
	local shots = clip and clip.camera and rig and clip or nil
	local reach = shots and rig.humanoid.HipHeight / clip.hipHeight or 1
	local floorY = rig and (rig.root.Position.Y - rig.humanoid.HipHeight - rig.root.Size.Y / 2) or origin.Position.Y
	local stage = CFrame.new(origin.Position.X, floorY, origin.Position.Z) * origin.Rotation
	local home = camera.CFrame -- where the player's own camera was: the last frames ease back to it
	local homeFov = camera.FieldOfView
	-- The player's own camera relative to what it looks at (its zoom and angle): a skip glides back to it.
	local homeOffset = home.Position - camera.Focus.Position

	-- The freed camera follows the BODY, not the root: a move can take the body far from the
	-- HumanoidRootPart (the Meteor Dunk flies 53 studs up while the root stays on the stage). The point it
	-- follows is the Humanoid's own focus (the root, lifted by focusLift) carried by how far the chest has
	-- travelled from where it stood as the move began; once the move ends that travel eases out
	-- (bodyWeight) and the Humanoid gets the camera back at the very same point.
	local chest = rig and rig.chest
	local chestRest = (chest and rig.root) and rig.root.CFrame:PointToObjectSpace(chest.Position) or Vector3.zero
	local function followPoint(): Vector3?
		local root = character:FindFirstChild("HumanoidRootPart")
		if localPlayer.Character ~= character or not root or not character.Parent then
			return nil -- reset: the new character's Humanoid has the camera
		end
		local point = root.Position + focusLift
		if chest and chest.Parent then
			point += (chest.Position - root.CFrame:PointToWorldSpace(chestRest)) * run.bodyWeight
		end
		return point
	end

	local follow: BasePart? = nil -- the camera's subject while the camera is the player's and the move runs
	local gliding = false
	local function stopFollow()
		unbind(STEP_FOLLOW)
		if follow then
			if camera.CameraSubject == follow then
				camera.CameraSubject = currentHumanoid()
			end
			follow:Destroy()
			follow = nil
		end
		run.following = false
	end
	local function startFollow()
		if follow then
			return
		end
		if ShowOffController.devFail.follow then
			ShowOffController.devFail.follow = false
			error("dev: the follow's start was made to fail (client skipfail follow)")
		end
		local part = Instance.new("Part")
		part.Name = "HussCameraFollow"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Transparency = 1
		part.Size = Vector3.new(0.2, 0.2, 0.2)
		part.CFrame = CFrame.new(followPoint() or home.Position)
		part.Parent = camera -- this client's only
		follow = part
		run.following = true
		-- Before the camera's own update (Camera priority), so it frames this frame's body.
		RunService:BindToRenderStep(STEP_FOLLOW, Enum.RenderPriority.Camera.Value - 1, function(dt)
			if run.ended then
				run.bodyWeight = math.max(0, run.bodyWeight - dt / FOLLOW_SETTLE)
			end
			local point = followPoint()
			if not point then
				stopFollow()
				return
			end
			part.CFrame = CFrame.new(point)
			if not gliding and camera.CameraSubject ~= part then
				-- Something else took the camera (a respawn, a dev command): let it.
				stopFollow()
				return
			end
			if run.ended and run.bodyWeight <= 0 and not gliding then
				-- The move is over and the point is the Humanoid's own focus: hand it the camera.
				camera.CameraSubject = currentHumanoid()
				stopFollow()
			end
		end)
	end
	-- A failure to start the follow costs the follow (the camera stays on the Humanoid), never the move.
	local function tryFollow(): boolean
		local ok, err = pcall(startFollow)
		if not ok then
			warn("[ShowOff] the camera's body follow did not start: " .. tostring(err))
		end
		return ok
	end

	-- A skip's hand-back: the same glide home that ends a clip's cinematic (HANDBACK_SECONDS), to where the
	-- player's own camera would stand on the point it now follows, then the player's camera (Custom).
	local function glideToPlayer()
		local from, fromFov, started = camera.CFrame, VFX.baseFov, os.clock()
		gliding = true
		RunService:BindToRenderStep(STEP_SKIP, Enum.RenderPriority.Camera.Value + 1, function()
			local k = (os.clock() - started) / HANDBACK_SECONDS
			local point = follow and follow.Position or followPoint()
			if k >= 1 or not point then
				unbind(STEP_SKIP)
				gliding = false
				VFX.baseFov = 70
				camera.CameraType = Enum.CameraType.Custom
				camera.CameraSubject = follow or currentHumanoid()
				return
			end
			local eased = Moves.smooth(0, 1, k)
			local glide = from:Lerp(CFrame.new(point + homeOffset) * home.Rotation, eased)
			-- Never through him: where the straight glide comes within 3 studs (x his size) of the body
			-- (the point it follows), the lens goes round him on that sphere instead.
			local clearance = 3 * scale
			local away = glide.Position - point
			if away.Magnitude < clearance then
				away = away.Magnitude > 0.05 and away.Unit or Vector3.yAxis
				glide = glide.Rotation + point + away * clearance
			end
			camera.CFrame = glide
			VFX.baseFov = fromFov + (homeFov - fromFov) * eased
		end)
	end

	-- A new show-off of the player's own before this one was over or its camera handed back (previews, in
	-- tests): everything this run holds is let go here (its render steps, its follow, its pill, its screen
	-- hold), and its later `restore` touches nothing (the new run owns the camera, busy and HUSS).
	function run.dispose()
		run.disposed = true
		run.ended = true
		gliding = false
		for _, name in { STEP_PRESENT, STEP_HOME, STEP_SKIP } do
			unbind(name)
		end
		stopFollow()
		pcall(CinematicSkip.hide)
		VFX.holdScreen(false)
	end

	-- The skip (CinematicSkip's pill, Q, B; DevTools `client skip`). Client only.
	function run.skip(source: string?): boolean
		if run.skipped or run.ended or not run.present or not isCurrent() then
			return false
		end
		run.skipped = true
		run.skipSource = source
		run.skippedAt = math.clamp((serverNow() - info.t0) / info.duration, 0, 1)
		unbind(STEP_PRESENT)
		Crowd.clearCamera = false
		Hud.releaseCinematic()
		VFX.holdScreen(true) -- nothing of the move knocks, punches, flashes or grades the freed camera now
		tryFollow()
		glideToPlayer()
		return true
	end

	local function releaseCamera()
		unbind(STEP_PRESENT)
		VFX.baseFov = 70
		camera.CameraType = Enum.CameraType.Custom
		local currentHumanoidNow = currentHumanoid()
		if currentHumanoidNow then
			camera.CameraSubject = currentHumanoidNow
		end
		Crowd.clearCamera = false
	end

	restore = function()
		run.ended = true
		if not isCurrent() then
			-- A newer show-off of the player's own owns everything now (this run was disposed as it began).
			return
		end
		CinematicSkip.hide()
		-- Control comes back the moment the move ends...
		local currentHumanoidNow = currentHumanoid()
		if currentHumanoidNow then
			currentHumanoidNow.AutoRotate = true
		end
		ShowOffController.busy = false
		HussController.enabled = true
		Hud.setCinematic(false)
		VFX.grade(0, 0, 0, 0.4) -- a move may have graded the picture; it never outlives the move
		VFX.holdScreen(false)
		if not present or run.skipped then
			-- The camera is the player's already: the point it follows settles on the Humanoid's own and
			-- hands it the camera (the follow step; a skip's glide still running finishes first).
			Crowd.clearCamera = false
			if not follow and not gliding then
				releaseCamera()
			end
			return
		end
		if not shots and not (run.firstShow and rig) then
			releaseCamera()
			return
		end
		-- ...and a clip's camera, which held the last pose to the end, glides home just after (so does the shared
		-- camera on the player's first show-off: the tutorial, 2026-12-01; any other is still a cut).
		local from, fromFov, started = camera.CFrame, VFX.baseFov, os.clock()
		local rootAtStart = rig.root.Position
		unbind(STEP_PRESENT)
		RunService:BindToRenderStep(STEP_HOME, Enum.RenderPriority.Camera.Value + 1, function()
			local k = (os.clock() - started) / HANDBACK_SECONDS
			if not isCurrent() or ShowOffController.busy then
				-- Another show-off has started: its cinematic owns the camera now.
				unbind(STEP_HOME)
				return
			end
			if k >= 1 or rig.root.Parent == nil then
				unbind(STEP_HOME)
				releaseCamera()
				return
			end
			local eased = Moves.smooth(0, 1, k)
			-- The player may already be walking: keep the destination with them.
			camera.CFrame = from:Lerp(home + (rig.root.Position - rootAtStart), eased)
			VFX.baseFov = fromFov + (homeFov - fromFov) * eased
		end)
	end

	if present then
		camera.CameraType = Enum.CameraType.Scriptable
		Crowd.clearCamera = true -- nobody stands in front of the lens
		-- A failure to show the pill costs the pill (no skip this time), never the move.
		local ok, err = pcall(function()
			if ShowOffController.devFail.pill then
				ShowOffController.devFail.pill = false
				error("dev: the pill's show was made to fail (client skipfail pill)")
			end
			CinematicSkip.show(function(source)
				run.skip(source)
			end)
		end)
		if not ok then
			warn("[ShowOff] the SKIP pill did not show: " .. tostring(err))
		end
		RunService:BindToRenderStep(STEP_PRESENT, Enum.RenderPriority.Camera.Value + 1, function()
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
			local position, lookAt, fov = cameraFor(u, origin, torso, info.move, scale, venueId, frontUntil, closeFrom)
			camera.CFrame = CFrame.lookAt(position, lookAt)
			VFX.baseFov = fov
			if fov ~= run.lastFov then -- each shot has its own lens: a new one is a cut
				run.lastFov = fov
				table.insert(run.shotLog, string.format("%d@%.3f", fov, serverNow() - info.t0))
			end
		end)
	else
		-- No presentation: the camera stays the player's (orbit, zoom), on the body, with no screen-only
		-- treatment, from the first frame.
		VFX.holdScreen(true)
		-- (Custom even if an older run of the player's own left the camera Scriptable: it was disposed above.)
		camera.CameraType = Enum.CameraType.Custom
		VFX.baseFov = 70
		Crowd.clearCamera = false
		if tryFollow() and follow then
			camera.CameraSubject = follow
		end
	end
end

-- Skips the local player's running cinematic, as its pill does (the same path: CinematicSkip.press).
-- True only when the skip happened; false when there was nothing to skip (none running, already
-- skipped, no presentation, or in its first ARM seconds).
function ShowOffController.skip(source: string?): boolean
	local run = ShowOffController.run
	if not run or run.ended or run.skipped or not run.present then
		return false
	end
	CinematicSkip.press(source or "dev")
	return run.skipped == true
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
		-- Where the player's own camera looks, above the root (the camera module's focus for the Humanoid),
		-- measured before he is turned: the point a camera that is the player's follows (runCinematic).
		local camera = workspace.CurrentCamera
		local focusLift = Vector3.new(0, 1.5, 0)
		if camera and camera.CameraType == Enum.CameraType.Custom and camera.CameraSubject == character:FindFirstChildOfClass("Humanoid") then
			local lift = camera.Focus.Position.Y - root.Position.Y
			if lift > 0 and lift < 12 then
				focusLift = Vector3.new(0, lift, 0)
			end
		end
		-- Face the crowd. (The owner sets this; it replicates to everyone.)
		root.CFrame = origin
		root.AssemblyLinearVelocity = Vector3.zero
		if result then
			-- The server has just paid; the counter shows it when the payout lands (Results).
			Hud.holdPower()
		end
		runCinematic(info, origin, result, focusLift)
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
	CinematicSkip.init()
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
