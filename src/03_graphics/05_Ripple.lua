-- Material/iOS radial click ripple and a hover spotlight that follows the pointer.
local Debris = game:GetService("Debris")
local UIS = game:GetService("UserInputService")

local Ripple = {}
A.Ripple = Ripple

function Ripple.Attach(btn, o)
	o = o or {}
	local UI, Gui = A.UI, A.Gui
	local clip = UI.New("Frame", {Name = "Ripples", Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = o.ZIndex or 5}, btn)
	UI.Corner(clip, o.Radius or 8)
	local spot
	if o.Spotlight ~= false then
		spot = UI.New("Frame", {
			Size = UDim2.fromOffset(110, 110),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = o.Color or Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
		}, clip)
		UI.Corner(spot, "full")
		btn.MouseMoved:Connect(function()
			local lp = Gui.ToLocal(UIS:GetMouseLocation() - clip.AbsolutePosition)
			spot.Position = UDim2.fromOffset(lp.X, lp.Y)
		end)
		btn.MouseEnter:Connect(function()
			A.Tween.To(spot, 0.2, {BackgroundTransparency = 0.93})
		end)
		btn.MouseLeave:Connect(function()
			A.Tween.To(spot, 0.25, {BackgroundTransparency = 1})
		end)
	end
	btn.InputBegan:Connect(function(i)
		if not A.Input.IsPress(i) then
			return
		end
		local lp = Gui.ToLocal(A.Input.Pos(i) - clip.AbsolutePosition)
		local sz = Gui.ToLocal(clip.AbsoluteSize)
		local d = math.max(sz.X, sz.Y) * 2.4
		local c = UI.New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(lp.X, lp.Y),
			Size = UDim2.fromOffset(0, 0),
			BackgroundColor3 = o.Color or Color3.new(1, 1, 1),
			BackgroundTransparency = 0.78,
		}, clip)
		UI.Corner(c, "full")
		A.Tween.To(c, o.Duration or 0.55, {Size = UDim2.fromOffset(d, d), BackgroundTransparency = 1}, Enum.EasingStyle.Quad)
		Debris:AddItem(c, 0.7)
	end)
	return clip
end
