-- Collapsible sidebar. Tabs are laid out manually so each button rides its own spring:
-- the active indicator pill glides, and buttons can be dragged to reorder with magnetic snapping.
local SB = {}
SB.__index = SB
A.Sidebar = SB

local W_OPEN, W_CLOSED, ITEM_H, GAP = 172, 54, 36, 4

function SB.Create(window)
	local UI, TE, Spring = A.UI, A.ThemeEngine, A.Spring
	local self = setmetatable({Window = window, Items = {}, Collapsed = false, Width = W_OPEN}, SB)
	self.Frame = UI.New("Frame", {Name = "Sidebar", Size = UDim2.new(0, W_OPEN, 1, 0)}, window.Main)
	local line = UI.New("Frame", {Position = UDim2.new(1, -1, 0, 8), Size = UDim2.new(0, 1, 1, -16), BackgroundTransparency = 0.7}, self.Frame)
	TE.Bind(line, "BackgroundColor3", "Colors.Stroke")
	self.Scroll = UI.New("ScrollingFrame", {
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(1, -16, 1, -70),
		ScrollBarThickness = 0,
		ClipsDescendants = true,
	}, self.Frame)
	self.Indicator = UI.New("Frame", {Size = UDim2.new(1, 0, 0, ITEM_H), BackgroundTransparency = 0.82, ZIndex = 1}, self.Scroll)
	UI.Corner(self.Indicator, 9)
	TE.Bind(self.Indicator, "BackgroundColor3", "Colors.Accent")
	local bar = UI.New("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(3, 16), BackgroundTransparency = 0, ZIndex = 2}, self.Indicator)
	UI.Corner(bar, "full")
	local g = UI.New("UIGradient", {Rotation = 90}, bar)
	TE.BindAccentGradient(g)

	self.IndSpring = Spring.new(0, 12, 0.75)
	self.IndSpring:OnStep(function(y)
		self.Indicator.Position = UDim2.fromOffset(0, y)
	end)

	self.Footer = UI.Label(self.Frame, window.Footer, "Small", 11, "Colors.SubText", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 14, 1, -42),
		Size = UDim2.new(1, -24, 0, 14),
	})
	self.Footer.Visible = window.Footer ~= ""

	local toggle = UI.New("TextButton", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, 28)}, self.Frame)
	local tbg = UI.Surface(toggle, {Size = UDim2.fromScale(1, 1), ZIndex = 1}, "Colors.Surface2", "Transparency.Surface2", 8)
	UI.Label(tbg, "\u{2039}\u{203A}", "Bold", 13, "Colors.SubText", {TextXAlignment = Enum.TextXAlignment.Center})
	toggle.MouseButton1Click:Connect(function()
		self:SetCollapsed(not self.Collapsed)
	end)

	self.WidthSpring = Spring.new(W_OPEN, 11, 1)
	self.WidthSpring:OnStep(function(w)
		self.Width = w
		self.Frame.Size = UDim2.new(0, w, 1, 0)
		local open = w > 110
		for _, it in ipairs(self.Items) do
			it.Label.Visible = open
		end
		self.Footer.Visible = open and window.Footer ~= ""
		window:_Layout()
	end)
	return self
end

function SB:SetFooter(t)
	self.Footer.Text = t
	self.Footer.Visible = t ~= "" and not self.Collapsed
end

function SB:SetCollapsed(c)
	self.Collapsed = c
	self.WidthSpring:SetTarget(c and W_CLOSED or W_OPEN)
end

function SB:_Relayout()
	local list = self.Window.TabList
	for i, tab in ipairs(list) do
		local it = tab._sb
		if it then
			it.Index = i
			it.TargetY = (i - 1) * (ITEM_H + GAP)
			if not it.Dragging then
				it.Spring:SetTarget(it.TargetY)
			end
		end
	end
	self.Scroll.CanvasSize = UDim2.fromOffset(0, #list * (ITEM_H + GAP))
	if self.Window.ActiveTab and self.Window.ActiveTab._sb then
		self.IndSpring:SetTarget(self.Window.ActiveTab._sb.TargetY)
	end
end

function SB:Add(tab)
	local UI, TE, Spring, Gui = A.UI, A.ThemeEngine, A.Spring, A.Gui
	local it = {Tab = tab, Index = #self.Items + 1, TargetY = 0, Dragging = false}
	local btn = UI.New("TextButton", {Name = tab.Name, Size = UDim2.new(1, 0, 0, ITEM_H), ZIndex = 3}, self.Scroll)
	it.Button = btn
	local hover = UI.New("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1}, btn)
	UI.Corner(hover, 9)
	TE.Bind(hover, "BackgroundColor3", "Colors.Text")
	it.Icon = A.Icons.Create(btn, tab.Icon or "Dot", 18, "Colors.SubText", {Position = UDim2.new(0, 17, 0.5, -9), ZIndex = 4})
	it.Label = UI.Label(btn, tab.Name, "Body", 13, "Colors.SubText", {Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -54, 1, 0), ZIndex = 4})
	it.Spring = Spring.new(0, 16, 0.85)
	it.Spring:OnStep(function(y)
		btn.Position = UDim2.fromOffset(0, y)
	end)
	it.Active = Spring.new(0, 14, 1)
	it.Active:OnStep(function(a)
		local sub, txt = TE.Get("Colors.SubText"), TE.Get("Colors.Text")
		it.Label.TextColor3 = sub:Lerp(txt, a)
		if it.Icon then
			local prop = it.Icon:IsA("TextLabel") and "TextColor3" or "ImageColor3"
			it.Icon[prop] = sub:Lerp(TE.Get("Colors.Accent"), a)
		end
	end)
	btn.MouseEnter:Connect(function()
		A.Tween.To(hover, 0.15, {BackgroundTransparency = 0.94})
	end)
	btn.MouseLeave:Connect(function()
		A.Tween.To(hover, 0.2, {BackgroundTransparency = 1})
	end)
	table.insert(self.Items, it)
	tab._sb = it
	it.Spring:Snap((it.Index - 1) * (ITEM_H + GAP))
	if tab.Desc then
		A.Tooltip.Attach(btn, tab.Desc)
	end

	local moved, startY = false, 0
	A.Input.Drag(btn, {
		Start = function()
			moved = false
			startY = it.Spring.Value
		end,
		Move = function(_, delta)
			if not moved and math.abs(delta.Y) < 8 then
				return
			end
			moved = true
			it.Dragging = true
			btn.ZIndex = 8
			local n = #self.Window.TabList
			local y = math.clamp(startY + delta.Y / Gui.Scale, 0, (n - 1) * (ITEM_H + GAP))
			it.Spring:SetTarget(y)
			local ni = math.clamp(math.floor((y + ITEM_H / 2) / (ITEM_H + GAP)) + 1, 1, n)
			if ni ~= it.Index then
				local list = self.Window.TabList
				table.remove(list, it.Index)
				table.insert(list, ni, tab)
				self:_Relayout()
			end
		end,
		End = function()
			it.Dragging = false
			btn.ZIndex = 3
			if moved then
				self:_Relayout()
				self.Window.TabOrderChanged:Fire()
			end
		end,
	})
	btn.MouseButton1Click:Connect(function()
		if not moved then
			A.Sound.Play("Click")
			self.Window:SelectTab(tab)
		end
		moved = false
	end)
	self:_Relayout()
end

function SB:SetActive(tab)
	for _, it in ipairs(self.Items) do
		it.Active:SetTarget(it.Tab == tab and 1 or 0)
	end
	if tab._sb then
		self.IndSpring:SetTarget(tab._sb.TargetY)
	end
end
