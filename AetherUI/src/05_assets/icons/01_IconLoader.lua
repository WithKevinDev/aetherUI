-- Icon resolver. Accepts a registered name, "rbxassetid://..." / numeric id, or a web URL (downloaded and cached
-- through getcustomasset when the executor provides it). Built-in packs use text glyphs so they need no uploads;
-- override any name with Library:SetIcon("Home", "rbxassetid://123").
local Icons = {Packs = {}, Map = {}}
A.Icons = Icons

function Icons.Register(pack, map)
	Icons.Packs[pack] = map
	for k, v in pairs(map) do
		Icons.Map[string.lower(k)] = v
	end
end

function Icons.Set(name, value)
	Icons.Map[string.lower(name)] = value
end

local function isImage(v)
	return type(v) == "number" or (type(v) == "string" and (string.find(v, "^rbxassetid://") or string.find(v, "^rbxasset://") or string.find(v, "^https?://")))
end

local function hash(s)
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 4294967296
	end
	return h
end

local function fetch(url, img)
	task.spawn(function()
		local Env = A.Env
		Env.MakeFolder("AetherUI")
		Env.MakeFolder("AetherUI/icons")
		local cache = "AetherUI/icons/" .. hash(url) .. ".png"
		if not Env.IsFile(cache) then
			local data = Env.HttpGet(url)
			if not data then
				return
			end
			Env.WriteFile(cache, data)
		end
		local asset = Env.GetCustomAsset(cache)
		if asset and img.Parent then
			img.Image = asset
		end
	end)
end

function Icons.Resolve(name)
	if name == nil or name == "" then
		return nil
	end
	if isImage(name) then
		return name
	end
	return Icons.Map[string.lower(tostring(name))] or "\u{2022}"
end

function Icons.Create(parent, name, size, colorKey, props)
	local v = Icons.Resolve(name)
	if v == nil then
		return nil
	end
	local UI, TE = A.UI, A.ThemeEngine
	local p = {Size = UDim2.fromOffset(size, size)}
	for k, x in pairs(props or {}) do
		p[k] = x
	end
	if isImage(v) then
		local img = UI.New("ImageLabel", p, parent)
		if type(v) == "number" then
			img.Image = "rbxassetid://" .. v
		elseif string.find(v, "^https?://") then
			fetch(v, img)
		else
			img.Image = v
		end
		TE.Bind(img, "ImageColor3", colorKey or "Colors.Text")
		return img
	end
	p.Text = v
	p.TextSize = math.floor(size * 0.9)
	local lbl = UI.New("TextLabel", p, parent)
	A.FontManager.Bind(lbl, "Body", math.floor(size * 0.9))
	TE.Bind(lbl, "TextColor3", colorKey or "Colors.Text")
	return lbl
end

function Library:SetIcon(name, value)
	Icons.Set(name, value)
end
