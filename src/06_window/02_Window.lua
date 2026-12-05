-- Main glass window: smooth inertial dragging, 8-direction resizing, minimise-to-pill, show/hide pop animation.
local Drag = {}
A.Drag = Drag

function Drag.Make(frame, handle, o)
	o = o or {}
	local Gui, Spring, Input = A.Gui, A.Spring, A.Input
	local anchor = frame.AnchorPoint
	local ctl = {Enabled = true, Dragging = false, Distance = 0, Dropped = A.Signal.new(), Moved = A.Signal.new()}
	local sp = o.Spring or Spring.new(o.Position or Vector2.zero, 26, 1)
	ctl.Spring = sp
	sp:OnStep(function(v)
		frame.Position = UDim2.fromOffset(v.X, v.Y)
	end)
	frame.Position = UDim2.fromOffset(sp.Value.X, sp.Value.Y)
	local function clamp(v)
		if o.NoClamp then
			return v
		end
		local vp = Gui.ViewportSize()
		local size = Gui.ToLocal(frame.AbsoluteSize)
		local left = math.clamp(v.X - size.X * anchor.X, -size.X + 90, vp.X - 90)
		local top = math.clamp(v.Y - size.Y * anchor.Y, 0, math.max(0, vp.Y - 36))
		return Vector2.new(left + size.X * anchor.X, top + size.Y * anchor.Y)
	end
	ctl.Clamp = clamp
	local offset, last, lastT, vel = Vector2.zero, Vector2.zero, 0, Vector2.zero
	Input.Drag(handle, {
		Can = function()
			return ctl.Enabled
		end,
		Start = function(p)
			ctl.Dragging, ctl.Distance = true, 0
			local lp = Gui.ToLocal(p)
			offset = sp.Value - lp
			last, lastT, vel = lp, os.clock(), Vector2.zero
			sp.Frequency, sp.Damping = 26, 1
			if o.OnStart then
				o.OnStart()
			end
		end,
		Move = function(p, delta)
			if not ctl.Dragging then
				return
			end
			local lp = Gui.ToLocal(p)
			local now = os.clock()
			local dt = math.max(now - lastT, 1 / 240)
			vel = vel:Lerp((lp - last) / dt, 0.35)
			last, lastT = lp, now
			ctl.Distance = math.max(ctl.Distance, delta.Magnitude)
			sp:SetTarget(clamp(lp + offset))
			ctl.Moved:Fire(sp.Target)
		end,
		End = function()
			if not ctl.Dragging then
				return
			end
			ctl.Dragging = false
			if os.clock() - lastT > 0.08 then
				vel = Vector2.zero
			end
			sp.Frequency, sp.Damping = 9, 0.85
			local target = clamp(sp.Target + vel * 0.12)
			sp:SetTarget(target)
			ctl.Dropped:Fire(target)
		end,
	})
	function ctl.SetPosition(v, instant)
		if instant then
			sp:Snap(v)
		else
			sp:SetTarget(v)
		end
	end
	return ctl
end

local Window = {}
Window.__index = Window
A.Window = Window

function Library:CreateWindow(opts)
	if type(opts) ~= "table" then
		opts = {Title = tostring(opts or "AetherUI")}
	end
	local UI, TE, Gui, Spring = A.UI, A.ThemeEngine, A.Gui, A.Spring
	TE.Ensure()
	if opts.Theme and TE.Themes[opts.Theme] then
		TE.Set(opts.Theme, true)
	end
	if opts.Font then
		A.FontManager.SetFamily(opts.Font)
	end
	local self = setmetatable({}, Window)
	self.Title = opts.Title or "AetherUI"
	self.Footer = opts.Footer or ""
	self.Brand = opts.Brand or opts.Subtitle or ""
	self.Icon = opts.Icon
	self.Opts = opts
	self.Tabs, self.TabList = {}, {}
	self.Maid = A.Maid.new()
	Library.Maid:Give(self.Maid)
	self.Visible = false
	self.Minimized = false
	self.Docked = nil
	self.TabChanged = A.Signal.new()
	self.TabOrderChanged = A.Signal.new()
	self.OnTabOrderChanged = self.TabOrderChanged
	self.VisibleChanged = A.Signal.new()
	self.ToggleKey = opts.ToggleKeybind or Enum.KeyCode.RightShift
	self.MinSize = Vector2.new(opts.MinWidth or 520, opts.MinHeight or 320)
	self.TabLayout = opts.TabLayout or "Sidebar"
	self.Radius = opts.CornerRadius or opts.Radius or 14

	local size = opts.Size
	if typeof(size) ~= "UDim2" then
		size = Gui.IsMobile and UDim2.fromOffset(560, 340) or UDim2.fromOffset(780, 520)
	end
	local vp = Gui.ViewportSize()
	local w = math.min(size.X.Offset, vp.X - 24)
	local h = math.min(size.Y.Offset, vp.Y - 24)
	self.SizeV = Vector2.new(w, h)
	local center = Vector2.new(vp.X / 2, vp.Y / 2)
	if opts.Center == false then
		center = Vector2.new(60 + w / 2, 60 + h / 2)
	end

	local glass = A.NineSlice.Create(Gui.Layer("Main"), {
		Name = "Window",
		Size = UDim2.fromOffset(w, h),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Radius = self.Radius,
		TrackMouse = true,
		Noise = opts.Noise ~= false,
		ColorKey = "Colors.Background",
		TransKey = "Transparency.Window",
	})
	self.Glass, self.Holder, self.Body = glass, glass.Holder, glass.Body
	self.Holder.Visible = false
	self.Pop = UI.New("UIScale", {Scale = 0.94}, self.Holder)

	self.Header = A.Header.Create(self, opts)
	self.Main = UI.New("Frame", {
		Name = "Main",
		Position = UDim2.fromOffset(0, A.Header.Height),
		Size = UDim2.new(1, 0, 1, -A.Header.Height),
		ClipsDescendants = true,
	}, self.Body)
	self.Content = UI.New("Frame", {Name = "Content", ClipsDescendants = true}, self.Main)
	self.Sidebar = A.Sidebar.Create(self)
	self.TabBar = A.TabBar.Create(self)
	self:SetTabLayout(self.TabLayout)

	self.DragCtl = Drag.Make(self.Holder, self.Header.DragHandle, {Position = center})
	self.DragCtl.Dropped:Connect(function(p)
		A.EdgeRail.OnDrop(self, p)
	end)

	-- resize handles
	local specs = {
		{-1, 0, UDim2.new(0, -3, 0, 14), UDim2.new(0, 8, 1, -28)},
		{1, 0, UDim2.new(1, -5, 0, 14), UDim2.new(0, 8, 1, -28)},
		{0, -1, UDim2.new(0, 14, 0, -3), UDim2.new(1, -28, 0, 8)},
		{0, 1, UDim2.new(0, 14, 1, -5), UDim2.new(1, -28, 0, 8)},
		{-1, -1, UDim2.new(0, -3, 0, -3), UDim2.fromOffset(16, 16)},
		{1, -1, UDim2.new(1, -13, 0, -3), UDim2.fromOffset(16, 16)},
		{-1, 1, UDim2.new(0, -3, 1, -13), UDim2.fromOffset(16, 16)},
		{1, 1, UDim2.new(1, -13, 1, -13), UDim2.fromOffset(16, 16)},
	}
	self.Handles = {}
	for _, s in ipairs(specs) do
		local dx, dy = s[1], s[2]
		local hnd = UI.New("TextButton", {Name = "Resize", Position = s[3], Size = s[4], ZIndex = 100, Visible = opts.Resizable ~= false}, self.Holder)
		table.insert(self.Handles, hnd)
		local startSize, startTL, startP
		A.Input.Drag(hnd, {
			Start = function(p)
				startSize = self.SizeV
				startTL = self.DragCtl.Spring.Value - startSize / 2
				startP = Gui.ToLocal(p)
			end,
			Move = function(p)
				local d = Gui.ToLocal(p) - startP
				local maxv = Gui.ViewportSize()
				local nw = math.clamp(startSize.X + dx * d.X, self.MinSize.X, maxv.X)
				local nh = math.clamp(startSize.Y + dy * d.Y, self.MinSize.Y, maxv.Y)
				local tl = startTL
				if dx == -1 then
					tl = Vector2.new(startTL.X + (startSize.X - nw), tl.Y)
				end
				if dy == -1 then
					tl = Vector2.new(tl.X, startTL.Y + (startSize.Y - nh))
				end
				self:SetSize(nw, nh)
				self.DragCtl.SetPosition(tl + Vector2.new(nw, nh) / 2, true)
			end,
		})
	end

	-- minimise pill
	local pill = A.NineSlice.Create(Gui.Layer("Main"), {Name = "Pill", Size = UDim2.fromOffset(170, 36), Radius = 18, ZIndex = 2})
	pill.Holder.Visible = false
	self.Pill = pill
	local pillLabel = UI.Label(pill.Body, self.Title, "Title", 13, "Colors.Text", {Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -44, 1, 0)})
	local dot = UI.New("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 0}, pill.Body)
	UI.Corner(dot, "full")
	A.ThemeEngine.Bind(dot, "BackgroundColor3", "Colors.Accent")
	local pillHit = UI.Hit(pill.Body)
	self.PillDrag = Drag.Make(pill.Holder, pillHit, {Position = Vector2.new(40, 40)})
	pillHit.MouseButton1Click:Connect(function()
		if self.PillDrag.Distance < 5 then
			self:Minimize(false)
		end
	end)

	-- keybind toggle
	self.Maid:Give(A.Input.Began:Connect(function(input)
		if Library.IsTyping() or input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		local tk = Library.ToggleKeybind
		local match
		if type(tk) == "table" and tk.Value then
			match = input.KeyCode.Name == tk.Value
		elseif typeof(tk) == "EnumItem" then
			match = input.KeyCode == tk
		else
			match = input.KeyCode == self.ToggleKey
		end
		if match then
			self:Toggle()
		end
	end))

	-- controller tab navigation
	self.Maid:Give(A.Input.Nav:Connect(function(n)
		if not self.Visible then
			return
		end
		local idx = table.find(self.TabList, self.ActiveTab) or 1
		if n == "TabNext" then
			self:SelectTab(self.TabList[(idx % #self.TabList) + 1])
		elseif n == "TabPrev" then
			self:SelectTab(self.TabList[((idx - 2) % #self.TabList) + 1])
		end
	end))

	-- show / hide spring
	self.PopSpring = Spring.new(0, 14, 0.9)
	self.PopSpring:OnStep(function(a)
		self.Pop.Scale = 0.94 + 0.06 * math.clamp(a, 0, 1.15)
		glass.Fade(1 - math.clamp(a, 0, 1))
	end)
	self.PopSpring:OnSleep(function()
		if self.PopSpring.Target == 0 then
			self.Holder.Visible = false
		end
	end)

	A.Cursor.Attach(self.Holder)
	if opts.Cursor and A.Cursor.Defs[opts.Cursor] then
		A.Cursor.Set(opts.Cursor)
	end
	A.CommandPalette.Bind(self)

	table.insert(Library.Registry.Windows, self)
	Library.Window = Library.Window or self

	if opts.NotifySide then
		Library:SetNotifySide(opts.NotifySide)
	end
	if opts.Satellites == true then
		A.Satellites.Show("Session")
		A.Satellites.Show("Performance")
	end
	if opts.Onboarding then
		A.Onboarding.Run(self)
	end
	if opts.AutoShow ~= false then
		self:SetVisible(true)
	end
	return self
end

function Window:_Layout()
	local mode = self.TabLayout
	local left = (mode == "Sidebar") and self.Sidebar.Width or 0
	local top = (mode == "TopDock") and 56 or 0
	local bottom = (mode == "BottomDock") and 56 or 0
	self.Content.Position = UDim2.fromOffset(left, top)
	self.Content.Size = UDim2.new(1, -left, 1, -(top + bottom))
end

function Window:SetTabLayout(mode)
	self.TabLayout = mode
	self.Sidebar.Frame.Visible = (mode == "Sidebar")
	self.TabBar:SetMode(mode)
	self:_Layout()
end

function Window:SetSize(w, h)
	self.SizeV = Vector2.new(w, h)
	self.Holder.Size = UDim2.fromOffset(w, h)
end

function Window:SetTitle(t)
	self.Title = t
	self.Header.SetTitle(t)
end

function Window:SetFooter(t)
	self.Footer = t
	self.Sidebar:SetFooter(t)
end

function Window:AddTab(name, icon, desc)
	if type(name) == "table" then
		local t = name
		name, icon, desc = t.Name, t.Icon, t.Description
	end
	local tab = A.Tab.new(self, name, icon, desc)
	table.insert(self.TabList, tab)
	self.Tabs[name] = tab
	table.insert(Library.Registry.Elements, {Name = name, Kind = "Tab", Tab = tab, Window = self})
	self.Sidebar:Add(tab)
	self.TabBar:Add(tab)
	if #self.TabList == 1 then
		self:SelectTab(tab)
	end
	return tab
end

function Window:SelectTab(t)
	if type(t) == "number" then
		t = self.TabList[t]
	elseif type(t) == "string" then
		t = self.Tabs[t]
	end
	if not t or t == self.ActiveTab then
		return
	end
	if self.ActiveTab then
		self.ActiveTab:_Hide()
	end
	self.ActiveTab = t
	t:_Show()
	self.Sidebar:SetActive(t)
	self.TabBar:SetActive(t)
	A.EdgeRail.SetActive(self, t)
	A.Sound.Play("Sweep")
	self.TabChanged:Fire(t)
end

function Window:SetVisible(v)
	if v and self.Docked then
		A.EdgeRail.Undock(self)
	end
	if v and self.Minimized then
		self:Minimize(false)
		return
	end
	if v == self.Visible then
		return
	end
	self.Visible = v
	if v then
		self.Holder.Visible = true
	else
		A.Tooltip.Hide()
		A.ContextMenu.Close()
	end
	self.PopSpring:SetTarget(v and 1 or 0)
	A.Blur.SetVisible(v and self.Opts.Blur ~= false)
	A.Sound.Play("Sweep")
	self.VisibleChanged:Fire(v)
end

function Window:Toggle()
	if self.Minimized then
		self:Minimize(false)
	else
		self:SetVisible(not self.Visible)
	end
end

function Window:Minimize(v)
	if v == self.Minimized then
		return
	end
	self.Minimized = v
	if v then
		local c = self.DragCtl.Spring.Value
		self.PillDrag.SetPosition(Vector2.new(c.X - self.SizeV.X / 2, c.Y - self.SizeV.Y / 2), true)
		self:SetVisible(false)
		self.Pill.Holder.Visible = true
	else
		self.Pill.Holder.Visible = false
		self.Minimized = false
		self:SetVisible(true)
	end
end

function Window:Destroy()
	self.Maid:Clean()
	self.Holder:Destroy()
	self.Pill.Holder:Destroy()
end
