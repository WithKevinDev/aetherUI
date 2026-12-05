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
