-- Tab page: dual-column scroll canvas that auto-stacks into one column on narrow widths / mobile.
local Tab = {}
Tab.__index = Tab
A.Tab = Tab

function Tab.new(window, name, icon, desc)
	local UI, Gui = A.UI, A.Gui
	local self = setmetatable({Window = window, Name = name, Icon = icon, Desc = desc, Active = false, Groupboxes = {}, Tabboxes = {}}, Tab)
	self.Page = UI.New("Frame", {Name = "Tab_" .. tostring(name), Size = UDim2.fromScale(1, 1), Visible = false}, window.Content)
	self.Scroll = UI.New("ScrollingFrame", {Size = UDim2.fromScale(1, 1), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y}, self.Page)
	UI.Padding(self.Scroll, 12, 12, 14, 12)
	local stack = UI.New("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y}, self.Scroll)
	UI.List(stack, 10)
	self.Warnings = UI.New("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 0}, stack)
	UI.List(self.Warnings, 8)
	self.Columns = UI.New("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1}, stack)
	self.ColList = UI.List(self.Columns, 10, Enum.FillDirection.Horizontal)
	self.Left = UI.New("Frame", {Name = "Left", Size = UDim2.new(0.5, -5, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1}, self.Columns)
	UI.List(self.Left, 10)
	self.Right = UI.New("Frame", {Name = "Right", Size = UDim2.new(0.5, -5, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2}, self.Columns)
	UI.List(self.Right, 10)
	local function relayout()
		local width = Gui.ToLocal(self.Scroll.AbsoluteSize).X
		local narrow = Gui.IsMobile and width < 640 or width < 520
		if narrow then
			self.ColList.FillDirection = Enum.FillDirection.Vertical
			self.Left.Size = UDim2.new(1, 0, 0, 0)
			self.Right.Size = UDim2.new(1, 0, 0, 0)
		else
			self.ColList.FillDirection = Enum.FillDirection.Horizontal
			self.Left.Size = UDim2.new(0.5, -5, 0, 0)
			self.Right.Size = UDim2.new(0.5, -5, 0, 0)
		end
	end
	self.Scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
	relayout()
	return self
end

function Tab:_Show()
	self.Active = true
	self.Page.Visible = true
	self.Page.Position = UDim2.fromOffset(0, 14)
	A.Tween.Spring(self.Page, {Position = UDim2.new()}, 12, 1)
end

function Tab:_Hide()
	self.Active = false
	self.Page.Visible = false
end

function Tab:AddGroupbox(info, icon)
	if type(info) ~= "table" then
		info = {Name = info, Icon = icon}
	end
	local side = info.Side
	local col = (side == 2 or side == "Right") and self.Right or self.Left
	local gb = A.Groupbox.new(col, info.Name, info.Icon, self)
	table.insert(self.Groupboxes, gb)
	return gb
end

function Tab:AddLeftGroupbox(name, icon)
	return self:AddGroupbox({Name = name, Icon = icon, Side = 1})
end

function Tab:AddRightGroupbox(name, icon)
	return self:AddGroupbox({Name = name, Icon = icon, Side = 2})
end

function Tab:AddTabbox(info)
	info = type(info) == "table" and info or {}
	local col = (info.Side == 2 or info.Side == "Right") and self.Right or self.Left
	local tb = A.Tabbox.new(col, self, info.Name)
	table.insert(self.Tabboxes, tb)
	return tb
end

function Tab:AddLeftTabbox(name)
	return self:AddTabbox({Name = name, Side = 1})
end

function Tab:AddRightTabbox(name)
	return self:AddTabbox({Name = name, Side = 2})
end

function Tab:AddWarningBox(info)
	return A.WarningBox.new(self.Warnings, self, info)
end

function Tab:UpdateWarningBox(info)
	if not self.WarningBox then
		self.WarningBox = self:AddWarningBox(info)
		return self.WarningBox
	end
	if info.Title then
		self.WarningBox:SetTitle(info.Title)
	end
	if info.Text then
		self.WarningBox:SetText(info.Text)
	end
	if info.Visible ~= nil then
		self.WarningBox:SetVisible(info.Visible)
	end
	return self.WarningBox
end

function Tab:Show()
	self.Window:SelectTab(self)
end
