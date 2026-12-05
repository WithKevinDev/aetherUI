-- AetherUI DemoBundle v1.0.0 | built by build.py from src/ (do not edit; edit src/ and rebuild)
local Library = (function()
local Library = {}
local A = {}
local function __mod(name, fn)
	local ok, err = xpcall(fn, function(e)
		return tostring(e) .. "\n" .. debug.traceback()
	end)
	if not ok then
		error("[AetherUI] failed loading " .. name .. ": " .. tostring(err), 0)
	end
end

-- ===== src/01_core/01_Env.lua =====
__mod('src/01_core/01_Env.lua', function()
-- Safe executor / Studio environment layer. Every executor-only function is probed with type() and wrapped in pcall.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local Env = {}
A.Env = Env

local function safe(f, ...)
	if type(f) ~= "function" then
		return false
	end
	return pcall(f, ...)
end

Env.IsStudio = RunService:IsStudio()
Env.Executor = Env.IsStudio and "Roblox Studio" or "Roblox"
do
	local ok, name = safe(identifyexecutor)
	if ok and name then
		Env.Executor = tostring(name)
	end
end

Env.Has = {
	gethui = type(gethui) == "function",
	protect = (type(syn) == "table" and type(syn.protect_gui) == "function") or type(protectgui) == "function",
	writefile = type(writefile) == "function",
	readfile = type(readfile) == "function",
	isfile = type(isfile) == "function",
	isfolder = type(isfolder) == "function",
	makefolder = type(makefolder) == "function",
	listfiles = type(listfiles) == "function",
	delfile = type(delfile) == "function",
	getcustomasset = type(getcustomasset) == "function" or type(getsynasset) == "function",
	setclipboard = type(setclipboard) == "function" or type(toclipboard) == "function",
}
Env.Persistent = Env.Has.writefile and Env.Has.readfile

-- In-memory file system used when the real one is missing (Roblox Studio, restricted executors).
local mem = {files = {}, folders = {}}

function Env.WriteFile(path, data)
	if Env.Has.writefile then
		local ok = safe(writefile, path, data)
		if ok then
			return true
		end
	end
	mem.files[path] = data
	return true
end

function Env.IsFile(path)
	if Env.Has.isfile then
		local ok, r = safe(isfile, path)
		if ok then
			return r == true
		end
	end
	return mem.files[path] ~= nil
end

function Env.ReadFile(path)
	if Env.Has.readfile and Env.IsFile(path) then
		local ok, data = safe(readfile, path)
		if ok then
			return data
		end
	end
	return mem.files[path]
end

function Env.IsFolder(path)
	if Env.Has.isfolder then
		local ok, r = safe(isfolder, path)
		if ok then
			return r == true
		end
	end
	return mem.folders[path] == true
end

function Env.MakeFolder(path)
	if Env.IsFolder(path) then
		return
	end
	if Env.Has.makefolder then
		safe(makefolder, path)
	end
	mem.folders[path] = true
end

function Env.ListFiles(path)
	if Env.Has.listfiles then
		local ok, r = safe(listfiles, path)
		if ok and type(r) == "table" then
			return r
		end
	end
	local out = {}
	for p in pairs(mem.files) do
		if string.sub(p, 1, #path) == path then
			out[#out + 1] = p
		end
	end
	return out
end

function Env.DeleteFile(path)
	if Env.Has.delfile then
		safe(delfile, path)
	end
	mem.files[path] = nil
end

function Env.GetCustomAsset(path)
	local fn = (type(getcustomasset) == "function" and getcustomasset) or (type(getsynasset) == "function" and getsynasset)
	if not fn then
		return nil
	end
	local ok, res = pcall(fn, path)
	if ok then
		return res
	end
	return nil
end

function Env.SetClipboard(text)
	local fn = (type(setclipboard) == "function" and setclipboard) or (type(toclipboard) == "function" and toclipboard)
	if fn then
		return (pcall(fn, tostring(text)))
	end
	if type(Clipboard) == "table" and type(Clipboard.set) == "function" then
		return (pcall(Clipboard.set, tostring(text)))
	end
	return false
end

function Env.HttpGet(url)
	local ok, res = pcall(function()
		return game:HttpGet(url)
	end)
	if ok then
		return res
	end
	return nil
end

function Env.ProtectGui(gui)
	if type(syn) == "table" and type(syn.protect_gui) == "function" then
		safe(syn.protect_gui, gui)
	elseif type(protectgui) == "function" then
		safe(protectgui, gui)
	end
end

function Env.GuiParent()
	if Env.Has.gethui then
		local ok, h = safe(gethui)
		if ok and typeof(h) == "Instance" then
			return h, "gethui"
		end
	end
	local okc = pcall(function()
		local probe = Instance.new("Folder")
		probe.Parent = CoreGui
		probe:Destroy()
	end)
	if okc then
		return CoreGui, "CoreGui"
	end
	local lp = Players.LocalPlayer
	if lp then
		return lp:WaitForChild("PlayerGui"), "PlayerGui"
	end
	return nil, "none"
end

function Env.NewScreenGui(name, order)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = order or 100
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.None
	end)
	Env.ProtectGui(gui)
	local parent = Env.GuiParent()
	if parent then
		gui.Parent = parent
	end
	if Library.Maid then
		Library.Maid:Give(gui)
	end
	return gui
end
end)

-- ===== src/01_core/02_Namespace.lua =====
__mod('src/01_core/02_Namespace.lua', function()
-- Global namespace: Library state tables, shared metrics and the tiny instance factory used everywhere.
Library.Version = "1.0.0"
Library.Options = {}
Library.Toggles = {}
Library.Labels = {}
Library.Buttons = {}
Library.Addons = {}
Library.Signals = {}
Library.Registry = {Elements = {}, Windows = {}}
Library.Unloaded = false
Library.Internal = A
Library.Scheme = {}

A.Elements = {}
A.Mixin = {}
A.KeyPickers = {}
A.Density = 1
A.Metrics = {Gap = 6, Pad = 10}

function A.Row(n)
	return math.max(16, math.floor(n * A.Density + 0.5))
end

function Library.IsTyping()
	return game:GetService("UserInputService"):GetFocusedTextBox() ~= nil
end

local UI = {}
A.UI = UI

local DEFAULTS = {
	Frame = {BackgroundTransparency = 1, BorderSizePixel = 0},
	CanvasGroup = {BackgroundTransparency = 1, BorderSizePixel = 0},
	ScrollingFrame = {BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new()},
	TextLabel = {BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", TextSize = 13},
	TextButton = {BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, TextSize = 13},
	TextBox = {BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", TextSize = 13, ClearTextOnFocus = false},
	ImageLabel = {BackgroundTransparency = 1, BorderSizePixel = 0},
	ImageButton = {BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false},
	ViewportFrame = {BackgroundTransparency = 1, BorderSizePixel = 0},
}

function UI.New(class, props, parent)
	local inst = Instance.new(class)
	local d = DEFAULTS[class]
	if d then
		for k, v in pairs(d) do
			inst[k] = v
		end
	end
	if props then
		for k, v in pairs(props) do
			inst[k] = v
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

function UI.Corner(parent, radius)
	local r = UDim.new(0, radius or 8)
	if radius == "full" then
		r = UDim.new(1, 0)
	end
	return UI.New("UICorner", {CornerRadius = r}, parent)
end

function UI.Stroke(parent, thickness, color, transparency)
	return UI.New("UIStroke", {
		Thickness = thickness or 1,
		Color = color or Color3.new(1, 1, 1),
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

function UI.Padding(parent, l, t, r, b)
	return UI.New("UIPadding", {
		PaddingLeft = UDim.new(0, l or 0),
		PaddingTop = UDim.new(0, t or l or 0),
		PaddingRight = UDim.new(0, r or l or 0),
		PaddingBottom = UDim.new(0, b or t or l or 0),
	}, parent)
end

function UI.List(parent, pad, dir, halign, valign)
	return UI.New("UIListLayout", {
		Padding = UDim.new(0, pad or 0),
		FillDirection = dir or Enum.FillDirection.Vertical,
		HorizontalAlignment = halign or Enum.HorizontalAlignment.Left,
		VerticalAlignment = valign or Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, parent)
end

function UI.Bind(inst, prop, key, xform)
	return A.ThemeEngine.Bind(inst, prop, key, xform)
end

function UI.Label(parent, text, role, size, colorKey, props)
	local p = {
		Text = text or "",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Size = UDim2.fromScale(1, 1),
		TextTruncate = Enum.TextTruncate.AtEnd,
	}
	if props then
		for k, v in pairs(props) do
			p[k] = v
		end
	end
	local l = UI.New("TextLabel", p, parent)
	A.FontManager.Bind(l, role or "Body", size or 13)
	A.ThemeEngine.Bind(l, "TextColor3", colorKey or "Colors.Text")
	return l
end

function UI.Surface(parent, props, colorKey, transKey, radius)
	local f = UI.New("Frame", props or {}, parent)
	f.BackgroundTransparency = 0
	A.ThemeEngine.Bind(f, "BackgroundColor3", colorKey or "Colors.Surface2")
	A.ThemeEngine.Bind(f, "BackgroundTransparency", transKey or "Transparency.Surface2")
	UI.Corner(f, radius or 8)
	local s = UI.Stroke(f, 1)
	A.ThemeEngine.Bind(s, "Color", "Colors.Stroke")
	A.ThemeEngine.Bind(s, "Transparency", "Transparency.Stroke")
	return f, s
end

function UI.Hit(parent, props)
	local p = {Size = UDim2.fromScale(1, 1), ZIndex = 2}
	if props then
		for k, v in pairs(props) do
			p[k] = v
		end
	end
	return UI.New("TextButton", p, parent)
end
end)

-- ===== src/01_core/03_Signal.lua =====
__mod('src/01_core/03_Signal.lua', function()
-- Lightweight signal / event emitter.
local Signal = {}
Signal.__index = Signal
A.Signal = Signal

local Conn = {}
Conn.__index = Conn

function Conn:Disconnect()
	if not self.Connected then
		return
	end
	self.Connected = false
	local h = self._sig._h
	for i = 1, #h do
		if h[i] == self then
			table.remove(h, i)
			break
		end
	end
end
Conn.Destroy = Conn.Disconnect

function Signal.new()
	return setmetatable({_h = {}, _destroyed = false}, Signal)
end

function Signal:Connect(fn)
	local c = setmetatable({Connected = true, _fn = fn, _sig = self}, Conn)
	table.insert(self._h, c)
	return c
end

function Signal:Once(fn)
	local c
	c = self:Connect(function(...)
		c:Disconnect()
		fn(...)
	end)
	return c
end

function Signal:Wait()
	local co = coroutine.running()
	self:Once(function(...)
		task.spawn(co, ...)
	end)
	return coroutine.yield()
end

function Signal:Fire(...)
	local h = self._h
	local n = #h
	if n == 0 then
		return
	end
	local snap = table.create(n)
	for i = 1, n do
		snap[i] = h[i]
	end
	for i = 1, n do
		local c = snap[i]
		if c.Connected then
			local ok, err = pcall(c._fn, ...)
			if not ok then
				warn("[AetherUI] signal handler error: " .. tostring(err))
			end
		end
	end
end

function Signal:DisconnectAll()
	for i = #self._h, 1, -1 do
		self._h[i].Connected = false
		self._h[i] = nil
	end
end

function Signal:Destroy()
	self._destroyed = true
	self:DisconnectAll()
end
end)

-- ===== src/01_core/04_Maid.lua =====
__mod('src/01_core/04_Maid.lua', function()
-- Maid / Janitor: tracks connections, instances, threads, functions and nested maids for leak-free cleanup.
local Maid = {}
Maid.__index = Maid
A.Maid = Maid

function Maid.new()
	return setmetatable({_t = {}, _k = {}}, Maid)
end

local function clean(t)
	local ty = typeof(t)
	if ty == "RBXScriptConnection" then
		t:Disconnect()
	elseif ty == "Instance" then
		t:Destroy()
	elseif ty == "thread" then
		pcall(task.cancel, t)
	elseif ty == "function" then
		t()
	elseif ty == "table" then
		if t.Disconnect then
			t:Disconnect()
		elseif t.Destroy then
			t:Destroy()
		elseif t.Clean then
			t:Clean()
		end
	end
end

function Maid:Give(item)
	table.insert(self._t, item)
	return item
end
Maid.Add = Maid.Give

function Maid:Set(key, item)
	local old = self._k[key]
	if old then
		pcall(clean, old)
	end
	self._k[key] = item
	return item
end

function Maid:Sub()
	local m = Maid.new()
	self:Give(m)
	return m
end

function Maid:Clean()
	local list, keyed = self._t, self._k
	self._t, self._k = {}, {}
	for i = #list, 1, -1 do
		pcall(clean, list[i])
	end
	for _, v in pairs(keyed) do
		pcall(clean, v)
	end
end
Maid.Destroy = Maid.Clean

Library.Maid = Maid.new()
Library.OnUnloadSignal = A.Signal.new()

function Library:OnUnload(cb)
	return self.OnUnloadSignal:Connect(cb)
end

function Library:Unload()
	if self.Unloaded then
		return
	end
	self.Unloaded = true
	self.OnUnloadSignal:Fire()
	self.Maid:Clean()
	for _, store in ipairs({self.Options, self.Toggles, self.Labels, self.Buttons}) do
		for k in pairs(store) do
			store[k] = nil
		end
	end
end
end)

-- ===== src/01_core/05_Math.lua =====
__mod('src/01_core/05_Math.lua', function()
-- Math toolkit: easing curves, bezier, snapping, colour-space conversion (HSV / RGB / Lab / Hex).
local M = {}
A.Math = M

function M.Clamp(v, lo, hi)
	if v < lo then
		return lo
	elseif v > hi then
		return hi
	end
	return v
end

function M.Lerp(a, b, t)
	return a + (b - a) * t
end

function M.Map(v, a, b, c, d)
	if b == a then
		return c
	end
	return c + (v - a) / (b - a) * (d - c)
end

function M.Round(n, dec)
	local m = 10 ^ (dec or 0)
	return math.floor(n * m + 0.5) / m
end

function M.Snap(v, step)
	if not step or step <= 0 then
		return v
	end
	return math.floor(v / step + 0.5) * step
end

function M.Format(n, dec)
	dec = dec or 0
	if dec <= 0 then
		return tostring(math.floor(n + 0.5))
	end
	return string.format("%." .. dec .. "f", n)
end

M.Easing = {
	Linear = function(t)
		return t
	end,
	QuadOut = function(t)
		return 1 - (1 - t) * (1 - t)
	end,
	QuadInOut = function(t)
		if t < 0.5 then
			return 2 * t * t
		end
		return 1 - ((-2 * t + 2) ^ 2) / 2
	end,
	CubicOut = function(t)
		return 1 - (1 - t) ^ 3
	end,
	ExpoOut = function(t)
		if t >= 1 then
			return 1
		end
		return 1 - 2 ^ (-10 * t)
	end,
	BackOut = function(t)
		local c1 = 1.70158
		local c3 = c1 + 1
		return 1 + c3 * ((t - 1) ^ 3) + c1 * ((t - 1) ^ 2)
	end,
	ElasticOut = function(t)
		if t <= 0 then
			return 0
		elseif t >= 1 then
			return 1
		end
		return (2 ^ (-10 * t)) * math.sin((t * 10 - 0.75) * (2 * math.pi / 3)) + 1
	end,
}

-- CSS-style cubic-bezier(x1, y1, x2, y2) easing factory.
function M.Bezier(x1, y1, x2, y2)
	local function coord(t, a, b)
		local u = 1 - t
		return 3 * u * u * t * a + 3 * u * t * t * b + t * t * t
	end
	return function(x)
		if x <= 0 then
			return 0
		elseif x >= 1 then
			return 1
		end
		local t = x
		for _ = 1, 8 do
			local cx = coord(t, x1, x2) - x
			local d = (3 * (1 - t) * (1 - t) * x1) + (6 * (1 - t) * t * (x2 - x1)) + (3 * t * t * (1 - x2))
			if math.abs(cx) < 1e-5 or math.abs(d) < 1e-6 then
				break
			end
			t = M.Clamp(t - cx / d, 0, 1)
		end
		return coord(t, y1, y2)
	end
end

function M.ToHex(c)
	return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

function M.FromHex(s)
	s = string.gsub(tostring(s), "#", "")
	if #s == 3 then
		s = string.gsub(s, ".", "%0%0")
	end
	local r, g, b = tonumber(string.sub(s, 1, 2), 16), tonumber(string.sub(s, 3, 4), 16), tonumber(string.sub(s, 5, 6), 16)
	if not (r and g and b) then
		return nil
	end
	return Color3.fromRGB(r, g, b)
end

function M.RGBToHSV(c)
	return c:ToHSV()
end

function M.HSVToRGB(h, s, v)
	return Color3.fromHSV(h, s, v)
end

local function lin(c)
	if c <= 0.04045 then
		return c / 12.92
	end
	return ((c + 0.055) / 1.055) ^ 2.4
end

local function gam(c)
	if c <= 0.0031308 then
		return 12.92 * c
	end
	return 1.055 * (c ^ (1 / 2.4)) - 0.055
end

local function labf(t)
	if t > 0.008856 then
		return t ^ (1 / 3)
	end
	return 7.787 * t + 16 / 116
end

local function labinv(t)
	local t3 = t * t * t
	if t3 > 0.008856 then
		return t3
	end
	return (t - 16 / 116) / 7.787
end

function M.RGBToLab(c)
	local r, g, b = lin(c.R), lin(c.G), lin(c.B)
	local x = (r * 0.4124564 + g * 0.3575761 + b * 0.1804375) / 0.95047
	local y = r * 0.2126729 + g * 0.7151522 + b * 0.0721750
	local z = (r * 0.0193339 + g * 0.1191920 + b * 0.9503041) / 1.08883
	local fx, fy, fz = labf(x), labf(y), labf(z)
	return 116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)
end

function M.LabToRGB(L, a, b)
	local fy = (L + 16) / 116
	local fx = fy + a / 500
	local fz = fy - b / 200
	local x, y, z = labinv(fx) * 0.95047, labinv(fy), labinv(fz) * 1.08883
	local r = x * 3.2404542 + y * -1.5371385 + z * -0.4985314
	local g = x * -0.9692660 + y * 1.8760108 + z * 0.0415560
	local bl = x * 0.0556434 + y * -0.2040259 + z * 1.0572252
	return Color3.new(
		M.Clamp(gam(math.max(r, 0)), 0, 1),
		M.Clamp(gam(math.max(g, 0)), 0, 1),
		M.Clamp(gam(math.max(bl, 0)), 0, 1)
	)
end

-- Perceptually smooth colour interpolation in Lab space.
function M.LabLerp(c1, c2, t)
	local l1, a1, b1 = M.RGBToLab(c1)
	local l2, a2, b2 = M.RGBToLab(c2)
	return M.LabToRGB(l1 + (l2 - l1) * t, a1 + (a2 - a1) * t, b1 + (b2 - b1) * t)
end

function M.Luminance(c)
	return 0.2126 * lin(c.R) + 0.7152 * lin(c.G) + 0.0722 * lin(c.B)
end
end)

-- ===== src/01_core/06_Input.lua =====
__mod('src/01_core/06_Input.lua', function()
-- Unified input manager: mouse, keyboard, touch and gamepad navigation exposed as signals plus a drag helper.
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Input = {
	Began = A.Signal.new(),
	Changed = A.Signal.new(),
	Ended = A.Signal.new(),
	Nav = A.Signal.new(),
}
A.Input = Input

Input.IsMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled

local PRESS = {
	[Enum.UserInputType.MouseButton1] = true,
	[Enum.UserInputType.Touch] = true,
}

local NAV = {
	[Enum.KeyCode.DPadUp] = "Up",
	[Enum.KeyCode.DPadDown] = "Down",
	[Enum.KeyCode.DPadLeft] = "Left",
	[Enum.KeyCode.DPadRight] = "Right",
	[Enum.KeyCode.ButtonA] = "Select",
	[Enum.KeyCode.ButtonB] = "Back",
	[Enum.KeyCode.ButtonL1] = "TabPrev",
	[Enum.KeyCode.ButtonR1] = "TabNext",
}

function Input.IsPress(i)
	return PRESS[i.UserInputType] == true
end

function Input.IsMove(i)
	return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
end

-- Screen-space position (pixels, top-left origin, inset ignored) of an input or the mouse.
function Input.Pos(input)
	if input and input.UserInputType == Enum.UserInputType.Touch then
		local inset = GuiService:GetGuiInset()
		return Vector2.new(input.Position.X + inset.X, input.Position.Y + inset.Y)
	end
	return UIS:GetMouseLocation()
end

function Input.KeyDown(code)
	return UIS:IsKeyDown(code)
end

-- Generic drag tracking. cb = {Can, Start(pos, input), Move(pos, delta), End(pos, delta)}
function Input.Drag(handle, cb)
	local dragging, start = false, Vector2.zero
	local cMove, cEnd
	local function finish(i)
		if not dragging then
			return
		end
		dragging = false
		if cMove then
			cMove:Disconnect()
			cMove = nil
		end
		if cEnd then
			cEnd:Disconnect()
			cEnd = nil
		end
		if cb.End then
			local p = Input.Pos(i)
			cb.End(p, p - start)
		end
	end
	return handle.InputBegan:Connect(function(i)
		if not PRESS[i.UserInputType] or dragging then
			return
		end
		if cb.Can and not cb.Can() then
			return
		end
		dragging = true
		start = Input.Pos(i)
		if cb.Start then
			cb.Start(start, i)
		end
		cMove = Input.Changed:Connect(function(m)
			if Input.IsMove(m) and cb.Move then
				local p = Input.Pos(m)
				cb.Move(p, p - start)
			end
		end)
		cEnd = Input.Ended:Connect(function(e)
			if PRESS[e.UserInputType] then
				finish(e)
			end
		end)
	end)
end

Library.Maid:Give(UIS.InputBegan:Connect(function(i, g)
	Input.Began:Fire(i, g)
	local n = NAV[i.KeyCode]
	if n then
		Input.Nav:Fire(n)
	end
end))
Library.Maid:Give(UIS.InputChanged:Connect(function(i, g)
	Input.Changed:Fire(i, g)
end))
Library.Maid:Give(UIS.InputEnded:Connect(function(i, g)
	Input.Ended:Fire(i, g)
end))
end)

-- ===== src/02_engine/01_Spring.lua =====
__mod('src/02_engine/01_Spring.lua', function()
-- Shared Heartbeat damped harmonic oscillator. Closed-form integration (stable at any dt); springs sleep at rest.
-- Works with numbers and Vector2/Vector3 values.
local RunService = game:GetService("RunService")

local Spring = {}
Spring.__index = Spring
A.Spring = Spring

local active, list, conn = {}, {}, nil

local function mag(v)
	if type(v) == "number" then
		return math.abs(v)
	end
	return v.Magnitude
end

local function tick(dt)
	dt = math.min(dt, 1 / 15)
	local n = 0
	for s in pairs(active) do
		n = n + 1
		list[n] = s
	end
	for i = 1, n do
		local s = list[i]
		list[i] = nil
		if active[s] then
			s:_step(dt)
		end
	end
	if next(active) == nil and conn then
		conn:Disconnect()
		conn = nil
	end
end

local function wake(s)
	active[s] = true
	if not conn then
		conn = RunService.Heartbeat:Connect(tick)
	end
end

function Spring.new(initial, frequency, damping)
	initial = initial or 0
	return setmetatable({
		Value = initial,
		Target = initial,
		Velocity = initial * 0,
		Frequency = frequency or 6,
		Damping = damping or 1,
		Epsilon = 0.001,
		_cbs = {},
		_sleep = {},
	}, Spring)
end

function Spring:_fire()
	local cbs = self._cbs
	for i = 1, #cbs do
		local f = cbs[i]
		if f then
			f(self.Value)
		end
	end
end

function Spring:_step(dt)
	local f, d = self.Frequency, self.Damping
	local goal = self.Target
	local offset = self.Value - goal
	local v = self.Velocity
	local p, nv
	if d == 1 then
		local decay = math.exp(-f * dt)
		p = (offset * (1 + f * dt) + v * dt) * decay + goal
		nv = (v * (1 - f * dt) - offset * (f * f * dt)) * decay
	elseif d < 1 then
		local decay = math.exp(-d * f * dt)
		local c = math.sqrt(1 - d * d)
		local i = math.cos(f * c * dt)
		local j = math.sin(f * c * dt)
		local y = j / c
		p = (offset * (i + y * d) + v * (y / f)) * decay + goal
		nv = (v * (i - y * d) - offset * (y * f)) * decay
	else
		local c = math.sqrt(d * d - 1)
		local r1 = -f * (d + c)
		local r2 = -f * (d - c)
		local co2 = (v - offset * r1) / (2 * f * c)
		local co1 = offset - co2
		local e1 = co1 * math.exp(r1 * dt)
		local e2 = co2 * math.exp(r2 * dt)
		p = e1 + e2 + goal
		nv = e1 * r1 + e2 * r2
	end
	self.Value, self.Velocity = p, nv
	if mag(p - goal) < self.Epsilon and mag(nv) < self.Epsilon * 4 then
		self.Value = goal
		self.Velocity = nv * 0
		active[self] = nil
		self:_fire()
		local s = self._sleep
		for k = 1, #s do
			if s[k] then
				s[k]()
			end
		end
		return
	end
	self:_fire()
end

function Spring:SetTarget(t)
	self.Target = t
	wake(self)
end

function Spring:Snap(v)
	self.Value, self.Target, self.Velocity = v, v, v * 0
	active[self] = nil
	self:_fire()
end

function Spring:Impulse(v)
	self.Velocity = self.Velocity + v
	wake(self)
end

function Spring:OnStep(fn)
	local cbs = self._cbs
	local idx = #cbs + 1
	cbs[idx] = fn
	return function()
		cbs[idx] = false
	end
end

function Spring:OnSleep(fn)
	local s = self._sleep
	local idx = #s + 1
	s[idx] = fn
	return function()
		s[idx] = false
	end
end

function Spring:IsAwake()
	return active[self] == true
end

function Spring:Destroy()
	active[self] = nil
	self._cbs, self._sleep = {}, {}
end
end)

-- ===== src/02_engine/02_Tween.lua =====
__mod('src/02_engine/02_Tween.lua', function()
-- Hybrid tween driver: TweenService for timed tweens, spring-driven interpolation for physical feel.
local TweenService = game:GetService("TweenService")

local Tween = {}
A.Tween = Tween

local Spring = A.Spring
local owners = setmetatable({}, {__mode = "k"})

function Tween.To(inst, time, props, style, dir)
	local t = TweenService:Create(inst, TweenInfo.new(time or 0.2, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function lerpv(a, b, t)
	local ty = typeof(a)
	if ty == "number" then
		return a + (b - a) * t
	elseif ty == "Color3" or ty == "UDim2" or ty == "Vector2" or ty == "Vector3" or ty == "CFrame" then
		return a:Lerp(b, t)
	end
	return b
end

-- Animates several properties with one alpha spring. A newer call on the same property takes ownership.
function Tween.Spring(inst, props, freq, damp)
	local from, token = {}, {}
	local own = owners[inst]
	if not own then
		own = {}
		owners[inst] = own
	end
	for k in pairs(props) do
		from[k] = inst[k]
		own[k] = token
	end
	local s = Spring.new(0, freq or 9, damp or 0.85)
	s:SetTarget(1)
	s:OnStep(function(a)
		for k, v in pairs(props) do
			if own[k] == token then
				inst[k] = lerpv(from[k], v, a)
			end
		end
	end)
	return s
end

function Tween.Cancel(inst)
	owners[inst] = nil
end
end)

-- ===== src/02_engine/03_Scheduler.lua =====
__mod('src/02_engine/03_Scheduler.lua', function()
-- Frame-budgeted task scheduler plus debounce / throttle helpers.
local RunService = game:GetService("RunService")

local S = {Budget = 0.004}
A.Scheduler = S

local queue, head, tail, conn = {}, 1, 0, nil

local function pump()
	local t0 = os.clock()
	while head <= tail do
		local fn = queue[head]
		queue[head] = nil
		head = head + 1
		local ok, err = pcall(fn)
		if not ok then
			warn("[AetherUI] scheduled task failed: " .. tostring(err))
		end
		if os.clock() - t0 > S.Budget then
			break
		end
	end
	if head > tail then
		head, tail = 1, 0
		if conn then
			conn:Disconnect()
			conn = nil
		end
	end
end

function S.Defer(fn)
	tail = tail + 1
	queue[tail] = fn
	if not conn then
		conn = RunService.Heartbeat:Connect(pump)
	end
end

function S.NextFrame(fn)
	RunService.Heartbeat:Once(fn)
end

function S.Debounce(fn, wait)
	local token = 0
	return function(...)
		token = token + 1
		local mine, args = token, table.pack(...)
		task.delay(wait or 0.15, function()
			if mine == token and not Library.Unloaded then
				fn(table.unpack(args, 1, args.n))
			end
		end)
	end
end

function S.Throttle(fn, interval)
	local last = 0
	return function(...)
		local now = os.clock()
		if now - last >= (interval or 0.1) then
			last = now
			fn(...)
		end
	end
end

function S.Every(interval, fn)
	local alive = true
	task.spawn(function()
		while alive and not Library.Unloaded do
			fn()
			task.wait(interval)
		end
	end)
	return {
		Stop = function()
			alive = false
		end,
	}
end

Library.Maid:Give(function()
	if conn then
		conn:Disconnect()
		conn = nil
	end
end)
end)

-- ===== src/02_engine/04_Sound.lua =====
__mod('src/02_engine/04_Sound.lua', function()
-- Asset-driven UI sound engine. Ships with empty slots (no third-party asset ids are bundled);
-- register your own ids with Library.Internal.Sound.SetAsset("Tick", 123456789).
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local Sound = {
	Enabled = true,
	Volume = 0.5,
	Assets = {Tick = "", Click = "", Toggle = "", Sweep = "", Chime = "", Error = ""},
	_last = {},
}
A.Sound = Sound

local folder

local function root()
	if folder and folder.Parent then
		return folder
	end
	folder = Instance.new("Folder")
	folder.Name = "AetherUI_Sounds"
	folder.Parent = SoundService
	Library.Maid:Give(folder)
	return folder
end

function Sound.SetAsset(name, id)
	if type(id) == "number" then
		id = "rbxassetid://" .. id
	end
	Sound.Assets[name] = id or ""
end

function Sound.Play(name, opts)
	if not Sound.Enabled or Library.Unloaded then
		return
	end
	local id = Sound.Assets[name]
	if not id or id == "" then
		return
	end
	opts = opts or {}
	local now = os.clock()
	if Sound._last[name] and now - Sound._last[name] < (opts.MinGap or 0.03) then
		return
	end
	Sound._last[name] = now
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = (opts.Volume or 1) * Sound.Volume
	s.PlaybackSpeed = (opts.Pitch or 1) * (1 + (math.random() - 0.5) * (opts.Jitter or 0))
	s.Parent = root()
	s:Play()
	Debris:AddItem(s, 4)
end

-- Slider micro-grain: pitch follows the slider position.
function Sound.Grain(alpha)
	Sound.Play("Tick", {Pitch = 0.8 + alpha * 0.8, Volume = 0.35, MinGap = 0.035, Jitter = 0.04})
end

function Sound.Mute(b)
	Sound.Enabled = not b
end

function Sound.SetVolume(v)
	Sound.Volume = A.Math.Clamp(v, 0, 1)
end
end)

-- ===== src/02_engine/05_Cursor.lua =====
__mod('src/02_engine/05_Cursor.lua', function()
-- Custom cursor engine: draws a themed cursor while the mouse is over registered UI regions.
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local Cursor = {Defs = {}, Order = {}, Enabled = true, Regions = {}, Current = nil}
A.Cursor = Cursor

local gui, holder, conn, shown
local hotspot = Vector2.zero
local hideOnly = false

function Cursor.Register(name, def)
	if not Cursor.Defs[name] then
		table.insert(Cursor.Order, name)
	end
	Cursor.Defs[name] = def
end

local function ensure()
	if gui then
		return
	end
	gui = A.Env.NewScreenGui("AetherCursor", 2000)
	holder = A.UI.New("Frame", {Name = "Cursor", Size = UDim2.fromOffset(0, 0), ZIndex = 100, Visible = false}, gui)
end

local function show(v)
	shown = v
	if holder then
		holder.Visible = v and not hideOnly
	end
	UIS.MouseIconEnabled = not v
end

function Cursor.Set(name)
	local def = Cursor.Defs[name]
	if not def then
		return false
	end
	ensure()
	Cursor.Current = name
	holder:ClearAllChildren()
	hotspot = def.Hotspot or Vector2.zero
	hideOnly = def.Hidden == true
	if def.Build then
		def.Build(holder)
	end
	if shown then
		show(true)
	end
	return true
end

function Cursor.Start()
	if conn or A.Input.IsMobile then
		return
	end
	ensure()
	if not Cursor.Current then
		Cursor.Set("DefaultGlass")
	end
	conn = RunService.RenderStepped:Connect(function()
		if not Cursor.Enabled then
			if shown then
				show(false)
			end
			return
		end
		local m = UIS:GetMouseLocation()
		local over = false
		for f in pairs(Cursor.Regions) do
			if f.Visible then
				local p, s = f.AbsolutePosition, f.AbsoluteSize
				if m.X >= p.X and m.X <= p.X + s.X and m.Y >= p.Y and m.Y <= p.Y + s.Y then
					over = true
					break
				end
			end
		end
		if over ~= (shown == true) then
			show(over)
		end
		if over then
			holder.Position = UDim2.fromOffset(m.X - hotspot.X, m.Y - hotspot.Y)
		end
	end)
	Library.Maid:Give(function()
		if conn then
			conn:Disconnect()
			conn = nil
		end
		UIS.MouseIconEnabled = true
	end)
end

function Cursor.Attach(frame)
	Cursor.Regions[frame] = true
	frame.Destroying:Connect(function()
		Cursor.Regions[frame] = nil
	end)
	Cursor.Start()
end

function Cursor.SetEnabled(v)
	Cursor.Enabled = v
end
end)

-- ===== src/02_engine/06_Blur.lua =====
__mod('src/02_engine/06_Blur.lua', function()
-- Dynamic Lighting blur + depth-of-field controller that scales smoothly with window visibility.
local Lighting = game:GetService("Lighting")

local Blur = {Strength = 14, DepthScale = 0.35, Enabled = true, Target = 0}
A.Blur = Blur

local blur, dof, spring

local function ensure()
	if blur then
		return
	end
	blur = Instance.new("BlurEffect")
	blur.Name = "AetherBlur"
	blur.Size = 0
	blur.Parent = Lighting
	dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "AetherDoF"
	dof.FarIntensity = 0
	dof.NearIntensity = 0
	dof.FocusDistance = 0
	dof.InFocusRadius = 0
	dof.Enabled = false
	dof.Parent = Lighting
	Library.Maid:Give(blur)
	Library.Maid:Give(dof)
	spring = A.Spring.new(0, 7, 1)
	spring:OnStep(function(v)
		blur.Size = v * Blur.Strength
		dof.FarIntensity = v * Blur.DepthScale
		dof.Enabled = v > 0.02 and Blur.DepthScale > 0
	end)
	A.ThemeEngine.Changed:Connect(function()
		local cur = A.ThemeEngine.Current
		if cur and cur.Blur then
			Blur.Strength = cur.Blur
			spring:SetTarget(spring.Target)
		end
	end)
	local cur = A.ThemeEngine.Current
	if cur and cur.Blur then
		Blur.Strength = cur.Blur
	end
end

function Blur.SetVisible(v)
	if not Blur.Enabled then
		v = false
	end
	ensure()
	Blur.Target = v and 1 or 0
	spring:SetTarget(Blur.Target)
end

function Blur.SetEnabled(v)
	Blur.Enabled = v
	Blur.SetVisible(v and Blur.Target == 1)
end

function Blur.Configure(strength, depthScale)
	Blur.Strength = strength or Blur.Strength
	Blur.DepthScale = depthScale or Blur.DepthScale
	if spring then
		spring:SetTarget(spring.Target)
	end
end
end)

-- ===== src/03_graphics/01_NineSlice.lua =====
__mod('src/03_graphics/01_NineSlice.lua', function()
-- Glass frame builder: stacked soft shadows, themed body, refraction sheen, inner highlight, specular rim.
-- Built from layered rounded frames (no image assets needed, so it is resolution independent).
local NS = {}
A.NineSlice = NS

function NS.Create(parent, o)
	o = o or {}
	local UI, TE = A.UI, A.ThemeEngine
	local radius = o.Radius or 12
	local holder = UI.New("Frame", {
		Name = o.Name or "Glass",
		Size = o.Size or UDim2.fromOffset(200, 100),
		Position = o.Position or UDim2.new(),
		AnchorPoint = o.AnchorPoint or Vector2.zero,
		ZIndex = o.ZIndex or 1,
		LayoutOrder = o.LayoutOrder or 0,
		AutomaticSize = o.Auto and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
	}, parent)
	local shadows = {}
	if o.Shadow ~= false and not o.Auto then
		for i = 1, 4 do
			local s = UI.New("Frame", {
				Name = "Shadow" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, i * 3),
				Size = UDim2.new(1, i * 8, 1, i * 8),
				BackgroundColor3 = Color3.new(0, 0, 0),
				BackgroundTransparency = 0.93 + i * 0.01,
				ZIndex = 0,
			}, holder)
			UI.Corner(s, radius + i * 4)
			shadows[i] = {frame = s, base = 0.93 + i * 0.01}
		end
	end
	local body = UI.New(o.Canvas and "CanvasGroup" or "Frame", {
		Name = "Body",
		Size = o.Auto and UDim2.new(1, 0, 0, 0) or UDim2.fromScale(1, 1),
		AutomaticSize = o.Auto and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
		BackgroundTransparency = 0,
		ZIndex = 1,
	}, holder)
	TE.Bind(body, "BackgroundColor3", o.ColorKey or "Colors.Surface")
	TE.Bind(body, "BackgroundTransparency", o.TransKey or "Transparency.Surface")
	UI.Corner(body, radius)
	local stroke = UI.Stroke(body, 1)
	TE.Bind(stroke, "Color", "Colors.Stroke")
	TE.Bind(stroke, "Transparency", "Transparency.Stroke")
	if o.Refraction ~= false then
		local sheen = UI.New("Frame", {
			Name = "Sheen",
			Size = UDim2.fromScale(1, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0,
			ZIndex = 0,
		}, body)
		UI.Corner(sheen, radius)
		UI.New("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.9),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, sheen)
		local inner = UI.New("Frame", {
			Name = "Inner",
			Position = UDim2.fromOffset(1, 1),
			Size = UDim2.new(1, -2, 1, -2),
			ZIndex = 0,
		}, body)
		UI.Corner(inner, math.max(radius - 1, 0))
		local ist = UI.Stroke(inner, 1, Color3.new(1, 1, 1), 0.88)
		UI.New("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.55),
				NumberSequenceKeypoint.new(0.5, 0.95),
				NumberSequenceKeypoint.new(1, 0.85),
			}),
		}, ist)
	end
	if o.Specular ~= false then
		A.Specular.Add(body, radius, {Track = o.TrackMouse})
	end
	if o.Noise then
		A.Noise.Add(body, radius)
	end
	local glass = {Holder = holder, Body = body, Shadows = shadows, Stroke = stroke}
	function glass.Fade(a)
		if o.Canvas then
			body.GroupTransparency = a
		end
		for _, s in ipairs(shadows) do
			s.frame.BackgroundTransparency = s.base + (1 - s.base) * a
		end
	end
	return glass
end
end)

-- ===== src/03_graphics/02_Specular.lua =====
__mod('src/03_graphics/02_Specular.lua', function()
-- 45 degree specular rim light: gradient stroke that tracks the pointer with a spring.
local SP = {}
A.Specular = SP

local function seq(str)
	local function t(base)
		return A.Math.Clamp(1 - str * (1 - base), 0, 1)
	end
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, t(0.1)),
		NumberSequenceKeypoint.new(0.28, t(0.85)),
		NumberSequenceKeypoint.new(0.5, t(1)),
		NumberSequenceKeypoint.new(0.72, t(0.85)),
		NumberSequenceKeypoint.new(1, t(0.1)),
	})
end

function SP.Track(overlay, source, grad)
	local UIS = game:GetService("UserInputService")
	local sp = A.Spring.new(grad.Rotation, 8, 0.9)
	sp:OnStep(function(v)
		grad.Rotation = v
	end)
	source.MouseMoved:Connect(function()
		local m = UIS:GetMouseLocation()
		local c = source.AbsolutePosition + source.AbsoluteSize / 2
		local a = math.deg(math.atan2(m.Y - c.Y, m.X - c.X))
		a = a + 360 * math.floor((sp.Value - a) / 360 + 0.5)
		sp:SetTarget(a)
	end)
	source.MouseLeave:Connect(function()
		local base = A.ThemeEngine.Get("Specular.Angle")
		base = base + 360 * math.floor((sp.Value - base) / 360 + 0.5)
		sp:SetTarget(base)
	end)
end

function SP.Add(parent, radius, o)
	o = o or {}
	local UI, TE = A.UI, A.ThemeEngine
	local f = UI.New("Frame", {Name = "Specular", Size = UDim2.fromScale(1, 1), ZIndex = 30}, parent)
	UI.Corner(f, radius or 12)
	local st = UI.Stroke(f, o.Thickness or 1.5, Color3.new(1, 1, 1), 0)
	local g = UI.New("UIGradient", {Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 205, 235))}, st)
	TE.Bind(g, "Transparency", "Specular.Strength", seq)
	TE.Bind(g, "Rotation", "Specular.Angle")
	if o.Track then
		SP.Track(f, parent, g)
	end
	return f, g
end
end)

-- ===== src/03_graphics/03_NoiseOverlay.lua =====
__mod('src/03_graphics/03_NoiseOverlay.lua', function()
-- Frosted acrylic grain. Generated procedurally with EditableImage when the engine supports it;
-- silently skipped otherwise.
local Noise = {}
A.Noise = Noise

local cached, tried = nil, false

local function generate()
	local ok, content = pcall(function()
		local AssetService = game:GetService("AssetService")
		local n = 96
		local ei = AssetService:CreateEditableImage({Size = Vector2.new(n, n)})
		local buf = buffer.create(n * n * 4)
		local rng = Random.new(7)
		for i = 0, n * n - 1 do
			local v = rng:NextInteger(90, 255)
			buffer.writeu8(buf, i * 4, v)
			buffer.writeu8(buf, i * 4 + 1, v)
			buffer.writeu8(buf, i * 4 + 2, v)
			buffer.writeu8(buf, i * 4 + 3, rng:NextInteger(0, 255))
		end
		ei:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), buf)
		return Content.fromObject(ei)
	end)
	if ok then
		return content
	end
	return nil
end

function Noise.Texture()
	if not tried then
		tried = true
		cached = generate()
	end
	return cached
end

function Noise.Add(parent, radius, o)
	o = o or {}
	local tex = Noise.Texture()
	if not tex then
		return nil
	end
	local UI = A.UI
	local img = UI.New("ImageLabel", {
		Name = "Noise",
		Size = UDim2.fromScale(1, 1),
		ImageContent = tex,
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(96, 96),
		ImageTransparency = o.Transparency or 0.965,
		ResampleMode = Enum.ResamplerMode.Pixelated,
		ZIndex = 0,
	}, parent)
	UI.Corner(img, radius or 12)
	return img
end
end)

-- ===== src/03_graphics/04_Glow.lua =====
__mod('src/03_graphics/04_Glow.lua', function()
-- Ambient bloom: concentric translucent rings around a target. Used for Neon themes and active states.
local Glow = {}
A.Glow = Glow

function Glow.Create(target, o)
	o = o or {}
	local UI, TE = A.UI, A.ThemeEngine
	local layers = o.Layers or 5
	local radius = o.Radius or 10
	local holder = UI.New("Frame", {Name = "Glow", Size = UDim2.fromScale(1, 1), ZIndex = 0}, target)
	local rings = {}
	for i = 1, layers do
		local f = UI.New("Frame", {
			Name = "Ring" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, i * 4, 1, i * 4),
		}, holder)
		UI.Corner(f, radius + i * 2)
		local st = UI.Stroke(f, 4, o.Color or Color3.new(1, 1, 1), 1)
		TE.Bind(st, "Color", o.ColorKey or "Colors.Accent")
		rings[i] = st
	end
	local obj = {Holder = holder, Intensity = o.Intensity or 1}
	local function paint()
		local k = (TE.Current and TE.Current.Glow or 0.5) * obj.Intensity
		for i, st in ipairs(rings) do
			local fall = (1 - (i - 1) / layers)
			st.Transparency = A.Math.Clamp(1 - k * 0.32 * fall * fall, 0, 1)
		end
	end
	local conn = TE.Changed:Connect(paint)
	holder.Destroying:Connect(function()
		conn:Disconnect()
	end)
	paint()
	function obj.SetIntensity(x)
		obj.Intensity = x
		paint()
	end
	function obj.SetVisible(v)
		holder.Visible = v
	end
	function obj.Destroy()
		holder:Destroy()
	end
	return obj
end
end)

-- ===== src/03_graphics/05_Ripple.lua =====
__mod('src/03_graphics/05_Ripple.lua', function()
-- Material/iOS radial click ripple and a hover spotlight that follows the pointer.
local Debris = game:GetService("Debris")
local UIS = game:GetService("UserInputService")

local Ripple = {}
A.Ripple = Ripple

function Ripple.Attach(btn, o)
	o = o or {}
	local UI, Gui = A.UI, A.Gui
	local clip = UI.New("Frame", {Name = "Ripples", Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = o.ZIndex or 5}, btn)
	UI.Corner(clip, o.Radius or 8)
	local spot
	if o.Spotlight ~= false then
		spot = UI.New("Frame", {
			Size = UDim2.fromOffset(110, 110),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = o.Color or Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
		}, clip)
		UI.Corner(spot, "full")
		btn.MouseMoved:Connect(function()
			local lp = Gui.ToLocal(UIS:GetMouseLocation() - clip.AbsolutePosition)
			spot.Position = UDim2.fromOffset(lp.X, lp.Y)
		end)
		btn.MouseEnter:Connect(function()
			A.Tween.To(spot, 0.2, {BackgroundTransparency = 0.93})
		end)
		btn.MouseLeave:Connect(function()
			A.Tween.To(spot, 0.25, {BackgroundTransparency = 1})
		end)
	end
	btn.InputBegan:Connect(function(i)
		if not A.Input.IsPress(i) then
			return
		end
		local lp = Gui.ToLocal(A.Input.Pos(i) - clip.AbsolutePosition)
		local sz = Gui.ToLocal(clip.AbsoluteSize)
		local d = math.max(sz.X, sz.Y) * 2.4
		local c = UI.New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(lp.X, lp.Y),
			Size = UDim2.fromOffset(0, 0),
			BackgroundColor3 = o.Color or Color3.new(1, 1, 1),
			BackgroundTransparency = 0.78,
		}, clip)
		UI.Corner(c, "full")
		A.Tween.To(c, o.Duration or 0.55, {Size = UDim2.fromOffset(d, d), BackgroundTransparency = 1}, Enum.EasingStyle.Quad)
		Debris:AddItem(c, 0.7)
	end)
	return clip
end
end)

-- ===== src/03_graphics/06_GradientEditor.lua =====
__mod('src/03_graphics/06_GradientEditor.lua', function()
-- Multi-stop gradient math: stop lists <-> ColorSequence, evaluation, presets.
-- A stop is {Position = 0..1, Color = Color3}.
local GE = {}
A.GradientEditor = GE

GE.Presets = {
	{Name = "Aurora", Stops = {{Position = 0, Color = Color3.fromRGB(0, 240, 255)}, {Position = 1, Color = Color3.fromRGB(170, 80, 255)}}},
	{Name = "Sunset", Stops = {{Position = 0, Color = Color3.fromRGB(255, 94, 98)}, {Position = 0.5, Color = Color3.fromRGB(255, 153, 102)}, {Position = 1, Color = Color3.fromRGB(255, 211, 105)}}},
	{Name = "Ocean", Stops = {{Position = 0, Color = Color3.fromRGB(33, 147, 176)}, {Position = 1, Color = Color3.fromRGB(109, 213, 237)}}},
	{Name = "Neon", Stops = {{Position = 0, Color = Color3.fromRGB(255, 43, 214)}, {Position = 0.5, Color = Color3.fromRGB(124, 58, 237)}, {Position = 1, Color = Color3.fromRGB(0, 240, 255)}}},
	{Name = "Mint", Stops = {{Position = 0, Color = Color3.fromRGB(52, 211, 153)}, {Position = 1, Color = Color3.fromRGB(167, 243, 208)}}},
	{Name = "Mono", Stops = {{Position = 0, Color = Color3.fromRGB(240, 240, 240)}, {Position = 1, Color = Color3.fromRGB(110, 110, 110)}}},
}

function GE.Sort(stops)
	table.sort(stops, function(a, b)
		return a.Position < b.Position
	end)
	return stops
end

function GE.Clone(stops)
	local out = {}
	for i, s in ipairs(stops) do
		out[i] = {Position = s.Position, Color = s.Color}
	end
	return out
end

function GE.Evaluate(stops, t)
	GE.Sort(stops)
	if t <= stops[1].Position then
		return stops[1].Color
	end
	for i = 2, #stops do
		local a, b = stops[i - 1], stops[i]
		if t <= b.Position then
			local span = b.Position - a.Position
			local k = span > 0 and (t - a.Position) / span or 0
			return a.Color:Lerp(b.Color, k)
		end
	end
	return stops[#stops].Color
end

function GE.ToColorSequence(stops)
	local c = GE.Clone(stops)
	GE.Sort(c)
	c[1].Position = 0
	c[#c].Position = 1
	local pts = {}
	for i, s in ipairs(c) do
		pts[i] = ColorSequenceKeypoint.new(s.Position, s.Color)
	end
	return ColorSequence.new(pts)
end

function GE.FromColorSequence(seq)
	local out = {}
	for i, k in ipairs(seq.Keypoints) do
		out[i] = {Position = k.Time, Color = k.Value}
	end
	return out
end

function GE.AddStop(stops, position, color)
	table.insert(stops, {Position = position, Color = color or GE.Evaluate(stops, position)})
	GE.Sort(stops)
	return stops
end

function GE.RemoveStop(stops, index)
	if #stops > 2 and index > 1 and index < #stops then
		table.remove(stops, index)
		return true
	end
	return false
end
end)

-- ===== src/04_themes/01_ThemeEngine.lua =====
__mod('src/04_themes/01_ThemeEngine.lua', function()
-- Material theme engine. Every themed property is registered through Bind(); switching a theme re-tweens them all live.
local TweenService = game:GetService("TweenService")

local TE = {Themes = {}, Order = {}, Current = nil, Changed = A.Signal.new(), Binds = {}, _n = 0}
A.ThemeEngine = TE

local function copy(t)
	local o = {}
	for k, v in pairs(t) do
		if type(v) == "table" then
			o[k] = copy(v)
		else
			o[k] = v
		end
	end
	return o
end

function TE.Register(def)
	if not TE.Themes[def.Name] then
		table.insert(TE.Order, def.Name)
	end
	TE.Themes[def.Name] = def
end

function TE.Ensure()
	if not TE.Current then
		local name = TE.Themes["ObsidianGlass"] and "ObsidianGlass" or TE.Order[1]
		TE.Set(name, true)
	end
end

function TE.Get(key)
	local cur = TE.Current
	local a, b = string.match(key, "^(%w+)%.(%w+)$")
	if a then
		return cur[a][b]
	end
	return cur[key]
end

local TWEENABLE = {number = true, Color3 = true}

local function apply(b, animate)
	if b.dead then
		return
	end
	local v = TE.Get(b.key)
	if b.xform then
		v = b.xform(v)
	end
	if animate and TWEENABLE[typeof(v)] then
		TweenService:Create(b.inst, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {[b.prop] = v}):Play()
	else
		b.inst[b.prop] = v
	end
end

function TE._compact()
	local out = {}
	for _, b in ipairs(TE.Binds) do
		if not b.dead then
			out[#out + 1] = b
		end
	end
	TE.Binds = out
end

function TE.Refresh(animate)
	TE._compact()
	for _, b in ipairs(TE.Binds) do
		apply(b, animate)
	end
end

function TE.Bind(inst, prop, key, xform)
	TE.Ensure()
	local b = {inst = inst, prop = prop, key = key, xform = xform}
	TE.Binds[#TE.Binds + 1] = b
	inst.Destroying:Connect(function()
		b.dead = true
	end)
	apply(b, false)
	TE._n = TE._n + 1
	if TE._n % 256 == 0 then
		TE._compact()
	end
	return b
end

function TE.BindAccentGradient(grad)
	return TE.Bind(grad, "Color", "Colors.Accent", function(a)
		return ColorSequence.new(a, TE.Get("Colors.Accent2"))
	end)
end

local function syncScheme()
	local c = TE.Current.Colors
	Library.Scheme = {
		BackgroundColor = c.Background,
		MainColor = c.Surface,
		AccentColor = c.Accent,
		OutlineColor = c.Stroke,
		FontColor = c.Text,
		Red = c.Danger,
		Dark = c.Background,
		White = Color3.new(1, 1, 1),
	}
end

function TE.Set(name, instant)
	local def = TE.Themes[name]
	if not def then
		return false
	end
	TE.Current = copy(def)
	syncScheme()
	if def.Font and A.FontManager then
		A.FontManager.SetFamily(def.Font)
	end
	TE.Refresh(not instant)
	TE.Changed:Fire(name)
	return true
end

function TE.Customize(key, value)
	TE.Ensure()
	local a, b = string.match(key, "^(%w+)%.(%w+)$")
	if a then
		TE.Current[a][b] = value
	else
		TE.Current[key] = value
	end
	syncScheme()
	TE.Refresh(true)
	TE.Changed:Fire(TE.Current.Name)
end

function TE.Export()
	TE.Ensure()
	return copy(TE.Current)
end

function TE.Next()
	TE.Ensure()
	local idx = table.find(TE.Order, TE.Current.Name) or 0
	local nxt = TE.Order[(idx % #TE.Order) + 1]
	TE.Set(nxt)
	return nxt
end

function Library:SetTheme(name)
	return TE.Set(name)
end

function Library:GetThemes()
	return TE.Order
end
end)

-- ===== src/04_themes/02_FontManager.lua =====
__mod('src/04_themes/02_FontManager.lua', function()
-- Typography system: Gotham, Inter, a monospace slot, Arcade and custom families with live size scaling.
local FM = {Family = "Gotham", Scale = 1, Binds = setmetatable({}, {__mode = "k"})}
A.FontManager = FM

local W = Enum.FontWeight

local ROLES = {
	Title = {W.SemiBold},
	Body = {W.Medium},
	Small = {W.Regular},
	Bold = {W.Bold},
	Mono = {W.Regular, "Mono"},
}

local function json(path)
	return function(w)
		return Font.new(path, w, Enum.FontStyle.Normal)
	end
end

local function enumFont(e)
	return function()
		return Font.fromEnum(e)
	end
end

FM.Families = {
	Gotham = json("rbxasset://fonts/families/GothamSSm.json"),
	Inter = json("rbxasset://fonts/families/Inter.json"),
	-- Monospace slots use Roboto Mono until you register a custom face:
	-- Library.Internal.FontManager.Register("JetBrainsMono", Font.new("rbxassetid://<your uploaded family>"))
	JetBrainsMono = enumFont(Enum.Font.RobotoMono),
	Mono = enumFont(Enum.Font.RobotoMono),
	Arcade = enumFont(Enum.Font.Arcade),
	Code = enumFont(Enum.Font.Code),
	Ubuntu = json("rbxasset://fonts/families/Ubuntu.json"),
}

FM.Order = {"Gotham", "Inter", "JetBrainsMono", "Arcade", "Code", "Ubuntu"}

function FM.Register(name, face)
	if typeof(face) == "Font" then
		FM.Families[name] = function()
			return face
		end
	elseif typeof(face) == "function" then
		FM.Families[name] = face
	elseif typeof(face) == "EnumItem" then
		FM.Families[name] = enumFont(face)
	end
	if not table.find(FM.Order, name) then
		table.insert(FM.Order, name)
	end
end

function FM.Face(role)
	local r = ROLES[role] or ROLES.Body
	local fam = r[2] or FM.Family
	local f = FM.Families[fam] or FM.Families.Gotham
	return f(r[1])
end

local function apply(label, d)
	pcall(function()
		label.FontFace = FM.Face(d[1])
	end)
	label.TextSize = math.max(8, math.floor(d[2] * FM.Scale + 0.5))
end

function FM.Bind(label, role, size)
	local d = {role, size}
	FM.Binds[label] = d
	apply(label, d)
end

function FM.SetFamily(name)
	if not FM.Families[name] then
		return false
	end
	FM.Family = name
	for l, d in pairs(FM.Binds) do
		apply(l, d)
	end
	return true
end

function FM.SetScale(s)
	FM.Scale = A.Math.Clamp(s, 0.7, 1.5)
	for l, d in pairs(FM.Binds) do
		apply(l, d)
	end
end

function Library:SetFont(name)
	return FM.SetFamily(name)
end
end)

-- ===== src/04_themes/themes/AmberSolar.lua =====
__mod('src/04_themes/themes/AmberSolar.lua', function()
-- Warm dark espresso glass with golden-amber glow
A.ThemeEngine.Register({
	Name = "AmberSolar",
	Description = "Warm dark espresso glass with golden-amber glow",
	Dark = true,
	Colors = {
		Background = Color3.fromHex("#140D08"),
		Surface = Color3.fromHex("#20150D"),
		Surface2 = Color3.fromHex("#2B1D12"),
		Stroke = Color3.fromHex("#F5B041"),
		Text = Color3.fromHex("#FBEBD3"),
		SubText = Color3.fromHex("#B89870"),
		Accent = Color3.fromHex("#FFB020"),
		Accent2 = Color3.fromHex("#FF7A00"),
		Danger = Color3.fromHex("#FF5A4D"),
		Success = Color3.fromHex("#7CCB5B"),
		Warning = Color3.fromHex("#FFD166"),
	},
	Transparency = {Window = 0.2, Surface = 0.32, Surface2 = 0.42, Stroke = 0.7},
	Specular = {Angle = 45, Strength = 0.65},
	Blur = 14,
	Glow = 0.8,
	Radius = 12,
	Font = "Gotham",
})
end)

-- ===== src/04_themes/themes/CatppuccinMocha.lua =====
__mod('src/04_themes/themes/CatppuccinMocha.lua', function()
-- Pastel-accented warm dark glass
A.ThemeEngine.Register({
	Name = "CatppuccinMocha",
	Description = "Pastel-accented warm dark glass",
	Dark = true,
	Colors = {
		Background = Color3.fromHex("#1E1E2E"),
		Surface = Color3.fromHex("#181825"),
		Surface2 = Color3.fromHex("#313244"),
		Stroke = Color3.fromHex("#45475A"),
		Text = Color3.fromHex("#CDD6F4"),
		SubText = Color3.fromHex("#A6ADC8"),
		Accent = Color3.fromHex("#CBA6F7"),
		Accent2 = Color3.fromHex("#F5C2E7"),
		Danger = Color3.fromHex("#F38BA8"),
		Success = Color3.fromHex("#A6E3A1"),
		Warning = Color3.fromHex("#F9E2AF"),
	},
	Transparency = {Window = 0.12, Surface = 0.2, Surface2 = 0.3, Stroke = 0.4},
	Specular = {Angle = 45, Strength = 0.4},
	Blur = 10,
	Glow = 0.3,
	Radius = 12,
	Font = "Gotham",
})
end)

-- ===== src/04_themes/themes/CrimsonVelvet.lua =====
__mod('src/04_themes/themes/CrimsonVelvet.lua', function()
-- Dark ruby glass with sharp scarlet accents
A.ThemeEngine.Register({
	Name = "CrimsonVelvet",
	Description = "Dark ruby glass with sharp scarlet accents",
	Dark = true,
	Colors = {
		Background = Color3.fromHex("#12060A"),
		Surface = Color3.fromHex("#1E0A10"),
		Surface2 = Color3.fromHex("#2A0F18"),
		Stroke = Color3.fromHex("#FF3B5C"),
		Text = Color3.fromHex("#FBE9ED"),
		SubText = Color3.fromHex("#B98592"),
		Accent = Color3.fromHex("#E11D48"),
		Accent2 = Color3.fromHex("#FF5C7A"),
		Danger = Color3.fromHex("#FF4D6D"),
		Success = Color3.fromHex("#3DD68C"),
		Warning = Color3.fromHex("#FFB02E"),
	},
	Transparency = {Window = 0.2, Surface = 0.32, Surface2 = 0.42, Stroke = 0.6},
	Specular = {Angle = 45, Strength = 0.6},
	Blur = 14,
	Glow = 0.7,
	Radius = 10,
	Font = "Gotham",
})
end)

-- ===== src/04_themes/themes/CyberNeon.lua =====
__mod('src/04_themes/themes/CyberNeon.lua', function()
-- Translucent dark violet with glowing cyan and magenta gradients
A.ThemeEngine.Register({
	Name = "CyberNeon",
	Description = "Translucent dark violet with glowing cyan and magenta gradients",
	Dark = true,
	Colors = {
		Background = Color3.fromHex("#0B0618"),
		Surface = Color3.fromHex("#150B2E"),
		Surface2 = Color3.fromHex("#1D1040"),
		Stroke = Color3.fromHex("#7C3AED"),
		Text = Color3.fromHex("#F5EEFF"),
		SubText = Color3.fromHex("#A592D6"),
		Accent = Color3.fromHex("#00F0FF"),
		Accent2 = Color3.fromHex("#FF2BD6"),
		Danger = Color3.fromHex("#FF3B6B"),
		Success = Color3.fromHex("#39FF9C"),
		Warning = Color3.fromHex("#FFD23F"),
	},
	Transparency = {Window = 0.22, Surface = 0.3, Surface2 = 0.4, Stroke = 0.45},
	Specular = {Angle = 45, Strength = 0.6},
	Blur = 14,
	Glow = 1.0,
	Radius = 12,
	Font = "Gotham",
})
end)

-- ===== src/04_themes/themes/DraculaGlass.lua =====
__mod('src/04_themes/themes/DraculaGlass.lua', function()
-- High-contrast purple and pink translucent theme
A.ThemeEngine.Register({
	Name = "DraculaGlass",
	Description = "High-contrast purple and pink translucent theme",
	Dark = true,
	Colors = {
		Background = Color3.fromHex("#282A36"),
		Surface = Color3.fromHex("#343746"),
		Surface2 = Color3.fromHex("#44475A"),
		Stroke = Color3.fromHex("#6272A4"),
		Text = Color3.fromHex("#F8F8F2"),
		SubText = Color3.fromHex("#9AA0C0"),
		Accent = Color3.fromHex("#BD93F9"),
		Accent2 = Color3.fromHex("#FF79C6"),
		Danger = Color3.fromHex("#FF5555"),
		Success = Color3.fromHex("#50FA7B"),
		Warning = Color3.fromHex("#F1FA8C"),
	},
	Transparency = {Window = 0.15, Surface = 0.25, Surface2 = 0.35, Stroke = 0.4},
	Specular = {Angle = 45, Strength = 0.5},
	Blur = 12,
	Glow = 0.5,
	Radius = 12,
	Font = "Gotham",
})
end)

-- ===== src/04_themes/themes/EmeraldMist.lua =====
__mod('src/04_themes/themes/EmeraldMist.lua', function()
-- Deep forest smoked glass with mint specular rims
A.ThemeEngine.Register({
	Name = "EmeraldMist",
	Description = "Deep forest smoked glass with mint specular rims",
	Dark = true,
	Colors = {
		Background = Color3.fromHex("#07140F"),
		Surface = Color3.fromHex("#0E2219"),
		Surface2 = Color3.fromHex("#143024"),
		Stroke = Color3.fromHex("#7FFFD4"),
		Text = Color3.fromHex("#E3F7EE"),
		SubText = Color3.fromHex("#7FA894"),
		Accent = Color3.fromHex("#34D399"),
		Accent2 = Color3.fromHex("#A7F3D0"),
		Danger = Color3.fromHex("#F87171"),
		Success = Color3.fromHex("#4ADE80"),
		Warning = Color3.fromHex("#FBBF24"),
	},
	Transparency = {Window = 0.2, Surface = 0.32, Surface2 = 0.42, Stroke = 0.7},
	Specular = {Angle = 45, Strength = 0.7},
	Blur = 16,
	Glow = 0.5,
	Radius = 14,
	Font = "Gotham",
})
end)

-- ===== src/04_themes/themes/Glacier.lua =====
__mod('src/04_themes/themes/Glacier.lua', function()
-- Ultra-clear icy blue glass with crisp white specular edges
A.ThemeEngine.Register({
	Name = "Glacier",
	Description = "Ultra-clear icy blue glass with crisp white specular edges",
	Dark = false,
	Colors = {
		Background = Color3.fromHex("#DCEEFB"),
		Surface = Color3.fromHex("#F4FAFF"),
		Surface2 = Color3.fromHex("#E4F1FB"),
		Stroke = Color3.fromHex("#A9D4F2"),
		Text = Color3.fromHex("#0B2A3F"),
		SubText = Color3.fromHex("#4F7A96"),
		Accent = Color3.fromHex("#1DA1F2"),
		Accent2 = Color3.fromHex("#7FDBFF"),
		Danger = Color3.fromHex("#E5484D"),
		Success = Color3.fromHex("#2BB673"),
		Warning = Color3.fromHex("#E8A317"),
	},
	Transparency = {Window = 0.3, Surface = 0.5, Surface2 = 0.55, Stroke = 0.2},
	Specular = {Angle = 45, Strength = 1.0},
	Blur = 20,
	Glow = 0.3,
	Radius = 14,
	Font = "Gotham",
})
end)

-- ===== src/04_themes/themes/LiquidFrost.lua =====
__mod('src/04_themes/themes/LiquidFrost.lua', function()
-- iOS 26 bright frosted translucent glass
A.ThemeEngine.Register({
	Name = "LiquidFrost",
	Description = "iOS 26 bright frosted translucent glass",
	Dark = false,
	Colors = {
		Background = Color3.fromHex("#E8F0FB"),
		Surface = Color3.fromHex("#FFFFFF"),
		Surface2 = Color3.fromHex("#F1F5FC"),
		Stroke = Color3.fromHex("#9FB4D6"),
		Text = Color3.fromHex("#101828"),
		SubText = Color3.fromHex("#5B6B85"),
		Accent = Color3.fromHex("#0A84FF"),
		Accent2 = Color3.fromHex("#5AC8FA"),
		Danger = Color3.fromHex("#FF453A"),
		Success = Color3.fromHex("#30D158"),
		Warning = Color3.fromHex("#FF9F0A"),
	},
	Transparency = {Window = 0.18, Surface = 0.35, Surface2 = 0.45, Stroke = 0.4},
	Specular = {Angle = 45, Strength = 0.9},
	Blur = 18,
	Glow = 0.25,
	Radius = 14,
	Font = "Gotham",
})
end)

-- ===== src/04_themes/themes/MidnightOLED.lua =====
__mod('src/04_themes/themes/MidnightOLED.lua', function()
-- True #000000 pitch-black with minimal borders
A.ThemeEngine.Register({
	Name = "MidnightOLED",
	Description = "True #000000 pitch-black with minimal borders",
	Dark = true,
	Colors = {
		Background = Color3.fromHex("#000000"),
		Surface = Color3.fromHex("#0A0A0A"),
		Surface2 = Color3.fromHex("#121212"),
		Stroke = Color3.fromHex("#2A2A2A"),
		Text = Color3.fromHex("#F2F2F2"),
		SubText = Color3.fromHex("#7A7A7A"),
		Accent = Color3.fromHex("#3DA9FC"),
		Accent2 = Color3.fromHex("#7B61FF"),
		Danger = Color3.fromHex("#FF5C5C"),
		Success = Color3.fromHex("#4ADE80"),
		Warning = Color3.fromHex("#FBBF24"),
	},
	Transparency = {Window = 0.0, Surface = 0.0, Surface2 = 0.0, Stroke = 0.3},
	Specular = {Angle = 45, Strength = 0.15},
	Blur = 0,
	Glow = 0.1,
	Radius = 10,
	Font = "Inter",
})
end)

-- ===== src/04_themes/themes/MonochromePro.lua =====
__mod('src/04_themes/themes/MonochromePro.lua', function()
-- Pure grayscale architectural glass
A.ThemeEngine.Register({
	Name = "MonochromePro",
	Description = "Pure grayscale architectural glass",
	Dark = true,
	Colors = {
		Background = Color3.fromHex("#121212"),
		Surface = Color3.fromHex("#1C1C1C"),
		Surface2 = Color3.fromHex("#262626"),
		Stroke = Color3.fromHex("#8C8C8C"),
		Text = Color3.fromHex("#F0F0F0"),
		SubText = Color3.fromHex("#8F8F8F"),
		Accent = Color3.fromHex("#E0E0E0"),
		Accent2 = Color3.fromHex("#9E9E9E"),
		Danger = Color3.fromHex("#D0D0D0"),
		Success = Color3.fromHex("#B0B0B0"),
		Warning = Color3.fromHex("#909090"),
	},
	Transparency = {Window = 0.12, Surface = 0.2, Surface2 = 0.3, Stroke = 0.7},
	Specular = {Angle = 45, Strength = 0.5},
	Blur = 12,
	Glow = 0.1,
	Radius = 10,
	Font = "Inter",
})
end)

-- ===== src/04_themes/themes/NordArctic.lua =====
__mod('src/04_themes/themes/NordArctic.lua', function()
-- Nordic cool-blue matte glass palette
A.ThemeEngine.Register({
	Name = "NordArctic",
	Description = "Nordic cool-blue matte glass palette",
	Dark = true,
	Colors = {
		Background = Color3.fromHex("#2E3440"),
		Surface = Color3.fromHex("#3B4252"),
		Surface2 = Color3.fromHex("#434C5E"),
		Stroke = Color3.fromHex("#4C566A"),
		Text = Color3.fromHex("#ECEFF4"),
		SubText = Color3.fromHex("#9AA5BD"),
		Accent = Color3.fromHex("#88C0D0"),
		Accent2 = Color3.fromHex("#81A1C1"),
		Danger = Color3.fromHex("#BF616A"),
		Success = Color3.fromHex("#A3BE8C"),
		Warning = Color3.fromHex("#EBCB8B"),
	},
	Transparency = {Window = 0.1, Surface = 0.15, Surface2 = 0.2, Stroke = 0.3},
	Specular = {Angle = 45, Strength = 0.25},
	Blur = 4,
	Glow = 0.15,
	Radius = 8,
	Font = "Inter",
})
end)

-- ===== src/04_themes/themes/ObsidianGlass.lua =====
__mod('src/04_themes/themes/ObsidianGlass.lua', function()
-- Deep smoked dark glass with silver rim lighting
A.ThemeEngine.Register({
	Name = "ObsidianGlass",
	Description = "Deep smoked dark glass with silver rim lighting",
	Dark = true,
	Colors = {
		Background = Color3.fromHex("#0E1014"),
		Surface = Color3.fromHex("#181B22"),
		Surface2 = Color3.fromHex("#20242D"),
		Stroke = Color3.fromHex("#C9D1E0"),
		Text = Color3.fromHex("#E8ECF4"),
		SubText = Color3.fromHex("#8A93A6"),
		Accent = Color3.fromHex("#AEB9D0"),
		Accent2 = Color3.fromHex("#E6ECF7"),
		Danger = Color3.fromHex("#F26D78"),
		Success = Color3.fromHex("#5FD38D"),
		Warning = Color3.fromHex("#F2B66D"),
	},
	Transparency = {Window = 0.2, Surface = 0.35, Surface2 = 0.45, Stroke = 0.78},
	Specular = {Angle = 45, Strength = 0.75},
	Blur = 16,
	Glow = 0.2,
	Radius = 14,
	Font = "Gotham",
})
end)

-- ===== src/04_themes/themes/OnyxStone.lua =====
__mod('src/04_themes/themes/OnyxStone.lua', function()
-- Matte dark slate with zero blur and tactile contrast
A.ThemeEngine.Register({
	Name = "OnyxStone",
	Description = "Matte dark slate with zero blur and tactile contrast",
	Dark = true,
	Colors = {
		Background = Color3.fromHex("#1B1F24"),
		Surface = Color3.fromHex("#232A31"),
		Surface2 = Color3.fromHex("#2B333B"),
		Stroke = Color3.fromHex("#3A444E"),
		Text = Color3.fromHex("#E6EAEE"),
		SubText = Color3.fromHex("#8995A0"),
		Accent = Color3.fromHex("#5AA9FF"),
		Accent2 = Color3.fromHex("#8CC4FF"),
		Danger = Color3.fromHex("#F0616D"),
		Success = Color3.fromHex("#4CC38A"),
		Warning = Color3.fromHex("#E8B04A"),
	},
	Transparency = {Window = 0.0, Surface = 0.0, Surface2 = 0.0, Stroke = 0.0},
	Specular = {Angle = 45, Strength = 0.1},
	Blur = 0,
	Glow = 0.0,
	Radius = 6,
	Font = "Inter",
})
end)

-- ===== src/04_themes/themes/RoseQuartz.lua =====
__mod('src/04_themes/themes/RoseQuartz.lua', function()
-- Warm translucent blush glass with rose-gold highlights
A.ThemeEngine.Register({
	Name = "RoseQuartz",
	Description = "Warm translucent blush glass with rose-gold highlights",
	Dark = false,
	Colors = {
		Background = Color3.fromHex("#F6E3E8"),
		Surface = Color3.fromHex("#FFF1F4"),
		Surface2 = Color3.fromHex("#F9E1E7"),
		Stroke = Color3.fromHex("#D79AAB"),
		Text = Color3.fromHex("#3B1F28"),
		SubText = Color3.fromHex("#8F5E6D"),
		Accent = Color3.fromHex("#D4837A"),
		Accent2 = Color3.fromHex("#F2C4A8"),
		Danger = Color3.fromHex("#D64550"),
		Success = Color3.fromHex("#3FA37A"),
		Warning = Color3.fromHex("#D9962B"),
	},
	Transparency = {Window = 0.25, Surface = 0.4, Surface2 = 0.5, Stroke = 0.45},
	Specular = {Angle = 45, Strength = 0.85},
	Blur = 16,
	Glow = 0.3,
	Radius = 14,
	Font = "Gotham",
})
end)

-- ===== src/04_themes/themes/TokyoNight.lua =====
__mod('src/04_themes/themes/TokyoNight.lua', function()
-- Deep indigo night glass with electric blue rims
A.ThemeEngine.Register({
	Name = "TokyoNight",
	Description = "Deep indigo night glass with electric blue rims",
	Dark = true,
	Colors = {
		Background = Color3.fromHex("#1A1B26"),
		Surface = Color3.fromHex("#24283B"),
		Surface2 = Color3.fromHex("#2F3549"),
		Stroke = Color3.fromHex("#7AA2F7"),
		Text = Color3.fromHex("#C0CAF5"),
		SubText = Color3.fromHex("#7982A9"),
		Accent = Color3.fromHex("#7AA2F7"),
		Accent2 = Color3.fromHex("#2AC3DE"),
		Danger = Color3.fromHex("#F7768E"),
		Success = Color3.fromHex("#9ECE6A"),
		Warning = Color3.fromHex("#E0AF68"),
	},
	Transparency = {Window = 0.15, Surface = 0.25, Surface2 = 0.35, Stroke = 0.65},
	Specular = {Angle = 45, Strength = 0.6},
	Blur = 14,
	Glow = 0.5,
	Radius = 12,
	Font = "Gotham",
})
end)

-- ===== src/04_themes/themes/Vaporwave.lua =====
__mod('src/04_themes/themes/Vaporwave.lua', function()
-- Retro sunset gradient glass
A.ThemeEngine.Register({
	Name = "Vaporwave",
	Description = "Retro sunset gradient glass",
	Dark = true,
	Colors = {
		Background = Color3.fromHex("#1B0B33"),
		Surface = Color3.fromHex("#2A1250"),
		Surface2 = Color3.fromHex("#3A1A66"),
		Stroke = Color3.fromHex("#FF71CE"),
		Text = Color3.fromHex("#FFF0FB"),
		SubText = Color3.fromHex("#B999E0"),
		Accent = Color3.fromHex("#FF71CE"),
		Accent2 = Color3.fromHex("#01CDFE"),
		Danger = Color3.fromHex("#FF5C8A"),
		Success = Color3.fromHex("#05FFA1"),
		Warning = Color3.fromHex("#FFFB96"),
	},
	Transparency = {Window = 0.2, Surface = 0.3, Surface2 = 0.4, Stroke = 0.5},
	Specular = {Angle = 45, Strength = 0.7},
	Blur = 16,
	Glow = 0.9,
	Radius = 14,
	Font = "Arcade",
})
end)

-- ===== src/05_assets/cursors/DefaultGlass.lua =====
__mod('src/05_assets/cursors/DefaultGlass.lua', function()
-- Glass orb with a bright core.
A.Cursor.Register("DefaultGlass", {
	Hotspot = Vector2.new(9, 9),
	Build = function(root)
		local UI, TE = A.UI, A.ThemeEngine
		local orb = UI.New("Frame", {Size = UDim2.fromOffset(18, 18), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.78}, root)
		UI.Corner(orb, "full")
		local st = UI.Stroke(orb, 1.5, Color3.new(1, 1, 1), 0.2)
		TE.Bind(st, "Color", "Colors.Accent")
		local core = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 4), BackgroundTransparency = 0}, orb)
		TE.Bind(core, "BackgroundColor3", "Colors.Accent")
		UI.Corner(core, "full")
	end,
})
end)

-- ===== src/05_assets/cursors/Hidden.lua =====
__mod('src/05_assets/cursors/Hidden.lua', function()
-- Hides the system cursor over the UI and draws nothing (useful with games that draw their own).
A.Cursor.Register("Hidden", {
	Hotspot = Vector2.zero,
	Hidden = true,
	Build = function() end,
})
end)

-- ===== src/05_assets/cursors/MacPointer.lua =====
__mod('src/05_assets/cursors/MacPointer.lua', function()
-- White pointer with dark outline.
A.Cursor.Register("MacPointer", {
	Hotspot = Vector2.new(4, 3),
	Build = function(root)
		local UI = A.UI
		local t = UI.New("TextLabel", {Size = UDim2.fromOffset(20, 20), Text = "\u{25B2}", TextSize = 18, Rotation = -28, TextColor3 = Color3.new(1, 1, 1)}, root)
		UI.Stroke(t, 1.5, Color3.new(0, 0, 0), 0)
	end,
})
end)

-- ===== src/05_assets/cursors/MinimalDot.lua =====
__mod('src/05_assets/cursors/MinimalDot.lua', function()
-- Single accent dot.
A.Cursor.Register("MinimalDot", {
	Hotspot = Vector2.new(4, 4),
	Build = function(root)
		local UI, TE = A.UI, A.ThemeEngine
		local d = UI.New("Frame", {Size = UDim2.fromOffset(8, 8), BackgroundTransparency = 0}, root)
		UI.Corner(d, "full")
		TE.Bind(d, "BackgroundColor3", "Colors.Accent")
		local st = UI.Stroke(d, 1, Color3.new(0, 0, 0), 0.5)
	end,
})
end)

-- ===== src/05_assets/cursors/NeonArrow.lua =====
__mod('src/05_assets/cursors/NeonArrow.lua', function()
-- Glowing accent arrow head.
A.Cursor.Register("NeonArrow", {
	Hotspot = Vector2.new(4, 3),
	Build = function(root)
		local UI, TE = A.UI, A.ThemeEngine
		local t = UI.New("TextLabel", {Size = UDim2.fromOffset(20, 20), Text = "\u{25B2}", TextSize = 18, Rotation = -28}, root)
		TE.Bind(t, "TextColor3", "Colors.Accent")
		local st = UI.Stroke(t, 1.5, Color3.new(1, 1, 1), 0.6)
		TE.Bind(st, "Color", "Colors.Accent2")
	end,
})
end)

-- ===== src/05_assets/cursors/PrecisionCross.lua =====
__mod('src/05_assets/cursors/PrecisionCross.lua', function()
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
end)

-- ===== src/05_assets/cursors/SciFiReticle.lua =====
__mod('src/05_assets/cursors/SciFiReticle.lua', function()
-- Ring reticle with four ticks and a centre pip.
A.Cursor.Register("SciFiReticle", {
	Hotspot = Vector2.new(14, 14),
	Build = function(root)
		local UI, TE = A.UI, A.ThemeEngine
		local ring = UI.New("Frame", {Size = UDim2.fromOffset(28, 28)}, root)
		UI.Corner(ring, "full")
		local st = UI.Stroke(ring, 1.5, Color3.new(1, 1, 1), 0.15)
		TE.Bind(st, "Color", "Colors.Accent")
		local ticks = {
			{UDim2.new(0.5, -1, 0, -5), UDim2.fromOffset(2, 7)},
			{UDim2.new(0.5, -1, 1, -2), UDim2.fromOffset(2, 7)},
			{UDim2.new(0, -5, 0.5, -1), UDim2.fromOffset(7, 2)},
			{UDim2.new(1, -2, 0.5, -1), UDim2.fromOffset(7, 2)},
		}
		for _, s in ipairs(ticks) do
			local f = UI.New("Frame", {Position = s[1], Size = s[2], BackgroundTransparency = 0}, ring)
			TE.Bind(f, "BackgroundColor3", "Colors.Accent")
		end
		local pip = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(3, 3), BackgroundTransparency = 0}, ring)
		TE.Bind(pip, "BackgroundColor3", "Colors.Accent2")
		UI.Corner(pip, "full")
	end,
})
end)

-- ===== src/05_assets/cursors/SoftRing.lua =====
__mod('src/05_assets/cursors/SoftRing.lua', function()
-- Soft translucent ring.
A.Cursor.Register("SoftRing", {
	Hotspot = Vector2.new(11, 11),
	Build = function(root)
		local UI, TE = A.UI, A.ThemeEngine
		local ring = UI.New("Frame", {Size = UDim2.fromOffset(22, 22), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.9}, root)
		UI.Corner(ring, "full")
		local st = UI.Stroke(ring, 2, Color3.new(1, 1, 1), 0.35)
		TE.Bind(st, "Color", "Colors.Text")
	end,
})
end)

-- ===== src/05_assets/icons/01_IconLoader.lua =====
__mod('src/05_assets/icons/01_IconLoader.lua', function()
-- Icon resolver. Accepts a registered name, "rbxassetid://..." / numeric id, or a web URL (downloaded and cached
-- through getcustomasset when the executor provides it). Built-in packs use text glyphs so they need no uploads;
-- override any name with Library:SetIcon("Home", "rbxassetid://123").
local Icons = {Packs = {}, Map = {}}
A.Icons = Icons

function Icons.Register(pack, map)
	Icons.Packs[pack] = map
	for k, v in pairs(map) do
		Icons.Map[string.lower(k)] = v
	end
end

function Icons.Set(name, value)
	Icons.Map[string.lower(name)] = value
end

local function isImage(v)
	return type(v) == "number" or (type(v) == "string" and (string.find(v, "^rbxassetid://") or string.find(v, "^rbxasset://") or string.find(v, "^https?://")))
end

local function hash(s)
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 4294967296
	end
	return h
end

local function fetch(url, img)
	task.spawn(function()
		local Env = A.Env
		Env.MakeFolder("AetherUI")
		Env.MakeFolder("AetherUI/icons")
		local cache = "AetherUI/icons/" .. hash(url) .. ".png"
		if not Env.IsFile(cache) then
			local data = Env.HttpGet(url)
			if not data then
				return
			end
			Env.WriteFile(cache, data)
		end
		local asset = Env.GetCustomAsset(cache)
		if asset and img.Parent then
			img.Image = asset
		end
	end)
end

function Icons.Resolve(name)
	if name == nil or name == "" then
		return nil
	end
	if isImage(name) then
		return name
	end
	return Icons.Map[string.lower(tostring(name))] or "\u{2022}"
end

function Icons.Create(parent, name, size, colorKey, props)
	local v = Icons.Resolve(name)
	if v == nil then
		return nil
	end
	local UI, TE = A.UI, A.ThemeEngine
	local p = {Size = UDim2.fromOffset(size, size)}
	for k, x in pairs(props or {}) do
		p[k] = x
	end
	if isImage(v) then
		local img = UI.New("ImageLabel", p, parent)
		if type(v) == "number" then
			img.Image = "rbxassetid://" .. v
		elseif string.find(v, "^https?://") then
			fetch(v, img)
		else
			img.Image = v
		end
		TE.Bind(img, "ImageColor3", colorKey or "Colors.Text")
		return img
	end
	p.Text = v
	p.TextSize = math.floor(size * 0.9)
	local lbl = UI.New("TextLabel", p, parent)
	A.FontManager.Bind(lbl, "Body", math.floor(size * 0.9))
	TE.Bind(lbl, "TextColor3", colorKey or "Colors.Text")
	return lbl
end

function Library:SetIcon(name, value)
	Icons.Set(name, value)
end
end)

-- ===== src/05_assets/icons/02_NavigationIcons.lua =====
__mod('src/05_assets/icons/02_NavigationIcons.lua', function()
A.Icons.Register("Navigation", {
	Home = "\u{2302}",
	Settings = "\u{2699}",
	Search = "\u{2315}",
	Menu = "\u{2630}",
	Tabs = "\u{25A4}",
	Layers = "\u{2261}",
	Compass = "\u{2736}",
	Dashboard = "\u{25A6}",
	Back = "\u{2190}",
	Forward = "\u{2192}",
	Up = "\u{2191}",
	Down = "\u{2193}",
	Expand = "\u{25BC}",
	Grid = "\u{25A9}",
	User = "\u{263A}",
	Map = "\u{25C8}",
})
end)

-- ===== src/05_assets/icons/03_CombatIcons.lua =====
__mod('src/05_assets/icons/03_CombatIcons.lua', function()
A.Icons.Register("Combat", {
	Crosshair = "\u{2295}",
	Target = "\u{25CE}",
	Sword = "\u{2694}",
	Shield = "\u{26E8}",
	Skull = "\u{2620}",
	Flame = "\u{2668}",
	Bolt = "\u{26A1}",
	Radar = "\u{25C9}",
	Aim = "\u{2316}",
	Bomb = "\u{2739}",
	Sniper = "\u{271B}",
	Fist = "\u{270A}",
})
end)

-- ===== src/05_assets/icons/04_VisualIcons.lua =====
__mod('src/05_assets/icons/04_VisualIcons.lua', function()
A.Icons.Register("Visual", {
	Eye = "\u{25C9}",
	EyeOff = "\u{25CC}",
	Sun = "\u{2600}",
	Moon = "\u{263E}",
	Sparkles = "\u{2726}",
	Palette = "\u{25D0}",
	Camera = "\u{25A3}",
	Aperture = "\u{25CE}",
	Brush = "\u{270E}",
	Image = "\u{25A8}",
	Sliders = "\u{2630}",
	Drop = "\u{25CF}",
})
end)

-- ===== src/05_assets/icons/05_SystemIcons.lua =====
__mod('src/05_assets/icons/05_SystemIcons.lua', function()
A.Icons.Register("System", {
	Save = "\u{25A3}",
	Folder = "\u{25A4}",
	Trash = "\u{2715}",
	Download = "\u{2913}",
	Upload = "\u{2912}",
	Copy = "\u{29C9}",
	Refresh = "\u{21BB}",
	Lock = "\u{25A0}",
	Unlock = "\u{25A1}",
	Key = "\u{2318}",
	Terminal = "\u{276F}",
	Power = "\u{23FB}",
	Plug = "\u{2301}",
	Code = "\u{2039}\u{203A}",
})
end)

-- ===== src/05_assets/icons/06_StatusIcons.lua =====
__mod('src/05_assets/icons/06_StatusIcons.lua', function()
A.Icons.Register("Status", {
	Check = "\u{2713}",
	X = "\u{2715}",
	Alert = "\u{26A0}",
	Info = "\u{2139}",
	Help = "?",
	Star = "\u{2605}",
	Heart = "\u{2665}",
	Bell = "\u{2407}",
	Pin = "\u{25C6}",
	Clock = "\u{25F7}",
	Cpu = "\u{25A6}",
	Wifi = "\u{2630}",
	Minus = "\u{2013}",
	Plus = "+",
	Dot = "\u{2022}",
	Flag = "\u{2691}",
})
end)

-- ===== src/06_window/01_ScreenGui.lua =====
__mod('src/06_window/01_ScreenGui.lua', function()
-- Root ScreenGui, layer frames, DPI scaling and mobile detection.
-- Every layer is a Frame with a UIScale; use Gui.ToLocal() to convert screen pixels to layer coordinates.
local Gui = {Scale = 1, Multiplier = 1, Layers = {}, IsMobile = A.Input.IsMobile, Changed = A.Signal.new()}
A.Gui = Gui

local UI = A.UI
local gui = A.Env.NewScreenGui("AetherUI", 100)
Gui.ScreenGui = gui

local ORDER = {"Main", "Rail", "Pods", "Popups", "Modal", "Toasts"}
local scalers = {}

for i, name in ipairs(ORDER) do
	local layer = UI.New("Frame", {Name = name, Size = UDim2.fromScale(1, 1), ZIndex = i}, gui)
	scalers[name] = UI.New("UIScale", {Scale = 1}, layer)
	Gui.Layers[name] = layer
end

function Gui.Layer(name)
	return Gui.Layers[name] or Gui.Layers.Main
end

local function viewport()
	local cam = workspace.CurrentCamera
	return cam and cam.ViewportSize or Vector2.new(1920, 1080)
end

function Gui.Update()
	local vp = viewport()
	local s
	if Gui.IsMobile then
		s = A.Math.Clamp(vp.Y / 560, 0.62, 1)
	else
		s = A.Math.Clamp(vp.Y / 1080, 0.75, 1.5)
	end
	s = s * Gui.Multiplier
	Gui.Scale = s
	for name, layer in pairs(Gui.Layers) do
		layer.Size = UDim2.fromScale(1 / s, 1 / s)
		scalers[name].Scale = s
	end
	Gui.Changed:Fire(s)
end

function Gui.ToLocal(v)
	return v / Gui.Scale
end

function Gui.ViewportSize()
	return viewport() / Gui.Scale
end

function Gui.SafeInsets()
	local GuiService = game:GetService("GuiService")
	local ok, tl = pcall(function()
		return GuiService:GetGuiInset()
	end)
	if ok then
		return {Top = tl.Y, Left = tl.X}
	end
	return {Top = 0, Left = 0}
end

-- Transparent click-catcher used by popups. Returns the backdrop button.
function Gui.Backdrop(layerName, onClick, dim, z)
	local b = UI.New("TextButton", {
		Name = "Backdrop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = dim or 1,
		ZIndex = z or 1,
	}, Gui.Layer(layerName))
	if onClick then
		b.MouseButton1Down:Connect(onClick)
		b.MouseButton2Down:Connect(onClick)
	end
	return b
end

function Library:SetDPIScale(n)
	Gui.Multiplier = A.Math.Clamp(n, 0.5, 2)
	Gui.Update()
end

Gui.Update()
do
	local cam = workspace.CurrentCamera
	if cam then
		Library.Maid:Give(cam:GetPropertyChangedSignal("ViewportSize"):Connect(Gui.Update))
	end
end
end)

-- ===== src/06_window/02_Window.lua =====
__mod('src/06_window/02_Window.lua', function()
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
end)

-- ===== src/06_window/03_Header.lua =====
__mod('src/06_window/03_Header.lua', function()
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
	self.Subtitle = UI.Label(frame, window.Brand, "Small", 11, "Colors.SubText", {
		Position = UDim2.new(0, x, 0, 25),
		Size = UDim2.new(0.5, -x, 0, 14),
		ZIndex = 3,
	})
	self.Subtitle.Visible = (window.Brand ~= "")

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
end)

-- ===== src/06_window/04_Sidebar.lua =====
__mod('src/06_window/04_Sidebar.lua', function()
-- Collapsible sidebar. Tabs are laid out manually so each button rides its own spring:
-- the active indicator pill glides, and buttons can be dragged to reorder with magnetic snapping.
local SB = {}
SB.__index = SB
A.Sidebar = SB

local W_OPEN, W_CLOSED, ITEM_H, GAP = 172, 54, 36, 4

function SB.Create(window)
	local UI, TE, Spring = A.UI, A.ThemeEngine, A.Spring
	local self = setmetatable({Window = window, Items = {}, Collapsed = false, Width = W_OPEN}, SB)
	self.Frame = UI.New("Frame", {Name = "Sidebar", Size = UDim2.new(0, W_OPEN, 1, 0)}, window.Main)
	local line = UI.New("Frame", {Position = UDim2.new(1, -1, 0, 8), Size = UDim2.new(0, 1, 1, -16), BackgroundTransparency = 0.7}, self.Frame)
	TE.Bind(line, "BackgroundColor3", "Colors.Stroke")
	self.Scroll = UI.New("ScrollingFrame", {
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(1, -16, 1, -70),
		ScrollBarThickness = 0,
		ClipsDescendants = true,
	}, self.Frame)
	self.Indicator = UI.New("Frame", {Size = UDim2.new(1, 0, 0, ITEM_H), BackgroundTransparency = 0.82, ZIndex = 1}, self.Scroll)
	UI.Corner(self.Indicator, 9)
	TE.Bind(self.Indicator, "BackgroundColor3", "Colors.Accent")
	local bar = UI.New("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(3, 16), BackgroundTransparency = 0, ZIndex = 2}, self.Indicator)
	UI.Corner(bar, "full")
	local g = UI.New("UIGradient", {Rotation = 90}, bar)
	TE.BindAccentGradient(g)

	self.IndSpring = Spring.new(0, 12, 0.75)
	self.IndSpring:OnStep(function(y)
		self.Indicator.Position = UDim2.fromOffset(0, y)
	end)

	self.Footer = UI.Label(self.Frame, window.Footer, "Small", 11, "Colors.SubText", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 14, 1, -42),
		Size = UDim2.new(1, -24, 0, 14),
	})
	self.Footer.Visible = window.Footer ~= ""

	local toggle = UI.New("TextButton", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, 28)}, self.Frame)
	local tbg = UI.Surface(toggle, {Size = UDim2.fromScale(1, 1), ZIndex = 1}, "Colors.Surface2", "Transparency.Surface2", 8)
	UI.Label(tbg, "\u{2039}\u{203A}", "Bold", 13, "Colors.SubText", {TextXAlignment = Enum.TextXAlignment.Center})
	toggle.MouseButton1Click:Connect(function()
		self:SetCollapsed(not self.Collapsed)
	end)

	self.WidthSpring = Spring.new(W_OPEN, 11, 1)
	self.WidthSpring:OnStep(function(w)
		self.Width = w
		self.Frame.Size = UDim2.new(0, w, 1, 0)
		local open = w > 110
		for _, it in ipairs(self.Items) do
			it.Label.Visible = open
		end
		self.Footer.Visible = open and window.Footer ~= ""
		window:_Layout()
	end)
	return self
end

function SB:SetFooter(t)
	self.Footer.Text = t
	self.Footer.Visible = t ~= "" and not self.Collapsed
end

function SB:SetCollapsed(c)
	self.Collapsed = c
	self.WidthSpring:SetTarget(c and W_CLOSED or W_OPEN)
end

function SB:_Relayout()
	local list = self.Window.TabList
	for i, tab in ipairs(list) do
		local it = tab._sb
		if it then
			it.Index = i
			it.TargetY = (i - 1) * (ITEM_H + GAP)
			if not it.Dragging then
				it.Spring:SetTarget(it.TargetY)
			end
		end
	end
	self.Scroll.CanvasSize = UDim2.fromOffset(0, #list * (ITEM_H + GAP))
	if self.Window.ActiveTab and self.Window.ActiveTab._sb then
		self.IndSpring:SetTarget(self.Window.ActiveTab._sb.TargetY)
	end
end

function SB:Add(tab)
	local UI, TE, Spring, Gui = A.UI, A.ThemeEngine, A.Spring, A.Gui
	local it = {Tab = tab, Index = #self.Items + 1, TargetY = 0, Dragging = false}
	local btn = UI.New("TextButton", {Name = tab.Name, Size = UDim2.new(1, 0, 0, ITEM_H), ZIndex = 3}, self.Scroll)
	it.Button = btn
	local hover = UI.New("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1}, btn)
	UI.Corner(hover, 9)
	TE.Bind(hover, "BackgroundColor3", "Colors.Text")
	it.Icon = A.Icons.Create(btn, tab.Icon or "Dot", 18, "Colors.SubText", {Position = UDim2.new(0, 17, 0.5, -9), ZIndex = 4})
	it.Label = UI.Label(btn, tab.Name, "Body", 13, "Colors.SubText", {Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -54, 1, 0), ZIndex = 4})
	it.Spring = Spring.new(0, 16, 0.85)
	it.Spring:OnStep(function(y)
		btn.Position = UDim2.fromOffset(0, y)
	end)
	it.Active = Spring.new(0, 14, 1)
	it.Active:OnStep(function(a)
		local sub, txt = TE.Get("Colors.SubText"), TE.Get("Colors.Text")
		it.Label.TextColor3 = sub:Lerp(txt, a)
		if it.Icon then
			local prop = it.Icon:IsA("TextLabel") and "TextColor3" or "ImageColor3"
			it.Icon[prop] = sub:Lerp(TE.Get("Colors.Accent"), a)
		end
	end)
	btn.MouseEnter:Connect(function()
		A.Tween.To(hover, 0.15, {BackgroundTransparency = 0.94})
	end)
	btn.MouseLeave:Connect(function()
		A.Tween.To(hover, 0.2, {BackgroundTransparency = 1})
	end)
	table.insert(self.Items, it)
	tab._sb = it
	it.Spring:Snap((it.Index - 1) * (ITEM_H + GAP))
	if tab.Desc then
		A.Tooltip.Attach(btn, tab.Desc)
	end

	local moved, startY = false, 0
	A.Input.Drag(btn, {
		Start = function()
			moved = false
			startY = it.Spring.Value
		end,
		Move = function(_, delta)
			if not moved and math.abs(delta.Y) < 8 then
				return
			end
			moved = true
			it.Dragging = true
			btn.ZIndex = 8
			local n = #self.Window.TabList
			local y = math.clamp(startY + delta.Y / Gui.Scale, 0, (n - 1) * (ITEM_H + GAP))
			it.Spring:SetTarget(y)
			local ni = math.clamp(math.floor((y + ITEM_H / 2) / (ITEM_H + GAP)) + 1, 1, n)
			if ni ~= it.Index then
				local list = self.Window.TabList
				table.remove(list, it.Index)
				table.insert(list, ni, tab)
				self:_Relayout()
			end
		end,
		End = function()
			it.Dragging = false
			btn.ZIndex = 3
			if moved then
				self:_Relayout()
				self.Window.TabOrderChanged:Fire()
			end
		end,
	})
	btn.MouseButton1Click:Connect(function()
		if not moved then
			A.Sound.Play("Click")
			self.Window:SelectTab(tab)
		end
		moved = false
	end)
	self:_Relayout()
end

function SB:SetActive(tab)
	for _, it in ipairs(self.Items) do
		it.Active:SetTarget(it.Tab == tab and 1 or 0)
	end
	if tab._sb then
		self.IndSpring:SetTarget(tab._sb.TargetY)
	end
end
end)

-- ===== src/06_window/05_TabBar.lua =====
__mod('src/06_window/05_TabBar.lua', function()
-- Optional iOS-style floating dock tab bar (top or bottom) used instead of the sidebar.
local TB = {}
TB.__index = TB
A.TabBar = TB

function TB.Create(window)
	local UI, Spring = A.UI, A.Spring
	local self = setmetatable({Window = window, Items = {}}, TB)
	local bar = A.NineSlice.Create(window.Main, {Name = "Dock", Size = UDim2.new(0, 0, 0, 40), Radius = 20, Shadow = false, Auto = false, ZIndex = 20})
	bar.Holder.AutomaticSize = Enum.AutomaticSize.X
	bar.Body.Size = UDim2.new(0, 0, 1, 0)
	bar.Body.AutomaticSize = Enum.AutomaticSize.X
	self.Bar = bar
	bar.Holder.Visible = false
	UI.Padding(bar.Body, 4, 4, 4, 4)
	self.Row = UI.New("Frame", {Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X}, bar.Body)
	UI.List(self.Row, 2, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	self.Pill = UI.New("Frame", {Size = UDim2.fromOffset(0, 32), BackgroundTransparency = 0.8, ZIndex = 0}, bar.Body)
	UI.Corner(self.Pill, 16)
	A.ThemeEngine.Bind(self.Pill, "BackgroundColor3", "Colors.Accent")
	self.PillPos = Spring.new(0, 14, 0.8)
	self.PillW = Spring.new(40, 14, 0.8)
	local function place()
		self.Pill.Position = UDim2.fromOffset(4 + self.PillPos.Value, 4)
		self.Pill.Size = UDim2.fromOffset(self.PillW.Value, 32)
	end
	self.PillPos:OnStep(place)
	self.PillW:OnStep(place)
	return self
end

function TB:SetMode(mode)
	local h = self.Bar.Holder
	h.Visible = (mode == "TopDock" or mode == "BottomDock")
	if mode == "TopDock" then
		h.AnchorPoint = Vector2.new(0.5, 0)
		h.Position = UDim2.new(0.5, 0, 0, 8)
	elseif mode == "BottomDock" then
		h.AnchorPoint = Vector2.new(0.5, 1)
		h.Position = UDim2.new(0.5, 0, 1, -8)
	end
end

function TB:Add(tab)
	local UI, Gui = A.UI, A.Gui
	local btn = UI.New("TextButton", {Name = tab.Name, Size = UDim2.new(0, 0, 0, 32), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 3}, self.Row)
	UI.Padding(btn, 12, 0, 12, 0)
	UI.List(btn, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	A.Icons.Create(btn, tab.Icon or "Dot", 16, "Colors.Text", {})
	local lbl = UI.Label(btn, tab.Name, "Body", 13, "Colors.Text", {Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X})
	lbl.TextTruncate = Enum.TextTruncate.None
	btn.MouseButton1Click:Connect(function()
		self.Window:SelectTab(tab)
	end)
	self.Items[tab] = btn
	btn:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if self.Active == tab then
			self:SetActive(tab)
		end
	end)
end

function TB:SetActive(tab)
	self.Active = tab
	local btn = self.Items[tab]
	if not btn then
		return
	end
	local Gui = A.Gui
	local rel = Gui.ToLocal(btn.AbsolutePosition - self.Row.AbsolutePosition)
	self.PillPos:SetTarget(rel.X)
	self.PillW:SetTarget(Gui.ToLocal(btn.AbsoluteSize).X)
end
end)

-- ===== src/06_window/06_EdgeRail.lua =====
__mod('src/06_window/06_EdgeRail.lua', function()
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
end)

-- ===== src/06_window/07_CommandPalette.lua =====
__mod('src/06_window/07_CommandPalette.lua', function()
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
end)

-- ===== src/06_window/08_Onboarding.lua =====
__mod('src/06_window/08_Onboarding.lua', function()
-- Optional first-run wizard: Language -> Theme -> Font -> Density. Persists a marker file so it runs once.
local OB = {}
A.Onboarding = OB

local FILE = "AetherUI/onboarding.json"

function OB.Run(window)
	local Env, HttpService = A.Env, game:GetService("HttpService")
	if Env.IsFile(FILE) and not window.Opts.OnboardingForce then
		return
	end
	local UI, Gui, TE = A.UI, A.Gui, A.ThemeEngine
	local choices = {Language = "English", Density = "Comfortable"}
	local steps = {
		{Title = "Language", Options = {"English", "Cestina", "Deutsch", "Espanol"}, Key = "Language"},
		{Title = "Theme", Options = TE.Order, Key = "Theme", Apply = function(v)
			TE.Set(v)
		end},
		{Title = "Font", Options = A.FontManager.Order, Key = "Font", Apply = function(v)
			A.FontManager.SetFamily(v)
		end},
		{Title = "Density", Options = {"Compact", "Comfortable", "Spacious"}, Key = "Density", Apply = function(v)
			A.Density = ({Compact = 0.85, Comfortable = 1, Spacious = 1.2})[v] or 1
		end},
	}
	local backdrop = Gui.Backdrop("Modal", nil, 0.45, 1)
	local vp = Gui.ViewportSize()
	local glass = A.NineSlice.Create(Gui.Layer("Modal"), {
		Size = UDim2.fromOffset(380, 300),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(vp.X / 2, vp.Y / 2),
		Radius = 16,
		ZIndex = 2,
	})
	local title = UI.Label(glass.Body, "", "Title", 17, "Colors.Text", {Position = UDim2.fromOffset(20, 16), Size = UDim2.new(1, -40, 0, 26)})
	local sub = UI.Label(glass.Body, "", "Small", 12, "Colors.SubText", {Position = UDim2.fromOffset(20, 42), Size = UDim2.new(1, -40, 0, 16)})
	local grid = UI.New("ScrollingFrame", {Position = UDim2.fromOffset(20, 70), Size = UDim2.new(1, -40, 1, -130), AutomaticCanvasSize = Enum.AutomaticSize.Y}, glass.Body)
	UI.New("UIGridLayout", {CellSize = UDim2.new(0.5, -4, 0, 34), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder}, grid)
	local nextBtn = UI.New("TextButton", {AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -16), Size = UDim2.fromOffset(110, 32)}, glass.Body)
	local nbg = UI.Surface(nextBtn, {Size = UDim2.fromScale(1, 1), ZIndex = 1}, "Colors.Accent", "Transparency.Surface2", 9)
	local nlabel = UI.Label(nbg, "Next", "Bold", 13, "Colors.Background", {TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2})
	local idx = 0
	local function show()
		idx = idx + 1
		local st = steps[idx]
		if not st then
			Env.MakeFolder("AetherUI")
			Env.WriteFile(FILE, HttpService:JSONEncode(choices))
			backdrop:Destroy()
			glass.Holder:Destroy()
			Library:Notify({Title = "Welcome", Description = "Setup complete", Time = 3})
			return
		end
		title.Text = "Step " .. idx .. " of " .. #steps .. ": " .. st.Title
		sub.Text = "You can change this later in the Theme tab."
		nlabel.Text = idx == #steps and "Finish" or "Next"
		for _, c in ipairs(grid:GetChildren()) do
			if c:IsA("TextButton") then
				c:Destroy()
			end
		end
		for i, opt in ipairs(st.Options) do
			local b = UI.New("TextButton", {LayoutOrder = i}, grid)
			local bg = UI.Surface(b, {Size = UDim2.fromScale(1, 1), ZIndex = 1}, "Colors.Surface2", "Transparency.Surface2", 9)
			UI.Label(bg, opt, "Body", 13, "Colors.Text", {TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2})
			b.MouseButton1Click:Connect(function()
				choices[st.Key] = opt
				if st.Apply then
					st.Apply(opt)
				end
			end)
		end
	end
	nextBtn.MouseButton1Click:Connect(show)
	show()
end
end)

-- ===== src/07_containers/01_Tab.lua =====
__mod('src/07_containers/01_Tab.lua', function()
-- Tab page: dual-column scroll canvas that auto-stacks into one column on narrow widths / mobile.
local Tab = {}
Tab.__index = Tab
A.Tab = Tab

function Tab.new(window, name, icon, desc)
	local UI, Gui = A.UI, A.Gui
	local self = setmetatable({Window = window, Name = name, Icon = icon, Desc = desc, Active = false, Groupboxes = {}, Tabboxes = {}}, Tab)
	self.Page = UI.New("Frame", {Name = "Tab_" .. tostring(name), Size = UDim2.fromScale(1, 1), Visible = false}, window.Content)
	self.Scroll = UI.New("ScrollingFrame", {Size = UDim2.fromScale(1, 1), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y}, self.Page)
	UI.Padding(self.Scroll, 12, 12, 14, 12)
	local stack = UI.New("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y}, self.Scroll)
	UI.List(stack, 10)
	self.Warnings = UI.New("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 0}, stack)
	UI.List(self.Warnings, 8)
	self.Columns = UI.New("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1}, stack)
	self.ColList = UI.List(self.Columns, 10, Enum.FillDirection.Horizontal)
	self.Left = UI.New("Frame", {Name = "Left", Size = UDim2.new(0.5, -5, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1}, self.Columns)
	UI.List(self.Left, 10)
	self.Right = UI.New("Frame", {Name = "Right", Size = UDim2.new(0.5, -5, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2}, self.Columns)
	UI.List(self.Right, 10)
	local function relayout()
		local width = Gui.ToLocal(self.Scroll.AbsoluteSize).X
		local narrow = Gui.IsMobile and width < 640 or width < 520
		if narrow then
			self.ColList.FillDirection = Enum.FillDirection.Vertical
			self.Left.Size = UDim2.new(1, 0, 0, 0)
			self.Right.Size = UDim2.new(1, 0, 0, 0)
		else
			self.ColList.FillDirection = Enum.FillDirection.Horizontal
			self.Left.Size = UDim2.new(0.5, -5, 0, 0)
			self.Right.Size = UDim2.new(0.5, -5, 0, 0)
		end
	end
	self.Scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
	relayout()
	return self
end

function Tab:_Show()
	self.Active = true
	self.Page.Visible = true
	self.Page.Position = UDim2.fromOffset(0, 14)
	A.Tween.Spring(self.Page, {Position = UDim2.new()}, 12, 1)
end

function Tab:_Hide()
	self.Active = false
	self.Page.Visible = false
end

function Tab:AddGroupbox(info, icon)
	if type(info) ~= "table" then
		info = {Name = info, Icon = icon}
	end
	local side = info.Side
	local col = (side == 2 or side == "Right") and self.Right or self.Left
	local gb = A.Groupbox.new(col, info.Name, info.Icon, self)
	table.insert(self.Groupboxes, gb)
	return gb
end

function Tab:AddLeftGroupbox(name, icon)
	return self:AddGroupbox({Name = name, Icon = icon, Side = 1})
end

function Tab:AddRightGroupbox(name, icon)
	return self:AddGroupbox({Name = name, Icon = icon, Side = 2})
end

function Tab:AddTabbox(info)
	info = type(info) == "table" and info or {}
	local col = (info.Side == 2 or info.Side == "Right") and self.Right or self.Left
	local tb = A.Tabbox.new(col, self, info.Name)
	table.insert(self.Tabboxes, tb)
	return tb
end

function Tab:AddLeftTabbox(name)
	return self:AddTabbox({Name = name, Side = 1})
end

function Tab:AddRightTabbox(name)
	return self:AddTabbox({Name = name, Side = 2})
end

function Tab:AddWarningBox(info)
	return A.WarningBox.new(self.Warnings, self, info)
end

function Tab:UpdateWarningBox(info)
	if not self.WarningBox then
		self.WarningBox = self:AddWarningBox(info)
		return self.WarningBox
	end
	if info.Title then
		self.WarningBox:SetTitle(info.Title)
	end
	if info.Text then
		self.WarningBox:SetText(info.Text)
	end
	if info.Visible ~= nil then
		self.WarningBox:SetVisible(info.Visible)
	end
	return self.WarningBox
end

function Tab:Show()
	self.Window:SelectTab(self)
end
end)

-- ===== src/07_containers/02_Groupbox.lua =====
__mod('src/07_containers/02_Groupbox.lua', function()
-- Lensed glass section card with icon header and animated collapse.
local Collapsible = {}
A.Collapsible = Collapsible

-- clip: fixed-height clipping frame, inner: auto-sized content frame. Height follows content * spring alpha.
function Collapsible.Make(clip, inner, startOpen)
	local sp = A.Spring.new(startOpen == false and 0 or 1, 11, 1)
	local c = {Spring = sp, Open = startOpen ~= false}
	clip.ClipsDescendants = true
	local function apply()
		local h = inner.AbsoluteSize.Y / A.Gui.Scale
		clip.Size = UDim2.new(1, 0, 0, math.floor(h * sp.Value + 0.5))
		clip.Visible = sp.Value > 0.01
	end
	sp:OnStep(apply)
	inner:GetPropertyChangedSignal("AbsoluteSize"):Connect(apply)
	function c.Set(open)
		c.Open = open
		sp:SetTarget(open and 1 or 0)
	end
	apply()
	return c
end

local GB = {}
GB.__index = GB
A.Groupbox = GB

local META = {
	__index = function(t, k)
		local v = GB[k]
		if v ~= nil then
			return v
		end
		return A.Mixin[k]
	end,
}

function GB.new(column, name, icon, tab)
	local UI, TE = A.UI, A.ThemeEngine
	local self = setmetatable({Tab = tab, Name = name, Order = 0, Collapsed = false}, META)
	local card = A.NineSlice.Create(column, {
		Name = "Groupbox_" .. tostring(name),
		Size = UDim2.new(1, 0, 0, 0),
		Auto = true,
		Radius = 10,
		ColorKey = "Colors.Surface",
		TransKey = "Transparency.Surface",
	})
	self.Card, self.Holder = card, card.Holder
	UI.List(card.Body, 0)
	local header = UI.New("TextButton", {Name = "Header", Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 1, ZIndex = 2}, card.Body)
	local x = 12
	if icon then
		A.Icons.Create(header, icon, 16, "Colors.Accent", {Position = UDim2.new(0, 12, 0.5, -8)})
		x = 34
	end
	UI.Label(header, name, "Title", 13, "Colors.Text", {Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -x - 34, 1, 0)})
	self.Chevron = UI.Label(header, "\u{25BC}", "Small", 9, "Colors.SubText", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(14, 14), TextXAlignment = Enum.TextXAlignment.Center})
	local line = UI.New("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, 0), Size = UDim2.new(1, -20, 0, 1), BackgroundTransparency = 0.8}, header)
	TE.Bind(line, "BackgroundColor3", "Colors.Stroke")
	local clip = UI.New("Frame", {Name = "Clip", Size = UDim2.new(1, 0, 0, 0), LayoutOrder = 2}, card.Body)
	self.Container = UI.New("Frame", {Name = "Container", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y}, clip)
	UI.Padding(self.Container, 10, 10, 10, 10)
	UI.List(self.Container, 6)
	self.Collapse = Collapsible.Make(clip, self.Container, true)
	self.Collapse.Spring:OnStep(function(a)
		self.Chevron.Rotation = -90 * (1 - a)
	end)
	header.MouseButton1Click:Connect(function()
		self:SetCollapsed(not self.Collapsed)
	end)
	return self
end

function GB:_NextOrder()
	self.Order = self.Order + 1
	return self.Order
end

function GB:SetCollapsed(c)
	self.Collapsed = c
	self.Collapse.Set(not c)
end

function GB:SetVisible(v)
	self.Holder.Visible = v
end

function GB:Destroy()
	self.Holder:Destroy()
end
end)

-- ===== src/07_containers/03_Tabbox.lua =====
__mod('src/07_containers/03_Tabbox.lua', function()
-- Nested sub-tabs inside one glass card with a spring-driven underline.
local TB = {}
TB.__index = TB
A.Tabbox = TB

local SUB_META = {
	__index = function(t, k)
		local v = rawget(t, "_cls")[k]
		if v ~= nil then
			return v
		end
		return A.Mixin[k]
	end,
}

local Sub = {}
Sub.__index = Sub

function Sub:_NextOrder()
	self.Order = self.Order + 1
	return self.Order
end

function Sub:Show()
	self.Tabbox:_Select(self)
end

function TB.new(column, tab, name)
	local UI, TE = A.UI, A.ThemeEngine
	local self = setmetatable({Tab = tab, Subs = {}, Active = nil}, TB)
	local card = A.NineSlice.Create(column, {Name = "Tabbox", Size = UDim2.new(1, 0, 0, 0), Auto = true, Radius = 10})
	self.Holder = card.Holder
	UI.List(card.Body, 0)
	self.Header = UI.New("Frame", {Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 1}, card.Body)
	self.Line = UI.New("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 1), BackgroundTransparency = 0.8}, self.Header)
	TE.Bind(self.Line, "BackgroundColor3", "Colors.Stroke")
	self.Underline = UI.New("Frame", {AnchorPoint = Vector2.new(0, 1), Size = UDim2.new(0, 0, 0, 2), Position = UDim2.fromScale(0, 1), BackgroundTransparency = 0, ZIndex = 3}, self.Header)
	UI.Corner(self.Underline, "full")
	local g = UI.New("UIGradient", {}, self.Underline)
	TE.BindAccentGradient(g)
	self.Pos = A.Spring.new(0, 13, 0.85)
	self.Pos:OnStep(function(i)
		local n = math.max(#self.Subs, 1)
		self.Underline.Position = UDim2.new(i / n, 6, 1, 0)
		self.Underline.Size = UDim2.new(1 / n, -12, 0, 2)
	end)
	self.Pages = UI.New("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2}, card.Body)
	return self
end

function TB:AddTab(name)
	local UI = A.UI
	local sub = setmetatable({_cls = Sub, Tab = self.Tab, Tabbox = self, Name = name, Order = 0}, SUB_META)
	sub.Button = UI.New("TextButton", {Name = name, ZIndex = 2}, self.Header)
	sub.Label = UI.Label(sub.Button, name, "Bold", 12, "Colors.SubText", {TextXAlignment = Enum.TextXAlignment.Center})
	sub.Container = UI.New("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false}, self.Pages)
	UI.Padding(sub.Container, 10, 10, 10, 10)
	UI.List(sub.Container, 6)
	table.insert(self.Subs, sub)
	local n = #self.Subs
	for i, s in ipairs(self.Subs) do
		s.Button.Size = UDim2.new(1 / n, 0, 1, -2)
		s.Button.Position = UDim2.new((i - 1) / n, 0, 0, 0)
	end
	sub.Button.MouseButton1Click:Connect(function()
		A.Sound.Play("Click")
		self:_Select(sub)
	end)
	if n == 1 then
		self:_Select(sub)
		self.Pos:Snap(0)
	end
	return sub
end

function TB:_Select(sub)
	self.Active = sub
	for i, s in ipairs(self.Subs) do
		local on = s == sub
		s.Container.Visible = on
		A.Tween.To(s.Label, 0.2, {TextColor3 = A.ThemeEngine.Get(on and "Colors.Text" or "Colors.SubText")})
		if on then
			self.Pos:SetTarget(i - 1)
		end
	end
end
end)

-- ===== src/07_containers/04_DependencyBox.lua =====
__mod('src/07_containers/04_DependencyBox.lua', function()
-- Spring-animated container that opens only while its dependencies (toggle / dropdown states) are satisfied.
local DB = {}
DB.__index = DB
A.DependencyBox = DB

local META = {
	__index = function(t, k)
		local v = DB[k]
		if v ~= nil then
			return v
		end
		return A.Mixin[k]
	end,
}

function DB.new(parent)
	local UI = A.UI
	local self = setmetatable({Tab = parent.Tab, Order = 0, Dependencies = {}}, META)
	self.Holder = UI.New("Frame", {Name = "DependencyBox", Size = UDim2.new(1, 0, 0, 0), LayoutOrder = parent:_NextOrder()}, parent.Container)
	self.Container = UI.New("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y}, self.Holder)
	UI.List(self.Container, 6)
	self.Collapse = A.Collapsible.Make(self.Holder, self.Container, false)
	return self
end

function DB:_NextOrder()
	self.Order = self.Order + 1
	return self.Order
end

local function satisfied(el, expected)
	local v = el.Value
	if type(v) == "table" then
		return v[expected] == true
	end
	return v == expected
end

function DB:Update()
	local ok = true
	for _, dep in ipairs(self.Dependencies) do
		if not dep[1] or not satisfied(dep[1], dep[2]) then
			ok = false
			break
		end
	end
	self.Visible = ok
	self.Collapse.Set(ok)
end

function DB:SetupDependencies(deps)
	self.Dependencies = deps
	for _, dep in ipairs(deps) do
		if dep[1] and dep[1].OnChanged then
			dep[1]:OnChanged(function()
				self:Update()
			end)
		end
	end
	self:Update()
end

function A.Mixin:AddDependencyBox()
	return DB.new(self)
end
end)

-- ===== src/07_containers/05_WarningBox.lua =====
__mod('src/07_containers/05_WarningBox.lua', function()
-- Highlighted alert banner for tabs and groupboxes.
local WB = {}
WB.__index = WB
A.WarningBox = WB

function WB.new(parentFrame, tab, info)
	local UI, TE = A.UI, A.ThemeEngine
	info = info or {}
	local self = setmetatable({Tab = tab}, WB)
	local f = UI.New("Frame", {Name = "WarningBox", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 0.82, Visible = info.Visible ~= false}, parentFrame)
	TE.Bind(f, "BackgroundColor3", "Colors.Warning")
	UI.Corner(f, 9)
	local st = UI.Stroke(f, 1, Color3.new(1, 1, 1), 0.5)
	TE.Bind(st, "Color", "Colors.Warning")
	UI.Padding(f, 12, 10, 12, 10)
	UI.List(f, 2)
	self.Frame = f
	self.TitleLabel = UI.Label(f, info.Title or "Warning", "Bold", 13, "Colors.Warning", {Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 1})
	self.TextLabel = UI.Label(f, info.Text or "", "Small", 12, "Colors.Text", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2, TextTruncate = Enum.TextTruncate.None})
	return self
end

function WB:SetTitle(t)
	self.TitleLabel.Text = t
end

function WB:SetText(t)
	self.TextLabel.Text = t
end

function WB:SetVisible(v)
	self.Frame.Visible = v
end

function WB:Destroy()
	self.Frame:Destroy()
end

function A.Mixin:AddWarningBox(info)
	local box = WB.new(self.Container, self.Tab, info)
	box.Frame.LayoutOrder = self:_NextOrder()
	return box
end
end)

-- ===== src/08_elements/01_BaseElement.lua =====
__mod('src/08_elements/01_BaseElement.lua', function()
-- Shared element wrapper: flag registration, visibility, disabling, change signals, tooltip, right-click menu.
local Base = {}
Base.__index = Base
A.Base = Base

local STORE = {Toggle = "Toggles", Checkbox = "Toggles", Label = "Labels", Button = "Buttons"}

function Base.New(container, kind, idx, info, height)
	local UI = A.UI
	info = info or {}
	local self = setmetatable({}, Base)
	self.Kind, self.Idx, self.Info = kind, idx, info
	self.Container, self.Tab = container, container.Tab
	self.Maid = A.Maid.new()
	self.Changed = A.Signal.new()
	self.Text = info.Text
	self.Disabled = info.Disabled == true
	self.Visible = info.Visible ~= false
	self.Callback = info.Callback or info.Func
	local props = {
		Name = kind .. (idx and ("_" .. tostring(idx)) or ""),
		Size = UDim2.new(1, 0, 0, height),
		LayoutOrder = container:_NextOrder(),
		Visible = self.Visible,
	}
	if height == 0 then
		props.AutomaticSize = Enum.AutomaticSize.Y
	end
	self.Holder = UI.New("Frame", props, container.Container)
	if idx ~= nil then
		local store = Library[STORE[kind] or "Options"]
		store[idx] = self
	end
	self.Entry = {Name = info.Text or idx or kind, Element = self, Tab = self.Tab, Kind = kind}
	if self.Tab and info.Text and kind ~= "Divider" and kind ~= "Paragraph" then
		table.insert(Library.Registry.Elements, self.Entry)
	end
	if info.Tooltip then
		A.Tooltip.Attach(self.Holder, info.Tooltip)
	end
	if self.Disabled then
		self:SetDisabled(true)
	end
	return self
end

function Base:SetVisible(v)
	self.Visible = v
	self.Holder.Visible = v
end

function Base:SetDisabled(d)
	self.Disabled = d
	if d and not self._shade then
		local s = A.UI.New("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.45, ZIndex = 50, Active = true}, self.Holder)
		A.ThemeEngine.Bind(s, "BackgroundColor3", "Colors.Background")
		self._shade = s
	end
	if self._shade then
		self._shade.Visible = d
	end
end

function Base:SetText(t)
	self.Text = t
	self.Entry.Name = t
	if self.Label and self.Label:IsA("TextLabel") then
		self.Label.Text = t
	end
end

function Base:SetTooltip(t)
	A.Tooltip.Attach(self.Holder, t)
end

function Base:OnChanged(fn)
	return self.Changed:Connect(fn)
end

function Base:_Emit(...)
	if self.Callback then
		local ok, err = pcall(self.Callback, ...)
		if not ok then
			warn("[AetherUI] callback error (" .. tostring(self.Idx or self.Text) .. "): " .. tostring(err))
		end
	end
	self.Changed:Fire(...)
end

function Base:_Display()
	return tostring(self.Value)
end

function Base:EnableMenu(hit, canPin)
	hit.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton2 then
			return
		end
		local items = {}
		if canPin then
			items[#items + 1] = {Text = "Pin to HUD", Callback = function()
				A.PinnedControlPod.Pin(self)
			end}
		end
		items[#items + 1] = {Text = "Copy value", Callback = function()
			A.Env.SetClipboard(self:_Display())
			Library:Notify({Title = "Copied", Description = self:_Display(), Time = 1.5})
		end}
		items[#items + 1] = {Text = "Reset to default", Disabled = self.Reset == nil, Callback = function()
			if self.Reset then
				self:Reset()
			end
		end}
		A.ContextMenu.Open(A.Input.Pos(i), items)
	end)
end

function Base:Flash()
	local UI = A.UI
	local f = UI.New("Frame", {Position = UDim2.fromOffset(-4, -2), Size = UDim2.new(1, 8, 1, 4), BackgroundTransparency = 0.6, ZIndex = 60}, self.Holder)
	UI.Corner(f, 8)
	A.ThemeEngine.Bind(f, "BackgroundColor3", "Colors.Accent")
	A.Tween.To(f, 0.9, {BackgroundTransparency = 1})
	game:GetService("Debris"):AddItem(f, 1)
end

-- Right-aligned row for inline addons (key pickers, colour swatches).
function Base:GetAddonHost(rightInset)
	if self.AddonHost then
		return self.AddonHost
	end
	local UI = A.UI
	local host = UI.New("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -(rightInset or 0), 0.5, 0),
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = 4,
	}, self.Holder)
	UI.List(host, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
	self.AddonHost = host
	return host
end

function Base:Destroy()
	self.Maid:Clean()
	for i, e in ipairs(Library.Registry.Elements) do
		if e == self.Entry then
			table.remove(Library.Registry.Elements, i)
			break
		end
	end
	if self.Idx ~= nil then
		local store = Library[STORE[self.Kind] or "Options"]
		if store[self.Idx] == self then
			store[self.Idx] = nil
		end
	end
	self.Holder:Destroy()
end

function A.Mixin:AddBlank(h)
	local f = A.UI.New("Frame", {Size = UDim2.new(1, 0, 0, h or 8), LayoutOrder = self:_NextOrder()}, self.Container)
	return f
end
end)

-- ===== src/08_elements/02_Toggle.lua =====
__mod('src/08_elements/02_Toggle.lua', function()
-- iOS-style spring pill switch, optional checkbox variant, risky warning styling.
local Toggle = setmetatable({}, {__index = A.Base})
Toggle.__index = Toggle
A.Elements.Toggle = Toggle

function Toggle.New(container, idx, info, checkbox)
	local UI, TE, Spring = A.UI, A.ThemeEngine, A.Spring
	info = info or {}
	local self = A.Base.New(container, checkbox and "Checkbox" or "Toggle", idx, info, A.Row(26))
	setmetatable(self, Toggle)
	self.Default = info.Default == true
	self.Value = self.Default
	self.Risky = info.Risky == true
	self.IsCheckbox = checkbox == true
	local accentKey = self.Risky and "Colors.Danger" or "Colors.Accent"
	local hover = UI.New("Frame", {Size = UDim2.new(1, 4, 1, 0), Position = UDim2.fromOffset(-2, 0), BackgroundTransparency = 1}, self.Holder)
	UI.Corner(hover, 7)
	TE.Bind(hover, "BackgroundColor3", "Colors.Text")
	self.Label = UI.Label(self.Holder, info.Text or "", "Body", 13, self.Risky and "Colors.Danger" or "Colors.Text", {Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -64, 1, 0), ZIndex = 2})
	self.Hit = UI.New("TextButton", {Size = UDim2.fromScale(1, 1), ZIndex = 3}, self.Holder)

	local update
	local sp = Spring.new(self.Value and 1 or 0, 15, 0.85)
	self.Spring = sp
	if checkbox then
		local box = UI.New("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 0, ZIndex = 2}, self.Holder)
		UI.Corner(box, 5)
		local st = UI.Stroke(box, 1)
		TE.Bind(st, "Color", "Colors.Stroke")
		local c1 = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.36, 0.6), Size = UDim2.fromOffset(2, 6), Rotation = 45, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 3}, box)
		local c2 = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.58, 0.48), Size = UDim2.fromOffset(2, 11), Rotation = -45, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 3}, box)
		update = function(a)
			local a2 = math.clamp(a, 0, 1)
			box.BackgroundColor3 = TE.Get("Colors.Surface2"):Lerp(TE.Get(accentKey), a2)
			c1.BackgroundTransparency = 1 - a2
			c2.BackgroundTransparency = 1 - a2
		end
	else
		local track = UI.New("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(38, 20), BackgroundTransparency = 0, ZIndex = 2}, self.Holder)
		UI.Corner(track, "full")
		local st = UI.Stroke(track, 1)
		TE.Bind(st, "Color", "Colors.Stroke")
		local knob = UI.New("Frame", {AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, ZIndex = 3}, track)
		UI.Corner(knob, "full")
		UI.New("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(205, 210, 225))}, knob)
		self.Press = Spring.new(0, 22, 0.9)
		update = function(a)
			local w = 14 + self.Press.Value * 5
			knob.Size = UDim2.fromOffset(w, 14)
			knob.Position = UDim2.new(0, 3 + a * (38 - 6 - w), 0.5, 0)
			track.BackgroundColor3 = TE.Get("Colors.Surface2"):Lerp(TE.Get(accentKey), math.clamp(a, 0, 1))
		end
		self.Press:OnStep(function()
			update(sp.Value)
		end)
		self.Hit.MouseButton1Down:Connect(function()
			self.Press:SetTarget(1)
		end)
		self.Hit.MouseButton1Up:Connect(function()
			self.Press:SetTarget(0)
		end)
		self.Hit.MouseLeave:Connect(function()
			self.Press:SetTarget(0)
		end)
	end
	sp:OnStep(update)
	update(sp.Value)
	self.Maid:Give(TE.Changed:Connect(function()
		update(sp.Value)
	end))
	self.Hit.MouseEnter:Connect(function()
		A.Tween.To(hover, 0.15, {BackgroundTransparency = 0.95})
	end)
	self.Hit.MouseLeave:Connect(function()
		A.Tween.To(hover, 0.2, {BackgroundTransparency = 1})
	end)
	self.Hit.MouseButton1Click:Connect(function()
		if not self.Disabled then
			self:SetValue(not self.Value)
		end
	end)
	self:EnableMenu(self.Hit, true)
	return self
end

function Toggle:SetValue(v, silent)
	v = v == true
	if self.Value == v then
		return
	end
	self.Value = v
	self.Spring:SetTarget(v and 1 or 0)
	A.Sound.Play("Toggle")
	if not silent then
		self:_Emit(v)
	end
end

function Toggle:Reset()
	self:SetValue(self.Default)
end

function Toggle:_Display()
	return tostring(self.Value)
end

function A.Mixin:AddToggle(idx, info)
	return Toggle.New(self, idx, info, false)
end

function A.Mixin:AddCheckbox(idx, info)
	return Toggle.New(self, idx, info, true)
end
end)

-- ===== src/08_elements/03_Slider.lua =====
__mod('src/08_elements/03_Slider.lua', function()
-- Draggable slider: specular fill, hover knob, step ticks, click-to-type exact value.
local Slider = setmetatable({}, {__index = A.Base})
Slider.__index = Slider
A.Elements.Slider = Slider

function Slider.New(container, idx, info)
	local UI, TE, Spring, Gui = A.UI, A.ThemeEngine, A.Spring, A.Gui
	info = info or {}
	local compact = info.Compact == true
	local self = A.Base.New(container, "Slider", idx, info, compact and A.Row(28) or A.Row(46))
	setmetatable(self, Slider)
	self.Min, self.Max = info.Min or 0, info.Max or 100
	self.Rounding = info.Rounding or 0
	self.Step = info.Step
	self.Prefix, self.Suffix = info.Prefix or "", info.Suffix or ""
	self.HideMax = info.HideMax == true
	self.Default = math.clamp(info.Default or self.Min, self.Min, self.Max)
	self.Value = self.Default

	if compact then
		self.Label = UI.Label(self.Holder, info.Text or "", "Body", 13, "Colors.Text", {Position = UDim2.fromOffset(4, 0), Size = UDim2.new(0.38, 0, 1, 0)})
	else
		self.Label = UI.Label(self.Holder, info.Text or "", "Body", 13, "Colors.Text", {Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -90, 0, 20)})
	end
	local valueBtn = UI.New("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -2, 0, compact and 4 or 0),
		Size = UDim2.fromOffset(compact and 54 or 84, 20),
		ZIndex = 4,
	}, self.Holder)
	self.ValueLabel = UI.Label(valueBtn, "", "Mono", 12, "Colors.SubText", {TextXAlignment = Enum.TextXAlignment.Right})
	local trackY = compact and 0 or 28
	local track = UI.New("Frame", {
		Position = compact and UDim2.new(0.4, 0, 0.5, -4) or UDim2.new(0, 2, 0, trackY),
		Size = compact and UDim2.new(0.6, -64, 0, 8) or UDim2.new(1, -4, 0, 8),
		BackgroundTransparency = 0,
	}, self.Holder)
	UI.Corner(track, "full")
	TE.Bind(track, "BackgroundColor3", "Colors.Surface2")
	local tst = UI.Stroke(track, 1)
	TE.Bind(tst, "Color", "Colors.Stroke")
	TE.Bind(tst, "Transparency", "Transparency.Stroke")
	self.Track = track
	local fill = UI.New("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, ZIndex = 2}, track)
	UI.Corner(fill, "full")
	TE.BindAccentGradient(UI.New("UIGradient", {}, fill))
	local sheen = UI.New("Frame", {Position = UDim2.fromOffset(3, 1), Size = UDim2.new(1, -6, 0, 2), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.6, ZIndex = 3}, fill)
	UI.Corner(sheen, "full")
	local knob = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(0, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, ZIndex = 5}, track)
	UI.Corner(knob, "full")
	local ks = UI.Stroke(knob, 1.5)
	TE.Bind(ks, "Color", "Colors.Accent")
	local steps = info.Ticks
	if not steps and self.Step and self.Step > 0 then
		local n = (self.Max - self.Min) / self.Step
		if n <= 24 then
			steps = n
		end
	end
	if steps and steps >= 1 then
		for i = 0, steps do
			local t = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(i / steps, 0, 1, 3), Size = UDim2.fromOffset(1, 4), BackgroundTransparency = 0.6}, track)
			TE.Bind(t, "BackgroundColor3", "Colors.SubText")
		end
	end

	self.Alpha = Spring.new(0, 22, 1)
	self.KnobS = Spring.new(0, 18, 0.8)
	local function paint()
		local a = math.clamp(self.Alpha.Value, 0, 1)
		fill.Size = UDim2.fromScale(a, 1)
		local k = self.KnobS.Value
		knob.Size = UDim2.fromOffset(16 * k, 16 * k)
		knob.Position = UDim2.new(a, 0, 0.5, 0)
	end
	self.Alpha:OnStep(paint)
	self.KnobS:OnStep(paint)

	local hit = UI.New("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 8, 0, 26),
		ZIndex = 6,
	}, track)
	local dragging = false
	local function fromPointer(p)
		local lp = Gui.ToLocal(p.X - track.AbsolutePosition.X)
		local w = Gui.ToLocal(track.AbsoluteSize.X)
		local a = math.clamp(lp / w, 0, 1)
		self:SetValue(self.Min + a * (self.Max - self.Min))
	end
	A.Input.Drag(hit, {
		Can = function()
			return not self.Disabled
		end,
		Start = function(p)
			dragging = true
			self.KnobS:SetTarget(1)
			fromPointer(p)
		end,
		Move = function(p)
			fromPointer(p)
		end,
		End = function()
			dragging = false
			self.KnobS:SetTarget(0)
		end,
	})
	hit.MouseEnter:Connect(function()
		self.KnobS:SetTarget(1)
	end)
	hit.MouseLeave:Connect(function()
		if not dragging then
			self.KnobS:SetTarget(0)
		end
	end)

	-- click-to-type
	local boxFrame = UI.Surface(self.Holder, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, compact and 2 or -2), Size = UDim2.fromOffset(72, 24), ZIndex = 20, Visible = false}, "Colors.Surface", "Transparency.Surface", 6)
	local box = UI.New("TextBox", {Size = UDim2.fromScale(1, 1), ZIndex = 21, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Center}, boxFrame)
	A.FontManager.Bind(box, "Mono", 12)
	TE.Bind(box, "TextColor3", "Colors.Text")
	valueBtn.MouseButton1Click:Connect(function()
		if self.Disabled then
			return
		end
		box.Text = tostring(self.Value)
		boxFrame.Visible = true
		box:CaptureFocus()
	end)
	box.FocusLost:Connect(function()
		local n = tonumber(box.Text)
		boxFrame.Visible = false
		if n then
			self:SetValue(n)
		end
	end)

	self:_Refresh(true)
	self.Alpha:Snap((self.Value - self.Min) / math.max(self.Max - self.Min, 1e-9))
	self:EnableMenu(self.Holder, true)
	return self
end

function Slider:_Fmt(v)
	return self.Prefix .. A.Math.Format(v, self.Rounding) .. self.Suffix
end

function Slider:_Refresh()
	local s = self:_Fmt(self.Value)
	if not self.HideMax then
		s = s .. " / " .. self:_Fmt(self.Max)
	end
	self.ValueLabel.Text = s
end

function Slider:SetValue(v, silent)
	v = tonumber(v)
	if not v then
		return
	end
	v = math.clamp(v, self.Min, self.Max)
	if self.Step and self.Step > 0 then
		v = A.Math.Snap(v - self.Min, self.Step) + self.Min
	end
	v = A.Math.Round(v, self.Rounding)
	v = math.clamp(v, self.Min, self.Max)
	if v == self.Value then
		return
	end
	self.Value = v
	local a = (v - self.Min) / math.max(self.Max - self.Min, 1e-9)
	self.Alpha:SetTarget(a)
	self:_Refresh()
	A.Sound.Grain(a)
	if not silent then
		self:_Emit(v)
	end
end

function Slider:SetMin(m)
	self.Min = m
	self:SetValue(self.Value, true)
	self:_Refresh()
end

function Slider:SetMax(m)
	self.Max = m
	self:SetValue(self.Value, true)
	self:_Refresh()
end

function Slider:SetPrefix(p)
	self.Prefix = p
	self:_Refresh()
end

function Slider:SetSuffix(s)
	self.Suffix = s
	self:_Refresh()
end

function Slider:Reset()
	self:SetValue(self.Default)
end

function Slider:_Display()
	return self:_Fmt(self.Value)
end

function A.Mixin:AddSlider(idx, info)
	return Slider.New(self, idx, info)
end
end)

-- ===== src/08_elements/04_Dropdown.lua =====
__mod('src/08_elements/04_Dropdown.lua', function()
-- Glass dropdown portal: search filter, single / multi select, Player and Team special types.
local Players = game:GetService("Players")
local Teams = game:GetService("Teams")

local Dropdown = setmetatable({}, {__index = A.Base})
Dropdown.__index = Dropdown
A.Elements.Dropdown = Dropdown

local function specialValues(self)
	local out = {}
	if self.SpecialType == "Player" then
		for _, p in ipairs(Players:GetPlayers()) do
			if not (self.ExcludeLocalPlayer and p == Players.LocalPlayer) then
				out[#out + 1] = p.Name
			end
		end
	elseif self.SpecialType == "Team" then
		for _, t in ipairs(Teams:GetTeams()) do
			out[#out + 1] = t.Name
		end
	end
	table.sort(out)
	return out
end

function Dropdown.New(container, idx, info)
	local UI, TE = A.UI, A.ThemeEngine
	info = info or {}
	local hasLabel = info.Text ~= nil and info.Text ~= ""
	local self = A.Base.New(container, "Dropdown", idx, info, hasLabel and A.Row(52) or A.Row(30))
	setmetatable(self, Dropdown)
	self.Multi = info.Multi == true
	self.AllowNull = info.AllowNull == true
	self.Searchable = info.Searchable == true
	self.SpecialType = info.SpecialType
	self.ExcludeLocalPlayer = info.ExcludeLocalPlayer == true
	self.MaxVisible = info.MaxVisibleDropdownItems or 8
	self.Values = info.Values or {}
	if self.SpecialType then
		self.Values = specialValues(self)
	end
	if self.Multi then
		self.Value = {}
	end
	self.Default = info.Default

	if hasLabel then
		self.Label = UI.Label(self.Holder, info.Text, "Body", 13, "Colors.Text", {Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, 20)})
	end
	local fieldBtn = UI.New("TextButton", {Position = UDim2.fromOffset(0, hasLabel and 22 or 0), Size = UDim2.new(1, 0, 0, 28), ZIndex = 2}, self.Holder)
	local field = UI.Surface(fieldBtn, {Size = UDim2.fromScale(1, 1)}, "Colors.Surface2", "Transparency.Surface2", 8)
	self.Field = fieldBtn
	self.Display = UI.Label(field, "None", "Body", 13, "Colors.Text", {Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -30, 1, 0)})
	self.Chevron = UI.Label(field, "\u{25BC}", "Small", 9, "Colors.SubText", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(14, 14), TextXAlignment = Enum.TextXAlignment.Center})
	fieldBtn.MouseButton1Click:Connect(function()
		if self.Disabled then
			return
		end
		if self.Popup then
			self:_Close()
		else
			self:_Open()
		end
	end)
	fieldBtn.MouseEnter:Connect(function()
		A.Tween.To(field, 0.15, {BackgroundColor3 = TE.Get("Colors.Surface2"):Lerp(TE.Get("Colors.Accent"), 0.12)})
	end)
	fieldBtn.MouseLeave:Connect(function()
		A.Tween.To(field, 0.2, {BackgroundColor3 = TE.Get("Colors.Surface2")})
	end)

	local d = self.Default
	if self.Multi then
		if type(d) == "table" then
			for k, v in pairs(d) do
				if type(k) == "number" then
					self.Value[self.Values[v] or v] = true
				elseif v then
					self.Value[k] = true
				end
			end
		end
	else
		if type(d) == "number" then
			self.Value = self.Values[d]
		elseif type(d) == "string" then
			self.Value = d
		end
	end
	self.DefaultValue = self.Multi and self:GetActiveValues() or self.Value
	self:_Update()

	if self.SpecialType == "Player" then
		self.Maid:Give(Players.PlayerAdded:Connect(function()
			self:SetValues(specialValues(self))
		end))
		self.Maid:Give(Players.PlayerRemoving:Connect(function()
			task.defer(function()
				self:SetValues(specialValues(self))
			end)
		end))
	end
	self:EnableMenu(fieldBtn, false)
	return self
end

function Dropdown:GetActiveValues()
	if not self.Multi then
		return self.Value and {self.Value} or {}
	end
	local out = {}
	for _, v in ipairs(self.Values) do
		if self.Value[v] then
			out[#out + 1] = v
		end
	end
	return out
end

function Dropdown:_Update()
	local txt
	if self.Multi then
		local a = self:GetActiveValues()
		txt = #a > 0 and table.concat(a, ", ") or "None"
	else
		txt = self.Value and tostring(self.Value) or "None"
	end
	self.Display.Text = txt
	if self.Popup then
		self.Popup.Refresh()
	end
end

function Dropdown:_Display()
	return self.Display.Text
end

function Dropdown:SetValue(v, silent)
	if self.Multi then
		local new = {}
		if type(v) == "table" then
			for k, x in pairs(v) do
				if type(k) == "number" then
					new[x] = true
				elseif x then
					new[k] = true
				end
			end
		end
		self.Value = new
	else
		if type(v) == "number" then
			v = self.Values[v]
		end
		self.Value = v
	end
	self:_Update()
	if not silent then
		self:_Emit(self.Value)
	end
end

function Dropdown:SetValues(list)
	self.Values = list
	if self.Multi then
		for k in pairs(self.Value) do
			if not table.find(list, k) then
				self.Value[k] = nil
			end
		end
	elseif self.Value and not table.find(list, self.Value) then
		self.Value = nil
	end
	self:_Update()
	if self.Popup then
		self.Popup.Rebuild()
	end
end

function Dropdown:Refresh()
	if self.SpecialType then
		self:SetValues(specialValues(self))
	end
end

function Dropdown:Reset()
	if self.Multi then
		self:SetValue(self.DefaultValue)
	else
		self:SetValue(self.DefaultValue)
	end
end

function Dropdown:_Close()
	local p = self.Popup
	if not p then
		return
	end
	self.Popup = nil
	p.Closing = true
	p.Spring:SetTarget(0)
	p.Maid:Clean()
	p.Backdrop:Destroy()
	A.Tween.To(self.Chevron, 0.2, {Rotation = 0})
end

function Dropdown:_Open()
	local UI, Gui, Spring = A.UI, A.Gui, A.Spring
	A.Sound.Play("Click")
	local maid = A.Maid.new()
	local p = {Maid = maid}
	self.Popup = p
	p.Backdrop = Gui.Backdrop("Popups", function()
		self:_Close()
	end, 1, 1)
	local fp, fs = Gui.ToLocal(self.Field.AbsolutePosition), Gui.ToLocal(self.Field.AbsoluteSize)
	local vp = Gui.ViewportSize()
	local search = self.Searchable or #self.Values > 10
	local rows = math.min(math.max(#self.Values, 1), self.MaxVisible)
	local h = (search and 38 or 6) + rows * 28 + 6
	local y = fp.Y + fs.Y + 4
	if y + h > vp.Y - 8 then
		y = math.max(8, fp.Y - h - 4)
	end
	local glass = A.NineSlice.Create(Gui.Layer("Popups"), {
		Size = UDim2.fromOffset(fs.X, h),
		Position = UDim2.fromOffset(fp.X, y),
		Radius = 10,
		ZIndex = 2,
		Canvas = true,
	})
	p.Glass = glass
	p.Spring = Spring.new(0, 18, 0.9)
	p.Spring:OnStep(function(a)
		glass.Fade(1 - math.clamp(a, 0, 1))
		glass.Holder.Position = UDim2.fromOffset(fp.X, y - 6 * (1 - a))
	end)
	p.Spring:OnSleep(function()
		if p.Closing then
			glass.Holder:Destroy()
		end
	end)
	p.Spring:SetTarget(1)
	A.Tween.To(self.Chevron, 0.2, {Rotation = 180})
	A.Cursor.Attach(glass.Holder)

	local top = 6
	local query = ""
	if search then
		local sf = UI.Surface(glass.Body, {Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 26)}, "Colors.Surface2", "Transparency.Surface2", 7)
		local box = UI.New("TextBox", {Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0), PlaceholderText = "Search...", TextXAlignment = Enum.TextXAlignment.Left}, sf)
		A.FontManager.Bind(box, "Body", 12)
		A.ThemeEngine.Bind(box, "TextColor3", "Colors.Text")
		A.ThemeEngine.Bind(box, "PlaceholderColor3", "Colors.SubText")
		box:GetPropertyChangedSignal("Text"):Connect(function()
			query = string.lower(box.Text)
			p.Rebuild()
		end)
		top = 38
	end
	local list = UI.New("ScrollingFrame", {Position = UDim2.fromOffset(4, top), Size = UDim2.new(1, -8, 1, -top - 4), AutomaticCanvasSize = Enum.AutomaticSize.Y}, glass.Body)
	UI.List(list, 2)
	local btns = {}
	function p.Refresh()
		for name, b in pairs(btns) do
			local on
			if self.Multi then
				on = self.Value[name] == true
			else
				on = self.Value == name
			end
			b.Bar.BackgroundTransparency = on and 0 or 1
			b.Label.TextColor3 = A.ThemeEngine.Get(on and "Colors.Accent" or "Colors.Text")
		end
	end
	function p.Rebuild()
		for _, b in pairs(btns) do
			b.Btn:Destroy()
		end
		btns = {}
		for i, name in ipairs(self.Values) do
			if query == "" or string.find(string.lower(name), query, 1, true) then
				local btn = UI.New("TextButton", {Size = UDim2.new(1, 0, 0, 26), LayoutOrder = i}, list)
				local bg = UI.New("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, btn)
				UI.Corner(bg, 7)
				A.ThemeEngine.Bind(bg, "BackgroundColor3", "Colors.Accent")
				local bar = UI.New("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(3, 14), BackgroundTransparency = 1}, btn)
				UI.Corner(bar, "full")
				A.ThemeEngine.Bind(bar, "BackgroundColor3", "Colors.Accent")
				local lbl = UI.Label(btn, tostring(name), "Body", 13, "Colors.Text", {Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -20, 1, 0)})
				btns[name] = {Btn = btn, Bar = bar, Label = lbl}
				btn.MouseEnter:Connect(function()
					A.Tween.To(bg, 0.12, {BackgroundTransparency = 0.88})
				end)
				btn.MouseLeave:Connect(function()
					A.Tween.To(bg, 0.15, {BackgroundTransparency = 1})
				end)
				btn.MouseButton1Click:Connect(function()
					A.Sound.Play("Tick")
					if self.Multi then
						local nv = {}
						for k, v in pairs(self.Value) do
							nv[k] = v
						end
						nv[name] = (not nv[name]) or nil
						self:SetValue(nv)
					else
						if self.Value == name and self.AllowNull then
							self:SetValue(nil)
						else
							self:SetValue(name)
						end
						self:_Close()
					end
				end)
			end
		end
		p.Refresh()
	end
	p.Rebuild()
	maid:Give(A.Input.Began:Connect(function(i)
		if i.KeyCode == Enum.KeyCode.Escape then
			self:_Close()
		end
	end))
end

function A.Mixin:AddDropdown(idx, info)
	return Dropdown.New(self, idx, info)
end
end)

-- ===== src/08_elements/05_Input.lua =====
__mod('src/08_elements/05_Input.lua', function()
-- Glass text box with numeric filter, placeholder, max length and clear-on-focus.
local Input = setmetatable({}, {__index = A.Base})
Input.__index = Input
A.Elements.Input = Input

function Input.New(container, idx, info)
	local UI, TE, Spring = A.UI, A.ThemeEngine, A.Spring
	info = info or {}
	local hasLabel = info.Text ~= nil and info.Text ~= ""
	local self = A.Base.New(container, "Input", idx, info, hasLabel and A.Row(52) or A.Row(30))
	setmetatable(self, Input)
	self.Default = info.Default or ""
	self.Value = self.Default
	self.Numeric = info.Numeric == true
	self.Finished = info.Finished == true
	self.MaxLength = info.MaxLength
	if hasLabel then
		self.Label = UI.Label(self.Holder, info.Text, "Body", 13, "Colors.Text", {Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, 20)})
	end
	local field, stroke = UI.Surface(self.Holder, {Position = UDim2.fromOffset(0, hasLabel and 22 or 0), Size = UDim2.new(1, 0, 0, 28)}, "Colors.Surface2", "Transparency.Surface2", 8)
	local box = UI.New("TextBox", {
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -20, 1, 0),
		Text = self.Default,
		PlaceholderText = info.Placeholder or "",
		ClearTextOnFocus = info.ClearTextOnFocus == true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 2,
	}, field)
	A.FontManager.Bind(box, "Body", 13)
	TE.Bind(box, "TextColor3", "Colors.Text")
	TE.Bind(box, "PlaceholderColor3", "Colors.SubText")
	self.Box = box
	local focus = Spring.new(0, 16, 1)
	focus:OnStep(function(a)
		stroke.Color = TE.Get("Colors.Stroke"):Lerp(TE.Get("Colors.Accent"), a)
		stroke.Transparency = TE.Get("Transparency.Stroke") * (1 - a)
	end)
	box.Focused:Connect(function()
		focus:SetTarget(1)
	end)
	local function sanitize()
		local t = box.Text
		if self.Numeric then
			t = string.gsub(t, "[^%d%.%-]", "")
		end
		if self.MaxLength and #t > self.MaxLength then
			t = string.sub(t, 1, self.MaxLength)
		end
		if t ~= box.Text then
			box.Text = t
		end
		return t
	end
	box.FocusLost:Connect(function(enter)
		focus:SetTarget(0)
		local t = sanitize()
		if self.Finished then
			if enter then
				self:SetValue(t)
			end
		end
	end)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local t = sanitize()
		if not self.Finished then
			self:SetValue(t)
		end
	end)
	self:EnableMenu(field, false)
	return self
end

function Input:SetValue(v, silent)
	v = tostring(v or "")
	if self.Box.Text ~= v then
		self.Box.Text = v
	end
	if self.Value == v then
		return
	end
	self.Value = v
	if not silent then
		self:_Emit(v)
	end
end

function Input:Reset()
	self:SetValue(self.Default)
end

function A.Mixin:AddInput(idx, info)
	return Input.New(self, idx, info)
end
end)

-- ===== src/08_elements/06_Button.lua =====
__mod('src/08_elements/06_Button.lua', function()
-- Tactile ripple button with DoubleClick confirmation, Risky styling and horizontal :AddButton() chaining.
local Cell = {}
Cell.__index = Cell
A.Elements.Button = Cell

function Cell.New(row, info)
	local UI, TE = A.UI, A.ThemeEngine
	local self = setmetatable({Row = row, Info = info, Func = info.Func or info.Callback, Text = info.Text or "Button", DoubleClick = info.DoubleClick == true, Risky = info.Risky == true, Disabled = info.Disabled == true}, Cell)
	local frame = UI.Surface(row.Holder, {Name = "Cell", Size = UDim2.fromScale(1, 1)}, "Colors.Surface2", "Transparency.Surface2", 8)
	self.Frame = frame
	self.Btn = UI.New("TextButton", {Size = UDim2.fromScale(1, 1), ZIndex = 2}, frame)
	self.Label = UI.Label(frame, self.Text, "Body", 13, self.Risky and "Colors.Danger" or "Colors.Text", {TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3})
	A.Ripple.Attach(self.Btn, {Radius = 8})
	local function base()
		return TE.Get("Colors.Surface2")
	end
	self.Btn.MouseEnter:Connect(function()
		A.Tween.To(frame, 0.15, {BackgroundColor3 = base():Lerp(TE.Get(self.Risky and "Colors.Danger" or "Colors.Accent"), 0.18)})
	end)
	self.Btn.MouseLeave:Connect(function()
		A.Tween.To(frame, 0.2, {BackgroundColor3 = base()})
	end)
	self.Btn.MouseButton1Click:Connect(function()
		self:Click()
	end)
	if info.Tooltip then
		A.Tooltip.Attach(frame, info.Tooltip)
	end
	return self
end

function Cell:_Run()
	if self.Func then
		local ok, err = pcall(self.Func)
		if not ok then
			warn("[AetherUI] button callback error: " .. tostring(err))
		end
	end
end

function Cell:Click()
	if self.Disabled then
		return
	end
	A.Sound.Play("Click")
	if self.DoubleClick then
		if self._armed then
			self._armed = false
			self.Label.Text = self.Text
			self:_Run()
		else
			self._armed = true
			self.Label.Text = "Click again to confirm"
			task.delay(2, function()
				if self._armed then
					self._armed = false
					self.Label.Text = self.Text
				end
			end)
		end
		return
	end
	self:_Run()
end

function Cell:SetText(t)
	self.Text = t
	self.Label.Text = t
end

function Cell:SetDisabled(d)
	self.Disabled = d
	self.Frame.BackgroundTransparency = d and 0.7 or A.ThemeEngine.Get("Transparency.Surface2")
end

function Cell:SetVisible(v)
	self.Frame.Visible = v
	self.Row:_Layout()
end

function Cell:AddButton(textOrInfo, func)
	local info = type(textOrInfo) == "table" and textOrInfo or {Text = textOrInfo, Func = func}
	return self.Row:_Add(info)
end

local Row = setmetatable({}, {__index = A.Base})
Row.__index = Row

function Row:_Layout()
	local vis = {}
	for _, c in ipairs(self.Cells) do
		if c.Frame.Visible then
			vis[#vis + 1] = c
		end
	end
	local n = #vis
	for i, c in ipairs(vis) do
		c.Frame.Size = UDim2.new(1 / n, -(6 * (n - 1)) / n, 1, 0)
		c.Frame.LayoutOrder = i
	end
end

function Row:_Add(info)
	local c = Cell.New(self, info)
	table.insert(self.Cells, c)
	self:_Layout()
	return c
end

function A.Mixin:AddButton(textOrInfo, func)
	local info = type(textOrInfo) == "table" and textOrInfo or {Text = textOrInfo, Func = func}
	local row = A.Base.New(self, "Button", info.Idx, {Visible = info.Visible, Tooltip = nil}, A.Row(30))
	setmetatable(row, Row)
	row.Entry.Name = info.Text
	row.Cells = {}
	if info.Text then
		table.insert(Library.Registry.Elements, row.Entry)
	end
	A.UI.List(row.Holder, 6, Enum.FillDirection.Horizontal)
	return row:_Add(info)
end
end)

-- ===== src/08_elements/07_Label.lua =====
__mod('src/08_elements/07_Label.lua', function()
-- Single-line and auto-wrapping multi-line labels. Labels can carry key pickers and colour pickers.
local Label = setmetatable({}, {__index = A.Base})
Label.__index = Label
A.Elements.Label = Label

function Label.New(container, idx, info)
	local UI = A.UI
	local wrap = info.DoesWrap == true
	local self = A.Base.New(container, "Label", idx, info, wrap and 0 or A.Row(22))
	setmetatable(self, Label)
	self.Value = info.Text or ""
	local props = {Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 1, 0)}
	if wrap then
		props.Size = UDim2.new(1, -8, 0, 0)
		props.AutomaticSize = Enum.AutomaticSize.Y
		props.TextWrapped = true
		props.TextYAlignment = Enum.TextYAlignment.Top
		props.TextTruncate = Enum.TextTruncate.None
	end
	self.Label = UI.Label(self.Holder, info.Text or "", "Body", 13, "Colors.Text", props)
	return self
end

function Label:SetText(t)
	self.Text = t
	self.Value = t
	self.Label.Text = t
	self.Entry.Name = t
end

function A.Mixin:AddLabel(a, b)
	if type(b) == "table" then
		return Label.New(self, a, b)
	end
	return Label.New(self, nil, {Text = a, DoesWrap = b == true})
end
end)

-- ===== src/08_elements/08_Divider.lua =====
__mod('src/08_elements/08_Divider.lua', function()
-- Hairline glass separator with centre diamond ornament and optional section text.
local Divider = setmetatable({}, {__index = A.Base})
Divider.__index = Divider
A.Elements.Divider = Divider

function A.Mixin:AddDivider(text)
	local UI, TE = A.UI, A.ThemeEngine
	local info = type(text) == "table" and text or {Text = text}
	local el = A.Base.New(self, "Divider", nil, {Visible = info.Visible}, A.Row(16))
	setmetatable(el, Divider)
	local function line(pos, size, anchor)
		local f = UI.New("Frame", {AnchorPoint = anchor or Vector2.new(0, 0.5), Position = pos, Size = size, BackgroundTransparency = 0.55}, el.Holder)
		TE.Bind(f, "BackgroundColor3", "Colors.Stroke")
		UI.New("UIGradient", {Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		})}, f)
		return f
	end
	if info.Text and info.Text ~= "" then
		local lbl = UI.Label(el.Holder, info.Text, "Small", 11, "Colors.SubText", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			TextTruncate = Enum.TextTruncate.None,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		line(UDim2.new(0, 4, 0.5, 0), UDim2.new(0.5, -10, 0, 1))
		line(UDim2.new(1, -4, 0.5, 0), UDim2.new(0.5, -10, 0, 1), Vector2.new(1, 0.5))
		el.Label = lbl
	else
		line(UDim2.new(0, 4, 0.5, 0), UDim2.new(1, -8, 0, 1))
		local d = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(6, 6), Rotation = 45, BackgroundTransparency = 0}, el.Holder)
		TE.Bind(d, "BackgroundColor3", "Colors.Accent")
	end
	return el
end
end)

-- ===== src/08_elements/09_KeyPicker.lua =====
__mod('src/08_elements/09_KeyPicker.lua', function()
-- Inline keybind badge: Toggle / Hold / Always modes, mouse buttons, right-click mode menu, keybind-list registry.
local KP = {}
KP.__index = KP
A.KeyPicker = KP

local SHORT = {LeftShift = "LShift", RightShift = "RShift", LeftControl = "LCtrl", RightControl = "RCtrl", LeftAlt = "LAlt", RightAlt = "RAlt", Return = "Enter", Backspace = "Bksp", Escape = "Esc"}
local MOUSE = {MB1 = Enum.UserInputType.MouseButton1, MB2 = Enum.UserInputType.MouseButton2, MB3 = Enum.UserInputType.MouseButton3}

function KP.New(parent, idx, info)
	local UI = A.UI
	info = info or {}
	local self = setmetatable({}, KP)
	self.Idx, self.Parent, self.Info = idx, parent, info
	self.Kind = "KeyPicker"
	self.Value = info.Default or "None"
	self.Mode = info.Mode or "Toggle"
	self.Text = info.Text or parent.Text or tostring(idx)
	self.NoUI = info.NoUI == true
	self.State = false
	self.Picking = false
	self.SyncToggle = info.SyncToggleState == true and (parent.Kind == "Toggle" or parent.Kind == "Checkbox")
	self.Changed = A.Signal.new()
	self.Clicked = A.Signal.new()
	self.Callback = info.Callback
	self.ChangedCallback = info.ChangedCallback
	self.Maid = A.Maid.new()

	local host = parent:GetAddonHost(parent.IsCheckbox and 30 or 48)
	local btn = UI.New("TextButton", {Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 5, LayoutOrder = 2}, host)
	local bg = UI.Surface(btn, {Size = UDim2.fromScale(1, 1)}, "Colors.Surface2", "Transparency.Surface2", 5)
	bg.AutomaticSize = Enum.AutomaticSize.None
	local pad = UI.New("UIPadding", {PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7)}, btn)
	self.Label = UI.Label(btn, "", "Mono", 11, "Colors.SubText", {Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, TextTruncate = Enum.TextTruncate.None, ZIndex = 6})
	self.Button = btn
	self:_Paint()

	btn.MouseButton1Click:Connect(function()
		if self.Picking then
			return
		end
		self:_Pick()
	end)
	btn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton2 then
			local items = {}
			for _, m in ipairs({"Always", "Toggle", "Hold"}) do
				items[#items + 1] = {Text = (self.Mode == m and "\u{2022} " or "   ") .. m, Callback = function()
					self:SetMode(m)
				end}
			end
			A.ContextMenu.Open(A.Input.Pos(i), items)
		end
	end)

	self.Maid:Give(A.Input.Began:Connect(function(input)
		if self.Picking or Library.IsTyping() then
			return
		end
		if self:_Matches(input) then
			if self.Mode == "Toggle" then
				self:SetState(not self.State)
			elseif self.Mode == "Hold" then
				self:SetState(true)
			end
			self.Clicked:Fire(self.State)
		end
	end))
	self.Maid:Give(A.Input.Ended:Connect(function(input)
		if self.Mode == "Hold" and self:_Matches(input) then
			self:SetState(false)
		end
	end))
	if self.SyncToggle then
		parent:OnChanged(function(v)
			if self._syncing then
				return
			end
			self.State = v
		end)
		self.State = parent.Value
	end
	if self.Mode == "Always" then
		self.State = true
	end
	if idx ~= nil then
		Library.Options[idx] = self
	end
	table.insert(A.KeyPickers, self)
	return self
end

function KP:_Matches(input)
	local v = self.Value
	if v == "None" then
		return false
	end
	if MOUSE[v] then
		return input.UserInputType == MOUSE[v]
	end
	return input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode.Name == v
end

function KP:_Paint()
	local v = self.Picking and "..." or (SHORT[self.Value] or self.Value)
	self.Label.Text = v
end

function KP:_Pick()
	self.Picking = true
	self:_Paint()
	local armed = os.clock() + 0.15
	local conn
	conn = A.Input.Began:Connect(function(i)
		if os.clock() < armed then
			return
		end
		local key
		if i.UserInputType == Enum.UserInputType.Keyboard then
			key = (i.KeyCode == Enum.KeyCode.Escape) and "None" or i.KeyCode.Name
		else
			for name, t in pairs(MOUSE) do
				if i.UserInputType == t then
					key = name
				end
			end
		end
		if key then
			conn:Disconnect()
			self.Picking = false
			self:SetValue({key, self.Mode})
		end
	end)
end

function KP:SetState(b)
	if self.State == b then
		return
	end
	self.State = b
	if self.SyncToggle then
		self._syncing = true
		self.Parent:SetValue(b)
		self._syncing = false
	end
	if self.Callback then
		pcall(self.Callback, b)
	end
end

function KP:GetState()
	if self.SyncToggle then
		return self.Parent.Value
	end
	return self.State
end

function KP:SetMode(m)
	self.Mode = m
	if m == "Always" then
		self:SetState(true)
	elseif m == "Hold" then
		self.State = false
	end
	self.Changed:Fire(self.Value, m)
end

function KP:SetValue(v)
	local key, mode = v, nil
	if type(v) == "table" then
		key, mode = v[1], v[2]
	end
	self.Value = key or "None"
	if mode then
		self.Mode = mode
	end
	self:_Paint()
	if self.ChangedCallback then
		pcall(self.ChangedCallback, self.Value)
	end
	self.Changed:Fire(self.Value, self.Mode)
end

function KP:OnClick(fn)
	return self.Clicked:Connect(fn)
end

function KP:OnChanged(fn)
	return self.Changed:Connect(fn)
end

function KP:DoClick()
	self:SetState(not self.State)
end

function KP:Destroy()
	self.Maid:Clean()
	local i = table.find(A.KeyPickers, self)
	if i then
		table.remove(A.KeyPickers, i)
	end
	self.Button:Destroy()
end

function A.Base:AddKeyPicker(idx, info)
	return KP.New(self, idx, info)
end
end)

-- ===== src/08_elements/10_ColorPicker.lua =====
__mod('src/08_elements/10_ColorPicker.lua', function()
-- Colour picker: SV square or hue wheel, hue/value bar, alpha slider, hex input and recent swatches.
local CP = {Recent = {}, WheelContent = nil, WheelTried = false}
CP.__index = CP
A.ColorPicker = CP

local function wheel()
	if CP.WheelTried then
		return CP.WheelContent
	end
	CP.WheelTried = true
	local ok, res = pcall(function()
		local n = 128
		local ei = game:GetService("AssetService"):CreateEditableImage({Size = Vector2.new(n, n)})
		local buf = buffer.create(n * n * 4)
		for y = 0, n - 1 do
			for x = 0, n - 1 do
				local dx, dy = (x + 0.5 - n / 2) / (n / 2), (y + 0.5 - n / 2) / (n / 2)
				local r = math.sqrt(dx * dx + dy * dy)
				if r <= 1 then
					local c = Color3.fromHSV((math.atan2(dy, dx) / (2 * math.pi)) % 1, r, 1)
					local i = (y * n + x) * 4
					buffer.writeu8(buf, i, math.floor(c.R * 255 + 0.5))
					buffer.writeu8(buf, i + 1, math.floor(c.G * 255 + 0.5))
					buffer.writeu8(buf, i + 2, math.floor(c.B * 255 + 0.5))
					buffer.writeu8(buf, i + 3, math.floor(math.clamp((1 - r) * n / 2, 0, 1) * 255))
				end
			end
		end
		ei:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), buf)
		return Content.fromObject(ei)
	end)
	if ok then
		CP.WheelContent = res
	end
	return CP.WheelContent
end

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
	ColorSequenceKeypoint.new(1 / 6, Color3.fromHSV(1 / 6, 1, 1)),
	ColorSequenceKeypoint.new(2 / 6, Color3.fromHSV(2 / 6, 1, 1)),
	ColorSequenceKeypoint.new(3 / 6, Color3.fromHSV(3 / 6, 1, 1)),
	ColorSequenceKeypoint.new(4 / 6, Color3.fromHSV(4 / 6, 1, 1)),
	ColorSequenceKeypoint.new(5 / 6, Color3.fromHSV(5 / 6, 1, 1)),
	ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1)),
})

local current

function CP.Close()
	if current then
		local c = current
		current = nil
		c.Close()
	end
end

-- anchor: GuiObject to place under. onChange(color, alpha)
function CP.Open(anchor, color, alpha, hasAlpha, onChange, title)
	CP.Close()
	local UI, Gui, TE, Spring = A.UI, A.Gui, A.ThemeEngine, A.Spring
	local h, s, v = color:ToHSV()
	local a = alpha or 0
	local mode = "Square"
	local W = 224
	local H = 12 + (title and 18 or 0) + 132 + 10 + 14 + 8 + (hasAlpha and 22 or 0) + 8 + 28 + 8 + 20 + 10
	local backdrop = Gui.Backdrop("Popups", CP.Close, 1, 1)
	local ap, as = Gui.ToLocal(anchor.AbsolutePosition), Gui.ToLocal(anchor.AbsoluteSize)
	local vp = Gui.ViewportSize()
	local x = math.clamp(ap.X + as.X - W, 8, vp.X - W - 8)
	local y = ap.Y + as.Y + 6
	if y + H > vp.Y - 8 then
		y = math.max(8, ap.Y - H - 6)
	end
	local glass = A.NineSlice.Create(Gui.Layer("Popups"), {Size = UDim2.fromOffset(W, H), Position = UDim2.fromOffset(x, y), Radius = 12, ZIndex = 2, Canvas = true})
	A.Cursor.Attach(glass.Holder)
	local sp = Spring.new(0, 18, 0.9)
	sp:OnStep(function(k)
		glass.Fade(1 - math.clamp(k, 0, 1))
		glass.Holder.Position = UDim2.fromOffset(x, y - 6 * (1 - k))
	end)
	sp:SetTarget(1)
	local body = glass.Body
	local cy = 10
	if title then
		UI.Label(body, title, "Title", 13, "Colors.Text", {Position = UDim2.fromOffset(12, cy), Size = UDim2.new(1, -24, 0, 16)})
		cy = cy + 18
	end

	-- square area
	local area = UI.New("Frame", {Position = UDim2.fromOffset(12, cy), Size = UDim2.fromOffset(W - 24, 132)}, body)
	local sq = UI.New("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0}, area)
	UI.Corner(sq, 6)
	local white = UI.New("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0}, sq)
	UI.Corner(white, 6)
	UI.New("UIGradient", {Transparency = NumberSequence.new(0, 1)}, white)
	local black = UI.New("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0}, sq)
	UI.Corner(black, 6)
	UI.New("UIGradient", {Rotation = 90, Transparency = NumberSequence.new(1, 0)}, black)
	local sqHit = UI.New("TextButton", {Size = UDim2.fromScale(1, 1), ZIndex = 5}, sq)
	local sqCur = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundTransparency = 1, ZIndex = 6}, sq)
	UI.Corner(sqCur, "full")
	UI.Stroke(sqCur, 2, Color3.new(1, 1, 1), 0)
	-- wheel area
	local whl = UI.New("ImageLabel", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(132, 132), Visible = false}, area)
	local wc = wheel()
	if wc then
		whl.ImageContent = wc
	end
	local whlHit = UI.New("TextButton", {Size = UDim2.fromScale(1, 1), ZIndex = 5}, whl)
	local whlCur = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundTransparency = 1, ZIndex = 6}, whl)
	UI.Corner(whlCur, "full")
	UI.Stroke(whlCur, 2, Color3.new(1, 1, 1), 0)
	cy = cy + 132 + 10

	local function slider(yp, grad)
		local bar = UI.New("Frame", {Position = UDim2.fromOffset(12, yp), Size = UDim2.fromOffset(W - 24, 12), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0}, body)
		UI.Corner(bar, "full")
		local g = UI.New("UIGradient", grad or {}, bar)
		local hit = UI.New("TextButton", {Size = UDim2.new(1, 0, 1, 8), Position = UDim2.fromOffset(0, -4), ZIndex = 5}, bar)
		local knob = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(8, 16), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, ZIndex = 6}, bar)
		UI.Corner(knob, 4)
		UI.Stroke(knob, 1.5, Color3.new(0, 0, 0), 0.5)
		return bar, g, hit, knob
	end
	local hueBar, hueGrad, hueHit, hueKnob = slider(cy, {Color = RAINBOW})
	local valBar, valGrad, valHit, valKnob = slider(cy, {})
	valBar.Visible = false
	cy = cy + 22
	local alphaBar, alphaGrad, alphaHit, alphaKnob
	if hasAlpha then
		alphaBar, alphaGrad, alphaHit, alphaKnob = slider(cy, {})
		alphaBar.BackgroundColor3 = Color3.fromRGB(120, 120, 120)
		cy = cy + 22
	end
	cy = cy + 6
	local hexFrame = UI.Surface(body, {Position = UDim2.fromOffset(12, cy), Size = UDim2.fromOffset(W - 24 - 70, 28)}, "Colors.Surface2", "Transparency.Surface2", 7)
	local hex = UI.New("TextBox", {Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false}, hexFrame)
	A.FontManager.Bind(hex, "Mono", 12)
	TE.Bind(hex, "TextColor3", "Colors.Text")
	local modeBtn = UI.New("TextButton", {Position = UDim2.fromOffset(W - 12 - 62, cy), Size = UDim2.fromOffset(62, 28)}, body)
	local mbg = UI.Surface(modeBtn, {Size = UDim2.fromScale(1, 1), ZIndex = 1}, "Colors.Surface2", "Transparency.Surface2", 7)
	local mlabel = UI.Label(mbg, "Wheel", "Body", 12, "Colors.SubText", {TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2})
	modeBtn.Visible = wc ~= nil
	cy = cy + 36
	local recent = UI.New("Frame", {Position = UDim2.fromOffset(12, cy), Size = UDim2.fromOffset(W - 24, 20)}, body)
	UI.List(recent, 4, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)

	local changed = false
	local function cur()
		return Color3.fromHSV(h, s, v)
	end
	local function render(skipHex)
		local c = cur()
		sq.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		sqCur.Position = UDim2.fromScale(s, 1 - v)
		local ang = h * 2 * math.pi
		whlCur.Position = UDim2.fromScale(0.5 + math.cos(ang) * s * 0.5, 0.5 + math.sin(ang) * s * 0.5)
		hueKnob.Position = UDim2.fromScale(h, 0.5)
		valGrad.Color = ColorSequence.new(Color3.new(0, 0, 0), Color3.fromHSV(h, s, 1))
		valKnob.Position = UDim2.fromScale(v, 0.5)
		if hasAlpha then
			alphaGrad.Color = ColorSequence.new(c, c)
			alphaGrad.Transparency = NumberSequence.new(1, 0)
			alphaKnob.Position = UDim2.fromScale(1 - a, 0.5)
		end
		if not skipHex then
			hex.Text = A.Math.ToHex(c)
		end
	end
	local function push()
		changed = true
		render()
		onChange(cur(), a)
	end
	local function drag(hit, fn)
		A.Input.Drag(hit, {
			Start = function(p)
				fn(p)
			end,
			Move = function(p)
				fn(p)
			end,
		})
	end
	local function rel(frame, p)
		local lp = Gui.ToLocal(p - frame.AbsolutePosition)
		local sz = Gui.ToLocal(frame.AbsoluteSize)
		return math.clamp(lp.X / sz.X, 0, 1), math.clamp(lp.Y / sz.Y, 0, 1)
	end
	drag(sqHit, function(p)
		local rx, ry = rel(sq, p)
		s, v = rx, 1 - ry
		push()
	end)
	drag(whlHit, function(p)
		local rx, ry = rel(whl, p)
		local dx, dy = rx - 0.5, ry - 0.5
		h = (math.atan2(dy, dx) / (2 * math.pi)) % 1
		s = math.clamp(math.sqrt(dx * dx + dy * dy) * 2, 0, 1)
		push()
	end)
	drag(hueHit, function(p)
		h = math.min((rel(hueBar, p)), 0.999)
		push()
	end)
	drag(valHit, function(p)
		v = (rel(valBar, p))
		push()
	end)
	if hasAlpha then
		drag(alphaHit, function(p)
			a = 1 - (rel(alphaBar, p))
			push()
		end)
	end
	hex.FocusLost:Connect(function()
		local c = A.Math.FromHex(hex.Text)
		if c then
			h, s, v = c:ToHSV()
			push()
		else
			render()
		end
	end)
	modeBtn.MouseButton1Click:Connect(function()
		if mode == "Square" then
			mode = "Wheel"
			sq.Visible, whl.Visible = false, true
			hueBar.Visible, valBar.Visible = false, true
			mlabel.Text = "Square"
		else
			mode = "Square"
			sq.Visible, whl.Visible = true, false
			hueBar.Visible, valBar.Visible = true, false
			mlabel.Text = "Wheel"
		end
	end)
	for _, c in ipairs(CP.Recent) do
		local sw = UI.New("TextButton", {Size = UDim2.fromOffset(18, 18), BackgroundColor3 = c, BackgroundTransparency = 0}, recent)
		UI.Corner(sw, 5)
		UI.Stroke(sw, 1, Color3.new(1, 1, 1), 0.7)
		sw.MouseButton1Click:Connect(function()
			h, s, v = c:ToHSV()
			push()
		end)
	end
	render()

	current = {
		Close = function()
			if changed then
				local c = cur()
				for i = #CP.Recent, 1, -1 do
					if CP.Recent[i] == c then
						table.remove(CP.Recent, i)
					end
				end
				table.insert(CP.Recent, 1, c)
				while #CP.Recent > 8 do
					table.remove(CP.Recent)
				end
			end
			backdrop:Destroy()
			glass.Holder:Destroy()
		end,
	}
end

local Picker = {}
Picker.__index = Picker

function Picker:_Paint()
	self.Swatch.BackgroundColor3 = self.Value
end

function Picker:SetValue(c, silent)
	if typeof(c) == "table" then
		c = Color3.fromHSV(c[1], c[2], c[3])
	end
	self.Value = c
	self.Hue, self.Sat, self.Vib = c:ToHSV()
	self:_Paint()
	if not silent then
		self:_Emit(c)
	end
end

function Picker:SetValueRGB(c, silent)
	self:SetValue(c, silent)
end

function Picker:SetTransparency(t)
	self.Transparency = t
	self.Changed:Fire(self.Value)
end

function Picker:_Emit(c)
	if self.Callback then
		local ok, err = pcall(self.Callback, c)
		if not ok then
			warn("[AetherUI] color callback error: " .. tostring(err))
		end
	end
	self.Changed:Fire(c)
end

function Picker:OnChanged(fn)
	return self.Changed:Connect(fn)
end

function Picker:GetHex()
	return A.Math.ToHex(self.Value)
end

function Picker:Destroy()
	self.Swatch:Destroy()
end

function CP.New(parent, idx, info)
	local UI = A.UI
	info = info or {}
	local self = setmetatable({}, Picker)
	self.Idx, self.Kind, self.Parent, self.Info = idx, "ColorPicker", parent, info
	self.Value = info.Default or Color3.new(1, 1, 1)
	self.Transparency = info.Transparency
	self.HasAlpha = info.Transparency ~= nil
	self.Hue, self.Sat, self.Vib = self.Value:ToHSV()
	self.Callback = info.Callback
	self.Changed = A.Signal.new()
	self.Title = info.Title
	local host = parent:GetAddonHost(parent.IsCheckbox and 30 or 48)
	local sw = UI.New("TextButton", {Size = UDim2.fromOffset(26, 16), BackgroundColor3 = self.Value, BackgroundTransparency = 0, ZIndex = 5, LayoutOrder = 1}, host)
	UI.Corner(sw, 5)
	local st = UI.Stroke(sw, 1, Color3.new(1, 1, 1), 0.55)
	self.Swatch = sw
	sw.MouseButton1Click:Connect(function()
		CP.Open(sw, self.Value, self.Transparency, self.HasAlpha, function(c, al)
			self.Value = c
			self.Hue, self.Sat, self.Vib = c:ToHSV()
			if self.HasAlpha then
				self.Transparency = al
			end
			self:_Paint()
			self:_Emit(c)
		end, self.Title)
	end)
	if idx ~= nil then
		Library.Options[idx] = self
	end
	return self
end

function A.Base:AddColorPicker(idx, info)
	return CP.New(self, idx, info)
end
end)

-- ===== src/08_elements/11_GradientPalette.lua =====
__mod('src/08_elements/11_GradientPalette.lua', function()
-- Interactive multi-stop gradient editor with draggable stops, click-to-add, right-click-to-remove and presets.
local GP = setmetatable({}, {__index = A.Base})
GP.__index = GP
A.Elements.GradientPalette = GP

function GP.New(container, idx, info)
	local UI, TE, GE, Gui = A.UI, A.ThemeEngine, A.GradientEditor, A.Gui
	info = info or {}
	local self = A.Base.New(container, "GradientPalette", idx, info, A.Row(info.Presets == false and 62 or 86))
	setmetatable(self, GP)
	local def = info.Default
	if typeof(def) == "ColorSequence" then
		self.Stops = GE.FromColorSequence(def)
	elseif type(def) == "table" then
		self.Stops = GE.Clone(def)
	else
		self.Stops = GE.Clone(GE.Presets[1].Stops)
	end
	self.DefaultStops = GE.Clone(self.Stops)
	self.Value = GE.ToColorSequence(self.Stops)
	self.Label = UI.Label(self.Holder, info.Text or "Gradient", "Body", 13, "Colors.Text", {Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, 20)})
	local bar = UI.New("Frame", {Position = UDim2.fromOffset(6, 24), Size = UDim2.new(1, -12, 0, 18), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0}, self.Holder)
	UI.Corner(bar, 6)
	local st = UI.Stroke(bar, 1)
	TE.Bind(st, "Color", "Colors.Stroke")
	self.Grad = UI.New("UIGradient", {Color = self.Value}, bar)
	self.Bar = bar
	local barHit = UI.New("TextButton", {Size = UDim2.fromScale(1, 1), ZIndex = 2}, bar)
	self.Handles = UI.New("Frame", {Position = UDim2.fromOffset(6, 44), Size = UDim2.new(1, -12, 0, 16)}, self.Holder)

	barHit.MouseButton1Click:Connect(function()
		local lp = Gui.ToLocal(A.Input.Pos() - bar.AbsolutePosition).X
		local t = math.clamp(lp / Gui.ToLocal(bar.AbsoluteSize).X, 0.02, 0.98)
		GE.AddStop(self.Stops, t)
		self:_Rebuild()
		self:_Commit()
	end)

	if info.Presets ~= false then
		local row = UI.New("Frame", {Position = UDim2.fromOffset(6, 64), Size = UDim2.new(1, -12, 0, 16)}, self.Holder)
		UI.List(row, 5, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
		for _, p in ipairs(GE.Presets) do
			local b = UI.New("TextButton", {Size = UDim2.fromOffset(34, 14), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0}, row)
			UI.Corner(b, 4)
			UI.New("UIGradient", {Color = GE.ToColorSequence(p.Stops)}, b)
			A.Tooltip.Attach(b, p.Name)
			b.MouseButton1Click:Connect(function()
				self:SetValue(p.Stops)
			end)
		end
	end
	self:_Rebuild()
	self:EnableMenu(self.Label, false)
	return self
end

function GP:_Commit(silent)
	self.Value = A.GradientEditor.ToColorSequence(self.Stops)
	self.Grad.Color = self.Value
	if not silent then
		self:_Emit(self.Value)
	end
end

function GP:_Rebuild()
	local UI, GE, Gui = A.UI, A.GradientEditor, A.Gui
	for _, c in ipairs(self.Handles:GetChildren()) do
		c:Destroy()
	end
	GE.Sort(self.Stops)
	local n = #self.Stops
	for i, stop in ipairs(self.Stops) do
		local hnd = UI.New("TextButton", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(stop.Position, 0, 0, 0), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = stop.Color, BackgroundTransparency = 0, ZIndex = 3}, self.Handles)
		UI.Corner(hnd, "full")
		UI.Stroke(hnd, 2, Color3.new(1, 1, 1), 0)
		local moved = false
		A.Input.Drag(hnd, {
			Start = function()
				moved = false
			end,
			Move = function(p, d)
				if math.abs(d.X) < 3 then
					return
				end
				moved = true
				if i == 1 or i == n then
					return
				end
				local lp = Gui.ToLocal(p.X - self.Handles.AbsolutePosition.X)
				stop.Position = math.clamp(lp / Gui.ToLocal(self.Handles.AbsoluteSize.X), 0.01, 0.99)
				hnd.Position = UDim2.new(stop.Position, 0, 0, 0)
				self:_Commit()
			end,
			End = function()
				if moved then
					self:_Rebuild()
				end
			end,
		})
		hnd.MouseButton1Click:Connect(function()
			if moved then
				return
			end
			A.ColorPicker.Open(hnd, stop.Color, nil, false, function(c)
				stop.Color = c
				hnd.BackgroundColor3 = c
				self:_Commit()
			end, "Stop " .. i)
		end)
		hnd.MouseButton2Click:Connect(function()
			if GE.RemoveStop(self.Stops, i) then
				self:_Rebuild()
				self:_Commit()
			end
		end)
	end
end

function GP:SetValue(v, silent)
	local GE = A.GradientEditor
	if typeof(v) == "ColorSequence" then
		self.Stops = GE.FromColorSequence(v)
	elseif type(v) == "table" then
		self.Stops = GE.Clone(v)
	else
		return
	end
	self:_Rebuild()
	self:_Commit(silent)
end

function GP:GetStops()
	return A.GradientEditor.Clone(self.Stops)
end

function GP:Reset()
	self:SetValue(self.DefaultStops)
end

function GP:_Display()
	local out = {}
	for _, s in ipairs(self.Stops) do
		out[#out + 1] = string.format("%.2f:%s", s.Position, A.Math.ToHex(s.Color))
	end
	return table.concat(out, " ")
end

function A.Mixin:AddGradientPalette(idx, info)
	return GP.New(self, idx, info)
end
end)

-- ===== src/08_elements/12_Paragraph.lua =====
__mod('src/08_elements/12_Paragraph.lua', function()
-- Titled rich-text description card.
local Para = setmetatable({}, {__index = A.Base})
Para.__index = Para
A.Elements.Paragraph = Para

function A.Mixin:AddParagraph(a, b)
	local UI = A.UI
	local info = type(a) == "table" and a or {Title = a, Text = b}
	local el = A.Base.New(self, "Paragraph", info.Idx, {Visible = info.Visible}, 0)
	setmetatable(el, Para)
	local card = UI.Surface(el.Holder, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y}, "Colors.Surface2", "Transparency.Surface2", 9)
	UI.Padding(card, 12, 10, 12, 10)
	UI.List(card, 4)
	el.TitleLabel = UI.Label(card, info.Title or "", "Bold", 13, "Colors.Text", {Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 1})
	el.TextLabel = UI.Label(card, info.Text or "", "Small", 12, "Colors.SubText", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		RichText = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextTruncate = Enum.TextTruncate.None,
		LayoutOrder = 2,
	})
	el.TitleLabel.Visible = (info.Title or "") ~= ""
	function el:SetTitle(t)
		self.TitleLabel.Text = t
		self.TitleLabel.Visible = t ~= ""
	end
	function el:SetText(t)
		self.TextLabel.Text = t
	end
	return el
end
end)

-- ===== src/08_elements/13_ViewportPreview.lua =====
__mod('src/08_elements/13_ViewportPreview.lua', function()
-- Optional 3D ViewportFrame preview card (characters / items) with auto-rotate and drag-to-spin.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local VP = setmetatable({}, {__index = A.Base})
VP.__index = VP
A.Elements.ViewportPreview = VP

function VP.New(container, idx, info)
	local UI, TE = A.UI, A.ThemeEngine
	info = info or {}
	local self = A.Base.New(container, "ViewportPreview", idx, info, info.Height or 150)
	setmetatable(self, VP)
	local card = UI.Surface(self.Holder, {Size = UDim2.fromScale(1, 1)}, "Colors.Surface2", "Transparency.Surface2", 10)
	local vf = UI.New("ViewportFrame", {Size = UDim2.fromScale(1, 1), Ambient = Color3.fromRGB(150, 150, 160), LightColor = Color3.fromRGB(255, 255, 255), ZIndex = 2}, card)
	UI.Corner(vf, 10)
	local cam = Instance.new("Camera")
	cam.FieldOfView = info.Fov or 40
	vf.CurrentCamera = cam
	cam.Parent = vf
	self.Viewport, self.Camera = vf, cam
	self.Angle = 0
	self.AutoRotate = info.AutoRotate ~= false
	self.Empty = UI.Label(card, "No preview", "Small", 12, "Colors.SubText", {TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 1})
	A.Input.Drag(vf, {
		Move = function(_, d)
			self.Angle = self._startAngle + d.X * 0.012
		end,
		Start = function()
			self._startAngle = self.Angle
			self.Dragging = true
		end,
		End = function()
			self.Dragging = false
		end,
	})
	self.Maid:Give(RunService.Heartbeat:Connect(function(dt)
		if not self.Model or not vf.Visible or vf.AbsoluteSize.X <= 0 then
			return
		end
		if self.AutoRotate and not self.Dragging then
			self.Angle = self.Angle + dt * 0.8
		end
		local c = self.Center
		cam.CFrame = CFrame.lookAt(c + CFrame.Angles(0, self.Angle, 0):VectorToWorldSpace(Vector3.new(0, self.Radius * 0.15, self.Dist)), c)
	end))
	self:SetObject(info.Object)
	return self
end

function VP:SetObject(obj)
	if self.Model then
		self.Model:Destroy()
		self.Model = nil
	end
	if obj == "LocalPlayer" then
		local ch = Players.LocalPlayer and Players.LocalPlayer.Character
		obj = ch
	end
	if typeof(obj) ~= "Instance" then
		self.Empty.Visible = true
		return
	end
	local old = obj.Archivable
	obj.Archivable = true
	local ok, clone = pcall(function()
		return obj:Clone()
	end)
	obj.Archivable = old
	if not ok or not clone then
		self.Empty.Visible = true
		return
	end
	for _, d in ipairs(clone:GetDescendants()) do
		if d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	clone.Parent = self.Viewport
	self.Model = clone
	local cf, size
	if clone:IsA("Model") then
		cf, size = clone:GetBoundingBox()
	elseif clone:IsA("BasePart") then
		cf, size = clone.CFrame, clone.Size
	else
		self.Empty.Visible = true
		return
	end
	self.Center = cf.Position
	self.Radius = size.Magnitude / 2
	self.Dist = self.Radius / math.tan(math.rad(self.Camera.FieldOfView / 2)) * 0.9
	self.Empty.Visible = false
end

function A.Mixin:AddViewportPreview(idx, info)
	return VP.New(self, idx, info)
end
end)

-- ===== src/09_satellites/01_SatelliteManager.lua =====
__mod('src/09_satellites/01_SatelliteManager.lua', function()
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
end)

-- ===== src/09_satellites/02_SessionPod.lua =====
__mod('src/09_satellites/02_SessionPod.lua', function()
-- Live session timer, local time and executor / game info.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

A.Satellites.Register("Session", {
	Title = "Session",
	Size = Vector2.new(200, 100),
	Interval = 0.5,
	Dock = "Right",
	Build = function(content, pod)
		pod.Start = os.clock()
		pod.R1 = A.Satellites.Row(content, 1)
		pod.R2 = A.Satellites.Row(content, 2)
		pod.R3 = A.Satellites.Row(content, 3, "Small")
		pod.R4 = A.Satellites.Row(content, 4, "Small")
		pod.R3.Text = A.Env.Executor
		pod.R4.Text = game.Name
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(game.PlaceId)
			end)
			if ok and info and info.Name and pod.R4.Parent then
				pod.R4.Text = info.Name
			end
		end)
	end,
	Update = function(pod)
		local t = math.floor(os.clock() - pod.Start)
		pod.R1.Text = string.format("Session  %02d:%02d:%02d", math.floor(t / 3600), math.floor(t / 60) % 60, t % 60)
		pod.R2.Text = "Time     " .. os.date("%H:%M:%S") .. "  (" .. #Players:GetPlayers() .. "p)"
	end,
})
end)

-- ===== src/09_satellites/03_PerformancePod.lua =====
__mod('src/09_satellites/03_PerformancePod.lua', function()
-- Real-time FPS and ping with a sparkline history.
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local BARS = 40

A.Satellites.Register("Performance", {
	Title = "Performance",
	Size = Vector2.new(220, 96),
	Interval = 0.1,
	Dock = "Right",
	Build = function(content, pod)
		local UI = A.UI
		pod.Fps, pod.Hist = 60, {}
		pod.R1 = A.Satellites.Row(content, 1)
		pod.Maid:Give(RunService.RenderStepped:Connect(function(dt)
			pod.Fps = pod.Fps + (1 / math.max(dt, 1e-3) - pod.Fps) * 0.1
		end))
		local spark = UI.New("Frame", {Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 36)}, content)
		pod.Bars = {}
		local w = 200 / BARS
		for i = 1, BARS do
			local b = UI.New("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, (i - 1) * w, 1, 0), Size = UDim2.fromOffset(w - 1, 2), BackgroundTransparency = 0.15}, spark)
			A.ThemeEngine.Bind(b, "BackgroundColor3", "Colors.Accent")
			pod.Bars[i] = b
			pod.Hist[i] = 0
		end
	end,
	Update = function(pod)
		local ping = 0
		pcall(function()
			ping = Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
		end)
		table.remove(pod.Hist, 1)
		table.insert(pod.Hist, pod.Fps)
		pod.R1.Text = string.format("FPS %3d   Ping %3d ms", math.floor(pod.Fps + 0.5), math.floor(ping + 0.5))
		for i, b in ipairs(pod.Bars) do
			local h = math.clamp(pod.Hist[i] / 144, 0.04, 1)
			b.Size = UDim2.new(0, b.Size.X.Offset, h, 0)
		end
	end,
})
end)

-- ===== src/09_satellites/04_RadarPod.lua =====
__mod('src/09_satellites/04_RadarPod.lua', function()
-- 2D mini radar of nearby players, oriented to the camera look vector.
local Players = game:GetService("Players")

local R = 58

A.Satellites.Register("Radar", {
	Title = "Radar",
	Size = Vector2.new(150, 168),
	Interval = 0.05,
	Dock = "Left",
	Range = 200,
	Build = function(content, pod)
		local UI, TE = A.UI, A.ThemeEngine
		pod.Dots = {}
		local disc = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(R * 2, R * 2), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.6}, content)
		UI.Corner(disc, "full")
		local st = UI.Stroke(disc, 1.5)
		TE.Bind(st, "Color", "Colors.Accent")
		local ring = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.5)}, disc)
		UI.Corner(ring, "full")
		local rs = UI.Stroke(ring, 1, Color3.new(1, 1, 1), 0.8)
		local me = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(6, 6), BackgroundTransparency = 0, ZIndex = 3}, disc)
		UI.Corner(me, "full")
		TE.Bind(me, "BackgroundColor3", "Colors.Success")
		pod.Disc = disc
		local cap = A.Satellites.Row(content, 1, "Small")
		cap.Position = UDim2.new(0, 0, 1, -16)
		cap.TextXAlignment = Enum.TextXAlignment.Center
		pod.Caption = cap
	end,
	Update = function(pod)
		local UI, TE = A.UI, A.ThemeEngine
		local lp = Players.LocalPlayer
		local cam = workspace.CurrentCamera
		local root = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		local used = 0
		if root and cam then
			local range = pod.Def.Range
			local fwd = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
			local right = Vector3.new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z)
			if fwd.Magnitude > 0.01 and right.Magnitude > 0.01 then
				fwd, right = fwd.Unit, right.Unit
				for _, p in ipairs(Players:GetPlayers()) do
					local r = p ~= lp and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
					if r then
						local d = r.Position - root.Position
						local x, y = d:Dot(right) / range, d:Dot(fwd) / range
						local m = math.sqrt(x * x + y * y)
						if m > 1 then
							x, y = x / m, y / m
						end
						used = used + 1
						local dot = pod.Dots[used]
						if not dot then
							dot = UI.New("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(5, 5), BackgroundTransparency = 0, ZIndex = 2}, pod.Disc)
							UI.Corner(dot, "full")
							TE.Bind(dot, "BackgroundColor3", "Colors.Danger")
							pod.Dots[used] = dot
						end
						dot.Visible = true
						dot.Position = UDim2.new(0.5, x * (R - 3), 0.5, -y * (R - 3))
					end
				end
			end
		end
		for i = used + 1, #pod.Dots do
			pod.Dots[i].Visible = false
		end
		pod.Caption.Text = used .. " nearby  |  " .. pod.Def.Range .. " studs"
	end,
})
end)

-- ===== src/09_satellites/05_CoordinatesPod.lua =====
__mod('src/09_satellites/05_CoordinatesPod.lua', function()
-- Live X / Y / Z position with a copy-CFrame button.
local Players = game:GetService("Players")

A.Satellites.Register("Coordinates", {
	Title = "Coordinates",
	Size = Vector2.new(210, 118),
	Interval = 0.1,
	Dock = "Left",
	Build = function(content, pod)
		local UI = A.UI
		pod.R1 = A.Satellites.Row(content, 1)
		pod.R2 = A.Satellites.Row(content, 2)
		pod.R3 = A.Satellites.Row(content, 3)
		local btn = UI.New("TextButton", {Position = UDim2.new(0, 0, 1, -28), Size = UDim2.new(1, 0, 0, 26)}, content)
		local bg = UI.Surface(btn, {Size = UDim2.fromScale(1, 1), ZIndex = 1}, "Colors.Surface2", "Transparency.Surface2", 7)
		UI.Label(bg, "Copy CFrame", "Body", 12, "Colors.Text", {TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2})
		A.Ripple.Attach(btn, {Radius = 7})
		btn.MouseButton1Click:Connect(function()
			local lp = Players.LocalPlayer
			local root = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
			if root then
				A.Env.SetClipboard("CFrame.new(" .. tostring(root.CFrame) .. ")")
				Library:Notify({Title = "Copied", Description = "CFrame copied to clipboard", Time = 2, Type = "Success"})
			end
		end)
	end,
	Update = function(pod)
		local lp = Players.LocalPlayer
		local root = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local p = root.Position
			pod.R1.Text = string.format("X  %9.2f", p.X)
			pod.R2.Text = string.format("Y  %9.2f", p.Y)
			pod.R3.Text = string.format("Z  %9.2f", p.Z)
		else
			pod.R1.Text, pod.R2.Text, pod.R3.Text = "X  -", "Y  -", "Z  -"
		end
	end,
})
end)

-- ===== src/09_satellites/06_KeybindListPod.lua =====
__mod('src/09_satellites/06_KeybindListPod.lua', function()
-- Live list of registered key pickers; active binds are highlighted.
A.Satellites.Register("Keybinds", {
	Title = "Keybinds",
	Size = Vector2.new(190, 50),
	Interval = 0.1,
	Dock = "Left",
	Build = function(content, pod)
		pod.Rows = {}
		pod.Count = -1
	end,
	Update = function(pod)
		local UI, TE = A.UI, A.ThemeEngine
		local list = {}
		for _, kp in ipairs(A.KeyPickers) do
			if not kp.NoUI and kp.Value ~= "None" then
				list[#list + 1] = kp
			end
		end
		if #list ~= pod.Count then
			for _, r in ipairs(pod.Rows) do
				r:Destroy()
			end
			pod.Rows = {}
			for i = 1, #list do
				local r = A.Satellites.Row(pod.Content, i)
				r.RichText = true
				pod.Rows[i] = r
			end
			pod.Count = #list
			pod:Resize(190, 34 + math.max(#list, 1) * 16)
		end
		for i, kp in ipairs(list) do
			local on = kp:GetState()
			local col = on and TE.Get("Colors.Accent") or TE.Get("Colors.SubText")
			pod.Rows[i].TextColor3 = col
			pod.Rows[i].Text = string.format("[%s] %s (%s)", kp.Value, kp.Text, kp.Mode)
		end
	end,
})
end)

-- ===== src/09_satellites/07_PinnedControlPod.lua =====
__mod('src/09_satellites/07_PinnedControlPod.lua', function()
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
end)

-- ===== src/09_satellites/08_ServerPod.lua =====
__mod('src/09_satellites/08_ServerPod.lua', function()
-- Server capacity, job id and uptime.
local Players = game:GetService("Players")

A.Satellites.Register("Server", {
	Title = "Server",
	Size = Vector2.new(210, 88),
	Interval = 1,
	Dock = "Right",
	Build = function(content, pod)
		pod.R1 = A.Satellites.Row(content, 1)
		pod.R2 = A.Satellites.Row(content, 2, "Small")
		pod.R3 = A.Satellites.Row(content, 3, "Small")
		local bar = A.UI.New("Frame", {Position = UDim2.new(0, 0, 0, 52), Size = UDim2.new(1, 0, 0, 4), BackgroundTransparency = 0}, content)
		A.UI.Corner(bar, "full")
		A.ThemeEngine.Bind(bar, "BackgroundColor3", "Colors.Surface2")
		pod.Fill = A.UI.New("Frame", {Size = UDim2.fromScale(0, 1), BackgroundTransparency = 0}, bar)
		A.UI.Corner(pod.Fill, "full")
		A.ThemeEngine.Bind(pod.Fill, "BackgroundColor3", "Colors.Accent")
	end,
	Update = function(pod)
		local n, max = #Players:GetPlayers(), Players.MaxPlayers
		pod.R1.Text = string.format("Players  %d / %d", n, max)
		pod.R2.Text = "Job  " .. string.sub(game.JobId ~= "" and game.JobId or "studio", 1, 18)
		local t = math.floor(workspace.DistributedGameTime)
		pod.R3.Text = string.format("Uptime  %02d:%02d:%02d", math.floor(t / 3600), math.floor(t / 60) % 60, t % 60)
		pod.Fill.Size = UDim2.fromScale(math.clamp(n / math.max(max, 1), 0, 1), 1)
	end,
})
end)

-- ===== src/10_overlays/01_Tooltip.lua =====
__mod('src/10_overlays/01_Tooltip.lua', function()
-- Cursor-following glass tooltip with smart screen-edge clamping.
local UIS = game:GetService("UserInputService")

local TT = {}
A.Tooltip = TT

local glass, label
local token = 0
local shown = false

local function ensure()
	if glass then
		return
	end
	local UI, Gui = A.UI, A.Gui
	glass = A.NineSlice.Create(Gui.Layer("Popups"), {Name = "Tooltip", Size = UDim2.new(0, 0, 0, 0), Radius = 8, Shadow = false, ZIndex = 60, Specular = false})
	glass.Holder.AutomaticSize = Enum.AutomaticSize.XY
	glass.Body.Size = UDim2.new(0, 0, 0, 0)
	glass.Body.AutomaticSize = Enum.AutomaticSize.XY
	glass.Holder.Visible = false
	UI.Padding(glass.Body, 9, 6, 9, 6)
	label = UI.Label(glass.Body, "", "Body", 12, "Colors.Text", {
		Size = UDim2.new(0, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		ZIndex = 3,
	})
	UI.New("UISizeConstraint", {MaxSize = Vector2.new(260, math.huge)}, label)
end

local function place()
	if not glass then
		return
	end
	local Gui = A.Gui
	local m = Gui.ToLocal(UIS:GetMouseLocation())
	local sz = Gui.ToLocal(glass.Holder.AbsoluteSize)
	local vp = Gui.ViewportSize()
	local x, y = m.X + 14, m.Y + 18
	if x + sz.X > vp.X - 6 then
		x = m.X - sz.X - 10
	end
	if y + sz.Y > vp.Y - 6 then
		y = m.Y - sz.Y - 12
	end
	glass.Holder.Position = UDim2.fromOffset(math.max(x, 4), math.max(y, 4))
end

function TT.Hide()
	token = token + 1
	shown = false
	if glass then
		glass.Holder.Visible = false
	end
end

local stores = setmetatable({}, {__mode = "k"})

function TT.Attach(obj, text)
	if stores[obj] then
		stores[obj].text = text
		return
	end
	local store = {text = text}
	stores[obj] = store
	obj.MouseEnter:Connect(function()
		token = token + 1
		local mine = token
		task.delay(0.35, function()
			if mine ~= token or Library.Unloaded then
				return
			end
			local t = store.text
			if type(t) == "function" then
				t = t()
			end
			if not t or t == "" then
				return
			end
			ensure()
			label.Text = tostring(t)
			glass.Holder.Visible = true
			shown = true
			task.defer(place)
		end)
	end)
	obj.MouseMoved:Connect(function()
		if shown then
			place()
		end
	end)
	obj.MouseLeave:Connect(TT.Hide)
	obj.Destroying:Connect(function()
		if shown then
			TT.Hide()
		end
	end)
end

function TT.Set(obj, text)
	TT.Attach(obj, text)
end

function Library:AddToolTip(text, obj)
	TT.Attach(obj, text)
end
end)

-- ===== src/10_overlays/02_Notification.lua =====
__mod('src/10_overlays/02_Notification.lua', function()
-- Spring-stacked toast notifications with progress bar, type icons and 4-corner positioning.
local Debris = game:GetService("Debris")

local N = {Lists = {TopLeft = {}, TopRight = {}, BottomLeft = {}, BottomRight = {}}, Corner = "TopRight"}
A.Notification = N

local TYPES = {
	Info = {"Info", "Colors.Accent"},
	Success = {"Check", "Colors.Success"},
	Warning = {"Alert", "Colors.Warning"},
	Error = {"X", "Colors.Danger"},
}

local WIDTH, GAP, MARGIN = 290, 8, 14

local function relayout(corner)
	local list = N.Lists[corner]
	local bottom = string.find(corner, "Bottom") ~= nil
	local y = MARGIN
	for i = #list, 1, -1 do
		local it = list[i]
		it.TargetY = y
		it.YSpring:SetTarget(y)
		y = y + A.Gui.ToLocal(it.Holder.AbsoluteSize).Y + GAP
	end
end

function Library:SetNotifySide(side)
	N.Corner = (side == "Left") and "TopLeft" or "TopRight"
end

function Library:SetNotifyCorner(corner)
	if N.Lists[corner] then
		N.Corner = corner
	end
end

function Library:Notify(a, b, c)
	if Library.Unloaded then
		return nil
	end
	local UI, TE, Gui, Spring = A.UI, A.ThemeEngine, A.Gui, A.Spring
	local o = type(a) == "table" and a or {Description = tostring(a), Time = b, SoundId = c}
	local typ = TYPES[o.Type or "Info"] or TYPES.Info
	local duration = type(o.Time) == "number" and o.Time or 4
	local corner = o.Position or N.Corner
	if not N.Lists[corner] then
		corner = "TopRight"
	end
	local right = string.find(corner, "Right") ~= nil
	local bottom = string.find(corner, "Bottom") ~= nil
	local glass = A.NineSlice.Create(Gui.Layer("Toasts"), {
		Name = "Toast",
		Size = UDim2.new(0, WIDTH, 0, 0),
		Auto = true,
		Radius = 12,
		AnchorPoint = Vector2.new(right and 1 or 0, bottom and 1 or 0),
	})
	local holder, body = glass.Holder, glass.Body
	local it = {Holder = holder, Corner = corner, TargetY = MARGIN}
	UI.Padding(body, 14, 11, 14, 13)
	UI.List(body, 3)
	local head = UI.New("Frame", {Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 1}, body)
	local x = 0
	local icon = A.Icons.Create(head, typ[1], 16, typ[2], {Position = UDim2.fromOffset(0, 1)})
	if icon then
		x = 24
	end
	UI.Label(head, o.Title or "Notification", "Bold", 13, "Colors.Text", {Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -x, 1, 0)})
	if o.Description and o.Description ~= "" then
		UI.Label(body, o.Description, "Small", 12, "Colors.SubText", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.None,
			TextYAlignment = Enum.TextYAlignment.Top,
			LayoutOrder = 2,
		})
	end
	local bar = UI.New("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -3), Size = UDim2.new(1, -20, 0, 2), BackgroundTransparency = 0.2, ZIndex = 5}, body)
	UI.Corner(bar, "full")
	TE.Bind(bar, "BackgroundColor3", typ[2])
	UI.New("UIPadding", {}, bar)

	it.YSpring = Spring.new(-120, 9, 0.8)
	it.XSpring = Spring.new(WIDTH + 40, 10, 0.85)
	local function pos()
		local ox = right and (-MARGIN + it.XSpring.Value) or (MARGIN - it.XSpring.Value)
		local oy = it.YSpring.Value
		holder.Position = UDim2.new(right and 1 or 0, ox, bottom and 1 or 0, bottom and -oy or oy)
	end
	it.YSpring:OnStep(pos)
	it.XSpring:OnStep(pos)
	pos()

	local list = N.Lists[corner]
	table.insert(list, it)
	it.YSpring:Snap(-holder.AbsoluteSize.Y - 40)
	it.XSpring:SetTarget(0)
	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		relayout(corner)
	end)
	relayout(corner)
	A.Sound.Play("Chime")

	local closing = false
	function it.Destroy()
		if closing then
			return
		end
		closing = true
		local i = table.find(list, it)
		if i then
			table.remove(list, i)
		end
		it.XSpring:SetTarget(WIDTH + 40)
		it.XSpring:OnSleep(function()
			holder:Destroy()
		end)
		relayout(corner)
		Debris:AddItem(holder, 1.5)
	end
	local hit = UI.New("TextButton", {Size = UDim2.fromScale(1, 1), ZIndex = 10}, body)
	hit.MouseButton1Click:Connect(it.Destroy)
	bar.Size = UDim2.new(1, -20, 0, 2)
	A.Tween.To(bar, duration, {Size = UDim2.new(0, 0, 0, 2)}, Enum.EasingStyle.Linear, Enum.EasingDirection.In)
	task.delay(duration, it.Destroy)
	return it
end
end)

-- ===== src/10_overlays/03_Dialog.lua =====
__mod('src/10_overlays/03_Dialog.lua', function()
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
end)

-- ===== src/10_overlays/04_ContextMenu.lua =====
__mod('src/10_overlays/04_ContextMenu.lua', function()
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
end)

-- ===== src/11_api/01_Compat.lua =====
__mod('src/11_api/01_Compat.lua', function()
-- FishyUI / Obsidian compatibility layer: extra Library, Window and Tab calls plus naming aliases.
function Library:Toggle(v)
	local w = Library.Window
	if not w then
		return
	end
	if v == nil then
		w:Toggle()
	else
		w:SetVisible(v)
	end
end

function Library:SetAccentGradient(seq)
	if typeof(seq) ~= "ColorSequence" then
		return
	end
	local kp = seq.Keypoints
	A.ThemeEngine.Customize("Colors.Accent", kp[1].Value)
	A.ThemeEngine.Customize("Colors.Accent2", kp[#kp].Value)
end

local SCHEME_MAP = {
	AccentColor = "Colors.Accent",
	BackgroundColor = "Colors.Background",
	MainColor = "Colors.Surface",
	OutlineColor = "Colors.Stroke",
	FontColor = "Colors.Text",
	Red = "Colors.Danger",
}

function Library:ApplyScheme(t)
	for k, v in pairs(t or {}) do
		if SCHEME_MAP[k] and typeof(v) == "Color3" then
			A.ThemeEngine.Customize(SCHEME_MAP[k], v)
		end
	end
end

function Library:GetScheme()
	return Library.Scheme
end

Library.Language = "en"
Library.LanguageChanged = A.Signal.new()

function Library:SetLanguage(code)
	Library.Language = code
	Library.LanguageChanged:Fire(code)
end

function Library:SetFontFamily(name)
	return A.FontManager.SetFamily(name)
end

function Library:SetSoundEnabled(v)
	A.Sound.Mute(not v)
end

function Library:SetSoundVolume(v)
	A.Sound.SetVolume(v)
end

function Library:SetCursor(style)
	return A.Cursor.Set(style)
end

function Library:FactoryReset()
	A.ThemeEngine.Set("ObsidianGlass")
	A.FontManager.SetFamily("Gotham")
	A.FontManager.SetScale(1)
	A.Sound.Enabled = true
	A.Sound.SetVolume(0.5)
	A.Cursor.Set("DefaultGlass")
	A.Cursor.SetEnabled(true)
	A.Blur.SetEnabled(true)
	Library:SetDPIScale(1)
	A.Density = 1
end

local Window, Tab = A.Window, A.Tab

function Window:SetCornerRadius(r)
	self.Radius = r
	local function fix(frame, rad)
		local c = frame and frame:FindFirstChildOfClass("UICorner")
		if c then
			c.CornerRadius = UDim.new(0, math.max(rad, 0))
		end
	end
	fix(self.Body, r)
	fix(self.Body:FindFirstChild("Specular"), r)
	fix(self.Body:FindFirstChild("Sheen"), r)
	fix(self.Body:FindFirstChild("Inner"), r - 1)
	for i = 1, 4 do
		fix(self.Holder:FindFirstChild("Shadow" .. i), r + i * 4)
	end
end

function Window:SetAlwaysOnTop(v)
	self.Holder.ZIndex = v and 20 or 1
end

function Window:GetTabOrder()
	local out = {}
	for i, t in ipairs(self.TabList) do
		out[i] = t.Name
	end
	return out
end

function Window:SetTabOrder(names)
	local new = {}
	for _, n in ipairs(names) do
		local t = self.Tabs[n]
		if t then
			table.insert(new, t)
		end
	end
	for _, t in ipairs(self.TabList) do
		if not table.find(new, t) then
			table.insert(new, t)
		end
	end
	self.TabList = new
	self.Sidebar:_Relayout()
	self.TabOrderChanged:Fire()
end

function Tab:SelectSection(name)
	for _, g in ipairs(self.Groupboxes) do
		if g.Name == name then
			self.Window:SelectTab(self)
			task.defer(function()
				local y = g.Holder.AbsolutePosition.Y - self.Scroll.AbsolutePosition.Y + self.Scroll.CanvasPosition.Y - 8
				A.Tween.To(self.Scroll, 0.4, {CanvasPosition = Vector2.new(0, math.max(y, 0))})
			end)
			return true
		end
	end
	return false
end

function A.Mixin:AddPalette(idx, info)
	return A.Mixin.AddGradientPalette(self, idx, info)
end
end)

return Library
end)()
Library.Addons.ThemeManager = (function()
-- AetherUI ThemeManager: live theme picker, colour/material customisation, custom theme persistence.
-- Usage: local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
--        ThemeManager:SetLibrary(Library); ThemeManager:SetFolder("MyHub"); ThemeManager:ApplyToTab(tab)
local HttpService = game:GetService("HttpService")

local ThemeManager = {Library = nil, A = nil, Folder = "AetherUI", Ready = false}

ThemeManager.ColorKeys = {"Accent", "Accent2", "Background", "Surface", "Surface2", "Stroke", "Text", "SubText"}
ThemeManager.Indexes = {
	"ThemeManager_Theme", "ThemeManager_Font", "ThemeManager_FontScale", "ThemeManager_Cursor", "ThemeManager_Blur",
	"ThemeManager_Sounds", "ThemeManager_WindowAlpha", "ThemeManager_SurfaceAlpha", "ThemeManager_BlurSize",
	"ThemeManager_Glow", "ThemeManager_Specular", "ThemeManager_CustomName", "ThemeManager_CustomList",
	"ThemeManager_CursorOn",
}
for _, k in ipairs(ThemeManager.ColorKeys) do
	table.insert(ThemeManager.Indexes, "ThemeManager_" .. k)
end

function ThemeManager:SetLibrary(lib)
	self.Library = lib
	self.A = lib.Internal
end

function ThemeManager:_dir()
	return self.Folder .. "/themes"
end

function ThemeManager:SetFolder(folder)
	self.Folder = folder
	local Env = self.A.Env
	Env.MakeFolder(folder)
	Env.MakeFolder(folder .. "/themes")
	self.Ready = true
end

function ThemeManager:_ensure()
	if not self.Ready then
		self:SetFolder(self.Folder)
	end
end

local function toHex(c)
	return string.format("%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

function ThemeManager:Serialize()
	local cur = self.A.ThemeEngine.Export()
	local colors = {}
	for k, v in pairs(cur.Colors) do
		colors[k] = toHex(v)
	end
	return HttpService:JSONEncode({
		Base = cur.Name,
		Colors = colors,
		Transparency = cur.Transparency,
		Specular = cur.Specular,
		Blur = cur.Blur,
		Glow = cur.Glow,
		Radius = cur.Radius,
		Font = self.A.FontManager.Family,
		FontScale = self.A.FontManager.Scale,
	})
end

function ThemeManager:Save(name)
	if not name or name == "" then
		return false, "Enter a theme name"
	end
	self:_ensure()
	self.A.Env.WriteFile(self:_dir() .. "/" .. name .. ".json", self:Serialize())
	return true
end

function ThemeManager:Load(name)
	self:_ensure()
	local A = self.A
	local TE = A.ThemeEngine
	if TE.Themes[name] then
		TE.Set(name)
		return true
	end
	local raw = A.Env.ReadFile(self:_dir() .. "/" .. name .. ".json")
	if not raw then
		return false, "Theme file not found"
	end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not ok or type(data) ~= "table" then
		return false, "Theme file is corrupt"
	end
	local base = TE.Themes[data.Base] or TE.Themes[TE.Order[1]]
	local def = {Name = name, Description = "Custom theme", Dark = base.Dark, Colors = {}, Transparency = {}, Specular = {}}
	for k, v in pairs(base.Colors) do
		def.Colors[k] = v
	end
	for k, hex in pairs(data.Colors or {}) do
		def.Colors[k] = Color3.fromHex(hex)
	end
	for k, v in pairs(base.Transparency) do
		def.Transparency[k] = (data.Transparency or {})[k] or v
	end
	for k, v in pairs(base.Specular) do
		def.Specular[k] = (data.Specular or {})[k] or v
	end
	def.Blur = data.Blur or base.Blur
	def.Glow = data.Glow or base.Glow
	def.Radius = data.Radius or base.Radius
	def.Font = data.Font or base.Font
	TE.Register(def)
	TE.Set(name)
	if data.FontScale then
		A.FontManager.SetScale(data.FontScale)
	end
	return true
end

function ThemeManager:Delete(name)
	self:_ensure()
	self.A.Env.DeleteFile(self:_dir() .. "/" .. name .. ".json")
end

function ThemeManager:List()
	self:_ensure()
	local out = {}
	for _, path in ipairs(self.A.Env.ListFiles(self:_dir())) do
		local n = string.match(path, "([^/\\]+)%.json$")
		if n then
			out[#out + 1] = n
		end
	end
	table.sort(out)
	return out
end

function ThemeManager:SetDefault(name)
	self:_ensure()
	self.A.Env.WriteFile(self:_dir() .. "/default.txt", name)
end

function ThemeManager:LoadDefault()
	self:_ensure()
	local name = self.A.Env.ReadFile(self:_dir() .. "/default.txt")
	if name and name ~= "" then
		return self:Load(name)
	end
	return false
end

function ThemeManager:_sync()
	local TE, Opt = self.A.ThemeEngine, self.Library.Options
	for _, k in ipairs(self.ColorKeys) do
		local o = Opt["ThemeManager_" .. k]
		if o then
			o:SetValue(TE.Get("Colors." .. k), true)
		end
	end
	local function set(idx, v)
		if Opt[idx] then
			Opt[idx]:SetValue(v, true)
		end
	end
	set("ThemeManager_WindowAlpha", TE.Get("Transparency.Window"))
	set("ThemeManager_SurfaceAlpha", TE.Get("Transparency.Surface"))
	set("ThemeManager_BlurSize", TE.Get("Blur"))
	set("ThemeManager_Glow", TE.Get("Glow"))
	set("ThemeManager_Specular", TE.Get("Specular.Strength"))
	set("ThemeManager_Font", self.A.FontManager.Family)
end

function ThemeManager:ApplyToGroupbox(left, right)
	assert(self.Library, "ThemeManager: call :SetLibrary(Library) first")
	self:_ensure()
	local A, Lib = self.A, self.Library
	local TE = A.ThemeEngine
	right = right or left

	left:AddDropdown("ThemeManager_Theme", {
		Text = "Theme",
		Values = TE.Order,
		Default = TE.Current and TE.Current.Name or "ObsidianGlass",
		Callback = function(v)
			if v and TE.Themes[v] then
				TE.Set(v)
				self:_sync()
			end
		end,
	})
	left:AddDivider("Colours")
	for _, k in ipairs(self.ColorKeys) do
		left:AddLabel(k):AddColorPicker("ThemeManager_" .. k, {
			Default = TE.Get("Colors." .. k),
			Callback = function(c)
				TE.Customize("Colors." .. k, c)
			end,
		})
	end
	left:AddDivider("Material")
	left:AddSlider("ThemeManager_WindowAlpha", {Text = "Window transparency", Min = 0, Max = 1, Default = TE.Get("Transparency.Window"), Rounding = 2, Callback = function(v)
		TE.Customize("Transparency.Window", v)
	end})
	left:AddSlider("ThemeManager_SurfaceAlpha", {Text = "Surface transparency", Min = 0, Max = 1, Default = TE.Get("Transparency.Surface"), Rounding = 2, Callback = function(v)
		TE.Customize("Transparency.Surface", v)
		TE.Customize("Transparency.Surface2", math.min(v + 0.1, 1))
	end})
	left:AddSlider("ThemeManager_BlurSize", {Text = "Background blur", Min = 0, Max = 30, Default = TE.Get("Blur"), Rounding = 0, Callback = function(v)
		TE.Customize("Blur", v)
		A.Blur.Configure(v)
	end})
	left:AddSlider("ThemeManager_Glow", {Text = "Glow", Min = 0, Max = 1.5, Default = TE.Get("Glow"), Rounding = 2, Callback = function(v)
		TE.Customize("Glow", v)
	end})
	left:AddSlider("ThemeManager_Specular", {Text = "Specular rim", Min = 0, Max = 1, Default = TE.Get("Specular.Strength"), Rounding = 2, Callback = function(v)
		TE.Customize("Specular.Strength", v)
	end})
	left:AddDivider("Interface")
	left:AddDropdown("ThemeManager_Font", {Text = "Font", Values = A.FontManager.Order, Default = A.FontManager.Family, Callback = function(v)
		if v then
			A.FontManager.SetFamily(v)
		end
	end})
	left:AddSlider("ThemeManager_FontScale", {Text = "Font scale", Min = 0.8, Max = 1.3, Default = A.FontManager.Scale, Rounding = 2, Callback = function(v)
		A.FontManager.SetScale(v)
	end})
	left:AddDropdown("ThemeManager_Cursor", {Text = "Cursor", Values = A.Cursor.Order, Default = A.Cursor.Current or "DefaultGlass", Callback = function(v)
		if v then
			A.Cursor.Set(v)
		end
	end})
	left:AddToggle("ThemeManager_CursorOn", {Text = "Custom cursor", Default = A.Cursor.Enabled, Callback = function(v)
		A.Cursor.SetEnabled(v)
	end})
	left:AddToggle("ThemeManager_Blur", {Text = "Background blur", Default = A.Blur.Enabled, Callback = function(v)
		A.Blur.SetEnabled(v)
	end})
	left:AddToggle("ThemeManager_Sounds", {Text = "UI sounds", Default = A.Sound.Enabled, Callback = function(v)
		A.Sound.Mute(not v)
	end})

	-- custom themes
	right:AddDivider("Custom themes")
	right:AddInput("ThemeManager_CustomName", {Text = "Theme name", Placeholder = "My theme"})
	right:AddDropdown("ThemeManager_CustomList", {Text = "Saved themes", Values = self:List(), AllowNull = true})
	local function selected()
		return Lib.Options.ThemeManager_CustomList.Value
	end
	right:AddButton({Text = "Save current as new", Func = function()
		local name = Lib.Options.ThemeManager_CustomName.Value
		local ok, err = self:Save(name)
		if ok then
			Lib.Options.ThemeManager_CustomList:SetValues(self:List())
			Lib:Notify({Title = "Theme saved", Description = name, Time = 3, Type = "Success"})
		else
			Lib:Notify({Title = "Could not save", Description = err, Time = 3, Type = "Error"})
		end
	end}):AddButton({Text = "Load", Func = function()
		local n = selected()
		if not n then
			return
		end
		local ok, err = self:Load(n)
		if ok then
			self:_sync()
		else
			Lib:Notify({Title = "Could not load", Description = err, Time = 3, Type = "Error"})
		end
	end})
	right:AddButton({Text = "Overwrite", DoubleClick = true, Func = function()
		local n = selected()
		if n then
			self:Save(n)
			Lib:Notify({Title = "Theme overwritten", Description = n, Time = 3})
		end
	end}):AddButton({Text = "Delete", Risky = true, DoubleClick = true, Func = function()
		local n = selected()
		if n then
			self:Delete(n)
			Lib.Options.ThemeManager_CustomList:SetValues(self:List())
		end
	end})
	right:AddButton({Text = "Refresh list", Func = function()
		Lib.Options.ThemeManager_CustomList:SetValues(self:List())
	end}):AddButton({Text = "Set as default", Func = function()
		local n = selected() or (TE.Current and TE.Current.Name)
		if n then
			self:SetDefault(n)
			Lib:Notify({Title = "Default theme", Description = n, Time = 3})
		end
	end})
end

function ThemeManager:ApplyToTab(tab)
	local left = tab:AddLeftGroupbox("Theme", "Palette")
	local right = tab:AddRightGroupbox("Custom themes", "Folder")
	self:ApplyToGroupbox(left, right)
end

return ThemeManager
end)()
Library.Addons.SaveManager = (function()
-- AetherUI SaveManager: config save / load / autoload with per-index filtering.
-- Usage: local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()
--        SaveManager:SetLibrary(Library); SaveManager:IgnoreThemeSettings(); SaveManager:SetFolder("MyHub")
--        SaveManager:BuildConfigSection(tab); SaveManager:LoadAutoloadConfig()
local HttpService = game:GetService("HttpService")

local SaveManager = {Library = nil, A = nil, Folder = "AetherUI", Sub = "", Ignore = {}}

local function hex(c)
	return string.format("%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

SaveManager.Parser = {
	Toggle = {
		Save = function(idx, o)
			return {type = "Toggle", idx = idx, value = o.Value}
		end,
		Load = function(idx, d, lib)
			if lib.Toggles[idx] then
				lib.Toggles[idx]:SetValue(d.value)
			end
		end,
	},
	Slider = {
		Save = function(idx, o)
			return {type = "Slider", idx = idx, value = o.Value}
		end,
		Load = function(idx, d, lib)
			if lib.Options[idx] then
				lib.Options[idx]:SetValue(d.value)
			end
		end,
	},
	Dropdown = {
		Save = function(idx, o)
			return {type = "Dropdown", idx = idx, value = o.Value, multi = o.Multi}
		end,
		Load = function(idx, d, lib)
			if lib.Options[idx] then
				lib.Options[idx]:SetValue(d.value)
			end
		end,
	},
	Input = {
		Save = function(idx, o)
			return {type = "Input", idx = idx, value = o.Value}
		end,
		Load = function(idx, d, lib)
			if lib.Options[idx] and type(d.value) == "string" then
				lib.Options[idx]:SetValue(d.value)
			end
		end,
	},
	ColorPicker = {
		Save = function(idx, o)
			return {type = "ColorPicker", idx = idx, value = hex(o.Value), transparency = o.Transparency}
		end,
		Load = function(idx, d, lib)
			local o = lib.Options[idx]
			if o and d.value then
				o:SetValue(Color3.fromHex(d.value))
				if d.transparency then
					o.Transparency = d.transparency
				end
			end
		end,
	},
	KeyPicker = {
		Save = function(idx, o)
			return {type = "KeyPicker", idx = idx, key = o.Value, mode = o.Mode}
		end,
		Load = function(idx, d, lib)
			if lib.Options[idx] then
				lib.Options[idx]:SetValue({d.key, d.mode})
			end
		end,
	},
	GradientPalette = {
		Save = function(idx, o)
			local stops = {}
			for i, s in ipairs(o.Stops) do
				stops[i] = {pos = s.Position, color = hex(s.Color)}
			end
			return {type = "GradientPalette", idx = idx, stops = stops}
		end,
		Load = function(idx, d, lib)
			local o = lib.Options[idx]
			if o and d.stops then
				local stops = {}
				for i, s in ipairs(d.stops) do
					stops[i] = {Position = s.pos, Color = Color3.fromHex(s.color)}
				end
				o:SetValue(stops)
			end
		end,
	},
}
SaveManager.Parser.Checkbox = SaveManager.Parser.Toggle

function SaveManager:SetLibrary(lib)
	self.Library = lib
	self.A = lib.Internal
end

function SaveManager:SetIgnoreIndexes(list)
	for _, k in ipairs(list) do
		self.Ignore[k] = true
	end
end

function SaveManager:IgnoreThemeSettings()
	self:SetIgnoreIndexes({"MenuKeybind", "SaveManager_ConfigName", "SaveManager_ConfigList"})
	local ok, TM = pcall(function()
		return self.Library.Addons.ThemeManager
	end)
	if ok and TM then
		self:SetIgnoreIndexes(TM.Indexes)
	else
		for _, k in ipairs({"Theme", "Accent", "Accent2", "Background", "Surface", "Surface2", "Stroke", "Text", "SubText", "Font", "Cursor"}) do
			self.Ignore["ThemeManager_" .. k] = true
		end
	end
end

function SaveManager:SetFolder(folder)
	self.Folder = folder
	self:_build()
end

function SaveManager:SetSubFolder(sub)
	self.Sub = sub
	self:_build()
end

function SaveManager:_dir()
	if self.Sub ~= "" then
		return self.Folder .. "/settings/" .. self.Sub
	end
	return self.Folder .. "/settings"
end

function SaveManager:_build()
	local Env = self.A.Env
	Env.MakeFolder(self.Folder)
	Env.MakeFolder(self.Folder .. "/settings")
	if self.Sub ~= "" then
		Env.MakeFolder(self.Folder .. "/settings/" .. self.Sub)
	end
end

function SaveManager:_path(name)
	return self:_dir() .. "/" .. name .. ".json"
end

function SaveManager:Save(name)
	if not name or string.gsub(name, "%s", "") == "" then
		return false, "Config name is empty"
	end
	self:_build()
	local data = {objects = {}}
	local lib = self.Library
	for idx, o in pairs(lib.Toggles) do
		if not self.Ignore[idx] and self.Parser[o.Kind] then
			table.insert(data.objects, self.Parser[o.Kind].Save(idx, o))
		end
	end
	for idx, o in pairs(lib.Options) do
		if not self.Ignore[idx] and self.Parser[o.Kind] then
			table.insert(data.objects, self.Parser[o.Kind].Save(idx, o))
		end
	end
	local ok, enc = pcall(function()
		return HttpService:JSONEncode(data)
	end)
	if not ok then
		return false, "Failed to encode config"
	end
	self.A.Env.WriteFile(self:_path(name), enc)
	return true
end

function SaveManager:Load(name)
	if not name then
		return false, "No config selected"
	end
	local raw = self.A.Env.ReadFile(self:_path(name))
	if not raw then
		return false, "Config file not found"
	end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not ok or type(data) ~= "table" then
		return false, "Config file is corrupt"
	end
	for _, d in ipairs(data.objects or {}) do
		if not self.Ignore[d.idx] and self.Parser[d.type] then
			task.spawn(function()
				pcall(self.Parser[d.type].Load, d.idx, d, self.Library)
			end)
		end
	end
	return true
end

function SaveManager:Delete(name)
	self.A.Env.DeleteFile(self:_path(name))
end

function SaveManager:List()
	self:_build()
	local out = {}
	for _, path in ipairs(self.A.Env.ListFiles(self:_dir())) do
		local n = string.match(path, "([^/\\]+)%.json$")
		if n then
			out[#out + 1] = n
		end
	end
	table.sort(out)
	return out
end

function SaveManager:_autoPath()
	return self:_dir() .. "/autoload.txt"
end

function SaveManager:SetAutoload(name)
	self:_build()
	self.A.Env.WriteFile(self:_autoPath(), name)
end

function SaveManager:GetAutoload()
	local n = self.A.Env.ReadFile(self:_autoPath())
	if n and n ~= "" then
		return n
	end
	return nil
end

function SaveManager:LoadAutoloadConfig()
	local name = self:GetAutoload()
	if not name then
		return false
	end
	local ok, err = self:Load(name)
	if ok then
		self.Library:Notify({Title = "Autoload", Description = "Loaded config " .. name, Time = 3, Type = "Success"})
	else
		self.Library:Notify({Title = "Autoload failed", Description = tostring(err), Time = 4, Type = "Error"})
	end
	return ok
end

function SaveManager:BuildConfigSection(tab)
	assert(self.Library, "SaveManager: call :SetLibrary(Library) first")
	self:_build()
	local lib = self.Library
	local gb = tab:AddRightGroupbox("Configuration", "Save")
	gb:AddInput("SaveManager_ConfigName", {Text = "Config name", Placeholder = "default"})
	gb:AddDropdown("SaveManager_ConfigList", {Text = "Config list", Values = self:List(), AllowNull = true})
	gb:AddDivider()
	local function notify(ok, err, okMsg)
		if ok then
			lib:Notify({Title = "Config", Description = okMsg, Time = 3, Type = "Success"})
		else
			lib:Notify({Title = "Config error", Description = tostring(err), Time = 4, Type = "Error"})
		end
	end
	local function refresh()
		lib.Options.SaveManager_ConfigList:SetValues(self:List())
		lib.Options.SaveManager_ConfigList:SetValue(nil)
	end
	gb:AddButton({Text = "Create config", Func = function()
		local name = lib.Options.SaveManager_ConfigName.Value
		local ok, err = self:Save(name)
		notify(ok, err, "Created config " .. tostring(name))
		if ok then
			refresh()
		end
	end}):AddButton({Text = "Load config", Func = function()
		local name = lib.Options.SaveManager_ConfigList.Value
		local ok, err = self:Load(name)
		notify(ok, err, "Loaded config " .. tostring(name))
	end})
	gb:AddButton({Text = "Overwrite config", DoubleClick = true, Func = function()
		local name = lib.Options.SaveManager_ConfigList.Value
		local ok, err = self:Save(name)
		notify(ok, err, "Overwrote config " .. tostring(name))
	end}):AddButton({Text = "Delete", Risky = true, DoubleClick = true, Func = function()
		local name = lib.Options.SaveManager_ConfigList.Value
		if name then
			self:Delete(name)
			refresh()
		end
	end})
	gb:AddButton({Text = "Refresh list", Func = refresh}):AddButton({Text = "Set as autoload", Func = function()
		local name = lib.Options.SaveManager_ConfigList.Value
		if name then
			self:SetAutoload(name)
			self.AutoLabel:SetText("Autoload: " .. name)
			lib:Notify({Title = "Autoload", Description = "Set to " .. name, Time = 3})
		end
	end})
	self.AutoLabel = gb:AddLabel("Autoload: " .. (self:GetAutoload() or "none"))
	self:IgnoreThemeSettings()
end

return SaveManager
end)()
do
-- AetherUI full showcase: every element, container, satellite pod, theme tooling and overlay.
local repo = "https://raw.githubusercontent.com/WithKevinDev/aetherUI/main/"
local Library = Library or loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = (Library.Addons and Library.Addons.ThemeManager) or loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = (Library.Addons and Library.Addons.SaveManager) or loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Options, Toggles = Library.Options, Library.Toggles

local Window = Library:CreateWindow({
	Title = "AetherUI",
	Footer = "Showcase build " .. Library.Version,
	Icon = "Sparkles",
	Theme = "ObsidianGlass",
	Center = true,
	AutoShow = true,
	Size = UDim2.fromOffset(800, 540),
})

local Tabs = {
	Combat = Window:AddTab("Combat", "Crosshair", "Aimbot and targeting"),
	Visuals = Window:AddTab("Visuals", "Eye", "ESP and rendering"),
	Player = Window:AddTab("Player", "User", "Local player tweaks"),
	HUD = Window:AddTab("HUD", "Dashboard", "Satellite pods"),
	Settings = Window:AddTab("Settings", "Settings", "Themes, configs, keybinds"),
}

-- Combat ---------------------------------------------------------------------
Tabs.Combat:AddWarningBox({Title = "Demo", Text = "Nothing here touches the game. Every control just exercises the UI."})

local Aim = Tabs.Combat:AddLeftGroupbox("Aimbot", "Crosshair")
Aim:AddToggle("AimEnabled", {Text = "Enabled", Default = false, Tooltip = "Master switch. Right-click for Pin / Copy / Reset."})
	:AddKeyPicker("AimKey", {Default = "MB2", Mode = "Hold", Text = "Aimbot", SyncToggleState = true})
Aim:AddSlider("AimFov", {Text = "FOV radius", Min = 10, Max = 500, Default = 120, Rounding = 0, Suffix = " px"})
Aim:AddSlider("AimSmooth", {Text = "Smoothness", Min = 0, Max = 1, Default = 0.35, Rounding = 2, Step = 0.05})
Aim:AddDropdown("AimPart", {Text = "Target part", Values = {"Head", "Torso", "HumanoidRootPart", "Random"}, Default = 1})
Aim:AddDropdown("AimFilters", {Text = "Ignore", Values = {"Team", "Friends", "Dead", "Invisible"}, Multi = true, Default = {"Team"}})
Aim:AddDropdown("AimTarget", {Text = "Priority player", SpecialType = "Player", ExcludeLocalPlayer = true, Searchable = true, AllowNull = true})

local Dep = Aim:AddDependencyBox()
Dep:AddCheckbox("AimWall", {Text = "Wall check", Default = true})
Dep:AddCheckbox("AimPrediction", {Text = "Prediction", Default = false})
Dep:AddSlider("AimPredAmount", {Text = "Prediction amount", Min = 0, Max = 1, Default = 0.12, Rounding = 3, Compact = true})
Dep:SetupDependencies({{Toggles.AimEnabled, true}})

local Act = Tabs.Combat:AddRightGroupbox("Actions", "Bolt")
Act:AddButton({Text = "Notify", Func = function()
	Library:Notify({Title = "Hello", Description = "Toast with a progress bar", Time = 4, Type = "Success"})
end}):AddButton({Text = "Warn", Func = function()
	Library:Notify({Title = "Careful", Description = "Warnings use the theme warning colour", Type = "Warning"})
end}):AddButton({Text = "Error", Func = function()
	Library:Notify({Title = "Oops", Description = "Errors use the danger colour", Type = "Error"})
end})
Act:AddButton({Text = "Double click to confirm", DoubleClick = true, Risky = true, Func = function()
	Library:Notify("Confirmed!")
end})
Act:AddButton("Open dialog", function()
	Library:Dialog({
		Title = "Reset everything?",
		Description = "This is a modal dialog. Escape or a click outside cancels it.",
		Buttons = {
			{Text = "Cancel"},
			{Text = "Reset", Style = "Danger", Callback = function() Library:Notify("Reset") end},
		},
	})
end)
Act:AddDivider("Text")
Act:AddLabel("Single line label")
Act:AddLabel("A wrapping label that flows over several lines when the groupbox is narrow, so long descriptions stay readable.", true)
Act:AddParagraph({Title = "Paragraph card", Text = "Supports <b>rich text</b> and <i>automatic</i> height."})
Act:AddInput("Note", {Text = "Text input", Placeholder = "type here", MaxLength = 24})
Act:AddInput("Number", {Text = "Numeric input", Numeric = true, Default = "10", Finished = true})

-- Visuals --------------------------------------------------------------------
local Esp = Tabs.Visuals:AddLeftGroupbox("ESP", "Eye")
Esp:AddToggle("EspBoxes", {Text = "Boxes", Default = true}):AddColorPicker("EspBoxColor", {Default = Color3.fromRGB(0, 240, 255), Title = "Box colour"})
Esp:AddToggle("EspNames", {Text = "Names", Default = true}):AddColorPicker("EspNameColor", {Default = Color3.new(1, 1, 1), Transparency = 0, Title = "Name colour"})
Esp:AddToggle("EspTracers", {Text = "Tracers", Risky = true})
Esp:AddLabel("Accent"):AddColorPicker("EspAccent", {Default = Color3.fromRGB(255, 43, 214)})
Esp:AddGradientPalette("EspGradient", {Text = "Box gradient"})

local Tb = Tabs.Visuals:AddRightTabbox()
local T1 = Tb:AddTab("Chams")
local T2 = Tb:AddTab("World")
T1:AddToggle("ChamsOn", {Text = "Chams", Default = false})
T1:AddSlider("ChamsAlpha", {Text = "Fill transparency", Min = 0, Max = 1, Default = 0.5, Rounding = 2})
T2:AddToggle("Fullbright", {Text = "Fullbright"})
T2:AddSlider("Fog", {Text = "Fog distance", Min = 0, Max = 5000, Default = 1000, Rounding = 0})

local Prev = Tabs.Visuals:AddRightGroupbox("Preview", "Camera")
Prev:AddViewportPreview("EspPreview", {Object = "LocalPlayer", Height = 170})

-- Player ---------------------------------------------------------------------
local Mv = Tabs.Player:AddLeftGroupbox("Movement", "Compass")
Mv:AddSlider("WalkSpeed", {Text = "WalkSpeed", Min = 16, Max = 200, Default = 16, Rounding = 0})
Mv:AddSlider("JumpPower", {Text = "JumpPower", Min = 50, Max = 300, Default = 50, Rounding = 0})
Mv:AddToggle("Noclip", {Text = "Noclip", Risky = true}):AddKeyPicker("NoclipKey", {Default = "N", Mode = "Toggle", Text = "Noclip", SyncToggleState = true})
Mv:AddCheckbox("InfJump", {Text = "Infinite jump"})

-- HUD / Satellites -----------------------------------------------------------
local Pods = Tabs.HUD:AddLeftGroupbox("Satellite pods", "Dashboard")
for _, name in ipairs({"Session", "Performance", "Radar", "Coordinates", "Keybinds"}) do
	Pods:AddToggle("Pod_" .. name, {Text = name .. " pod", Default = false, Callback = function(v)
		if v then Library.Satellites.Show(name) else Library.Satellites.Hide(name) end
	end})
end
Pods:AddLabel("Drag a pod to pin it anywhere. Double-click its header to re-dock.", true)
Pods:AddButton("Set watermark", function() Library:SetWatermark("AetherUI | " .. Library.Version) end)

local Lay = Tabs.HUD:AddRightGroupbox("Window", "Layers")
Lay:AddDropdown("TabLayout", {Text = "Tab layout", Values = {"Sidebar", "TopDock", "BottomDock"}, Default = 1, Callback = function(v)
	if v then Window:SetTabLayout(v) end
end})
Lay:AddLabel("Push the window past a screen edge to dock it into the edge rail. Press Ctrl+K for the command palette.", true)
Lay:AddSlider("DPI", {Text = "UI scale", Min = 0.7, Max = 1.5, Default = 1, Rounding = 2, Callback = function(v)
	Library:SetDPIScale(v)
end})

-- Settings -------------------------------------------------------------------
local Menu = Tabs.Settings:AddLeftGroupbox("Menu", "Settings")
Menu:AddLabel("Menu keybind"):AddKeyPicker("MenuKeybind", {Default = "RightShift", NoUI = true, Text = "Menu keybind"})
Menu:AddButton({Text = "Unload", Risky = true, DoubleClick = true, Func = function() Library:Unload() end})
Library.ToggleKeybind = Options.MenuKeybind

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({"MenuKeybind"})
ThemeManager:SetFolder("AetherUI_Demo")
SaveManager:SetFolder("AetherUI_Demo")
SaveManager:BuildConfigSection(Tabs.Settings)
ThemeManager:ApplyToTab(Tabs.Settings)
SaveManager:LoadAutoloadConfig()

Library:Notify({Title = "AetherUI", Description = "Loaded. Press " .. tostring(Options.MenuKeybind.Value) .. " to toggle.", Time = 5})
end
