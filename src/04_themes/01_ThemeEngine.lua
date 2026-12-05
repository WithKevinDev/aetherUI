-- Material theme engine. Every themed property is registered through Bind(); switching a theme re-tweens them all live.
local TweenService = game:GetService("TweenService")

local TE = {Themes = {}, Order = {}, Current = nil, Changed = A.Signal.new(), Binds = {}, _n = 0}
A.ThemeEngine = TE

local function copy(t)
	local o = {}
	for k, v in pairs(t) do
		if type(v) == "table" then
			o[k] = copy(v)
		else
			o[k] = v
		end
	end
	return o
end

function TE.Register(def)
	if not TE.Themes[def.Name] then
		table.insert(TE.Order, def.Name)
	end
	TE.Themes[def.Name] = def
end

function TE.Ensure()
	if not TE.Current then
		local name = TE.Themes["ObsidianGlass"] and "ObsidianGlass" or TE.Order[1]
		TE.Set(name, true)
	end
end

function TE.Get(key)
	local cur = TE.Current
	local a, b = string.match(key, "^(%w+)%.(%w+)$")
	if a then
		return cur[a][b]
	end
	return cur[key]
end

local TWEENABLE = {number = true, Color3 = true}

local function apply(b, animate)
	if b.dead then
		return
	end
	local v = TE.Get(b.key)
	if b.xform then
		v = b.xform(v)
	end
	if animate and TWEENABLE[typeof(v)] then
		TweenService:Create(b.inst, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {[b.prop] = v}):Play()
	else
		b.inst[b.prop] = v
	end
end

function TE._compact()
	local out = {}
	for _, b in ipairs(TE.Binds) do
		if not b.dead then
			out[#out + 1] = b
		end
	end
	TE.Binds = out
end

function TE.Refresh(animate)
	TE._compact()
	for _, b in ipairs(TE.Binds) do
		apply(b, animate)
	end
end

function TE.Bind(inst, prop, key, xform)
	TE.Ensure()
	local b = {inst = inst, prop = prop, key = key, xform = xform}
	TE.Binds[#TE.Binds + 1] = b
	inst.Destroying:Connect(function()
		b.dead = true
	end)
	apply(b, false)
	TE._n = TE._n + 1
	if TE._n % 256 == 0 then
		TE._compact()
	end
	return b
end

function TE.BindAccentGradient(grad)
	return TE.Bind(grad, "Color", "Colors.Accent", function(a)
		return ColorSequence.new(a, TE.Get("Colors.Accent2"))
	end)
end

local function syncScheme()
	local c = TE.Current.Colors
	Library.Scheme = {
		BackgroundColor = c.Background,
		MainColor = c.Surface,
		AccentColor = c.Accent,
		OutlineColor = c.Stroke,
		FontColor = c.Text,
		Red = c.Danger,
		Dark = c.Background,
		White = Color3.new(1, 1, 1),
	}
end

function TE.Set(name, instant)
	local def = TE.Themes[name]
	if not def then
		return false
	end
	TE.Current = copy(def)
	syncScheme()
	if def.Font and A.FontManager then
		A.FontManager.SetFamily(def.Font)
	end
	TE.Refresh(not instant)
	TE.Changed:Fire(name)
	return true
end

function TE.Customize(key, value)
	TE.Ensure()
	local a, b = string.match(key, "^(%w+)%.(%w+)$")
	if a then
		TE.Current[a][b] = value
	else
		TE.Current[key] = value
	end
	syncScheme()
	TE.Refresh(true)
	TE.Changed:Fire(TE.Current.Name)
end

function TE.Export()
	TE.Ensure()
	return copy(TE.Current)
end

function TE.Next()
	TE.Ensure()
	local idx = table.find(TE.Order, TE.Current.Name) or 0
	local nxt = TE.Order[(idx % #TE.Order) + 1]
	TE.Set(nxt)
	return nxt
end

function Library:SetTheme(name)
	return TE.Set(name)
end

function Library:GetThemes()
	return TE.Order
end
