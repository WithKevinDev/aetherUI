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
