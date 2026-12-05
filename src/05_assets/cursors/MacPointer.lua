-- White pointer with dark outline.
A.Cursor.Register("MacPointer", {
	Hotspot = Vector2.new(4, 3),
	Build = function(root)
		local UI = A.UI
		local t = UI.New("TextLabel", {Size = UDim2.fromOffset(20, 20), Text = "\u{25B2}", TextSize = 18, Rotation = -28, TextColor3 = Color3.new(1, 1, 1)}, root)
		UI.Stroke(t, 1.5, Color3.new(0, 0, 0), 0)
	end,
})
