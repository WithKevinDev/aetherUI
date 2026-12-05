-- Hairline glass separator with centre diamond ornament and optional section text.
local Divider = setmetatable({}, {__index = A.Base})
Divider.__index = Divider
A.Elements.Divider = Divider

function A.Mixin:AddDivider(text)
	local UI, TE = A.UI, A.ThemeEngine
	local info = type(text) == "table" and text or {Text = text}
	local el = A.Base.New(self, "Divider", nil, {Visible = info.Visible}, A.Row(16))
	setmetatable(el, Divider)
	local function line(pos, size, anchor)
		local f = UI.New("Frame", {AnchorPoint = anchor or Vector2.new(0, 0.5), Position = pos, Size = size, BackgroundTransparency = 0.55}, el.Holder)
		TE.Bind(f, "BackgroundColor3", "Colors.Stroke")
		UI.New("UIGradient", {Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		})}, f)
		return f
	end
	if info.Text and info.Text ~= "" then
		local lbl = UI.Label(el.Holder, info.Text, "Small", 11, "Colors.SubText", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			TextTruncate = Enum.TextTruncate.None,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		line(UDim2.new(0, 4, 0.5, 0), UDim2.new(0.5, -10, 0, 1))
		line(UDim2.new(1, -4, 0.5, 0), UDim2.new(0.5, -10, 0, 1), Vector2.new(1, 0.5))
		el.Label = lbl
	else
		line(UDim2.new(0, 4, 0.5, 0), UDim2.new(1, -8, 0, 1))
		local d = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(6, 6), Rotation = 45, BackgroundTransparency = 0}, el.Holder)
		TE.Bind(d, "BackgroundColor3", "Colors.Accent")
	end
	return el
end
