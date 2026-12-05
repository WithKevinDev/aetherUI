-- Shared element wrapper: flag registration, visibility, disabling, change signals, tooltip, right-click menu.
local Base = {}
Base.__index = Base
A.Base = Base

local STORE = {Toggle = "Toggles", Checkbox = "Toggles", Label = "Labels", Button = "Buttons"}

function Base.New(container, kind, idx, info, height)
	local UI = A.UI
	info = info or {}
	local self = setmetatable({}, Base)
	self.Kind, self.Idx, self.Info = kind, idx, info
	self.Container, self.Tab = container, container.Tab
	self.Maid = A.Maid.new()
	self.Changed = A.Signal.new()
	self.Text = info.Text
	self.Disabled = info.Disabled == true
	self.Visible = info.Visible ~= false
	self.Callback = info.Callback or info.Func
	local props = {
		Name = kind .. (idx and ("_" .. tostring(idx)) or ""),
		Size = UDim2.new(1, 0, 0, height),
		LayoutOrder = container:_NextOrder(),
		Visible = self.Visible,
	}
	if height == 0 then
		props.AutomaticSize = Enum.AutomaticSize.Y
	end
	self.Holder = UI.New("Frame", props, container.Container)
	if idx ~= nil then
		local store = Library[STORE[kind] or "Options"]
		store[idx] = self
	end
	self.Entry = {Name = info.Text or idx or kind, Element = self, Tab = self.Tab, Kind = kind}
	if self.Tab and info.Text and kind ~= "Divider" and kind ~= "Paragraph" then
		table.insert(Library.Registry.Elements, self.Entry)
	end
	if info.Tooltip then
		A.Tooltip.Attach(self.Holder, info.Tooltip)
	end
	if self.Disabled then
		self:SetDisabled(true)
	end
	return self
end

function Base:SetVisible(v)
	self.Visible = v
	self.Holder.Visible = v
end

function Base:SetDisabled(d)
	self.Disabled = d
	if d and not self._shade then
		local s = A.UI.New("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.45, ZIndex = 50, Active = true}, self.Holder)
		A.ThemeEngine.Bind(s, "BackgroundColor3", "Colors.Background")
		self._shade = s
	end
	if self._shade then
		self._shade.Visible = d
	end
end

function Base:SetText(t)
	self.Text = t
	self.Entry.Name = t
	if self.Label and self.Label:IsA("TextLabel") then
		self.Label.Text = t
	end
end

function Base:SetTooltip(t)
	A.Tooltip.Attach(self.Holder, t)
end

function Base:OnChanged(fn)
	return self.Changed:Connect(fn)
end

function Base:_Emit(...)
	if self.Callback then
		local ok, err = pcall(self.Callback, ...)
		if not ok then
			warn("[AetherUI] callback error (" .. tostring(self.Idx or self.Text) .. "): " .. tostring(err))
		end
	end
	self.Changed:Fire(...)
end

function Base:_Display()
	return tostring(self.Value)
end

function Base:EnableMenu(hit, canPin)
	hit.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton2 then
			return
		end
		local items = {}
		if canPin then
			items[#items + 1] = {Text = "Pin to HUD", Callback = function()
				A.PinnedControlPod.Pin(self)
			end}
		end
		items[#items + 1] = {Text = "Copy value", Callback = function()
			A.Env.SetClipboard(self:_Display())
			Library:Notify({Title = "Copied", Description = self:_Display(), Time = 1.5})
		end}
		items[#items + 1] = {Text = "Reset to default", Disabled = self.Reset == nil, Callback = function()
			if self.Reset then
				self:Reset()
			end
		end}
		A.ContextMenu.Open(A.Input.Pos(i), items)
	end)
end

function Base:Flash()
	local UI = A.UI
	local f = UI.New("Frame", {Position = UDim2.fromOffset(-4, -2), Size = UDim2.new(1, 8, 1, 4), BackgroundTransparency = 0.6, ZIndex = 60}, self.Holder)
	UI.Corner(f, 8)
	A.ThemeEngine.Bind(f, "BackgroundColor3", "Colors.Accent")
	A.Tween.To(f, 0.9, {BackgroundTransparency = 1})
	game:GetService("Debris"):AddItem(f, 1)
end

-- Right-aligned row for inline addons (key pickers, colour swatches).
function Base:GetAddonHost(rightInset)
	if self.AddonHost then
		return self.AddonHost
	end
	local UI = A.UI
	local host = UI.New("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -(rightInset or 0), 0.5, 0),
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = 4,
	}, self.Holder)
	UI.List(host, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
	self.AddonHost = host
	return host
end

function Base:Destroy()
	self.Maid:Clean()
	for i, e in ipairs(Library.Registry.Elements) do
		if e == self.Entry then
			table.remove(Library.Registry.Elements, i)
			break
		end
	end
	if self.Idx ~= nil then
		local store = Library[STORE[self.Kind] or "Options"]
		if store[self.Idx] == self then
			store[self.Idx] = nil
		end
	end
	self.Holder:Destroy()
end

function A.Mixin:AddBlank(h)
	local f = A.UI.New("Frame", {Size = UDim2.new(1, 0, 0, h or 8), LayoutOrder = self:_NextOrder()}, self.Container)
	return f
end
