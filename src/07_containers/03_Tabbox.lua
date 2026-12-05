-- Nested sub-tabs inside one glass card with a spring-driven underline.
local TB = {}
TB.__index = TB
A.Tabbox = TB

local SUB_META = {
	__index = function(t, k)
		local v = rawget(t, "_cls")[k]
		if v ~= nil then
			return v
		end
		return A.Mixin[k]
	end,
}

local Sub = {}
Sub.__index = Sub

function Sub:_NextOrder()
	self.Order = self.Order + 1
	return self.Order
end

function Sub:Show()
	self.Tabbox:_Select(self)
end

function TB.new(column, tab, name)
	local UI, TE = A.UI, A.ThemeEngine
	local self = setmetatable({Tab = tab, Subs = {}, Active = nil}, TB)
	local card = A.NineSlice.Create(column, {Name = "Tabbox", Size = UDim2.new(1, 0, 0, 0), Auto = true, Radius = 10})
	self.Holder = card.Holder
	UI.List(card.Body, 0)
	self.Header = UI.New("Frame", {Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 1}, card.Body)
	self.Line = UI.New("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 1), BackgroundTransparency = 0.8}, self.Header)
	TE.Bind(self.Line, "BackgroundColor3", "Colors.Stroke")
	self.Underline = UI.New("Frame", {AnchorPoint = Vector2.new(0, 1), Size = UDim2.new(0, 0, 0, 2), Position = UDim2.fromScale(0, 1), BackgroundTransparency = 0, ZIndex = 3}, self.Header)
	UI.Corner(self.Underline, "full")
	local g = UI.New("UIGradient", {}, self.Underline)
	TE.BindAccentGradient(g)
	self.Pos = A.Spring.new(0, 13, 0.85)
	self.Pos:OnStep(function(i)
		local n = math.max(#self.Subs, 1)
		self.Underline.Position = UDim2.new(i / n, 6, 1, 0)
		self.Underline.Size = UDim2.new(1 / n, -12, 0, 2)
	end)
	self.Pages = UI.New("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2}, card.Body)
	return self
end

function TB:AddTab(name)
	local UI = A.UI
	local sub = setmetatable({_cls = Sub, Tab = self.Tab, Tabbox = self, Name = name, Order = 0}, SUB_META)
	sub.Button = UI.New("TextButton", {Name = name, ZIndex = 2}, self.Header)
	sub.Label = UI.Label(sub.Button, name, "Bold", 12, "Colors.SubText", {TextXAlignment = Enum.TextXAlignment.Center})
	sub.Container = UI.New("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false}, self.Pages)
	UI.Padding(sub.Container, 10, 10, 10, 10)
	UI.List(sub.Container, 6)
	table.insert(self.Subs, sub)
	local n = #self.Subs
	for i, s in ipairs(self.Subs) do
		s.Button.Size = UDim2.new(1 / n, 0, 1, -2)
		s.Button.Position = UDim2.new((i - 1) / n, 0, 0, 0)
	end
	sub.Button.MouseButton1Click:Connect(function()
		A.Sound.Play("Click")
		self:_Select(sub)
	end)
	if n == 1 then
		self:_Select(sub)
		self.Pos:Snap(0)
	end
	return sub
end

function TB:_Select(sub)
	self.Active = sub
	for i, s in ipairs(self.Subs) do
		local on = s == sub
		s.Container.Visible = on
		A.Tween.To(s.Label, 0.2, {TextColor3 = A.ThemeEngine.Get(on and "Colors.Text" or "Colors.SubText")})
		if on then
			self.Pos:SetTarget(i - 1)
		end
	end
end
