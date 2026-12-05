-- Satellite pods: small glass HUD widgets tethered around the window edges with a loose spring,
-- or dragged anywhere on screen (double-click a pod header to re-dock it).
local S = {Defs = {}, Pods = {}, Order = {}, _started = false, _dyn = 0}
A.Satellites = S
Library.Satellites = S

function S.Register(name, def)
	S.Defs[name] = def
end

function S.Row(content, i, role)
	return A.UI.Label(content, "", role or "Mono", 12, "Colors.Text", {Position = UDim2.fromOffset(0, (i - 1) * 16), Size = UDim2.new(1, 0, 0, 16)})
end

local function create(name, def, o)
	local UI, Gui, Spring = A.UI, A.Gui, A.Spring
	o = o or {}
	local size = def.Size or Vector2.new(170, 80)
	local glass = A.NineSlice.Create(Gui.Layer("Pods"), {Name = "Pod_" .. name, Size = UDim2.fromOffset(size.X, size.Y), Radius = 12})
	local pod = {Name = name, Def = def, Glass = glass, Frame = glass.Holder, Size = size, Visible = true, Elapsed = 0, Maid = A.Maid.new()}
	pod.Dock = o.Dock or def.Dock or "Right"
	pod.HomeDock = pod.Dock
	local handle = UI.New("TextButton", {Name = "Handle", Size = def.NoHeader and UDim2.fromScale(1, 1) or UDim2.new(1, 0, 0, 22), ZIndex = 3}, glass.Body)
	if def.NoHeader then
		pod.Content = UI.New("Frame", {Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0), ZIndex = 4}, glass.Body)
	else
		UI.Label(handle, string.upper(def.Title or name), "Bold", 10, "Colors.SubText", {Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -30, 1, 0), ZIndex = 4})
		pod.Content = UI.New("Frame", {Position = UDim2.fromOffset(10, 26), Size = UDim2.new(1, -20, 1, -32)}, glass.Body)
		if def.Closable then
			local x = A.Header.IconButton(glass.Body, "X", 18, function()
				pod:Destroy()
			end)
			x.AnchorPoint = Vector2.new(1, 0)
			x.Position = UDim2.new(1, -4, 0, 2)
			x.ZIndex = 8
		end
	end
	pod.Pos = Spring.new(o.Pos or Vector2.new(20, 20), 7, 0.8)
	pod.Drag = A.Drag.Make(pod.Frame, handle, {Spring = pod.Pos, OnStart = function()
		pod.Dock = "Free"
	end})
	local last = 0
	handle.MouseButton1Click:Connect(function()
		local now = os.clock()
		if now - last < 0.3 and pod.Drag.Distance < 4 and pod.HomeDock ~= "Free" then
			pod.Dock = pod.HomeDock
		end
		last = now
	end)
	function pod:Destroy()
		local i = table.find(S.Order, self)
		if i then
			table.remove(S.Order, i)
		end
		S.Pods[self.Name] = nil
		self.Maid:Clean()
		if self.Def.OnDestroy then
			pcall(self.Def.OnDestroy, self)
		end
		self.Frame:Destroy()
	end
	function pod:Resize(w, h)
		self.Size = Vector2.new(w, h)
		self.Frame.Size = UDim2.fromOffset(w, h)
	end
	A.Cursor.Attach(pod.Frame)
	if def.Build then
		def.Build(pod.Content, pod)
	end
	S.Pods[name] = pod
	table.insert(S.Order, pod)
	return pod
end

local function loop(dt)
	local Gui = A.Gui
	local w = Library.Window
	local rect
	if w and w.Visible and w.Holder.Visible then
		rect = {Gui.ToLocal(w.Holder.AbsolutePosition), Gui.ToLocal(w.Holder.AbsoluteSize)}
	end
	local cur = {Right = 0, Left = 0, Top = 0, Bottom = 0}
	for _, pod in ipairs(S.Order) do
		if pod.Visible then
			local docked = pod.Dock ~= "Free"
			pod.Frame.Visible = (not docked) or rect ~= nil
			if docked and rect and not pod.Drag.Dragging then
				local p, s = rect[1], rect[2]
				local side, t = pod.Dock, nil
				if side == "Right" then
					t = Vector2.new(p.X + s.X + 10, p.Y + cur.Right)
					cur.Right = cur.Right + pod.Size.Y + 8
				elseif side == "Left" then
					t = Vector2.new(p.X - pod.Size.X - 10, p.Y + cur.Left)
					cur.Left = cur.Left + pod.Size.Y + 8
				elseif side == "Top" then
					t = Vector2.new(p.X + cur.Top, p.Y - pod.Size.Y - 10)
					cur.Top = cur.Top + pod.Size.X + 8
				else
					t = Vector2.new(p.X + cur.Bottom, p.Y + s.Y + 10)
					cur.Bottom = cur.Bottom + pod.Size.X + 8
				end
				pod.Pos:SetTarget(t)
			end
			if pod.Frame.Visible and pod.Def.Update then
				pod.Elapsed = pod.Elapsed + dt
				if pod.Elapsed >= (pod.Def.Interval or 0.25) then
					pod.Elapsed = 0
					local ok, err = pcall(pod.Def.Update, pod, dt)
					if not ok then
						warn("[AetherUI] pod update error (" .. pod.Name .. "): " .. tostring(err))
					end
				end
			end
		else
			pod.Frame.Visible = false
		end
	end
end

local function start()
	if S._started then
		return
	end
	S._started = true
	Library.Maid:Give(game:GetService("RunService").Heartbeat:Connect(loop))
end

function S.Show(name, o)
	local def = S.Defs[name]
	if not def then
		return nil
	end
	start()
	local pod = S.Pods[name]
	if not pod then
		pod = create(name, def, o)
	else
		pod.Visible = true
		if o and o.Dock then
			pod.Dock = o.Dock
			pod.HomeDock = o.Dock
		end
	end
	return pod
end

function S.Hide(name)
	local pod = S.Pods[name]
	if pod then
		pod.Visible = false
		pod.Frame.Visible = false
	end
end

function S.Toggle(name, o)
	local pod = S.Pods[name]
	if pod and pod.Visible then
		S.Hide(name)
	else
		S.Show(name, o)
	end
end

function S.IsVisible(name)
	local pod = S.Pods[name]
	return pod ~= nil and pod.Visible
end

function S.CreateDynamic(def, pos)
	S._dyn = S._dyn + 1
	local name = "Dynamic_" .. S._dyn
	S.Register(name, def)
	return S.Show(name, {Dock = "Free", Pos = pos})
end

-- Watermark (Linoria parity) ------------------------------------------------
S.Register("Watermark", {
	Title = "Watermark",
	Size = Vector2.new(200, 30),
	NoHeader = true,
	Dock = "Free",
	Build = function(content, pod)
		local lbl = A.UI.Label(content, "AetherUI", "Body", 12, "Colors.Text", {
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			TextTruncate = Enum.TextTruncate.None,
		})
		pod.Label = lbl
		lbl:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			pod:Resize(A.Gui.ToLocal(lbl.AbsoluteSize).X + 26, 30)
		end)
	end,
})

function Library:SetWatermark(text)
	local pod = S.Pods.Watermark or S.Show("Watermark", {Dock = "Free", Pos = Vector2.new(14, 14)})
	pod.Visible = true
	pod.Label.Text = tostring(text)
end

function Library:SetWatermarkVisibility(v)
	if v then
		S.Show("Watermark", {Dock = "Free", Pos = Vector2.new(14, 14)})
	else
		S.Hide("Watermark")
	end
end

-- Linoria-style proxy: Library.KeybindFrame.Visible = true
Library.KeybindFrame = setmetatable({}, {
	__newindex = function(_, k, v)
		if k == "Visible" then
			if v then
				S.Show("Keybinds", {Dock = "Left"})
			else
				S.Hide("Keybinds")
			end
		end
	end,
	__index = function(_, k)
		if k == "Visible" then
			return S.IsVisible("Keybinds")
		end
	end,
})
