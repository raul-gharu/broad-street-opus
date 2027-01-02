--!strict
--[[
	The fighters' skeleton: the same joints, in the same places, as the sprites in the browser version.
	It works in metres with +X the way he faces, +Y up and +Z towards the camera, and hands back CFrames in studs.
]]
local Rig = {}

-- the sprites are 54 pixels to the metre, and a stud is 16 pixels
Rig.STUDS = 54 / 16

export type Look = { [string]: any }
export type Frames = { [string]: CFrame }
export type Pose = { number }

local rad = math.rad
local V = Vector3.new

local function turn(yaw: number, pitch: number, roll: number): CFrame
	return CFrame.Angles(0, -rad(yaw), 0) * CFrame.Angles(0, 0, -rad(pitch)) * CFrame.Angles(rad(roll), 0, 0)
end

local function unit(v: Vector3): Vector3
	local n = v.Magnitude
	return if n > 1e-9 then v / n else Vector3.yAxis
end

--- A frame whose Y runs along `axis` and whose X leans towards `hint`.
local function along(at: Vector3, axis: Vector3, hint: Vector3): CFrame
	local y = unit(axis)
	local x = hint - y * hint:Dot(y)
	if x.Magnitude < 1e-5 then
		local alt = if math.abs(y.X) < 0.9 then Vector3.xAxis else Vector3.zAxis
		x = alt - y * alt:Dot(y)
	end
	x = unit(x)
	return CFrame.fromMatrix(at, x, y, x:Cross(y))
end
Rig.along = along

--- Two bones that reach for a point and bend towards `pole`. Returns the joint and where the end really got to.
local function reach(a: Vector3, target: Vector3, l1: number, l2: number, pole: Vector3): (Vector3, Vector3)
	local t = target
	local d = t - a
	local L = d.Magnitude
	local far = (l1 + l2) * 0.998
	if L > far then
		d = d / L * far
		L = far
		t = a + d
	end
	L = math.max(L, math.abs(l1 - l2) + 1e-3)
	local u = unit(d)
	local p = pole - u * pole:Dot(u)
	if p.Magnitude < 1e-4 then
		local other = V(0.3, 0.2, 0.9)
		p = other - u * other:Dot(u)
	end
	p = unit(p)
	local ca = math.clamp((l1 * l1 + L * L - l2 * l2) / (2 * l1 * L), -1, 1)
	return a + u * (l1 * ca) + p * (l1 * math.sqrt(math.max(0, 1 - ca * ca))), t
end

--[[
	Where everything is for one pose. Lengths come back in studs, measured from the spot he is standing on.
	`joints` is only for checking against the sprites' own skeleton.
]]
function Rig.solve(s: Look, q: Pose, joints: { [string]: Vector3 }?): Frames
	local k: number = s.size
	local S = Rig.STUDS
	local py, lhy, rhy = q[2], q[14], q[17]
	if s.leg ~= 1 then
		local drop = py * (s.leg - 1)
		py *= s.leg
		lhy += drop
		rhy += drop
	end
	local Rp = turn(q[4], q[5], q[6])
	local Rc = Rp * turn(q[7], q[8], q[9])
	local Rh = turn(q[10], q[11], q[12])
	local pel = V(q[1], py * k, q[3])
	local waist = pel + Rp * V(0, 0.085 * k, 0)
	local up = Rc.UpVector
	local chest = waist + (Rp.UpVector * 0.45 + up * 0.55) * ((s.spine - 0.085) * k)
	local neck = chest + up * ((s.chest_up + 0.035) * k) + Rc * V(0.012, 0, 0)
	local head = neck + (up * 0.6 + Rh * V(0.12, 1, 0) * 0.4) * (s.neck * k)

	local function world(x: number, y: number, z: number): Vector3
		return V(q[1] + x * k, y * k, q[3] + z * k)
	end
	-- the shoulders follow the reach a little: the punch comes from the body
	local arm = (s.upper + s.fore) * k
	local function shoulder(side: number, goal: Vector3): Vector3
		local sh = chest + Rc * V(0, s.chest_up * k, side * s.sh_w * k)
		local d = goal - sh
		local ext = math.min(1, d.Magnitude / arm)
		return sh + unit(d) * (0.045 * k * ext * ext * ext)
	end
	local goalL, goalR = world(q[13], lhy, q[15]), world(q[16], rhy, q[18])
	local shL, shR = shoulder(-1, goalL), shoulder(1, goalR)
	local elL, wrL = reach(shL, goalL, s.upper * k, s.fore * k, Rc * unit(V(q[19], q[20], q[21])))
	local elR, wrR = reach(shR, goalR, s.upper * k, s.fore * k, Rc * unit(V(q[22], q[23], q[24])))
	local hipL = pel + Rp * V(0, -0.015 * k, -s.hip_w * k)
	local hipR = pel + Rp * V(0, -0.015 * k, s.hip_w * k)
	local thigh, shin = s.thigh * s.leg * k, s.shin * s.leg * k
	local knL, anL = reach(hipL, world(q[25], q[26], q[27]), thigh, shin, unit(V(q[35], q[36], q[37])))
	local knR, anR = reach(hipR, world(q[28], q[29], q[30]), thigh, shin, unit(V(q[38], q[39], q[40])))

	if joints then
		joints.pel, joints.chest, joints.head = pel, chest, head
		joints.elL, joints.wrL, joints.elR, joints.wrR = elL, wrL, elR, wrR
		joints.knL, joints.anL, joints.knR, joints.anR = knL, anL, knR, anR
	end

	local front = Rc.RightVector
	local function hand(el: Vector3, wr: Vector3, side: number, bend: number): CFrame
		local f = along(wr, wr - el, Rc * V(0.2, 0.3, side))
		return if bend ~= 0 then f * CFrame.Angles(0, 0, -rad(bend)) else f
	end
	local footL = CFrame.new(anL) * turn(q[31], q[33], 0)
	local footR = CFrame.new(anR) * turn(q[32], q[34], 0)
	local toeL, toeR = turn(q[31], 0, 0).RightVector, turn(q[32], 0, 0).RightVector
	local swing = Rp * CFrame.Angles(0, 0, -rad(q[45]))
	local hips = Rp * CFrame.Angles(0, 0, -rad(q[45] * 0.55))
	-- the front of a jacket hangs between the thigh and straight down
	local function flap(hip: Vector3, kn: Vector3, side: number): CFrame
		local a = hip + Rp * V(0, 0.05 * k, side * 0.02 * k)
		local rest = pel + Rp * V(0, -s.thigh * k, side * s.hip_w * 1.25 * k)
		return along(a, a - (kn * 0.62 + rest * 0.38), Rp.RightVector)
	end
	local f: Frames = {
		pel = CFrame.new(pel) * Rp,
		waist = CFrame.new(waist) * Rp,
		chest = CFrame.new(chest) * Rc,
		neck = along(neck - up * 0.05 * k, head - neck + up * 0.1 * k, front),
		head = CFrame.new(head) * Rh,
		shL = CFrame.new(shL) * Rc,
		shR = CFrame.new(shR) * Rc,
		upL = along(shL, elL - shL, front),
		upR = along(shR, elR - shR, front),
		foL = along(elL, wrL - elL, front),
		foR = along(elR, wrR - elR, front),
		haL = hand(elL, wrL, -1, q[43]),
		haR = hand(elR, wrR, 1, q[44]),
		thL = along(hipL, knL - hipL, toeL),
		thR = along(hipR, knR - hipR, toeR),
		snL = along(knL, anL - knL, toeL),
		snR = along(knR, anR - knR, toeR),
		ftL = footL,
		ftR = footR,
		skirt = CFrame.new(pel + Rp * V(0, 0.055 * k, 0)) * hips,
		tail = CFrame.new(pel + Rp * V(-0.07 * k, 0.02 * k, 0)) * swing,
		flL = flap(hipL, knL, -1),
		flR = flap(hipR, knR, 1),
	}
	-- falling over, and turning on the spot, happen to all of him at once
	local whole = CFrame.new(V(q[49], q[50], 0) * k) * CFrame.Angles(0, 0, rad(q[48])) * CFrame.Angles(0, -rad(q[51]), 0)
	for name, cf in f do
		local w = whole * cf
		f[name] = w - w.Position + w.Position * S
	end
	return f
end

--- The same frame seen in a mirror, for someone facing left. Nothing he is made of can tell the difference.
function Rig.mirror(c: CFrame): CFrame
	local x, y, z, a, b, d, e, g, h, i, j, l = c:GetComponents()
	return CFrame.new(-x, y, z, a, -b, -d, -e, g, h, -i, j, l)
end

return Rig
