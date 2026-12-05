-- Hybrid tween driver: TweenService for timed tweens, spring-driven interpolation for physical feel.
local TweenService = game:GetService("TweenService")

local Tween = {}
A.Tween = Tween

local Spring = A.Spring
local owners = setmetatable({}, {__mode = "k"})

function Tween.To(inst, time, props, style, dir)
	local t = TweenService:Create(inst, TweenInfo.new(time or 0.2, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function lerpv(a, b, t)
	local ty = typeof(a)
	if ty == "number" then
		return a + (b - a) * t
	elseif ty == "Color3" or ty == "UDim2" or ty == "Vector2" or ty == "Vector3" or ty == "CFrame" then
		return a:Lerp(b, t)
	end
	return b
end

-- Animates several properties with one alpha spring. A newer call on the same property takes ownership.
function Tween.Spring(inst, props, freq, damp)
	local from, token = {}, {}
	local own = owners[inst]
	if not own then
		own = {}
		owners[inst] = own
	end
	for k in pairs(props) do
		from[k] = inst[k]
		own[k] = token
	end
	local s = Spring.new(0, freq or 9, damp or 0.85)
	s:SetTarget(1)
	s:OnStep(function(a)
		for k, v in pairs(props) do
			if own[k] == token then
				inst[k] = lerpv(from[k], v, a)
			end
		end
	end)
	return s
end

function Tween.Cancel(inst)
	owners[inst] = nil
end
