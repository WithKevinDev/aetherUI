-- Safe executor / Studio environment layer. Every executor-only function is probed with type() and wrapped in pcall.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local Env = {}
A.Env = Env

local function safe(f, ...)
	if type(f) ~= "function" then
		return false
	end
	return pcall(f, ...)
end

Env.IsStudio = RunService:IsStudio()
Env.Executor = Env.IsStudio and "Roblox Studio" or "Roblox"
do
	local ok, name = safe(identifyexecutor)
	if ok and name then
		Env.Executor = tostring(name)
	end
end

Env.Has = {
	gethui = type(gethui) == "function",
	protect = (type(syn) == "table" and type(syn.protect_gui) == "function") or type(protectgui) == "function",
	writefile = type(writefile) == "function",
	readfile = type(readfile) == "function",
	isfile = type(isfile) == "function",
	isfolder = type(isfolder) == "function",
	makefolder = type(makefolder) == "function",
	listfiles = type(listfiles) == "function",
	delfile = type(delfile) == "function",
	getcustomasset = type(getcustomasset) == "function" or type(getsynasset) == "function",
	setclipboard = type(setclipboard) == "function" or type(toclipboard) == "function",
}
Env.Persistent = Env.Has.writefile and Env.Has.readfile

-- In-memory file system used when the real one is missing (Roblox Studio, restricted executors).
local mem = {files = {}, folders = {}}

function Env.WriteFile(path, data)
	if Env.Has.writefile then
		local ok = safe(writefile, path, data)
		if ok then
			return true
		end
	end
	mem.files[path] = data
	return true
end

function Env.IsFile(path)
	if Env.Has.isfile then
		local ok, r = safe(isfile, path)
		if ok then
			return r == true
		end
	end
	return mem.files[path] ~= nil
end

function Env.ReadFile(path)
	if Env.Has.readfile and Env.IsFile(path) then
		local ok, data = safe(readfile, path)
		if ok then
			return data
		end
	end
	return mem.files[path]
end

function Env.IsFolder(path)
	if Env.Has.isfolder then
		local ok, r = safe(isfolder, path)
		if ok then
			return r == true
		end
	end
	return mem.folders[path] == true
end

function Env.MakeFolder(path)
	if Env.IsFolder(path) then
		return
	end
	if Env.Has.makefolder then
		safe(makefolder, path)
	end
	mem.folders[path] = true
end

function Env.ListFiles(path)
	if Env.Has.listfiles then
		local ok, r = safe(listfiles, path)
		if ok and type(r) == "table" then
			return r
		end
	end
	local out = {}
	for p in pairs(mem.files) do
		if string.sub(p, 1, #path) == path then
			out[#out + 1] = p
		end
	end
	return out
end

function Env.DeleteFile(path)
	if Env.Has.delfile then
		safe(delfile, path)
	end
	mem.files[path] = nil
end

function Env.GetCustomAsset(path)
	local fn = (type(getcustomasset) == "function" and getcustomasset) or (type(getsynasset) == "function" and getsynasset)
	if not fn then
		return nil
	end
	local ok, res = pcall(fn, path)
	if ok then
		return res
	end
	return nil
end

function Env.SetClipboard(text)
	local fn = (type(setclipboard) == "function" and setclipboard) or (type(toclipboard) == "function" and toclipboard)
	if fn then
		return (pcall(fn, tostring(text)))
	end
	if type(Clipboard) == "table" and type(Clipboard.set) == "function" then
		return (pcall(Clipboard.set, tostring(text)))
	end
	return false
end

function Env.HttpGet(url)
	local ok, res = pcall(function()
		return game:HttpGet(url)
	end)
	if ok then
		return res
	end
	return nil
end

function Env.ProtectGui(gui)
	if type(syn) == "table" and type(syn.protect_gui) == "function" then
		safe(syn.protect_gui, gui)
	elseif type(protectgui) == "function" then
		safe(protectgui, gui)
	end
end

function Env.GuiParent()
	if Env.Has.gethui then
		local ok, h = safe(gethui)
		if ok and typeof(h) == "Instance" then
			return h, "gethui"
		end
	end
	local okc = pcall(function()
		local probe = Instance.new("Folder")
		probe.Parent = CoreGui
		probe:Destroy()
	end)
	if okc then
		return CoreGui, "CoreGui"
	end
	local lp = Players.LocalPlayer
	if lp then
		return lp:WaitForChild("PlayerGui"), "PlayerGui"
	end
	return nil, "none"
end

function Env.NewScreenGui(name, order)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = order or 100
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.None
	end)
	Env.ProtectGui(gui)
	local parent = Env.GuiParent()
	if parent then
		gui.Parent = parent
	end
	if Library.Maid then
		Library.Maid:Give(gui)
	end
	return gui
end
