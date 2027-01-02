--!nocheck
--[[
	Builds the whole game into one file that Roblox Studio opens.
	From the top of the repository:  lune run roblox/tools/place.luau
	To have the playtest robots in it as well:  lune run roblox/tools/place.luau somewhere.rbxl robots
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Instance, Enum = roblox.Instance, roblox.Enum
local out = process.args[1] or "roblox/Broad Street.rbxl"

local game = Instance.new("DataModel")
local function service(name)
	return game:GetService(name)
end
--- Settings that some versions of Roblox do not have are skipped, with a word about it.
local function set(i, props)
	for k, v in props do
		if not pcall(function() i[k] = v end) then print("no such setting here:", i.ClassName, k) end
	end
	return i
end
local function make(class, name, parent, props)
	local i = Instance.new(class)
	i.Name = name
	if props then set(i, props) end
	i.Parent = parent
	return i
end

-- ---------------------------------------------------------------- scripts
local KIND = { client = "LocalScript", server = "Script" }
local scripted = 0
local function fill(dir, into)
	for _, file in fs.readDir(dir) do
		local at = dir .. "/" .. file
		if fs.isDir(at) then
			fill(at, make("Folder", file, into))
		elseif file:sub(-5) == ".luau" then
			local base = file:sub(1, -6)
			local name, kind = base:match("^(.+)%.(%a+)$")
			local s = Instance.new(KIND[kind] or "ModuleScript")
			s.Name = if KIND[kind] then name else base
			s.Source = fs.readFile(at)
			s.Parent = into
			scripted += 1
		end
	end
end

local replicated, serverside = service("ReplicatedStorage"), service("ServerScriptService")
fill("roblox/src/shared", make("Folder", "Shared", replicated))
fill("roblox/build/Rules", make("Folder", "Rules", replicated))
if process.args[2] == "robots" then fill("roblox/build/Robots", make("Folder", "Robots", replicated)) end
fill("roblox/src/server", serverside)
fill("roblox/src/first", service("ReplicatedFirst"))
fill("roblox/build/First", service("ReplicatedFirst"))
local scripts = service("StarterPlayer"):FindFirstChild("StarterPlayerScripts") or make("StarterPlayerScripts", "StarterPlayerScripts", service("StarterPlayer"))
local client = make("Folder", "Client", scripts)
fill("roblox/src/client", client)
-- the code that puts the browser version on the screen, and the few pieces that stand between it and Roblox
local show = make("Folder", "Show", client)
fill("roblox/build/Show", show)
fill("roblox/src/show", show)
-- Roblox would otherwise add its own walking and camera scripts, for a character nobody has
fill("roblox/src/stub", scripts)

-- for whoever puts it on Roblox
fill("roblox/src/studio", service("ServerStorage"))

local net = make("Folder", "Net", replicated)
make("RemoteFunction", "Load", net)
for _, n in { "Save", "Room", "Pad", "News" } do make("RemoteEvent", n, net) end
make("UnreliableRemoteEvent", "Snap", net)

-- ---------------------------------------------------------------- pictures, as tools/art.py packed them
-- pictures.json is what UploadPictures says when it has finished: each page's number on Roblox, and what the page was like
-- then. Those stay out of the file. A page that is new or has changed goes in it, to be uploaded the next time
local art = make("Folder", "Art", replicated)
fill("roblox/build/art", art)
local KEPT = "roblox/pictures.json"
local kept = if fs.isFile(KEPT) then serde.decode("json", fs.readFile(KEPT)) else {}
local most, inside = 0, 0
for _, file in fs.readDir("roblox/build/art/pages") do
	local text, page = fs.readFile("roblox/build/art/pages/" .. file), file:sub(1, -5)
	local sum = serde.hash("sha1", text):sub(1, 10)
	most = math.max(most, #text)
	if kept[page] and kept[page][2] == sum then
		art:SetAttribute("id_" .. page:gsub("[^%w]", "_"), kept[page][1])
	else
		inside += 1
		make("StringValue", page, art, { Value = text }):SetAttribute("Sum", sum)
	end
end
local empty = art:FindFirstChild("pages")
if empty then empty:Destroy() end
-- Roblox cuts a longer one short
assert(most < 200000, "a picture is too long to keep")

-- ---------------------------------------------------------------- settings
-- said out loud, because Roblox means to change what it does when nobody says
set(service("Workspace"), { StreamingEnabled = false, SignalBehavior = Enum.SignalBehavior.Deferred })
set(service("Players"), { CharacterAutoLoads = false })
set(service("StarterGui"), { ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor, ShowDevelopmentGui = true })
set(service("StarterPlayer"), { EnableMouseLockOption = false, LoadCharacterAppearance = false })
-- nothing is ever seen of the world behind the picture, so nothing is spent on lighting it
set(service("Lighting"), { GlobalShadows = false, Brightness = 0, EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0 })

fs.writeFile(out, roblox.serializePlace(game))
print(string.format("%s: %d scripts, %d pictures, %.1f MB", out, scripted, inside, #fs.readFile(out) / 1e6))
