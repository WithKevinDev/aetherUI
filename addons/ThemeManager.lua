-- AetherUI ThemeManager: live theme picker, colour/material customisation, custom theme persistence.
-- Usage: local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
--        ThemeManager:SetLibrary(Library); ThemeManager:SetFolder("MyHub"); ThemeManager:ApplyToTab(tab)
local HttpService = game:GetService("HttpService")

local ThemeManager = {Library = nil, A = nil, Folder = "AetherUI", Ready = false}

ThemeManager.ColorKeys = {"Accent", "Accent2", "Background", "Surface", "Surface2", "Stroke", "Text", "SubText"}
ThemeManager.Indexes = {
	"ThemeManager_Theme", "ThemeManager_Font", "ThemeManager_FontScale", "ThemeManager_Cursor", "ThemeManager_Blur",
	"ThemeManager_Sounds", "ThemeManager_WindowAlpha", "ThemeManager_SurfaceAlpha", "ThemeManager_BlurSize",
	"ThemeManager_Glow", "ThemeManager_Specular", "ThemeManager_CustomName", "ThemeManager_CustomList",
	"ThemeManager_CursorOn",
}
for _, k in ipairs(ThemeManager.ColorKeys) do
	table.insert(ThemeManager.Indexes, "ThemeManager_" .. k)
end

function ThemeManager:SetLibrary(lib)
	self.Library = lib
	self.A = lib.Internal
end

function ThemeManager:_dir()
	return self.Folder .. "/themes"
end

function ThemeManager:SetFolder(folder)
	self.Folder = folder
	local Env = self.A.Env
	Env.MakeFolder(folder)
	Env.MakeFolder(folder .. "/themes")
	self.Ready = true
end

function ThemeManager:_ensure()
	if not self.Ready then
		self:SetFolder(self.Folder)
	end
end

local function toHex(c)
	return string.format("%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

function ThemeManager:Serialize()
	local cur = self.A.ThemeEngine.Export()
	local colors = {}
	for k, v in pairs(cur.Colors) do
		colors[k] = toHex(v)
	end
	return HttpService:JSONEncode({
		Base = cur.Name,
		Colors = colors,
		Transparency = cur.Transparency,
		Specular = cur.Specular,
		Blur = cur.Blur,
		Glow = cur.Glow,
		Radius = cur.Radius,
		Font = self.A.FontManager.Family,
		FontScale = self.A.FontManager.Scale,
	})
end

function ThemeManager:Save(name)
	if not name or name == "" then
		return false, "Enter a theme name"
	end
	self:_ensure()
	self.A.Env.WriteFile(self:_dir() .. "/" .. name .. ".json", self:Serialize())
	return true
end

function ThemeManager:Load(name)
	self:_ensure()
	local A = self.A
	local TE = A.ThemeEngine
	if TE.Themes[name] then
		TE.Set(name)
		return true
	end
	local raw = A.Env.ReadFile(self:_dir() .. "/" .. name .. ".json")
	if not raw then
		return false, "Theme file not found"
	end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not ok or type(data) ~= "table" then
		return false, "Theme file is corrupt"
	end
	local base = TE.Themes[data.Base] or TE.Themes[TE.Order[1]]
	local def = {Name = name, Description = "Custom theme", Dark = base.Dark, Colors = {}, Transparency = {}, Specular = {}}
	for k, v in pairs(base.Colors) do
		def.Colors[k] = v
	end
	for k, hex in pairs(data.Colors or {}) do
		def.Colors[k] = Color3.fromHex(hex)
	end
	for k, v in pairs(base.Transparency) do
		def.Transparency[k] = (data.Transparency or {})[k] or v
	end
	for k, v in pairs(base.Specular) do
		def.Specular[k] = (data.Specular or {})[k] or v
	end
	def.Blur = data.Blur or base.Blur
	def.Glow = data.Glow or base.Glow
	def.Radius = data.Radius or base.Radius
	def.Font = data.Font or base.Font
	TE.Register(def)
	TE.Set(name)
	if data.FontScale then
		A.FontManager.SetScale(data.FontScale)
	end
	return true
end

function ThemeManager:Delete(name)
	self:_ensure()
	self.A.Env.DeleteFile(self:_dir() .. "/" .. name .. ".json")
end

function ThemeManager:List()
	self:_ensure()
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

function ThemeManager:SetDefault(name)
	self:_ensure()
	self.A.Env.WriteFile(self:_dir() .. "/default.txt", name)
end

function ThemeManager:LoadDefault()
	self:_ensure()
	local name = self.A.Env.ReadFile(self:_dir() .. "/default.txt")
	if name and name ~= "" then
		return self:Load(name)
	end
	return false
end

function ThemeManager:_sync()
	local TE, Opt = self.A.ThemeEngine, self.Library.Options
	for _, k in ipairs(self.ColorKeys) do
		local o = Opt["ThemeManager_" .. k]
		if o then
			o:SetValue(TE.Get("Colors." .. k), true)
		end
	end
	local function set(idx, v)
		if Opt[idx] then
			Opt[idx]:SetValue(v, true)
		end
	end
	set("ThemeManager_WindowAlpha", TE.Get("Transparency.Window"))
	set("ThemeManager_SurfaceAlpha", TE.Get("Transparency.Surface"))
	set("ThemeManager_BlurSize", TE.Get("Blur"))
	set("ThemeManager_Glow", TE.Get("Glow"))
	set("ThemeManager_Specular", TE.Get("Specular.Strength"))
	set("ThemeManager_Font", self.A.FontManager.Family)
end

function ThemeManager:ApplyToGroupbox(left, right)
	assert(self.Library, "ThemeManager: call :SetLibrary(Library) first")
	self:_ensure()
	local A, Lib = self.A, self.Library
	local TE = A.ThemeEngine
	right = right or left

	left:AddDropdown("ThemeManager_Theme", {
		Text = "Theme",
		Values = TE.Order,
		Default = TE.Current and TE.Current.Name or "ObsidianGlass",
		Callback = function(v)
			if v and TE.Themes[v] then
				TE.Set(v)
				self:_sync()
			end
		end,
	})
	left:AddDivider("Colours")
	for _, k in ipairs(self.ColorKeys) do
		left:AddLabel(k):AddColorPicker("ThemeManager_" .. k, {
			Default = TE.Get("Colors." .. k),
			Callback = function(c)
				TE.Customize("Colors." .. k, c)
			end,
		})
	end
	left:AddDivider("Material")
	left:AddSlider("ThemeManager_WindowAlpha", {Text = "Window transparency", Min = 0, Max = 1, Default = TE.Get("Transparency.Window"), Rounding = 2, Callback = function(v)
		TE.Customize("Transparency.Window", v)
	end})
	left:AddSlider("ThemeManager_SurfaceAlpha", {Text = "Surface transparency", Min = 0, Max = 1, Default = TE.Get("Transparency.Surface"), Rounding = 2, Callback = function(v)
		TE.Customize("Transparency.Surface", v)
		TE.Customize("Transparency.Surface2", math.min(v + 0.1, 1))
	end})
	left:AddSlider("ThemeManager_BlurSize", {Text = "Background blur", Min = 0, Max = 30, Default = TE.Get("Blur"), Rounding = 0, Callback = function(v)
		TE.Customize("Blur", v)
		A.Blur.Configure(v)
	end})
	left:AddSlider("ThemeManager_Glow", {Text = "Glow", Min = 0, Max = 1.5, Default = TE.Get("Glow"), Rounding = 2, Callback = function(v)
		TE.Customize("Glow", v)
	end})
	left:AddSlider("ThemeManager_Specular", {Text = "Specular rim", Min = 0, Max = 1, Default = TE.Get("Specular.Strength"), Rounding = 2, Callback = function(v)
		TE.Customize("Specular.Strength", v)
	end})
	left:AddDivider("Interface")
	left:AddDropdown("ThemeManager_Font", {Text = "Font", Values = A.FontManager.Order, Default = A.FontManager.Family, Callback = function(v)
		if v then
			A.FontManager.SetFamily(v)
		end
	end})
	left:AddSlider("ThemeManager_FontScale", {Text = "Font scale", Min = 0.8, Max = 1.3, Default = A.FontManager.Scale, Rounding = 2, Callback = function(v)
		A.FontManager.SetScale(v)
	end})
	left:AddDropdown("ThemeManager_Cursor", {Text = "Cursor", Values = A.Cursor.Order, Default = A.Cursor.Current or "DefaultGlass", Callback = function(v)
		if v then
			A.Cursor.Set(v)
		end
	end})
	left:AddToggle("ThemeManager_CursorOn", {Text = "Custom cursor", Default = A.Cursor.Enabled, Callback = function(v)
		A.Cursor.SetEnabled(v)
	end})
	left:AddToggle("ThemeManager_Blur", {Text = "Background blur", Default = A.Blur.Enabled, Callback = function(v)
		A.Blur.SetEnabled(v)
	end})
	left:AddToggle("ThemeManager_Sounds", {Text = "UI sounds", Default = A.Sound.Enabled, Callback = function(v)
		A.Sound.Mute(not v)
	end})

	-- custom themes
	right:AddDivider("Custom themes")
	right:AddInput("ThemeManager_CustomName", {Text = "Theme name", Placeholder = "My theme"})
	right:AddDropdown("ThemeManager_CustomList", {Text = "Saved themes", Values = self:List(), AllowNull = true})
	local function selected()
		return Lib.Options.ThemeManager_CustomList.Value
	end
	right:AddButton({Text = "Save current as new", Func = function()
		local name = Lib.Options.ThemeManager_CustomName.Value
		local ok, err = self:Save(name)
		if ok then
			Lib.Options.ThemeManager_CustomList:SetValues(self:List())
			Lib:Notify({Title = "Theme saved", Description = name, Time = 3, Type = "Success"})
		else
			Lib:Notify({Title = "Could not save", Description = err, Time = 3, Type = "Error"})
		end
	end}):AddButton({Text = "Load", Func = function()
		local n = selected()
		if not n then
			return
		end
		local ok, err = self:Load(n)
		if ok then
			self:_sync()
		else
			Lib:Notify({Title = "Could not load", Description = err, Time = 3, Type = "Error"})
		end
	end})
	right:AddButton({Text = "Overwrite", DoubleClick = true, Func = function()
		local n = selected()
		if n then
			self:Save(n)
			Lib:Notify({Title = "Theme overwritten", Description = n, Time = 3})
		end
	end}):AddButton({Text = "Delete", Risky = true, DoubleClick = true, Func = function()
		local n = selected()
		if n then
			self:Delete(n)
			Lib.Options.ThemeManager_CustomList:SetValues(self:List())
		end
	end})
	right:AddButton({Text = "Refresh list", Func = function()
		Lib.Options.ThemeManager_CustomList:SetValues(self:List())
	end}):AddButton({Text = "Set as default", Func = function()
		local n = selected() or (TE.Current and TE.Current.Name)
		if n then
			self:SetDefault(n)
			Lib:Notify({Title = "Default theme", Description = n, Time = 3})
		end
	end})
end

function ThemeManager:ApplyToTab(tab)
	local left = tab:AddLeftGroupbox("Theme", "Palette")
	local right = tab:AddRightGroupbox("Custom themes", "Folder")
	self:ApplyToGroupbox(left, right)
end

return ThemeManager
