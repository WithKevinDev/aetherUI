-- Frosted acrylic grain. Generated procedurally with EditableImage when the engine supports it;
-- silently skipped otherwise.
local Noise = {}
A.Noise = Noise

local cached, tried = nil, false

local function generate()
	local ok, content = pcall(function()
		local AssetService = game:GetService("AssetService")
		local n = 96
		local ei = AssetService:CreateEditableImage({Size = Vector2.new(n, n)})
		local buf = buffer.create(n * n * 4)
		local rng = Random.new(7)
		for i = 0, n * n - 1 do
			local v = rng:NextInteger(90, 255)
			buffer.writeu8(buf, i * 4, v)
			buffer.writeu8(buf, i * 4 + 1, v)
			buffer.writeu8(buf, i * 4 + 2, v)
			buffer.writeu8(buf, i * 4 + 3, rng:NextInteger(0, 255))
		end
		ei:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), buf)
		return Content.fromObject(ei)
	end)
	if ok then
		return content
	end
	return nil
end

function Noise.Texture()
	if not tried then
		tried = true
		cached = generate()
	end
	return cached
end

function Noise.Add(parent, radius, o)
	o = o or {}
	local tex = Noise.Texture()
	if not tex then
		return nil
	end
	local UI = A.UI
	local img = UI.New("ImageLabel", {
		Name = "Noise",
		Size = UDim2.fromScale(1, 1),
		ImageContent = tex,
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(96, 96),
		ImageTransparency = o.Transparency or 0.965,
		ResampleMode = Enum.ResamplerMode.Pixelated,
		ZIndex = 0,
	}, parent)
	UI.Corner(img, radius or 12)
	return img
end
