--!nolint
-- The same replays as tools/qa/golden.ts, played by the converted rules. Prints the same lines, or something has changed.
local process = require("@lune/process")
local Engine = require("./engine")
local home = Engine.service("ReplicatedStorage")
local rules, robots = Engine.mount("roblox/build/Rules", "Rules", home), Engine.mount("roblox/build/Robots", "Robots", home)
local sim, bot = Engine.require(rules.Main), Engine.require(robots.Robots)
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
