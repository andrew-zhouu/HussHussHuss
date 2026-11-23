-- Server -> client one-off events: toasts, rank-ups, unlocks, cheers, town lock-in, party state.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local Audio = require(script.Parent.Audio)
local Crowd = require(script.Parent.Crowd)
local VFX = require(script.Parent.VFX)
local WorldFX = require(script.Parent.WorldFX)
local Hud = require(script.Parent.UI.Hud)

local Notifications = {}

local localPlayer = Players.LocalPlayer
local townToken = 0

local function serverNow()
	return workspace:GetServerTimeNow()
end

local function startTownMode(untilTime: number)
	local remaining = untilTime - serverNow()
	if remaining <= 0 then
		return
	end
	townToken += 1
	local token = townToken
	WorldFX.setTownMode(true)
	Audio.setLockedMode(true)
	task.delay(remaining, function()
		if townToken == token then
			WorldFX.setTownMode(false)
			Audio.setLockedMode(false)
		end
	end)
end

local handlers = {}

function handlers.toast(payload)
	Hud.toast(payload.text, payload.tone)
end

function handlers.rank(payload)
	local rank = Config.Ranks[payload.index]
	Hud.banner("RANK UP!", string.upper(payload.name) .. string.format("   ·   +%d%% HUSS Power", math.floor((payload.index - 1) * Config.RANK_POWER_BONUS * 100)), rank and rank.color or nil, 2.8)
	Audio.play("shimmer")
	VFX.flash(rank and rank.color or Color3.new(1, 1, 1), 0.18, 0.5)
end

function handlers.unlock(payload)
	Hud.banner(string.upper(payload.name), payload.kind == "ball" and "NEW BASKETBALL UNLOCKED" or "NEW SHOW-OFF MOVE LEARNED", Color3.fromRGB(255, 205, 80), 2.4)
	Audio.play("shimmer")
end

function handlers.cheer(payload)
	if payload.to == localPlayer.UserId then
		Hud.toast(string.format("🔥 %s hyped you up!  +%s HUSS Power", payload.fromName, Format.number(payload.bonus)), "good")
		Audio.play("chime", { pitch = 1.2 })
	elseif payload.from == localPlayer.UserId then
		Hud.toast("🔥 You caught the hype!  +HUSS Energy", "good")
		Audio.play("chime", { pitch = 1.2 })
	end
end

function handlers.town(payload)
	Hud.banner("THE WHOLE TOWN IS LOCKED IN", string.format("%s converted the entire party!  Everyone earns x%s HUSS Power for %ds", payload.by, tostring(payload.mult), payload.seconds), Color3.fromRGB(255, 140, 40), 4.5)
	Audio.play("boom")
	Audio.play("shimmer")
	VFX.flash(Color3.fromRGB(255, 160, 60), 0.35, 0.9)
	startTownMode(serverNow() + payload.seconds)
end

function handlers.rebirth(payload)
	if payload.uid == localPlayer.UserId then
		Hud.banner("LOCKED IN", string.format("Level %d   ·   %s", payload.level, payload.form), Color3.fromRGB(255, 80, 95), 3.6)
		Audio.play("boom")
		VFX.flash(Color3.fromRGB(255, 90, 90), 0.5, 1)
	else
		Hud.toast(string.format("🔒 %s just LOCKED IN (level %d)", payload.name, payload.level), "info")
	end
end

function handlers.serverHype(payload)
	Hud.banner("SERVER HYPE!", string.format("%s boosted everyone: x%s HUSS Power for %d minutes", payload.by, tostring(payload.mult), payload.minutes), Color3.fromRGB(255, 70, 170), 4)
	Audio.play("shimmer")
end

function handlers.reward(payload)
	Hud.banner(payload.title or "REWARD!", payload.text, Color3.fromRGB(255, 205, 80), 2.6)
	Audio.play("chime")
end

function Notifications.init()
	Net.event("Notify").OnClientEvent:Connect(function(kind, payload)
		local handler = handlers[kind]
		if handler then
			handler(payload or {})
		end
	end)
	Net.event("PartyState").OnClientEvent:Connect(function(snapshot)
		Crowd.applySnapshot(snapshot)
		if snapshot.townUntil and snapshot.townUntil > serverNow() then
			startTownMode(snapshot.townUntil)
		end
	end)
end

return Notifications
