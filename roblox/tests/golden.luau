--!nolint
-- The same 72 fights as tools/qa/golden.ts, played by the converted rules. If the lines are not the same, something has
-- changed. Say easy, normal or hard to play only a third of them.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

-- the scripts ask for each other the way they do in Roblox, so they are given the same places to look
local game = roblox.Instance.new("DataModel")
local home = game:GetService("ReplicatedStorage")
local function mount(path, name)
	local folder = roblox.Instance.new("Folder")
	folder.Name, folder.Parent = name, home
	for _, file in fs.readDir(path) do
		local s = roblox.Instance.new("ModuleScript")
		s.Name, s.Source, s.Parent = file:gsub("%.luau$", ""), fs.readFile(path .. "/" .. file), folder
	end
	return folder
end
local loaded = {}
local function load(s)
	local name = s:GetFullName()
	if loaded[name] == nil then
		loaded[name] = luau.load(s.Source, { debugName = name, environment = { script = s, game = game, require = load } })()
	end
	return loaded[name]
end
local rules, robots = mount("roblox/build/Rules", "Rules"), mount("roblox/build/Robots", "Robots")
local sim, bot = load(rules.Main), load(robots.Robots)

local only = process.args[1]
for _, difficulty in { "easy", "normal", "hard" } do
	if only and only ~= difficulty then continue end
	for _, stage in sim.STAGES do
		for _, name in { "masher", "skilled" } do
			for _, seed in { 3, 11 } do
				local w = sim.newWorld({ stage = stage, difficulty = difficulty, seed = seed })
				local rng = sim.newRng(seed * 7919 + 17)
				local mem = {}
				local m = bot.newMark()
				local won = false
				local i = 0
				while i < 60 * 600 and not won do
					w:step(bot[name](w, rng, mem))
					bot.fold(m, w)
					for _, e in w.events do
						if e.e == "clear" then won = true end
					end
					table.clear(w.events)
					if w.phase == "down" then w:revive() end
					i += 1
				end
				print(difficulty, stage.id, name, seed, if won then "won" else "not finished", w.tick, string.format("%d", m.v))
			end
		end
	end
end
