-- Dynamic Lighting blur + depth-of-field controller that scales smoothly with window visibility.
local Lighting = game:GetService("Lighting")

local Blur = {Strength = 14, DepthScale = 0.35, Enabled = true, Target = 0}
A.Blur = Blur

local blur, dof, spring

local function ensure()
	if blur then
		return
	end
	blur = Instance.new("BlurEffect")
	blur.Name = "AetherBlur"
	blur.Size = 0
	blur.Parent = Lighting
	dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "AetherDoF"
	dof.FarIntensity = 0
	dof.NearIntensity = 0
	dof.FocusDistance = 0
	dof.InFocusRadius = 0
	dof.Enabled = false
	dof.Parent = Lighting
	Library.Maid:Give(blur)
	Library.Maid:Give(dof)
	spring = A.Spring.new(0, 7, 1)
	spring:OnStep(function(v)
		blur.Size = v * Blur.Strength
		dof.FarIntensity = v * Blur.DepthScale
		dof.Enabled = v > 0.02 and Blur.DepthScale > 0
	end)
	A.ThemeEngine.Changed:Connect(function()
		local cur = A.ThemeEngine.Current
		if cur and cur.Blur then
			Blur.Strength = cur.Blur
			spring:SetTarget(spring.Target)
		end
	end)
	local cur = A.ThemeEngine.Current
	if cur and cur.Blur then
		Blur.Strength = cur.Blur
	end
end

function Blur.SetVisible(v)
	if not Blur.Enabled then
		v = false
	end
	ensure()
	Blur.Target = v and 1 or 0
	spring:SetTarget(Blur.Target)
end

function Blur.SetEnabled(v)
	Blur.Enabled = v
	Blur.SetVisible(v and Blur.Target == 1)
end

function Blur.Configure(strength, depthScale)
	Blur.Strength = strength or Blur.Strength
	Blur.DepthScale = depthScale or Blur.DepthScale
	if spring then
		spring:SetTarget(spring.Target)
	end
end
