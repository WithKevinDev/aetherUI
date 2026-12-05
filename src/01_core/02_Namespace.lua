-- Global namespace: Library state tables, shared metrics and the tiny instance factory used everywhere.
Library.Version = "1.0.0"
Library.Options = {}
Library.Toggles = {}
Library.Labels = {}
Library.Buttons = {}
Library.Addons = {}
Library.Signals = {}
Library.Registry = {Elements = {}, Windows = {}}
Library.Unloaded = false
Library.Internal = A
Library.Scheme = {}

A.Elements = {}
A.Mixin = {}
A.KeyPickers = {}
A.Density = 1
A.Metrics = {Gap = 6, Pad = 10}

function A.Row(n)
	return math.max(16, math.floor(n * A.Density + 0.5))
end

function Library.IsTyping()
	return game:GetService("UserInputService"):GetFocusedTextBox() ~= nil
end

local UI = {}
A.UI = UI

local DEFAULTS = {
	Frame = {BackgroundTransparency = 1, BorderSizePixel = 0},
	CanvasGroup = {BackgroundTransparency = 1, BorderSizePixel = 0},
	ScrollingFrame = {BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new()},
	TextLabel = {BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", TextSize = 13},
	TextButton = {BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, TextSize = 13},
	TextBox = {BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", TextSize = 13, ClearTextOnFocus = false},
	ImageLabel = {BackgroundTransparency = 1, BorderSizePixel = 0},
	ImageButton = {BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false},
	ViewportFrame = {BackgroundTransparency = 1, BorderSizePixel = 0},
}

function UI.New(class, props, parent)
	local inst = Instance.new(class)
	local d = DEFAULTS[class]
	if d then
		for k, v in pairs(d) do
			inst[k] = v
		end
	end
	if props then
		for k, v in pairs(props) do
			inst[k] = v
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

function UI.Corner(parent, radius)
	local r = UDim.new(0, radius or 8)
	if radius == "full" then
		r = UDim.new(1, 0)
	end
	return UI.New("UICorner", {CornerRadius = r}, parent)
end

function UI.Stroke(parent, thickness, color, transparency)
	return UI.New("UIStroke", {
		Thickness = thickness or 1,
		Color = color or Color3.new(1, 1, 1),
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

function UI.Padding(parent, l, t, r, b)
	return UI.New("UIPadding", {
		PaddingLeft = UDim.new(0, l or 0),
		PaddingTop = UDim.new(0, t or l or 0),
		PaddingRight = UDim.new(0, r or l or 0),
		PaddingBottom = UDim.new(0, b or t or l or 0),
	}, parent)
end

function UI.List(parent, pad, dir, halign, valign)
	return UI.New("UIListLayout", {
		Padding = UDim.new(0, pad or 0),
		FillDirection = dir or Enum.FillDirection.Vertical,
		HorizontalAlignment = halign or Enum.HorizontalAlignment.Left,
		VerticalAlignment = valign or Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, parent)
end

function UI.Bind(inst, prop, key, xform)
	return A.ThemeEngine.Bind(inst, prop, key, xform)
end

function UI.Label(parent, text, role, size, colorKey, props)
	local p = {
		Text = text or "",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Size = UDim2.fromScale(1, 1),
		TextTruncate = Enum.TextTruncate.AtEnd,
	}
	if props then
		for k, v in pairs(props) do
			p[k] = v
		end
	end
	local l = UI.New("TextLabel", p, parent)
	A.FontManager.Bind(l, role or "Body", size or 13)
	A.ThemeEngine.Bind(l, "TextColor3", colorKey or "Colors.Text")
	return l
end

function UI.Surface(parent, props, colorKey, transKey, radius)
	local f = UI.New("Frame", props or {}, parent)
	f.BackgroundTransparency = 0
	A.ThemeEngine.Bind(f, "BackgroundColor3", colorKey or "Colors.Surface2")
	A.ThemeEngine.Bind(f, "BackgroundTransparency", transKey or "Transparency.Surface2")
	UI.Corner(f, radius or 8)
	local s = UI.Stroke(f, 1)
	A.ThemeEngine.Bind(s, "Color", "Colors.Stroke")
	A.ThemeEngine.Bind(s, "Transparency", "Transparency.Stroke")
	return f, s
end

function UI.Hit(parent, props)
	local p = {Size = UDim2.fromScale(1, 1), ZIndex = 2}
	if props then
		for k, v in pairs(props) do
			p[k] = v
		end
	end
	return UI.New("TextButton", p, parent)
end
