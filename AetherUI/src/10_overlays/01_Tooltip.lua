-- Cursor-following glass tooltip with smart screen-edge clamping.
local UIS = game:GetService("UserInputService")

local TT = {}
A.Tooltip = TT

local glass, label
local token = 0
local shown = false

local function ensure()
	if glass then
		return
	end
	local UI, Gui = A.UI, A.Gui
	glass = A.NineSlice.Create(Gui.Layer("Popups"), {Name = "Tooltip", Size = UDim2.new(0, 0, 0, 0), Radius = 8, Shadow = false, ZIndex = 60, Specular = false})
	glass.Holder.AutomaticSize = Enum.AutomaticSize.XY
	glass.Body.Size = UDim2.new(0, 0, 0, 0)
	glass.Body.AutomaticSize = Enum.AutomaticSize.XY
	glass.Holder.Visible = false
	UI.Padding(glass.Body, 9, 6, 9, 6)
	label = UI.Label(glass.Body, "", "Body", 12, "Colors.Text", {
		Size = UDim2.new(0, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		ZIndex = 3,
	})
	UI.New("UISizeConstraint", {MaxSize = Vector2.new(260, math.huge)}, label)
end

local function place()
	if not glass then
		return
	end
	local Gui = A.Gui
	local m = Gui.ToLocal(UIS:GetMouseLocation())
	local sz = Gui.ToLocal(glass.Holder.AbsoluteSize)
	local vp = Gui.ViewportSize()
	local x, y = m.X + 14, m.Y + 18
	if x + sz.X > vp.X - 6 then
		x = m.X - sz.X - 10
	end
	if y + sz.Y > vp.Y - 6 then
		y = m.Y - sz.Y - 12
	end
	glass.Holder.Position = UDim2.fromOffset(math.max(x, 4), math.max(y, 4))
end

function TT.Hide()
	token = token + 1
	shown = false
	if glass then
		glass.Holder.Visible = false
	end
end

local stores = setmetatable({}, {__mode = "k"})

function TT.Attach(obj, text)
	if stores[obj] then
		stores[obj].text = text
		return
	end
	local store = {text = text}
	stores[obj] = store
	obj.MouseEnter:Connect(function()
		token = token + 1
		local mine = token
		task.delay(0.35, function()
			if mine ~= token or Library.Unloaded then
				return
			end
			local t = store.text
			if type(t) == "function" then
				t = t()
			end
			if not t or t == "" then
				return
			end
			ensure()
			label.Text = tostring(t)
			glass.Holder.Visible = true
			shown = true
			task.defer(place)
		end)
	end)
	obj.MouseMoved:Connect(function()
		if shown then
			place()
		end
	end)
	obj.MouseLeave:Connect(TT.Hide)
	obj.Destroying:Connect(function()
		if shown then
			TT.Hide()
		end
	end)
end

function TT.Set(obj, text)
	TT.Attach(obj, text)
end

function Library:AddToolTip(text, obj)
	TT.Attach(obj, text)
end
