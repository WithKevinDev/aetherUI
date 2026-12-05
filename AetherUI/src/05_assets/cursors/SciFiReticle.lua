-- Ring reticle with four ticks and a centre pip.
A.Cursor.Register("SciFiReticle", {
	Hotspot = Vector2.new(14, 14),
	Build = function(root)
		local UI, TE = A.UI, A.ThemeEngine
		local ring = UI.New("Frame", {Size = UDim2.fromOffset(28, 28)}, root)
		UI.Corner(ring, "full")
		local st = UI.Stroke(ring, 1.5, Color3.new(1, 1, 1), 0.15)
		TE.Bind(st, "Color", "Colors.Accent")
		local ticks = {
			{UDim2.new(0.5, -1, 0, -5), UDim2.fromOffset(2, 7)},
			{UDim2.new(0.5, -1, 1, -2), UDim2.fromOffset(2, 7)},
			{UDim2.new(0, -5, 0.5, -1), UDim2.fromOffset(7, 2)},
			{UDim2.new(1, -2, 0.5, -1), UDim2.fromOffset(7, 2)},
		}
		for _, s in ipairs(ticks) do
			local f = UI.New("Frame", {Position = s[1], Size = s[2], BackgroundTransparency = 0}, ring)
			TE.Bind(f, "BackgroundColor3", "Colors.Accent")
		end
		local pip = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(3, 3), BackgroundTransparency = 0}, ring)
		TE.Bind(pip, "BackgroundColor3", "Colors.Accent2")
		UI.Corner(pip, "full")
	end,
})
