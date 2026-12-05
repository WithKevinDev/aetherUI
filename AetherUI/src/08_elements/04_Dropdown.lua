-- Glass dropdown portal: search filter, single / multi select, Player and Team special types.
local Players = game:GetService("Players")
local Teams = game:GetService("Teams")

local Dropdown = setmetatable({}, {__index = A.Base})
Dropdown.__index = Dropdown
A.Elements.Dropdown = Dropdown

local function specialValues(self)
	local out = {}
	if self.SpecialType == "Player" then
		for _, p in ipairs(Players:GetPlayers()) do
			if not (self.ExcludeLocalPlayer and p == Players.LocalPlayer) then
				out[#out + 1] = p.Name
			end
		end
	elseif self.SpecialType == "Team" then
		for _, t in ipairs(Teams:GetTeams()) do
			out[#out + 1] = t.Name
		end
	end
	table.sort(out)
	return out
end

function Dropdown.New(container, idx, info)
	local UI, TE = A.UI, A.ThemeEngine
	info = info or {}
	local hasLabel = info.Text ~= nil and info.Text ~= ""
	local self = A.Base.New(container, "Dropdown", idx, info, hasLabel and A.Row(52) or A.Row(30))
	setmetatable(self, Dropdown)
	self.Multi = info.Multi == true
	self.AllowNull = info.AllowNull == true
	self.Searchable = info.Searchable == true
	self.SpecialType = info.SpecialType
	self.ExcludeLocalPlayer = info.ExcludeLocalPlayer == true
	self.MaxVisible = info.MaxVisibleDropdownItems or 8
	self.Values = info.Values or {}
	if self.SpecialType then
		self.Values = specialValues(self)
	end
	if self.Multi then
		self.Value = {}
	end
	self.Default = info.Default

	if hasLabel then
		self.Label = UI.Label(self.Holder, info.Text, "Body", 13, "Colors.Text", {Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, 20)})
	end
	local fieldBtn = UI.New("TextButton", {Position = UDim2.fromOffset(0, hasLabel and 22 or 0), Size = UDim2.new(1, 0, 0, 28), ZIndex = 2}, self.Holder)
	local field = UI.Surface(fieldBtn, {Size = UDim2.fromScale(1, 1)}, "Colors.Surface2", "Transparency.Surface2", 8)
	self.Field = fieldBtn
	self.Display = UI.Label(field, "None", "Body", 13, "Colors.Text", {Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -30, 1, 0)})
	self.Chevron = UI.Label(field, "\u{25BC}", "Small", 9, "Colors.SubText", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(14, 14), TextXAlignment = Enum.TextXAlignment.Center})
	fieldBtn.MouseButton1Click:Connect(function()
		if self.Disabled then
			return
		end
		if self.Popup then
			self:_Close()
		else
			self:_Open()
		end
	end)
	fieldBtn.MouseEnter:Connect(function()
		A.Tween.To(field, 0.15, {BackgroundColor3 = TE.Get("Colors.Surface2"):Lerp(TE.Get("Colors.Accent"), 0.12)})
	end)
	fieldBtn.MouseLeave:Connect(function()
		A.Tween.To(field, 0.2, {BackgroundColor3 = TE.Get("Colors.Surface2")})
	end)

	local d = self.Default
	if self.Multi then
		if type(d) == "table" then
			for k, v in pairs(d) do
				if type(k) == "number" then
					self.Value[self.Values[v] or v] = true
				elseif v then
					self.Value[k] = true
				end
			end
		end
	else
		if type(d) == "number" then
			self.Value = self.Values[d]
		elseif type(d) == "string" then
			self.Value = d
		end
	end
	self.DefaultValue = self.Multi and self:GetActiveValues() or self.Value
	self:_Update()

	if self.SpecialType == "Player" then
		self.Maid:Give(Players.PlayerAdded:Connect(function()
			self:SetValues(specialValues(self))
		end))
		self.Maid:Give(Players.PlayerRemoving:Connect(function()
			task.defer(function()
				self:SetValues(specialValues(self))
			end)
		end))
	end
	self:EnableMenu(fieldBtn, false)
	return self
end

function Dropdown:GetActiveValues()
	if not self.Multi then
		return self.Value and {self.Value} or {}
	end
	local out = {}
	for _, v in ipairs(self.Values) do
		if self.Value[v] then
			out[#out + 1] = v
		end
	end
	return out
end

function Dropdown:_Update()
	local txt
	if self.Multi then
		local a = self:GetActiveValues()
		txt = #a > 0 and table.concat(a, ", ") or "None"
	else
		txt = self.Value and tostring(self.Value) or "None"
	end
	self.Display.Text = txt
	if self.Popup then
		self.Popup.Refresh()
	end
end

function Dropdown:_Display()
	return self.Display.Text
end

function Dropdown:SetValue(v, silent)
	if self.Multi then
		local new = {}
		if type(v) == "table" then
			for k, x in pairs(v) do
				if type(k) == "number" then
					new[x] = true
				elseif x then
					new[k] = true
				end
			end
		end
		self.Value = new
	else
		if type(v) == "number" then
			v = self.Values[v]
		end
		self.Value = v
	end
	self:_Update()
	if not silent then
		self:_Emit(self.Value)
	end
end

function Dropdown:SetValues(list)
	self.Values = list
	if self.Multi then
		for k in pairs(self.Value) do
			if not table.find(list, k) then
				self.Value[k] = nil
			end
		end
	elseif self.Value and not table.find(list, self.Value) then
		self.Value = nil
	end
	self:_Update()
	if self.Popup then
		self.Popup.Rebuild()
	end
end

function Dropdown:Refresh()
	if self.SpecialType then
		self:SetValues(specialValues(self))
	end
end

function Dropdown:Reset()
	if self.Multi then
		self:SetValue(self.DefaultValue)
	else
		self:SetValue(self.DefaultValue)
	end
end

function Dropdown:_Close()
	local p = self.Popup
	if not p then
		return
	end
	self.Popup = nil
	p.Closing = true
	p.Spring:SetTarget(0)
	p.Maid:Clean()
	p.Backdrop:Destroy()
	A.Tween.To(self.Chevron, 0.2, {Rotation = 0})
end

function Dropdown:_Open()
	local UI, Gui, Spring = A.UI, A.Gui, A.Spring
	A.Sound.Play("Click")
	local maid = A.Maid.new()
	local p = {Maid = maid}
	self.Popup = p
	p.Backdrop = Gui.Backdrop("Popups", function()
		self:_Close()
	end, 1, 1)
	local fp, fs = Gui.ToLocal(self.Field.AbsolutePosition), Gui.ToLocal(self.Field.AbsoluteSize)
	local vp = Gui.ViewportSize()
	local search = self.Searchable or #self.Values > 10
	local rows = math.min(math.max(#self.Values, 1), self.MaxVisible)
	local h = (search and 38 or 6) + rows * 28 + 6
	local y = fp.Y + fs.Y + 4
	if y + h > vp.Y - 8 then
		y = math.max(8, fp.Y - h - 4)
	end
	local glass = A.NineSlice.Create(Gui.Layer("Popups"), {
		Size = UDim2.fromOffset(fs.X, h),
		Position = UDim2.fromOffset(fp.X, y),
		Radius = 10,
		ZIndex = 2,
		Canvas = true,
	})
	p.Glass = glass
	p.Spring = Spring.new(0, 18, 0.9)
	p.Spring:OnStep(function(a)
		glass.Fade(1 - math.clamp(a, 0, 1))
		glass.Holder.Position = UDim2.fromOffset(fp.X, y - 6 * (1 - a))
	end)
	p.Spring:OnSleep(function()
		if p.Closing then
			glass.Holder:Destroy()
		end
	end)
	p.Spring:SetTarget(1)
	A.Tween.To(self.Chevron, 0.2, {Rotation = 180})
	A.Cursor.Attach(glass.Holder)

	local top = 6
	local query = ""
	if search then
		local sf = UI.Surface(glass.Body, {Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 26)}, "Colors.Surface2", "Transparency.Surface2", 7)
		local box = UI.New("TextBox", {Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0), PlaceholderText = "Search...", TextXAlignment = Enum.TextXAlignment.Left}, sf)
		A.FontManager.Bind(box, "Body", 12)
		A.ThemeEngine.Bind(box, "TextColor3", "Colors.Text")
		A.ThemeEngine.Bind(box, "PlaceholderColor3", "Colors.SubText")
		box:GetPropertyChangedSignal("Text"):Connect(function()
			query = string.lower(box.Text)
			p.Rebuild()
		end)
		top = 38
	end
	local list = UI.New("ScrollingFrame", {Position = UDim2.fromOffset(4, top), Size = UDim2.new(1, -8, 1, -top - 4), AutomaticCanvasSize = Enum.AutomaticSize.Y}, glass.Body)
	UI.List(list, 2)
	local btns = {}
	function p.Refresh()
		for name, b in pairs(btns) do
			local on
			if self.Multi then
				on = self.Value[name] == true
			else
				on = self.Value == name
			end
			b.Bar.BackgroundTransparency = on and 0 or 1
			b.Label.TextColor3 = A.ThemeEngine.Get(on and "Colors.Accent" or "Colors.Text")
		end
	end
	function p.Rebuild()
		for _, b in pairs(btns) do
			b.Btn:Destroy()
		end
		btns = {}
		for i, name in ipairs(self.Values) do
			if query == "" or string.find(string.lower(name), query, 1, true) then
				local btn = UI.New("TextButton", {Size = UDim2.new(1, 0, 0, 26), LayoutOrder = i}, list)
				local bg = UI.New("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, btn)
				UI.Corner(bg, 7)
				A.ThemeEngine.Bind(bg, "BackgroundColor3", "Colors.Accent")
				local bar = UI.New("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(3, 14), BackgroundTransparency = 1}, btn)
				UI.Corner(bar, "full")
				A.ThemeEngine.Bind(bar, "BackgroundColor3", "Colors.Accent")
				local lbl = UI.Label(btn, tostring(name), "Body", 13, "Colors.Text", {Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -20, 1, 0)})
				btns[name] = {Btn = btn, Bar = bar, Label = lbl}
				btn.MouseEnter:Connect(function()
					A.Tween.To(bg, 0.12, {BackgroundTransparency = 0.88})
				end)
				btn.MouseLeave:Connect(function()
					A.Tween.To(bg, 0.15, {BackgroundTransparency = 1})
				end)
				btn.MouseButton1Click:Connect(function()
					A.Sound.Play("Tick")
					if self.Multi then
						local nv = {}
						for k, v in pairs(self.Value) do
							nv[k] = v
						end
						nv[name] = (not nv[name]) or nil
						self:SetValue(nv)
					else
						if self.Value == name and self.AllowNull then
							self:SetValue(nil)
						else
							self:SetValue(name)
						end
						self:_Close()
					end
				end)
			end
		end
		p.Refresh()
	end
	p.Rebuild()
	maid:Give(A.Input.Began:Connect(function(i)
		if i.KeyCode == Enum.KeyCode.Escape then
			self:_Close()
		end
	end))
end

function A.Mixin:AddDropdown(idx, info)
	return Dropdown.New(self, idx, info)
end
