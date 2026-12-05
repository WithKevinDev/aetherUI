-- AetherUI full showcase: every element, container, satellite pod, theme tooling and overlay.
local repo = "https://raw.githubusercontent.com/YOUR_USER/AetherUI/main/"
local Library = Library or loadstring(game:HttpGet(repo .. "dist/Library.lua"))()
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
