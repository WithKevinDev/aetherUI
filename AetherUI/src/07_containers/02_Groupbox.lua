-- Lensed glass section card with icon header and animated collapse.
local Collapsible = {}
A.Collapsible = Collapsible

-- clip: fixed-height clipping frame, inner: auto-sized content frame. Height follows content * spring alpha.
function Collapsible.Make(clip, inner, startOpen)
	local sp = A.Spring.new(startOpen == false and 0 or 1, 11, 1)
	local c = {Spring = sp, Open = startOpen ~= false}
	clip.ClipsDescendants = true
	local function apply()
		local h = inner.AbsoluteSize.Y / A.Gui.Scale
		clip.Size = UDim2.new(1, 0, 0, math.floor(h * sp.Value + 0.5))
		clip.Visible = sp.Value > 0.01
	end
	sp:OnStep(apply)
	inner:GetPropertyChangedSignal("AbsoluteSize"):Connect(apply)
	function c.Set(open)
		c.Open = open
		sp:SetTarget(open and 1 or 0)
	end
	apply()
	return c
end

local GB = {}
GB.__index = GB
A.Groupbox = GB

local META = {
	__index = function(t, k)
		local v = GB[k]
		if v ~= nil then
			return v
		end
		return A.Mixin[k]
	end,
}

function GB.new(column, name, icon, tab)
	local UI, TE = A.UI, A.ThemeEngine
	local self = setmetatable({Tab = tab, Name = name, Order = 0, Collapsed = false}, META)
	local card = A.NineSlice.Create(column, {
		Name = "Groupbox_" .. tostring(name),
		Size = UDim2.new(1, 0, 0, 0),
		Auto = true,
		Radius = 10,
		ColorKey = "Colors.Surface",
		TransKey = "Transparency.Surface",
	})
	self.Card, self.Holder = card, card.Holder
	UI.List(card.Body, 0)
	local header = UI.New("TextButton", {Name = "Header", Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 1, ZIndex = 2}, card.Body)
	local x = 12
	if icon then
		A.Icons.Create(header, icon, 16, "Colors.Accent", {Position = UDim2.new(0, 12, 0.5, -8)})
		x = 34
	end
	UI.Label(header, name, "Title", 13, "Colors.Text", {Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -x - 34, 1, 0)})
	self.Chevron = UI.Label(header, "\u{25BC}", "Small", 9, "Colors.SubText", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(14, 14), TextXAlignment = Enum.TextXAlignment.Center})
	local line = UI.New("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, 0), Size = UDim2.new(1, -20, 0, 1), BackgroundTransparency = 0.8}, header)
	TE.Bind(line, "BackgroundColor3", "Colors.Stroke")
	local clip = UI.New("Frame", {Name = "Clip", Size = UDim2.new(1, 0, 0, 0), LayoutOrder = 2}, card.Body)
	self.Container = UI.New("Frame", {Name = "Container", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y}, clip)
	UI.Padding(self.Container, 10, 10, 10, 10)
	UI.List(self.Container, 6)
	self.Collapse = Collapsible.Make(clip, self.Container, true)
	self.Collapse.Spring:OnStep(function(a)
		self.Chevron.Rotation = -90 * (1 - a)
	end)
	header.MouseButton1Click:Connect(function()
		self:SetCollapsed(not self.Collapsed)
	end)
	return self
end

function GB:_NextOrder()
	self.Order = self.Order + 1
	return self.Order
end

function GB:SetCollapsed(c)
	self.Collapsed = c
	self.Collapse.Set(not c)
end

function GB:SetVisible(v)
	self.Holder.Visible = v
end

function GB:Destroy()
	self.Holder:Destroy()
end
