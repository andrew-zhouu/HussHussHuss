-- Animation lab: client bootstrap. Loads only what animation needs from the game, then the lab.

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Client = script.Parent.Parent:WaitForChild("Client")

local function boot(container: Instance, name: string)
	local ok, result = xpcall(function()
		local module = require(container:WaitForChild(name))
		if type(module) == "table" and module.init then
			module.init()
		end
		return module
	end, debug.traceback)
	if not ok then
		warn(string.format("[Lab] %s failed: %s", name, tostring(result)))
	end
end

boot(Client, "State")
boot(Client, "VFX")
boot(Client, "Audio")
boot(Client, "CharacterFX")
boot(script.Parent, "Lab")
print("[Lab] client ready")
