-- Inline keybind badge: Toggle / Hold / Always modes, mouse buttons, right-click mode menu, keybind-list registry.
local KP = {}
KP.__index = KP
A.KeyPicker = KP

local SHORT = {LeftShift = "LShift", RightShift = "RShift", LeftControl = "LCtrl", RightControl = "RCtrl", LeftAlt = "LAlt", RightAlt = "RAlt", Return = "Enter", Backspace = "Bksp", Escape = "Esc"}
local MOUSE = {MB1 = Enum.UserInputType.MouseButton1, MB2 = Enum.UserInputType.MouseButton2, MB3 = Enum.UserInputType.MouseButton3}

function KP.New(parent, idx, info)
	local UI = A.UI
	info = info or {}
	local self = setmetatable({}, KP)
	self.Idx, self.Parent, self.Info = idx, parent, info
	self.Kind = "KeyPicker"
	self.Value = info.Default or "None"
	self.Mode = info.Mode or "Toggle"
	self.Text = info.Text or parent.Text or tostring(idx)
	self.NoUI = info.NoUI == true
	self.State = false
	self.Picking = false
	self.SyncToggle = info.SyncToggleState == true and (parent.Kind == "Toggle" or parent.Kind == "Checkbox")
	self.Changed = A.Signal.new()
	self.Clicked = A.Signal.new()
	self.Callback = info.Callback
	self.ChangedCallback = info.ChangedCallback
	self.Maid = A.Maid.new()

	local host = parent:GetAddonHost(parent.IsCheckbox and 30 or 48)
	local btn = UI.New("TextButton", {Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 5, LayoutOrder = 2}, host)
	local bg = UI.Surface(btn, {Size = UDim2.fromScale(1, 1)}, "Colors.Surface2", "Transparency.Surface2", 5)
	bg.AutomaticSize = Enum.AutomaticSize.None
	local pad = UI.New("UIPadding", {PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7)}, btn)
	self.Label = UI.Label(btn, "", "Mono", 11, "Colors.SubText", {Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, TextTruncate = Enum.TextTruncate.None, ZIndex = 6})
	self.Button = btn
	self:_Paint()

	btn.MouseButton1Click:Connect(function()
		if self.Picking then
			return
		end
		self:_Pick()
	end)
	btn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton2 then
			local items = {}
			for _, m in ipairs({"Always", "Toggle", "Hold"}) do
				items[#items + 1] = {Text = (self.Mode == m and "\u{2022} " or "   ") .. m, Callback = function()
					self:SetMode(m)
				end}
			end
			A.ContextMenu.Open(A.Input.Pos(i), items)
		end
	end)

	self.Maid:Give(A.Input.Began:Connect(function(input)
		if self.Picking or Library.IsTyping() then
			return
		end
		if self:_Matches(input) then
			if self.Mode == "Toggle" then
				self:SetState(not self.State)
			elseif self.Mode == "Hold" then
				self:SetState(true)
			end
			self.Clicked:Fire(self.State)
		end
	end))
	self.Maid:Give(A.Input.Ended:Connect(function(input)
		if self.Mode == "Hold" and self:_Matches(input) then
			self:SetState(false)
		end
	end))
	if self.SyncToggle then
		parent:OnChanged(function(v)
			if self._syncing then
				return
			end
			self.State = v
		end)
		self.State = parent.Value
	end
	if self.Mode == "Always" then
		self.State = true
	end
	if idx ~= nil then
		Library.Options[idx] = self
	end
	table.insert(A.KeyPickers, self)
	return self
end

function KP:_Matches(input)
	local v = self.Value
	if v == "None" then
		return false
	end
	if MOUSE[v] then
		return input.UserInputType == MOUSE[v]
	end
	return input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode.Name == v
end

function KP:_Paint()
	local v = self.Picking and "..." or (SHORT[self.Value] or self.Value)
	self.Label.Text = v
end

function KP:_Pick()
	self.Picking = true
	self:_Paint()
	local armed = os.clock() + 0.15
	local conn
	conn = A.Input.Began:Connect(function(i)
		if os.clock() < armed then
			return
		end
		local key
		if i.UserInputType == Enum.UserInputType.Keyboard then
			key = (i.KeyCode == Enum.KeyCode.Escape) and "None" or i.KeyCode.Name
		else
			for name, t in pairs(MOUSE) do
				if i.UserInputType == t then
					key = name
				end
			end
		end
		if key then
			conn:Disconnect()
			self.Picking = false
			self:SetValue({key, self.Mode})
		end
	end)
end

function KP:SetState(b)
	if self.State == b then
		return
	end
	self.State = b
	if self.SyncToggle then
		self._syncing = true
		self.Parent:SetValue(b)
		self._syncing = false
	end
	if self.Callback then
		pcall(self.Callback, b)
	end
end

function KP:GetState()
	if self.SyncToggle then
		return self.Parent.Value
	end
	return self.State
end

function KP:SetMode(m)
	self.Mode = m
	if m == "Always" then
		self:SetState(true)
	elseif m == "Hold" then
		self.State = false
	end
	self.Changed:Fire(self.Value, m)
end

function KP:SetValue(v)
	local key, mode = v, nil
	if type(v) == "table" then
		key, mode = v[1], v[2]
	end
	self.Value = key or "None"
	if mode then
		self.Mode = mode
	end
	self:_Paint()
	if self.ChangedCallback then
		pcall(self.ChangedCallback, self.Value)
	end
	self.Changed:Fire(self.Value, self.Mode)
end

function KP:OnClick(fn)
	return self.Clicked:Connect(fn)
end

function KP:OnChanged(fn)
	return self.Changed:Connect(fn)
end

function KP:DoClick()
	self:SetState(not self.State)
end

function KP:Destroy()
	self.Maid:Clean()
	local i = table.find(A.KeyPickers, self)
	if i then
		table.remove(A.KeyPickers, i)
	end
	self.Button:Destroy()
end

function A.Base:AddKeyPicker(idx, info)
	return KP.New(self, idx, info)
end
