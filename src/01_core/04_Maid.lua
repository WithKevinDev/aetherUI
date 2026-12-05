-- Maid / Janitor: tracks connections, instances, threads, functions and nested maids for leak-free cleanup.
local Maid = {}
Maid.__index = Maid
A.Maid = Maid

function Maid.new()
	return setmetatable({_t = {}, _k = {}}, Maid)
end

local function clean(t)
	local ty = typeof(t)
	if ty == "RBXScriptConnection" then
		t:Disconnect()
	elseif ty == "Instance" then
		t:Destroy()
	elseif ty == "thread" then
		pcall(task.cancel, t)
	elseif ty == "function" then
		t()
	elseif ty == "table" then
		if t.Disconnect then
			t:Disconnect()
		elseif t.Destroy then
			t:Destroy()
		elseif t.Clean then
			t:Clean()
		end
	end
end

function Maid:Give(item)
	table.insert(self._t, item)
	return item
end
Maid.Add = Maid.Give

function Maid:Set(key, item)
	local old = self._k[key]
	if old then
		pcall(clean, old)
	end
	self._k[key] = item
	return item
end

function Maid:Sub()
	local m = Maid.new()
	self:Give(m)
	return m
end

function Maid:Clean()
	local list, keyed = self._t, self._k
	self._t, self._k = {}, {}
	for i = #list, 1, -1 do
		pcall(clean, list[i])
	end
	for _, v in pairs(keyed) do
		pcall(clean, v)
	end
end
Maid.Destroy = Maid.Clean

Library.Maid = Maid.new()
Library.OnUnloadSignal = A.Signal.new()

function Library:OnUnload(cb)
	return self.OnUnloadSignal:Connect(cb)
end

function Library:Unload()
	if self.Unloaded then
		return
	end
	self.Unloaded = true
	self.OnUnloadSignal:Fire()
	self.Maid:Clean()
	for _, store in ipairs({self.Options, self.Toggles, self.Labels, self.Buttons}) do
		for k in pairs(store) do
			store[k] = nil
		end
	end
end
