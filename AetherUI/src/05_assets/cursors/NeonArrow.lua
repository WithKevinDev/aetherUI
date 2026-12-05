-- Glowing accent arrow head.
A.Cursor.Register("NeonArrow", {
	Hotspot = Vector2.new(4, 3),
	Build = function(root)
		local UI, TE = A.UI, A.ThemeEngine
		local t = UI.New("TextLabel", {Size = UDim2.fromOffset(20, 20), Text = "\u{25B2}", TextSize = 18, Rotation = -28}, root)
		TE.Bind(t, "TextColor3", "Colors.Accent")
		local st = UI.Stroke(t, 1.5, Color3.new(1, 1, 1), 0.6)
		TE.Bind(st, "Color", "Colors.Accent2")
	end,
})
