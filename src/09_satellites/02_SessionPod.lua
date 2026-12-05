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
