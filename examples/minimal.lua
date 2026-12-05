-- AetherUI minimal quick-start (15 lines)
local repo = "https://raw.githubusercontent.com/YOUR_USER/AetherUI/main/"
local Library = loadstring(game:HttpGet(repo .. "dist/Library.lua"))()

local Window = Library:CreateWindow({Title = "My Hub", Footer = "v1.0"})
local Tab = Window:AddTab("Main", "Home")
local Box = Tab:AddLeftGroupbox("Hello")

Box:AddToggle("Enabled", {Text = "Enabled", Default = true, Callback = function(v) print("enabled", v) end})
Box:AddSlider("Speed", {Text = "Speed", Min = 0, Max = 100, Default = 25, Rounding = 0})
Box:AddButton("Notify", function() Library:Notify({Title = "Hi", Description = "Hello from AetherUI"}) end)

Library.Toggles.Enabled:OnChanged(function() print("changed", Library.Toggles.Enabled.Value) end)
