--!strict
--[[
	A fighter made of parts. Every size comes from the same table that drew the sprites (data/Looks), so the two versions
	wear the same clothes. Nothing is welded or simulated: each part follows one bone, and is put there every frame.
]]
local Rig = require(script.Parent.Rig)
local Looks = (require :: any)(script.Parent.data.Looks)

local Body = {}
Body.__index = Body

type Look = Rig.Look
type Bit = { part: BasePart, bone: string, at: CFrame, mat: string, tone: number, held: string?, size: Vector3 }
export type Body = typeof(setmetatable(
	{} :: {
		model: Model,
		look: Look,
		bits: { Bit },
		glow: Highlight,
		parts: { BasePart },
		at: { CFrame },
		held: string,
		tier: number,
		openL: boolean,
		openR: boolean,
		handL: { Bit },
		handR: { Bit },
	},
	Body
))

local S = Rig.STUDS
local V = Vector3.new
local STAND = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder lies on its side until it is told not to
local ACROSS = CFrame.Angles(0, math.pi / 2, 0)

local function hex(s: string): Color3
	return Color3.fromHex(s)
end

--- The cut of clothes for one stage, or the one everybody starts from.
function Body.look(kind: string, stage: number?): Look
	local ways = Looks[kind]
	return if stage and ways[stage] then ways[stage] else ways[1]
end

--[[ Build one. `plain` leaves off the small things nobody can see on a busy street on a phone. ]]
function Body.new(look: Look, plain: boolean?): Body
	local model = Instance.new("Model")
	model.Name = "Fighter"
	local bits: { Bit } = {}
	local self = setmetatable({
		model = model,
		look = look,
		bits = bits,
		parts = {} :: { BasePart },
		at = {} :: { CFrame },
		held = "",
		tier = 0,
		openL = false,
		openR = false,
		handL = {} :: { Bit },
		handR = {} :: { Bit },
		glow = Instance.new("Highlight"),
	}, Body)
	local k: number = look.size
	local K = k * S
	local held: string? = nil

	-- sizes and places are in metres, on a fighter of ordinary size
	local function put(bone: string, shape: string, size: Vector3, at: Vector3, mat: string, tone: number?, turn: CFrame?): Bit
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = true
		p.Material = if mat == "steel" or mat == "blade" or mat == "gun" or mat == "gold" then Enum.Material.Metal else Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Name = bone
		p.Size = size * K
		local c = CFrame.new(at * K)
		if turn then
			c *= turn
		end
		if shape == "rod" then
			p.Shape = Enum.PartType.Cylinder
		elseif shape == "ball" then
			p.Shape = Enum.PartType.Ball
		elseif shape == "egg" then
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		elseif shape == "wedge" then
			p.Shape = Enum.PartType.Wedge
		end
		p.Parent = model
		local bit: Bit = { part = p, bone = bone, at = c, mat = mat, tone = tone or 1, held = held, size = p.Size }
		table.insert(bits, bit)
		return bit
	end
	local function egg(bone: string, r: Vector3, at: Vector3, mat: string, tone: number?, turn: CFrame?): Bit
		return put(bone, "egg", r * 2, at, mat, tone, turn)
	end
	local function ball(bone: string, r: number, at: Vector3, mat: string, tone: number?): Bit
		return put(bone, "ball", V(r, r, r) * 2, at, mat, tone)
	end
	local function box(bone: string, size: Vector3, at: Vector3, mat: string, tone: number?, turn: CFrame?): Bit
		return put(bone, "box", size, at, mat, tone, turn)
	end
	--- A cylinder from one height to another up the bone it follows.
	local function rod(bone: string, r: number, y0: number, y1: number, mat: string, tone: number?, x: number?, z: number?): Bit
		return put(bone, "rod", V(math.abs(y1 - y0), r * 2, r * 2), V(x or 0, (y0 + y1) / 2, z or 0), mat, tone, STAND)
	end
	--- A cylinder between any two points on a bone.
	local function bar(bone: string, r: number, a: Vector3, b: Vector3, mat: string, tone: number?): Bit
		local f = Rig.along((a + b) / 2, b - a, Vector3.zAxis)
		return put(bone, "rod", V((b - a).Magnitude, r * 2, r * 2), (a + b) / 2, mat, tone, (f - f.Position) * STAND)
	end

	local has = look.colour
	local top: string, lr: number, ar: number, d: number = look.top, look.leg_r, look.arm_r, look.chest_d
	local cr: number, wr: number = look.chest_r, look.waist_r
	local coat = top == "suit" or top == "coat" or top == "longcoat"
	local bare = top == "vest" or top == "tank"

	-- -------------------------------------------------------------- legs
	local thigh: number, shin: number, leg: number = look.thigh, look.shin, look.leg
	local baggy = if look.legs == "trouser" then 1 elseif look.legs == "jeans" then 1.04 else 1.12
	local w = lr * baggy
	egg("pel", V(0.105 * lr, 0.1 * lr, 0.135 * lr), V(0, -0.01, 0), "legs")
	for _, side in { "L", "R" } do
		local z = if side == "L" then -1 else 1
		ball("th" .. side, 0.083 * w, V(0, 0, 0), "legs")
		rod("th" .. side, 0.075 * w, 0, thigh * leg * 0.55, "legs")
		rod("th" .. side, 0.066 * w, thigh * leg * 0.5, thigh * leg, "legs")
		ball("sn" .. side, 0.066 * w, V(0, 0, 0), "legs")
		rod("sn" .. side, 0.057 * w, 0, shin * leg - 0.02, "legs")
		rod("sn" .. side, 0.061 * w, shin * leg - 0.085, shin * leg - 0.03, "legs", 2)
		local f: number = look.foot_r
		egg("ft" .. side, V(0.118, 0.05, 0.05) * f, V(0.046 * f, -0.032 * f, 0), "shoe")
		ball("ft" .. side, 0.051 * f, V(-0.014 * f, -0.004, 0), "shoe")
		box("ft" .. side, V(0.226, 0.024, 0.088) * f, V(0.046 * f, -0.064 * f, 0), if has.sole then "sole" else "shoe", 2)
		if look.legs == "track" and has.trim and not plain then
			box("th" .. side, V(0.022, thigh * leg * 0.86, 0.012), V(0, thigh * leg * 0.5, 0.075 * w * z), "trim")
			box("sn" .. side, V(0.022, shin * leg * 0.8, 0.012), V(0, shin * leg * 0.45, 0.056 * w * z), "trim")
		end
	end

	-- -------------------------------------------------------------- body
	local spine = look.spine - 0.085
	rod("waist", wr * 0.9, -0.05, spine * 0.9, "top")
	egg("chest", V(cr * d * 1.04, 0.165, cr * 1.04), V(0, 0.03, 0), "top")
	egg("chest", V(cr * d * 0.96, 0.15, (cr + wr) * 0.5), V(0, -0.075, 0), "top")
	local yoke = 0.066 * math.sqrt(ar)
	put("chest", "rod", V(look.sh_w * 2, yoke * 2, yoke * 2), V(0, look.chest_up, 0), "top", 1, ACROSS)
	local front = cr * d * 1.04 -- how far forward his chest comes
	if look.belly > 0 then
		egg("waist", V(0.125 * (1 + look.belly), 0.15, 0.15 * (1 + look.belly * 0.4)), V(0.055, 0.045, 0), "top")
	end
	if look.female then
		egg("chest", V(0.06, 0.055, 0.1), V(0.075, 0.025, 0), "top")
		front += 0.012
	end
	local long = ({ suit = 0.115, hoodie = 0.055, track = 0.05, bomber = 0.05, coat = 0.21, longcoat = 0.25, sherwani = 0.26, gown = 0.4 } :: { [string]: number })[top]
	if long then
		local r0 = wr * 1.16
		local r1 = r0 * (if top == "gown" then 1.9 elseif coat or top == "sherwani" then 1.3 else 1.04)
		rod("skirt", r0 * 0.97, -long * 0.9, 0.02, "top")
		local hem = if coat or long > 0.25 then "top" elseif has.trim then "trim" else "top"
		rod("skirt", (r0 + r1) * 0.49, -long * 1.9, -long * 0.8, hem)
		if top == "gown" then
			rod("skirt", r1 * 1.02, -long * 2.12, -long * 1.3, "top")
			rod("skirt", r1 * 1.04, -long * 2.16, -long * 2.02, "trim")
		end
	elseif has.belt then
		rod("pel", wr * 0.98, 0.045, 0.085, "belt")
	end
	if coat then
		box("tail", V(0.075, long * 2.2, 0.2), V(-0.03, -long * 1.1, 0), "top")
		local reach = ({ suit = 0.2, coat = 0.37, longcoat = 0.44 } :: { [string]: number })[top]
		for _, side in { "L", "R" } do
			local z = if side == "L" then -1 else 1
			rod("fl" .. side, 0.092 * lr, -reach, 0.02, "top", 1, 0, 0)
			if not plain then
				box("fl" .. side, V(0.012, 0.014, 0.08), V(0.092 * lr, -0.05, 0.02 * z), "top", 2)
			end
		end
		rod("chest", 0.066, look.chest_up + 0.0, look.chest_up + 0.062, "shirt", 1, 0.008)
		-- shirt, tie and lapels, leaning back with the chest
		local lean = CFrame.Angles(0, 0, 0.07)
		box("chest", V(0.03, 0.27, 0.085), V(front - 0.016, 0.02, 0), "shirt", 1, lean)
		for _, z in { -1, 1 } do
			box("chest", V(0.03, 0.27, 0.042), V(front - 0.008, 0.022, z * 0.06), "top", 3, lean * CFrame.Angles(z * 0.2, 0, 0))
		end
		if look.face.bow then
			box("chest", V(0.02, 0.034, 0.034), V(front - 0.012, 0.14, -0.024), "tie", 1, CFrame.Angles(0.3, 0, 0))
			box("chest", V(0.02, 0.034, 0.034), V(front - 0.012, 0.14, 0.024), "tie", 1, CFrame.Angles(-0.3, 0, 0))
		elseif look.face.bands then
			box("chest", V(0.016, 0.12, 0.02), V(front + 0.004, 0.085, -0.02), "tie", 1, CFrame.Angles(0.12, 0, 0))
			box("chest", V(0.016, 0.12, 0.02), V(front + 0.004, 0.085, 0.02), "tie", 1, CFrame.Angles(-0.12, 0, 0))
		elseif has.tie then
			box("chest", V(0.018, 0.2, 0.034), V(front + 0.002, 0.02, 0), "tie", 1, lean)
			box("chest", V(0.024, 0.034, 0.036), V(front - 0.008, 0.132, 0), "tie", 1)
		end
		if has.square then
			box("chest", V(0.016, 0.022, 0.04), V(front - 0.026, 0.062, -0.1), "square")
		end
		if has.gold then
			for i = -4, 4 do
				local u = i * 0.029
				local y = -0.04 + 0.15 * (math.abs(u) / 0.118) ^ 1.7
				box("chest", V(0.016, 0.024, 0.024), V(front + 0.008 - math.abs(u) * 0.28, y, u), "gold", if i % 2 == 0 then 1 else 3, CFrame.Angles(u * 6, 0, 0))
			end
			egg("chest", V(0.012, 0.036, 0.03), V(front + 0.012, -0.072, 0), "gold", 3)
		end
	elseif top == "hoodie" then
		egg("chest", V(0.085, 0.05, 0.1), V(-0.05, look.chest_up + 0.02, 0), "top", 2)
		box("chest", V(0.012, 0.3, 0.016), V(front - 0.001, -0.02, 0), "top", 2)
	elseif top == "track" or top == "bomber" then
		rod("chest", 0.072, look.chest_up, look.chest_up + 0.06, "trim")
		if top == "bomber" then
			box("chest", V(0.024, 0.3, 0.1), V(front - 0.012, -0.01, 0), "shirt")
			for _, z in { -1, 1 } do
				box("chest", V(0.026, 0.3, 0.02), V(front - 0.01, -0.01, z * 0.06), "trim", 1, CFrame.Angles(z * 0.06, 0, 0))
			end
		else
			box("chest", V(0.014, 0.3, 0.02), V(front - 0.002, -0.02, 0), "trim")
			box("chest", V(0.012, 0.03, cr * 1.5), V(front - 0.006, 0.07, 0), "trim")
		end
	elseif top == "sherwani" then
		rod("chest", 0.07, look.chest_up, look.chest_up + 0.07, "top", 3)
		rod("chest", 0.073, look.chest_up + 0.05, look.chest_up + 0.072, "trim")
		box("chest", V(0.016, 0.34, 0.05), V(front - 0.004, -0.03, 0), "top", 3)
		for i = 0, 5 do
			ball("chest", 0.0095, V(front + 0.006, 0.12 - i * 0.05, 0.012), "trim")
			for _, z in { -1, 1 } do
				egg("chest", V(0.008, 0.018, 0.012), V(front - 0.014, 0.1 - i * 0.05, z * (0.05 + (i % 2) * 0.024)), "trim", 2)
			end
		end
	elseif top == "gown" then
		box("chest", V(0.014, 0.022, cr * 1.5), V(front - 0.02, 0.1, 0), "trim")
		for i = -3, 3 do
			ball("chest", 0.011, V(front - 0.01 - math.abs(i) * 0.006, 0.128 + math.abs(i) * 0.012, i * 0.022), "trim", if i % 2 == 0 then 1 else 3)
		end
	elseif top == "vest" then
		box("chest", V(0.024, 0.34, 0.11), V(front - 0.012, -0.03, 0), "shirt")
		for _, z in { -1, 1 } do
			box("chest", V(0.022, 0.34, 0.02), V(front - 0.006, -0.03, z * 0.064), "top", 3, CFrame.Angles(z * 0.05, 0, 0))
		end
	elseif has.brace then
		for _, z in { -1, 1 } do
			box("chest", V(0.02, 0.34, 0.034), V(front - 0.014, 0, z * 0.085), "brace")
			box("waist", V(0.02, 0.2, 0.034), V(0.055 + 0.125 * (1 + look.belly) - 0.016, 0.06, z * 0.085), "brace")
		end
	end

	if has.shawl then
		egg("chest", V(0.115, 0.06, look.sh_w * 1.32), V(-0.012, look.chest_up - 0.005, 0), "shawl")
		egg("chest", V(0.05, 0.05, 0.12), V(0.075, look.chest_up - 0.005, -0.03), "shawl", 3, CFrame.Angles(0.4, 0, 0))
		egg("chest", V(0.05, 0.17, 0.05), V(front - 0.02, 0.03, 0.11), "shawl", 1, CFrame.Angles(-0.12, 0, 0))
		egg("chest", V(0.022, 0.15, 0.02), V(front + 0.02, 0.02, 0.13), "shawl", 3, CFrame.Angles(-0.12, 0, 0))
	end

	-- -------------------------------------------------------------- arms
	local sleeve = if bare then "skin" else "top"
	local full = ar * (if bare then 1 else 1.08)
	local hand = if has.glove then "glove" else "skin"
	for _, side in { "L", "R" } do
		local steel = look.gauntlet and side == "R"
		local z = if side == "L" then -1 else 1
		ball("sh" .. side, 0.073 * full, V(0, 0, 0), sleeve)
		rod("up" .. side, 0.059 * full, 0, look.upper, sleeve)
		ball("fo" .. side, 0.053 * full, V(0, 0, 0), sleeve)
		local fore: number, h: number = look.fore, look.hand_r
		local c = 0.04 * h
		if steel then
			rod("foR", 0.1 * ar, fore * 0.02, fore * 0.3, "steel")
			rod("foR", 0.085 * ar, fore * 0.3, fore * 0.62, "steel", 3)
			rod("foR", 0.076 * ar, fore * 0.62, fore, "steel")
			box("haR", V(0.15, 0.15, 0.145) * h, V(0, c, 0), "steel")
			for _, q in { -0.045, 0, 0.045 } do
				egg("haR", V(0.03, 0.03, 0.024) * h, V(0.056 * h, c + 0.066 * h, q * h), "steel", 3)
			end
			continue
		end
		rod("fo" .. side, 0.049 * full, 0, fore * 0.9, sleeve)
		if coat then
			rod("fo" .. side, 0.04 * ar, fore * 0.88, fore * 0.985, "shirt")
		elseif has.trim and not bare then
			rod("fo" .. side, 0.051 * full, fore * 0.78, fore * 0.9, "trim")
		end
		if top == "track" and not plain then
			box("up" .. side, V(0.02, look.upper * 0.9, 0.012), V(0, look.upper * 0.5, 0.058 * full * z), "trim")
			box("fo" .. side, V(0.02, fore * 0.74, 0.012), V(0, fore * 0.38, 0.048 * full * z), "trim")
		end
		local fist = box("ha" .. side, V(0.088, 0.094, 0.082) * h, V(0, c, 0), hand)
		local thumb = box("ha" .. side, V(0.03, 0.05, 0.034) * h, V(0.05 * h, c - 0.004, 0.012 * h * z), hand, 2, CFrame.Angles(0, 0, -0.35))
		if side == "L" then
			self.handL = { fist, thumb }
		else
			self.handR = { fist, thumb }
		end
	end

	-- -------------------------------------------------------------- head
	local h: number = look.head_r
	local function at(x: number, y: number, z: number): Vector3
		return V(x, y, z) * h
	end
	rod("neck", 0.055 * math.sqrt(ar), 0, 0.1 + look.neck + 0.05 * h, "skin", 2)
	egg("head", V(0.1, 0.116, 0.083) * h, at(0, 0.112, 0), "skin")
	local jaw = if look.female then 0.94 else 1
	egg("head", V(0.07 * jaw, 0.06 * jaw, 0.062 * jaw) * h, at(0.032, 0.036, 0), "skin")
	egg("head", V(0.02, 0.026, 0.015) * h, at(0.106, 0.084, 0), "skin", 3, CFrame.Angles(0, 0, 0.3))
	if not plain then
		for _, z in { -1, 1 } do
			egg("head", V(0.022, 0.034, 0.014) * h, at(-0.012, 0.086, 0.08 * z), "skin", 2)
		end
	end
	local face = look.face
	if face.wild then
		for _, z in { -1, 1 } do
			egg("head", V(0.02, 0.034, 0.033) * h, at(0.072, 0.106, 0.037 * z), "skin", 2)
			egg("head", V(0.02, 0.027, 0.026) * h, at(0.08, 0.107, 0.037 * z), "eye", 3)
			ball("head", 0.0105 * h, at(0.095, 0.107, 0.037 * z + 0.003), "sole", 2)
			box("head", V(0.014, 0.013, 0.05) * h, at(0.088, 0.146, 0.038 * z), "hair", 1, CFrame.Angles(0.35 * z, 0, 0))
		end
		egg("head", V(0.02, 0.022, 0.034) * h, at(0.085, 0.03, 0), "sole", 2)
		box("head", V(0.012, 0.01, 0.04) * h, at(0.1, 0.042, 0), "eye", 3)
	else
		local scowl: number = face.scowl or 0.35
		for _, z in { -1, 1 } do
			if not face.shades then
				box("head", V(0.014, 0.025, 0.036) * h, at(0.085, 0.104, 0.037 * z), "eye", 3, CFrame.Angles(0, -0.42 * z, 0))
				box("head", V(0.014, 0.026, 0.02) * h, at(0.088, 0.104, 0.033 * z), "eye", 1, CFrame.Angles(0, -0.42 * z, 0))
			end
			box("head", V(0.018, 0.019, 0.058) * h, at(0.086, 0.13 + (0.037 - 0.03) * scowl, 0.037 * z), if has.brow then "brow" else "hair", 2, CFrame.Angles(0, -0.38 * z, 0) * CFrame.Angles(-math.atan(scowl) * z, 0, 0))
		end
		if face.shades then
			box("head", V(0.02, 0.042, 0.15) * h, at(0.088, 0.106, 0), "eye", 1)
			box("head", V(0.01, 0.014, 0.03) * h, at(0.098, 0.113, 0.045), "eye", 3)
		end
		box("head", V(0.014, 0.013, 0.05) * h, at(if face.beard then 0.13 else 0.094, 0.032, 0), if face.beard then "skin" else "eye", if face.beard then 2 else 1)
		if face.scar then
			box("head", V(0.012, 0.07, 0.014) * h, at(0.085, 0.128, 0.05), "scar", 1, CFrame.Angles(0.25, -0.4, 0))
		end
	end
	if face.beard then
		egg("head", V(0.09, 0.062, 0.078) * h, at(0.044, 0.01, 0), "hair")
		for _, z in { -1, 1 } do
			box("head", V(0.04, 0.085, 0.016) * h, at(0.014, 0.056, 0.076 * z), "hair")
		end
	end
	self:hair(look, egg, rod, bar, ball, at, h)

	-- -------------------------------------------------------------- what he might be holding
	local function weapon(name: string, make: () -> ())
		held = name
		make()
		held = nil
	end
	local c = 0.04 * look.hand_r
	local function hold(x: number, y: number, z: number): Vector3
		return V(x, y + c, z)
	end
	if look.weapon == "bat" then
		weapon("bat", function()
			bar("haR", 0.02, hold(-0.07, 0, 0), hold(0.2, 0.03, 0), "wood", 2)
			bar("haR", 0.032, hold(0.2, 0.03, 0), hold(0.62, 0.1, 0), "wood")
		end)
	elseif look.weapon == "batons" then
		weapon("batons", function()
			for _, side in { "L", "R" } do
				bar("ha" .. side, 0.017, hold(-0.1, 0, 0), hold(0.46, 0.05, 0), "steel")
			end
		end)
	elseif look.weapon == "cane" then
		weapon("cane", function()
			bar("haR", 0.016, hold(-0.09, 0, 0), hold(0.8, 0, 0), "cane")
			egg("haR", V(0.036, 0.032, 0.032), hold(-0.09, 0, 0), "steel")
			bar("haR", 0.018, hold(0.75, 0, 0), hold(0.8, 0, 0), "steel")
		end)
		weapon("sword", function()
			bar("haR", 0.018, hold(-0.1, 0, 0), hold(0.03, 0, 0), "cane")
			egg("haR", V(0.03, 0.028, 0.028), hold(-0.1, 0, 0), "steel")
			box("haR", V(0.02, 0.085, 0.085), hold(0.04, 0, 0), "steel")
			box("haR", V(0.84, 0.03, 0.012), hold(0.47, 0, 0), "blade")
		end)
	end
	if has.gun then
		weapon("pistol", function()
			box("haR", V(0.05, 0.21, 0.04), hold(0.045, 0.085, 0), "gun")
			box("haR", V(0.1, 0.046, 0.036), hold(0, 0.012, 0), "gun", 2)
		end)
	end

	for _, b in bits do
		table.insert(self.parts, b.part)
	end
	self.glow.FillTransparency = 1
	self.glow.FillColor = Color3.new(1, 1, 1)
	self.glow.OutlineColor = Color3.fromRGB(16, 10, 20)
	self.glow.OutlineTransparency = 0
	self.glow.DepthMode = Enum.HighlightDepthMode.Occluded
	self.glow.Parent = model
	self:dress(0)
	self:hold(look.weapon)
	return self :: any
end

--- Everything that sits on top of his head.
function Body.hair(self: any, look: Look, egg: any, rod: any, bar: any, ball: any, at: any, h: number)
	local style: string = look.hair
	local seed = Random.new(7)
	if style == "slick" then
		egg("head", V(0.094, 0.082, 0.087) * h, at(-0.04, 0.158, 0), "hair")
		egg("head", V(0.098, 0.034, 0.07) * h, at(-0.012, 0.222, 0), "hair", 3, CFrame.Angles(0, 0, 0.14))
		egg("head", V(0.04, 0.08, 0.066) * h, at(-0.09, 0.11, 0), "hair")
	elseif style == "crop" then
		egg("head", V(0.106, 0.096, 0.088) * h, at(-0.018, 0.142, 0), "hair")
	elseif style == "beanie" then
		egg("head", V(0.114, 0.108, 0.098) * h, at(-0.01, 0.157, 0), "hat")
		rod("head", 0.106 * h, 0.122 * h, 0.168 * h, "hat", 2, -0.004 * h)
	elseif style == "ponytail" then
		egg("head", V(0.108, 0.1, 0.09) * h, at(-0.02, 0.144, 0), "hair")
		egg("tailhair", V(0.04, 0.09, 0.036) * h, V(-0.03, -0.07, 0) * h, "hair", 1, CFrame.Angles(0, 0, -0.5))
		egg("tailhair", V(0.03, 0.1, 0.028) * h, V(-0.1, -0.2, 0) * h, "hair", 2, CFrame.Angles(0, 0, -0.2))
	elseif style == "flatcap" then
		egg("head", V(0.106, 0.092, 0.088) * h, at(-0.018, 0.12, 0), "hair")
		egg("head", V(0.142, 0.05, 0.112) * h, at(-0.006, 0.19, 0), "hat", 1, CFrame.Angles(0, 0, -0.157))
		egg("head", V(0.066, 0.014, 0.078) * h, at(0.118, 0.158, 0), "hat", 2, CFrame.Angles(0, 0, -0.28))
	elseif style == "bob" then
		egg("head", V(0.112, 0.104, 0.098) * h, at(-0.022, 0.142, 0), "hair")
		egg("head", V(0.078, 0.11, 0.1) * h, at(-0.046, 0.08, 0), "hair")
		egg("head", V(0.034, 0.05, 0.05) * h, at(0.06, 0.18, 0.03), "hair", 1, CFrame.Angles(0.3, 0, -0.3))
		if look.colour.streak then
			egg("head", V(0.03, 0.06, 0.016) * h, at(0.056, 0.176, 0.062), "streak", 1, CFrame.Angles(0.2, 0, -0.3))
		end
	elseif style == "wild" then
		egg("head", V(0.104, 0.094, 0.088) * h, at(-0.022, 0.144, 0), "hair")
		for i = 1, 13 do
			local a, b = seed:NextNumber(-1.9, 1.3), seed:NextNumber(-1.1, 1.1)
			local d = V(-math.sin(a) * math.cos(b) - 0.25, math.cos(a) * math.cos(b), math.sin(b))
			local root = V(-0.02, 0.14, 0) + V(d.X * 0.085, d.Y * 0.08, d.Z * 0.075)
			local tip = root + (d + V(seed:NextNumber(-0.5, 0.5), seed:NextNumber(-0.4, 0.6), seed:NextNumber(-0.5, 0.5))).Unit * seed:NextNumber(0.06, 0.12)
			bar("head", 0.013 * h, root * h, tip * h, "hair", 1 + i % 3)
		end
	elseif style == "tied" then
		egg("head", V(0.1, 0.088, 0.089) * h, at(-0.03, 0.152, 0), "hair")
		egg("head", V(0.09, 0.03, 0.07) * h, at(-0.02, 0.212, 0), "hair", 3, CFrame.Angles(0, 0, 0.16))
		egg("tailhair", V(0.034, 0.09, 0.034) * h, V(-0.02, -0.13, 0) * h, "hair")
		egg("tailhair", V(0.022, 0.1, 0.022) * h, V(-0.05, -0.27, 0) * h, "hair", 2)
	elseif style == "bun" then
		egg("head", V(0.108, 0.1, 0.092) * h, at(-0.022, 0.142, 0), "hair")
		egg("head", V(0.05, 0.05, 0.05) * h, at(-0.112, 0.13, 0), "hair", 3)
		egg("head", V(0.07, 0.076, 0.074) * h, at(-0.13, 0.13, 0), "hair")
		for _, z in { -1, 1 } do
			egg("head", V(0.05, 0.05, 0.03) * h, at(0.05, 0.172, 0.05 * z), "hair", 3, CFrame.Angles(0.4 * z, 0, -0.5))
			egg("head", V(0.014, 0.05, 0.012) * h, at(0.03, 0.09, 0.084 * z), "hair", 1)
		end
		if look.colour.streak then
			for _, z in { -1, 1 } do
				egg("head", V(0.066, 0.022, 0.024) * h, at(0.03, 0.216, 0.032 * z), "streak", 1, CFrame.Angles(0, 0, -0.5))
			end
			egg("head", V(0.05, 0.02, 0.05) * h, at(-0.15, 0.17, 0), "streak", 2)
		end
		if look.colour.flower then
			for i = 0, 5 do
				ball("head", 0.019 * h, at(-0.085 - 0.012 * (i % 2), 0.2 - i * 0.024, 0.07 + 0.012 * (i % 2)), "flower", 1 + i % 3)
			end
		end
		for _, z in { -1, 1 } do
			if look.colour.gold then
				ball("head", 0.013 * h, at(-0.008, 0.045, 0.086 * z), "gold")
			end
		end
	elseif style == "curls" then
		egg("head", V(0.092, 0.08, 0.08) * h, at(-0.026, 0.152, 0), "hair")
		for i = 0, 15 do
			local u = i / 15
			local y = 0.212 + 0.026 * math.sin(u * math.pi) + seed:NextNumber(-0.008, 0.02) - 0.04 * math.max(0, u - 0.7)
			ball("head", seed:NextNumber(0.026, 0.038) * h, at(0.1 - 0.19 * u, y, seed:NextNumber(-0.055, 0.055)), "hair", 1 + i % 3)
		end
	end
end

local GRIME = Color3.fromRGB(86, 72, 62)
-- how much of the night is on him, for clean, marked, filthy and ruined
local WORN = { [0] = 0, 0.14, 0.34, 0.52 }

--- Colour him in. The suit keeps score: it starts clean and ends up dirty and torn.
function Body.dress(self: any, tier: number)
	self.tier = tier
	local has = self.look.colour
	for _, b: Bit in self.bits do
		local mat = b.mat
		-- sleeves go first, then the tie
		if tier >= 2 and b.bone == "foL" and mat == "top" then
			mat = "shirt"
		elseif tier >= 3 and b.bone == "foR" and mat == "top" then
			mat = "skin"
		end
		local ramp = has[mat] or has.top
		local c = hex(ramp[b.tone] or ramp[1])
		if tier > 0 and (mat == "top" or mat == "legs") then
			-- not evenly: knees, elbows and hems take the worst of it
			local low = if b.bone:sub(1, 2) == "sn" or b.bone:sub(1, 2) == "fo" or b.bone == "tail" or b.bone:sub(1, 2) == "fl" then 1.25 else 0.8
			c = c:Lerp(GRIME, math.min(0.8, WORN[tier] * low))
		end
		b.part.Color = c
		if mat == "tie" and tier >= 3 then
			b.part.Transparency = 1
		end
	end
end

--- Put something in his hands, or nothing.
function Body.hold(self: any, name: string)
	self.held = name
	for _, b: Bit in self.bits do
		if b.held then
			b.part.Transparency = if b.held == name then 0 else 1
		end
	end
end

local function grip(hand: { Bit }, look: Look, open: boolean)
	local h = look.hand_r * look.size * S
	for i, b in hand do
		b.part.Size = if not open then b.size elseif i == 1 then V(0.036, 0.13, 0.08) * h else V(0.028, 0.062, 0.03) * h
	end
end

--[[ Stand him somewhere. `floor` is the spot between his feet, and `face` is 1 for right and -1 for left. ]]
function Body.pose(self: any, pose: Rig.Pose, floor: Vector3, face: number)
	local look = self.look
	local f = Rig.solve(look, pose)
	if look.hair == "ponytail" or look.hair == "tied" then
		local k = look.size * look.head_r * S
		f.tailhair = f.head * CFrame.new(V(-0.105, 0.17, 0) * k) * CFrame.Angles(0, 0, math.rad(pose[45] * 1.1))
	end
	local openL, openR = pose[41] > 0.5, pose[42] > 0.5
	if openL ~= self.openL then
		self.openL = openL
		grip(self.handL, look, openL)
	end
	if openR ~= self.openR then
		self.openR = openR
		grip(self.handR, look, openR)
	end
	local at: { CFrame } = self.at
	local left = face < 0
	for i, b: Bit in self.bits do
		local c = f[b.bone] * b.at
		at[i] = (if left then Rig.mirror(c) else c) + floor
	end
end

--- Flash, for when he is hit. 0 is not at all.
function Body.flash(self: any, amount: number, colour: Color3?)
	self.glow.FillTransparency = 1 - amount
	self.glow.FillColor = colour or Color3.new(1, 1, 1)
end

function Body.destroy(self: any)
	self.model:Destroy()
end

return Body
