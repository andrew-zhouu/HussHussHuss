-- Studio-only client test hooks, driven by tools/devlink.js through the Dev remote.
-- The remote does not exist in live servers, so init() does nothing there.

local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local TrainingZones = require(ReplicatedStorage.Shared.TrainingZones)
local Venues = require(ReplicatedStorage.Shared.Venues)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local CharacterFX = require(script.Parent.CharacterFX)
local Crowd = require(script.Parent.Crowd)
local HussController = require(script.Parent.HussController)
local Moves = require(script.Parent.Moves)
local ShowOffController = require(script.Parent.ShowOffController)
local State = require(script.Parent.State)
local VFX = require(script.Parent.VFX)
local Hud = require(script.Parent.UI.Hud)
local Kit = require(script.Parent.UI.Kit)
local Onboarding = require(script.Parent.UI.Onboarding)
local Panels = require(script.Parent.UI.Panels)
local VenueUI = require(script.Parent.UI.VenueUI)

local DevTools = {}

local localPlayer = Players.LocalPlayer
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
	)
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
			table.insert(names, string.format("%d = %s (%.2fs, %d frames)", id, definition.clip.name, definition.clip.duration, definition.clip.frames))
		end
	end
	return string.format("clips %s | %s", Moves.useClips and "on" or "off", #names > 0 and table.concat(names, ", ") or "none loaded")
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

function DevTools.init()
	if not RunService:IsStudio() then
		return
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
