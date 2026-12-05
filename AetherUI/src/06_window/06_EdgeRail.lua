-- Edge rail: push the window past a screen edge to dock it into a slim strip of glowing tab icons.
local ER = {}
A.EdgeRail = ER

local function build(window, side)
	local UI, Gui, Spring = A.UI, A.Gui, A.Spring
	local n = #window.TabList
	local h = n * 40 + 62
	local rail = A.NineSlice.Create(Gui.Layer("Rail"), {
		Name = "Rail",
		Size = UDim2.fromOffset(52, h),
		AnchorPoint = Vector2.new(side == "Left" and 0 or 1, 0.5),
		Radius = 16,
	})
	rail.Holder.ZIndex = 3
	local list = UI.New("Frame", {Size = UDim2.fromScale(1, 1)}, rail.Body)
	UI.Padding(list, 6, 6, 6, 6)
	UI.List(list, 4, Enum.FillDirection.Vertical, Enum.HorizontalAlignment.Center)
	local pop = A.Header.IconButton(list, "Expand", 36, function()
		ER.Undock(window)
	end, "Restore window")
	pop.LayoutOrder = 0
	local state = {Rail = rail, Buttons = {}, Side = side}
	for i, tab in ipairs(window.TabList) do
		local b = UI.New("TextButton", {Name = tab.Name, Size = UDim2.fromOffset(40, 36), LayoutOrder = i}, list)
		local bg, _ = UI.Surface(b, {Size = UDim2.fromScale(1, 1), ZIndex = 1}, "Colors.Surface2", "Transparency.Surface2", 10)
		A.Icons.Create(b, tab.Icon or "Dot", 18, "Colors.Text", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 3})
		local glow = A.Glow.Create(b, {Radius = 10, Layers = 4, Intensity = 1})
		glow.SetVisible(false)
		state.Buttons[tab] = {Glow = glow}
		A.Tooltip.Attach(b, tab.Name)
		b.MouseButton1Click:Connect(function()
			window:SelectTab(tab)
			ER.Undock(window)
		end)
	end
	state.X = Spring.new(side == "Left" and -60 or 60, 10, 0.8)
	state.X:OnStep(function(x)
		rail.Holder.Position = UDim2.new(side == "Left" and 0 or 1, x, 0.5, 0)
	end)
	A.Cursor.Attach(rail.Holder)
	return state
end

function ER.SetActive(window, tab)
	local st = window.RailState
	if not st then
		return
	end
	for t, b in pairs(st.Buttons) do
		b.Glow.SetVisible(t == tab)
	end
end

function ER.Dock(window, side)
	if window.Docked then
		return
	end
	window.RailState = build(window, side)
	window.Docked = side
	window:SetVisible(false)
	window.RailState.X:SetTarget(side == "Left" and 8 or -8)
	ER.SetActive(window, window.ActiveTab)
end

function ER.Undock(window)
	local st = window.RailState
	if not st then
		return
	end
	window.Docked = nil
	window.RailState = nil
	st.X:SetTarget(st.Side == "Left" and -80 or 80)
	task.delay(0.5, function()
		st.Rail.Holder:Destroy()
	end)
	local vp = A.Gui.ViewportSize()
	local c = Vector2.new(st.Side == "Left" and window.SizeV.X / 2 + 16 or vp.X - window.SizeV.X / 2 - 16, vp.Y / 2)
	window.DragCtl.SetPosition(c, true)
	window:SetVisible(true)
end

function ER.OnDrop(window, center)
	if window.Opts.EdgeDock == false or window.Docked or #window.TabList == 0 then
		return
	end
	local vp = A.Gui.ViewportSize()
	local left = center.X - window.SizeV.X / 2
	local right = center.X + window.SizeV.X / 2
	if left < -40 then
		ER.Dock(window, "Left")
	elseif right > vp.X + 40 then
		ER.Dock(window, "Right")
	end
end
