-- Backdrop-dimmed modal confirmation dialog.
function Library:Dialog(o)
	o = o or {}
	local UI, Gui, TE, Spring = A.UI, A.Gui, A.ThemeEngine, A.Spring
	local maid = A.Maid.new()
	local dlg = {}
	local cancelable = o.Cancelable ~= false
	local backdrop = Gui.Backdrop("Modal", function()
		if cancelable then
			dlg.Close()
		end
	end, 0.5, 1)
	local glass = A.NineSlice.Create(Gui.Layer("Modal"), {
		Name = "Dialog",
		Size = UDim2.new(0, 340, 0, 0),
		Auto = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Radius = 16,
		ZIndex = 2,
	})
	glass.Holder.Position = UDim2.fromScale(0.5, 0.5)
	local pop = UI.New("UIScale", {Scale = 0.9}, glass.Holder)
	local sp = Spring.new(0, 16, 0.8)
	sp:OnStep(function(a)
		pop.Scale = 0.9 + 0.1 * a
	end)
	sp:SetTarget(1)
	local body = glass.Body
	UI.Padding(body, 18, 16, 18, 16)
	UI.List(body, 8)
	UI.Label(body, o.Title or "Confirm", "Title", 16, "Colors.Text", {Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 1})
	if o.Description then
		UI.Label(body, o.Description, "Body", 13, "Colors.SubText", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.None,
			TextYAlignment = Enum.TextYAlignment.Top,
			LayoutOrder = 2,
		})
	end
	local row = UI.New("Frame", {Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 3}, body)
	UI.List(row, 8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
	local buttons = o.Buttons or {{Text = "OK"}}
	for i, bdef in ipairs(buttons) do
		local style = bdef.Style
		local colorKey = style == "Danger" and "Colors.Danger" or (style == "Primary" and "Colors.Accent" or "Colors.Surface2")
		local b = UI.New("TextButton", {Size = UDim2.fromOffset(96, 32), LayoutOrder = i}, row)
		local bg = UI.Surface(b, {Size = UDim2.fromScale(1, 1), ZIndex = 1}, colorKey, "Transparency.Surface2", 9)
		UI.Label(bg, bdef.Text or "OK", "Bold", 13, style and "Colors.Background" or "Colors.Text", {TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2})
		A.Ripple.Attach(b, {Radius = 9})
		b.MouseButton1Click:Connect(function()
			A.Sound.Play("Click")
			dlg.Close()
			if bdef.Callback then
				local ok, err = pcall(bdef.Callback)
				if not ok then
					warn("[AetherUI] dialog callback error: " .. tostring(err))
				end
			end
		end)
	end
	local closed = false
	function dlg.Close()
		if closed then
			return
		end
		closed = true
		maid:Clean()
		backdrop:Destroy()
		glass.Holder:Destroy()
		if o.OnClose then
			pcall(o.OnClose)
		end
	end
	maid:Give(A.Input.Began:Connect(function(i)
		if cancelable and i.KeyCode == Enum.KeyCode.Escape then
			dlg.Close()
		end
	end))
	A.Sound.Play("Chime")
	return dlg
end
