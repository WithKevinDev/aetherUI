-- Frame-budgeted task scheduler plus debounce / throttle helpers.
local RunService = game:GetService("RunService")

local S = {Budget = 0.004}
A.Scheduler = S

local queue, head, tail, conn = {}, 1, 0, nil

local function pump()
	local t0 = os.clock()
	while head <= tail do
		local fn = queue[head]
		queue[head] = nil
		head = head + 1
		local ok, err = pcall(fn)
		if not ok then
			warn("[AetherUI] scheduled task failed: " .. tostring(err))
		end
		if os.clock() - t0 > S.Budget then
			break
		end
	end
	if head > tail then
		head, tail = 1, 0
		if conn then
			conn:Disconnect()
			conn = nil
		end
	end
end

function S.Defer(fn)
	tail = tail + 1
	queue[tail] = fn
	if not conn then
		conn = RunService.Heartbeat:Connect(pump)
	end
end

function S.NextFrame(fn)
	RunService.Heartbeat:Once(fn)
end

function S.Debounce(fn, wait)
	local token = 0
	return function(...)
		token = token + 1
		local mine, args = token, table.pack(...)
		task.delay(wait or 0.15, function()
			if mine == token and not Library.Unloaded then
				fn(table.unpack(args, 1, args.n))
			end
		end)
	end
end

function S.Throttle(fn, interval)
	local last = 0
	return function(...)
		local now = os.clock()
		if now - last >= (interval or 0.1) then
			last = now
			fn(...)
		end
	end
end

function S.Every(interval, fn)
	local alive = true
	task.spawn(function()
		while alive and not Library.Unloaded do
			fn()
			task.wait(interval)
		end
	end)
	return {
		Stop = function()
			alive = false
		end,
	}
end

Library.Maid:Give(function()
	if conn then
		conn:Disconnect()
		conn = nil
	end
end)
