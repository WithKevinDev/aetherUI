-- Colour picker: SV square or hue wheel, hue/value bar, alpha slider, hex input and recent swatches.
local CP = {Recent = {}, WheelContent = nil, WheelTried = false}
CP.__index = CP
A.ColorPicker = CP

local function wheel()
	if CP.WheelTried then
		return CP.WheelContent
	end
	CP.WheelTried = true
	local ok, res = pcall(function()
		local n = 128
		local ei = game:GetService("AssetService"):CreateEditableImage({Size = Vector2.new(n, n)})
		local buf = buffer.create(n * n * 4)
		for y = 0, n - 1 do
			for x = 0, n - 1 do
				local dx, dy = (x + 0.5 - n / 2) / (n / 2), (y + 0.5 - n / 2) / (n / 2)
				local r = math.sqrt(dx * dx + dy * dy)
				if r <= 1 then
					local c = Color3.fromHSV((math.atan2(dy, dx) / (2 * math.pi)) % 1, r, 1)
					local i = (y * n + x) * 4
					buffer.writeu8(buf, i, math.floor(c.R * 255 + 0.5))
					buffer.writeu8(buf, i + 1, math.floor(c.G * 255 + 0.5))
					buffer.writeu8(buf, i + 2, math.floor(c.B * 255 + 0.5))
					buffer.writeu8(buf, i + 3, math.floor(math.clamp((1 - r) * n / 2, 0, 1) * 255))
				end
			end
		end
		ei:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), buf)
		return Content.fromObject(ei)
	end)
	if ok then
		CP.WheelContent = res
	end
	return CP.WheelContent
end

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
	ColorSequenceKeypoint.new(1 / 6, Color3.fromHSV(1 / 6, 1, 1)),
	ColorSequenceKeypoint.new(2 / 6, Color3.fromHSV(2 / 6, 1, 1)),
	ColorSequenceKeypoint.new(3 / 6, Color3.fromHSV(3 / 6, 1, 1)),
	ColorSequenceKeypoint.new(4 / 6, Color3.fromHSV(4 / 6, 1, 1)),
	ColorSequenceKeypoint.new(5 / 6, Color3.fromHSV(5 / 6, 1, 1)),
	ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1)),
})

local current

function CP.Close()
	if current then
		local c = current
		current = nil
		c.Close()
	end
end

-- anchor: GuiObject to place under. onChange(color, alpha)
function CP.Open(anchor, color, alpha, hasAlpha, onChange, title)
	CP.Close()
	local UI, Gui, TE, Spring = A.UI, A.Gui, A.ThemeEngine, A.Spring
	local h, s, v = color:ToHSV()
	local a = alpha or 0
	local mode = "Square"
	local W = 224
	local H = 12 + (title and 18 or 0) + 132 + 10 + 14 + 8 + (hasAlpha and 22 or 0) + 8 + 28 + 8 + 20 + 10
	local backdrop = Gui.Backdrop("Popups", CP.Close, 1, 1)
	local ap, as = Gui.ToLocal(anchor.AbsolutePosition), Gui.ToLocal(anchor.AbsoluteSize)
	local vp = Gui.ViewportSize()
	local x = math.clamp(ap.X + as.X - W, 8, vp.X - W - 8)
	local y = ap.Y + as.Y + 6
	if y + H > vp.Y - 8 then
		y = math.max(8, ap.Y - H - 6)
	end
	local glass = A.NineSlice.Create(Gui.Layer("Popups"), {Size = UDim2.fromOffset(W, H), Position = UDim2.fromOffset(x, y), Radius = 12, ZIndex = 2, Canvas = true})
	A.Cursor.Attach(glass.Holder)
	local sp = Spring.new(0, 18, 0.9)
	sp:OnStep(function(k)
		glass.Fade(1 - math.clamp(k, 0, 1))
		glass.Holder.Position = UDim2.fromOffset(x, y - 6 * (1 - k))
	end)
	sp:SetTarget(1)
	local body = glass.Body
	local cy = 10
	if title then
		UI.Label(body, title, "Title", 13, "Colors.Text", {Position = UDim2.fromOffset(12, cy), Size = UDim2.new(1, -24, 0, 16)})
		cy = cy + 18
	end

	-- square area
	local area = UI.New("Frame", {Position = UDim2.fromOffset(12, cy), Size = UDim2.fromOffset(W - 24, 132)}, body)
	local sq = UI.New("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0}, area)
	UI.Corner(sq, 6)
	local white = UI.New("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0}, sq)
	UI.Corner(white, 6)
	UI.New("UIGradient", {Transparency = NumberSequence.new(0, 1)}, white)
	local black = UI.New("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0}, sq)
	UI.Corner(black, 6)
	UI.New("UIGradient", {Rotation = 90, Transparency = NumberSequence.new(1, 0)}, black)
	local sqHit = UI.New("TextButton", {Size = UDim2.fromScale(1, 1), ZIndex = 5}, sq)
	local sqCur = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundTransparency = 1, ZIndex = 6}, sq)
	UI.Corner(sqCur, "full")
	UI.Stroke(sqCur, 2, Color3.new(1, 1, 1), 0)
	-- wheel area
	local whl = UI.New("ImageLabel", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(132, 132), Visible = false}, area)
	local wc = wheel()
	if wc then
		whl.ImageContent = wc
	end
	local whlHit = UI.New("TextButton", {Size = UDim2.fromScale(1, 1), ZIndex = 5}, whl)
	local whlCur = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundTransparency = 1, ZIndex = 6}, whl)
	UI.Corner(whlCur, "full")
	UI.Stroke(whlCur, 2, Color3.new(1, 1, 1), 0)
	cy = cy + 132 + 10

	local function slider(yp, grad)
		local bar = UI.New("Frame", {Position = UDim2.fromOffset(12, yp), Size = UDim2.fromOffset(W - 24, 12), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0}, body)
		UI.Corner(bar, "full")
		local g = UI.New("UIGradient", grad or {}, bar)
		local hit = UI.New("TextButton", {Size = UDim2.new(1, 0, 1, 8), Position = UDim2.fromOffset(0, -4), ZIndex = 5}, bar)
		local knob = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(8, 16), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, ZIndex = 6}, bar)
		UI.Corner(knob, 4)
		UI.Stroke(knob, 1.5, Color3.new(0, 0, 0), 0.5)
		return bar, g, hit, knob
	end
	local hueBar, hueGrad, hueHit, hueKnob = slider(cy, {Color = RAINBOW})
	local valBar, valGrad, valHit, valKnob = slider(cy, {})
	valBar.Visible = false
	cy = cy + 22
	local alphaBar, alphaGrad, alphaHit, alphaKnob
	if hasAlpha then
		alphaBar, alphaGrad, alphaHit, alphaKnob = slider(cy, {})
		alphaBar.BackgroundColor3 = Color3.fromRGB(120, 120, 120)
		cy = cy + 22
	end
	cy = cy + 6
	local hexFrame = UI.Surface(body, {Position = UDim2.fromOffset(12, cy), Size = UDim2.fromOffset(W - 24 - 70, 28)}, "Colors.Surface2", "Transparency.Surface2", 7)
	local hex = UI.New("TextBox", {Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false}, hexFrame)
	A.FontManager.Bind(hex, "Mono", 12)
	TE.Bind(hex, "TextColor3", "Colors.Text")
	local modeBtn = UI.New("TextButton", {Position = UDim2.fromOffset(W - 12 - 62, cy), Size = UDim2.fromOffset(62, 28)}, body)
	local mbg = UI.Surface(modeBtn, {Size = UDim2.fromScale(1, 1), ZIndex = 1}, "Colors.Surface2", "Transparency.Surface2", 7)
	local mlabel = UI.Label(mbg, "Wheel", "Body", 12, "Colors.SubText", {TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2})
	modeBtn.Visible = wc ~= nil
	cy = cy + 36
	local recent = UI.New("Frame", {Position = UDim2.fromOffset(12, cy), Size = UDim2.fromOffset(W - 24, 20)}, body)
	UI.List(recent, 4, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)

	local changed = false
	local function cur()
		return Color3.fromHSV(h, s, v)
	end
	local function render(skipHex)
		local c = cur()
		sq.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		sqCur.Position = UDim2.fromScale(s, 1 - v)
		local ang = h * 2 * math.pi
		whlCur.Position = UDim2.fromScale(0.5 + math.cos(ang) * s * 0.5, 0.5 + math.sin(ang) * s * 0.5)
		hueKnob.Position = UDim2.fromScale(h, 0.5)
		valGrad.Color = ColorSequence.new(Color3.new(0, 0, 0), Color3.fromHSV(h, s, 1))
		valKnob.Position = UDim2.fromScale(v, 0.5)
		if hasAlpha then
			alphaGrad.Color = ColorSequence.new(c, c)
			alphaGrad.Transparency = NumberSequence.new(1, 0)
			alphaKnob.Position = UDim2.fromScale(1 - a, 0.5)
		end
		if not skipHex then
			hex.Text = A.Math.ToHex(c)
		end
	end
	local function push()
		changed = true
		render()
		onChange(cur(), a)
	end
	local function drag(hit, fn)
		A.Input.Drag(hit, {
			Start = function(p)
				fn(p)
			end,
			Move = function(p)
				fn(p)
			end,
		})
	end
	local function rel(frame, p)
		local lp = Gui.ToLocal(p - frame.AbsolutePosition)
		local sz = Gui.ToLocal(frame.AbsoluteSize)
		return math.clamp(lp.X / sz.X, 0, 1), math.clamp(lp.Y / sz.Y, 0, 1)
	end
	drag(sqHit, function(p)
		local rx, ry = rel(sq, p)
		s, v = rx, 1 - ry
		push()
	end)
	drag(whlHit, function(p)
		local rx, ry = rel(whl, p)
		local dx, dy = rx - 0.5, ry - 0.5
		h = (math.atan2(dy, dx) / (2 * math.pi)) % 1
		s = math.clamp(math.sqrt(dx * dx + dy * dy) * 2, 0, 1)
		push()
	end)
	drag(hueHit, function(p)
		h = math.min((rel(hueBar, p)), 0.999)
		push()
	end)
	drag(valHit, function(p)
		v = (rel(valBar, p))
		push()
	end)
	if hasAlpha then
		drag(alphaHit, function(p)
			a = 1 - (rel(alphaBar, p))
			push()
		end)
	end
	hex.FocusLost:Connect(function()
		local c = A.Math.FromHex(hex.Text)
		if c then
			h, s, v = c:ToHSV()
			push()
		else
			render()
		end
	end)
	modeBtn.MouseButton1Click:Connect(function()
		if mode == "Square" then
			mode = "Wheel"
			sq.Visible, whl.Visible = false, true
			hueBar.Visible, valBar.Visible = false, true
			mlabel.Text = "Square"
		else
			mode = "Square"
			sq.Visible, whl.Visible = true, false
			hueBar.Visible, valBar.Visible = true, false
			mlabel.Text = "Wheel"
		end
	end)
	for _, c in ipairs(CP.Recent) do
		local sw = UI.New("TextButton", {Size = UDim2.fromOffset(18, 18), BackgroundColor3 = c, BackgroundTransparency = 0}, recent)
		UI.Corner(sw, 5)
		UI.Stroke(sw, 1, Color3.new(1, 1, 1), 0.7)
		sw.MouseButton1Click:Connect(function()
			h, s, v = c:ToHSV()
			push()
		end)
	end
	render()

	current = {
		Close = function()
			if changed then
				local c = cur()
				for i = #CP.Recent, 1, -1 do
					if CP.Recent[i] == c then
						table.remove(CP.Recent, i)
					end
				end
				table.insert(CP.Recent, 1, c)
				while #CP.Recent > 8 do
					table.remove(CP.Recent)
				end
			end
			backdrop:Destroy()
			glass.Holder:Destroy()
		end,
	}
end

local Picker = {}
Picker.__index = Picker

function Picker:_Paint()
	self.Swatch.BackgroundColor3 = self.Value
end

function Picker:SetValue(c, silent)
	if typeof(c) == "table" then
		c = Color3.fromHSV(c[1], c[2], c[3])
	end
	self.Value = c
	self.Hue, self.Sat, self.Vib = c:ToHSV()
	self:_Paint()
	if not silent then
		self:_Emit(c)
	end
end

function Picker:SetValueRGB(c, silent)
	self:SetValue(c, silent)
end

function Picker:SetTransparency(t)
	self.Transparency = t
	self.Changed:Fire(self.Value)
end

function Picker:_Emit(c)
	if self.Callback then
		local ok, err = pcall(self.Callback, c)
		if not ok then
			warn("[AetherUI] color callback error: " .. tostring(err))
		end
	end
	self.Changed:Fire(c)
end

function Picker:OnChanged(fn)
	return self.Changed:Connect(fn)
end

function Picker:GetHex()
	return A.Math.ToHex(self.Value)
end

function Picker:Destroy()
	self.Swatch:Destroy()
end

function CP.New(parent, idx, info)
	local UI = A.UI
	info = info or {}
	local self = setmetatable({}, Picker)
	self.Idx, self.Kind, self.Parent, self.Info = idx, "ColorPicker", parent, info
	self.Value = info.Default or Color3.new(1, 1, 1)
	self.Transparency = info.Transparency
	self.HasAlpha = info.Transparency ~= nil
	self.Hue, self.Sat, self.Vib = self.Value:ToHSV()
	self.Callback = info.Callback
	self.Changed = A.Signal.new()
	self.Title = info.Title
	local host = parent:GetAddonHost(parent.IsCheckbox and 30 or 48)
	local sw = UI.New("TextButton", {Size = UDim2.fromOffset(26, 16), BackgroundColor3 = self.Value, BackgroundTransparency = 0, ZIndex = 5, LayoutOrder = 1}, host)
	UI.Corner(sw, 5)
	local st = UI.Stroke(sw, 1, Color3.new(1, 1, 1), 0.55)
	self.Swatch = sw
	sw.MouseButton1Click:Connect(function()
		CP.Open(sw, self.Value, self.Transparency, self.HasAlpha, function(c, al)
			self.Value = c
			self.Hue, self.Sat, self.Vib = c:ToHSV()
			if self.HasAlpha then
				self.Transparency = al
			end
			self:_Paint()
			self:_Emit(c)
		end, self.Title)
	end)
	if idx ~= nil then
		Library.Options[idx] = self
	end
	return self
end

function A.Base:AddColorPicker(idx, info)
	return CP.New(self, idx, info)
end
