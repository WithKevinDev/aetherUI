-- Multi-stop gradient math: stop lists <-> ColorSequence, evaluation, presets.
-- A stop is {Position = 0..1, Color = Color3}.
local GE = {}
A.GradientEditor = GE

GE.Presets = {
	{Name = "Aurora", Stops = {{Position = 0, Color = Color3.fromRGB(0, 240, 255)}, {Position = 1, Color = Color3.fromRGB(170, 80, 255)}}},
	{Name = "Sunset", Stops = {{Position = 0, Color = Color3.fromRGB(255, 94, 98)}, {Position = 0.5, Color = Color3.fromRGB(255, 153, 102)}, {Position = 1, Color = Color3.fromRGB(255, 211, 105)}}},
	{Name = "Ocean", Stops = {{Position = 0, Color = Color3.fromRGB(33, 147, 176)}, {Position = 1, Color = Color3.fromRGB(109, 213, 237)}}},
	{Name = "Neon", Stops = {{Position = 0, Color = Color3.fromRGB(255, 43, 214)}, {Position = 0.5, Color = Color3.fromRGB(124, 58, 237)}, {Position = 1, Color = Color3.fromRGB(0, 240, 255)}}},
	{Name = "Mint", Stops = {{Position = 0, Color = Color3.fromRGB(52, 211, 153)}, {Position = 1, Color = Color3.fromRGB(167, 243, 208)}}},
	{Name = "Mono", Stops = {{Position = 0, Color = Color3.fromRGB(240, 240, 240)}, {Position = 1, Color = Color3.fromRGB(110, 110, 110)}}},
}

function GE.Sort(stops)
	table.sort(stops, function(a, b)
		return a.Position < b.Position
	end)
	return stops
end

function GE.Clone(stops)
	local out = {}
	for i, s in ipairs(stops) do
		out[i] = {Position = s.Position, Color = s.Color}
	end
	return out
end

function GE.Evaluate(stops, t)
	GE.Sort(stops)
	if t <= stops[1].Position then
		return stops[1].Color
	end
	for i = 2, #stops do
		local a, b = stops[i - 1], stops[i]
		if t <= b.Position then
			local span = b.Position - a.Position
			local k = span > 0 and (t - a.Position) / span or 0
			return a.Color:Lerp(b.Color, k)
		end
	end
	return stops[#stops].Color
end

function GE.ToColorSequence(stops)
	local c = GE.Clone(stops)
	GE.Sort(c)
	c[1].Position = 0
	c[#c].Position = 1
	local pts = {}
	for i, s in ipairs(c) do
		pts[i] = ColorSequenceKeypoint.new(s.Position, s.Color)
	end
	return ColorSequence.new(pts)
end

function GE.FromColorSequence(seq)
	local out = {}
	for i, k in ipairs(seq.Keypoints) do
		out[i] = {Position = k.Time, Color = k.Value}
	end
	return out
end

function GE.AddStop(stops, position, color)
	table.insert(stops, {Position = position, Color = color or GE.Evaluate(stops, position)})
	GE.Sort(stops)
	return stops
end

function GE.RemoveStop(stops, index)
	if #stops > 2 and index > 1 and index < #stops then
		table.remove(stops, index)
		return true
	end
	return false
end
