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
