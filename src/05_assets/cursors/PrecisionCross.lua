-- Thin crosshair with a centre gap.
A.Cursor.Register("PrecisionCross", {
	Hotspot = Vector2.new(10, 10),
	Build = function(root)
		local UI, TE = A.UI, A.ThemeEngine
		local specs = {
			{UDim2.fromOffset(0, 9), UDim2.fromOffset(6, 2)},
			{UDim2.fromOffset(14, 9), UDim2.fromOffset(6, 2)},
			{UDim2.fromOffset(9, 0), UDim2.fromOffset(2, 6)},
			{UDim2.fromOffset(9, 14), UDim2.fromOffset(2, 6)},
		}
		for _, s in ipairs(specs) do
			local f = UI.New("Frame", {Position = s[1], Size = s[2], BackgroundTransparency = 0}, root)
			TE.Bind(f, "BackgroundColor3", "Colors.Text")
		end
	end,
})
