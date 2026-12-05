-- Highlighted alert banner for tabs and groupboxes.
local WB = {}
WB.__index = WB
A.WarningBox = WB

function WB.new(parentFrame, tab, info)
	local UI, TE = A.UI, A.ThemeEngine
	info = info or {}
	local self = setmetatable({Tab = tab}, WB)
	local f = UI.New("Frame", {Name = "WarningBox", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 0.82, Visible = info.Visible ~= false}, parentFrame)
	TE.Bind(f, "BackgroundColor3", "Colors.Warning")
	UI.Corner(f, 9)
	local st = UI.Stroke(f, 1, Color3.new(1, 1, 1), 0.5)
	TE.Bind(st, "Color", "Colors.Warning")
	UI.Padding(f, 12, 10, 12, 10)
	UI.List(f, 2)
	self.Frame = f
	self.TitleLabel = UI.Label(f, info.Title or "Warning", "Bold", 13, "Colors.Warning", {Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 1})
	self.TextLabel = UI.Label(f, info.Text or "", "Small", 12, "Colors.Text", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2, TextTruncate = Enum.TextTruncate.None})
	return self
end

function WB:SetTitle(t)
	self.TitleLabel.Text = t
end

function WB:SetText(t)
	self.TextLabel.Text = t
end

function WB:SetVisible(v)
	self.Frame.Visible = v
end

function WB:Destroy()
	self.Frame:Destroy()
end

function A.Mixin:AddWarningBox(info)
	local box = WB.new(self.Container, self.Tab, info)
	box.Frame.LayoutOrder = self:_NextOrder()
	return box
end
