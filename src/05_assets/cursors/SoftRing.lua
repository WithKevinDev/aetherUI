-- Soft translucent ring.
A.Cursor.Register("SoftRing", {
	Hotspot = Vector2.new(11, 11),
	Build = function(root)
		local UI, TE = A.UI, A.ThemeEngine
		local ring = UI.New("Frame", {Size = UDim2.fromOffset(22, 22), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.9}, root)
		UI.Corner(ring, "full")
		local st = UI.Stroke(ring, 2, Color3.new(1, 1, 1), 0.35)
		TE.Bind(st, "Color", "Colors.Text")
	end,
})
