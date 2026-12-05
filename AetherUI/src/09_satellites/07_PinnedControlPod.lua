-- Pin a toggle / slider / button out of the window (right-click -> Pin to HUD) as a standalone floating mini widget.
local P = {Pins = {}}
A.PinnedControlPod = P

local function def(el)
	local title = tostring(el.Text or el.Idx or el.Kind)
	if el.Kind == "Toggle" or el.Kind == "Checkbox" then
		return {
			Title = title,
			Size = Vector2.new(180, 62),
			Closable = true,
			Build = function(content, pod)
				local UI, TE = A.UI, A.ThemeEngine
				local btn = UI.New("TextButton", {Size = UDim2.fromScale(1, 1)}, content)
				local bg = UI.Surface(btn, {Size = UDim2.fromScale(1, 1), ZIndex = 1}, "Colors.Surface2", "Transparency.Surface2", 8)
				local lbl = UI.Label(bg, "", "Bold", 12, "Colors.Text", {TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2})
				local function paint(v)
					lbl.Text = v and "ON" or "OFF"
					bg.BackgroundColor3 = TE.Get("Colors.Surface2"):Lerp(TE.Get("Colors.Accent"), v and 0.45 or 0)
				end
				paint(el.Value)
				btn.MouseButton1Click:Connect(function()
					el:SetValue(not el.Value)
				end)
				pod.Maid:Give(el.Changed:Connect(paint))
			end,
		}
	elseif el.Kind == "Slider" then
		return {
			Title = title,
			Size = Vector2.new(200, 70),
			Closable = true,
			Build = function(content, pod)
				local UI, TE, Gui = A.UI, A.ThemeEngine, A.Gui
				local lbl = UI.Label(content, "", "Mono", 12, "Colors.Text", {Size = UDim2.new(1, 0, 0, 18)})
				local track = UI.New("Frame", {Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 8), BackgroundTransparency = 0}, content)
				UI.Corner(track, "full")
				TE.Bind(track, "BackgroundColor3", "Colors.Surface2")
				local fill = UI.New("Frame", {Size = UDim2.fromScale(0, 1), BackgroundTransparency = 0}, track)
				UI.Corner(fill, "full")
				TE.Bind(fill, "BackgroundColor3", "Colors.Accent")
				local function paint()
					local a = (el.Value - el.Min) / math.max(el.Max - el.Min, 1e-9)
					fill.Size = UDim2.fromScale(math.clamp(a, 0, 1), 1)
					lbl.Text = el:_Fmt(el.Value)
				end
				paint()
				local hit = UI.New("TextButton", {Position = UDim2.fromOffset(0, -8), Size = UDim2.new(1, 0, 1, 16), ZIndex = 5}, track)
				local function setFrom(p)
					local a = math.clamp(Gui.ToLocal(p.X - track.AbsolutePosition.X) / Gui.ToLocal(track.AbsoluteSize.X), 0, 1)
					el:SetValue(el.Min + a * (el.Max - el.Min))
				end
				A.Input.Drag(hit, {Start = setFrom, Move = setFrom})
				pod.Maid:Give(el.Changed:Connect(paint))
			end,
		}
	elseif el.Kind == "Button" and el.Cells then
		return {
			Title = title,
			Size = Vector2.new(170, 62),
			Closable = true,
			Build = function(content)
				local UI = A.UI
				local btn = UI.New("TextButton", {Size = UDim2.fromScale(1, 1)}, content)
				local bg = UI.Surface(btn, {Size = UDim2.fromScale(1, 1), ZIndex = 1}, "Colors.Surface2", "Transparency.Surface2", 8)
				UI.Label(bg, "Run", "Bold", 12, "Colors.Text", {TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2})
				A.Ripple.Attach(btn, {Radius = 8})
				btn.MouseButton1Click:Connect(function()
					el.Cells[1]:Click()
				end)
			end,
		}
	end
	return nil
end

function P.Pin(el)
	if P.Pins[el] then
		P.Pins[el]:Destroy()
		return
	end
	local d = def(el)
	if not d then
		Library:Notify({Title = "Pin", Description = "This control type cannot be pinned", Time = 2, Type = "Warning"})
		return
	end
	d.OnDestroy = function()
		P.Pins[el] = nil
	end
	local pos = A.Gui.ToLocal(A.Input.Pos()) - Vector2.new(90, 20)
	local pod = A.Satellites.CreateDynamic(d, pos)
	P.Pins[el] = pod
end

function P.Unpin(el)
	if P.Pins[el] then
		P.Pins[el]:Destroy()
	end
end
