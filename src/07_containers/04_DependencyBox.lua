-- Spring-animated container that opens only while its dependencies (toggle / dropdown states) are satisfied.
local DB = {}
DB.__index = DB
A.DependencyBox = DB

local META = {
	__index = function(t, k)
		local v = DB[k]
		if v ~= nil then
			return v
		end
		return A.Mixin[k]
	end,
}

function DB.new(parent)
	local UI = A.UI
	local self = setmetatable({Tab = parent.Tab, Order = 0, Dependencies = {}}, META)
	self.Holder = UI.New("Frame", {Name = "DependencyBox", Size = UDim2.new(1, 0, 0, 0), LayoutOrder = parent:_NextOrder()}, parent.Container)
	self.Container = UI.New("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y}, self.Holder)
	UI.List(self.Container, 6)
	self.Collapse = A.Collapsible.Make(self.Holder, self.Container, false)
	return self
end

function DB:_NextOrder()
	self.Order = self.Order + 1
	return self.Order
end

local function satisfied(el, expected)
	local v = el.Value
	if type(v) == "table" then
		return v[expected] == true
	end
	return v == expected
end

function DB:Update()
	local ok = true
	for _, dep in ipairs(self.Dependencies) do
		if not dep[1] or not satisfied(dep[1], dep[2]) then
			ok = false
			break
		end
	end
	self.Visible = ok
	self.Collapse.Set(ok)
end

function DB:SetupDependencies(deps)
	self.Dependencies = deps
	for _, dep in ipairs(deps) do
		if dep[1] and dep[1].OnChanged then
			dep[1]:OnChanged(function()
				self:Update()
			end)
		end
	end
	self:Update()
end

function A.Mixin:AddDependencyBox()
	return DB.new(self)
end
