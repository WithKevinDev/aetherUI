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
