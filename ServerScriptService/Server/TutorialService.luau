-- The first-time tutorial's server side (build spec sections 5 and 7):
--   skipTutorial   the SKIP TUTORIAL pill's request: profile.tutorial becomes DONE if it is lower; nothing else changes
--                  (no energy, no power, nothing granted, nothing taken)
--   the funnel     AnalyticsService:LogOnboardingFunnelStepEvent, once per player per step, in a pcall (it records
--                  nothing in Studio): 1 joined new, 2 first HUSS, 3 energy ready, 4 on a stage, 5 first SHOW OFF,
--                  6 first upgrade; a custom event for a skip with the step it happened at.
-- The steps are read from the profile a few times a second, so the services that move the tutorial on need no
-- hooks of their own.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Actions = require(script.Parent.Actions)
local Profiles = require(script.Parent.Profiles)

local TutorialService = {}

local T = Config.Tutorial
local STEPS = { "Joined new", "First HUSS", "Energy ready", "On a stage", "First SHOW OFF", "First upgrade" }
local logged = {} -- [Player] = { [step] = true, new = bool }
TutorialService.log = {} -- the last few funnel steps (Studio: what would have been sent)

local function funnel(player: Player, step: number)
	local mine = logged[player]
	if not mine or mine[step] then
		return
	end
	mine[step] = true
	table.insert(TutorialService.log, string.format("%s %d %s", player.Name, step, STEPS[step]))
	if #TutorialService.log > 40 then
		table.remove(TutorialService.log, 1)
	end
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, STEPS[step])
	end)
end

local function skipTutorial(session, phase)
	local profile = session.profile
	local at = profile.tutorial
	if profile.tutorial < T.DONE then
		profile.tutorial = T.DONE
		Profiles.dirty(session, "tutorial")
	end
	local player = session.player
	if #TutorialService.log < 200 then -- (a test aid; capped so repeated requests cannot grow it)
		table.insert(TutorialService.log, string.format("%s skip at step %d (%s)", player.Name, at, tostring(phase)))
	end
	pcall(function()
		AnalyticsService:LogCustomEvent(player, "TutorialSkipped", at, {
			[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = type(phase) == "string" and string.sub(phase, 1, 16) or "?",
		})
	end)
	return true, nil
end

local function check(player: Player, session)
	local mine = logged[player]
	local profile = session.profile
	if not mine then
		-- First seen: a new player only (the funnel is for first sessions).
		local new = profile.tutorial == T.HUSS and (profile.stats.husses or 0) == 0
		mine = { new = new }
		logged[player] = mine
		if not new then
			return
		end
		funnel(player, 1)
	end
	if not mine.new then
		return
	end
	if (profile.stats.husses or 0) > 0 then
		funnel(player, 2)
	end
	if profile.tutorial >= T.WALK then
		funnel(player, 3)
	end
	if profile.tutorial >= T.SHOW or session.inShowZone then
		if profile.tutorial >= T.WALK then
			funnel(player, 4)
		end
	end
	if profile.tutorial >= T.UPGRADE or (profile.stats.showOffs or 0) > 0 then
		funnel(player, 5)
	end
	if profile.tutorial >= T.DONE and (profile.stats.upgradesBought or 0) > 0 then
		funnel(player, 6)
	end
end

function TutorialService.init()
	Actions.register("skipTutorial", skipTutorial)
	Players.PlayerRemoving:Connect(function(player)
		logged[player] = nil
	end)
	local timer = 0
	RunService.Heartbeat:Connect(function(dt)
		timer += dt
		if timer < 0.5 then
			return
		end
		timer = 0
		for player, session in Profiles.sessions do
			local ok, err = pcall(check, player, session)
			if not ok then
				warn("[TutorialService] " .. tostring(err))
			end
		end
	end)
end

return TutorialService
