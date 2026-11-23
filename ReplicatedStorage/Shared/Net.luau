-- Remote definitions. The server creates them once; clients wait for them.
--
-- Client -> server events:
--   Huss(count)                 batched taps since the last send
--   ShowOffRequest()            ask to show off (must be on the stage with enough energy)
--   Cheer()                     hype up another player's show-off
--   Dev(command, ...)           Studio-only test hooks (remote does not exist in live servers)
-- Server -> client events:
--   Sync(patch)                 shallow patch of the owner's state
--   ShowOff(info, result?)      someone started a show-off (result only for the performer)
--   PartyState(snapshot)        crowd state for late joiners / event changes
--   Notify(kind, payload)       toasts and one-off events
-- Client -> server function:
--   Action(name, ...)           purchases and claims; returns ok, message

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EVENTS = { "Huss", "ShowOffRequest", "Cheer", "Sync", "ShowOff", "PartyState", "Notify" }
local FUNCTIONS = { "Action" }

local Net = {}

local folder

if RunService:IsServer() then
	folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		for _, name in EVENTS do
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
		for _, name in FUNCTIONS do
			local remote = Instance.new("RemoteFunction")
			remote.Name = name
			remote.Parent = folder
		end
		if RunService:IsStudio() then
			local dev = Instance.new("RemoteEvent")
			dev.Name = "Dev"
			dev.Parent = folder
		end
		folder.Parent = ReplicatedStorage
	end
else
	folder = ReplicatedStorage:WaitForChild("Remotes")
end

function Net.event(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

function Net.func(name: string): RemoteFunction
	return folder:WaitForChild(name) :: RemoteFunction
end

-- Studio-only remote; nil in live servers.
function Net.devEvent(): RemoteEvent?
	if not RunService:IsStudio() then
		return nil
	end
	return folder:WaitForChild("Dev", 5) :: RemoteEvent?
end

return Net
