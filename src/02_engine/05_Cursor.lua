-- Custom cursor engine: draws a themed cursor while the mouse is over registered UI regions.
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local Cursor = {Defs = {}, Order = {}, Enabled = true, Regions = {}, Current = nil}
A.Cursor = Cursor

local gui, holder, conn, shown
local hotspot = Vector2.zero
local hideOnly = false

function Cursor.Register(name, def)
	if not Cursor.Defs[name] then
		table.insert(Cursor.Order, name)
	end
	Cursor.Defs[name] = def
end

local function ensure()
	if gui then
		return
	end
	gui = A.Env.NewScreenGui("AetherCursor", 2000)
	holder = A.UI.New("Frame", {Name = "Cursor", Size = UDim2.fromOffset(0, 0), ZIndex = 100, Visible = false}, gui)
end

local function show(v)
	shown = v
	if holder then
		holder.Visible = v and not hideOnly
	end
	UIS.MouseIconEnabled = not v
end

function Cursor.Set(name)
	local def = Cursor.Defs[name]
	if not def then
		return false
	end
	ensure()
	Cursor.Current = name
	holder:ClearAllChildren()
	hotspot = def.Hotspot or Vector2.zero
	hideOnly = def.Hidden == true
	if def.Build then
		def.Build(holder)
	end
	if shown then
		show(true)
	end
	return true
end

function Cursor.Start()
	if conn or A.Input.IsMobile then
		return
	end
	ensure()
	if not Cursor.Current then
		Cursor.Set("DefaultGlass")
	end
	conn = RunService.RenderStepped:Connect(function()
		if not Cursor.Enabled then
			if shown then
				show(false)
			end
			return
		end
		local m = UIS:GetMouseLocation()
		local over = false
		for f in pairs(Cursor.Regions) do
			if f.Visible then
				local p, s = f.AbsolutePosition, f.AbsoluteSize
				if m.X >= p.X and m.X <= p.X + s.X and m.Y >= p.Y and m.Y <= p.Y + s.Y then
					over = true
					break
				end
			end
		end
		if over ~= (shown == true) then
			show(over)
		end
		if over then
			holder.Position = UDim2.fromOffset(m.X - hotspot.X, m.Y - hotspot.Y)
		end
	end)
	Library.Maid:Give(function()
		if conn then
			conn:Disconnect()
			conn = nil
		end
		UIS.MouseIconEnabled = true
	end)
end

function Cursor.Attach(frame)
	Cursor.Regions[frame] = true
	frame.Destroying:Connect(function()
		Cursor.Regions[frame] = nil
	end)
	Cursor.Start()
end

function Cursor.SetEnabled(v)
	Cursor.Enabled = v
end
