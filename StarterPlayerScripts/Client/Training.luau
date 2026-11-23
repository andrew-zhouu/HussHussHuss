-- Training zones on the client: knows which zone you are standing in, feeds the HUD's training
-- strip, lights the zone's corner marks and its sign for you, and plays the small cues for
-- walking in, walking out and locking in.
--
-- The server decides what HUSSing is worth (HussService); nothing here changes the numbers.
-- Signs and corner marks are parts the server only tagged (ZoneSign, ZoneGlow): what they show is
-- per player, so it is done here.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Format = require(ReplicatedStorage.Shared.Format)
local Signal = require(ReplicatedStorage.Shared.Signal)
local TrainingZones = require(ReplicatedStorage.Shared.TrainingZones)
local Audio = require(script.Parent.Audio)
local State = require(script.Parent.State)
local VFX = require(script.Parent.VFX)
local Hud = require(script.Parent.UI.Hud)

local Training = {}

Training.zone = nil -- the zone you are standing in (yours or not)
Training.unlocked = false -- ... and you get its bonus
Training.changed = Signal.new() -- (zone?, unlocked, previous zone?)

local localPlayer = Players.LocalPlayer
local LOCKED_GLOW = Color3.fromRGB(110, 34, 44)
local LOCKED_TEXT = Color3.fromRGB(255, 110, 122)

local scenes = {} -- [zone id] = { zone, glows = { part }, signs = { board }, state, level }
local lastCue = 0
local lastZoneId, lastLeft = nil, 0
local announced = false -- the zone you spawn in is shown without a fanfare
local wasLockedIn = false

local function rootPosition(): Vector3?
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and root.Position or nil
end

local function focusLevel(): number
	local upgrades = State.get("upgrades")
	return upgrades and upgrades.focus or 0
end

local function scaled(color: Color3, k: number): Color3
	return Color3.new(color.R * k, color.G * k, color.B * k)
end

-- World dressing ----------------------------------------------------------------------------------------
local function sceneFor(zoneId: string?)
	local zone = TrainingZones.get(zoneId)
	if not zone then
		return nil
	end
	local scene = scenes[zone.id]
	if not scene then
		scene = { zone = zone, glows = {}, signs = {}, state = nil, level = nil, glow = -1 }
		scenes[zone.id] = scene
	end
	return scene
end

local function setGlow(scene, strength: number)
	if math.abs(strength - scene.glow) < 0.02 then
		return
	end
	scene.glow = strength
	local color = strength < 0 and LOCKED_GLOW or scaled(scene.zone.color, strength)
	for _, part in scene.glows do
		part.Color = color
	end
end

local function writeSign(scene, title: string, value: string, valueColor: Color3)
	for _, board in scene.signs do
		for _, gui in board:GetChildren() do
			if gui:IsA("SurfaceGui") then
				local top = gui:FindFirstChild("Label")
				local bottom = gui:FindFirstChild("Line2")
				if top and bottom then
					top.Text = title
					bottom.Text = value
					bottom.TextColor3 = valueColor
				end
			end
		end
	end
end

-- state: "locked" (not yours yet), "idle" (yours, you are elsewhere), "active" (you are in it)
local function refreshScene(scene, force: boolean?)
	local zone = scene.zone
	local unlocked = TrainingZones.unlocked(zone, State.data)
	local state = not unlocked and "locked" or (Training.zone == zone and "active" or "idle")
	local level = focusLevel()
	if not force and state == scene.state and level == scene.level then
		return
	end
	scene.state = state
	scene.level = level
	if state == "locked" then
		setGlow(scene, -1)
		writeSign(scene, "🔒 HUSS ENERGY x" .. tostring(zone.energyMult), string.upper(TrainingZones.requirementText(zone)), LOCKED_TEXT)
	else
		if state == "idle" then
			setGlow(scene, 0.5)
		end
		writeSign(scene, "TRAINING ZONE", "HUSS ENERGY " .. Format.mult(TrainingZones.mult(zone, level)), zone.color)
	end
end

local function refreshScenes(force: boolean?)
	for _, scene in scenes do
		refreshScene(scene, force)
	end
end

local function adopt(instance: Instance, list: string)
	local scene = sceneFor(instance:GetAttribute("Zone"))
	if scene then
		table.insert(scene[list], instance)
		scene.state = nil -- repaint with the newcomer
		scene.glow = -2
	end
end

-- Cues ------------------------------------------------------------------------------------------------
local function onZoneChanged(zone, unlocked: boolean, previous, silent: boolean)
	local clock = os.clock()
	Hud.setTraining(zone, unlocked)
	refreshScenes()
	if silent then
		return
	end
	if clock - lastCue < 0.35 then
		return -- jittering on the line
	end
	if zone then
		-- Stepping straight back in is not news.
		local returning = zone.id == lastZoneId and clock - lastLeft < 1.5
		if unlocked then
			if not returning then
				lastCue = clock
				Audio.play("open", { volume = 0.7 })
				Audio.play("chime", { pitch = 0.92 + 0.12 * zone.order, volume = 0.55 })
				local position = rootPosition()
				if position then
					VFX.ring(Vector3.new(position.X, zone.center.Y + zone.surfaceY + 0.15, position.Z), zone.color, 2, 16, 0.55)
				end
			end
		elseif not returning then
			lastCue = clock
			Audio.play("ding", { pitch = 0.6, volume = 0.5 })
		end
	elseif previous then
		lastZoneId, lastLeft = previous.id, clock
		lastCue = clock
		Audio.play("open", { pitch = 0.72, volume = 0.4 })
	end
end

local function poll()
	if not State.ready then
		return
	end
	local position = rootPosition()
	local zone = position and TrainingZones.at(position) or nil
	local unlocked = zone ~= nil and TrainingZones.unlocked(zone, State.data)
	if zone ~= Training.zone or unlocked ~= Training.unlocked then
		local previous = Training.zone
		Training.zone = zone
		Training.unlocked = unlocked
		onZoneChanged(zone, unlocked, previous, not announced)
		Training.changed:Fire(zone, unlocked, previous)
	end
	announced = position ~= nil or announced
end

function Training.init()
	for _, tag in { "ZoneGlow", "ZoneSign" } do
		local list = tag == "ZoneGlow" and "glows" or "signs"
		for _, instance in CollectionService:GetTagged(tag) do
			adopt(instance, list)
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(instance)
			adopt(instance, list)
		end)
	end
	for _, zone in TrainingZones.list do
		sceneFor(zone.id)
	end

	for _, key in { "zones", "venues", "upgrades" } do
		State.changed(key):Connect(function()
			-- Earning a zone while standing in it counts as walking in.
			poll()
			refreshScenes()
			Hud.setTraining(Training.zone, Training.unlocked)
		end)
	end
	State.onReady(function()
		poll()
		refreshScenes(true)
	end)

	local timer = 0
	RunService.Heartbeat:Connect(function(dt)
		timer += dt
		if timer >= 0.1 then
			timer = 0
			poll()
			refreshScenes()
		end
		-- The zone you are training in glows with the meter.
		local zone = Training.zone
		if zone and Training.unlocked then
			local focus = State.get("focus") or 0
			local scene = scenes[zone.id]
			if scene then
				local pulse = focus >= 0.99 and (0.92 + 0.08 * math.sin(os.clock() * 6)) or 1
				setGlow(scene, (0.62 + 0.38 * focus) * pulse)
			end
			local lockedIn = focus >= 0.99
			if lockedIn and not wasLockedIn and os.clock() - lastCue > 0.6 then
				Audio.play("ding", { pitch = 1.35, volume = 0.6 })
				Hud.trainingLockedIn()
			end
			wasLockedIn = lockedIn
		else
			wasLockedIn = false
		end
	end)
end

return Training
