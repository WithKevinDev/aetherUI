-- Shared Heartbeat damped harmonic oscillator. Closed-form integration (stable at any dt); springs sleep at rest.
-- Works with numbers and Vector2/Vector3 values.
local RunService = game:GetService("RunService")

local Spring = {}
Spring.__index = Spring
A.Spring = Spring

local active, list, conn = {}, {}, nil

local function mag(v)
	if type(v) == "number" then
		return math.abs(v)
	end
	return v.Magnitude
end

local function tick(dt)
	dt = math.min(dt, 1 / 15)
	local n = 0
	for s in pairs(active) do
		n = n + 1
		list[n] = s
	end
	for i = 1, n do
		local s = list[i]
		list[i] = nil
		if active[s] then
			s:_step(dt)
		end
	end
	if next(active) == nil and conn then
		conn:Disconnect()
		conn = nil
	end
end

local function wake(s)
	active[s] = true
	if not conn then
		conn = RunService.Heartbeat:Connect(tick)
	end
end

function Spring.new(initial, frequency, damping)
	initial = initial or 0
	return setmetatable({
		Value = initial,
		Target = initial,
		Velocity = initial * 0,
		Frequency = frequency or 6,
		Damping = damping or 1,
		Epsilon = 0.001,
		_cbs = {},
		_sleep = {},
	}, Spring)
end

function Spring:_fire()
	local cbs = self._cbs
	for i = 1, #cbs do
		local f = cbs[i]
		if f then
			f(self.Value)
		end
	end
end

function Spring:_step(dt)
	local f, d = self.Frequency, self.Damping
	local goal = self.Target
	local offset = self.Value - goal
	local v = self.Velocity
	local p, nv
	if d == 1 then
		local decay = math.exp(-f * dt)
		p = (offset * (1 + f * dt) + v * dt) * decay + goal
		nv = (v * (1 - f * dt) - offset * (f * f * dt)) * decay
	elseif d < 1 then
		local decay = math.exp(-d * f * dt)
		local c = math.sqrt(1 - d * d)
		local i = math.cos(f * c * dt)
		local j = math.sin(f * c * dt)
		local y = j / c
		p = (offset * (i + y * d) + v * (y / f)) * decay + goal
		nv = (v * (i - y * d) - offset * (y * f)) * decay
	else
		local c = math.sqrt(d * d - 1)
		local r1 = -f * (d + c)
		local r2 = -f * (d - c)
		local co2 = (v - offset * r1) / (2 * f * c)
		local co1 = offset - co2
		local e1 = co1 * math.exp(r1 * dt)
		local e2 = co2 * math.exp(r2 * dt)
		p = e1 + e2 + goal
		nv = e1 * r1 + e2 * r2
	end
	self.Value, self.Velocity = p, nv
	if mag(p - goal) < self.Epsilon and mag(nv) < self.Epsilon * 4 then
		self.Value = goal
		self.Velocity = nv * 0
		active[self] = nil
		self:_fire()
		local s = self._sleep
		for k = 1, #s do
			if s[k] then
				s[k]()
			end
		end
		return
	end
	self:_fire()
end

function Spring:SetTarget(t)
	self.Target = t
	wake(self)
end

function Spring:Snap(v)
	self.Value, self.Target, self.Velocity = v, v, v * 0
	active[self] = nil
	self:_fire()
end

function Spring:Impulse(v)
	self.Velocity = self.Velocity + v
	wake(self)
end

function Spring:OnStep(fn)
	local cbs = self._cbs
	local idx = #cbs + 1
	cbs[idx] = fn
	return function()
		cbs[idx] = false
	end
end

function Spring:OnSleep(fn)
	local s = self._sleep
	local idx = #s + 1
	s[idx] = fn
	return function()
		s[idx] = false
	end
end

function Spring:IsAwake()
	return active[self] == true
end

function Spring:Destroy()
	active[self] = nil
	self._cbs, self._sleep = {}, {}
end
