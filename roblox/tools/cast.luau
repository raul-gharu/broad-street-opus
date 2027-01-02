--!nocheck
-- Lines the fighters up to be looked at. lune run roblox/tools/cast.luau out.json [stage] [anim tick] [kinds]
local process = require("@lune/process")
local Engine = require("../tests/engine")
local Dump = require("./dump")
local shared = Engine.mount("roblox/src/shared", "Shared", Engine.service("ReplicatedStorage"))
local Body, Poses = Engine.require(shared.Body), Engine.require(shared.Poses)
local V = Engine.env.Vector3.new
local out, stage, anim, tick, kinds, tier = process.args[1], tonumber(process.args[2] or "1"), process.args[3] or "idle", tonumber(process.args[4] or "0"), process.args[5], tonumber(process.args[6] or "0")
local list = if kinds and kinds ~= "-" then string.split(kinds, ",") else { "hero", "brawler", "striker", "thug", "gunman", "fiend", "anvil", "magpie", "sable", "gauntlet", "tempest", "alderman" }
local parts = {}
local gap = 5.4
for i, entry in list do
	-- a name, or name@movement@tick@tier
	local bits = string.split(entry, "@")
	local kind = bits[1]
	local b = Body.new(Body.look(kind, stage))
	b:dress(tonumber(bits[4] or tier))
	local set = Poses.of(kind)
	local a = set[bits[2] or anim] or set.idle
	local tick = tonumber(bits[3] or tick)
	if a.held then b:hold(a.held) end
	b:pose(Poses.sample(a, tick, {}), V((i - (#list + 1) / 2) * gap, 0, 0), if process.args[7] == "left" then -1 else 1)
	for j, p in b.parts do p.CFrame = b.at[j] end
	local rows = Dump.parts(b.model)
	for _, r in rows do r.o = 1 table.insert(parts, r) end
	print(kind, #b.parts)
end
table.insert(parts, { s = "box", z = { 120, 1, 40 }, c = { 0, -0.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1 }, k = "6a6478", m = "Concrete" })
local wide = #list * gap
Dump.write(out, { parts = parts, cam = { fov = 30, at = { 0, 7, wide * 0.68 + 3 }, to = { 0, 3.1, 0 } } })
