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
