-- FishyUI / Obsidian compatibility layer: extra Library, Window and Tab calls plus naming aliases.
function Library:Toggle(v)
	local w = Library.Window
	if not w then
		return
	end
	if v == nil then
		w:Toggle()
	else
		w:SetVisible(v)
	end
end

function Library:SetAccentGradient(seq)
	if typeof(seq) ~= "ColorSequence" then
		return
	end
	local kp = seq.Keypoints
	A.ThemeEngine.Customize("Colors.Accent", kp[1].Value)
	A.ThemeEngine.Customize("Colors.Accent2", kp[#kp].Value)
end

local SCHEME_MAP = {
	AccentColor = "Colors.Accent",
	BackgroundColor = "Colors.Background",
	MainColor = "Colors.Surface",
	OutlineColor = "Colors.Stroke",
	FontColor = "Colors.Text",
	Red = "Colors.Danger",
}

function Library:ApplyScheme(t)
	for k, v in pairs(t or {}) do
		if SCHEME_MAP[k] and typeof(v) == "Color3" then
			A.ThemeEngine.Customize(SCHEME_MAP[k], v)
		end
	end
end

function Library:GetScheme()
	return Library.Scheme
end

Library.Language = "en"
Library.LanguageChanged = A.Signal.new()

function Library:SetLanguage(code)
	Library.Language = code
	Library.LanguageChanged:Fire(code)
end

function Library:SetFontFamily(name)
	return A.FontManager.SetFamily(name)
end

function Library:SetSoundEnabled(v)
	A.Sound.Mute(not v)
end

function Library:SetSoundVolume(v)
	A.Sound.SetVolume(v)
end

function Library:SetCursor(style)
	return A.Cursor.Set(style)
end

function Library:FactoryReset()
	A.ThemeEngine.Set("ObsidianGlass")
	A.FontManager.SetFamily("Gotham")
	A.FontManager.SetScale(1)
	A.Sound.Enabled = true
	A.Sound.SetVolume(0.5)
	A.Cursor.Set("DefaultGlass")
	A.Cursor.SetEnabled(true)
	A.Blur.SetEnabled(true)
	Library:SetDPIScale(1)
	A.Density = 1
end

local Window, Tab = A.Window, A.Tab

function Window:SetCornerRadius(r)
	self.Radius = r
	local function fix(frame, rad)
		local c = frame and frame:FindFirstChildOfClass("UICorner")
		if c then
			c.CornerRadius = UDim.new(0, math.max(rad, 0))
		end
	end
	fix(self.Body, r)
	fix(self.Body:FindFirstChild("Specular"), r)
	fix(self.Body:FindFirstChild("Sheen"), r)
	fix(self.Body:FindFirstChild("Inner"), r - 1)
	for i = 1, 4 do
		fix(self.Holder:FindFirstChild("Shadow" .. i), r + i * 4)
	end
end

function Window:SetAlwaysOnTop(v)
	self.Holder.ZIndex = v and 20 or 1
end

function Window:GetTabOrder()
	local out = {}
	for i, t in ipairs(self.TabList) do
		out[i] = t.Name
	end
	return out
end

function Window:SetTabOrder(names)
	local new = {}
	for _, n in ipairs(names) do
		local t = self.Tabs[n]
		if t then
			table.insert(new, t)
		end
	end
	for _, t in ipairs(self.TabList) do
		if not table.find(new, t) then
			table.insert(new, t)
		end
	end
	self.TabList = new
	self.Sidebar:_Relayout()
	self.TabOrderChanged:Fire()
end

function Tab:SelectSection(name)
	for _, g in ipairs(self.Groupboxes) do
		if g.Name == name then
			self.Window:SelectTab(self)
			task.defer(function()
				local y = g.Holder.AbsolutePosition.Y - self.Scroll.AbsolutePosition.Y + self.Scroll.CanvasPosition.Y - 8
				A.Tween.To(self.Scroll, 0.4, {CanvasPosition = Vector2.new(0, math.max(y, 0))})
			end)
			return true
		end
	end
	return false
end

function A.Mixin:AddPalette(idx, info)
	return A.Mixin.AddGradientPalette(self, idx, info)
end
