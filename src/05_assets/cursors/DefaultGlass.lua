-- Glass orb with a bright core.
A.Cursor.Register("DefaultGlass", {
	Hotspot = Vector2.new(9, 9),
	Build = function(root)
		local UI, TE = A.UI, A.ThemeEngine
		local orb = UI.New("Frame", {Size = UDim2.fromOffset(18, 18), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.78}, root)
		UI.Corner(orb, "full")
		local st = UI.Stroke(orb, 1.5, Color3.new(1, 1, 1), 0.2)
		TE.Bind(st, "Color", "Colors.Accent")
		local core = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 4), BackgroundTransparency = 0}, orb)
		TE.Bind(core, "BackgroundColor3", "Colors.Accent")
		UI.Corner(core, "full")
	end,
})
