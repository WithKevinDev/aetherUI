-- AetherUI SaveManager: config save / load / autoload with per-index filtering.
-- Usage: local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()
--        SaveManager:SetLibrary(Library); SaveManager:IgnoreThemeSettings(); SaveManager:SetFolder("MyHub")
--        SaveManager:BuildConfigSection(tab); SaveManager:LoadAutoloadConfig()
local HttpService = game:GetService("HttpService")

local SaveManager = {Library = nil, A = nil, Folder = "AetherUI", Sub = "", Ignore = {}}

local function hex(c)
	return string.format("%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

SaveManager.Parser = {
	Toggle = {
		Save = function(idx, o)
			return {type = "Toggle", idx = idx, value = o.Value}
		end,
		Load = function(idx, d, lib)
			if lib.Toggles[idx] then
				lib.Toggles[idx]:SetValue(d.value)
			end
		end,
	},
	Slider = {
		Save = function(idx, o)
			return {type = "Slider", idx = idx, value = o.Value}
		end,
		Load = function(idx, d, lib)
			if lib.Options[idx] then
				lib.Options[idx]:SetValue(d.value)
			end
		end,
	},
	Dropdown = {
		Save = function(idx, o)
			return {type = "Dropdown", idx = idx, value = o.Value, multi = o.Multi}
		end,
		Load = function(idx, d, lib)
			if lib.Options[idx] then
				lib.Options[idx]:SetValue(d.value)
			end
		end,
	},
	Input = {
		Save = function(idx, o)
			return {type = "Input", idx = idx, value = o.Value}
		end,
		Load = function(idx, d, lib)
			if lib.Options[idx] and type(d.value) == "string" then
				lib.Options[idx]:SetValue(d.value)
			end
		end,
	},
	ColorPicker = {
		Save = function(idx, o)
			return {type = "ColorPicker", idx = idx, value = hex(o.Value), transparency = o.Transparency}
		end,
		Load = function(idx, d, lib)
			local o = lib.Options[idx]
			if o and d.value then
				o:SetValue(Color3.fromHex(d.value))
				if d.transparency then
					o.Transparency = d.transparency
				end
			end
		end,
	},
	KeyPicker = {
		Save = function(idx, o)
			return {type = "KeyPicker", idx = idx, key = o.Value, mode = o.Mode}
		end,
		Load = function(idx, d, lib)
			if lib.Options[idx] then
				lib.Options[idx]:SetValue({d.key, d.mode})
			end
		end,
	},
	GradientPalette = {
		Save = function(idx, o)
			local stops = {}
			for i, s in ipairs(o.Stops) do
				stops[i] = {pos = s.Position, color = hex(s.Color)}
			end
			return {type = "GradientPalette", idx = idx, stops = stops}
		end,
		Load = function(idx, d, lib)
			local o = lib.Options[idx]
			if o and d.stops then
				local stops = {}
				for i, s in ipairs(d.stops) do
					stops[i] = {Position = s.pos, Color = Color3.fromHex(s.color)}
				end
				o:SetValue(stops)
			end
		end,
	},
}
SaveManager.Parser.Checkbox = SaveManager.Parser.Toggle

function SaveManager:SetLibrary(lib)
	self.Library = lib
	self.A = lib.Internal
end

function SaveManager:SetIgnoreIndexes(list)
	for _, k in ipairs(list) do
		self.Ignore[k] = true
	end
end

function SaveManager:IgnoreThemeSettings()
	self:SetIgnoreIndexes({"MenuKeybind", "SaveManager_ConfigName", "SaveManager_ConfigList"})
	local ok, TM = pcall(function()
		return self.Library.Addons.ThemeManager
	end)
	if ok and TM then
		self:SetIgnoreIndexes(TM.Indexes)
	else
		for _, k in ipairs({"Theme", "Accent", "Accent2", "Background", "Surface", "Surface2", "Stroke", "Text", "SubText", "Font", "Cursor"}) do
			self.Ignore["ThemeManager_" .. k] = true
		end
	end
end

function SaveManager:SetFolder(folder)
	self.Folder = folder
	self:_build()
end

function SaveManager:SetSubFolder(sub)
	self.Sub = sub
	self:_build()
end

function SaveManager:_dir()
	if self.Sub ~= "" then
		return self.Folder .. "/settings/" .. self.Sub
	end
	return self.Folder .. "/settings"
end

function SaveManager:_build()
	local Env = self.A.Env
	Env.MakeFolder(self.Folder)
	Env.MakeFolder(self.Folder .. "/settings")
	if self.Sub ~= "" then
		Env.MakeFolder(self.Folder .. "/settings/" .. self.Sub)
	end
end

function SaveManager:_path(name)
	return self:_dir() .. "/" .. name .. ".json"
end

function SaveManager:Save(name)
	if not name or string.gsub(name, "%s", "") == "" then
		return false, "Config name is empty"
	end
	self:_build()
	local data = {objects = {}}
	local lib = self.Library
	for idx, o in pairs(lib.Toggles) do
		if not self.Ignore[idx] and self.Parser[o.Kind] then
			table.insert(data.objects, self.Parser[o.Kind].Save(idx, o))
		end
	end
	for idx, o in pairs(lib.Options) do
		if not self.Ignore[idx] and self.Parser[o.Kind] then
			table.insert(data.objects, self.Parser[o.Kind].Save(idx, o))
		end
	end
	local ok, enc = pcall(function()
		return HttpService:JSONEncode(data)
	end)
	if not ok then
		return false, "Failed to encode config"
	end
	self.A.Env.WriteFile(self:_path(name), enc)
	return true
end

function SaveManager:Load(name)
	if not name then
		return false, "No config selected"
	end
	local raw = self.A.Env.ReadFile(self:_path(name))
	if not raw then
		return false, "Config file not found"
	end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not ok or type(data) ~= "table" then
		return false, "Config file is corrupt"
	end
	for _, d in ipairs(data.objects or {}) do
		if not self.Ignore[d.idx] and self.Parser[d.type] then
			task.spawn(function()
				pcall(self.Parser[d.type].Load, d.idx, d, self.Library)
			end)
		end
	end
	return true
end

function SaveManager:Delete(name)
	self.A.Env.DeleteFile(self:_path(name))
end

function SaveManager:List()
	self:_build()
	local out = {}
	for _, path in ipairs(self.A.Env.ListFiles(self:_dir())) do
		local n = string.match(path, "([^/\\]+)%.json$")
		if n then
			out[#out + 1] = n
		end
	end
	table.sort(out)
	return out
end

function SaveManager:_autoPath()
	return self:_dir() .. "/autoload.txt"
end

function SaveManager:SetAutoload(name)
	self:_build()
	self.A.Env.WriteFile(self:_autoPath(), name)
end

function SaveManager:GetAutoload()
	local n = self.A.Env.ReadFile(self:_autoPath())
	if n and n ~= "" then
		return n
	end
	return nil
end

function SaveManager:LoadAutoloadConfig()
	local name = self:GetAutoload()
	if not name then
		return false
	end
	local ok, err = self:Load(name)
	if ok then
		self.Library:Notify({Title = "Autoload", Description = "Loaded config " .. name, Time = 3, Type = "Success"})
	else
		self.Library:Notify({Title = "Autoload failed", Description = tostring(err), Time = 4, Type = "Error"})
	end
	return ok
end

function SaveManager:BuildConfigSection(tab)
	assert(self.Library, "SaveManager: call :SetLibrary(Library) first")
	self:_build()
	local lib = self.Library
	local gb = tab:AddRightGroupbox("Configuration", "Save")
	gb:AddInput("SaveManager_ConfigName", {Text = "Config name", Placeholder = "default"})
	gb:AddDropdown("SaveManager_ConfigList", {Text = "Config list", Values = self:List(), AllowNull = true})
	gb:AddDivider()
	local function notify(ok, err, okMsg)
		if ok then
			lib:Notify({Title = "Config", Description = okMsg, Time = 3, Type = "Success"})
		else
			lib:Notify({Title = "Config error", Description = tostring(err), Time = 4, Type = "Error"})
		end
	end
	local function refresh()
		lib.Options.SaveManager_ConfigList:SetValues(self:List())
		lib.Options.SaveManager_ConfigList:SetValue(nil)
	end
	gb:AddButton({Text = "Create config", Func = function()
		local name = lib.Options.SaveManager_ConfigName.Value
		local ok, err = self:Save(name)
		notify(ok, err, "Created config " .. tostring(name))
		if ok then
			refresh()
		end
	end}):AddButton({Text = "Load config", Func = function()
		local name = lib.Options.SaveManager_ConfigList.Value
		local ok, err = self:Load(name)
		notify(ok, err, "Loaded config " .. tostring(name))
	end})
	gb:AddButton({Text = "Overwrite config", DoubleClick = true, Func = function()
		local name = lib.Options.SaveManager_ConfigList.Value
		local ok, err = self:Save(name)
		notify(ok, err, "Overwrote config " .. tostring(name))
	end}):AddButton({Text = "Delete", Risky = true, DoubleClick = true, Func = function()
		local name = lib.Options.SaveManager_ConfigList.Value
		if name then
			self:Delete(name)
			refresh()
		end
	end})
	gb:AddButton({Text = "Refresh list", Func = refresh}):AddButton({Text = "Set as autoload", Func = function()
		local name = lib.Options.SaveManager_ConfigList.Value
		if name then
			self:SetAutoload(name)
			self.AutoLabel:SetText("Autoload: " .. name)
			lib:Notify({Title = "Autoload", Description = "Set to " .. name, Time = 3})
		end
	end})
	self.AutoLabel = gb:AddLabel("Autoload: " .. (self:GetAutoload() or "none"))
	self:IgnoreThemeSettings()
end

return SaveManager
