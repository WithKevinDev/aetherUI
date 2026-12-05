-- Lightweight signal / event emitter.
local Signal = {}
Signal.__index = Signal
A.Signal = Signal

local Conn = {}
Conn.__index = Conn

function Conn:Disconnect()
	if not self.Connected then
		return
	end
	self.Connected = false
	local h = self._sig._h
	for i = 1, #h do
		if h[i] == self then
			table.remove(h, i)
			break
		end
	end
end
Conn.Destroy = Conn.Disconnect

function Signal.new()
	return setmetatable({_h = {}, _destroyed = false}, Signal)
end

function Signal:Connect(fn)
	local c = setmetatable({Connected = true, _fn = fn, _sig = self}, Conn)
	table.insert(self._h, c)
	return c
end

function Signal:Once(fn)
	local c
	c = self:Connect(function(...)
		c:Disconnect()
		fn(...)
	end)
	return c
end

function Signal:Wait()
	local co = coroutine.running()
	self:Once(function(...)
		task.spawn(co, ...)
	end)
	return coroutine.yield()
end

function Signal:Fire(...)
	local h = self._h
	local n = #h
	if n == 0 then
		return
	end
	local snap = table.create(n)
	for i = 1, n do
		snap[i] = h[i]
	end
	for i = 1, n do
		local c = snap[i]
		if c.Connected then
			local ok, err = pcall(c._fn, ...)
			if not ok then
				warn("[AetherUI] signal handler error: " .. tostring(err))
			end
		end
	end
end

function Signal:DisconnectAll()
	for i = #self._h, 1, -1 do
		self._h[i].Connected = false
		self._h[i] = nil
	end
end

function Signal:Destroy()
	self._destroyed = true
	self:DisconnectAll()
end
