--!nocheck
-- Every joint of every fighter in every movement, against the skeleton that drew the sprites.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Engine = require("./engine")
local shared = Engine.mount("roblox/src/shared", "Shared", Engine.service("ReplicatedStorage"))
local Rig, Poses, Looks = Engine.require(shared.Rig), Engine.require(shared.Poses), Engine.require(shared.data.Looks)
local want = serde.decode("json", fs.readFile("roblox/tests/joints.json"))
local worst, where, count = 0, "", 0
for kind, anims in want do
	local set = Poses.of(kind)
	for name, rows in anims do
		for _, row in rows do
			local joints = {}
			Rig.solve(Looks[kind][1], Poses.sample(set[name], row[1], {}), joints)
			for j, v in row[2] do
				local d = (joints[j] - Engine.env.Vector3.new(v[1], v[2], v[3])).Magnitude
				count += 1
				if d > worst then
					worst, where = d, `{kind} {name} tick {row[1]} {j}`
				end
			end
		end
	end
end
print(string.format("%d joints compared, furthest out %.2f mm at %s", count, worst * 1000, where))
assert(worst < 0.012, "the two skeletons have come apart")
