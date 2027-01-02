--!nocheck
--[[
	Builds the whole game into one file that Roblox Studio opens.
	From the top of the repository:  lune run roblox/tools/place.luau
	To have the playtest robots in it as well:  lune run roblox/tools/place.luau somewhere.rbxl robots
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Instance, Enum, CFrame, Vector3 = roblox.Instance, roblox.Enum, roblox.CFrame, roblox.Vector3
local Kit = require("./streets/kit")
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
		end
	end
end

local replicated, serverside = service("ReplicatedStorage"), service("ServerScriptService")
fill("roblox/src/shared", make("Folder", "Shared", replicated))
fill("roblox/build/Rules", make("Folder", "Rules", replicated))
if process.args[2] == "robots" then fill("roblox/build/Robots", make("Folder", "Robots", replicated)) end
fill("roblox/src/server", serverside)
fill("roblox/src/first", service("ReplicatedFirst"))
local scripts = service("StarterPlayer"):FindFirstChild("StarterPlayerScripts") or make("StarterPlayerScripts", "StarterPlayerScripts", service("StarterPlayer"))
local client = make("Folder", "Client", scripts)
fill("roblox/src/client", client)
-- Roblox would otherwise add its own walking and camera scripts, for a character nobody has
fill("roblox/src/stub", scripts)

local net = make("Folder", "Net", replicated)
make("RemoteFunction", "Load", net)
for _, n in { "Save", "Room", "Pad", "News" } do make("RemoteEvent", n, net) end
make("UnreliableRemoteEvent", "Snap", net)

-- ---------------------------------------------------------------- the six streets, side by side, and the wedding
local world = service("Workspace")
local streets = make("Folder", "Streets", world)
local APART = 700
local parts, lights = 0, 0
for i, name in { "park", "bullring", "digbeth", "erdington", "ladypool", "broad", "hall" } do
	local S = Kit.new(name, streets)
	require("./streets/" .. name)(S)
	local depth = (i - 1) * APART
	S.root:SetAttribute("Depth", depth)
	for _, d in S.root:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
			d.CFrame += Vector3.new(0, 0, depth)
			d.Locked = true
		elseif d:IsA("Light") then
			lights += 1
		elseif d:IsA("SurfaceGui") then
			-- signs are read from across the road, which is further than Roblox would bother drawing them
			set(d, { MaxDistance = 1000 })
		end
	end
	print(string.format("%-10s %5d parts", name, S.count))
end

local models = make("Folder", "Models", replicated)
require("./streets/props")(models)

-- ---------------------------------------------------------------- settings
-- said out loud, because Roblox means to change what it does when nobody says
set(world, { StreamingEnabled = false, SignalBehavior = Enum.SignalBehavior.Deferred, Gravity = 196.2, FallenPartsDestroyHeight = -2000 })
set(service("Players"), { CharacterAutoLoads = false })
set(service("StarterGui"), { ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor, ShowDevelopmentGui = true })
set(service("StarterPlayer"), { EnableMouseLockOption = false, LoadCharacterAppearance = false })
set(service("Lighting"), {
	Technology = Enum.Technology.Future, ClockTime = 0, Brightness = 2.2, Ambient = roblox.Color3.fromHex("7078b0"), OutdoorAmbient = roblox.Color3.fromHex("7078b0"), GlobalShadows = true,
	EnvironmentDiffuseScale = 0.2, EnvironmentSpecularScale = 0.35, FogStart = 2000, FogEnd = 4000, GeographicLatitude = 38,
})
pcall(function()
	-- what Technology was renamed to
	service("Lighting").LightingStyle = Enum.LightingStyle.Realistic
	service("Lighting").PrioritizeLightingQuality = true
end)
local sky = make("Sky", "Sky", service("Lighting"), { CelestialBodiesShown = false, StarCount = 0 })
for _, face in { "Bk", "Dn", "Ft", "Lf", "Rt", "Up" } do set(sky, { ["Skybox" .. face] = "" }) end
make("Camera", "Camera", world, { CFrame = CFrame.lookAt(Vector3.new(60, 34, 74), Vector3.new(60, 6, 0)), FieldOfView = 50 })

fs.writeFile(out, roblox.serializePlace(game))
print(string.format("%s: %d parts, %d lights, %.1f MB", out, parts, lights, #fs.readFile(out) / 1e6))
