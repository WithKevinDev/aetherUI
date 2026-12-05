-- Typography system: Gotham, Inter, a monospace slot, Arcade and custom families with live size scaling.
local FM = {Family = "Gotham", Scale = 1, Binds = setmetatable({}, {__mode = "k"})}
A.FontManager = FM

local W = Enum.FontWeight

local ROLES = {
	Title = {W.SemiBold},
	Body = {W.Medium},
	Small = {W.Regular},
	Bold = {W.Bold},
	Mono = {W.Regular, "Mono"},
}

local function json(path)
	return function(w)
		return Font.new(path, w, Enum.FontStyle.Normal)
	end
end

local function enumFont(e)
	return function()
		return Font.fromEnum(e)
	end
end

FM.Families = {
	Gotham = json("rbxasset://fonts/families/GothamSSm.json"),
	Inter = json("rbxasset://fonts/families/Inter.json"),
	-- Monospace slots use Roboto Mono until you register a custom face:
	-- Library.Internal.FontManager.Register("JetBrainsMono", Font.new("rbxassetid://<your uploaded family>"))
	JetBrainsMono = enumFont(Enum.Font.RobotoMono),
	Mono = enumFont(Enum.Font.RobotoMono),
	Arcade = enumFont(Enum.Font.Arcade),
	Code = enumFont(Enum.Font.Code),
	Ubuntu = json("rbxasset://fonts/families/Ubuntu.json"),
}

FM.Order = {"Gotham", "Inter", "JetBrainsMono", "Arcade", "Code", "Ubuntu"}

function FM.Register(name, face)
	if typeof(face) == "Font" then
		FM.Families[name] = function()
			return face
		end
	elseif typeof(face) == "function" then
		FM.Families[name] = face
	elseif typeof(face) == "EnumItem" then
		FM.Families[name] = enumFont(face)
	end
	if not table.find(FM.Order, name) then
		table.insert(FM.Order, name)
	end
end

function FM.Face(role)
	local r = ROLES[role] or ROLES.Body
	local fam = r[2] or FM.Family
	local f = FM.Families[fam] or FM.Families.Gotham
	return f(r[1])
end

local function apply(label, d)
	pcall(function()
		label.FontFace = FM.Face(d[1])
	end)
	label.TextSize = math.max(8, math.floor(d[2] * FM.Scale + 0.5))
end

function FM.Bind(label, role, size)
	local d = {role, size}
	FM.Binds[label] = d
	apply(label, d)
end

function FM.SetFamily(name)
	if not FM.Families[name] then
		return false
	end
	FM.Family = name
	for l, d in pairs(FM.Binds) do
		apply(l, d)
	end
	return true
end

function FM.SetScale(s)
	FM.Scale = A.Math.Clamp(s, 0.7, 1.5)
	for l, d in pairs(FM.Binds) do
		apply(l, d)
	end
end

function Library:SetFont(name)
	return FM.SetFamily(name)
end
