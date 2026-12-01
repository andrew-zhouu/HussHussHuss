-- The animation lab's server. The lab is a separate, tiny place (lab.project.json -> HussLab.rbxl)
-- for looking at character animation and nothing else: a bare stage, even light, the player's own
-- avatar or a plain R15, and the dev link. There is no town, no economy and no progression here.
-- It loads the game's real animation modules, so what plays in the lab is what plays in the game.
--
-- Everything interesting happens on the client (lab/client/Lab.luau). This script builds the room
-- and relays commands from tools/devlink.js.

local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net) -- creates the remotes the client modules wait for

local LINK_URL = "http://127.0.0.1:38917" -- tools/devlink.js

-- ---- the room ------------------------------------------------------------------------------------
-- Light and plain, so that an avatar dressed in black is still a clear shape against it.
local FLOOR = Color3.fromRGB(168, 172, 180)
local LINE = Color3.fromRGB(128, 132, 142)
local WALL = Color3.fromRGB(196, 200, 208)

local function part(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = false
	p.Parent = parent
	return p
end

local room = Instance.new("Folder")
room.Name = "LabRoom"
room.Parent = workspace

part("Floor", Vector3.new(400, 1, 400), CFrame.new(0, -0.5, 0), FLOOR, room)
-- A grid every four studs, so travel and sliding feet can be read against the floor.
for i = -6, 6 do
	local bright = i == 0 and Color3.fromRGB(96, 100, 112) or LINE
	local a = part("GridX", Vector3.new(48, 0.02, i == 0 and 0.14 or 0.08), CFrame.new(0, 0.011, i * 4), bright, room)
	local b = part("GridZ", Vector3.new(i == 0 and 0.14 or 0.08, 0.02, 48), CFrame.new(i * 4, 0.011, 0), bright, room)
	a.CanCollide, b.CanCollide = false, false
end
-- Plain walls far enough away to be a flat backdrop from any of the lab's cameras.
for _, side in { { 0, -90, 0 }, { 0, 90, 180 }, { -90, 0, 90 }, { 90, 0, -90 } } do
	local wall = part("Backdrop", Vector3.new(400, 220, 1), CFrame.new(side[1], 100, side[2]) * CFrame.Angles(0, math.rad(side[3]), 0), WALL, room)
	wall.CanCollide = false
end

local spawn = Instance.new("SpawnLocation")
spawn.Name = "LabSpawn"
spawn.Anchored = true
spawn.Size = Vector3.new(4, 1, 4)
spawn.CFrame = CFrame.new(0, -0.5, 0) -- its front is -Z, the way the performer faces
spawn.Transparency = 1
spawn.CanCollide = false
spawn.Neutral = true
spawn.Parent = room

-- Even, shadowless light: the lab is for judging motion, not mood.
Lighting.ClockTime = 12
Lighting.GeographicLatitude = 0
Lighting.Brightness = 1.6
Lighting.Ambient = Color3.fromRGB(150, 152, 160)
Lighting.OutdoorAmbient = Color3.fromRGB(150, 152, 160)
Lighting.EnvironmentDiffuseScale = 0.4
Lighting.EnvironmentSpecularScale = 0.2
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.6
Lighting.FogEnd = 100000
for _, child in Lighting:GetChildren() do
	child:Destroy()
end

-- ---- avatars -------------------------------------------------------------------------------------
-- The performer is the player's own character. Its look can be swapped so a move is seen on more
-- than one body: "mine", "default" (the blocky character Roblox builds from an empty description)
-- or any user id.
local function describe(kind: string, player: Player): HumanoidDescription?
	if kind == "default" then
		return Instance.new("HumanoidDescription")
	end
	local userId = kind == "mine" and player.UserId or tonumber(kind)
	if not userId then
		return nil
	end
	local ok, description = pcall(function()
		return Players:GetHumanoidDescriptionFromUserId(userId)
	end)
	return ok and description or nil
end

local serverCommands = {}

function serverCommands.avatar(player: Player, kind: string?)
	local description = describe(tostring(kind or "default"), player)
	if not description then
		return "no such avatar: " .. tostring(kind)
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return "no character"
	end
	humanoid:ApplyDescription(description)
	return "avatar " .. tostring(kind or "default")
end

-- scale <height> [width] [depth] [head]: body scale, 1 = normal. For tall, short, wide and narrow avatars.
function serverCommands.scale(player: Player, height: number?, width: number?, depth: number?, head: number?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return "no character"
	end
	local description = humanoid:GetAppliedDescription()
	description.HeightScale = tonumber(height) or 1
	description.WidthScale = tonumber(width) or 1
	description.DepthScale = tonumber(depth) or 1
	description.HeadScale = tonumber(head) or 1
	humanoid:ApplyDescription(description)
	return string.format("scale h%.2f w%.2f d%.2f head%.2f", description.HeightScale, description.WidthScale, description.DepthScale, description.HeadScale)
end

-- reload [name]: reads a data module from disk (through the dev link) and hands the table to the
-- running client, so a number changed in the file is on screen a second later. Only modules that
-- return plain data can be reloaded this way: the client cannot compile code.
local RELOADABLE = {
	huss = "StarterPlayerScripts/Client/HussStyle.luau",
	show1 = "StarterPlayerScripts/Client/Shows/BasicCrossover.luau",
	show2 = "StarterPlayerScripts/Client/Shows/SpinCycle.luau",
	show3 = "StarterPlayerScripts/Client/Shows/AnkleBreaker.luau",
}
local dataEvent = Instance.new("RemoteEvent")
dataEvent.Name = "LabData"
dataEvent.Parent = ReplicatedStorage

function serverCommands.reload(player: Player, name: string?)
	name = name or "huss"
	local file = RELOADABLE[name :: string]
	if not file then
		return "nothing called " .. tostring(name) .. " can be reloaded"
	end
	local response = HttpService:RequestAsync({ Url = LINK_URL .. "/file?path=" .. HttpService:UrlEncode(file), Method = "GET" })
	if not response.Success then
		return "could not read " .. file .. ": " .. tostring(response.StatusCode)
	end
	local chunk, problem = loadstring(response.Body, "=" .. file)
	if not chunk then
		return "does not compile: " .. tostring(problem)
	end
	local data = chunk()
	dataEvent:FireClient(player, name, data)
	return "reloaded " .. file
end

-- grow <k>: Model:ScaleTo(k), the way the game grows a character with rebirths (Cosmetics.luau);
-- 1.48 is the game's `server scenario max`, 1.6 the cap.
function serverCommands.grow(player: Player, k: number?)
	local character = player.Character
	if not character then
		return "no character"
	end
	character:ScaleTo(math.clamp(tonumber(k) or 1, 0.5, 3))
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return string.format("scale %.2f | hip height %.3f", character:GetScale(), humanoid and humanoid.HipHeight or 0)
end

function serverCommands.respawn(player: Player)
	player:LoadCharacter()
	return "respawned"
end

-- ---- the dev link ---------------------------------------------------------------------------------
-- Same protocol as the game's DevService, so tools/devlink.js drives the lab unchanged:
--   node tools/devlink.js send client <command> [args...]
--   node tools/devlink.js send server avatar default
local LINK = LINK_URL
local devEvent = Net.devEvent()

local function postResult(id, ok, value)
	pcall(function()
		HttpService:RequestAsync({
			Url = LINK .. "/result",
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
			Body = HttpService:JSONEncode({ id = id, ok = ok, value = value }),
		})
	end)
end

local function run(command)
	local player = Players:GetPlayers()[1]
	if not player then
		postResult(command.id, false, "no player in the lab yet")
		return
	end
	if command.target == "client" then
		if devEvent then
			devEvent:FireClient(player, command.id, command.cmd, command.args or {})
		end
		return -- the client answers through the Dev remote
	end
	local handler = serverCommands[command.cmd]
	if not handler then
		postResult(command.id, false, "unknown lab server command: " .. tostring(command.cmd))
		return
	end
	local ok, result = pcall(handler, player, table.unpack(command.args or {}))
	postResult(command.id, ok, ok and (result == nil and "ok" or result) or tostring(result))
end

if devEvent then
	devEvent.OnServerEvent:Connect(function(_, command, id, ok, value)
		if command == "__result" then
			postResult(id, ok, value)
		end
	end)
	task.spawn(function()
		while true do
			local ok, response = pcall(function()
				return HttpService:RequestAsync({ Url = LINK .. "/poll", Method = "GET" })
			end)
			if ok and response.Success then
				local decoded, list = pcall(function()
					return HttpService:JSONDecode(response.Body)
				end)
				if decoded and type(list) == "table" then
					for _, command in list do
						task.spawn(run, command)
					end
				end
			else
				task.wait(2)
			end
		end
	end)
end

print("[Lab] animation lab ready")
