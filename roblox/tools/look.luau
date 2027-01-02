--!nocheck
-- Photographs a street without Studio. lune run roblox/tools/look.luau park out 320 1000 ...   (camera positions along the street)
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Dump = require("./dump")
local Kit = require("./streets/kit")
local name, out = process.args[1], process.args[2]
local root = roblox.Instance.new("Folder")
local S = Kit.new(name, root)
require("./streets/" .. name)(S)
local lights = 0
for _, d in root:GetDescendants() do if d:IsA("Light") then lights += 1 end end
print(name, S.count .. " parts", lights .. " lights")
local Mood = require("./streets/mood")[name]
for _, p in S.root.Sky:GetDescendants() do if p:IsA("BasePart") then p:SetAttribute("sky", true) end end
local parts = Dump.parts(root)
for i = 3, #process.args do
	local x = tonumber(process.args[i]) / 16
	local D, tilt = 30.9, math.rad(15)
	local list = {}
	for _, p in parts do
		if p.sky then
			-- the sky comes along with the camera
			local q = table.clone(p)
			q.c = table.clone(p.c)
			q.c[1] += (x - 20) * 0.9
			table.insert(list, q)
		elseif math.abs(p.c[1] - x) < 90 + p.z[1] / 2 or p.c[3] < -60 then
			table.insert(list, p)
		end
	end
	Dump.write(`{out}-{process.args[i]}.json`, {
		parts = list, sky = Mood.fogk or "000000", fog = Mood.view and Mood.view.fog, sun = Mood.view and Mood.view.sun, ambient = Mood.view and Mood.view.ambient, exposure = Mood.view and Mood.view.exposure,
		cam = { fov = 40, at = { x, 6.4 + D * math.sin(tilt), 6 + D * math.cos(tilt) }, to = { x, 6.4, 6 } },
	})
end
