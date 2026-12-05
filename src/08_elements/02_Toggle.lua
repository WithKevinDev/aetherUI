-- iOS-style spring pill switch, optional checkbox variant, risky warning styling.
local Toggle = setmetatable({}, {__index = A.Base})
Toggle.__index = Toggle
A.Elements.Toggle = Toggle

function Toggle.New(container, idx, info, checkbox)
	local UI, TE, Spring = A.UI, A.ThemeEngine, A.Spring
	info = info or {}
	local self = A.Base.New(container, checkbox and "Checkbox" or "Toggle", idx, info, A.Row(26))
	setmetatable(self, Toggle)
	self.Default = info.Default == true
	self.Value = self.Default
	self.Risky = info.Risky == true
	self.IsCheckbox = checkbox == true
	local accentKey = self.Risky and "Colors.Danger" or "Colors.Accent"
	local hover = UI.New("Frame", {Size = UDim2.new(1, 4, 1, 0), Position = UDim2.fromOffset(-2, 0), BackgroundTransparency = 1}, self.Holder)
	UI.Corner(hover, 7)
	TE.Bind(hover, "BackgroundColor3", "Colors.Text")
	self.Label = UI.Label(self.Holder, info.Text or "", "Body", 13, self.Risky and "Colors.Danger" or "Colors.Text", {Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -64, 1, 0), ZIndex = 2})
	self.Hit = UI.New("TextButton", {Size = UDim2.fromScale(1, 1), ZIndex = 3}, self.Holder)

	local update
	local sp = Spring.new(self.Value and 1 or 0, 15, 0.85)
	self.Spring = sp
	if checkbox then
		local box = UI.New("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 0, ZIndex = 2}, self.Holder)
		UI.Corner(box, 5)
		local st = UI.Stroke(box, 1)
		TE.Bind(st, "Color", "Colors.Stroke")
		local c1 = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.36, 0.6), Size = UDim2.fromOffset(2, 6), Rotation = 45, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 3}, box)
		local c2 = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.58, 0.48), Size = UDim2.fromOffset(2, 11), Rotation = -45, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 3}, box)
		update = function(a)
			local a2 = math.clamp(a, 0, 1)
			box.BackgroundColor3 = TE.Get("Colors.Surface2"):Lerp(TE.Get(accentKey), a2)
			c1.BackgroundTransparency = 1 - a2
			c2.BackgroundTransparency = 1 - a2
		end
	else
		local track = UI.New("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(38, 20), BackgroundTransparency = 0, ZIndex = 2}, self.Holder)
		UI.Corner(track, "full")
		local st = UI.Stroke(track, 1)
		TE.Bind(st, "Color", "Colors.Stroke")
		local knob = UI.New("Frame", {AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, ZIndex = 3}, track)
		UI.Corner(knob, "full")
		UI.New("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(205, 210, 225))}, knob)
		self.Press = Spring.new(0, 22, 0.9)
		update = function(a)
			local w = 14 + self.Press.Value * 5
			knob.Size = UDim2.fromOffset(w, 14)
			knob.Position = UDim2.new(0, 3 + a * (38 - 6 - w), 0.5, 0)
			track.BackgroundColor3 = TE.Get("Colors.Surface2"):Lerp(TE.Get(accentKey), math.clamp(a, 0, 1))
		end
		self.Press:OnStep(function()
			update(sp.Value)
		end)
		self.Hit.MouseButton1Down:Connect(function()
			self.Press:SetTarget(1)
		end)
		self.Hit.MouseButton1Up:Connect(function()
			self.Press:SetTarget(0)
		end)
		self.Hit.MouseLeave:Connect(function()
			self.Press:SetTarget(0)
		end)
	end
	sp:OnStep(update)
	update(sp.Value)
	self.Maid:Give(TE.Changed:Connect(function()
		update(sp.Value)
	end))
	self.Hit.MouseEnter:Connect(function()
		A.Tween.To(hover, 0.15, {BackgroundTransparency = 0.95})
	end)
	self.Hit.MouseLeave:Connect(function()
		A.Tween.To(hover, 0.2, {BackgroundTransparency = 1})
	end)
	self.Hit.MouseButton1Click:Connect(function()
		if not self.Disabled then
			self:SetValue(not self.Value)
		end
	end)
	self:EnableMenu(self.Hit, true)
	return self
end

function Toggle:SetValue(v, silent)
	v = v == true
	if self.Value == v then
		return
	end
	self.Value = v
	self.Spring:SetTarget(v and 1 or 0)
	A.Sound.Play("Toggle")
	if not silent then
		self:_Emit(v)
	end
end

function Toggle:Reset()
	self:SetValue(self.Default)
end

function Toggle:_Display()
	return tostring(self.Value)
end

function A.Mixin:AddToggle(idx, info)
	return Toggle.New(self, idx, info, false)
end

function A.Mixin:AddCheckbox(idx, info)
	return Toggle.New(self, idx, info, true)
end
