-- Unified input manager: mouse, keyboard, touch and gamepad navigation exposed as signals plus a drag helper.
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Input = {
	Began = A.Signal.new(),
	Changed = A.Signal.new(),
	Ended = A.Signal.new(),
	Nav = A.Signal.new(),
}
A.Input = Input

Input.IsMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled

local PRESS = {
	[Enum.UserInputType.MouseButton1] = true,
	[Enum.UserInputType.Touch] = true,
}

local NAV = {
	[Enum.KeyCode.DPadUp] = "Up",
	[Enum.KeyCode.DPadDown] = "Down",
	[Enum.KeyCode.DPadLeft] = "Left",
	[Enum.KeyCode.DPadRight] = "Right",
	[Enum.KeyCode.ButtonA] = "Select",
	[Enum.KeyCode.ButtonB] = "Back",
	[Enum.KeyCode.ButtonL1] = "TabPrev",
	[Enum.KeyCode.ButtonR1] = "TabNext",
}

function Input.IsPress(i)
	return PRESS[i.UserInputType] == true
end

function Input.IsMove(i)
	return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
end

-- Screen-space position (pixels, top-left origin, inset ignored) of an input or the mouse.
function Input.Pos(input)
	if input and input.UserInputType == Enum.UserInputType.Touch then
		local inset = GuiService:GetGuiInset()
		return Vector2.new(input.Position.X + inset.X, input.Position.Y + inset.Y)
	end
	return UIS:GetMouseLocation()
end

function Input.KeyDown(code)
	return UIS:IsKeyDown(code)
end

-- Generic drag tracking. cb = {Can, Start(pos, input), Move(pos, delta), End(pos, delta)}
function Input.Drag(handle, cb)
	local dragging, start = false, Vector2.zero
	local cMove, cEnd
	local function finish(i)
		if not dragging then
			return
		end
		dragging = false
		if cMove then
			cMove:Disconnect()
			cMove = nil
		end
		if cEnd then
			cEnd:Disconnect()
			cEnd = nil
		end
		if cb.End then
			local p = Input.Pos(i)
			cb.End(p, p - start)
		end
	end
	return handle.InputBegan:Connect(function(i)
		if not PRESS[i.UserInputType] or dragging then
			return
		end
		if cb.Can and not cb.Can() then
			return
		end
		dragging = true
		start = Input.Pos(i)
		if cb.Start then
			cb.Start(start, i)
		end
		cMove = Input.Changed:Connect(function(m)
			if Input.IsMove(m) and cb.Move then
				local p = Input.Pos(m)
				cb.Move(p, p - start)
			end
		end)
		cEnd = Input.Ended:Connect(function(e)
			if PRESS[e.UserInputType] then
				finish(e)
			end
		end)
	end)
end

Library.Maid:Give(UIS.InputBegan:Connect(function(i, g)
	Input.Began:Fire(i, g)
	local n = NAV[i.KeyCode]
	if n then
		Input.Nav:Fire(n)
	end
end))
Library.Maid:Give(UIS.InputChanged:Connect(function(i, g)
	Input.Changed:Fire(i, g)
end))
Library.Maid:Give(UIS.InputEnded:Connect(function(i, g)
	Input.Ended:Fire(i, g)
end))
