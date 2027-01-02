--!strict
--[[
	Short-lived marks on the world: impact stars, dust, sparks, splinters, tracers, lightning, warnings on the ground and
	floating words. Places are given the way the rules give them: x along the street, y up and down the road, z off the
	ground, all in the browser version's pixels.
]]
local Ui = require(script.Parent.Ui)

local Fx = {}
Fx.__index = Fx

local V, C = Vector3.new, CFrame.new
local hex = Color3.fromHex
local FLAT = CFrame.Angles(-math.pi / 2, 0, 0) -- something that faces the camera, lying on its back
local FACING = CFrame.Angles(0, math.pi / 2, 0) -- and one turned to the camera
local AWAY = C(0, -400, 0)
local LANE = 1.85 / 16 -- studs of depth for each step up or down the road
local MOST = 170

type Shape = "box" | "ball" | "egg" | "rod" | "hoop"
type Bit = {
	part: BasePart, shape: Shape, t: number, life: number,
	line: UIStroke?, -- a hoop is drawn by this, and its part is not seen
	move: (b: Bit, u: number, dt: number) -> CFrame,
	a: number, -- how solid it is at first
	hold: number, -- the share of its life before it starts to fade
	pulse: boolean?,
	size: Vector3, grow: Vector3?,
	pos: Vector3, vel: Vector3, turn: CFrame, spin: CFrame?, g: number, floor: number?,
}
type Lamp = { hook: Attachment, light: PointLight, t: number, life: number, b: number }
type Word = { label: TextLabel, at: Vector3, t: number, life: number, rise: number, dx: number, dy: number, w: number, h: number }
type Piece = { part: BasePart, pos: Vector3, vel: Vector3, cf: CFrame, spin: CFrame, rest: number, floor: number, bounced: boolean, done: number, final: CFrame }

export type Fx = typeof(setmetatable({} :: {
	at: (number, number, number) -> Vector3,
	folder: Folder,
	free: { [string]: { BasePart } },
	bits: { Bit },
	lamps: { Lamp },
	spare: { Lamp },
	words: { Word },
	pieces: { Piece },
	root: Frame,
	busy: () -> { Rect },
	calm: boolean,
	light: boolean,
	moved: { BasePart },
	to: { CFrame },
}, Fx))

function Fx.new(at: (number, number, number) -> Vector3): Fx
	local folder = Instance.new("Folder")
	folder.Name = "Effects"
	folder.Parent = workspace
	return setmetatable({
		at = at, folder = folder, free = {}, bits = {}, lamps = {}, spare = {}, words = {}, pieces = {}, root = Ui.layer("Words", 2),
		busy = function(): { Rect }
			return {}
		end,
		calm = false, light = false, moved = {}, to = {},
	}, Fx) :: any
end

local function still(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
end

function Fx.take(self: Fx, shape: Shape, colour: Color3, neon: boolean): BasePart
	local list = self.free[shape]
	if not list then
		list = {}
		self.free[shape] = list
	end
	local p = table.remove(list)
	if not p then
		local n = Instance.new("Part")
		still(n)
		n.TopSurface = Enum.SurfaceType.Smooth
		n.BottomSurface = Enum.SurfaceType.Smooth
		if shape == "ball" then
			n.Shape = Enum.PartType.Ball
		elseif shape == "rod" then
			n.Shape = Enum.PartType.Cylinder
		elseif shape == "egg" then
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = n
		elseif shape == "hoop" then
			local g: SurfaceGui = Ui.make("SurfaceGui", n, { Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(200, 200), LightInfluence = 0, Brightness = 1.6, MaxDistance = 1000 })
			local round = Ui.frame(g, 12, 12, 176, 176)
			Ui.round(round, 1)
			Ui.border(round, 12, colour)
			n.Transparency = 1
		end
		n.Parent = self.folder
		p = n
	end
	local part = p :: BasePart
	part.Color = colour
	part.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	return part
end

local function float(b: Bit, _: number, dt: number): CFrame
	b.pos += b.vel * dt
	return C(b.pos) * b.turn
end
local function fly(b: Bit, _: number, dt: number): CFrame
	b.vel -= V(0, b.g * dt, 0)
	b.pos += b.vel * dt
	local floor = b.floor
	if floor and b.pos.Y < floor and b.vel.Y < 0 then
		b.pos = V(b.pos.X, floor, b.pos.Z)
		b.vel = V(b.vel.X * 0.5, -b.vel.Y * 0.4, b.vel.Z * 0.5)
		if b.vel.Y < 2 then
			b.vel = V(0, 0, 0)
			b.g = 0
			b.spin = nil
		end
	end
	if b.spin then
		b.turn *= b.spin
	end
	return C(b.pos) * b.turn
end

type Make = { colour: Color3, neon: boolean?, size: Vector3, grow: Vector3?, pos: Vector3, vel: Vector3?, turn: CFrame?, spin: CFrame?, life: number, a: number?, hold: number?, g: number?, floor: number?, pulse: boolean? }
--- One piece of an effect. `life` is in ticks, sixty to the second.
function Fx.bit(self: Fx, shape: Shape, o: Make): Bit?
	if #self.bits >= MOST then
		return nil
	end
	local p = self:take(shape, o.colour, o.neon ~= false)
	local b: Bit = {
		part = p, shape = shape, t = 0, life = o.life, move = if o.g then fly else float, a = o.a or 1, hold = o.hold or 0, pulse = o.pulse,
		size = o.size, grow = o.grow, pos = o.pos, vel = o.vel or Vector3.zero, turn = o.turn or CFrame.identity, spin = o.spin, g = o.g or 0, floor = o.floor,
	}
	p.Size = o.size
	p.CFrame = C(b.pos) * b.turn
	if shape == "hoop" then
		local line = p:FindFirstChildWhichIsA("UIStroke", true) :: UIStroke
		line.Color = o.colour
		line.Transparency = 1 - b.a
		b.line = line
	else
		p.Transparency = 1 - b.a
	end
	table.insert(self.bits, b)
	return b
end

local rand = function(a: number, b: number): number
	return a + (b - a) * math.random()
end

-- ---------------------------------------------------------------- blows
--- A star where a blow lands. `big` is its size in studs.
function Fx.star(self: Fx, x: number, y: number, z: number, big: number, colour: string, core: string?)
	local p = self.at(x, y, z) + V(0, 0, 1.1)
	local n = if self.light then 5 else 8
	local off = math.random() * math.pi
	local tint = hex(colour)
	for i = 1, n do
		local a = off + (i / n) * math.pi * 2 + rand(-0.16, 0.16)
		local long = big * (if i % 2 == 0 then 1 else 0.62) * rand(0.85, 1.1)
		local dir = V(math.cos(a), math.sin(a), 0)
		local turn = CFrame.Angles(0, 0, a)
		self:bit("box", { colour = tint, size = V(long, 0.2, 0.2), grow = V(-long * 0.9, -0.16, -0.1), pos = p + dir * long * 0.42, vel = dir * big * 7, turn = turn, life = 9, hold = 0.5 })
	end
	self:bit("egg", { colour = hex(core or "ffffff"), size = V(big * 0.75, big * 0.75, 0.4), grow = V(-big * 0.7, -big * 0.7, -0.3), pos = p, life = 7, hold = 0.6 })
end
--- A ring of light opening out towards the camera.
function Fx.ping(self: Fx, x: number, y: number, z: number, big: number, colour: string)
	self:bit("hoop", { colour = hex(colour), size = V(big * 0.5, big * 0.5, 0.05), grow = V(big * 2, big * 2, 0), pos = self.at(x, y, z) + V(0, 0, 0.9), life = 15, a = 0.85 })
end
--- A ring of light running out along the ground.
function Fx.wave(self: Fx, x: number, y: number, big: number, colour: string)
	for i = 0, 1 do
		self:bit("hoop", { colour = hex(colour), size = V(big * 0.6, big * 0.6, 0.05), grow = V(big * (1.8 - i * 0.6), big * (1.8 - i * 0.6), 0), pos = self.at(x, y, 1) + V(0, i * 0.03, 0), turn = FLAT, life = 20 + i * 5, a = 0.85 - i * 0.35 })
	end
end
--- The glint over a head that says a blow is coming.
function Fx.glint(self: Fx, x: number, y: number, z: number, big: number, colour: string)
	local p = self.at(x, y, z) + V(0, 0, 0.9)
	local tint = hex(colour)
	for _, a in { 0, math.pi / 2 } do
		self:bit("box", { colour = tint, size = V(big * 2, 0.13, 0.13), grow = V(-big * 1.9, -0.06, -0.06), pos = p, turn = CFrame.Angles(0, 0, a), spin = nil, life = 15, hold = 0.5 })
	end
	self:bit("egg", { colour = Color3.new(1, 1, 1), size = V(0.6, 0.6, 0.3) * big, grow = V(-0.56, -0.56, -0.2) * big, pos = p, life = 12, hold = 0.5 })
end
function Fx.sparks(self: Fx, x: number, y: number, z: number, n: number, dir: number, colour: string?)
	local p = self.at(x, y, z) + V(0, 0, 0.6)
	local tint = hex(colour or "ffd070")
	for _ = 1, if self.light then n // 2 else n do
		local v = V(dir * rand(3, 16) + rand(-5, 5), rand(4, 16), rand(-4, 6))
		self:bit("box", { colour = tint, size = V(0.5, 0.09, 0.09), grow = V(-0.35, 0, 0), pos = p, vel = v, turn = CFrame.Angles(0, 0, math.atan2(v.Y, v.X)), g = 46, life = rand(16, 30), hold = 0.3, floor = 0.06 })
	end
end
--- Sweat, flung off by a heavy blow.
function Fx.sweat(self: Fx, x: number, y: number, z: number, dir: number, heavy: boolean)
	local p = self.at(x, y, z) + V(0, 0, 0.5)
	for _ = 1, if heavy then 5 else 2 do
		local s = rand(0.1, 0.2)
		self:bit("ball", { colour = hex("dff2ff"), neon = false, size = V(s, s, s), pos = p, vel = V(dir * rand(3, 13), rand(3, 13), rand(-3, 4)), g = 46, life = rand(18, 30), a = 0.75, hold = 0.5, floor = 0.05 })
	end
end

-- ---------------------------------------------------------------- dust, smoke and splinters
function Fx.dust(self: Fx, x: number, y: number, n: number, big: number, wet: boolean?)
	local p = self.at(x, y, 2)
	local tint = if wet then hex("b8c8ec") else hex("c8b8a8")
	for _ = 1, if self.light then math.ceil(n / 2) else n do
		local s = rand(0.3, 0.6) * big
		self:bit("egg", { colour = tint, neon = false, size = V(s, s * 0.7, s), grow = V(s * 1.9, s * 1.1, s * 1.9), pos = p + V(rand(-0.5, 0.5) * big, 0.1, rand(-0.2, 0.5)), vel = V(rand(-4, 4) * big, rand(0.8, 2.6), rand(-0.6, 1)), life = rand(16, 26), a = if wet then 0.4 else 0.5 })
	end
end
function Fx.smoke(self: Fx, x: number, y: number, z: number, big: number, colour: string?)
	local p = self.at(x, y, z)
	for _ = 1, if self.light then 2 else 4 do
		local s = rand(0.7, 1.3) * big
		self:bit("egg", { colour = hex(colour or "9a92a8"), neon = false, size = V(s, s, s), grow = V(s * 1.4, s * 1.4, s), pos = p + V(rand(-0.7, 0.7), rand(-0.3, 0.6), rand(-0.3, 0.6)), vel = V(rand(-1.4, 1.4), rand(1.4, 4), 0), life = rand(24, 40), a = 0.42 })
	end
end
local STUFF: { [string]: { string } } = {
	wood = { "b8864c", "d8a868", "8a5a34" }, metal = { "a8b4c4", "6a7488", "d0d8e4" }, plastic = { "e0ac18", "2c4a34", "b82430" }, mixed = { "8a8494", "b0683c", "5c5668" },
}
function Fx.debris(self: Fx, x: number, y: number, stuff: string, dir: number, n: number)
	local list = STUFF[stuff] or STUFF.mixed
	for i = 1, if self.light then math.ceil(n / 2) else n do
		local s = rand(0.16, 0.42)
		self:bit("box", {
			colour = hex(list[1 + i % #list]), neon = false, size = V(s, s * rand(0.3, 0.9), s * rand(0.4, 1)), pos = self.at(x + rand(-11, 11), y, rand(8, 38)), vel = V(dir * rand(2, 11) + rand(-4, 4), rand(6, 17), rand(-3, 6)),
			turn = CFrame.Angles(rand(0, 6), rand(0, 6), 0), spin = CFrame.Angles(rand(-0.3, 0.3), rand(-0.2, 0.2), rand(-0.3, 0.3)), g = 50, life = rand(60, 100), hold = 0.7, floor = 0.1,
		})
	end
end
--- Somebody breaks something: every part of it flies off and comes to rest on the road.
function Fx.shatter(self: Fx, model: Instance, dir: number)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local s = p.Size
			local low = math.min(s.X, s.Y, s.Z)
			-- it ends up lying on its broadest side
			local lie = if low == s.Y then CFrame.identity elseif low == s.X then CFrame.Angles(0, 0, math.pi / 2) else CFrame.Angles(math.pi / 2, 0, 0)
			local cf = p.CFrame
			local out = V(dir * rand(1, 7) + rand(-3.4, 3.4), rand(4, 13), rand(-2.4, 3.6))
			table.insert(self.pieces, {
				part = p, pos = cf.Position, vel = out, cf = cf.Rotation, spin = CFrame.Angles(rand(-9, 9), rand(-9, 9), rand(-9, 9)), rest = 0, floor = low / 2 + 0.01, bounced = false, done = 0,
				final = CFrame.Angles(0, rand(-3, 3), 0) * lie,
			})
			if p.Material == Enum.Material.Neon then
				p.Material = Enum.Material.SmoothPlastic
			end
		elseif p:IsA("Light") then
			p.Enabled = false
		end
	end
end
--- Anything still falling is where it was going to land, and nobody is left to care about the rest.
function Fx.forget(self: Fx)
	table.clear(self.pieces)
end

-- ---------------------------------------------------------------- guns
function Fx.casing(self: Fx, x: number, y: number, z: number, dir: number)
	self:bit("rod", { colour = hex("f0b838"), neon = false, size = V(0.26, 0.11, 0.11), pos = self.at(x, y, z) + V(0, 0, 0.4), vel = V(-dir * rand(3, 7), rand(8, 12), 2), turn = CFrame.Angles(0, 1, 0), spin = CFrame.Angles(0.4, 0.2, 0.5), g = 50, life = 140, hold = 0.85, floor = 0.07 })
end
--- A line of light from here to there, in studs.
function Fx.streak(self: Fx, from: Vector3, to: Vector3, thick: number, colour: string, life: number, a: number?)
	local d = to - from
	if d.Magnitude < 0.05 then
		return
	end
	self:bit("box", { colour = hex(colour), size = V(thick, thick, d.Magnitude), grow = V(-thick * 0.7, -thick * 0.7, 0), pos = (from + to) / 2, turn = CFrame.lookAt(Vector3.zero, d), life = life, a = a or 1 })
end
function Fx.tracer(self: Fx, x0: number, x1: number, y: number, z: number, hero: boolean)
	local a, b = self.at(x0, y, z), self.at(x1, y, z)
	self:streak(a, b, 0.12, if hero then "fff0b0" else "ffb090", 7)
	self:streak(a, b, 0.34, if hero then "ffa030" else "ff5030", 9, 0.4)
end

-- ---------------------------------------------------------------- warnings and weather
--- Something is about to come down here. The bright middle fills the ring as its time runs out.
function Fx.mark(self: Fx, x: number, y: number, r: number, life: number)
	local wide, deep = r / 8, r * 0.46 * LANE * 2
	local p = self.at(x, y, 0) + V(0, 0.05, 0)
	self:bit("egg", { colour = hex("ff2a20"), size = V(wide, 0.05, deep), pos = p, life = life, a = 0.4, hold = 1, pulse = true })
	self:bit("egg", { colour = hex("ff7a50"), size = V(wide * 0.05, 0.08, deep * 0.05), grow = V(wide * 0.95, 0, deep * 0.95), pos = p + V(0, 0.02, 0), life = life, a = 0.55, hold = 1 })
end
--- This whole lane is about to be a bad place to stand.
function Fx.band(self: Fx, x0: number, x1: number, y: number, deep: number, colour: string, a: number, life: number)
	local from, to = self.at(math.min(x0, x1), y, 0), self.at(math.max(x0, x1), y, 0)
	self:bit("box", { colour = hex(colour), size = V(to.X - from.X, 0.05, deep * LANE), pos = (from + to) / 2 + V(0, 0.05, 0), life = life, a = a * 0.8, hold = 0.8, pulse = true })
end
--- The road opening up: a dark split with the light going out of it.
function Fx.fissure(self: Fx, x: number, y: number, dir: number)
	for i = 0, 2 do
		local p = self.at(x - dir * i * 9 + rand(-3, 3), y + rand(-3, 3), 0)
		local turn = CFrame.Angles(0, rand(-0.5, 0.5), 0)
		local long = rand(0.6, 1.4)
		self:bit("box", { colour = hex("0a0810"), neon = false, size = V(long, 0.06, 0.24), pos = p + V(0, 0.04, 0), turn = turn, life = 90, hold = 0.6 })
		self:bit("box", { colour = hex("ff9a3c"), size = V(long * 0.8, 0.5, 0.12), grow = V(0, -0.45, 0), pos = p + V(0, 0.2, 0), turn = turn, life = 24 })
	end
	self:debris(x, y, "mixed", dir, 2)
end
--- One stroke of lightning, from the top of the picture to this spot.
function Fx.lightning(self: Fx, x: number, y: number, z: number?)
	local foot = self.at(x, y, z or 0)
	local n = 9
	local last = foot
	for i = 1, n do
		local u = i / n
		local next = foot + V(rand(-1.3, 1.3) * u + 0.8 * u, 26 * u, rand(-0.5, 0.5) - 2 * u)
		self:streak(last, next, 0.5, "7a5cff", 12, 0.5)
		self:streak(last, next, 0.18, "ffffff", 14)
		if i == 5 then
			self:streak(next, next + V(rand(2, 4), -4, 0), 0.12, "c8c0ff", 8)
		end
		last = next
	end
	if not z then
		self:bit("egg", { colour = hex("0a0812"), neon = false, size = V(2.9, 0.05, 1.8), pos = foot + V(0, 0.05, 0), life = 110, a = 0.75, hold = 0.5 })
	end
end
--- Scraps of the street dragged towards one point.
function Fx.gust(self: Fx, x: number, y: number, colour: string)
	local p = self.at(x, y, 40)
	for _ = 1, 9 do
		local t = math.random() * math.pi * 2
		local d = V(math.cos(t) * rand(4, 9), rand(-2, 3), math.sin(t) * rand(2, 5))
		self:bit("box", { colour = hex(colour), size = V(0.7, 0.07, 0.07), pos = p + d, vel = -d * 3, turn = CFrame.lookAt(Vector3.zero, d) * FACING, life = 20, a = 0.7 })
	end
end

--- A bloom of light for a moment. `r` is how far it reaches, in studs.
function Fx.flare(self: Fx, x: number, y: number, z: number, r: number, colour: string, strong: number, life: number)
	if self.light or #self.lamps > 7 then
		return
	end
	local l = table.remove(self.spare)
	if not l then
		local hook = Instance.new("Attachment")
		hook.Parent = workspace.Terrain
		local light = Instance.new("PointLight")
		light.Shadows = false
		light.Parent = hook
		l = { hook = hook, light = light, t = 0, life = 1, b = 1 }
	end
	local m = l :: Lamp
	m.hook.WorldPosition = self.at(x, y, z) + V(0, 0, 2)
	m.light.Color = hex(colour)
	m.light.Range = r
	m.light.Brightness = strong * 0.35
	m.light.Enabled = true
	m.t, m.life, m.b = 0, life, strong * 0.35
	table.insert(self.lamps, m)
end

-- ---------------------------------------------------------------- floating words
export type WordOptions = { colour: string?, big: boolean?, life: number?, rise: number? }
--- A word that floats up from a place on the street. It moves aside for the gauges and for words already up.
function Fx.word(self: Fx, say: string, x: number, y: number, z: number, o: WordOptions?)
	local opt: WordOptions = o or {}
	if #self.words > 9 then
		(table.remove(self.words, 1) :: Word).label:Destroy()
	end
	local size = if opt.big then 46 else 31
	local w, h = #say * size * 0.47 + 16, size * 1.06
	local label = Ui.text(self.root, 0, 0, w, h, say, size, hex(opt.colour or "ffffff"), 0, Ui.HEAD)
	label.AnchorPoint = Vector2.new(0.5, 1)
	Ui.outline(label, if opt.big then 3.4 else 2.6)
	local at = self.at(x, y, z)
	local p, seen = self:screen(at)
	local dx, dy = 0, 0
	if seen then
		-- keep it on the screen, and off anything already written there
		dx = math.clamp(p.X, w / 2 + 8, Ui.size.X - w / 2 - 8) - p.X
		local function clash(ny: number): boolean
			local x0, x1, y0, y1 = p.X + dx - w / 2, p.X + dx + w / 2, p.Y + ny - h, p.Y + ny
			for _, q in self.words do
				local c = self:screen(q.at) + Vector2.new(q.dx, q.dy - q.rise * (q.t / q.life))
				if math.abs(c.X - (x0 + x1) / 2) < (w + q.w) / 2 and y0 < c.Y and y1 > c.Y - q.h then
					return true
				end
			end
			for _, r in self.busy() do
				if x0 < r.Max.X and x1 > r.Min.X and y0 < r.Max.Y and y1 > r.Min.Y then
					return true
				end
			end
			return false
		end
		for i = 0, 9 do
			local try = if i % 2 == 0 then -i * 20 else i * 20
			if not clash(try) then
				dy = try
				break
			end
		end
	end
	table.insert(self.words, { label = label, at = at, t = 0, life = opt.life or 46, rise = opt.rise or 30, dx = dx, dy = dy, w = w, h = h })
end
--- Where a place in the world is on the screen, in units.
function Fx.screen(self: Fx, at: Vector3): (Vector2, boolean)
	local cam = workspace.CurrentCamera :: Camera
	local p = cam:WorldToViewportPoint(at)
	-- the glass may start below a notch, so measure from where it really is
	local inset = self.root.AbsolutePosition - Ui.origin()
	return (Vector2.new(p.X, p.Y) - inset) / Ui.scale, p.Z > 0
end

-- ---------------------------------------------------------------- every frame
--- `k` is how many ticks have gone by. Effects carry on through a freeze, which is what makes a freeze read as impact.
function Fx.update(self: Fx, k: number)
	local dt = k / 60
	local parts, to = self.moved, self.to
	table.clear(parts)
	table.clear(to)
	for i = #self.bits, 1, -1 do
		local b = self.bits[i]
		b.t += k
		local u = math.min(1, b.t / b.life)
		if b.t >= b.life then
			local line = b.line
			if line then
				line.Transparency = 1
			else
				b.part.Transparency = 1
			end
			table.insert(self.free[b.shape], b.part)
			table.insert(parts, b.part)
			table.insert(to, AWAY)
			self.bits[i] = self.bits[#self.bits]
			self.bits[#self.bits] = nil
			continue
		end
		table.insert(parts, b.part)
		table.insert(to, b.move(b, u, dt))
		local grow = b.grow
		if grow then
			local s = b.size + grow * u
			b.part.Size = V(math.max(0.05, s.X), math.max(0.05, s.Y), math.max(0.05, s.Z))
		end
		local left = if u <= b.hold then 1 else 1 - (u - b.hold) / (1 - b.hold)
		if b.pulse and not self.calm then
			left *= 0.6 + 0.4 * math.abs(math.sin(b.t * 0.3))
		end
		local line = b.line
		if line then
			line.Transparency = 1 - b.a * left
		else
			b.part.Transparency = 1 - b.a * left
		end
	end
	self:settle(dt)
	if #parts > 0 then
		workspace:BulkMoveTo(parts, to, Enum.BulkMoveMode.FireCFrameChanged)
	end
	for i = #self.lamps, 1, -1 do
		local l = self.lamps[i]
		l.t += k
		if l.t >= l.life then
			l.light.Enabled = false
			table.insert(self.spare, l)
			table.remove(self.lamps, i)
		else
			l.light.Brightness = l.b * (1 - l.t / l.life)
		end
	end
	for i = #self.words, 1, -1 do
		local w = self.words[i]
		w.t += k
		local u = w.t / w.life
		if u >= 1 then
			w.label:Destroy()
			table.remove(self.words, i)
			continue
		end
		local p, seen = self:screen(w.at)
		w.label.Visible = seen
		-- it slows as it rises
		w.label.Position = UDim2.fromOffset(p.X + w.dx, p.Y + w.dy - w.rise * (1 - (1 - u) * (1 - u)))
		local fade = math.clamp((u - 0.68) / 0.32, 0, 1)
		w.label.TextTransparency = fade
		local stroke = w.label:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Transparency = fade
		end
	end
end

function Fx.settle(self: Fx, dt: number)
	local parts, to = self.moved, self.to
	for i = #self.pieces, 1, -1 do
		local q = self.pieces[i]
		if q.done > 0 then
			-- lying down flat
			q.done = math.min(1, q.done + dt * 7)
			table.insert(parts, q.part)
			table.insert(to, C(q.pos) * q.cf:Lerp(q.final, q.done))
			if q.done >= 1 then
				self.pieces[i] = self.pieces[#self.pieces]
				self.pieces[#self.pieces] = nil
			end
			continue
		end
		q.vel -= V(0, 52 * dt, 0)
		q.pos += q.vel * dt
		q.cf *= CFrame.identity:Lerp(q.spin, math.min(1, dt))
		if q.pos.Y < q.floor and q.vel.Y < 0 then
			q.pos = V(q.pos.X, q.floor, q.pos.Z)
			if q.bounced then
				q.done = 0.001
			else
				q.bounced = true
				q.vel = V(q.vel.X * 0.45, -q.vel.Y * 0.3, q.vel.Z * 0.45)
			end
		end
		table.insert(parts, q.part)
		table.insert(to, C(q.pos) * q.cf)
	end
end

--- The stage has gone, and everything hanging in the air over it.
function Fx.clear(self: Fx)
	for _, b in self.bits do
		b.life = 0
	end
	for _, l in self.lamps do
		l.life = 0
	end
	for _, w in self.words do
		w.label:Destroy()
	end
	table.clear(self.words)
	table.clear(self.pieces)
	self:update(0)
end

return Fx
