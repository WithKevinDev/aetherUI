-- Glass frame builder: stacked soft shadows, themed body, refraction sheen, inner highlight, specular rim.
-- Built from layered rounded frames (no image assets needed, so it is resolution independent).
local NS = {}
A.NineSlice = NS

function NS.Create(parent, o)
	o = o or {}
	local UI, TE = A.UI, A.ThemeEngine
	local radius = o.Radius or 12
	local holder = UI.New("Frame", {
		Name = o.Name or "Glass",
		Size = o.Size or UDim2.fromOffset(200, 100),
		Position = o.Position or UDim2.new(),
		AnchorPoint = o.AnchorPoint or Vector2.zero,
		ZIndex = o.ZIndex or 1,
		LayoutOrder = o.LayoutOrder or 0,
		AutomaticSize = o.Auto and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
	}, parent)
	local shadows = {}
	if o.Shadow ~= false and not o.Auto then
		for i = 1, 4 do
			local s = UI.New("Frame", {
				Name = "Shadow" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, i * 3),
				Size = UDim2.new(1, i * 8, 1, i * 8),
				BackgroundColor3 = Color3.new(0, 0, 0),
				BackgroundTransparency = 0.93 + i * 0.01,
				ZIndex = 0,
			}, holder)
			UI.Corner(s, radius + i * 4)
			shadows[i] = {frame = s, base = 0.93 + i * 0.01}
		end
	end
	local body = UI.New(o.Canvas and "CanvasGroup" or "Frame", {
		Name = "Body",
		Size = o.Auto and UDim2.new(1, 0, 0, 0) or UDim2.fromScale(1, 1),
		AutomaticSize = o.Auto and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
		BackgroundTransparency = 0,
		ZIndex = 1,
	}, holder)
	TE.Bind(body, "BackgroundColor3", o.ColorKey or "Colors.Surface")
	TE.Bind(body, "BackgroundTransparency", o.TransKey or "Transparency.Surface")
	UI.Corner(body, radius)
	local stroke = UI.Stroke(body, 1)
	TE.Bind(stroke, "Color", "Colors.Stroke")
	TE.Bind(stroke, "Transparency", "Transparency.Stroke")
	if o.Refraction ~= false then
		local sheen = UI.New("Frame", {
			Name = "Sheen",
			Size = UDim2.fromScale(1, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0,
			ZIndex = 0,
		}, body)
		UI.Corner(sheen, radius)
		UI.New("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.9),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, sheen)
		local inner = UI.New("Frame", {
			Name = "Inner",
			Position = UDim2.fromOffset(1, 1),
			Size = UDim2.new(1, -2, 1, -2),
			ZIndex = 0,
		}, body)
		UI.Corner(inner, math.max(radius - 1, 0))
		local ist = UI.Stroke(inner, 1, Color3.new(1, 1, 1), 0.88)
		UI.New("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.55),
				NumberSequenceKeypoint.new(0.5, 0.95),
				NumberSequenceKeypoint.new(1, 0.85),
			}),
		}, ist)
	end
	if o.Specular ~= false then
		A.Specular.Add(body, radius, {Track = o.TrackMouse})
	end
	if o.Noise then
		A.Noise.Add(body, radius)
	end
	local glass = {Holder = holder, Body = body, Shadows = shadows, Stroke = stroke}
	function glass.Fade(a)
		if o.Canvas then
			body.GroupTransparency = a
		end
		for _, s in ipairs(shadows) do
			s.frame.BackgroundTransparency = s.base + (1 - s.base) * a
		end
	end
	return glass
end
