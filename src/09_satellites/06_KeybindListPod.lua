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
