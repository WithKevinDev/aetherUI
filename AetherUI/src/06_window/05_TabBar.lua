-- Optional iOS-style floating dock tab bar (top or bottom) used instead of the sidebar.
local TB = {}
TB.__index = TB
A.TabBar = TB

function TB.Create(window)
	local UI, Spring = A.UI, A.Spring
	local self = setmetatable({Window = window, Items = {}}, TB)
	local bar = A.NineSlice.Create(window.Main, {Name = "Dock", Size = UDim2.new(0, 0, 0, 40), Radius = 20, Shadow = false, Auto = false, ZIndex = 20})
	bar.Holder.AutomaticSize = Enum.AutomaticSize.X
	bar.Body.Size = UDim2.new(0, 0, 1, 0)
	bar.Body.AutomaticSize = Enum.AutomaticSize.X
	self.Bar = bar
	bar.Holder.Visible = false
	UI.Padding(bar.Body, 4, 4, 4, 4)
	self.Row = UI.New("Frame", {Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X}, bar.Body)
	UI.List(self.Row, 2, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	self.Pill = UI.New("Frame", {Size = UDim2.fromOffset(0, 32), BackgroundTransparency = 0.8, ZIndex = 0}, bar.Body)
	UI.Corner(self.Pill, 16)
	A.ThemeEngine.Bind(self.Pill, "BackgroundColor3", "Colors.Accent")
	self.PillPos = Spring.new(0, 14, 0.8)
	self.PillW = Spring.new(40, 14, 0.8)
	local function place()
		self.Pill.Position = UDim2.fromOffset(4 + self.PillPos.Value, 4)
		self.Pill.Size = UDim2.fromOffset(self.PillW.Value, 32)
	end
	self.PillPos:OnStep(place)
	self.PillW:OnStep(place)
	return self
end

function TB:SetMode(mode)
	local h = self.Bar.Holder
	h.Visible = (mode == "TopDock" or mode == "BottomDock")
	if mode == "TopDock" then
		h.AnchorPoint = Vector2.new(0.5, 0)
		h.Position = UDim2.new(0.5, 0, 0, 8)
	elseif mode == "BottomDock" then
		h.AnchorPoint = Vector2.new(0.5, 1)
		h.Position = UDim2.new(0.5, 0, 1, -8)
	end
end

function TB:Add(tab)
	local UI, Gui = A.UI, A.Gui
	local btn = UI.New("TextButton", {Name = tab.Name, Size = UDim2.new(0, 0, 0, 32), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 3}, self.Row)
	UI.Padding(btn, 12, 0, 12, 0)
	UI.List(btn, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	A.Icons.Create(btn, tab.Icon or "Dot", 16, "Colors.Text", {})
	local lbl = UI.Label(btn, tab.Name, "Body", 13, "Colors.Text", {Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X})
	lbl.TextTruncate = Enum.TextTruncate.None
	btn.MouseButton1Click:Connect(function()
		self.Window:SelectTab(tab)
	end)
	self.Items[tab] = btn
	btn:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if self.Active == tab then
			self:SetActive(tab)
		end
	end)
end

function TB:SetActive(tab)
	self.Active = tab
	local btn = self.Items[tab]
	if not btn then
		return
	end
	local Gui = A.Gui
	local rel = Gui.ToLocal(btn.AbsolutePosition - self.Row.AbsolutePosition)
	self.PillPos:SetTarget(rel.X)
	self.PillW:SetTarget(Gui.ToLocal(btn.AbsoluteSize).X)
end
