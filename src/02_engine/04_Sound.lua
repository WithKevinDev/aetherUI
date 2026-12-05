-- Asset-driven UI sound engine. Ships with empty slots (no third-party asset ids are bundled);
-- register your own ids with Library.Internal.Sound.SetAsset("Tick", 123456789).
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local Sound = {
	Enabled = true,
	Volume = 0.5,
	Assets = {Tick = "", Click = "", Toggle = "", Sweep = "", Chime = "", Error = ""},
	_last = {},
}
A.Sound = Sound

local folder

local function root()
	if folder and folder.Parent then
		return folder
	end
	folder = Instance.new("Folder")
	folder.Name = "AetherUI_Sounds"
	folder.Parent = SoundService
	Library.Maid:Give(folder)
	return folder
end

function Sound.SetAsset(name, id)
	if type(id) == "number" then
		id = "rbxassetid://" .. id
	end
	Sound.Assets[name] = id or ""
end

function Sound.Play(name, opts)
	if not Sound.Enabled or Library.Unloaded then
		return
	end
	local id = Sound.Assets[name]
	if not id or id == "" then
		return
	end
	opts = opts or {}
	local now = os.clock()
	if Sound._last[name] and now - Sound._last[name] < (opts.MinGap or 0.03) then
		return
	end
	Sound._last[name] = now
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = (opts.Volume or 1) * Sound.Volume
	s.PlaybackSpeed = (opts.Pitch or 1) * (1 + (math.random() - 0.5) * (opts.Jitter or 0))
	s.Parent = root()
	s:Play()
	Debris:AddItem(s, 4)
end

-- Slider micro-grain: pitch follows the slider position.
function Sound.Grain(alpha)
	Sound.Play("Tick", {Pitch = 0.8 + alpha * 0.8, Volume = 0.35, MinGap = 0.035, Jitter = 0.04})
end

function Sound.Mute(b)
	Sound.Enabled = not b
end

function Sound.SetVolume(v)
	Sound.Volume = A.Math.Clamp(v, 0, 1)
end
