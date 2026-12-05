-- Single accent dot.
A.Cursor.Register("MinimalDot", {
	Hotspot = Vector2.new(4, 4),
	Build = function(root)
		local UI, TE = A.UI, A.ThemeEngine
		local d = UI.New("Frame", {Size = UDim2.fromOffset(8, 8), BackgroundTransparency = 0}, root)
		UI.Corner(d, "full")
		TE.Bind(d, "BackgroundColor3", "Colors.Accent")
		local st = UI.Stroke(d, 1, Color3.new(0, 0, 0), 0.5)
	end,
})
