-- Tiny signal: Connect / Fire / Disconnect. Handlers run in their own threads so one error
-- (or yield) never blocks the others.

local Signal = {}
Signal.__index = Signal

function Signal.new()
	return setmetatable({ handlers = {} }, Signal)
end

function Signal:Connect(handler)
	local connection = { handler = handler, connected = true }
	table.insert(self.handlers, connection)
	local signal = self
	function connection:Disconnect()
		if not self.connected then
			return
		end
		self.connected = false
		local index = table.find(signal.handlers, self)
		if index then
			table.remove(signal.handlers, index)
		end
	end
	return connection
end

function Signal:Fire(...)
	for _, connection in table.clone(self.handlers) do
		if connection.connected then
			task.spawn(connection.handler, ...)
		end
	end
end

return Signal
