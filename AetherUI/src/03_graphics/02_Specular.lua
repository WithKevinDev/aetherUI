-- 45 degree specular rim light: gradient stroke that tracks the pointer with a spring.
local SP = {}
A.Specular = SP

local function seq(str)
	local function t(base)
		return A.Math.Clamp(1 - str * (1 - base), 0, 1)
	end
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, t(0.1)),
		NumberSequenceKeypoint.new(0.28, t(0.85)),
		NumberSequenceKeypoint.new(0.5, t(1)),
		NumberSequenceKeypoint.new(0.72, t(0.85)),
		NumberSequenceKeypoint.new(1, t(0.1)),
	})
end

function SP.Track(overlay, source, grad)
	local UIS = game:GetService("UserInputService")
	local sp = A.Spring.new(grad.Rotation, 8, 0.9)
	sp:OnStep(function(v)
		grad.Rotation = v
	end)
	source.MouseMoved:Connect(function()
		local m = UIS:GetMouseLocation()
		local c = source.AbsolutePosition + source.AbsoluteSize / 2
		local a = math.deg(math.atan2(m.Y - c.Y, m.X - c.X))
		a = a + 360 * math.floor((sp.Value - a) / 360 + 0.5)
		sp:SetTarget(a)
	end)
	source.MouseLeave:Connect(function()
		local base = A.ThemeEngine.Get("Specular.Angle")
		base = base + 360 * math.floor((sp.Value - base) / 360 + 0.5)
		sp:SetTarget(base)
	end)
end

function SP.Add(parent, radius, o)
	o = o or {}
	local UI, TE = A.UI, A.ThemeEngine
	local f = UI.New("Frame", {Name = "Specular", Size = UDim2.fromScale(1, 1), ZIndex = 30}, parent)
	UI.Corner(f, radius or 12)
	local st = UI.Stroke(f, o.Thickness or 1.5, Color3.new(1, 1, 1), 0)
	local g = UI.New("UIGradient", {Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 205, 235))}, st)
	TE.Bind(g, "Transparency", "Specular.Strength", seq)
	TE.Bind(g, "Rotation", "Specular.Angle")
	if o.Track then
		SP.Track(f, parent, g)
	end
	return f, g
end
