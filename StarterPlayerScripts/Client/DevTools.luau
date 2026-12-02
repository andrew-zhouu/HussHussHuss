-- Studio-only client test hooks, driven by tools/devlink.js through the Dev remote.
-- The remote does not exist in live servers, so init() does nothing there.

local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local Config = require(ReplicatedStorage.Shared.Config)
local DevFlags = require(ReplicatedStorage.Shared.DevFlags)
local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local TrainingZones = require(ReplicatedStorage.Shared.TrainingZones)
local Venues = require(ReplicatedStorage.Shared.Venues)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local Audio = require(script.Parent.Audio)
local CharacterFX = require(script.Parent.CharacterFX)
local Crowd = require(script.Parent.Crowd)
local CrowdReact = require(script.Parent.CrowdReact)
local Moments = require(script.Parent.Moments)
local MusicBank = require(script.Parent.MusicBank)
local Soundscape = require(script.Parent.Soundscape)
local VenueMusic = require(script.Parent.VenueMusic)
local HussController = require(script.Parent.HussController)
local HussFeel = require(script.Parent.HussFeel)
local Moves = require(script.Parent.Moves)
local ShowFeel = require(script.Parent.ShowFeel)
local ShowOffController = require(script.Parent.ShowOffController)
local SoundBank = require(script.Parent.SoundBank)
local State = require(script.Parent.State)
local VFX = require(script.Parent.VFX)
local Hud = require(script.Parent.UI.Hud)
local Kit = require(script.Parent.UI.Kit)
local Onboarding = require(script.Parent.UI.Onboarding)
local Panels = require(script.Parent.UI.Panels)
local VenueUI = require(script.Parent.UI.VenueUI)

local DevTools = {}

local localPlayer = Players.LocalPlayer
local labWalk -- walks your character along a path (defined with the sound lab, used by `fx venue walk`)
-- The sound lab, once made, and its pages { huss, venue } (`fx panel`). Named apart from the UI lab's
-- `labGui` below: sharing it made F7 toggle the UI lab's screen, and broke the UI lab's commands.
local soundLabGui = nil
local soundLabPages = nil
local commands = {}
local cameraLock = nil -- { position, lookAt }

local function rootPart()
	local character = localPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

function commands.cam(x, y, z, lx, ly, lz, fov)
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	cameraLock = CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(lx, ly, lz))
	camera.CFrame = cameraLock
	if fov then
		camera.FieldOfView = fov
	end
	return "camera set"
end

-- Camera relative to the player: back, up, side offsets in studs, looking at the character.
function commands.camrel(back, up, side)
	local root = rootPart()
	if not root then
		return "no character"
	end
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local position = root.CFrame:PointToWorldSpace(Vector3.new(side or 0, up or 4, back or 12))
	cameraLock = CFrame.lookAt(position, root.Position + Vector3.new(0, 1.5, 0))
	camera.CFrame = cameraLock
	return "camera set"
end

function commands.camreset()
	cameraLock = nil
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	return "camera reset"
end

function commands.tap(count, interval)
	local accepted = 0
	for _ = 1, count or 1 do
		if HussController.tap() then
			accepted += 1
		end
		task.wait(interval or 0.11)
	end
	return string.format("%d/%d taps accepted", accepted, count or 1)
end

function commands.walk(x, z, timeout)
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = rootPart()
	if not humanoid or not root then
		return "no character"
	end
	local target = Vector3.new(x, root.Position.Y, z)
	local deadline = os.clock() + (timeout or 20)
	while os.clock() < deadline do
		humanoid:MoveTo(target)
		local flat = Vector3.new(root.Position.X - x, 0, root.Position.Z - z)
		if flat.Magnitude < 2.5 then
			break
		end
		task.wait(0.2)
	end
	return string.format("at %.0f, %.0f, %.0f", root.Position.X, root.Position.Y, root.Position.Z)
end

function commands.show()
	ShowOffController.request()
	return "requested (inZone=" .. tostring(Hud.inShowZone) .. ")"
end

function commands.click(name)
	local callback = Kit.registry[name]
	if not callback then
		local names = {}
		for key in Kit.registry do
			table.insert(names, key)
		end
		table.sort(names)
		return "no such button. known: " .. table.concat(names, ", ")
	end
	callback()
	return "clicked " .. name
end

function commands.open(name, tab)
	Panels.open(name, tab)
	return "opened " .. tostring(Panels.current)
end

function commands.close()
	Panels.close()
	return "closed"
end

function commands.state()
	local d = State.derived()
	if not d then
		return "not ready"
	end
	return string.format(
		"energy %s/%s | power %s | total %s | focus %.2f cap %.2f zone %s | tutorial %d | ball %d | move %d/%d | inZone %s | cinematic %s | inspired %d/%d | panel %s | stage %s | club %d/%d | tracked %s | marker %s",
		Format.number(State.get("energy")), Format.number(d.capacity), Format.number(State.get("power")), Format.number(State.get("totalPower")),
		State.get("focus") or 0, State.get("focusCap") or 1,
		Hud.trainingZone and (Hud.trainingZone.id .. (Hud.trainingUnlocked and "" or "(locked)")) or "-",
		State.get("tutorial"), State.get("ball"), State.get("move"), State.get("moveMax"),
		tostring(Hud.inShowZone), tostring(Hud.cinematic), Crowd.inspiredCount(), Crowd.count(), tostring(Panels.current),
		Hud.venue and Hud.venue.id or "-", Crowd.inspiredCount("overtime"), Crowd.count("overtime"), VenueUI.tracked and VenueUI.tracked.id or "-", tostring(Onboarding.markerText() or "-")
	) .. " | " .. commands.cinematics("status")
end

-- The player's own show-off, its camera presentation and the skip (ShowOffController, CinematicSkip).
--   skip                  skip the running cinematic: the same path as the SKIP pill (CinematicSkip.press)
--   cinematics on|off     SHOW-OFF CINEMATICS, saved as the player's setting
--   cinematics status     the setting, the running (or last) show-off and the camera
--   cinematics timings    the payout times of the last show-offs (the timing log)
function commands.skip()
	local run = ShowOffController.run
	local ok = ShowOffController.skip("dev")
	return string.format("skip %s (%s)", ok and "done" or "refused", run and (run.ended and "the show-off has ended" or (run.skipped and "skipped" or (run.present and "running" or "no cinematic: setting off"))) or "no show-off yet")
end

-- skipat <seconds> [end]: on the next show-off of the player's own (or the running one), skip that many
-- seconds after its cinematic started on this client (or before the move's end with `end`), through the same path as the pill. Returns
-- at once; `cinematics status` says what happened.
function commands.skipat(seconds, fromEnd)
	local wanted = tonumber(seconds) or 0.7
	local before = ShowOffController.run
	task.spawn(function()
		local deadline = os.clock() + 30
		local run = ShowOffController.run
		while (not run or run.ended or (run == before and before ~= nil and before.ended)) and os.clock() < deadline do
			task.wait()
			run = ShowOffController.run
		end
		if not run or run.ended then
			return
		end
		local at = fromEnd == "end" and (run.t0 + run.duration - wanted) or (run.startedAt + wanted)
		while workspace:GetServerTimeNow() < at and not run.ended do
			RunService.RenderStepped:Wait()
		end
		local ok = ShowOffController.skip("dev")
		print(string.format("[SKIPAT] %s at %.3f s after the cinematic started here, %.3f s before the move's end (asked %s%s)", ok and "skipped" or "refused", workspace:GetServerTimeNow() - run.startedAt, run.t0 + run.duration - workspace:GetServerTimeNow(), tostring(wanted), fromEnd == "end" and " before the end" or " after the start"))
	end)
	return "armed: skip at " .. tostring(wanted) .. (fromEnd == "end" and " s before the end" or " s after the start")
end

-- camlog <seconds>: the camera, frame by frame, for that long (from the next show-off of the player's own
-- if one is not running): the largest step of the camera in one frame and the steps where its subject or
-- type changed (a jump shows as a step much larger than the frames around it), how far the camera stayed
-- from the chest, and how high the chest went above the root.
function commands.camlog(seconds, waitForShow)
	local length = tonumber(seconds) or 8
	if waitForShow == "next" then
		local before = ShowOffController.run
		local deadline = os.clock() + 20
		while (ShowOffController.run == before or not ShowOffController.run) and os.clock() < deadline do
			task.wait()
		end
	end
	local camera = workspace.CurrentCamera
	local frames = {}
	local started = os.clock()
	local lastPos, lastSubject, lastType = nil, nil, nil
	local run = ShowOffController.run
	while os.clock() - started < length do
		RunService.RenderStepped:Wait()
		task.wait() -- after this frame's camera work
		local character = localPlayer.Character
		local chest = character and character:FindFirstChild("UpperTorso")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local pos = camera.CFrame.Position
		local subject = camera.CameraSubject and camera.CameraSubject.Name or "nil"
		table.insert(frames, {
			t = run and (workspace:GetServerTimeNow() - run.t0) or (os.clock() - started),
			step = lastPos and (pos - lastPos).Magnitude or 0,
			change = (lastSubject ~= nil and (subject ~= lastSubject or camera.CameraType ~= lastType)) and (tostring(lastSubject) .. ">" .. subject .. " " .. camera.CameraType.Name) or nil,
			dist = chest and (pos - chest.Position).Magnitude or -1,
			lift = (chest and root) and (chest.Position.Y - root.Position.Y) or 0,
		})
		lastPos, lastSubject, lastType = pos, subject, camera.CameraType
	end
	local maxStep, maxDist, maxLift = 0, 0, 0
	local events = {}
	for i, f in frames do
		maxStep = math.max(maxStep, f.step)
		maxDist = math.max(maxDist, f.dist)
		maxLift = math.max(maxLift, f.lift)
		if f.change then
			local around = {}
			for j = math.max(2, i - 3), math.min(#frames, i + 3) do
				if j ~= i then
					table.insert(around, string.format("%.2f", frames[j].step))
				end
			end
			table.insert(events, string.format("t %.2f %s step %.2f (around %s)", f.t, f.change, f.step, table.concat(around, " ")))
		end
	end
	local distAt = {}
	for _, f in frames do
		if #distAt == 0 or f.t - distAt[#distAt].t >= 0.5 then
			table.insert(distAt, f)
		end
	end
	local samples = {}
	for _, f in distAt do
		table.insert(samples, string.format("%.1f:%.0f/%.0f", f.t, f.dist, f.lift))
	end
	return string.format("%d frames | max step %.2f | max cam-chest %.1f | max chest lift %.1f | events: %s | t:camToChest/chestLift %s",
		#frames, maxStep, maxDist, maxLift, #events > 0 and table.concat(events, "; ") or "none", table.concat(samples, " "))
end

-- skipfail pill|follow|off: the next show-off's pill show (or its body follow's start) throws once, to
-- prove a failure there never costs the end of the move (ShowOffController.devFail).
function commands.skipfail(which)
	local fail = ShowOffController.devFail
	if which == "pill" or which == "follow" then
		fail[which] = true
	elseif which == "off" then
		fail.pill, fail.follow = false, false
	end
	return string.format("next pill show fails %s | next follow start fails %s", tostring(fail.pill), tostring(fail.follow))
end

-- The first show-off (tutorial, builder B): `firstshow [two|beats|off]` picks the first show-off's cut timing
-- (ShowOffController.FIRST_CUTS; off: the ordinary cuts); `firstshow last` says how the last show-off and its payout
-- went (its cuts as filmed, when the amount showed and landed, when Results.busy() went false). `intro`: the opening
-- again, as on a first join (Intro.replay).
local firstShowWatch = nil
function commands.firstshow(mode)
	local Payout = require(script.Parent.UI.Payout)
	local Results = require(script.Parent.UI.Results)
	if mode and ShowOffController.FIRST_CUTS[mode] or mode == "off" then
		ShowOffController.firstCuts = mode
	end
	if not firstShowWatch then
		-- When Results.busy() goes false after each payout, measured on this client.
		firstShowWatch = { busyFor = nil }
		ShowOffController.finished:Connect(function()
			local began = os.clock()
			firstShowWatch.busyFor = nil
			task.spawn(function()
				task.wait()
				while Results.busy() and os.clock() - began < 30 do
					RunService.Heartbeat:Wait()
				end
				firstShowWatch.busyFor = os.clock() - began
			end)
		end)
	end
	local run, last = ShowOffController.lastRun, Payout.last
	return string.format("first show-off cuts %s | last run: firstShow %s cuts %s shots %s payoutAfter %s | last payout: first %s landed %s after it showed | busy for %s after the move's end | busy now %s",
		tostring(ShowOffController.firstCuts), tostring(run and run.firstShow), run and run.cuts and string.format("%.2f/%.2f", run.cuts.far, run.cuts.close) or "-",
		run and run.shotLog and table.concat(run.shotLog, " ") or "-", run and run.payoutAfter and string.format("%.3f", run.payoutAfter) or "-",
		tostring(last and last.first), last and last.landed and string.format("%.3f s", last.landed - last.shown) or "-",
		firstShowWatch.busyFor and string.format("%.3f s", firstShowWatch.busyFor) or "-", tostring(Results.busy()))
end

function commands.intro(mode)
	local Intro = require(script.Parent.UI.Intro)
	if mode == "status" then
		return string.format("active %s | first HUSS at %s | stepped at %s | camera home %s s after it began | lines gone from %s s", tostring(Intro.active), Intro.hussedAt and string.format("%.2f", Intro.hussedAt) or "-", Intro.hurriedAt and string.format("%.2f", Intro.hurriedAt) or "-",
			Intro.homeAt and string.format("%.2f", Intro.homeAt) or "-", Intro.linesGoneAt and string.format("%.2f", Intro.linesGoneAt) or "-")
	end
	if mode == "finish" then
		Intro.finish()
		return "finished"
	end
	if not Intro.replay then
		return "no Intro.replay"
	end
	return Intro.replay() and "the opening again" or "refused (Studio only)"
end

function commands.cinematics(mode)
	if mode == "on" or mode == "off" then
		Panels.action("setSetting", "cinematics", mode == "on")
		task.wait(0.4)
	elseif mode == "timings" then
		return #ShowOffController.timings > 0 and table.concat(ShowOffController.timings, " ;; ") or "no show-offs yet"
	end
	local CinematicSkip = require(script.Parent.UI.CinematicSkip)
	local run = ShowOffController.run
	local camera = workspace.CurrentCamera
	local subject = camera.CameraSubject
	local runText = "none"
	if run then
		runText = string.format("move %d %s presented %s skipped %s%s firstOfMove %s payoutAfter %s",
			run.move, run.ended and "ended" or "RUNNING", tostring(run.present), tostring(run.skipped),
			run.skipped and string.format(" at %.2f via %s", run.skippedAt or -1, tostring(run.skipSource)) or "",
			tostring(run.firstOfMove), run.payoutAfter and string.format("%.3f", run.payoutAfter) or "-")
	end
	return string.format("cinematics setting %s | show %s | busy %s | Hud.cinematic %s overlay %s | pill %s | camera %s subject %s fov %.1f baseFov %.1f | hud %s | screenHeld %s | clearCamera %s | autoRotate %s | huss %s",
		tostring(ShowOffController.cinematicsOn()), runText, tostring(ShowOffController.busy), tostring(Hud.cinematic), tostring(Hud.cinematicOverlay),
		CinematicSkip.armed and "ARMED" or "off", camera.CameraType.Name, subject and subject:GetFullName() or "nil", camera.FieldOfView, VFX.baseFov,
		tostring(Hud.elements().hud.Visible), tostring(VFX.screenHeld), tostring(Crowd.clearCamera),
		tostring((localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid") or {}).AutoRotate), tostring(HussController.enabled))
		.. string.format(" | last refused %s | follow parts %d | run id %s", tostring(require(script.Parent.UI.CinematicSkip).lastRefused), (function()
			local n = 0
			for _, child in camera:GetChildren() do
				if child.Name == "HussCameraFollow" then
					n += 1
				end
			end
			return n
		end)(), run and tostring(run.id) or "-")
end

function commands.perf(seconds)
	local frames = 0
	local start = os.clock()
	local worst = 0
	local connection = RunService.RenderStepped:Connect(function(dt)
		frames += 1
		worst = math.max(worst, dt)
	end)
	task.wait(seconds or 2)
	connection:Disconnect()
	local elapsed = os.clock() - start
	local parts = 0
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	local WorldFX = require(script.Parent.WorldFX)
	return string.format(
		"avg %.1f fps (Studio caps unfocused windows) | worst frame %.1f ms | crowd %.2f ms | worldfx %.2f ms | parts %d | lua heap %.1f MB",
		frames / elapsed, worst * 1000, Crowd.updateMs, WorldFX.updateMs, parts, gcinfo() / 1024
	)
end

function commands.hud(visible)
	Hud.elements().gui.Enabled = visible ~= false and visible ~= "off"
	return "hud " .. tostring(Hud.elements().gui.Enabled)
end

-- Plays a move locally (no server, no payout) to iterate on animation.
function commands.preview(moveId, cinematic, slow)
	local root = rootPart()
	if not root then
		return "no character"
	end
	moveId = math.clamp(math.floor(moveId or 1), 1, #Config.Moves)
	local move = Config.Moves[moveId]
	local venue = Venues.at(root.Position, 6) or Venues.around(root.Position) or Venues.list[1]
	local inspired = math.clamp(moveId * 6, 3, Crowd.count(venue.id))
	local now = workspace:GetServerTimeNow()
	local info = {
		uid = cinematic and localPlayer.UserId or -1,
		name = localPlayer.DisplayName,
		venue = venue.id,
		move = moveId,
		ball = State.get("ball"),
		t0 = now,
		duration = move.duration * (tonumber(slow) or 1),
		origin = root.Position,
		inspired = inspired,
		npcUntil = now + move.duration * (tonumber(slow) or 1) + 12,
		full = true,
		town = false,
		chain = 0,
		payout = 1234,
	}
	if cinematic then
		ShowOffController.simulate(info, {
			venue = venue.id, spent = 100, base = 100, conversion = 1, movePower = move.power, inspired = inspired, npcCount = Crowd.count(venue.id), rehyped = 0,
			crowdMult = 1 + inspired * 0.04, fullMult = 1.25, powerMult = 1, chainMult = 1, townBonus = 1, venueMult = venue.powerMult, payout = 1234, firstShow = false,
		})
	else
		local origin = CharacterFX.showOrigin(root.Position, venue)
		CharacterFX.playMove(localPlayer, info, origin)
		Crowd.onShowOff(info, ShowOffController.crowdScript(info, origin, localPlayer))
	end
	return "previewing " .. move.name
end

-- dim <level> [seconds] [move|now] | dim release [seconds] | dim status: ShowDim's test (`now`: on the move
-- already playing). With a level, a
-- cinematic preview of <move> (default 5) starts and the venue is dimmed to <level> over <seconds>
-- 0.3 s into it; ShowDim lets go by itself when the move ends (or is skipped, or he resets).
function commands.dim(a, b, c)
	local ShowDim = require(script.Parent.ShowDim)
	local Lighting = game:GetService("Lighting")
	if a == "release" then
		ShowDim.release(tonumber(b) or 0.4)
	elseif tonumber(a) and c == "now" then
		ShowDim.set(Hud.venue or "party", tonumber(a), tonumber(b) or 0.5) -- (on the move playing now)
	elseif tonumber(a) then
		commands.preview(tonumber(c) or 5, true)
		task.delay(0.3, function()
			ShowDim.set(Hud.venue or "party", tonumber(a), tonumber(b) or 0.5)
		end)
	end
	return string.format("dim level %.2f | Ambient %s | OutdoorAmbient %s | Brightness %.3f | Exposure %.3f | boost %.2f", ShowDim.level(),
		tostring(Lighting.Ambient), tostring(Lighting.OutdoorAmbient), Lighting.Brightness, Lighting.ExposureCompensation, ShowDim.boost())
end

-- set <instance path> <property> <value...>  e.g. set Lighting.Atmosphere Density 0.4
function commands.set(path, property, a, b, c)
	local instance = game
	for segment in string.gmatch(path, "[^%.]+") do
		instance = instance:FindFirstChild(segment) or (segment == "Lighting" and Lighting) or (segment == "PlayerGui" and localPlayer.PlayerGui) or nil
		if not instance then
			return "not found: " .. segment
		end
	end
	local current = (instance :: any)[property]
	local kind = typeof(current)
	local value
	if kind == "number" then
		value = tonumber(a)
	elseif kind == "boolean" then
		value = a == true or a == "true"
	elseif kind == "Color3" then
		value = Color3.fromRGB(a, b, c)
	elseif kind == "Vector3" then
		value = Vector3.new(a, b, c)
	elseif kind == "string" then
		value = tostring(a)
	else
		return "unsupported type " .. kind
	end;
	(instance :: any)[property] = value
	return string.format("%s.%s = %s", path, property, tostring(value))
end

-- Pretends another player is showing off on a venue's stage (spectator view: crowd wave, hype
-- button, their name on the wall).
function commands.spectate(moveId, venueId)
	moveId = math.clamp(math.floor(moveId or 2), 1, #Config.Moves)
	local move = Config.Moves[moveId]
	local venue = Venues.get(venueId) or Venues.list[1]
	local now = workspace:GetServerTimeNow()
	ShowOffController.simulate({
		uid = -1,
		name = "TestHooper",
		venue = venue.id,
		move = moveId,
		ball = 2,
		t0 = now,
		duration = move.duration,
		origin = venue.stage,
		inspired = 20,
		npcUntil = now + move.duration + 15,
		full = true,
		town = false,
		chain = 0,
		payout = 999,
	})
	return "simulated " .. move.name .. " by another player at " .. venue.name
end

function commands.rig()
	return CharacterFX.describe(localPlayer)
end

-- clips | clips on | clips off: play moves from their Blender clips, or the procedural way.
function commands.clips(mode)
	if mode ~= nil then
		Moves.useClips = not (mode == "off" or mode == false)
	end
	local names = {}
	for id, definition in Moves.list do
		if definition.clip then
			local rolled = definition.legacy and (DevFlags[definition.legacy] and ", ROLLED BACK" or "") or ""
			if definition.pilot then
				rolled ..= DevFlags[definition.pilot] and ", PILOT ON" or ", pilot off"
			end
			table.insert(names, string.format("%d = %s (%.2fs, %d frames%s)", id, definition.clip.name, definition.clip.duration, definition.clip.frames, rolled))
		end
	end
	return string.format("clips %s | %s", Moves.useClips and "on" or "off", #names > 0 and table.concat(names, ", ") or "none loaded")
end

-- meteor | meteor old|new | meteor camera on|off: move 6 as the previous procedural move (the
-- rollback, DevFlags.meteorDunkLegacy; Shift+F8 flips it too) or the Meteor Dunk clip (the default), and
-- the clip's camera-only mode. For this session, on this client: the server and the payout do not
-- know or care.
local function meteorStatus(): string
	local clip = Moves.list[6] and Moves.list[6].clip
	local venues = {}
	for venue in clip and clip.cameras or {} do
		table.insert(venues, venue)
	end
	table.sort(venues)
	return string.format(
		"meteor dunk: %s | camera only %s | clip %s | cameras: %s | move 6 plays %s",
		DevFlags.meteorDunkLegacy and "OLD (rollback on)" or "new (default)",
		DevFlags.meteorCameraOnly and "on" or "off",
		clip and string.format("%s (%.2fs, %d frames)", clip.name, clip.duration, clip.frames) or "NOT LOADED",
		#venues > 0 and table.concat(venues, ", ") or "one for every venue",
		Moves.clipOf(6) and "the clip" or "the original"
	)
end

function commands.meteor(a, b)
	if a == "camera" then
		DevFlags.meteorCameraOnly = b == "on" or b == true
	elseif a ~= nil then
		DevFlags.meteorDunkLegacy = a == "old" or a == "legacy"
	end
	return meteorStatus()
end

-- tornado|galaxy|ascension [on|off|status] | ... camera on|off: moves 5, 7, 8 as their pilots (the
-- clips, DevFlags.<name>Pilot; F8 cycles them) or the procedural moves (the default), and each pilot's
-- camera-only mode (Moves.pilotCommand). For this session, on this client: the server does not know.
for _, entry in Moves.PILOTS do
	commands[entry.command] = function(a, b)
		return Moves.pilotCommand(entry.command, a, b)
	end
end

-- A line of text in the middle of the screen for two seconds (F8 says what it switched).
local function devNote(text: string)
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return
	end
	local old = playerGui:FindFirstChild("HussDevNote")
	if old then
		old:Destroy()
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "HussDevNote"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 200
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.3)
	label.Size = UDim2.fromOffset(640, 44)
	label.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
	label.BackgroundTransparency = 0.25
	label.BorderSizePixel = 0
	label.Font = Enum.Font.GothamBold
	label.TextSize = 24
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = text
	label.Parent = screen
	screen.Parent = playerGui
	task.delay(2, function()
		screen:Destroy()
	end)
end

-- shows | shows on | shows off: play moves from their choreography (ShowAnim), or the old way.
function commands.shows(mode)
	if mode ~= nil then
		Moves.useShows = not (mode == "off" or mode == false)
	end
	local names = {}
	for id, definition in Moves.list do
		if definition.show then
			table.insert(names, string.format("%d = %s (%.2fs)", id, tostring(definition.show.name), definition.show.length))
		end
	end
	return string.format("shows %s | %s", Moves.useShows and "on" or "off", #names > 0 and table.concat(names, ", ") or "none loaded")
end

-- style | style cross | style classic: which HUSS animation is used (see CharacterFX).
function commands.style(name)
	return CharacterFX.setHussStyle(tostring(name))
end

-- calm | calm on | calm off | calm auto: camera knocks and flashes as with Roblox's Reduce Motion
-- setting on, off, or following the player's own setting (the default).
function commands.calm(mode)
	if mode == "on" or mode == true then
		VFX.reducedMotion = true
	elseif mode == "off" or mode == false then
		VFX.reducedMotion = false
	elseif mode == "auto" then
		VFX.reducedMotion = nil
	end
	return "reduced motion: " .. (VFX.reducedMotion == nil and "following the player's Roblox setting" or tostring(VFX.reducedMotion))
end

-- freeze <seconds> | freeze off: hold every playing move at that moment, for screenshots.
function commands.freeze(seconds)
	CharacterFX.freezeTime = tonumber(seconds)
	return CharacterFX.freezeTime and string.format("frozen at %.3fs", CharacterFX.freezeTime) or "running"
end

-- Where every body part and the ball are during a move, in the move's own space (X right, Y up
-- from the floor, Z behind the performer). The same numbers tools/blender can print, so a clip in
-- the game can be compared with the clip in Blender.
function commands.pose()
	local rig = CharacterFX.getRig(localPlayer)
	if not rig or not rig.move then
		return "no move playing"
	end
	local ctx = rig.move.ctx
	local frame = CFrame.new(ctx.ground) * ctx.origin.Rotation
	local out = { hipHeight = rig.humanoid.HipHeight }
	local function put(name, position)
		local p = frame:PointToObjectSpace(position)
		out[name] = { math.round(p.X * 1000) / 1000, math.round(p.Y * 1000) / 1000, math.round(p.Z * 1000) / 1000 }
	end
	for _, part in rig.character:GetChildren() do
		if part:IsA("BasePart") then
			put(part.Name, part.Position)
		end
	end
	put("Ball", rig.ball.Position)
	return HttpService:JSONEncode(out)
end

function commands.where()
	local root = rootPart()
	if not root then
		return "no character"
	end
	local p = root.Position
	return string.format("%.1f, %.1f, %.1f | zone %s | inParty %s | inZone %s", p.X, p.Y, p.Z, tostring(WorldSpec.trainingZoneAt(p)), tostring(WorldSpec.inParty(p)), tostring(WorldSpec.inShowZone(p)))
end

-- Lays the HUD out as a touch device would ("on" / "off" / "auto").
function commands.touch(mode)
	if mode == "on" then
		Hud.forceTouch = true
	elseif mode == "off" then
		Hud.forceTouch = false
	else
		Hud.forceTouch = nil
	end
	Hud.refreshInputHints()
	return "touch layout " .. tostring(Hud.touchLayout)
end

-- Guide marker to a venue ("none" to stop), or the unlock card with "celebrate".
-- track <venue or zone id> [celebrate]
function commands.track(id, celebrate)
	local venue = Venues.get(id)
	if celebrate == "celebrate" and venue then
		VenueUI.celebrate(venue, TrainingZones.forVenue(venue.id))
		return "celebrating " .. venue.name
	end
	local target = venue or TrainingZones.get(id)
	VenueUI.track(target)
	return "tracking " .. tostring(target and target.name)
end

-- Scrolls whatever list is on screen: 0 = top, 1 = bottom.
function commands.scroll(fraction)
	local moved = 0
	for _, d in localPlayer.PlayerGui:GetDescendants() do
		if d:IsA("ScrollingFrame") and d.AbsoluteSize.Y > 0 then
			local shown = true
			local ancestor: Instance? = d
			while ancestor and ancestor:IsA("GuiObject") do
				if not ancestor.Visible then
					shown = false
					break
				end
				ancestor = ancestor.Parent
			end
			if shown then
				d.CanvasPosition = Vector2.new(0, math.max(0, d.AbsoluteCanvasSize.Y - d.AbsoluteWindowSize.Y) * (tonumber(fraction) or 1))
				moved += 1
			end
		end
	end
	return "scrolled " .. moved .. " list(s)"
end


-- ---- The UI lab ------------------------------------------------------------------------------------
-- The game itself is the UI lab: the server puts the profile in a preset state (server command
-- `scenario`), these commands frame the interface as a device and mark the moment to capture.
-- tools/uilab/ runs shot lists and turns the recording into stills. See the vault's UI Lab note.
--   device <phone|phoneSmall|tablet|laptop|desktop|console|off>   lay the UI out as that screen
--   look classic|glaze  the interface's look (UI Overhaul 2.0), switched live (F6 flips it too)
--   balls show|grid|select <n>|buy|celebrate|info   drive the Foil collection (Glaze's BALLS window)
--   art preview [on|off|status]   the collection art from the dev build's picture data (before upload)
--   overlay on|off      where Roblox's own controls sit (the captures cannot show them)
--   layout <split|shelf|inset|rail|dock|band>   switch the HUD arrangement (Layout.ARRANGEMENTS)
--   sizes <huss> <show> [pair] | sizes off   try other sizes for HUSS, SHOW OFF and the gap between
--   boosts on|off       every kind of boost at once (energy, power, server hype, a venue event), on
--                       this client only, to see the late game's top right; LOCK IN's comes from a scenario
--   guides on|off       outline the safe area, the regions and the groups, over a 40 px grid
--   overlaps            list (and mark in red) HUD pieces that overlap each other or Roblox's controls
--   stress on|off       an extra menu button, a long hint, a long toast (with `s power 9e20` for numbers)
--   states on|off       every state of SHOW OFF, HUSS, a menu button and a buy button, side by side
--   uisync              flash the corner square: "capture this"
--   results             the payout card with sample numbers
local Screen = require(script.Parent.UI.Screen)
local Results = require(script.Parent.UI.Results)
local Payout = require(script.Parent.UI.Payout)
local Actions = require(script.Parent.UI.Actions)
local Layout = require(script.Parent.UI.Layout)
local LabTheme = require(script.Parent.UI.Theme)
local GuiService = game:GetService("GuiService")

-- Where a HUD piece is on the screen. AbsolutePosition leaves out Roblox's top-bar inset even in
-- a ScreenGui that ignores it, so add it back to compare with the lab's own drawing.
local function onScreen(gui: GuiObject): Vector2
	return gui.AbsolutePosition + GuiService:GetGuiInset()
end

local labGui, labMask, labOverlay, labSync
local overlayOn = false
local overlayGhost = false -- `overlay ghost`: Roblox's controls drawn as they look, not as red zones

local function zone(parent, name: string, position: UDim2, size: UDim2, round: boolean?)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position = position
	frame.Size = size
	frame.BackgroundColor3 = Color3.fromRGB(255, 40, 80)
	frame.BackgroundTransparency = 0.72
	frame.BorderSizePixel = 0
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 40, 80)
	stroke.Thickness = 2
	stroke.Parent = frame
	if round then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = frame
	end
	frame.Parent = parent
	return frame
end

-- Roblox's own controls on the emulated device (or the real screen), in viewport pixels: the top
-- bar; the player list (desktop and console: the game has leaderstats); on touch screens the jump
-- button, the thumbstick and the notches. Sizes from Layout.ROBLOX.
local function robloxZones()
	local position, size, k = Screen.rect()
	local device = Screen.device
	local points = size / k
	local zones = {}
	local function add(name: string, x: number, y: number, w: number, h: number, round: boolean?)
		table.insert(zones, { name = name, position = position + Vector2.new(x, y) * k, size = Vector2.new(w, h) * k, round = round })
	end
	local bar = Layout.ROBLOX.topbar
	add("Topbar", bar.left, bar.top, bar.width, bar.height)
	local touch = device and device.touch
	if not touch then
		local list = Layout.ROBLOX.playerList
		if list.classes[Hud.layoutInfo().class] then
			add("PlayerList", points.X - list.width - 8, 8, list.width, list.height)
		end
	else
		local left, top, right, bottom = Layout.jumpRect(points)
		add("Jump", left, top, right - left, bottom - top, true)
		local small = math.min(points.X, points.Y) <= 500
		if small then
			add("Thumbstick", points.X * 0.04 + 10, points.Y - 130, 110, 110, true)
		else
			add("Thumbstick", 60, points.Y - 230, 160, 160, true)
		end
		local insets = device.insets
		if insets[1] > 0 then
			add("NotchLeft", 0, 0, insets[1], points.Y)
			add("NotchRight", points.X - insets[3], 0, insets[3], points.Y)
		end
		if insets[4] > 0 then
			add("HomeIndicator", 0, points.Y - insets[4], points.X, insets[4])
		end
	end
	return zones
end

-- Roblox's touch controls drawn as they look, for captures that judge a composition (`overlay ghost`): the top
-- bar's buttons in a dark pill, the thumbstick's ring at rest, the jump button with its arrow; translucent, at
-- the sizes measured in Studio's device emulator (Layout.ROBLOX). Stand-ins, not Roblox's own pictures.
local function ghost(parent: Instance, name: string, x: number, y: number, w: number, h: number, round: boolean?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position = UDim2.fromOffset(x, y)
	frame.Size = UDim2.fromOffset(w, h)
	frame.BackgroundColor3 = Color3.new(0, 0, 0)
	frame.BackgroundTransparency = 0.5
	frame.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = round and UDim.new(0.5, 0) or UDim.new(0, math.floor(h / 2))
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Transparency = 0.5
	stroke.Thickness = 2
	stroke.Parent = frame
	frame.Parent = parent
	return frame
end

local function drawGhosts(parent: Instance)
	local _, size, k = Screen.rect()
	local device = Screen.device
	if not device then
		return -- the real screen (Studio's own device emulator draws Roblox's controls itself)
	end
	local points = size / k
	local insets = device.insets
	local bar = Layout.ROBLOX.topbar
	local pill = ghost(parent, "GhostTopbar", (insets[1] + bar.left + 4) * k, (bar.top + 2) * k, (bar.width - 10) * k, (bar.height - 2) * k)
	for i = 0, 1 do
		local icon = ghost(pill, "Icon" .. i, (10 + i * 50) * k, 8 * k, 28 * k, 28 * k, true)
		icon.BackgroundColor3 = Color3.new(1, 1, 1)
		icon.BackgroundTransparency = 0.2
	end
	if not device.touch then
		return
	end
	local small = math.min(points.X, points.Y) <= 500
	local left, top, right, bottom = Layout.jumpRect(points)
	local jump = ghost(parent, "GhostJump", left * k, top * k, (right - left) * k, (bottom - top) * k, true)
	for _, side in { -1, 1 } do
		local arm = Instance.new("Frame")
		arm.Name = "Arrow"
		arm.AnchorPoint = Vector2.new(0.5, 0.5)
		arm.Size = UDim2.new(0.3, 0, 0, math.max(3, math.floor(6 * k)))
		arm.Position = UDim2.new(0.5 + side * 0.09, 0, 0.47, 0)
		arm.Rotation = side * 45
		arm.BackgroundColor3 = Color3.new(1, 1, 1)
		arm.BackgroundTransparency = 0.15
		arm.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = arm
		arm.Parent = jump
	end
	local rest = Layout.ROBLOX.thumb.rest
	local grow = small and 1 or 2
	local ringSize = rest.size * grow
	local ring = ghost(parent, "GhostThumbstick", (insets[1] + rest.left * grow) * k, (points.Y - rest.bottom * grow - ringSize) * k, ringSize * k, ringSize * k, true)
	ring.BackgroundTransparency = 0.72
	local knob = ghost(ring, "Knob", (ringSize / 2 - 18 * grow) * k, (ringSize / 2 - 18 * grow) * k, 36 * grow * k, 36 * grow * k, true)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.BackgroundTransparency = 0.55
end

local function layoutLab()
	if not labGui then
		return
	end
	local position, size, k = Screen.rect()
	local viewport = workspace.CurrentCamera.ViewportSize
	local bars = labMask:GetChildren()
	-- left, right, top, bottom
	bars[1].Position, bars[1].Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(position.X, viewport.Y)
	bars[2].Position, bars[2].Size = UDim2.fromOffset(position.X + size.X, 0), UDim2.fromOffset(viewport.X - position.X - size.X, viewport.Y)
	bars[3].Position, bars[3].Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(viewport.X, position.Y)
	bars[4].Position, bars[4].Size = UDim2.fromOffset(0, position.Y + size.Y), UDim2.fromOffset(viewport.X, viewport.Y - position.Y - size.Y)
	labOverlay:ClearAllChildren()
	labOverlay.Position = UDim2.fromOffset(position.X, position.Y)
	labOverlay.Size = UDim2.fromOffset(size.X, size.Y)
	labOverlay.Visible = overlayOn
	if not overlayOn then
		return
	end
	if overlayGhost then
		drawGhosts(labOverlay)
		return
	end
	for _, z in robloxZones() do
		zone(labOverlay, z.name, UDim2.fromOffset(z.position.X - position.X, z.position.Y - position.Y), UDim2.fromOffset(z.size.X, z.size.Y), z.round)
	end
end

local function ensureLab()
	if labGui then
		return
	end
	labGui = Instance.new("ScreenGui")
	labGui.Name = "UILab"
	labGui.IgnoreGuiInset = true
	labGui.ResetOnSpawn = false
	labGui.DisplayOrder = 1000
	labMask = Instance.new("Folder")
	labMask.Name = "Mask"
	labMask.Parent = labGui
	for i = 1, 4 do
		local bar = Instance.new("Frame")
		bar.Name = "Bar" .. i
		bar.BackgroundColor3 = Color3.new(0, 0, 0)
		bar.BorderSizePixel = 0
		bar.Parent = labMask
	end
	labOverlay = Instance.new("Frame")
	labOverlay.Name = "Overlay"
	labOverlay.BackgroundTransparency = 1
	labOverlay.Parent = labGui
	labSync = Instance.new("Frame")
	labSync.Name = "Sync"
	labSync.Size = UDim2.fromOffset(14, 14)
	labSync.BackgroundColor3 = Color3.new(1, 1, 1)
	labSync.BorderSizePixel = 0
	labSync.Visible = false
	labSync.ZIndex = 10
	labSync.Parent = labGui
	labGui.Parent = localPlayer.PlayerGui
	Screen.changed:Connect(layoutLab)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutLab)
end

function commands.device(name)
	ensureLab()
	local device = Screen.emulate(name ~= "off" and name or nil)
	layoutLab()
	local position, size, k = Screen.rect()
	return string.format("%s | rect %d %d %d %d | %.3f px per point", device and device.label or "real screen", position.X, position.Y, size.X, size.Y, k)
end

function commands.overlay(mode)
	ensureLab()
	overlayOn = mode == "on" or mode == "ghost" or mode == true
	overlayGhost = mode == "ghost"
	layoutLab()
	return "overlay " .. (overlayGhost and "ghost" or (overlayOn and "on" or "off"))
end

-- mobile [original|crest|rail|rail2|profile|default] [clean]: the phone design the Glaze HUD uses on a phone
-- (Layout.PHONE_DESIGNS; `default` is Layout.PHONE_DEFAULT). The HUD says LAB PHONE while it is not the default,
-- unless `clean` (a capture that labels its own pictures). Without arguments, which is in use and where things are.
function commands.mobile(name, option)
	if name ~= nil then
		if not Hud.setPhoneDesign(name ~= "default" and name or nil) then
			return "unknown phone design " .. tostring(name) .. " (original, crest, rail, rail2, profile, default)"
		end
	end
	Hud.labTagHidden = option == "clean"
	Hud.setPhoneDesign(Hud.phoneDesign)
	local info = Hud.layoutInfo()
	local energy = info.groups.energy:FindFirstChild("EnergyBar")
	local status = info.groups.status
	local f = math.floor
	-- The counter: in the module, or on its own (B Rail V2's, in the bottom right over UPGRADES).
	local counter = Hud.elements().power
	local alone = counter and counter:IsDescendantOf(info.groups.power)
	return string.format("phone design %s (lab %s, default %s) | class %s | status %s %s at %d,%d size %dx%d px | counter %s at %d,%d size %dx%d px | energy %s %dx%d design, readout %s | rail plate %s",
		tostring(info.phone), tostring(Hud.phoneDesign), Layout.PHONE_DEFAULT, info.class, tostring(info.statusForm), status.Parent and status.Parent.Name or "-",
		f(status.AbsolutePosition.X), f(status.AbsolutePosition.Y), f(status.AbsoluteSize.X), f(status.AbsoluteSize.Y),
		alone and "alone" or "in the module", counter and f(counter.AbsolutePosition.X) or 0, counter and f(counter.AbsolutePosition.Y) or 0, counter and f(counter.AbsoluteSize.X) or 0, counter and f(counter.AbsoluteSize.Y) or 0,
		energy and "bar" or "-", energy and f(energy.Size.X.Offset) or 0, energy and f(energy.Size.Y.Offset) or 0, tostring(info.readout), tostring(info.railWidth))
end

-- menu [shop|rewards|default]: which Glaze menu the HUD shows (Layout.GLAZE_MENUS): `shop` is what players get
-- (SHOP two cells wide, REWARDS one cell with its hanging tab), `rewards` the menu before 2026-11-30. Alone, it
-- says which is on and what each button's note reads. The HUD says LAB MENU while it is not the default.
function commands.menu(name)
	if name ~= nil then
		if not Hud.setGlazeMenu(name ~= "default" and name or nil) then
			return "unknown menu " .. tostring(name) .. " (shop, rewards, default)"
		end
		task.wait(0.1)
	end
	local info = Hud.layoutInfo()
	local parts = { string.format("glaze menu %s (default %s) | look %s | class %s", tostring(info.menu), Layout.GLAZE_MENU_DEFAULT, LabTheme.look, info.class) }
	for _, key in { "venues", "lockin", "shop", "settings", "rewards" } do
		local button = Hud.menuButton(key)
		if button then
			local note = button:FindFirstChild("Note")
			table.insert(parts, string.format("%s %dx%d%s", key, button.Size.X.Offset, button.Size.Y.Offset, (note and note.Visible) and (" note " .. string.format("%q", note.Label.Text)) or ""))
		end
	end
	return table.concat(parts, " | ")
end

-- power [top|side|default]: where the HUSS Power counter stands off a phone in the Glaze look
-- (Layout.POWER_PLACES): `top` is what players get, `side` the phone's arrangement on a desktop (the title alone
-- at the top centre, the counter above UPGRADES). Alone, it says where the counter and the module are and how
-- far the module's top is from the screen's (the bolt was cut there). The HUD says LAB POWER off the default.
function commands.power(name)
	if name ~= nil then
		if not Hud.setPowerPlace(name ~= "default" and name or nil) then
			return "unknown place " .. tostring(name) .. " (top, side, default)"
		end
		task.wait(0.15)
	end
	local info = Hud.layoutInfo()
	local status = info.groups.status
	local counter = Hud.elements().power
	local bolt = counter and counter:FindFirstChild("Glyph")
	local inset = game:GetService("GuiService"):GetGuiInset()
	local f = math.floor
	return string.format("power place %s (lab %s, default %s) | class %s | module %s at y %d, %dx%d px | counter %s at %d,%d %dx%d px | bolt top %s px from the screen's top",
		tostring(info.power or "top"), tostring(Hud.powerPlace), Layout.POWER_DEFAULT, info.class, tostring(info.statusForm),
		f(status.AbsolutePosition.Y + inset.Y), f(status.AbsoluteSize.X), f(status.AbsoluteSize.Y),
		(counter and counter:IsDescendantOf(info.groups.power)) and "alone" or "in the module",
		counter and f(counter.AbsolutePosition.X) or 0, counter and f(counter.AbsolutePosition.Y + inset.Y) or 0, counter and f(counter.AbsoluteSize.X) or 0, counter and f(counter.AbsoluteSize.Y) or 0,
		bolt and tostring(f(bolt.AbsolutePosition.Y + inset.Y)) or "-")
end

-- sale [test on|off|status]: the shop's sale presentation with stand-in prices, since nothing is for sale yet
-- (Store.luau; Config.Sale is off and empty until Andrew fills it in). `test on` gives every product a stand-in
-- id (as `glaze shop test on` does), a regular price (the price in Config) and, for about two in three of them,
-- a lower price "from Roblox", in a sale that ends in a little over two days: the sign, the flags, the struck
-- prices and the SHOP button's note then show as they would in a real one. The HUD says LAB SALE meanwhile.
-- Nothing is bought and no prompt opens. `off` puts everything back. Alone or `status`: what each item shows.
function commands.sale(action, value)
	local Store = require(script.Parent.UI.Store)
	local ShopWindow = require(script.Parent.UI.ShopWindow)
	if action == "test" then
		table.clear(Store.testIds)
		Store.testPrices = nil
		Store.testSale = nil
		ShopWindow.testPrompt = nil
		Hud.labNote = nil
		if value == "on" then
			local regular, prices = {}, {}
			local index = 0
			for g, list in { Config.Passes, Config.Products } do
				for i, entry in list do
					index += 1
					Store.testIds[entry.key] = g * 1000 + i
					regular[entry.key] = entry.price
					-- Two in three a quarter off (rounded to a 9); the third at its regular price: not on sale.
					prices[entry.key] = index % 3 == 0 and entry.price or math.max(1, math.floor(entry.price * 0.75 / 10) * 10 + 9)
				end
			end
			local clock = workspace:GetServerTimeNow()
			Store.testPrices = prices
			Store.testSale = { enabled = true, name = "LAUNCH SALE", note = "SALE!", starts = clock - 3600, ends = clock + 2 * 86400 + 4 * 3600, maxDays = 30, regular = regular }
			ShopWindow.testPrompt = function(key, id, isPass)
				print(string.format("[Lab] shop: %s %s (stand-in id %d) pressed: the Robux prompt would open here", isPass and "pass" or "product", key, id))
			end
			Hud.labNote = "LAB SALE · STAND-IN PRICES"
		end
		Store.changed:Fire()
		Store.refresh()
		Hud.refreshTags()
		task.wait(0.2)
	end
	return Store.info()
end

-- auto: what the HUD says about Auto HUSS (the tab on the energy bar, what it adds a second) and how many
-- automatic HUSSes it has shown since the client started (`server upgrade auto <level>` sets the upgrade).
local autoShown = 0
HussController.auto:Connect(function(_, count)
	autoShown += count
end)
function commands.auto()
	local text, rate = Hud.autoInfo()
	local derived = State.derived()
	return string.format("auto rate %s HUSS/s | adds %s energy/s | tab %s | shown %d automatic HUSSes | HUSS POP-UPS %s",
		derived and tostring(derived.autoRate) or "?", Format.number(rate), text and string.format("%q", text) or "hidden", autoShown, tostring(VFX.hussPopups))
end

-- hpop on|off: HUSS POP-UPS as the player's saved setting (SETTINGS; VFX.hussPopups).
function commands.hpop(mode)
	if mode == "on" or mode == "off" then
		Panels.action("setSetting", "popups", mode == "on")
		task.wait(0.4)
	end
	return "HUSS POP-UPS " .. (VFX.hussPopups and "on" or "off")
end

function commands.uisync()
	ensureLab()
	labSync.Visible = true
	task.delay(0.12, function()
		labSync.Visible = false
	end)
	return "sync"
end

-- look classic|glaze: switch the interface's look live (Theme.setLook); the HUD and an open window
-- build themselves again in it. Without an argument, says which look is in use.
function commands.look(name)
	if name ~= nil then
		if name ~= "classic" and name ~= "glaze" then
			return "unknown look " .. tostring(name) .. " (classic, glaze)"
		end
		LabTheme.setLook(name)
	end
	return string.format("look %s (classic, glaze) | glaze atlas %s | reduced motion %s", LabTheme.look, (require(script.Parent.UI.Icons).GLAZE ~= "" and "uploaded") or (require(script.Parent.UI.Icons).hasGlaze() and "not uploaded: the Studio preview stands in") or "not uploaded: classic icons stand in", tostring(require(script.Parent.UI.Motion).reduced()))
end

-- balls show|grid|select <n>|buy|celebrate|info: drive the Foil collection (the Glaze look's BALLS
-- window; `open balls` opens it). `buy` presses its big button as a click would (the real purchase);
-- `celebrate` plays the set-complete moment without a purchase, for a capture.
local BallCollection = require(script.Parent.UI.BallCollection)
function commands.balls(action, value)
	if not BallCollection.isOpen and action ~= "info" then
		return "the collection is not open (look glaze, then open balls)"
	end
	if action == "show" or action == "grid" then
		BallCollection.setView(action)
	elseif action == "select" then
		BallCollection.select(tonumber(value) or 1)
	elseif action == "buy" then
		task.spawn(BallCollection.press)
		return "pressed (see `balls info` in a moment)"
	elseif action == "celebrate" then
		BallCollection.celebrate()
	end
	return BallCollection.info()
end

-- foil delay <seconds>: every Foil window's request to the server (buy, equip, LOCK IN) waits that long
-- before it goes, to try what a slow server does (a press, a close and reopen, a second press).
function commands.foil(action, value)
	local Windows = require(script.Parent.UI.Windows)
	if action == "delay" then
		Windows.testDelay = math.max(0, tonumber(value) or 0)
	end
	return string.format("foil: request delay %.1f s | a request out: %s", Windows.testDelay, tostring(Windows.busy()))
end

-- art preview [on|force|off|status]: the collection art from the dev build's picture data (tools/ui/
-- art_preview.py writes it; DevArtPreview decodes it), shown through Art.override for the pictures
-- whose atlas is not uploaded yet. It loads by itself a few seconds into a Studio playtest when the
-- data is there and something is not uploaded. `force` shows every picture in the data, uploaded or
-- not: for art changed since its upload.
local DevArtPreview = require(script.Parent.DevArtPreview)
local MovesWindow = require(script.Parent.UI.MovesWindow)
local LockInWindow = require(script.Parent.UI.LockInWindow)
local function previewLoaded()
	BallCollection.refreshArt()
	MovesWindow.refreshArt()
	LockInWindow.refreshArt()
	-- The Glaze icons may have arrived (or gone): what the look draws is built again in it, at their sizes.
	if LabTheme.look == "glaze" then
		LabTheme.lookChanged:Fire("glaze")
	end
end
DevArtPreview.loaded.Event:Connect(previewLoaded)
function commands.art(action, mode)
	if action ~= "preview" then
		return "art preview [on|force|off|status]"
	end
	if mode == "on" or mode == "force" then
		if not DevArtPreview.available() then
			return "no preview data in this build: python tools/ui/art_preview.py, then the dev cycle"
		end
		local heap = collectgarbage("count")
		DevArtPreview.load(nil, mode == "force")
		while DevArtPreview.status == "loading" do
			task.wait(0.1)
		end
		return string.format("%s | Lua heap %.1f MB -> %.1f MB", DevArtPreview.status, heap / 1024, collectgarbage("count") / 1024)
	elseif mode == "off" then
		DevArtPreview.unload()
		previewLoaded()
	end
	return string.format("%s | data %s | Lua heap %.1f MB", DevArtPreview.status, DevArtPreview.available() and "present" or "absent", collectgarbage("count") / 1024)
end

-- moves select <n>|press|info: drive the Foil MOVES window (`open moves` opens it under Glaze); `press`
-- presses its big button as a click would (buy or equip, for real).
-- lockin press|info: the Foil LOCK IN window; `press` is ONE press (the first only arms TAP AGAIN!).
function commands.moves(action, value)
	if not MovesWindow.isOpen and action ~= "info" then
		return "the moves window is not open (look glaze, then open moves)"
	end
	if action == "select" then
		MovesWindow.select(tonumber(value) or 1)
	elseif action == "press" then
		task.spawn(MovesWindow.press)
		return "pressed"
	end
	return MovesWindow.info()
end

function commands.lockin(action, value)
	local LockInConfirm = require(script.Parent.UI.LockInConfirm)
	if action == "confirm" then
		-- Where the confirmation both looks share stands (LockInConfirm).
		return "confirm: " .. LockInConfirm.info()
	end
	if action == "double" then
		-- Two presses `value` ms apart on the LOCK IN button of whichever look is open (Kit.registry), as a
		-- fast double click would make them; what each did, and the LOCK IN level before and after.
		local press = Kit.registry.LockInButton
		if not press or Panels.current ~= "lockin" then
			return "open lockin first"
		end
		local before = State.get("rebirths") or 0
		local gap = (tonumber(value) or 60) / 1000
		local lines = {}
		task.spawn(press)
		table.insert(lines, "press 1: " .. LockInConfirm.info())
		task.wait(gap)
		task.spawn(press)
		table.insert(lines, string.format("press 2 (+%d ms): %s", math.floor(gap * 1000), LockInConfirm.info()))
		task.wait(1)
		table.insert(lines, string.format("after 1 s: %s | level %d -> %d", LockInConfirm.info(), before, State.get("rebirths") or 0))
		return table.concat(lines, "\n")
	end
	if not LockInWindow.isOpen and action ~= "info" then
		return "the lock in window is not open (look glaze, then open lockin)"
	end
	if action == "press" then
		task.spawn(LockInWindow.press)
		task.wait(0.2)
	end
	return LockInWindow.info()
end

-- titles [info]: the TITLES window (open it with `open titles`); what the HUD's title plate shows.
function commands.titles()
	local TitlesWindow = require(script.Parent.UI.TitlesWindow)
	local hud = Hud.elements().gui
	local status = hud and hud:FindFirstChild("StatusButton", true)
	local plate = status and status:FindFirstChild("Title")
	local plateText = "no title plate (classic look)"
	local nameLabel = plate and plate:FindFirstChild("Name")
	if nameLabel then
		local bar = plate:FindFirstChild("Bar")
		local nextLabel = bar and bar:FindFirstChild("Next")
		local percent = plate:FindFirstChild("Percent")
		plateText = string.format("plate: %s %s (%d) | %s | %s (%d)", nameLabel.Text, percent and percent.Text or "", nameLabel.TextSize, bar and string.format("bar %.2f", bar.Fill.Size.X.Scale) or "", nextLabel and nextLabel.ContentText or "", nextLabel and nextLabel.TextSize or 0)
	end
	return plateText .. "\nwindow: " .. TitlesWindow.info()
end

-- status: the HUD's Glaze pieces this pass made bigger: the energy bar and its tab, HUSS's state, every
-- menu bubble (shown, text, tone, size).
function commands.status()
	local elements = Hud.elements()
	local bar = elements.energyBar
	local parts = {}
	if bar then
		local caption = bar:FindFirstChild("Caption")
		local body = bar:FindFirstChild("Body")
		table.insert(parts, string.format("energy %dx%d | label %q %d | tab %s %d | glass %.2f", bar.Size.X.Offset, bar.Size.Y.Offset, bar.Label.ContentText, bar.Label.TextSize, caption and caption.Label.Text or "-", caption and caption.Label.TextSize or 0, body and body.GroupTransparency or -1))
	end
	local huss = elements.hussButton
	if huss then
		local scale = huss:FindFirstChild("KitScale")
		local tab = huss:FindFirstChild("Status")
		table.insert(parts, string.format("huss scale %.2f base %s | tab %s", scale and scale.Scale or 1, tostring(scale and scale:GetAttribute("Base")), tab and tab.Visible and tab.Label.Text or "-"))
	end
	local show = elements.showButton
	if show then
		local tab = show:FindFirstChild("Status")
		table.insert(parts, string.format("show tab %s (%d)", tab and tab.Visible and tab.Label.Text or "-", tab and tab.Label.TextSize or 0))
	end
	local dots = {}
	for _, item in elements.gui:GetDescendants() do
		if item.Name == "Dot" and item:IsA("Frame") and item.Parent and string.sub(item.Parent.Name, 1, 5) == "Menu_" then
			table.insert(dots, string.format("%s:%s%s %s %d", string.sub(item.Parent.Name, 6), item.Visible and "on" or "off", item.Visible and ("[" .. item.Label.Text .. "]") or "", tostring(item:GetAttribute("Tone")), item.Size.X.Offset))
		end
	end
	table.sort(dots)
	table.insert(parts, "dots " .. table.concat(dots, ", "))
	local rewards = require(script.Parent.UI.Rewards).claims()
	table.insert(parts, string.format("claims gifts %d drills %d daily %d", rewards.gifts, rewards.drills, rewards.daily))
	return table.concat(parts, "\n")
end

-- glaze info|tab <daily|drills|gifts>|shop test on|off|amount <1|10|max>: drive the Glaze everyday
-- windows (Upgrades, Shop, Settings, Rewards, Venues; `open upgrades|venues`, `open more <tab>`).
-- `shop test on` shows every shop product as on sale with a stand-in id and records a press instead of
-- opening the Robux prompt (nothing is bought, no prompt opens); `off` puts the real ids back.
local GlazeScreen = require(script.Parent.UI.GlazeScreen)
function commands.glaze(action, value, extra)
	if action == "tab" then
		require(script.Parent.UI.RewardsWindow).select(tostring(value))
		task.wait(0.1)
	elseif action == "fake" then
		-- `glaze fake venue|zone [n]` adds n stand-in copies of the last venue or zone on this client only
		-- (to see a longer row); `glaze fake off` takes them away. Nothing is sent to the server.
		for _, list in { Venues.list, TrainingZones.list } do
			for i = #list, 1, -1 do
				if list[i].labFake then
					table.remove(list, i)
				end
			end
		end
		local list = value == "venue" and Venues.list or (value == "zone" and TrainingZones.list or nil)
		if list then
			for n = 1, math.clamp(tonumber(extra) or 1, 1, 4) do
				local copy = table.clone(list[#list])
				copy.labFake = true
				copy.id = "labfake" .. n
				copy.name = "TEST " .. (value == "venue" and "VENUE " or "ZONE ") .. n
				copy.order = #list + 1
				table.insert(list, copy)
			end
		end
		GlazeScreen.rebuild()
	elseif action == "shop" and value == "test" then
		local ShopWindow = require(script.Parent.UI.ShopWindow)
		table.clear(ShopWindow.testIds)
		ShopWindow.testPrompt = nil
		if extra == "on" then
			local Config = require(ReplicatedStorage.Shared.Config)
			for index, entry in Config.Passes do
				ShopWindow.testIds[entry.key] = 1000 + index
			end
			for index, entry in Config.Products do
				ShopWindow.testIds[entry.key] = 2000 + index
			end
			ShopWindow.testPrompt = function(key, id, isPass)
				print(string.format("[Lab] shop: %s %s (stand-in id %d) pressed: the Robux prompt would open here", isPass and "pass" or "product", key, id))
			end
		end
		GlazeScreen.rebuild()
	end
	return GlazeScreen.info()
end

function commands.layout(name)
	if name then
		Hud.setArrangement(name)
	end
	local info = Hud.layoutInfo()
	local known = {}
	for key in Layout.ARRANGEMENTS do
		table.insert(known, key)
	end
	table.sort(known)
	return string.format("arrangement %s on %s (known: %s)", info.arrangement, info.class, table.concat(known, ", "))
end

-- sizes <huss> <show> [pair]: try other sizes for the two actions (design pixels).
-- sizes key=value ...: any size token (Layout.DEFAULTS), a pair as WxH: `sizes navCell=96x84 navText=16`.
-- `sizes off` goes back to the arrangement's own. Prints the sizes in use.
function commands.sizes(hussSize, showSize, pair, ...)
	if hussSize == "off" or hussSize == nil then
		Hud.setSizes(nil)
	elseif string.find(tostring(hussSize), "=") then
		local overrides = {}
		for _, item in { hussSize, showSize, pair, ... } do
			local key, value = string.match(tostring(item), "^(%w+)=(.+)$")
			if key then
				local w, h = string.match(value, "^(%d+)x(%d+)$")
				overrides[key] = w and Vector2.new(tonumber(w), tonumber(h)) or tonumber(value) or value
			end
		end
		Hud.setSizes(overrides)
	else
		Hud.setSizes({ huss = tonumber(hussSize), show = tonumber(showSize) or math.floor(tonumber(hussSize) * 0.78), pair = tonumber(pair) })
	end
	local t = Hud.layoutInfo().tokens
	return string.format("%s on %s: huss %d, show %d, pair %d, nav %s (icon %d, text %d, gap %d), tile %s (icon %d, text %d, gap %d), energy %s (text %d), tray %d, badge %d", Hud.layoutInfo().arrangement, Hud.layoutInfo().class, t.huss, t.show, t.pair, tostring(t.navCell), t.navIcon, t.navText, t.navGap, tostring(t.tile), t.tileIcon, t.tileText, t.progGap, tostring(t.energy), t.energyText, t.trayHeight, t.badge)
end

-- gap <region> <px>|off: try another space between the groups in a region (BottomRight: between
-- the progression stack and the actions it stands on); `gap off` goes back to the arrangement's.
function commands.gap(region, value)
	if region == "off" or region == nil then
		Hud.gapOverrides = nil
	else
		local overrides = Hud.gapOverrides or {}
		overrides[region] = tonumber(value)
		Hud.gapOverrides = next(overrides) and overrides or nil
	end
	if Hud.refreshInputHints then
		Hud.refreshInputHints()
	end
	local info = Hud.layoutInfo()
	local list = {}
	for name, frame in info.regions do
		if frame.AbsoluteSize.X > 2 then
			table.insert(list, string.format("%s %d", name, frame.UIListLayout.Padding.Offset))
		end
	end
	table.sort(list)
	return string.format("%s on %s, gaps: %s", info.arrangement, info.class, table.concat(list, ", "))
end

-- boosts on|some|off: every kind of boost at once, two of them, or none, on this client only (the
-- server's next word about boosts or events replaces it). For the late game's top right without
-- playing to it. LOCK IN's multiplier comes with the scenario (it is the player's rebirths).
function commands.boosts(mode)
	local function put(key, value)
		local old = State.data[key]
		State.data[key] = value
		State.changed(key):Fire(value, old, false)
	end
	if mode == "off" then
		put("boosts", {})
		put("server", {})
		return "boosts off (this client)"
	end
	local now = os.time()
	local serverNow = workspace:GetServerTimeNow()
	if mode == "some" then
		put("boosts", { energy = now + 4 * 60 + 10 })
		put("server", { hypeUntil = serverNow + 9 * 60 + 5 })
		return "boosts some: energy, hype (this client)"
	end
	put("boosts", { energy = now + 4 * 60 + 10, power = now + 11 * 60 + 42 })
	local Venues = require(game:GetService("ReplicatedStorage").Shared.Venues)
	local last = Venues.list[#Venues.list]
	put("server", { hypeUntil = serverNow + 9 * 60 + 5, events = { [last.id] = serverNow + 2 * 60 + 30 } })
	return "boosts on: energy, power, hype, " .. last.name .. " (this client; LOCK IN's comes with the scenario)"
end

-- Is a HUD piece on screen (itself and every ancestor visible)?
local function shown(gui: Instance): boolean
	local node = gui
	while node and not node:IsA("LayerCollector") do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		end
		node = node.Parent
	end
	return node ~= nil and (node :: LayerCollector).Enabled
end

local function outline(parent: Instance, name: string, position: Vector2, size: Vector2, color: Color3, thickness: number, label: string?, fill: number?)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position = UDim2.fromOffset(position.X, position.Y)
	frame.Size = UDim2.fromOffset(size.X, size.Y)
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = fill or 1
	frame.BorderSizePixel = 0
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = frame
	if label then
		local tag = Instance.new("TextLabel")
		tag.Size = UDim2.fromOffset(0, 14)
		tag.AutomaticSize = Enum.AutomaticSize.X
		tag.Position = UDim2.fromOffset(0, -14)
		tag.BackgroundColor3 = color
		tag.BorderSizePixel = 0
		tag.Font = Enum.Font.GothamBold
		tag.TextSize = 11
		tag.TextColor3 = Color3.new(0, 0, 0)
		tag.Text = " " .. label .. " "
		tag.Parent = frame
	end
	frame.Parent = parent
	return frame
end

-- guides on|off: the composition's skeleton. Green: the safe area less the margin. Cyan: each
-- region that holds something. Yellow: each group. Faint lines: a 40 px grid in design pixels.
local guidesFolder, guidesLoop
function commands.guides(mode)
	ensureLab()
	if guidesFolder then
		guidesFolder:Destroy()
		guidesFolder = nil
	end
	guidesLoop = nil
	if mode == "off" then
		return "guides off"
	end
	guidesFolder = Instance.new("Folder")
	guidesFolder.Name = "Guides"
	guidesFolder.Parent = labGui
	local token = {}
	guidesLoop = token
	local function draw()
		guidesFolder:ClearAllChildren()
		local info = Hud.layoutInfo()
		local hud = Hud.elements().hud
		local padding = hud:FindFirstChildOfClass("UIPadding")
		local step = 40 * info.scale * select(3, Screen.rect())
		local inner = onScreen(hud) + Vector2.new(padding.PaddingLeft.Offset, padding.PaddingTop.Offset) * info.scale * select(3, Screen.rect())
		local innerSize = hud.AbsoluteSize - Vector2.new(padding.PaddingLeft.Offset + padding.PaddingRight.Offset, padding.PaddingTop.Offset + padding.PaddingBottom.Offset) * info.scale * select(3, Screen.rect())
		for x = inner.X, inner.X + innerSize.X, step do
			outline(guidesFolder, "GridX", Vector2.new(x, inner.Y), Vector2.new(1, innerSize.Y), Color3.new(1, 1, 1), 0, nil, 0.88)
		end
		for y = inner.Y, inner.Y + innerSize.Y, step do
			outline(guidesFolder, "GridY", Vector2.new(inner.X, y), Vector2.new(innerSize.X, 1), Color3.new(1, 1, 1), 0, nil, 0.88)
		end
		outline(guidesFolder, "Safe", inner, innerSize, Color3.fromRGB(90, 255, 120), 2, "SAFE AREA - MARGIN")
		for name, region in info.regions do
			if region.AbsoluteSize.X > 2 and shown(region) then
				outline(guidesFolder, "Region", onScreen(region), region.AbsoluteSize, Color3.fromRGB(60, 220, 255), 2, name)
			end
		end
		for name, group in info.groups do
			if group.AbsoluteSize.X > 2 and shown(group) and group.Parent and group.Parent:IsA("Frame") then
				outline(guidesFolder, "Group", onScreen(group), group.AbsoluteSize, Color3.fromRGB(255, 220, 60), 1, name)
			end
		end
	end
	draw()
	task.spawn(function()
		while guidesLoop == token do
			task.wait(0.5)
			if guidesLoop == token and guidesFolder then
				draw()
			end
		end
	end)
	return "guides on (" .. Hud.layoutInfo().arrangement .. ", " .. Hud.layoutInfo().class .. ")"
end

-- overlaps: every visible piece of the HUD (the direct contents of each group, the menu buttons
-- one by one) against every other and against Roblox's controls. Overlaps are listed and marked.
local overlapFolder
function commands.overlaps()
	ensureLab()
	-- A device or layout switch lays out on the next frames: measure after them.
	for _ = 1, 3 do
		RunService.RenderStepped:Wait()
	end
	if overlapFolder then
		overlapFolder:Destroy()
	end
	overlapFolder = Instance.new("Folder")
	overlapFolder.Name = "Overlaps"
	overlapFolder.Parent = labGui
	local items = {}
	local seen = {}
	local function add(name: string, gui: GuiObject)
		if seen[gui] then
			return
		end
		seen[gui] = true
		if gui:IsA("GuiObject") and shown(gui) and gui.AbsoluteSize.X > 2 and gui.AbsoluteSize.Y > 2 then
			table.insert(items, { name = name, position = onScreen(gui), size = gui.AbsoluteSize, group = name:match("^(%w+)") })
		end
	end
	-- Containers (the menu's groups and grid, the action rows, a group placed inside another) are
	-- opened up to what they hold; inside them, empty spacers are not pieces.
	local function walk(groupName: string, node: Instance, depth: number)
		for _, child in node:GetChildren() do
			if child:IsA("GuiObject") then
				local inner = child:FindFirstChildOfClass("UIListLayout") or child:FindFirstChildOfClass("UIGridLayout")
				if inner and not child:IsA("GuiButton") and depth < 4 then
					walk(groupName, child, depth + 1)
				elseif depth == 0 or child:IsA("GuiButton") or child.BackgroundTransparency < 1 then
					add(groupName .. "." .. child.Name, child)
				end
			end
		end
	end
	for groupName, group in Hud.layoutInfo().groups do
		walk(groupName, group, 0)
	end
	for _, z in robloxZones() do
		table.insert(items, { name = "ROBLOX." .. z.name, position = z.position, size = z.size, group = "ROBLOX" })
	end
	local found = {}
	for i = 1, #items do
		for j = i + 1, #items do
			local a, b = items[i], items[j]
			if not (a.group == "ROBLOX" and b.group == "ROBLOX") then
				local x1 = math.max(a.position.X, b.position.X)
				local y1 = math.max(a.position.Y, b.position.Y)
				local x2 = math.min(a.position.X + a.size.X, b.position.X + b.size.X)
				local y2 = math.min(a.position.Y + a.size.Y, b.position.Y + b.size.Y)
				if x2 - x1 > 2 and y2 - y1 > 2 then
					table.insert(found, string.format("%s x %s (%dx%d)", a.name, b.name, x2 - x1, y2 - y1))
					outline(overlapFolder, "Overlap", Vector2.new(x1, y1), Vector2.new(x2 - x1, y2 - y1), Color3.fromRGB(255, 40, 60), 2, nil, 0.55)
				end
			end
		end
	end
	task.delay(8, function()
		if overlapFolder and overlapFolder.Parent then
			overlapFolder:Destroy()
		end
	end)
	-- The right edge: the room left between the top right (goal, boosts) and the bottom right.
	local info = Hud.layoutInfo()
	local top, bottom = info.regions.TopRight, info.regions.BottomRight
	local edge = ""
	if top.AbsoluteSize.Y > 1 and bottom.AbsoluteSize.Y > 1 then
		local k = info.scale * select(3, Screen.rect())
		edge = string.format(" | right edge: %d px between top and bottom", math.floor((bottom.AbsolutePosition.Y - top.AbsolutePosition.Y - top.AbsoluteSize.Y) / k))
	end
	return (#found == 0 and string.format("no overlaps among %d pieces", #items) or (#found .. " overlaps: " .. table.concat(found, "; "))) .. edge
end

-- skippill show|hide|check: the SKIP pill (CinematicSkip) as a cinematic shows it, without a show-off
-- (`show` puts the letterbox up too, for a capture; `hide` takes both down), and `check`: its rectangle
-- and its touch target against HUSS, SHOW OFF and Roblox's controls (jump, thumbstick, home indicator)
-- on the current device. HUSS and SHOW OFF are hidden in a cinematic, but the thumb and the pointer
-- rest on them as one starts.
function commands.skippill(mode)
	local CinematicSkip = require(script.Parent.UI.CinematicSkip)
	if mode == "show" then
		Hud.setCinematic(true, nil)
		CinematicSkip.show(nil, true)
		task.wait(0.35)
	elseif mode == "hide" then
		CinematicSkip.hide()
		Hud.setCinematic(false)
		return "pill hidden"
	end
	CinematicSkip.layout()
	for _ = 1, 3 do
		RunService.RenderStepped:Wait()
	end
	local rects = CinematicSkip.rects()
	if not rects then
		return "no pill"
	end
	local others = {}
	local elements = Hud.elements()
	for name, gui in { HUSS = elements.hussButton, SHOWOFF = elements.showButton } do
		if gui then
			table.insert(others, { name = name, position = onScreen(gui), size = gui.AbsoluteSize })
		end
	end
	for _, z in robloxZones() do
		table.insert(others, { name = "ROBLOX." .. z.name, position = z.position, size = z.size })
	end
	local function clash(a, b): string?
		local x1 = math.max(a.position.X, b.position.X)
		local y1 = math.max(a.position.Y, b.position.Y)
		local x2 = math.min(a.position.X + a.size.X, b.position.X + b.size.X)
		local y2 = math.min(a.position.Y + a.size.Y, b.position.Y + b.size.Y)
		if x2 - x1 > 0 and y2 - y1 > 0 then
			return string.format("%dx%d", math.floor(x2 - x1), math.floor(y2 - y1))
		end
		return nil
	end
	local found, nearest = {}, math.huge
	for _, other in others do
		for _, which in { "pill", "target" } do
			local overlap = clash(rects[which], other)
			if overlap then
				table.insert(found, which .. " x " .. other.name .. " (" .. overlap .. ")")
			end
		end
		-- The gap, in screen pixels, between the touch target and this piece (0 when they touch).
		local a, b = rects.target, other
		local dx = math.max(0, math.max(a.position.X - (b.position.X + b.size.X), b.position.X - (a.position.X + a.size.X)))
		local dy = math.max(0, math.max(a.position.Y - (b.position.Y + b.size.Y), b.position.Y - (a.position.Y + a.size.Y)))
		nearest = math.min(nearest, math.sqrt(dx * dx + dy * dy))
	end
	local _, _, k = Screen.rect()
	local scale = Hud.layoutInfo().scale
	local f = math.floor
	return string.format("%s | look %s | mode %s | showing %s | pill %d,%d %dx%d px | target %d,%d %dx%d px = %.0fx%.0f points | %s | nearest other piece %.0f px",
		Hud.layoutInfo().class, LabTheme.look, rects.mode, tostring(rects.showing),
		f(rects.pill.position.X), f(rects.pill.position.Y), f(rects.pill.size.X), f(rects.pill.size.Y),
		f(rects.target.position.X), f(rects.target.position.Y), f(rects.target.size.X), f(rects.target.size.Y),
		rects.target.size.X / k, rects.target.size.Y / k,
		#found == 0 and "no overlaps" or (#found .. " overlaps: " .. table.concat(found, "; ")), nearest) .. string.format(" | scale %.3f", scale)
end

-- stress on|off: what the layout must survive. A seventh menu button joins the last group.
function commands.stress(mode)
	if mode == "off" then
		Hud.removeMenuButton("events")
		Hud.setHint(nil)
		return "stress off"
	end
	if not Hud.menuButton("events") then
		Hud.addMenuButton({ name = "events", icon = "star", label = "EVENTS", group = 3 })
	end
	Hud.setHint("SPEND YOUR HUSS POWER ON AN UPGRADE, THEN COME BACK AND SHOW OFF AGAIN")
	Hud.toast("A long note to see how a toast copes with a whole sentence of words", "good")
	return "stress on (numbers: s power 9e20)"
end

-- states on|off: the action buttons and the shop's buttons in every state, on one screen.
local statesGui, statesLoop
function commands.states(mode)
	if statesGui then
		statesGui:Destroy()
		statesGui = nil
	end
	if statesLoop then
		statesLoop:Disconnect()
		statesLoop = nil
	end
	if mode == "off" then
		return "states off"
	end
	statesGui = Instance.new("ScreenGui")
	statesGui.Name = "UILabStates"
	statesGui.IgnoreGuiInset = true
	statesGui.DisplayOrder = 900
	statesGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(24, 18, 52)
	back.BorderSizePixel = 0
	back.Parent = statesGui
	local root = Instance.new("Frame")
	root.Name = "Sheet"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(1280, 720)
	root.Parent = back
	local fit = Instance.new("UIScale")
	fit.Parent = root
	local function place()
		local position, size = Screen.rect()
		local s = math.min(size.X / 1280, size.Y / 720)
		fit.Scale = s
		root.Position = UDim2.fromOffset(position.X + (size.X - 1280 * s) / 2, position.Y + (size.Y - 720 * s) / 2)
	end
	place()
	local function caption(text: string, x: number, y: number)
		Kit.label({ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, Text = text, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Parent = root })
	end
	caption("SHOW OFF  ·  away (charging, ready to go)  ·  charging  ·  ready  ·  full send  ·  stage closed", 40, 24)
	local controllers = {}
	local specs = {
		{ "away", 0.45, "45%", "navy" },
		{ "away", 1, "GO TO A STAGE", "pink" },
		{ "charging", 0.62, "62%", "navy" },
		{ "ready", 1, "+18.4K", "green" },
		{ "ready", 1, "+36.9K", "gold" },
		{ "closed", 0, "GUEST LIST", "red" },
	}
	for index, spec in specs do
		local c = Actions.showOff({ Name = "StateShowOff" .. index, Size = 112, Parent = root })
		c.button.Position = UDim2.fromOffset(60 + (index - 1) * 196, 84)
		c.set("hidden", 0)
		c.set(spec[1], spec[2], spec[3], spec[4])
		c.setKey(index == 4 and "E" or nil)
		table.insert(controllers, c)
	end
	caption("HUSS  ·  idle (key cap)  ·  pressed  ·  third HUSS (ring)  ·  tank full", 40, 250)
	local hussStates = {}
	for index = 1, 4 do
		local h = Actions.huss({ Name = "StateHuss" .. index, Size = 124, Parent = root })
		h.button.Position = UDim2.fromOffset(60 + (index - 1) * 220, 312)
		hussStates[index] = h
	end
	hussStates[1].setKey("F")
	hussStates[2].press(true)
	hussStates[4].full(true)
	caption("MENU  ·  button  ·  something waiting  ·  BUY  ·  affordable  ·  too dear  ·  locked  ·  TABS  ·  chosen  ·  not", 40, 500)
	local function menuButton(x: number, dot: boolean)
		local b = Kit.chunky({ Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(x, 548), Color = "blue", Icon = "upgrades", IconLayout = "top", IconSize = 36, Text = "UPGRADES", TextSize = 11, TextScaled = true, Radius = 16, Lip = 5, StrokeThickness = 3, Parent = root })
		b.Label.Size = UDim2.new(1, -6, 0, 14)
		b.Label.TextWrapped = false
		if dot then
			Kit.dot({ Size = 20, Position = UDim2.new(1, -3, 0, 3), ZIndex = 8, Parent = b })
		end
	end
	menuButton(60, false)
	menuButton(136, true)
	local function buy(x: number, text: string, color: string, icon: string, enabled: boolean)
		local b = Kit.chunky({ Size = UDim2.fromOffset(150, 56), Position = UDim2.fromOffset(x, 548), Color = color, Icon = icon, IconSize = 34, Text = text, TextSize = 22, Radius = 14, Lip = 6, Parent = root })
		Kit.setChunky(b, { Enabled = enabled })
	end
	buy(240, "1.2K", "green", "power", true)
	buy(406, "5.7B", "green", "power", false)
	buy(572, "5.7B", "grey", "locked", false)
	local function tabButton(x: number, chosen: boolean)
		Kit.chunky({ Size = UDim2.fromOffset(150, 48), Position = UDim2.fromOffset(x, 552), Color = chosen and "orange" or "navy", Icon = "timer", IconSize = 32, Text = "DAILY", TextSize = 16, Radius = 14, Lip = 5, StrokeThickness = 3, Parent = root })
	end
	tabButton(760, true)
	tabButton(926, false)
	statesGui.Parent = localPlayer.PlayerGui
	local beat = 0
	local clock = 0
	statesLoop = RunService.RenderStepped:Connect(function(dt)
		for _, c in controllers do
			c.update(dt)
		end
		clock += dt
		if clock > 0.9 then
			clock = 0
			beat = beat % 3 + 1
			hussStates[3].tapped(3)
		end
	end)
	Screen.changed:Connect(place)
	return "states on"
end

-- gallery on|off: every component in every colour and state, every icon, the type: the design
-- system on one screen, built by the same Kit the game uses.
local galleryGui
function commands.gallery(mode)
	if galleryGui then
		galleryGui:Destroy()
		galleryGui = nil
	end
	if mode == "off" or mode == false then
		return "gallery off"
	end
	local Kit = require(script.Parent.UI.Kit)
	local Theme = require(script.Parent.UI.Theme)
	local Icons = require(script.Parent.UI.Icons)
	galleryGui = Instance.new("ScreenGui")
	galleryGui.Name = "UILabGallery"
	galleryGui.IgnoreGuiInset = true
	galleryGui.ResetOnSpawn = false
	galleryGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	galleryGui.DisplayOrder = 900
	local back = Kit.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(24, 22, 44), Parent = galleryGui })
	Kit.gradient(back, Color3.fromRGB(44, 40, 86), Color3.fromRGB(16, 14, 34), 90)
	local root = Kit.frame({ Size = UDim2.fromOffset(1280, 720), Parent = back })
	local scale = Instance.new("UIScale")
	scale.Parent = root
	local function fit()
		local v = workspace.CurrentCamera.ViewportSize
		local k = math.min(v.X / 1280, v.Y / 720)
		scale.Scale = k
		root.Position = UDim2.fromOffset((v.X - 1280 * k) / 2, (v.Y - 720 * k) / 2)
	end
	fit()
	local function caption(text, x, y)
		Kit.label({ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(400, 20), Font = Theme.fontBodyHeavy, Text = text, TextSize = 13, TextColor3 = Color3.fromRGB(200, 210, 255), TextXAlignment = Enum.TextXAlignment.Left, Parent = root })
	end
	-- Type.
	caption("TYPE  ·  display (Luckiest Guy), UI (Fredoka One), body (Montserrat Bold)", 24, 12)
	local title = Kit.label({ Position = UDim2.fromOffset(24, 30), Size = UDim2.fromOffset(520, 70), Font = Theme.fontDisplay, Text = "HUSS HUSS HUSS", TextSize = 64, TextXAlignment = Enum.TextXAlignment.Left, Parent = root })
	local fill = Instance.new("UIGradient")
	fill.Rotation = 90
	fill.Color = ColorSequence.new(Color3.new(1, 1, 1), Theme.colors.power)
	fill.Parent = title
	Kit.label({ Position = UDim2.fromOffset(560, 40), Size = UDim2.fromOffset(200, 50), Text = "2.4M", TextSize = 46, TextXAlignment = Enum.TextXAlignment.Left, Parent = root })
	Kit.label({ Position = UDim2.fromOffset(700, 48), Size = UDim2.fromOffset(560, 40), Font = Theme.fontBody, Text = "Sentences stay in a plain, heavy sans so they read small.", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Parent = root })
	-- Buttons, one per colour, and the disabled state.
	caption("CHUNKY BUTTONS  ·  one construction, one colour per meaning", 24, 110)
	local palettes = { { "green", "upgrades", "BUY" }, { "orange", "ball", "BALLS" }, { "purple", "moves", "EQUIP" }, { "pink", "venues", "SHOW OFF" }, { "red", "lockin", "LOCK IN" }, { "gold", "rewards", "CLAIM" }, { "blue", "check", "IN HAND" }, { "cyan", "energy", "ENERGY" }, { "navy", "gear", "TAB" } }
	for i, entry in palettes do
		Kit.chunky({ Position = UDim2.fromOffset(24 + (i - 1) * 136, 132), Size = UDim2.fromOffset(128, 56), Color = entry[1], Icon = entry[2], IconSize = 34, Text = entry[3], TextSize = 17, Parent = root })
	end
	Kit.setChunky(Kit.chunky({ Position = UDim2.fromOffset(24 + 9 * 136, 132), Size = UDim2.fromOffset(128, 56), Icon = "locked", IconSize = 34, Text = "13.2M", TextSize = 17, Parent = root }), { Enabled = false })
	for i, entry in { { "green", "upgrades", "UPGRADES" }, { "orange", "ball", "BALLS" }, { "purple", "moves", "MOVES" }, { "pink", "venues", "VENUES" }, { "red", "lockin", "LOCK IN" }, { "gold", "rewards", "REWARDS" } } do
		Kit.chunky({ Position = UDim2.fromOffset(24 + (i - 1) * 98, 204), Size = UDim2.fromOffset(88, 96), Color = entry[1], Icon = entry[2], IconLayout = "top", IconSize = 64, Text = entry[3], TextSize = 14, Radius = 20, Lip = 7, Parent = root })
	end
	Kit.chunky({ Position = UDim2.fromOffset(630, 196), Size = UDim2.fromOffset(150, 158), Color = "orange", Font = Theme.fontDisplay, Text = "HUSS!", TextSize = 46, Sub = "TAP / HOLD", SubSize = 11, SubOffset = 16, Radius = 75, Lip = 8, StrokeThickness = 5, Parent = root })
	Kit.chunky({ Position = UDim2.fromOffset(800, 230), Size = UDim2.fromOffset(268, 96), Color = "pink", Font = Theme.fontDisplay, Text = "SHOW OFF!", TextSize = 34, TextScaled = true, Icon = "venues", IconSize = 70, Sub = "+18.4K POWER  ·  27 PARTYGOERS", SubSize = 12, Radius = 24, Lip = 8, StrokeThickness = 5, Parent = root })
	-- Cards in their four tones.
	caption("ITEM CARDS  ·  cream, owned, equipped, locked", 24, 318)
	for i, entry in { { "cream", "lungs", "pink" }, { "owned", "battery", "blue" }, { "equipped", "auto", "purple" }, { "locked", "aura", "gold" } } do
		local face = Kit.item({ Position = UDim2.fromOffset(24 + (i - 1) * 196, 340), Size = UDim2.fromOffset(184, 104), Tone = entry[1], Parent = root })
		Kit.tile({ Position = UDim2.fromOffset(10, 10), Size = 76, Color = entry[3], Icon = entry[2], Parent = face })
		Kit.text({ Position = UDim2.fromOffset(94, 14), Size = UDim2.fromOffset(84, 22), Font = Theme.fontDisplay, Text = string.upper(entry[1]), TextSize = 17, TextColor3 = Theme.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = face })
		Kit.text({ Position = UDim2.fromOffset(94, 40), Size = UDim2.fromOffset(84, 40), Font = Theme.fontBody, Text = "A line of description.", TextSize = 12, TextWrapped = true, TextColor3 = Theme.textSoft, TextXAlignment = Enum.TextXAlignment.Left, Parent = face })
	end
	-- Chips, pills, dots, meters.
	caption("CHIPS, PILLS, METERS", 820, 318)
	local chips = { { "gold", "power", "x2 POWER", "11:42" }, { "cyan", "energy", "x2 ENERGY", "4:10" }, { "red", "lockin", "x6", "LOCK IN" }, { "pink", "megaphone", "SERVER HYPE x2", nil } }
	for i, entry in chips do
		local chip = Kit.chip({ Icon = entry[2], Text = entry[3], Note = entry[4], Color = entry[1], TextSize = 16, Height = 32, Parent = root })
		chip.Position = UDim2.fromOffset(840 + ((i - 1) % 2) * 210, 346 + math.floor((i - 1) / 2) * 44)
	end
	for i, entry in { { "cyan", 0.62, "128K / 264K", "energy" }, { "gold", 1, "FULL!  GO SHOW OFF  >>", "energy" }, { "red", 0.4, "16M / 75B", "power" } } do
		local meter = Kit.meter({ Position = UDim2.fromOffset(880, 438 + (i - 1) * 50), Size = UDim2.fromOffset(370, 36), Color = entry[1], Icon = entry[4], IconSize = 64, TextSize = 17, Parent = root })
		meter.set(entry[2], entry[3])
	end
	-- Every icon.
	caption("ICONS  ·  " .. tostring(#(function() local t = {} for k in Icons.rects do if string.sub(k, 1, 3) ~= "fx_" then table.insert(t, k) end end return t end)()) .. " in one atlas", 24, 458)
	local names = {}
	for name in Icons.rects do
		if string.sub(name, 1, 3) ~= "fx_" then
			table.insert(names, name)
		end
	end
	table.sort(names)
	for i, name in names do
		local x, y = 24 + ((i - 1) % 20) * 41, 480 + math.floor((i - 1) / 20) * 41
		Kit.icon(name, { Position = UDim2.fromOffset(x, y), Size = 40, Parent = root })
	end
	-- The effect sprites.
	caption("EFFECT SPRITES  ·  rays and glow, tinted", 880, 600)
	local glow = Kit.icon("fx_glow", { Position = UDim2.fromOffset(960, 668), Size = 110, AnchorPoint = Vector2.new(0.5, 0.5), Color = Theme.colors.energy, Parent = root })
	glow.ImageTransparency = 0.2
	local rays = Kit.icon("fx_rays", { Position = UDim2.fromOffset(1120, 668), Size = 120, AnchorPoint = Vector2.new(0.5, 0.5), Color = Theme.colors.power, Parent = root })
	rays.ImageTransparency = 0.3
	Kit.icon("trophy", { Position = UDim2.fromOffset(1120, 668), Size = 64, AnchorPoint = Vector2.new(0.5, 0.5), Parent = root })
	galleryGui.Parent = localPlayer.PlayerGui
	return "gallery on"
end

-- The payout card after a show-off, with sample numbers.
function commands.results(moveId)
	local id = math.clamp(math.floor(tonumber(moveId) or State.get("move") or 1), 1, #Config.Moves)
	local venue = Venues.list[1]
	local move = Config.Moves[id]
	Results.show({
		venue = venue.id, spent = 1840, base = 1840, conversion = 1.4, movePower = move.power, inspired = 27, npcCount = 42, rehyped = 3,
		crowdMult = 2.08, fullMult = 1.25, powerMult = 1.6, chainMult = 1, townBonus = 1, venueMult = venue.powerMult, payout = 18420, firstShow = false,
	}, { move = id, venue = venue.id, inspired = 27 })
	return "results card"
end

-- popups on|show|off: records everything that takes the screen while you play (banners, cards,
-- hints, toasts, rank-ups on the rank pill), each payout's presentation and why (CARD <milestone>
-- or light), and each time the tank fills; `popups show` prints the record since `on`. For finding
-- the source of an unwanted popup in a run of real play.
local popupLog, popupOriginals, popupEnergy = nil, nil, nil
function commands.popups(mode)
	if mode == "show" then
		if not popupLog then
			return "not recording (popups on)"
		end
		return #popupLog == 0 and "nothing yet" or table.concat(popupLog, " ;; ")
	end
	if popupOriginals then
		for target, fields in popupOriginals do
			for key, original in fields do
				target[key] = original
			end
		end
		popupOriginals = nil
	end
	if popupEnergy then
		popupEnergy:Disconnect()
		popupEnergy = nil
	end
	if mode == "off" then
		popupLog = nil
		return "popups off"
	end
	popupLog = {}
	popupOriginals = {}
	local started = os.clock()
	local function note(text)
		table.insert(popupLog, string.format("%.1fs %s", os.clock() - started, text))
	end
	local function wrap(target, key, describe)
		popupOriginals[target] = popupOriginals[target] or {}
		local original = target[key]
		popupOriginals[target][key] = original
		target[key] = function(...)
			local text = describe(...)
			if text then
				note(text)
			end
			return original(...)
		end
	end
	local lastHint = nil
	wrap(Hud, "banner", function(title, subtitle)
		return "BANNER " .. title .. (subtitle and (" / " .. subtitle) or "")
	end)
	wrap(Hud, "toast", function(text, tone)
		if tone and string.sub(tone, 1, 6) == "later:" then
			return nil
		end
		return "toast " .. text
	end)
	wrap(Hud, "rankUp", function(name)
		return "rank pill " .. name
	end)
	wrap(Hud, "setHint", function(text)
		if text ~= lastHint then
			lastHint = text
			return "hint " .. tostring(text)
		end
		return nil
	end)
	wrap(Results, "show", function(result, info)
		local milestone = Results.milestone(result, info)
		local how = milestone and ("CARD " .. milestone.kind) or (Results.mode == "card" and "CARD (card mode)" or ("light " .. Payout.style))
		return string.format("payout +%s %s", Format.number(result.payout), how)
	end)
	wrap(Onboarding, "note", function(text) return "tutorial " .. text end) -- the tutorial's phases, words, arrivals
	wrap(VenueUI, "celebrate", function(venue)
		return "CARD venue unlock " .. venue.name
	end)
	local wasFull = false
	popupEnergy = State.changed("energy"):Connect(function(energy)
		local derived = State.derived()
		local full = derived ~= nil and energy >= derived.capacity * 0.999
		if full and not wasFull then
			note("tank full (bar cue)")
		end
		wasFull = full
	end)
	return "recording popups"
end

-- tutorial status|skip|howto|rects|again|rejoin|guide|check|motion|reduce on|off|stall <s>: the first-time tutorial
-- (UI/Onboarding.lab).
function commands.tutorial(action, a, b)
	return Onboarding.lab(action, a, b)
end

-- reward [fly|ticker|stamp|card]: how an ordinary show-off pays out (card: the payout card after
-- every show-off, as before this pass; kept as the fallback). Prints the one in use.
-- reward play [ordinary|full|record|debut|lockin|first]: that payout with sample numbers (an
-- ordinary one has the numbers of Andrew's screenshot of 2026-11-24), the HUSS Power counter held
-- back and counted up as a real payout's is.
function commands.reward(a, b)
	if a == "play" then
		local kind = b or "ordinary"
		local venue = (kind == "debut" or kind == "lockin") and (Venues.list[2] or Venues.list[1]) or Venues.list[1]
		local payout = kind == "record" and 1.04e6 or 181
		local result = {
			venue = venue.id, spent = 102, base = 102, conversion = 1, movePower = 1, inspired = 7, npcCount = 42, rehyped = 7,
			crowdMult = 1.31, fullMult = kind == "full" and 1.25 or 1, powerMult = 2, chainMult = 1,
			townBonus = kind == "lockin" and Config.TOWN_BONUS or 1, venueMult = venue.powerMult, payout = payout,
			firstShow = kind == "first", firstHere = kind == "debut", bestBefore = kind == "record" and 9.2e5 or payout * 2,
		}
		Hud.holdPower((State.get("power") or 0) - payout)
		Results.show(result, { move = 1, venue = venue.id, inspired = 7 })
		local milestone = Results.milestone(result)
		return string.format("%s payout +%d: %s", kind, payout, milestone and ("milestone " .. milestone.kind) or (Results.mode == "card" and "card (fallback)" or Payout.style))
	end
	if a == "card" then
		Results.mode = "card"
	elseif a and Payout.STYLES[a] then
		Results.mode = "light"
		Payout.style = a
	elseif a then
		return "styles: fly, ticker, stamp, card"
	end
	return "reward: " .. (Results.mode == "card" and "card after every show-off" or Payout.style)
end

-- The HUSS's sound and look (HussFeel, Audio, SoundBank) -----------------------------------------------
-- What played and when, while `run` runs: taps, bounces (BOUNCE is the third beat's), cues, voices.
local function timeline(run)
	local events = {}
	local start = os.clock()
	local function add(text)
		table.insert(events, string.format("%.3f %s", os.clock() - start, text))
	end
	local tapped = HussController.tapped:Connect(function(_, _, beat)
		add("tap" .. beat)
	end)
	local bounced = CharacterFX.bounced:Connect(function(player, _, big)
		if player == localPlayer then
			add(big and "BOUNCE" or "bounce")
		end
	end)
	local oldTrace = Audio.trace
	Audio.trace = function(kind, name)
		add(kind .. ":" .. name)
	end
	-- A recorded word also says when its beat will land (beat:<name>), to set against the bounces.
	Audio.sayLog = function(name, beatClock)
		table.insert(events, string.format("%.3f beat:%s", beatClock - start, name))
	end
	local ok, err = pcall(run)
	task.wait(0.6)
	tapped:Disconnect()
	bounced:Disconnect()
	Audio.trace = oldTrace
	Audio.sayLog = nil
	if not ok then
		table.insert(events, "error: " .. tostring(err))
	end
	table.sort(events, function(x, y)
		return (tonumber(string.match(x, "^(%S+)")) or 0) < (tonumber(string.match(y, "^(%S+)")) or 0)
	end)
	return events
end

-- A timeline in short: each tap's beat number, H1/H2/H3 for each word said, "/" for a pause.
local function compact(events): string
	local out, last = {}, nil
	for _, line in events do
		local t, kind = string.match(line, "^(%S+) (%S+)$")
		t = tonumber(t)
		if t and kind then
			local beat = string.match(kind, "^tap(%d)$")
			local word = string.match(kind, "^voice:huss(%d)$")
			if beat or word then
				if last and t - last > 0.4 then
					table.insert(out, "/")
				end
				last = t
				table.insert(out, beat or ("H" .. word))
			end
		end
	end
	return table.concat(out, " ")
end

-- Each cycle of three in a timeline: V (all three words said), - (breath only), or the words said
-- ("3": the big one only).
local function cyclesOf(events): string
	local out, current = {}, nil
	local function close()
		if current then
			local said = table.concat(current)
			table.insert(out, said == "123" and "V" or (said == "" and "-" or said))
		end
	end
	for _, line in events do
		local kind = string.match(line, "^%S+ (%S+)$")
		if kind == "tap1" then
			close()
			current = {}
		elseif current and kind then
			local word = string.match(kind, "^voice:huss(%d)$")
			if word then
				table.insert(current, word)
			end
		end
	end
	close()
	return table.concat(out, " ")
end

-- How each word's beat sat against its ball: for every beat:huss event, the nearest bounce.
local function beatsVsBounces(events): string
	local bounces, beats = {}, {}
	for _, line in events do
		local t, kind = string.match(line, "^(%S+) (%S+)$")
		t = tonumber(t)
		if kind == "bounce" or kind == "BOUNCE" then
			table.insert(bounces, t)
		elseif kind and string.find(kind, "^beat:huss") then
			table.insert(beats, t)
		end
	end
	local offsets = {}
	for _, b in beats do
		local best = nil
		for _, c in bounces do
			if not best or math.abs(c - b) < math.abs(best - b) then
				best = c
			end
		end
		if best then
			table.insert(offsets, (b - best) * 1000)
		end
	end
	if #offsets == 0 then
		return "no words"
	end
	table.sort(offsets)
	return string.format("%d words: beat vs bounce %+.0f to %+.0f ms (median %+.0f)", #offsets, offsets[1], offsets[#offsets], offsets[math.ceil(#offsets / 2)])
end

-- Rising edges in a level track: a frame louder than `floor` and well above the frame before,
-- at least `gap` seconds after the last one. Also the peak that follows each, within `window`.
local function onsets(samples, index: number, floor: number, gap: number, window: number)
	local found = {}
	local last = -math.huge
	for i = 2, #samples do
		local t, level, before = samples[i][1], samples[i][index], samples[i - 1][index]
		if level > floor and level > before * 1.8 + floor * 0.25 and t - last > gap then
			last = t
			local peakT, peak = t, level
			for j = i, #samples do
				if samples[j][1] - t > window then
					break
				end
				if samples[j][index] > peak then
					peakT, peak = samples[j][1], samples[j][index]
				end
			end
			table.insert(found, { t = t, peak = peakT })
		end
	end
	return found
end

local function nearest(list, t: number, within: number)
	local best = nil
	for _, item in list do
		if math.abs(item.t - t) <= within and (not best or math.abs(item.t - t) < math.abs(best.t - t)) then
			best = item
		end
	end
	return best
end

local function stats(values): string
	if #values == 0 then
		return "none"
	end
	local sum, low, high = 0, math.huge, -math.huge
	for _, v in values do
		sum += v
		low = math.min(low, v)
		high = math.max(high, v)
	end
	return string.format("n=%d mean %+.0f ms (%+.0f..%+.0f)", #values, sum / #values * 1000, low * 1000, high * 1000)
end

--   fx                            what is set, and how the voices loaded
--   fx mode new|classic           the new HUSS, or the one from before this pass (HussController.classicSound)
--   fx voice build|off|beat3|all  when the word is said
--   fx actor <1-11>               which of Roblox's voices says it
--   fx drive <0-1>|auto           pin the momentum, or let play move it
--   fx huss [n] [gap]             n rehearsed HUSSes (they earn nothing): what played, and when
--   fx sustain [s] [rate]         hold HUSS for s seconds: how the momentum built, what played how often
--   fx sync [n] [gap]             n HUSSes, measured: when the ball and the voice are heard, from the bounce
--   fx cue <name> [volume]        one cue; fx say <voice> [count]: one voice (count: people, for the chant)
function commands.fx(a, b, c, d, e)
	if a == nil then
		return string.format(
			"mode %s | voice %s, words %s, lands %+d ms | chant %s | drive %.2f%s | %s",
			HussFeel.mode, HussFeel.voice, HussFeel.voiceMode, math.floor(HussFeel.syncOffset * 1000 + 0.5),
			ShowFeel.chantVoice, HussFeel.drive, HussFeel.driveOverride and " (pinned)" or "", Audio.describeVoices()
		)
	elseif a == "mode" then
		return "mode " .. HussFeel.setMode(b)
	elseif a == "voice" then
		-- fx voice recorded|off|tts: the take, the breath alone, or the old text-to-speech
		if b == "recorded" or b == "off" or b == "tts" then
			HussFeel.voice = b
			if b == "tts" then
				Audio.loadTts()
			end
		end
		return "voice " .. HussFeel.voice
	elseif a == "when" then
		-- fx when build|every|big: which HUSSes say their word
		if b == "build" or b == "every" or b == "big" then
			HussFeel.voiceMode = b
		end
		return "words " .. HussFeel.voiceMode
	elseif a == "nudge" then
		-- fx nudge <ms>: the word lands this long after the ball (negative: before it)
		HussFeel.syncOffset = (tonumber(b) or 0) / 1000
		return string.format("the word lands %+d ms from the ball", math.floor(HussFeel.syncOffset * 1000 + 0.5))
	elseif a == "take" then
		-- fx take: the recording as it was given, whole
		local words = Audio.recorded.player.words
		return tostring(Audio.say("player", { start = 0, beat = words[1].beat, stop = words[3].stop + 0.06 }, {
			volume = SoundBank.recorded.player.volume, trace = "take",
		}))
	elseif a == "word" then
		-- fx word 1|2|3: one word of the take, now
		local n = math.clamp(tonumber(b) or 3, 1, 3)
		return tostring(Audio.say("player", Audio.recorded.player.words[n], { volume = SoundBank.recorded.player.volume, trace = "huss" .. n }))
	elseif a == "levels" then
		-- fx levels: how loud the ball and each word of the take come out, alone, and a crowd voice at
		-- full volume: the loudest PlaybackLoudness over each sound times its Volume (as heard on the
		-- bus, before distance).
		local function peak(play, read)
			-- The loudest of three plays: frames are sampled, and a short sound can fall between them.
			local best = 0
			for _ = 1, 3 do
				play()
				local start = os.clock()
				while os.clock() - start < 0.45 do
					best = math.max(best, read())
					RunService.RenderStepped:Wait()
				end
				task.wait(0.15)
			end
			return best
		end
		local ball = peak(function()
			Audio.cue("ball", { volume = 0.85 })
		end, function()
			return select(3, Audio.levels())
		end)
		local words = {}
		for n = 1, 3 do
			table.insert(words, string.format("%.0f", peak(function()
				Audio.say("player", Audio.recorded.player.words[n], { volume = SoundBank.recorded.player.volume })
			end, function()
				return select(3, Audio.speaking("player"))
			end)))
		end
		local lead = Audio.crowdVoice("lead")
		local seat = lead and peak(function()
			Audio.say("seat1", lead.words[3], { volume = SoundBank.recorded.crowd.volume })
		end, function()
			return select(3, Audio.speaking("seat1"))
		end) or 0
		return string.format("ball %.0f | the take's words %s | a crowd voice (word 3, full volume) %.0f", ball, table.concat(words, "/"), seat)
	elseif a == "mash" then
		-- fx mash [seconds] [taps a second]: tapping faster than holding does
		local seconds, rate = tonumber(b) or 4, tonumber(c) or 9
		local events = timeline(function()
			local start = os.clock()
			while os.clock() - start < seconds do
				HussController.rehearse()
				task.wait(1 / rate)
			end
		end)
		return compact(events) .. " | " .. beatsVsBounces(events)
	elseif a == "interrupt" then
		-- fx interrupt: held 1.6 s, a 0.7 s pause (the rhythm carries on), 1.6 s, a 1.6 s pause (it
		-- starts again from the first beat), 1.6 s
		local events = timeline(function()
			local function hold(seconds)
				local start = os.clock()
				while os.clock() - start < seconds do
					HussController.rehearse()
					task.wait(1 / Config.HOLD_REPEAT_RATE)
				end
			end
			hold(1.6)
			task.wait(0.7)
			hold(1.6)
			task.wait(1.6)
			hold(1.6)
		end)
		return compact(events) .. " | " .. beatsVsBounces(events)
	elseif a == "version" then
		-- fx version clear|new|previous: the crowd's sound now, the last pass, or before it
		if b == "clear" or b == "new" or b == "previous" then
			ShowFeel.reactions = b
		end
		return "crowd version " .. ShowFeel.reactions
	elseif a == "ensemble" then
		-- fx ensemble 6|8|10|12: how many voices the clear chant has at most
		if tonumber(b) then
			ShowFeel.ensembleSize = math.clamp(math.floor(tonumber(b)), 1, #SoundBank.recorded.crowd.ensemble)
		end
		local names = {}
		for _, person in ShowFeel.lineUp() do
			table.insert(names, person.voice .. (person.core and "*" or ""))
		end
		return string.format("ensemble %d asked, %d available (* core): %s", ShowFeel.ensembleSize, #names, table.concat(names, " "))
	elseif a == "chance" then
		-- fx chance 0|1|2|always: how likely the expressive extras are (Moments.scale)
		if b == "always" then
			Moments.scale = math.huge
		elseif tonumber(b) then
			Moments.scale = tonumber(b)
		end
		Moments.reset()
		return "chance x" .. (Moments.scale == math.huge and "always" or tostring(Moments.scale))
	elseif a == "moment" then
		-- fx moment <name>: roll one of SoundBank.moments now, at the venue you are at
		return tostring(CrowdReact.moment(tostring(b), (Hud.venue and Hud.venue.id) or "party")) .. " | " .. table.concat(Moments.log, " ; ")
	elseif a == "dice" then
		-- fx dice <moment> [count] [seconds apart] [hype]: a dry run of the dice, no sound
		local tally = Moments.simulate(tostring(b), tonumber(c) or 200, tonumber(d) or 4, { hype = tonumber(e) or 0.5, fraction = 0.5 })
		local parts = {}
		for key, n in tally do
			table.insert(parts, string.format("%s %d", key, n))
		end
		table.sort(parts)
		return table.concat(parts, ", ")
	elseif a == "duck" then
		-- fx duck on|off: the celebration and the music stepping back under chant words
		if b == "on" or b == "off" then
			Audio.wordDuck.enabled = b == "on"
		end
		return "duck under words " .. tostring(Audio.wordDuck.enabled)
	elseif a == "venue" then
		-- fx venue                               both venues' music and the soundscape, a line each
		-- fx venue mode new|previous             this pass or the soundscape before it
		-- fx venue track <venue> <key>           a venue's track (MusicBank keys)
		-- fx venue break <venue> <fraction>      a breakdown as if that much of the crowd turned
		-- fx venue style auto|filter|cut|echo|lowpass
		-- fx venue stop|resume <venue>           the record stopping (a whole crowd) and back
		-- fx venue lock <venue> on|off           the lock-in track
		-- fx venue meter <venue>                 levels and bands: the room, sent outside, heard
		-- fx venue trace <venue> [s]; fx venue breaktrace <venue> <fraction> [s]
		-- fx venue tempo on|off                  OVERTIME's track at the chant's tempo
		-- fx venue ambience on|off; fx venue court on|off (the lonely loop)
		if b == "mode" then
			VenueMusic.setMode(tostring(c))
		elseif b == "track" then
			VenueMusic.setTrack(tostring(c), tostring(d))
		elseif b == "break" then
			return VenueMusic.labBreakdown(tostring(c), tonumber(d) or 0.5)
		elseif b == "style" then
			VenueMusic.forceStyle = (c ~= "auto" and c) or nil
		elseif b == "stop" then
			VenueMusic.stop(tostring(c), 0.9)
		elseif b == "resume" then
			VenueMusic.resume(tostring(c))
		elseif b == "lock" then
			VenueMusic.setLocked(tostring(c), d == "on")
		elseif b == "meter" then
			return VenueMusic.meter(c or "overtime")
		elseif b == "audition" then
			-- fx venue audition <venue> <key>: what a lab track button does (a preview, heard anywhere)
			return VenueMusic.auditionTrack(tostring(c), tostring(d))
		elseif b == "endpreview" then
			VenueMusic.endAudition()
		elseif b == "clicktest" then
			-- fx venue clicktest <venue> <key,key,...>: each as a lab click (a preview), then what plays:
			-- the live deck's asset, playing or not, its position moving, its volume, how many decks
			-- play and sound, the room's level, and the other venue (at most five keys: the dev link
			-- gives up on answers after about 20 s)
			local venueId = tostring(c)
			local otherId = venueId == "party" and "overtime" or "party"
			local rows = {}
			for index, key in string.split(tostring(d), ",") do
				if index > 5 then
					break
				end
				VenueMusic.auditionTrack(venueId, key)
				task.wait(1.3)
				local first = VenueMusic.nowPlaying(venueId)
				local peak = 0
				local started = os.clock()
				while os.clock() - started < 0.6 do
					peak = math.max(peak, VenueMusic.nowPlaying(venueId).rms)
					RunService.Heartbeat:Wait()
				end
				local now = VenueMusic.nowPlaying(venueId)
				local other = VenueMusic.nowPlaying(otherId)
				table.insert(rows, string.format(
					"%s -> asset %s (%s), %s, pos %.2f→%.2f, fader %.2f level %.2f heard %.2f, decks playing %d sounding %d, room rms peak %.3f%s | %s level %.2f%s",
					key, now.asset:match("%d+$") or "-", tostring(MusicBank.tracks[key] and MusicBank.tracks[key].id),
					now.playing and "playing" or "NOT PLAYING", first.position, now.position,
					now.fader, now.level, now.effective, now.decksPlaying, now.sounding, peak,
					now.failed and (" FAILED: " .. now.failed) or "",
					otherId, other.level, other.idle and " (resting)" or ""
				))
			end
			return table.concat(rows, " || ")
		elseif b == "now" then
			-- fx venue now: what each venue's live deck plays, and every deck's state
			local lines = {}
			for _, venueId in { "overtime", "party" } do
				local now = VenueMusic.nowPlaying(venueId)
				table.insert(lines, string.format(
					"%s%s: %s %d %s%s pos %.1f fader %.2f level %.2f room %.2f heard %.2f sounding %d%s",
					VenueMusic.audition == venueId and "PREVIEW " or "", venueId, tostring(now.key), now.id,
					now.ready and "ready" or "loading", now.playing and " playing" or "", now.position,
					now.fader, now.level, now.room, now.effective, now.sounding, now.idle and " idle" or ""
				))
			end
			return table.concat(lines, " || ")
		elseif b == "walk" then
			-- fx venue walk club|clubOut|alley|party: walks you that way (then `fx venue trace`)
			task.spawn(labWalk, tostring(c))
			return "walking " .. tostring(c)
		elseif b == "trace" then
			-- fx venue trace <venue> [seconds]: the chain, a row every 0.4 s (at most 15 s)
			return VenueMusic.trace(c or "overtime", math.min(tonumber(d) or 8, 15))
		elseif b == "breaktrace" then
			-- fx venue breaktrace <venue> <fraction> [seconds]: a breakdown, traced from its start
			VenueMusic.labBreakdown(c or "overtime", tonumber(d) or 0.5)
			return VenueMusic.trace(c or "overtime", math.min(tonumber(e) or 10, 15))
		elseif b == "tempo" then
			VenueMusic.tempoLock = c == "on"
			VenueMusic.retime()
		elseif b == "ambience" then
			Soundscape.enabled = c ~= "off"
		elseif b == "court" then
			VenueMusic.courtMusic = c == "on"
		end
		local levels = {}
		for name, level in Soundscape.levels do
			table.insert(levels, string.format("%s %.2f", name, level))
		end
		table.sort(levels)
		return string.format(
			"%s | %s | %s | soundscape %s, ambience %s: %s; %s; last %s | dj: %s%s",
			VenueMusic.mode, VenueMusic.describe("party"), VenueMusic.describe("overtime"),
			VenueMusic.mode, tostring(Soundscape.enabled), table.concat(levels, ", "), Soundscape.where, Soundscape.last,
			table.concat(VenueMusic.log, " ; "),
			next(VenueMusic.failed) and (" | FAILED: " .. table.concat((function()
				local list = {}
				for _, why in VenueMusic.failed do
					table.insert(list, why)
				end
				return list
			end)(), "; ")) or ""
		)
	elseif a == "mask" then
		-- fx mask [seconds] [venue]: is the chant heard over the rest when its words land? For each
		-- word: the chant's level against the celebration's (cheers, call-outs, the bed) and the
		-- music's, as they reach the camera (PlaybackLoudness x Volume x group volume x an inverse
		-- fall-off by distance), in the word's 170 ms; and the same between words.
		local seconds, venueId = tonumber(b) or 8, c or (Hud.venue and Hud.venue.id) or "party"
		local beats = {}
		local hooked = ShowFeel.onChantBeat
		ShowFeel.onChantBeat = function(v, word, at, ...)
			table.insert(beats, os.clock() + at)
			if hooked then
				hooked(v, word, at, ...)
			end
		end
		local cheerGroup, crowdGroup = Audio.soundGroup("Cheer"), Audio.soundGroup("Crowd")
		local musicPart = workspace:FindFirstChild(venueId .. "MusicEmitter", true)
		local music = musicPart and musicPart:FindFirstChildOfClass("Sound")
		local camera = workspace.CurrentCamera
		local function heard(sound: Sound): number
			local at = sound.Parent and sound.Parent:IsA("Attachment") and sound.Parent.WorldPosition
				or (sound.Parent and sound.Parent:IsA("BasePart") and sound.Parent.Position) or nil
			local g = 1
			if at then
				local d = (camera.CFrame.Position - at).Magnitude
				g = d <= sound.RollOffMinDistance and 1 or (d >= sound.RollOffMaxDistance and 0 or sound.RollOffMinDistance / d)
			end
			return sound.PlaybackLoudness * sound.Volume * g * (sound.SoundGroup and sound.SoundGroup.Volume or 1)
		end
		local chantSounds, cheerSounds = {}, {}
		local function gather()
			table.clear(chantSounds)
			table.clear(cheerSounds)
			for _, root in { game:GetService("SoundService"), workspace:FindFirstChild("ClientFX") } do
				for _, d in (root and root:GetDescendants() or {}) do
					if d:IsA("Sound") then
						if d.SoundGroup == cheerGroup then
							table.insert(cheerSounds, d)
						elseif d.SoundGroup == crowdGroup and d.Parent and string.find(d.Parent.Name, "^seat") then
							table.insert(chantSounds, d)
						end
					end
				end
			end
		end
		gather()
		local samples = {}
		local start = os.clock()
		while os.clock() - start < seconds do
			local chantP, cheerP = 0, 0
			for _, s in chantSounds do
				if s.IsPlaying then
					chantP += heard(s) ^ 2
				end
			end
			for _, s in cheerSounds do
				if s.IsPlaying then
					cheerP += heard(s) ^ 2
				end
			end
			-- The venue's music: the new chain's meters when it plays the venue, else the old Sound.
			local musicHeard = VenueMusic.owns(venueId) and VenueMusic.heard(venueId) or (music and heard(music) or 0)
			table.insert(samples, { os.clock(), math.sqrt(chantP), math.sqrt(cheerP), musicHeard })
			if #samples % 30 == 0 then
				gather()
			end
			RunService.RenderStepped:Wait()
		end
		ShowFeel.onChantBeat = hooked
		local function db(x, y)
			return 20 * math.log10(math.max(x, 1e-3) / math.max(y, 1e-3))
		end
		local overCheer, overMusic, gapCheer = {}, {}, {}
		for _, beat in beats do
			local chant, cheer, mus, gap = 0, 0, 0, 0
			for _, s in samples do
				if s[1] >= beat - 0.02 and s[1] <= beat + 0.15 then
					chant, cheer, mus = math.max(chant, s[2]), math.max(cheer, s[3]), math.max(mus, s[4])
				elseif s[1] > beat + 0.2 and s[1] < beat + 0.38 then
					gap = math.max(gap, s[3])
				end
			end
			if chant > 0 then
				table.insert(overCheer, db(chant, cheer))
				table.insert(overMusic, db(chant, mus))
				table.insert(gapCheer, gap)
			end
		end
		local function median(list)
			if #list == 0 then
				return 0
			end
			table.sort(list)
			return list[math.ceil(#list / 2)]
		end
		return string.format(
			"%d words | chant over celebration: median %+.1f dB (worst %+.1f) | chant over music: median %+.1f dB | celebration between words: median %.0f | duck %s, version %s",
			#overCheer, median(overCheer), #overCheer > 0 and overCheer[1] or 0, median(overMusic), median(gapCheer),
			tostring(Audio.wordDuck.enabled), ShowFeel.reactions
		)
	elseif a == "react" then
		-- fx react new|previous: the audience pass or the chant as it was; fx react cheers|confetti|joins
		-- on|off: one of its layers
		if b == "new" or b == "previous" then
			ShowFeel.reactions = b
		elseif b == "cheers" or b == "confetti" or b == "joins" then
			CrowdReact[b] = c ~= "off"
		end
		return string.format(
			"reactions %s | cheers %s, confetti %s, joins %s | last: %s",
			ShowFeel.reactions, tostring(CrowdReact.cheers), tostring(CrowdReact.confetti), tostring(CrowdReact.joins), CrowdReact.last
		)
	elseif a == "pop" then
		-- fx pop small|half|most|whole|fill|ovation [venue]: a reaction without its cause
		return CrowdReact.pop(tostring(b), c or (Hud.venue and Hud.venue.id) or "party")
	elseif a == "hype" then
		-- fx hype [0..1] [venue]: how excited a crowd is (sets it when given)
		local venueId = c or (Hud.venue and Hud.venue.id) or "party"
		if tonumber(b) then
			CrowdReact.setHype(venueId, tonumber(b))
		end
		return string.format("%s hype %.2f", venueId, CrowdReact.hype(venueId))
	elseif a == "watch" then
		-- fx watch [seconds] [venue]: what reaches the camera, four times a second, while a show-off
		-- or a chant plays: the crowd's states, the chant, and the level heard from the chant's
		-- voices, the venue's music and the player's own voice (PlaybackLoudness x Volume, then x
		-- an inverse roll-off by distance from the camera: the shape Roblox uses near its sounds).
		local seconds, venueId = tonumber(b) or 12, c or "party"
		local seatCount = math.max(#SoundBank.recorded.crowd.seats, #SoundBank.recorded.crowd.ensemble)
		local function gain(sound: Sound, position: Vector3?): number
			if not position then
				return 1
			end
			local d = (workspace.CurrentCamera.CFrame.Position - position).Magnitude
			if d <= sound.RollOffMinDistance then
				return 1
			end
			return d >= sound.RollOffMaxDistance and 0 or sound.RollOffMinDistance / d
		end
		local anchor = workspace:FindFirstChild("ChantVoices", true)
		local musicPart = workspace:FindFirstChild(venueId .. "MusicEmitter", true)
		local music = musicPart and musicPart:FindFirstChildOfClass("Sound")
		local crowdGroup = Audio.soundGroup("Crowd")
		local crowdSounds = {}
		local function gather()
			table.clear(crowdSounds)
			for _, root in { game:GetService("SoundService"), workspace:FindFirstChild("ClientFX") } do
				for _, d in (root and root:GetDescendants() or {}) do
					if d:IsA("Sound") and d.SoundGroup == crowdGroup then
						table.insert(crowdSounds, d)
					end
				end
			end
		end
		gather()
		local rows = {}
		local start = os.clock()
		local nextRow = 0
		local chantPeak, musicPeak, voicePeak, crowdPeak = 0, 0, 0, 0
		while os.clock() - start < seconds do
			-- Everything on the crowd bus: the chant, cheers, call-outs, the bed.
			local crowdPower = 0
			for _, sound in crowdSounds do
				if sound.IsPlaying then
					local spot = sound.Parent
					local at = spot and spot:IsA("Attachment") and spot.WorldPosition or nil
					crowdPower += (sound.PlaybackLoudness * sound.Volume * gain(sound, at)) ^ 2
				end
			end
			crowdPeak = math.max(crowdPeak, math.sqrt(crowdPower))
			-- Levels peak-held between rows (frames are sampled, words are short).
			local chantPower = 0
			for seat = 1, seatCount do
				local spot = anchor and anchor:FindFirstChild("seat" .. seat)
				for _, sound in (spot and spot:GetChildren() or {}) do
					if sound:IsA("Sound") and sound.IsPlaying then
						chantPower += (sound.PlaybackLoudness * sound.Volume * gain(sound, spot.WorldPosition)) ^ 2
					end
				end
			end
			chantPeak = math.max(chantPeak, math.sqrt(chantPower))
			if VenueMusic.owns(venueId) then
				musicPeak = math.max(musicPeak, VenueMusic.heard(venueId))
			elseif music then
				musicPeak = math.max(musicPeak, music.PlaybackLoudness * music.Volume * gain(music, musicPart.Position))
			end
			voicePeak = math.max(voicePeak, select(3, Audio.speaking("player")))
			local t = os.clock() - start
			if t >= nextRow then
				nextRow += 0.25
				local s = Crowd.stateCounts(venueId)
				table.insert(rows, string.format(
					"%4.1f w%d s%d h%d chant %3.0f crowd %3.0f music %3.0f you %3.0f cam %3.0f%s",
					t, s.watching, s.shock, s.huss, chantPeak, crowdPeak, musicPeak, voicePeak, Crowd.distance(venueId),
					Hud.cinematic and " CIN" or ""
				))
				chantPeak, musicPeak, voicePeak, crowdPeak = 0, 0, 0, 0
				gather()
			end
			RunService.RenderStepped:Wait()
		end
		return table.concat(rows, "\n")
	elseif a == "listen" then
		-- fx listen [seconds]: what the nearest chant did: each beat's make-up, how loud each crowd
		-- voice got (PlaybackLoudness), and how far its seat stood from the camera
		local seconds = tonumber(b) or 4
		local seatCount = math.max(#SoundBank.recorded.crowd.seats, #SoundBank.recorded.crowd.ensemble)
		local beats, loudest = {}, {}
		local lastLine = nil
		local start = os.clock()
		while os.clock() - start < seconds do
			if ShowFeel.lastChant ~= lastLine then
				lastLine = ShowFeel.lastChant
				table.insert(beats, (string.gsub(lastLine, "^%S+ ", "")))
			end
			for seat = 1, seatCount do
				local _, _, level = Audio.speaking("seat" .. seat)
				loudest[seat] = math.max(loudest[seat] or 0, level)
			end
			RunService.RenderStepped:Wait()
		end
		local levels = {}
		local camera = workspace.CurrentCamera.CFrame.Position
		local anchor = workspace:FindFirstChild("ChantVoices", true)
		for seat = 1, seatCount do
			local spot = anchor and anchor:FindFirstChild("seat" .. seat)
			local away = spot and (spot.WorldPosition - camera).Magnitude or 0
			if (loudest[seat] or 0) > 0 then
				table.insert(levels, string.format("%d %.0f@%.0f", seat, loudest[seat], away))
			end
		end
		while #beats > 6 do
			table.remove(beats, 1)
		end
		return string.format("beats: %s | voice loudness@studs: %s", table.concat(beats, " ; "), table.concat(levels, ", "))
	elseif a == "fill" then
		-- fx fill [fraction]: real HUSSes, held, from that full (default nine tenths) until the tank
		-- is full; the HUSS that fills it says the big word
		local devEvent = Net.devEvent()
		if devEvent then
			devEvent:FireServer("energy", tonumber(b) or 0.9)
		end
		task.wait(0.8)
		local events = timeline(function()
			local start = os.clock()
			while os.clock() - start < 8 and HussController.tap() do
				task.wait(1 / Config.HOLD_REPEAT_RATE)
			end
		end)
		local derived = State.derived()
		return compact(events) .. string.format(" | energy %s/%s", Format.number(State.get("energy")), Format.number(derived and derived.capacity or 0))
	elseif a == "actor" then
		return "voice actor " .. Audio.setVoiceActor(tostring(b or "3")) .. " (loading)"
	elseif a == "drive" then
		HussFeel.driveOverride = tonumber(b)
		return "drive " .. (HussFeel.driveOverride and tostring(HussFeel.driveOverride) or "auto")
	elseif a == "huss" then
		local count, gap = tonumber(b) or 3, tonumber(c) or 0.3
		local events = timeline(function()
			for _ = 1, count do
				HussController.rehearse()
				task.wait(gap)
			end
		end)
		return table.concat(events, " | ")
	elseif a == "sustain" then
		local seconds, rate = tonumber(b) or 10, tonumber(c) or Config.HOLD_REPEAT_RATE
		local counts, taps = {}, 0
		local drives = {}
		-- How many of the player's words sound at once (a word fading after the next began is apart).
		local mostSounding, mostFading = 0, 0
		local sampler = RunService.RenderStepped:Connect(function()
			local sounding, fading = Audio.speaking("player")
			mostSounding, mostFading = math.max(mostSounding, sounding), math.max(mostFading, fading)
		end)
		local events = timeline(function()
			local start = os.clock()
			local nextMark = 1
			while os.clock() - start < seconds do
				if HussController.rehearse() then
					taps += 1
				end
				if os.clock() - start >= nextMark then
					table.insert(drives, string.format("%ds %.2f", nextMark, HussFeel.drive))
					nextMark += (nextMark < 3 and 1 or 2)
				end
				task.wait(1 / rate)
			end
		end)
		sampler:Disconnect()
		for _, line in events do
			local kind = string.match(line, "^%S+ (%S+)$")
			if kind and (string.find(kind, "^cue:") or string.find(kind, "^voice:")) then
				counts[kind] = (counts[kind] or 0) + 1
			end
		end
		local parts = {}
		for kind, n in counts do
			table.insert(parts, string.format("%s %.1f/s", kind, n / seconds))
		end
		table.sort(parts)
		return string.format(
			"%d taps in %ds | drive %s | %s | cycles %s | %s | at once: %d sounding, %d fading",
			taps, seconds, table.concat(drives, ", "), table.concat(parts, ", "), cyclesOf(events), beatsVsBounces(events), mostSounding, mostFading
		)
	elseif a == "sync" then
		local count, gap = tonumber(b) or 12, tonumber(c) or 0.3
		local samples, bounces = {}, {}
		local start = os.clock()
		Audio.levels()
		local meter = RunService.RenderStepped:Connect(function()
			local ball, voice = Audio.levels()
			table.insert(samples, { os.clock() - start, ball, voice })
		end)
		local bounced = CharacterFX.bounced:Connect(function(player)
			if player == localPlayer then
				table.insert(bounces, os.clock() - start)
			end
		end)
		for _ = 1, count do
			HussController.rehearse()
			task.wait(gap)
		end
		task.wait(0.6)
		meter:Disconnect()
		bounced:Disconnect()
		local ballOn = onsets(samples, 2, 8, math.min(0.1, gap * 0.6), 0.08)
		local voiceOn = onsets(samples, 3, 0.02, math.min(0.12, gap * 0.6), 0.2)
		local ballAt, voiceAt, voicePeak = {}, {}, {}
		for _, t in bounces do
			local ball = nearest(ballOn, t, 0.15)
			if ball then
				table.insert(ballAt, ball.t - t)
			end
			local voice = nearest(voiceOn, t, 0.2)
			if voice then
				table.insert(voiceAt, voice.t - t)
				table.insert(voicePeak, voice.peak - t)
			end
		end
		local frame = #samples > 1 and (samples[#samples][1] - samples[1][1]) / (#samples - 1) or 0
		return string.format(
			"%d bounces, frame %.0f ms | ball heard %s | voice starts %s, loudest %s",
			#bounces, frame * 1000, stats(ballAt), stats(voiceAt), stats(voicePeak)
		)
	elseif a == "cue" then
		return tostring(Audio.cue(tostring(b), { volume = tonumber(c) or 1 }))
	elseif a == "say" then
		return tostring(Audio.voice(tostring(b), { count = tonumber(c) }))
	elseif a == "build" then
		local seconds = tonumber(b) or 12
		local drives = {}
		local events = timeline(function()
			local start = os.clock()
			local nextMark = 2
			while os.clock() - start < seconds do
				HussFeel.driveOverride = math.min(0.9, (os.clock() - start) / 8 * 0.9)
				HussController.rehearse()
				if os.clock() - start >= nextMark then
					table.insert(drives, string.format("%ds %.2f", nextMark, HussFeel.drive))
					nextMark += 2
				end
				task.wait(1 / Config.HOLD_REPEAT_RATE)
			end
		end)
		HussFeel.driveOverride = nil
		local voices = 0
		for _, line in events do
			if string.find(line, "voice:") then
				voices += 1
			end
		end
		return string.format("built over %ds: drive %s | %d words | cycles %s | %s", seconds, table.concat(drives, ", "), voices, cyclesOf(events), beatsVsBounces(events))
	elseif a == "crowd" then
		-- fx crowd <fraction 0..1 | count> [venue]: that many of the venue's guests chanting.
		local venueId = c or (Hud.venue and Hud.venue.id) or "party"
		local amount = tonumber(b) or 0
		local count = amount <= 1 and math.floor(amount * Crowd.count(venueId) + 0.5) or math.floor(amount)
		local now = Crowd.labInspire(venueId, count, 60)
		return string.format("%s: %d of %d chanting (camera %.0f studs away)", venueId, now, Crowd.count(venueId), Crowd.distance(venueId))
	elseif a == "chant" then
		-- fx chant ensemble|single|speed|tts|off: the crowd's voices (off: the instrumental chant)
		if b == "ensemble" or b == "single" or b == "speed" or b == "tts" or b == "off" then
			ShowFeel.chantVoice = b
			if b == "tts" then
				Audio.loadTts()
			end
		end
		return string.format("chant %s | last: %s", ShowFeel.chantVoice, ShowFeel.lastChant)
	elseif a == "reduce" then
		if b == "on" or b == "off" then
			Panels.action("setSetting", "reduceEffects", b == "on")
			task.wait(0.3)
		end
		return "reduce effects " .. tostring(VFX.reduceEffects)
	elseif a == "quiet" then
		VFX.quiet = b == "on"
		return "effects " .. (VFX.quiet and "off (lab)" or "on")
	elseif a == "panel" then
		-- fx panel [venue|huss]: shows or hides the sound lab; with a page, shows that page
		if b == "venue" or b == "huss" then
			if not (soundLabGui and soundLabGui.Enabled) then
				DevTools.soundLab()
			end
			if soundLabPages then
				soundLabPages.huss.Visible = b == "huss"
				soundLabPages.venue.Visible = b == "venue"
			end
			if b == "venue" then
				local ready, count = VenueMusic.preloadCandidates()
				return string.format("sound lab: venue (candidate tracks loaded: %d of %d)", ready, count)
			end
			return "sound lab: " .. b
		end
		return "sound lab " .. (DevTools.soundLab() and "shown" or "hidden")
	elseif a == "perf" then
		-- fx perf [seconds]: the worst case for the new sound and look, measured: HUSS held at full
		-- momentum while the nearest crowd chants. What the two modules cost per second of play, and
		-- what they keep in memory.
		local seconds = tonumber(b) or 6
		local hussBefore, showBefore, reactBefore = HussFeel.spent, ShowFeel.spent, CrowdReact.spent
		local musicBefore, sceneBefore = VenueMusic.spent, Soundscape.spent
		local frames, worst, crowdWorst = 0, 0, 0
		local meter = RunService.RenderStepped:Connect(function(dt)
			frames += 1
			worst = math.max(worst, dt)
			crowdWorst = math.max(crowdWorst, Crowd.updateMs)
		end)
		HussFeel.driveOverride = 0.9
		local start = os.clock()
		while os.clock() - start < seconds do
			HussController.rehearse()
			task.wait(1 / Config.HOLD_REPEAT_RATE)
		end
		HussFeel.driveOverride = nil
		meter:Disconnect()
		local elapsed = os.clock() - start
		local sounds, voices, playing, audioNodes = 0, 0, 0, 0
		for _, root in { game:GetService("SoundService"), workspace:FindFirstChild("ClientFX") } do
			for _, d in (root and root:GetDescendants() or {}) do
				if d:IsA("Sound") then
					sounds += 1
					if d.IsPlaying then
						playing += 1
					end
				elseif d:IsA("AudioTextToSpeech") or d:IsA("AudioPlayer") then
					voices += 1
					if d:IsA("AudioPlayer") and d.IsPlaying then
						playing += 1
					end
				elseif d:IsA("AudioFilter") or d:IsA("AudioEqualizer") or d:IsA("AudioFader") or d:IsA("AudioEcho") or d:IsA("AudioEmitter") or d:IsA("AudioAnalyzer") then
					audioNodes += 1
				end
			end
		end
		return string.format(
			"%.0fs held at full momentum, %s | HussFeel %.3f ms/s, ShowFeel %.3f ms/s, CrowdReact %.3f ms/s, VenueMusic %.3f ms/s, Soundscape %.3f ms/s | crowd update worst %.2f ms | %.1f fps (capped), worst frame %.0f ms | %d Sounds, %d players/voices, %d playing, %d audio nodes | lua heap %.1f MB",
			elapsed, ShowFeel.lastChant ~= "" and ("chant: " .. ShowFeel.lastChant) or "no chant",
			(HussFeel.spent - hussBefore) * 1000 / elapsed, (ShowFeel.spent - showBefore) * 1000 / elapsed,
			(CrowdReact.spent - reactBefore) * 1000 / elapsed,
			(VenueMusic.spent - musicBefore) * 1000 / elapsed, (Soundscape.spent - sceneBefore) * 1000 / elapsed,
			crowdWorst, frames / elapsed, worst * 1000, sounds, voices, playing, audioNodes, gcinfo() / 1024
		)
	end
	return "fx: mode, voice, when, nudge, take, word, actor, drive, huss, sustain, build, mash, interrupt, fill, levels, sync, cue, say, crowd, chant, listen, watch, react, pop, hype, reduce, quiet, panel, perf, venue"
end

-- The sound lab: a panel on the screen in Studio to hear and see every part of the HUSS's sound and
-- look live, without devlink (F7 shows and hides it). Studio only, like everything here.
-- (soundLabGui, soundLabPages: declared at the top, for `fx panel`.)
local labStop = false
local labTrace = {}

local function devServer(command: string, ...)
	local devEvent = Net.devEvent()
	if devEvent then
		devEvent:FireServer(command, ...)
	end
end

local function labHold(seconds: number, ramp: boolean, rate: number?)
	labStop = false
	task.spawn(function()
		local start = os.clock()
		while os.clock() - start < seconds and not labStop do
			if ramp then
				HussFeel.driveOverride = math.min(0.9, (os.clock() - start) / 8 * 0.9)
			end
			HussController.rehearse()
			task.wait(1 / (rate or Config.HOLD_REPEAT_RATE))
		end
		if ramp then
			HussFeel.driveOverride = nil
		end
	end)
end

-- Walks your character along a path at walking pace, to hear a way in or out (the sound lab's WALK
-- row, `fx venue walk <name>`).
local labWalks = {
	club = { Vector3.new(0, 3, 45), Vector3.new(0, 3, 6), Vector3.new(0, 3, -50) }, -- in the club's frame
	clubOut = { Vector3.new(0, 3, -50), Vector3.new(0, 3, 0), Vector3.new(0, 3, 45) },
	alley = { Vector3.new(98, 3, -40), Vector3.new(64, 3, -40), Vector3.new(30, 3, -40) },
	party = { Vector3.new(0, 3, 10), Vector3.new(0, 3, -62), Vector3.new(0, 3, -124) }, -- world
}
labWalk = function(name: string)
	local path = labWalks[name]
	if not path then
		return
	end
	VenueMusic.endAudition() -- a walk is to hear the music change with where you are
	local points = {}
	for _, p in path do
		table.insert(points, name == "party" and p or WorldSpec.Club.cframe:PointToWorldSpace(p))
	end
	local first, second = points[1], points[2]
	local devEvent = Net.devEvent()
	if devEvent then
		devEvent:FireServer("tp", "at", first.X, first.Y, first.Z, second.X, first.Y, second.Z)
	end
	task.wait(1.2)
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	for index = 2, #points do
		humanoid:MoveTo(points[index])
		humanoid.MoveToFinished:Wait()
	end
end

local function labShow(move: number)
	devServer("move", move)
	devServer("energy", 1)
	task.delay(0.4, devServer, "show", Hud.venue and Hud.venue.id or "party", "force")
end

function DevTools.soundLab(): boolean
	if soundLabGui then
		soundLabGui.Enabled = not soundLabGui.Enabled
		return soundLabGui.Enabled
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "SoundLab"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 60
	-- Two pages (the HUSS and the crowd; the venues' audio), each a scrolling panel: they are
	-- taller than a laptop's Studio window.
	local function makePage(name: string): ScrollingFrame
		local page = Instance.new("ScrollingFrame")
		page.Name = name
		page.AnchorPoint = Vector2.new(1, 0.5)
		page.Position = UDim2.new(1, -10, 0.5, 0)
		page.Size = UDim2.new(0, 352, 0.94, 0)
		page.CanvasSize = UDim2.new()
		page.AutomaticCanvasSize = Enum.AutomaticSize.Y
		page.ScrollingDirection = Enum.ScrollingDirection.Y
		page.ScrollBarThickness = 6
		page.BorderSizePixel = 0
		page.BackgroundColor3 = Color3.fromRGB(16, 18, 38)
		page.BackgroundTransparency = 0.08
		page.Parent = gui
		Instance.new("UICorner").Parent = page
		local pad = Instance.new("UIPadding")
		pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8), UDim.new(0, 8), UDim.new(0, 8)
		pad.Parent = page
		local list = Instance.new("UIListLayout")
		list.Padding = UDim.new(0, 3)
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = page
		return page
	end
	local panel = makePage("Panel")
	local venuePanel = makePage("VenueAudio")
	venuePanel.Visible = false
	soundLabPages = { huss = panel, venue = venuePanel }
	local target = panel -- the page being built
	local order = 0
	local highlights = {} -- { button, isOn }
	local function text(content: string, size: number, color: Color3?)
		order += 1
		local label = Instance.new("TextLabel")
		label.LayoutOrder = order
		label.Size = UDim2.new(1, 0, 0, size + 6)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.TextSize = size
		label.TextColor3 = color or Color3.fromRGB(150, 170, 230)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextWrapped = true
		label.Text = content
		label.Parent = target
		return label
	end
	local function row(title: string, buttons)
		if title ~= "" then
			text(title, 12)
		end
		order += 1
		local frame = Instance.new("Frame")
		frame.LayoutOrder = order
		frame.BackgroundTransparency = 1
		frame.Size = UDim2.new(1, 0, 0, 0)
		frame.AutomaticSize = Enum.AutomaticSize.Y
		frame.Parent = target
		local grid = Instance.new("UIGridLayout")
		grid.CellSize = UDim2.new(1 / math.min(#buttons, 4), -4, 0, 28)
		grid.CellPadding = UDim2.fromOffset(4, 4)
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.Parent = frame
		for index, spec in buttons do
			local button = Instance.new("TextButton")
			button.LayoutOrder = index
			button.AutoButtonColor = true
			button.BackgroundColor3 = Color3.fromRGB(44, 52, 110)
			button.Font = Enum.Font.GothamBold
			button.TextSize = 13
			button.TextColor3 = Color3.new(1, 1, 1)
			button.Text = spec[1]
			Instance.new("UICorner").Parent = button
			button.Parent = frame
			button.Activated:Connect(function()
				task.spawn(spec[2])
			end)
			if spec[3] then
				table.insert(highlights, { button = button, isOn = spec[3] })
			end
		end
	end
	local function setVoice(voice)
		return function()
			commands.fx("voice", voice)
		end
	end
	local function voiceIs(voice)
		return function()
			return HussFeel.voice == voice
		end
	end
	local function setWords(mode)
		return function()
			HussFeel.voiceMode = mode
		end
	end
	local function wordsAre(mode)
		return function()
			return HussFeel.voiceMode == mode
		end
	end
	local function setNudge(seconds)
		return function()
			HussFeel.syncOffset = seconds
		end
	end
	local function nudgeIs(seconds)
		return function()
			return math.abs(HussFeel.syncOffset - seconds) < 0.001
		end
	end
	local function setChant(mode)
		return function()
			commands.fx("chant", mode)
		end
	end
	local function chantIs(mode)
		return function()
			return ShowFeel.chantVoice == mode
		end
	end
	local function setDrive(value)
		return function()
			HussFeel.driveOverride = value
		end
	end
	local function driveIs(value)
		return function()
			return HussFeel.driveOverride == value
		end
	end
	local function crowdTo(fraction)
		return function()
			local venueId = (Hud.venue and Hud.venue.id) or "party"
			Crowd.labInspire(venueId, math.floor(fraction * Crowd.count(venueId) + 0.5), 60)
		end
	end

	local function tabs()
		row("", {
			{ "HUSS & CROWD", function()
				panel.Visible, venuePanel.Visible = true, false
			end, function() return panel.Visible end },
			{ "VENUE AUDIO", function()
				panel.Visible, venuePanel.Visible = false, true
				VenueMusic.preloadCandidates()
			end, function() return venuePanel.Visible end },
		})
	end
	tabs()
	text("SOUND LAB  ·  Studio only  ·  F7 hides it", 14, Color3.fromRGB(255, 205, 70))
	row("THE HUSS (rehearsed: earns nothing)", {
		{ "HUSS x3", function()
			for _ = 1, 3 do
				HussController.rehearse()
				task.wait(0.32)
			end
		end },
		{ "Fast taps", function() labHold(4, false, 9) end },
		{ "Hold 15 s", function() labHold(15, false) end },
		{ "Build 12 s", function() labHold(12, true) end },
	})
	row("", {
		{ "Interrupt", function() commands.fx("interrupt") end },
		{ "Fill tank", function() commands.fx("fill") end },
		{ "Stop", function() labStop = true end },
	})
	row("MOMENTUM", {
		{ "Auto", setDrive(nil), driveIs(nil) },
		{ "Grounded", setDrive(0.1), driveIs(0.1) },
		{ "Charging", setDrive(0.5), driveIs(0.5) },
		{ "Locked in", setDrive(0.9), driveIs(0.9) },
	})
	row("THE VOICE (the take is a temporary reference)", {
		{ "Recorded", setVoice("recorded"), voiceIs("recorded") },
		{ "No voice", setVoice("off"), voiceIs("off") },
		{ "Old TTS", setVoice("tts"), voiceIs("tts") },
		{ "The take", function() commands.fx("take") end },
	})
	row("WHICH HUSSES SAY IT", {
		{ "Builds", setWords("build"), wordsAre("build") },
		{ "Every one", setWords("every"), wordsAre("every") },
		{ "Big only", setWords("big"), wordsAre("big") },
	})
	row("SYNC: THE WORD AGAINST THE BALL", {
		{ "-40 ms", setNudge(-0.04), nudgeIs(-0.04) },
		{ "-20 ms", setNudge(-0.02), nudgeIs(-0.02) },
		{ "On it", setNudge(0), nudgeIs(0) },
		{ "+20 ms", setNudge(0.02), nudgeIs(0.02) },
	})
	row("COMPARE", {
		{ "New sound", function() HussFeel.setMode("new") end, function() return not Audio.classic end },
		{ "Before", function() HussFeel.setMode("classic") end, function() return Audio.classic end },
		{ "Effects off", function() VFX.quiet = not VFX.quiet end, function() return VFX.quiet end },
		{ "Reduce FX", function()
			Panels.action("setSetting", "reduceEffects", not VFX.reduceEffects)
		end, function() return VFX.reduceEffects end },
	})
	row("THE CROWD (go to the party first)", {
		{ "To party", function() devServer("tp", "party") end },
		{ "A few", crowdTo(0.15) },
		{ "Half", crowdTo(0.5) },
		{ "All", crowdTo(1) },
	})
	row("", {
		{ "Calm", crowdTo(0) },
		{ "Lock-in", function() devServer("town", (Hud.venue and Hud.venue.id) or "party") end },
	})
	row("CROWD VOICES", {
		{ "Ensemble", setChant("ensemble"), chantIs("ensemble") },
		{ "One voice", setChant("single"), chantIs("single") },
		{ "Speed only", setChant("speed"), chantIs("speed") },
		{ "Old chant", setChant("tts"), chantIs("tts") },
		{ "Drums only", setChant("off"), chantIs("off") },
	})
	local function layer(name)
		return function()
			CrowdReact[name] = not CrowdReact[name]
		end, function()
			return CrowdReact[name] == true
		end
	end
	local cheersOn, cheersIs = layer("cheers")
	local confettiOn, confettiIs = layer("confetti")
	local joinsOn, joinsIs = layer("joins")
	local function pop(kind)
		return function()
			CrowdReact.pop(kind, (Hud.venue and Hud.venue.id) or "party")
		end
	end
	local function setHype(value)
		return function()
			CrowdReact.setHype((Hud.venue and Hud.venue.id) or "party", value)
		end
	end
	local function version(name)
		return function()
			ShowFeel.reactions = name
		end, function()
			return ShowFeel.reactions == name
		end
	end
	local clearOn, clearIs = version("clear")
	local lastOn, lastIs = version("new")
	local beforeOn, beforeIs = version("previous")
	local function ensemble(n)
		return function()
			ShowFeel.ensembleSize = n
		end, function()
			return ShowFeel.ensembleSize == n
		end
	end
	local function chance(scale)
		return function()
			Moments.scale = scale
			Moments.reset()
		end, function()
			return Moments.scale == scale
		end
	end
	local function popTimes(kind, times)
		return function()
			for _ = 1, times do
				CrowdReact.pop(kind, (Hud.venue and Hud.venue.id) or "party")
				task.wait(4)
			end
		end
	end
	local function showTimes(times)
		return function()
			for _ = 1, times do
				labShow(State.get("move") or 1)
				task.wait(13)
			end
		end
	end
	row("CROWD VERSION (A/B)", {
		{ "This pass", clearOn, clearIs },
		{ "Last pass", lastOn, lastIs },
		{ "Before", beforeOn, beforeIs },
		{ "Duck words", function() Audio.wordDuck.enabled = not Audio.wordDuck.enabled end, function() return Audio.wordDuck.enabled end },
	})
	local six, sixIs = ensemble(6)
	local eight, eightIs = ensemble(8)
	local ten, tenIs = ensemble(10)
	local twelve, twelveIs = ensemble(12)
	row("ENSEMBLE: VOICES AT MOST (10, 12 need the new crowd file)", {
		{ "6", six, sixIs },
		{ "8", eight, eightIs },
		{ "10", ten, tenIs },
		{ "12", twelve, twelveIs },
	})
	row("CELEBRATION LAYERS", {
		{ "Cheers", cheersOn, cheersIs },
		{ "Confetti", confettiOn, confettiIs },
		{ "Joins", joinsOn, joinsIs },
	})
	local off, offIs = chance(0)
	local normal, normalIs = chance(1)
	local double, doubleIs = chance(2)
	local always, alwaysIs = chance(math.huge)
	row("CHANCE OF EXTRAS (this pass)", {
		{ "Off", off, offIs },
		{ "Normal", normal, normalIs },
		{ "Double", double, doubleIs },
		{ "Always", always, alwaysIs },
	})
	row("TRY (reactions without their cause)", {
		{ "Small", pop("small") },
		{ "Half", pop("half") },
		{ "Most", pop("most") },
		{ "Whole", pop("whole") },
		{ "Energy 50", pop("energy50") },
		{ "Energy 75", pop("energy75") },
		{ "Tank fill", pop("fill") },
		{ "Ovation", pop("ovation") },
		{ "Half x5", popTimes("half", 5) },
		{ "Show x5", showTimes(5) },
		{ "Calm", setHype(0) },
		{ "Wild", setHype(1) },
	})
	row("SHOW OFF (a real one, on the stage you are on)", {
		{ "1 Cross", function() labShow(1) end },
		{ "2 Spin", function() labShow(2) end },
		{ "3 Ankle", function() labShow(3) end },
		{ "4 Windmill", function() labShow(4) end },
	})
	row("", {
		{ "5 Tornado", function() labShow(5) end },
		{ "6 Meteor", function() labShow(6) end },
		{ "7 Galaxy", function() labShow(7) end },
		{ "8 Ascend", function() labShow(8) end },
	})
	row("WHO PERFORMS (resets the profile)", {
		{ "New player", function() devServer("scenario", "starter") end },
		{ "Mid", function() devServer("scenario", "mid") end },
		{ "Maxed", function() devServer("scenario", "max") end },
	})
	row("PAYOUT", {
		{ "Ordinary", function() commands.reward("play", "ordinary") end },
		{ "Record", function() commands.reward("play", "record") end },
		{ "First show", function() commands.reward("play", "first") end },
	})
	local status = text("", 12, Color3.fromRGB(210, 220, 255))
	status.Size = UDim2.new(1, 0, 0, 112)
	status.TextYAlignment = Enum.TextYAlignment.Top

	-- The venues' audio: their music, the places, the DJs (VenueMusic, Soundscape) -------------------
	target = venuePanel
	tabs()
	text("VENUE AUDIO  ·  the music, the places, the DJs", 14, Color3.fromRGB(255, 205, 70))
	row("SOUNDSCAPE (A/B)", {
		{ "This pass", function() VenueMusic.setMode("new") end, function() return VenueMusic.mode == "new" end },
		{ "Before", function() VenueMusic.setMode("previous") end, function() return VenueMusic.mode == "previous" end },
		{ "Ambience", function() Soundscape.enabled = not Soundscape.enabled end, function() return Soundscape.enabled end },
		{ "Court loop", function() VenueMusic.courtMusic = not VenueMusic.courtMusic end, function() return VenueMusic.courtMusic end },
	})
	-- Going somewhere ends a preview, so you hear the music from where you are.
	local function goTo(...)
		local args = { ... }
		return function()
			VenueMusic.endAudition()
			devServer(table.unpack(args))
		end
	end
	row("GO TO (then listen)", {
		{ "Party floor", goTo("tp", "arrival", "party") },
		{ "OVERTIME", goTo("tp", "arrival", "overtime") },
		{ "Court", goTo("tp", "court") },
		{ "Alley", goTo("tp", "alley") },
	})
	row("WALK (the way in and out, at walking pace)", {
		{ "Into club", function() labWalk("club") end },
		{ "Out of club", function() labWalk("clubOut") end },
		{ "Alley → club", function() labWalk("alley") end },
		{ "Court → party", function() labWalk("party") end },
	})
	local function trackRow(venueId: string, title: string)
		local buttons = {}
		for _, key in MusicBank.playlists[venueId] do
			local track = MusicBank.tracks[key]
			local label = #track.title > 13 and (string.sub(track.title, 1, 12) .. "…") or track.title
			table.insert(buttons, {
				label,
				-- A preview: heard at once wherever you are (VenueMusic.auditionTrack).
				function() VenueMusic.auditionTrack(venueId, key) end,
				function() return VenueMusic.choice[venueId] == key end,
			})
		end
		row(title, buttons)
	end
	trackRow("overtime", "OVERTIME TRACK: click to hear it now, wherever you are (first: the default; last: the old one)")
	trackRow("party", "PARTY TRACK: click to hear it now, wherever you are (first: the default; last: the old one)")
	row("PREVIEW (a clicked track plays as if you stood on its floor; the other venue is quiet)", {
		{ "End preview", function() VenueMusic.endAudition() end },
	})
	row("DJ AT OVERTIME (as if a show-off turned this much)", {
		{ "Small", function() VenueMusic.labBreakdown("overtime", 0.15) end },
		{ "Half", function() VenueMusic.labBreakdown("overtime", 0.5) end },
		{ "Most", function() VenueMusic.labBreakdown("overtime", 0.85) end },
		{ "Stop", function() VenueMusic.stop("overtime", 0.9) end },
		{ "Resume", function() VenueMusic.resume("overtime") end },
		{ "Lock-in", function() devServer("town", "overtime") end },
		{ "AURA on", function() VenueMusic.setLocked("overtime", true) end },
		{ "AURA off", function() VenueMusic.setLocked("overtime", false) end },
	})
	local function setStyle(name: string?)
		return function()
			VenueMusic.forceStyle = name
		end, function()
			return VenueMusic.forceStyle == name
		end
	end
	local autoOn, autoIs = setStyle(nil)
	local filterOn, filterIs = setStyle("filter")
	local cutOn, cutIs = setStyle("cut")
	local echoOn, echoIs = setStyle("echo")
	local lowOn, lowIs = setStyle("lowpass")
	row("BREAKDOWN (Auto: by chance, never twice running)", {
		{ "Auto", autoOn, autoIs },
		{ "Filter", filterOn, filterIs },
		{ "Cut", cutOn, cutIs },
		{ "Echo", echoOn, echoIs },
		{ "Lowpass", lowOn, lowIs },
	})
	row("DJ AT THE PARTY", {
		{ "Reaction", function() VenueMusic.labBreakdown("party", 0.5) end },
		{ "Stop", function() VenueMusic.stop("party", 0.9) end },
		{ "Resume", function() VenueMusic.resume("party") end },
		{ "Lock-in", function() devServer("town", "party") end },
	})
	row("TEMPO AND VARIETY", {
		{ "Lock tempo", function()
			VenueMusic.tempoLock = not VenueMusic.tempoLock
			VenueMusic.retime()
		end, function() return VenueMusic.tempoLock end },
		{ "Rotation", function() VenueMusic.rotation = not VenueMusic.rotation end, function() return VenueMusic.rotation end },
		{ "DJ moves", function() VenueMusic.djMoves = not VenueMusic.djMoves end, function() return VenueMusic.djMoves end },
		{ "Squeaks", function() Soundscape.squeaks = not Soundscape.squeaks end, function() return Soundscape.squeaks end },
	})
	local function setVolume(key: string, value: any)
		return function()
			Panels.action("setSetting", key, value)
		end
	end
	local function settingIs(key: string, value: any)
		return function()
			local settings = State.get("settings") or {}
			return settings[key] == value
		end
	end
	row("VOLUME (as in SETTINGS)", {
		{ "Music 0", setVolume("musicVolume", 0), settingIs("musicVolume", 0) },
		{ "Music ½", setVolume("musicVolume", 0.5), settingIs("musicVolume", 0.5) },
		{ "Music 1", setVolume("musicVolume", 1), settingIs("musicVolume", 1) },
		{ "Music off", function()
			local settings = State.get("settings") or {}
			Panels.action("setSetting", "music", settings.music == false)
		end, settingIs("music", false) },
		{ "Crowd 0", setVolume("crowdVolume", 0), settingIs("crowdVolume", 0) },
		{ "Crowd 1", setVolume("crowdVolume", 1), settingIs("crowdVolume", 1) },
		{ "Effects 0", setVolume("effectsVolume", 0), settingIs("effectsVolume", 0) },
		{ "Effects 1", setVolume("effectsVolume", 1), settingIs("effectsVolume", 1) },
	})
	local venueStatus = text("", 12, Color3.fromRGB(210, 220, 255))
	venueStatus.Size = UDim2.new(1, 0, 0, 230)
	venueStatus.TextYAlignment = Enum.TextYAlignment.Top
	local why = text("", 11, Color3.fromRGB(150, 170, 230))
	why.Size = UDim2.new(1, 0, 0, 90)
	why.TextYAlignment = Enum.TextYAlignment.Top

	local oldTrace = Audio.trace
	Audio.trace = function(kind, name)
		table.insert(labTrace, (kind == "voice" and "VOICE " or "") .. name)
		if #labTrace > 7 then
			table.remove(labTrace, 1)
		end
		if oldTrace then
			oldTrace(kind, name)
		end
	end
	task.spawn(function()
		-- (The panel is put on the screen just below: wait for it. Without this the loop found no
		-- parent and stopped at once, so the highlights and the status lines never refreshed.)
		task.wait()
		while gui.Parent do
			if gui.Enabled then
				for _, item in highlights do
					item.button.BackgroundColor3 = item.isOn() and Color3.fromRGB(230, 120, 30) or Color3.fromRGB(44, 52, 110)
				end
				local recorded = Audio.recorded
				local venueId = (Hud.venue and Hud.venue.id) or "party"
				local log = Moments.log
				status.Text = string.format(
					"%s · momentum %.2f · take %s · crowd %s%s\nheard: %s\nchant: %s\n%s · %d voices · %s hype %.2f · %s\ndice: %s%s",
					Audio.classic and "BEFORE" or "NEW", HussFeel.drive,
					recorded.ready and "ready" or (recorded.failed and "NOT LOADED" or "loading"),
					recorded.crowdReady and "ready" or (recorded.failed and "NOT LOADED" or "loading"),
					recorded.crowd2Ready and " (+new file)" or "",
					table.concat(labTrace, ", "), ShowFeel.lastChant,
					ShowFeel.reactions, #ShowFeel.lineUp(), venueId, CrowdReact.hype(venueId), CrowdReact.last,
					table.concat({ log[#log - 1] or "", log[#log] or "" }, " ; "),
					recorded.failed and ("\n" .. recorded.failed) or ""
				)
				if venuePanel.Visible then
					local levels = {}
					for name, level in Soundscape.levels do
						if level > 0.01 then
							table.insert(levels, string.format("%s %.2f", name, level))
						end
					end
					table.sort(levels)
					local failed = {}
					for _, reason in VenueMusic.failed do
						table.insert(failed, reason)
					end
					local djLog = VenueMusic.log
					local ready, count = VenueMusic.preloadCandidates()
					-- What each venue really plays: its live deck's asset, state and heard volume.
					local function nowLine(venueId: string): string
						local now = VenueMusic.nowPlaying(venueId)
						if not now then
							return ""
						end
						return string.format(
							"%s%s ▶ %s (%d) · %s%s · %.1f s · heard %.2f%s%s",
							VenueMusic.audition == venueId and "PREVIEW · " or "", string.upper(venueId), now.title, now.id,
							now.ready and (now.playing and "playing" or "loaded") or "loading",
							now.idle and " (out of earshot)" or "", now.position, now.effective,
							now.sounding > 1 and string.format(" · %d decks (crossfading)", now.sounding) or "",
							now.failed and (" · NOT LOADED: " .. now.failed) or ""
						)
					end
					local muted = Audio.busVolume("Music") < 0.01 and "\nMUSIC IS OFF OR AT 0 IN SETTINGS: nothing will be heard" or ""
					venueStatus.Text = string.format(
						"%s\n%s%s\n%s soundscape · candidate tracks loaded %d of %d\n%s\n%s\nplaces: %s\nambience: %s · last %s\nDJ: %s\n%s%s",
						nowLine("overtime"), nowLine("party"), muted,
						VenueMusic.mode == "new" and "THIS PASS'S" or "THE PREVIOUS", ready, count,
						VenueMusic.describe("overtime"), VenueMusic.describe("party"),
						Soundscape.where, #levels > 0 and table.concat(levels, ", ") or "none", Soundscape.last,
						table.concat({ djLog[#djLog - 2] or "", djLog[#djLog - 1] or "", djLog[#djLog] or "" }, " ; "),
						VenueMusic.tempoLock and "tempo lock on" or "tempo lock off",
						#failed > 0 and ("\nNOT LOADED: " .. table.concat(failed, "; ")) or ""
					)
					local function about(venueId: string): string
						local track = MusicBank.tracks[VenueMusic.choice[venueId]]
						return track and string.format("%s — %s, %s (%s, %d): %s", track.title, track.artist, track.style, track.library, track.id, track.why) or ""
					end
					why.Text = about("overtime") .. "\n" .. about("party")
				end
			end
			task.wait(0.2)
		end
	end)
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	soundLabGui = gui
	return true
end

-- F7 shows and hides the sound lab, any time in a Studio playtest. The engine marks F7 as already
-- handled (gameProcessedEvent is true for it, and false for F6, F8 or a letter: measured in a
-- playtest, 2026-11-25), so the flag is not checked: a function key never types into a text box.
-- It was checked before, and F7 never opened the lab. A lab that fails to build says why.
local function toggleLab()
	local ok, problem = pcall(DevTools.soundLab)
	if not ok then
		warn("[DevTools] the sound lab could not open: " .. tostring(problem))
	end
end

function DevTools.init()
	if not RunService:IsStudio() then
		return
	end
	-- First, so F7 works even if the dev link's remote is slow to appear (below).
	-- F6 flips the interface's look (UI Overhaul 2.0: classic / glaze) and says which is on, so the
	-- two can be compared while playing, with no command line. Like F7, taken whatever the
	-- "processed" flag says: a function key never types into a text box.
	game:GetService("UserInputService").InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.F7 then
			toggleLab()
		elseif input.KeyCode == Enum.KeyCode.F6 then
			local look = LabTheme.setLook(LabTheme.look == "glaze" and "classic" or "glaze")
			Hud.toast(look == "glaze" and "Look: GLAZE (F6 for classic)" or "Look: CLASSIC (F6 for Glaze)")
		elseif input.KeyCode == Enum.KeyCode.F8 then
			local uis = game:GetService("UserInputService")
			if uis:IsKeyDown(Enum.KeyCode.LeftShift) or uis:IsKeyDown(Enum.KeyCode.RightShift) then
				-- Shift+F8 flips move 6 between the Meteor Dunk and its previous version (the
				-- rollback, DevFlags.meteorDunkLegacy) for the next show-off, to compare them.
				DevFlags.meteorDunkLegacy = not DevFlags.meteorDunkLegacy
				Hud.toast(DevFlags.meteorDunkLegacy and "Meteor Dunk: OLD version (rollback). Shift+F8 for the new one" or "Meteor Dunk: NEW version. Shift+F8 for the old one")
			else
				-- F8 cycles the move under review: all pilots off, the Tornado, the Galaxy, ASCENSION
				-- (Moves.cyclePilot), for the next show-off.
				devNote(Moves.cyclePilot())
			end
		end
	end)
	-- The art preview, when this build carries its data and some atlas is not uploaded yet: in the
	-- background, after the boot.
	if DevArtPreview.available() and DevArtPreview.needed() then
		task.delay(3, DevArtPreview.load)
	end
	local devEvent = Net.devEvent()
	if not devEvent then
		return
	end
	devEvent.OnClientEvent:Connect(function(id, command, args)
		local handler = commands[command]
		if not handler then
			devEvent:FireServer("__result", id, false, "unknown client command: " .. tostring(command))
			return
		end
		local ok, result = pcall(handler, table.unpack(args or {}))
		devEvent:FireServer("__result", id, ok, ok and (result == nil and "ok" or result) or tostring(result))
	end)
	-- Keep a dev camera where it was put (the default camera scripts would otherwise fight it).
	RunService:BindToRenderStep("HussDevCamera", Enum.RenderPriority.Camera.Value + 3, function()
		if cameraLock and not Hud.cinematic then
			workspace.CurrentCamera.CFrame = cameraLock
		end
	end)
end

return DevTools
