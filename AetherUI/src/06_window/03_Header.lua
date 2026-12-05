-- Window header: icon, title, subtitle, search / theme / minimise / close controls.
local H = {Height = 46}
A.Header = H

function H.IconButton(parent, icon, size, onClick, tip)
	local UI, TE = A.UI, A.ThemeEngine
	local btn = UI.New("TextButton", {Size = UDim2.fromOffset(size, size), ZIndex = 5}, parent)
	local bg = UI.New("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, btn)
	UI.Corner(bg, "full")
	TE.Bind(bg, "BackgroundColor3", "Colors.Accent")
	A.Icons.Create(btn, icon, math.floor(size * 0.55), "Colors.SubText", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 6,
	})
	btn.MouseEnter:Connect(function()
		A.Tween.To(bg, 0.15, {BackgroundTransparency = 0.82})
	end)
	btn.MouseLeave:Connect(function()
		A.Tween.To(bg, 0.2, {BackgroundTransparency = 1})
	end)
	btn.MouseButton1Click:Connect(function()
		A.Sound.Play("Click")
		if onClick then
			onClick()
		end
	end)
	if tip then
		A.Tooltip.Attach(btn, tip)
	end
	return btn
end

function H.Create(window, opts)
	local UI, TE = A.UI, A.ThemeEngine
	local self = {}
	local frame = UI.New("Frame", {Name = "Header", Size = UDim2.new(1, 0, 0, H.Height), ZIndex = 2}, window.Body)
	self.Frame = frame
	self.DragHandle = UI.New("TextButton", {Name = "DragHandle", Size = UDim2.fromScale(1, 1), ZIndex = 1}, frame)

	local x = 16
	if window.Icon then
		A.Icons.Create(frame, window.Icon, 22, "Colors.Accent", {Position = UDim2.new(0, 14, 0.5, -11), ZIndex = 3})
		x = 44
	end
	self.Title = UI.Label(frame, window.Title, "Title", 15, "Colors.Text", {
		Position = UDim2.new(0, x, 0, 7),
		Size = UDim2.new(0.5, -x, 0, 20),
		ZIndex = 3,
	})
	self.Subtitle = UI.Label(frame, window.Footer, "Small", 11, "Colors.SubText", {
		Position = UDim2.new(0, x, 0, 25),
		Size = UDim2.new(0.5, -x, 0, 14),
		ZIndex = 3,
	})
	self.Subtitle.Visible = (window.Footer ~= "")

	local row = UI.New("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0, 0, 0, 30), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 5}, frame)
	UI.List(row, 4, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
	H.IconButton(row, "Search", 28, function()
		A.CommandPalette.Open(window)
	end, "Command palette (Ctrl+K)")
	H.IconButton(row, "Palette", 28, function()
		local n = TE.Next()
		Library:Notify({Title = "Theme", Description = n, Time = 1.6})
	end, "Cycle theme")
	H.IconButton(row, "Minus", 28, function()
		window:Minimize(true)
	end, "Minimise")
	H.IconButton(row, "X", 28, function()
		window:SetVisible(false)
	end, "Hide")

	local line = UI.New("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, -24, 0, 1), BackgroundTransparency = 0.7}, frame)
	line.Position = UDim2.new(0, 12, 1, 0)
	TE.Bind(line, "BackgroundColor3", "Colors.Stroke")

	function self.SetTitle(t)
		self.Title.Text = t
	end
	function self.SetSubtitle(t)
		self.Subtitle.Text = t
		self.Subtitle.Visible = t ~= ""
	end
	return self
end
