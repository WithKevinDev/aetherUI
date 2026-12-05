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
