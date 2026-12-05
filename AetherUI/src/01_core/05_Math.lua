-- Math toolkit: easing curves, bezier, snapping, colour-space conversion (HSV / RGB / Lab / Hex).
local M = {}
A.Math = M

function M.Clamp(v, lo, hi)
	if v < lo then
		return lo
	elseif v > hi then
		return hi
	end
	return v
end

function M.Lerp(a, b, t)
	return a + (b - a) * t
end

function M.Map(v, a, b, c, d)
	if b == a then
		return c
	end
	return c + (v - a) / (b - a) * (d - c)
end

function M.Round(n, dec)
	local m = 10 ^ (dec or 0)
	return math.floor(n * m + 0.5) / m
end

function M.Snap(v, step)
	if not step or step <= 0 then
		return v
	end
	return math.floor(v / step + 0.5) * step
end

function M.Format(n, dec)
	dec = dec or 0
	if dec <= 0 then
		return tostring(math.floor(n + 0.5))
	end
	return string.format("%." .. dec .. "f", n)
end

M.Easing = {
	Linear = function(t)
		return t
	end,
	QuadOut = function(t)
		return 1 - (1 - t) * (1 - t)
	end,
	QuadInOut = function(t)
		if t < 0.5 then
			return 2 * t * t
		end
		return 1 - ((-2 * t + 2) ^ 2) / 2
	end,
	CubicOut = function(t)
		return 1 - (1 - t) ^ 3
	end,
	ExpoOut = function(t)
		if t >= 1 then
			return 1
		end
		return 1 - 2 ^ (-10 * t)
	end,
	BackOut = function(t)
		local c1 = 1.70158
		local c3 = c1 + 1
		return 1 + c3 * ((t - 1) ^ 3) + c1 * ((t - 1) ^ 2)
	end,
	ElasticOut = function(t)
		if t <= 0 then
			return 0
		elseif t >= 1 then
			return 1
		end
		return (2 ^ (-10 * t)) * math.sin((t * 10 - 0.75) * (2 * math.pi / 3)) + 1
	end,
}

-- CSS-style cubic-bezier(x1, y1, x2, y2) easing factory.
function M.Bezier(x1, y1, x2, y2)
	local function coord(t, a, b)
		local u = 1 - t
		return 3 * u * u * t * a + 3 * u * t * t * b + t * t * t
	end
	return function(x)
		if x <= 0 then
			return 0
		elseif x >= 1 then
			return 1
		end
		local t = x
		for _ = 1, 8 do
			local cx = coord(t, x1, x2) - x
			local d = (3 * (1 - t) * (1 - t) * x1) + (6 * (1 - t) * t * (x2 - x1)) + (3 * t * t * (1 - x2))
			if math.abs(cx) < 1e-5 or math.abs(d) < 1e-6 then
				break
			end
			t = M.Clamp(t - cx / d, 0, 1)
		end
		return coord(t, y1, y2)
	end
end

function M.ToHex(c)
	return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

function M.FromHex(s)
	s = string.gsub(tostring(s), "#", "")
	if #s == 3 then
		s = string.gsub(s, ".", "%0%0")
	end
	local r, g, b = tonumber(string.sub(s, 1, 2), 16), tonumber(string.sub(s, 3, 4), 16), tonumber(string.sub(s, 5, 6), 16)
	if not (r and g and b) then
		return nil
	end
	return Color3.fromRGB(r, g, b)
end

function M.RGBToHSV(c)
	return c:ToHSV()
end

function M.HSVToRGB(h, s, v)
	return Color3.fromHSV(h, s, v)
end

local function lin(c)
	if c <= 0.04045 then
		return c / 12.92
	end
	return ((c + 0.055) / 1.055) ^ 2.4
end

local function gam(c)
	if c <= 0.0031308 then
		return 12.92 * c
	end
	return 1.055 * (c ^ (1 / 2.4)) - 0.055
end

local function labf(t)
	if t > 0.008856 then
		return t ^ (1 / 3)
	end
	return 7.787 * t + 16 / 116
end

local function labinv(t)
	local t3 = t * t * t
	if t3 > 0.008856 then
		return t3
	end
	return (t - 16 / 116) / 7.787
end

function M.RGBToLab(c)
	local r, g, b = lin(c.R), lin(c.G), lin(c.B)
	local x = (r * 0.4124564 + g * 0.3575761 + b * 0.1804375) / 0.95047
	local y = r * 0.2126729 + g * 0.7151522 + b * 0.0721750
	local z = (r * 0.0193339 + g * 0.1191920 + b * 0.9503041) / 1.08883
	local fx, fy, fz = labf(x), labf(y), labf(z)
	return 116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)
end

function M.LabToRGB(L, a, b)
	local fy = (L + 16) / 116
	local fx = fy + a / 500
	local fz = fy - b / 200
	local x, y, z = labinv(fx) * 0.95047, labinv(fy), labinv(fz) * 1.08883
	local r = x * 3.2404542 + y * -1.5371385 + z * -0.4985314
	local g = x * -0.9692660 + y * 1.8760108 + z * 0.0415560
	local bl = x * 0.0556434 + y * -0.2040259 + z * 1.0572252
	return Color3.new(
		M.Clamp(gam(math.max(r, 0)), 0, 1),
		M.Clamp(gam(math.max(g, 0)), 0, 1),
		M.Clamp(gam(math.max(bl, 0)), 0, 1)
	)
end

-- Perceptually smooth colour interpolation in Lab space.
function M.LabLerp(c1, c2, t)
	local l1, a1, b1 = M.RGBToLab(c1)
	local l2, a2, b2 = M.RGBToLab(c2)
	return M.LabToRGB(l1 + (l2 - l1) * t, a1 + (a2 - a1) * t, b1 + (b2 - b1) * t)
end

function M.Luminance(c)
	return 0.2126 * lin(c.R) + 0.7152 * lin(c.G) + 0.0722 * lin(c.B)
end
