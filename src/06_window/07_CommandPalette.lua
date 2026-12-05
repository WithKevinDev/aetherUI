-- Ctrl+K spotlight: fuzzy-search every tab and element, then jump to it (toggles and buttons fire instantly).
local CP = {}
A.CommandPalette = CP

local current

local function score(query, text)
	query, text = string.lower(query), string.lower(text)
	if query == "" then
		return 1
	end
	local s, ti = 0, 1
	for qi = 1, #query do
		local ch = string.sub(query, qi, qi)
		local found = string.find(text, ch, ti, true)
		if not found then
			return nil
		end
		s = s + (found == ti and 3 or 1) + (found == 1 and 2 or 0)
		ti = found + 1
	end
	if string.find(text, query, 1, true) then
		s = s + 10
	end
	return s
end

function CP.Close()
	if current then
		current.Close()
		current = nil
	end
end

function CP.Open(window)
	if current then
		CP.Close()
		return
	end
	local UI, Gui, Spring = A.UI, A.Gui, A.Spring
	local maid = A.Maid.new()
	local backdrop = Gui.Backdrop("Modal", CP.Close, 0.55, 1)
	local vp = Gui.ViewportSize()
	local w = math.min(460, vp.X - 24)
	local glass = A.NineSlice.Create(Gui.Layer("Modal"), {
		Size = UDim2.fromOffset(w, 360),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, vp.Y * 0.16),
		Radius = 14,
		ZIndex = 2,
		Canvas = true,
	})
	local sp = Spring.new(0, 16, 0.9)
	sp:OnStep(function(a)
		glass.Fade(1 - math.clamp(a, 0, 1))
		glass.Holder.Position = UDim2.new(0.5, 0, 0, vp.Y * 0.16 - 10 * (1 - a))
	end)
	sp:SetTarget(1)

	local boxFrame = UI.Surface(glass.Body, {Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 36)}, "Colors.Surface2", "Transparency.Surface2", 10)
	A.Icons.Create(boxFrame, "Search", 16, "Colors.SubText", {Position = UDim2.new(0, 10, 0.5, -8)})
	local box = UI.New("TextBox", {Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -44, 1, 0), PlaceholderText = "Search tabs, toggles, sliders, buttons...", TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false}, boxFrame)
	A.FontManager.Bind(box, "Body", 14)
	A.ThemeEngine.Bind(box, "TextColor3", "Colors.Text")
	A.ThemeEngine.Bind(box, "PlaceholderColor3", "Colors.SubText")
	local list = UI.New("ScrollingFrame", {Position = UDim2.fromOffset(10, 56), Size = UDim2.new(1, -20, 1, -66), AutomaticCanvasSize = Enum.AutomaticSize.Y}, glass.Body)
	UI.List(list, 3)

	local results, sel = {}, 1
	local rows = {}
	local function run(entry)
		CP.Close()
		local tab = entry.Tab
		if entry.Kind == "Tab" then
			window:SelectTab(tab)
			return
		end
		if tab then
			window:SelectTab(tab)
		end
		local el = entry.Element
		if el then
			if entry.Kind == "Toggle" or entry.Kind == "Checkbox" then
				el:SetValue(not el.Value)
			elseif entry.Kind == "Button" and el.Cells and el.Cells[1] then
				el.Cells[1]:Click()
			end
			if el.Flash then
				task.delay(0.15, function()
					el:Flash()
				end)
			end
		end
	end
	local function paint()
		for i, r in ipairs(rows) do
			r.bg.BackgroundTransparency = (i == sel) and 0.75 or 1
		end
	end
	local function refresh()
		for _, r in ipairs(rows) do
			r.btn:Destroy()
		end
		rows, results, sel = {}, {}, 1
		local scored = {}
		for _, e in ipairs(Library.Registry.Elements) do
			if (e.Window == nil or e.Window == window) and (e.Tab == nil or e.Tab.Window == window) and e.Name then
				local s = score(box.Text, tostring(e.Name))
				if s then
					scored[#scored + 1] = {e = e, s = s}
				end
			end
		end
		table.sort(scored, function(a, b)
			return a.s > b.s
		end)
		for i = 1, math.min(#scored, 40) do
			local e = scored[i].e
			results[i] = e
			local btn = UI.New("TextButton", {Size = UDim2.new(1, 0, 0, 32), LayoutOrder = i}, list)
			local bg = UI.New("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, btn)
			UI.Corner(bg, 8)
			A.ThemeEngine.Bind(bg, "BackgroundColor3", "Colors.Accent")
			UI.Label(btn, tostring(e.Name), "Body", 13, "Colors.Text", {Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -110, 1, 0), ZIndex = 2})
			local where = e.Tab and (e.Kind == "Tab" and "Tab" or (e.Tab.Name .. " \u{2022} " .. e.Kind)) or e.Kind
			UI.Label(btn, where, "Small", 11, "Colors.SubText", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0, 100, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 2})
			btn.MouseEnter:Connect(function()
				sel = i
				paint()
			end)
			btn.MouseButton1Click:Connect(function()
				run(e)
			end)
			rows[i] = {btn = btn, bg = bg}
		end
		paint()
	end
	box:GetPropertyChangedSignal("Text"):Connect(refresh)
	maid:Give(A.Input.Began:Connect(function(i)
		if i.KeyCode == Enum.KeyCode.Escape then
			CP.Close()
		elseif i.KeyCode == Enum.KeyCode.Down then
			sel = math.min(sel + 1, #rows)
			paint()
		elseif i.KeyCode == Enum.KeyCode.Up then
			sel = math.max(sel - 1, 1)
			paint()
		elseif i.KeyCode == Enum.KeyCode.Return and results[sel] then
			run(results[sel])
		end
	end))
	refresh()
	box:CaptureFocus()

	current = {
		Close = function()
			maid:Clean()
			backdrop:Destroy()
			glass.Holder:Destroy()
		end,
	}
end

function CP.Bind(window)
	window.Maid:Give(A.Input.Began:Connect(function(i)
		if i.KeyCode == Enum.KeyCode.K and (A.Input.KeyDown(Enum.KeyCode.LeftControl) or A.Input.KeyDown(Enum.KeyCode.RightControl)) and window.Visible then
			CP.Open(window)
		end
	end))
end

function Library:OpenCommandPalette()
	if Library.Window then
		CP.Open(Library.Window)
	end
end
