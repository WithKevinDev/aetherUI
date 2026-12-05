-- Draggable slider: specular fill, hover knob, step ticks, click-to-type exact value.
local Slider = setmetatable({}, {__index = A.Base})
Slider.__index = Slider
A.Elements.Slider = Slider

function Slider.New(container, idx, info)
	local UI, TE, Spring, Gui = A.UI, A.ThemeEngine, A.Spring, A.Gui
	info = info or {}
	local compact = info.Compact == true
	local self = A.Base.New(container, "Slider", idx, info, compact and A.Row(28) or A.Row(46))
	setmetatable(self, Slider)
	self.Min, self.Max = info.Min or 0, info.Max or 100
	self.Rounding = info.Rounding or 0
	self.Step = info.Step
	self.Prefix, self.Suffix = info.Prefix or "", info.Suffix or ""
	self.HideMax = info.HideMax == true
	self.Default = math.clamp(info.Default or self.Min, self.Min, self.Max)
	self.Value = self.Default

	if compact then
		self.Label = UI.Label(self.Holder, info.Text or "", "Body", 13, "Colors.Text", {Position = UDim2.fromOffset(4, 0), Size = UDim2.new(0.38, 0, 1, 0)})
	else
		self.Label = UI.Label(self.Holder, info.Text or "", "Body", 13, "Colors.Text", {Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -90, 0, 20)})
	end
	local valueBtn = UI.New("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -2, 0, compact and 4 or 0),
		Size = UDim2.fromOffset(compact and 54 or 84, 20),
		ZIndex = 4,
	}, self.Holder)
	self.ValueLabel = UI.Label(valueBtn, "", "Mono", 12, "Colors.SubText", {TextXAlignment = Enum.TextXAlignment.Right})
	local trackY = compact and 0 or 28
	local track = UI.New("Frame", {
		Position = compact and UDim2.new(0.4, 0, 0.5, -4) or UDim2.new(0, 2, 0, trackY),
		Size = compact and UDim2.new(0.6, -64, 0, 8) or UDim2.new(1, -4, 0, 8),
		BackgroundTransparency = 0,
	}, self.Holder)
	UI.Corner(track, "full")
	TE.Bind(track, "BackgroundColor3", "Colors.Surface2")
	local tst = UI.Stroke(track, 1)
	TE.Bind(tst, "Color", "Colors.Stroke")
	TE.Bind(tst, "Transparency", "Transparency.Stroke")
	self.Track = track
	local fill = UI.New("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, ZIndex = 2}, track)
	UI.Corner(fill, "full")
	TE.BindAccentGradient(UI.New("UIGradient", {}, fill))
	local sheen = UI.New("Frame", {Position = UDim2.fromOffset(3, 1), Size = UDim2.new(1, -6, 0, 2), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.6, ZIndex = 3}, fill)
	UI.Corner(sheen, "full")
	local knob = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(0, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, ZIndex = 5}, track)
	UI.Corner(knob, "full")
	local ks = UI.Stroke(knob, 1.5)
	TE.Bind(ks, "Color", "Colors.Accent")
	local steps = info.Ticks
	if not steps and self.Step and self.Step > 0 then
		local n = (self.Max - self.Min) / self.Step
		if n <= 24 then
			steps = n
		end
	end
	if steps and steps >= 1 then
		for i = 0, steps do
			local t = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(i / steps, 0, 1, 3), Size = UDim2.fromOffset(1, 4), BackgroundTransparency = 0.6}, track)
			TE.Bind(t, "BackgroundColor3", "Colors.SubText")
		end
	end

	self.Alpha = Spring.new(0, 22, 1)
	self.KnobS = Spring.new(0, 18, 0.8)
	local function paint()
		local a = math.clamp(self.Alpha.Value, 0, 1)
		fill.Size = UDim2.fromScale(a, 1)
		local k = self.KnobS.Value
		knob.Size = UDim2.fromOffset(16 * k, 16 * k)
		knob.Position = UDim2.new(a, 0, 0.5, 0)
	end
	self.Alpha:OnStep(paint)
	self.KnobS:OnStep(paint)

	local hit = UI.New("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 8, 0, 26),
		ZIndex = 6,
	}, track)
	local dragging = false
	local function fromPointer(p)
		local lp = Gui.ToLocal(p.X - track.AbsolutePosition.X)
		local w = Gui.ToLocal(track.AbsoluteSize.X)
		local a = math.clamp(lp / w, 0, 1)
		self:SetValue(self.Min + a * (self.Max - self.Min))
	end
	A.Input.Drag(hit, {
		Can = function()
			return not self.Disabled
		end,
		Start = function(p)
			dragging = true
			self.KnobS:SetTarget(1)
			fromPointer(p)
		end,
		Move = function(p)
			fromPointer(p)
		end,
		End = function()
			dragging = false
			self.KnobS:SetTarget(0)
		end,
	})
	hit.MouseEnter:Connect(function()
		self.KnobS:SetTarget(1)
	end)
	hit.MouseLeave:Connect(function()
		if not dragging then
			self.KnobS:SetTarget(0)
		end
	end)

	-- click-to-type
	local boxFrame = UI.Surface(self.Holder, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, compact and 2 or -2), Size = UDim2.fromOffset(72, 24), ZIndex = 20, Visible = false}, "Colors.Surface", "Transparency.Surface", 6)
	local box = UI.New("TextBox", {Size = UDim2.fromScale(1, 1), ZIndex = 21, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Center}, boxFrame)
	A.FontManager.Bind(box, "Mono", 12)
	TE.Bind(box, "TextColor3", "Colors.Text")
	valueBtn.MouseButton1Click:Connect(function()
		if self.Disabled then
			return
		end
		box.Text = tostring(self.Value)
		boxFrame.Visible = true
		box:CaptureFocus()
	end)
	box.FocusLost:Connect(function()
		local n = tonumber(box.Text)
		boxFrame.Visible = false
		if n then
			self:SetValue(n)
		end
	end)

	self:_Refresh(true)
	self.Alpha:Snap((self.Value - self.Min) / math.max(self.Max - self.Min, 1e-9))
	self:EnableMenu(self.Holder, true)
	return self
end

function Slider:_Fmt(v)
	return self.Prefix .. A.Math.Format(v, self.Rounding) .. self.Suffix
end

function Slider:_Refresh()
	local s = self:_Fmt(self.Value)
	if not self.HideMax then
		s = s .. " / " .. self:_Fmt(self.Max)
	end
	self.ValueLabel.Text = s
end

function Slider:SetValue(v, silent)
	v = tonumber(v)
	if not v then
		return
	end
	v = math.clamp(v, self.Min, self.Max)
	if self.Step and self.Step > 0 then
		v = A.Math.Snap(v - self.Min, self.Step) + self.Min
	end
	v = A.Math.Round(v, self.Rounding)
	v = math.clamp(v, self.Min, self.Max)
	if v == self.Value then
		return
	end
	self.Value = v
	local a = (v - self.Min) / math.max(self.Max - self.Min, 1e-9)
	self.Alpha:SetTarget(a)
	self:_Refresh()
	A.Sound.Grain(a)
	if not silent then
		self:_Emit(v)
	end
end

function Slider:SetMin(m)
	self.Min = m
	self:SetValue(self.Value, true)
	self:_Refresh()
end

function Slider:SetMax(m)
	self.Max = m
	self:SetValue(self.Value, true)
	self:_Refresh()
end

function Slider:SetPrefix(p)
	self.Prefix = p
	self:_Refresh()
end

function Slider:SetSuffix(s)
	self.Suffix = s
	self:_Refresh()
end

function Slider:Reset()
	self:SetValue(self.Default)
end

function Slider:_Display()
	return self:_Fmt(self.Value)
end

function A.Mixin:AddSlider(idx, info)
	return Slider.New(self, idx, info)
end
