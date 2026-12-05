-- Optional 3D ViewportFrame preview card (characters / items) with auto-rotate and drag-to-spin.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local VP = setmetatable({}, {__index = A.Base})
VP.__index = VP
A.Elements.ViewportPreview = VP

function VP.New(container, idx, info)
	local UI, TE = A.UI, A.ThemeEngine
	info = info or {}
	local self = A.Base.New(container, "ViewportPreview", idx, info, info.Height or 150)
	setmetatable(self, VP)
	local card = UI.Surface(self.Holder, {Size = UDim2.fromScale(1, 1)}, "Colors.Surface2", "Transparency.Surface2", 10)
	local vf = UI.New("ViewportFrame", {Size = UDim2.fromScale(1, 1), Ambient = Color3.fromRGB(150, 150, 160), LightColor = Color3.fromRGB(255, 255, 255), ZIndex = 2}, card)
	UI.Corner(vf, 10)
	local cam = Instance.new("Camera")
	cam.FieldOfView = info.Fov or 40
	vf.CurrentCamera = cam
	cam.Parent = vf
	self.Viewport, self.Camera = vf, cam
	self.Angle = 0
	self.AutoRotate = info.AutoRotate ~= false
	self.Empty = UI.Label(card, "No preview", "Small", 12, "Colors.SubText", {TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 1})
	A.Input.Drag(vf, {
		Move = function(_, d)
			self.Angle = self._startAngle + d.X * 0.012
		end,
		Start = function()
			self._startAngle = self.Angle
			self.Dragging = true
		end,
		End = function()
			self.Dragging = false
		end,
	})
	self.Maid:Give(RunService.Heartbeat:Connect(function(dt)
		if not self.Model or not vf.Visible or vf.AbsoluteSize.X <= 0 then
			return
		end
		if self.AutoRotate and not self.Dragging then
			self.Angle = self.Angle + dt * 0.8
		end
		local c = self.Center
		cam.CFrame = CFrame.lookAt(c + CFrame.Angles(0, self.Angle, 0):VectorToWorldSpace(Vector3.new(0, self.Radius * 0.15, self.Dist)), c)
	end))
	self:SetObject(info.Object)
	return self
end

function VP:SetObject(obj)
	if self.Model then
		self.Model:Destroy()
		self.Model = nil
	end
	if obj == "LocalPlayer" then
		local ch = Players.LocalPlayer and Players.LocalPlayer.Character
		obj = ch
	end
	if typeof(obj) ~= "Instance" then
		self.Empty.Visible = true
		return
	end
	local old = obj.Archivable
	obj.Archivable = true
	local ok, clone = pcall(function()
		return obj:Clone()
	end)
	obj.Archivable = old
	if not ok or not clone then
		self.Empty.Visible = true
		return
	end
	for _, d in ipairs(clone:GetDescendants()) do
		if d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	clone.Parent = self.Viewport
	self.Model = clone
	local cf, size
	if clone:IsA("Model") then
		cf, size = clone:GetBoundingBox()
	elseif clone:IsA("BasePart") then
		cf, size = clone.CFrame, clone.Size
	else
		self.Empty.Visible = true
		return
	end
	self.Center = cf.Position
	self.Radius = size.Magnitude / 2
	self.Dist = self.Radius / math.tan(math.rad(self.Camera.FieldOfView / 2)) * 0.9
	self.Empty.Visible = false
end

function A.Mixin:AddViewportPreview(idx, info)
	return VP.New(self, idx, info)
end
