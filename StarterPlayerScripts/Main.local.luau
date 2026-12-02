-- HUSS HUSS HUSS Simulator — client bootstrap (Genko Studios).

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Client = script.Parent:WaitForChild("Client")
local UI = Client:WaitForChild("UI")

local function boot(container: Instance, name: string)
	local ok, result = xpcall(function()
		local module = require(container:WaitForChild(name))
		if type(module) == "table" and module.init then
			module.init()
		end
		return module
	end, debug.traceback)
	if not ok then
		warn(string.format("[Client] %s failed: %s", name, tostring(result)))
	end
end

local started = os.clock()
boot(Client, "State")
boot(Client, "VFX")
boot(Client, "Audio")
boot(Client, "Crowd")
boot(Client, "WorldFX")
boot(Client, "CharacterFX")
boot(Client, "VenueScene")
boot(Client, "HussController")
boot(UI, "Hud")
boot(UI, "Panels")
boot(UI, "BallCollection")
boot(UI, "MovesWindow")
boot(UI, "LockInWindow")
boot(UI, "Rewards")
boot(UI, "Store")
boot(UI, "VenueUI")
boot(UI, "UpgradesWindow")
boot(UI, "RewardsWindow")
boot(UI, "VenuesWindow")
boot(UI, "TitlesWindow")
boot(Client, "Training")
boot(Client, "ShowOffController")
boot(Client, "HussFeel")
boot(Client, "ShowFeel")
boot(Client, "CrowdReact")
boot(Client, "VenueMusic")
boot(Client, "Soundscape")
boot(Client, "Notifications")
boot(UI, "Onboarding")
boot(UI, "Intro")
boot(Client, "DevTools")
print(string.format("[Client] ready in %.0f ms", (os.clock() - started) * 1000))
