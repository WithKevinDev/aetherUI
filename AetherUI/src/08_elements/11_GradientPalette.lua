-- Interactive multi-stop gradient editor with draggable stops, click-to-add, right-click-to-remove and presets.
local GP = setmetatable({}, {__index = A.Base})
GP.__index = GP
A.Elements.GradientPalette = GP

function GP.New(container, idx, info)
	local UI, TE, GE, Gui = A.UI, A.ThemeEngine, A.GradientEditor, A.Gui
	info = info or {}
	local self = A.Base.New(container, "GradientPalette", idx, info, A.Row(info.Presets == false and 62 or 86))
	setmetatable(self, GP)
	local def = info.Default
	if typeof(def) == "ColorSequence" then
		self.Stops = GE.FromColorSequence(def)
	elseif type(def) == "table" then
		self.Stops = GE.Clone(def)
	else
		self.Stops = GE.Clone(GE.Presets[1].Stops)
	end
	self.DefaultStops = GE.Clone(self.Stops)
	self.Value = GE.ToColorSequence(self.Stops)
	self.Label = UI.Label(self.Holder, info.Text or "Gradient", "Body", 13, "Colors.Text", {Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, 20)})
	local bar = UI.New("Frame", {Position = UDim2.fromOffset(6, 24), Size = UDim2.new(1, -12, 0, 18), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0}, self.Holder)
	UI.Corner(bar, 6)
	local st = UI.Stroke(bar, 1)
	TE.Bind(st, "Color", "Colors.Stroke")
	self.Grad = UI.New("UIGradient", {Color = self.Value}, bar)
	self.Bar = bar
	local barHit = UI.New("TextButton", {Size = UDim2.fromScale(1, 1), ZIndex = 2}, bar)
	self.Handles = UI.New("Frame", {Position = UDim2.fromOffset(6, 44), Size = UDim2.new(1, -12, 0, 16)}, self.Holder)

	barHit.MouseButton1Click:Connect(function()
		local lp = Gui.ToLocal(A.Input.Pos() - bar.AbsolutePosition).X
		local t = math.clamp(lp / Gui.ToLocal(bar.AbsoluteSize).X, 0.02, 0.98)
		GE.AddStop(self.Stops, t)
		self:_Rebuild()
		self:_Commit()
	end)

	if info.Presets ~= false then
		local row = UI.New("Frame", {Position = UDim2.fromOffset(6, 64), Size = UDim2.new(1, -12, 0, 16)}, self.Holder)
		UI.List(row, 5, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
		for _, p in ipairs(GE.Presets) do
			local b = UI.New("TextButton", {Size = UDim2.fromOffset(34, 14), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0}, row)
			UI.Corner(b, 4)
			UI.New("UIGradient", {Color = GE.ToColorSequence(p.Stops)}, b)
			A.Tooltip.Attach(b, p.Name)
			b.MouseButton1Click:Connect(function()
				self:SetValue(p.Stops)
			end)
		end
	end
	self:_Rebuild()
	self:EnableMenu(self.Label, false)
	return self
end

function GP:_Commit(silent)
	self.Value = A.GradientEditor.ToColorSequence(self.Stops)
	self.Grad.Color = self.Value
	if not silent then
		self:_Emit(self.Value)
	end
end

function GP:_Rebuild()
	local UI, GE, Gui = A.UI, A.GradientEditor, A.Gui
	for _, c in ipairs(self.Handles:GetChildren()) do
		c:Destroy()
	end
	GE.Sort(self.Stops)
	local n = #self.Stops
	for i, stop in ipairs(self.Stops) do
		local hnd = UI.New("TextButton", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(stop.Position, 0, 0, 0), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = stop.Color, BackgroundTransparency = 0, ZIndex = 3}, self.Handles)
		UI.Corner(hnd, "full")
		UI.Stroke(hnd, 2, Color3.new(1, 1, 1), 0)
		local moved = false
		A.Input.Drag(hnd, {
			Start = function()
				moved = false
			end,
			Move = function(p, d)
				if math.abs(d.X) < 3 then
					return
				end
				moved = true
				if i == 1 or i == n then
					return
				end
				local lp = Gui.ToLocal(p.X - self.Handles.AbsolutePosition.X)
				stop.Position = math.clamp(lp / Gui.ToLocal(self.Handles.AbsoluteSize.X), 0.01, 0.99)
				hnd.Position = UDim2.new(stop.Position, 0, 0, 0)
				self:_Commit()
			end,
			End = function()
				if moved then
					self:_Rebuild()
				end
			end,
		})
		hnd.MouseButton1Click:Connect(function()
			if moved then
				return
			end
			A.ColorPicker.Open(hnd, stop.Color, nil, false, function(c)
				stop.Color = c
				hnd.BackgroundColor3 = c
				self:_Commit()
			end, "Stop " .. i)
		end)
		hnd.MouseButton2Click:Connect(function()
			if GE.RemoveStop(self.Stops, i) then
				self:_Rebuild()
				self:_Commit()
			end
		end)
	end
end

function GP:SetValue(v, silent)
	local GE = A.GradientEditor
	if typeof(v) == "ColorSequence" then
		self.Stops = GE.FromColorSequence(v)
	elseif type(v) == "table" then
		self.Stops = GE.Clone(v)
	else
		return
	end
	self:_Rebuild()
	self:_Commit(silent)
end

function GP:GetStops()
	return A.GradientEditor.Clone(self.Stops)
end

function GP:Reset()
	self:SetValue(self.DefaultStops)
end

function GP:_Display()
	local out = {}
	for _, s in ipairs(self.Stops) do
		out[#out + 1] = string.format("%.2f:%s", s.Position, A.Math.ToHex(s.Color))
	end
	return table.concat(out, " ")
end

function A.Mixin:AddGradientPalette(idx, info)
	return GP.New(self, idx, info)
end
