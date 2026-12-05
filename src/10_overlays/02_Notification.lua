-- Spring-stacked toast notifications with progress bar, type icons and 4-corner positioning.
local Debris = game:GetService("Debris")

local N = {Lists = {TopLeft = {}, TopRight = {}, BottomLeft = {}, BottomRight = {}}, Corner = "TopRight"}
A.Notification = N

local TYPES = {
	Info = {"Info", "Colors.Accent"},
	Success = {"Check", "Colors.Success"},
	Warning = {"Alert", "Colors.Warning"},
	Error = {"X", "Colors.Danger"},
}

local WIDTH, GAP, MARGIN = 290, 8, 14

local function relayout(corner)
	local list = N.Lists[corner]
	local bottom = string.find(corner, "Bottom") ~= nil
	local y = MARGIN
	for i = #list, 1, -1 do
		local it = list[i]
		it.TargetY = y
		it.YSpring:SetTarget(y)
		y = y + A.Gui.ToLocal(it.Holder.AbsoluteSize).Y + GAP
	end
end

function Library:SetNotifySide(side)
	N.Corner = (side == "Left") and "TopLeft" or "TopRight"
end

function Library:SetNotifyCorner(corner)
	if N.Lists[corner] then
		N.Corner = corner
	end
end

function Library:Notify(a, b, c)
	if Library.Unloaded then
		return nil
	end
	local UI, TE, Gui, Spring = A.UI, A.ThemeEngine, A.Gui, A.Spring
	local o = type(a) == "table" and a or {Description = tostring(a), Time = b, SoundId = c}
	local typ = TYPES[o.Type or "Info"] or TYPES.Info
	local duration = type(o.Time) == "number" and o.Time or 4
	local corner = o.Position or N.Corner
	if not N.Lists[corner] then
		corner = "TopRight"
	end
	local right = string.find(corner, "Right") ~= nil
	local bottom = string.find(corner, "Bottom") ~= nil
	local glass = A.NineSlice.Create(Gui.Layer("Toasts"), {
		Name = "Toast",
		Size = UDim2.new(0, WIDTH, 0, 0),
		Auto = true,
		Radius = 12,
		AnchorPoint = Vector2.new(right and 1 or 0, bottom and 1 or 0),
	})
	local holder, body = glass.Holder, glass.Body
	local it = {Holder = holder, Corner = corner, TargetY = MARGIN}
	UI.Padding(body, 14, 11, 14, 13)
	UI.List(body, 3)
	local head = UI.New("Frame", {Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 1}, body)
	local x = 0
	local icon = A.Icons.Create(head, typ[1], 16, typ[2], {Position = UDim2.fromOffset(0, 1)})
	if icon then
		x = 24
	end
	UI.Label(head, o.Title or "Notification", "Bold", 13, "Colors.Text", {Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -x, 1, 0)})
	if o.Description and o.Description ~= "" then
		UI.Label(body, o.Description, "Small", 12, "Colors.SubText", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.None,
			TextYAlignment = Enum.TextYAlignment.Top,
			LayoutOrder = 2,
		})
	end
	local bar = UI.New("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -3), Size = UDim2.new(1, -20, 0, 2), BackgroundTransparency = 0.2, ZIndex = 5}, body)
	UI.Corner(bar, "full")
	TE.Bind(bar, "BackgroundColor3", typ[2])
	UI.New("UIPadding", {}, bar)

	it.YSpring = Spring.new(-120, 9, 0.8)
	it.XSpring = Spring.new(WIDTH + 40, 10, 0.85)
	local function pos()
		local ox = right and (-MARGIN + it.XSpring.Value) or (MARGIN - it.XSpring.Value)
		local oy = it.YSpring.Value
		holder.Position = UDim2.new(right and 1 or 0, ox, bottom and 1 or 0, bottom and -oy or oy)
	end
	it.YSpring:OnStep(pos)
	it.XSpring:OnStep(pos)
	pos()

	local list = N.Lists[corner]
	table.insert(list, it)
	it.YSpring:Snap(-holder.AbsoluteSize.Y - 40)
	it.XSpring:SetTarget(0)
	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		relayout(corner)
	end)
	relayout(corner)
	A.Sound.Play("Chime")

	local closing = false
	function it.Destroy()
		if closing then
			return
		end
		closing = true
		local i = table.find(list, it)
		if i then
			table.remove(list, i)
		end
		it.XSpring:SetTarget(WIDTH + 40)
		it.XSpring:OnSleep(function()
			holder:Destroy()
		end)
		relayout(corner)
		Debris:AddItem(holder, 1.5)
	end
	local hit = UI.New("TextButton", {Size = UDim2.fromScale(1, 1), ZIndex = 10}, body)
	hit.MouseButton1Click:Connect(it.Destroy)
	bar.Size = UDim2.new(1, -20, 0, 2)
	A.Tween.To(bar, duration, {Size = UDim2.new(0, 0, 0, 2)}, Enum.EasingStyle.Linear, Enum.EasingDirection.In)
	task.delay(duration, it.Destroy)
	return it
end
