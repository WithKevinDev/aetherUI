-- Right-click glass context menu: pin controls, copy values, reset defaults.
local CM = {}
A.ContextMenu = CM

local current

function CM.Close()
	if current then
		local c = current
		current = nil
		c.Close()
	end
end

-- pos: screen pixels. items: {{Text, Callback, Disabled, Danger}, {Divider = true}}
function CM.Open(pos, items)
	CM.Close()
	local UI, Gui, Spring = A.UI, A.Gui, A.Spring
	local backdrop = Gui.Backdrop("Popups", CM.Close, 1, 1)
	local rowH = 28
	local count = 0
	for _, it in ipairs(items) do
		count = count + (it.Divider and 0.3 or 1)
	end
	local W, H = 176, math.floor(count * rowH + 10)
	local lp = Gui.ToLocal(pos)
	local vp = Gui.ViewportSize()
	local x = math.clamp(lp.X, 4, vp.X - W - 4)
	local y = math.clamp(lp.Y, 4, vp.Y - H - 4)
	local glass = A.NineSlice.Create(Gui.Layer("Popups"), {Size = UDim2.fromOffset(W, H), Position = UDim2.fromOffset(x, y), Radius = 10, ZIndex = 2, Canvas = true})
	A.Cursor.Attach(glass.Holder)
	local sp = Spring.new(0, 20, 0.9)
	sp:OnStep(function(a)
		glass.Fade(1 - math.clamp(a, 0, 1))
		glass.Holder.Position = UDim2.fromOffset(x, y - 5 * (1 - a))
	end)
	sp:SetTarget(1)
	local list = UI.New("Frame", {Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10)}, glass.Body)
	UI.List(list, 0)
	for i, it in ipairs(items) do
		if it.Divider then
			local d = UI.New("Frame", {Size = UDim2.new(1, 0, 0, rowH * 0.3), LayoutOrder = i}, list)
			local line = UI.New("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 1), BackgroundTransparency = 0.7}, d)
			A.ThemeEngine.Bind(line, "BackgroundColor3", "Colors.Stroke")
		else
			local b = UI.New("TextButton", {Size = UDim2.new(1, 0, 0, rowH), LayoutOrder = i}, list)
			local bg = UI.New("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, b)
			UI.Corner(bg, 7)
			A.ThemeEngine.Bind(bg, "BackgroundColor3", it.Danger and "Colors.Danger" or "Colors.Accent")
			local lbl = UI.Label(b, it.Text, "Body", 13, it.Danger and "Colors.Danger" or "Colors.Text", {Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -16, 1, 0), ZIndex = 2})
			if it.Disabled then
				lbl.TextTransparency = 0.6
			else
				b.MouseEnter:Connect(function()
					A.Tween.To(bg, 0.12, {BackgroundTransparency = 0.85})
				end)
				b.MouseLeave:Connect(function()
					A.Tween.To(bg, 0.15, {BackgroundTransparency = 1})
				end)
				b.MouseButton1Click:Connect(function()
					CM.Close()
					if it.Callback then
						local ok, err = pcall(it.Callback)
						if not ok then
							warn("[AetherUI] context menu error: " .. tostring(err))
						end
					end
				end)
			end
		end
	end
	current = {
		Close = function()
			backdrop:Destroy()
			glass.Holder:Destroy()
		end,
	}
end
