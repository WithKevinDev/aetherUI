-- Glass text box with numeric filter, placeholder, max length and clear-on-focus.
local Input = setmetatable({}, {__index = A.Base})
Input.__index = Input
A.Elements.Input = Input

function Input.New(container, idx, info)
	local UI, TE, Spring = A.UI, A.ThemeEngine, A.Spring
	info = info or {}
	local hasLabel = info.Text ~= nil and info.Text ~= ""
	local self = A.Base.New(container, "Input", idx, info, hasLabel and A.Row(52) or A.Row(30))
	setmetatable(self, Input)
	self.Default = info.Default or ""
	self.Value = self.Default
	self.Numeric = info.Numeric == true
	self.Finished = info.Finished == true
	self.MaxLength = info.MaxLength
	if hasLabel then
		self.Label = UI.Label(self.Holder, info.Text, "Body", 13, "Colors.Text", {Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, 20)})
	end
	local field, stroke = UI.Surface(self.Holder, {Position = UDim2.fromOffset(0, hasLabel and 22 or 0), Size = UDim2.new(1, 0, 0, 28)}, "Colors.Surface2", "Transparency.Surface2", 8)
	local box = UI.New("TextBox", {
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -20, 1, 0),
		Text = self.Default,
		PlaceholderText = info.Placeholder or "",
		ClearTextOnFocus = info.ClearTextOnFocus == true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 2,
	}, field)
	A.FontManager.Bind(box, "Body", 13)
	TE.Bind(box, "TextColor3", "Colors.Text")
	TE.Bind(box, "PlaceholderColor3", "Colors.SubText")
	self.Box = box
	local focus = Spring.new(0, 16, 1)
	focus:OnStep(function(a)
		stroke.Color = TE.Get("Colors.Stroke"):Lerp(TE.Get("Colors.Accent"), a)
		stroke.Transparency = TE.Get("Transparency.Stroke") * (1 - a)
	end)
	box.Focused:Connect(function()
		focus:SetTarget(1)
	end)
	local function sanitize()
		local t = box.Text
		if self.Numeric then
			t = string.gsub(t, "[^%d%.%-]", "")
		end
		if self.MaxLength and #t > self.MaxLength then
			t = string.sub(t, 1, self.MaxLength)
		end
		if t ~= box.Text then
			box.Text = t
		end
		return t
	end
	box.FocusLost:Connect(function(enter)
		focus:SetTarget(0)
		local t = sanitize()
		if self.Finished then
			if enter then
				self:SetValue(t)
			end
		end
	end)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local t = sanitize()
		if not self.Finished then
			self:SetValue(t)
		end
	end)
	self:EnableMenu(field, false)
	return self
end

function Input:SetValue(v, silent)
	v = tostring(v or "")
	if self.Box.Text ~= v then
		self.Box.Text = v
	end
	if self.Value == v then
		return
	end
	self.Value = v
	if not silent then
		self:_Emit(v)
	end
end

function Input:Reset()
	self:SetValue(self.Default)
end

function A.Mixin:AddInput(idx, info)
	return Input.New(self, idx, info)
end
