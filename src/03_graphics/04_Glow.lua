-- Ambient bloom: concentric translucent rings around a target. Used for Neon themes and active states.
local Glow = {}
A.Glow = Glow

function Glow.Create(target, o)
	o = o or {}
	local UI, TE = A.UI, A.ThemeEngine
	local layers = o.Layers or 5
	local radius = o.Radius or 10
	local holder = UI.New("Frame", {Name = "Glow", Size = UDim2.fromScale(1, 1), ZIndex = 0}, target)
	local rings = {}
	for i = 1, layers do
		local f = UI.New("Frame", {
			Name = "Ring" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, i * 4, 1, i * 4),
		}, holder)
		UI.Corner(f, radius + i * 2)
		local st = UI.Stroke(f, 4, o.Color or Color3.new(1, 1, 1), 1)
		TE.Bind(st, "Color", o.ColorKey or "Colors.Accent")
		rings[i] = st
	end
	local obj = {Holder = holder, Intensity = o.Intensity or 1}
	local function paint()
		local k = (TE.Current and TE.Current.Glow or 0.5) * obj.Intensity
		for i, st in ipairs(rings) do
			local fall = (1 - (i - 1) / layers)
			st.Transparency = A.Math.Clamp(1 - k * 0.32 * fall * fall, 0, 1)
		end
	end
	local conn = TE.Changed:Connect(paint)
	holder.Destroying:Connect(function()
		conn:Disconnect()
	end)
	paint()
	function obj.SetIntensity(x)
		obj.Intensity = x
		paint()
	end
	function obj.SetVisible(v)
		holder.Visible = v
	end
	function obj.Destroy()
		holder:Destroy()
	end
	return obj
end
