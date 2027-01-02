--!strict
--[[
	Plays the fighters' movements. Each one is a short list of key poses, and this works out every moment in between, so a
	punch is as smooth as the screen it is on.
]]
local data = script.Parent.data

local Poses = {}

export type Key = { at: number, ease: number, pose: { number } }
export type Anim = { total: number, loop: boolean, held: string?, keys: { Key } }
export type Set = { [string]: Anim }

local sets: { [string]: Set } = {}

local function open(raw: any): Set
	local set: Set = {}
	for name, a in raw.anims do
		local keys = table.create(#a.keys)
		for i, k in a.keys do
			local pose = table.clone(raw.base)
			for j = 3, #k, 2 do
				pose[k[j]] = k[j + 1]
			end
			keys[i] = { at = k[1], ease = k[2], pose = pose }
		end
		set[name] = { total = a.total, loop = a.loop, held = a.held, keys = keys :: any }
	end
	return set
end

function Poses.of(kind: string): Set
	local set = sets[kind]
	if not set then
		set = open((require :: any)(data:FindFirstChild("Poses_" .. kind)))
		sets[kind] = set
	end
	return set
end

--- Standing easy, arms down: for portraits and for people with nobody to fight.
Poses.REST = { 0, 0.9, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0.06, 0.88, -0.26, 0.06, 0.88, 0.26, -1, 0, -0.35, -1, 0, 0.35, 0.02, 0.075, -0.1, 0.02, 0.075, 0.1, -8, 8, 0, 0, 1, 0, -0.1, 1, 0, 0.1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }

-- even, in, out, in and out, snap, hold: how each key pose is arrived at
local EASE: { (number) -> number } = {
	function(t)
		return t
	end,
	function(t)
		return t * t
	end,
	function(t)
		return 1 - (1 - t) * (1 - t)
	end,
	function(t)
		return t * t * (3 - 2 * t)
	end,
	function(t)
		local u = (1 - t) * (1 - t)
		return 1 - u * u
	end,
	function(t)
		return if t < 1 then 0 else 1
	end,
}

--- Fill `out` with the pose `tick` ticks into a movement.
function Poses.sample(a: Anim, tick: number, out: { number }): { number }
	local keys = a.keys
	local t = if a.loop then tick % a.total else math.clamp(tick, 0, a.total)
	local i = 1
	while i < #keys and keys[i + 1].at <= t do
		i += 1
	end
	local from = keys[i].pose
	local to = keys[i + 1]
	if not to or t <= keys[1].at then
		for n = 1, #from do
			out[n] = from[n]
		end
		return out
	end
	local u = EASE[to.ease]((t - keys[i].at) / math.max(1e-6, to.at - keys[i].at))
	local goal = to.pose
	for n = 1, #from do
		out[n] = from[n] + (goal[n] - from[n]) * u
	end
	return out
end

-- turning round and falling over: these go the short way from one movement to the next, so nobody unwinds a spin
local ROUND = { 4, 7, 10, 48, 51 }
--- Part of the way from one pose to another, for moving between two movements without a jump.
function Poses.blend(from: { number }, to: { number }, u: number, out: { number }): { number }
	for n = 1, #to do
		out[n] = from[n] + (to[n] - from[n]) * u
	end
	for _, n in ROUND do
		local d = (to[n] - from[n] + 180) % 360 - 180
		out[n] = to[n] - d * (1 - u)
	end
	return out
end

return Poses
