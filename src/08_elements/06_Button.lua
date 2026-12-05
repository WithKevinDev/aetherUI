-- Tactile ripple button with DoubleClick confirmation, Risky styling and horizontal :AddButton() chaining.
local Cell = {}
Cell.__index = Cell
A.Elements.Button = Cell

function Cell.New(row, info)
	local UI, TE = A.UI, A.ThemeEngine
	local self = setmetatable({Row = row, Info = info, Func = info.Func or info.Callback, Text = info.Text or "Button", DoubleClick = info.DoubleClick == true, Risky = info.Risky == true, Disabled = info.Disabled == true}, Cell)
	local frame = UI.Surface(row.Holder, {Name = "Cell", Size = UDim2.fromScale(1, 1)}, "Colors.Surface2", "Transparency.Surface2", 8)
	self.Frame = frame
	self.Btn = UI.New("TextButton", {Size = UDim2.fromScale(1, 1), ZIndex = 2}, frame)
	self.Label = UI.Label(frame, self.Text, "Body", 13, self.Risky and "Colors.Danger" or "Colors.Text", {TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3})
	A.Ripple.Attach(self.Btn, {Radius = 8})
	local function base()
		return TE.Get("Colors.Surface2")
	end
	self.Btn.MouseEnter:Connect(function()
		A.Tween.To(frame, 0.15, {BackgroundColor3 = base():Lerp(TE.Get(self.Risky and "Colors.Danger" or "Colors.Accent"), 0.18)})
	end)
	self.Btn.MouseLeave:Connect(function()
		A.Tween.To(frame, 0.2, {BackgroundColor3 = base()})
	end)
	self.Btn.MouseButton1Click:Connect(function()
		self:Click()
	end)
	if info.Tooltip then
		A.Tooltip.Attach(frame, info.Tooltip)
	end
	return self
end

function Cell:_Run()
	if self.Func then
		local ok, err = pcall(self.Func)
		if not ok then
			warn("[AetherUI] button callback error: " .. tostring(err))
		end
	end
end

function Cell:Click()
	if self.Disabled then
		return
	end
	A.Sound.Play("Click")
	if self.DoubleClick then
		if self._armed then
			self._armed = false
			self.Label.Text = self.Text
			self:_Run()
		else
			self._armed = true
			self.Label.Text = "Click again to confirm"
			task.delay(2, function()
				if self._armed then
					self._armed = false
					self.Label.Text = self.Text
				end
			end)
		end
		return
	end
	self:_Run()
end

function Cell:SetText(t)
	self.Text = t
	self.Label.Text = t
end

function Cell:SetDisabled(d)
	self.Disabled = d
	self.Frame.BackgroundTransparency = d and 0.7 or A.ThemeEngine.Get("Transparency.Surface2")
end

function Cell:SetVisible(v)
	self.Frame.Visible = v
	self.Row:_Layout()
end

function Cell:AddButton(textOrInfo, func)
	local info = type(textOrInfo) == "table" and textOrInfo or {Text = textOrInfo, Func = func}
	return self.Row:_Add(info)
end

local Row = setmetatable({}, {__index = A.Base})
Row.__index = Row

function Row:_Layout()
	local vis = {}
	for _, c in ipairs(self.Cells) do
		if c.Frame.Visible then
			vis[#vis + 1] = c
		end
	end
	local n = #vis
	for i, c in ipairs(vis) do
		c.Frame.Size = UDim2.new(1 / n, -(6 * (n - 1)) / n, 1, 0)
		c.Frame.LayoutOrder = i
	end
end

function Row:_Add(info)
	local c = Cell.New(self, info)
	table.insert(self.Cells, c)
	self:_Layout()
	return c
end

function A.Mixin:AddButton(textOrInfo, func)
	local info = type(textOrInfo) == "table" and textOrInfo or {Text = textOrInfo, Func = func}
	local row = A.Base.New(self, "Button", info.Idx, {Visible = info.Visible, Tooltip = nil}, A.Row(30))
	setmetatable(row, Row)
	row.Entry.Name = info.Text
	row.Cells = {}
	if info.Text then
		table.insert(Library.Registry.Elements, row.Entry)
	end
	A.UI.List(row.Holder, 6, Enum.FillDirection.Horizontal)
	return row:_Add(info)
end
