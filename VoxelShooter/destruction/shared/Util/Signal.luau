local Connection = {}
Connection.__index = Connection

function Connection.new(signal, callback)
	return setmetatable({
		_connected = true,
		_signal = signal,
		_callback = callback,
		_next = false,
	}, Connection)
end

function Connection:Disconnect()
	if not self._connected then
		return
	end
	self._connected = false

	local signal = self._signal
	if signal._head == self then
		signal._head = self._next
	else
		local current = signal._head
		while current and current._next ~= self do
			current = current._next
		end
		if current then
			current._next = self._next
		end
	end
end

local Signal = {}
Signal.__index = Signal

function Signal.new()
	return setmetatable({ _head = false }, Signal)
end

function Signal:Connect(callback)
	local connection = Connection.new(self, callback)
	connection._next = self._head
	self._head = connection
	return connection
end

function Signal:Once(callback)
	local connection
	connection = self:Connect(function(...)
		connection:Disconnect()
		callback(...)
	end)
	return connection
end

function Signal:Fire(...)
	local current = self._head
	while current do
		if current._connected then
			task.spawn(current._callback, ...)
		end
		current = current._next
	end
end

function Signal:Wait()
	local thread = coroutine.running()
	local connection
	connection = self:Connect(function(...)
		connection:Disconnect()
		task.spawn(thread, ...)
	end)
	return coroutine.yield()
end

function Signal:DisconnectAll()
	self._head = false
end

function Signal:Destroy()
	self:DisconnectAll()
end

return Signal
