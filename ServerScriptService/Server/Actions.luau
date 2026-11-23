-- Dispatcher for the "Action" RemoteFunction (purchases, claims, settings).
-- Handlers are registered by the services and always run with a loaded session.
-- handler(session, ...) -> ok: boolean, message: string?

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Profiles = require(script.Parent.Profiles)

local Actions = {}

local handlers = {}
local budgets = {} -- [Player] = { tokens, clock }

local RATE = 12 -- actions per second
local BURST = 24

function Actions.register(name: string, handler)
	handlers[name] = handler
end

-- Runs an action directly (server-side callers and Studio test hooks).
function Actions.run(session, name: string, ...)
	local handler = handlers[name]
	if not handler then
		return false, "Unknown action"
	end
	return handler(session, ...)
end

function Actions.init()
	Net.func("Action").OnServerInvoke = function(player, name, ...)
		if type(name) ~= "string" then
			return false, "Bad request"
		end
		local session = Profiles.get(player)
		if not session then
			return false, "Still loading..."
		end
		local now = os.clock()
		local budget = budgets[player]
		if not budget then
			budget = { tokens = BURST, clock = now }
			budgets[player] = budget
		end
		budget.tokens = math.min(BURST, budget.tokens + (now - budget.clock) * RATE)
		budget.clock = now
		if budget.tokens < 1 then
			return false, "Slow down!"
		end
		budget.tokens -= 1

		local handler = handlers[name]
		if not handler then
			return false, "Unknown action"
		end
		local ok, result, message = pcall(handler, session, ...)
		if not ok then
			warn(string.format("[Actions] %s failed for %s: %s", name, player.Name, tostring(result)))
			return false, "Something went wrong"
		end
		return result == true, message
	end

	game:GetService("Players").PlayerRemoving:Connect(function(player)
		budgets[player] = nil
	end)
end

return Actions
