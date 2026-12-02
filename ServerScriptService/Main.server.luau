-- HUSS HUSS HUSS Simulator — server bootstrap (Genko Studios).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Server = script.Parent:WaitForChild("Server")

-- Remotes first so clients never wait on them.
require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))

local function boot(name: string)
	local ok, result = xpcall(function()
		local module = require(Server:WaitForChild(name))
		if module.init then
			module.init()
		elseif module.build then
			module.build()
		end
		return module
	end, debug.traceback)
	if not ok then
		warn(string.format("[Boot] %s failed: %s", name, tostring(result)))
		return nil
	end
	return result
end

local started = os.clock()
boot("WorldBuilder")
boot("DataService")
boot("PartyService")
boot("HussService")
boot("Actions")
boot("ShopService")
boot("RetentionService")
boot("TutorialService")
boot("Monetization")
boot("Leaderboards")
boot("DevService")
boot("Profiles") -- last: starts loading players once every service is listening
print(string.format("[Boot] HUSS HUSS HUSS Simulator server ready in %.0f ms", (os.clock() - started) * 1000))
