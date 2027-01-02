--!strict
--[[
	Draws everyone and everything on the street from the state of the game, in between its ticks. It reads the game and
	never changes it, so the same view works whether the fight is being worked out here or on the server.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Body = require(Shared.Body)
local Mood = require(Shared.Mood)
local Poses = require(Shared.Poses)
local FxModule = require(script.Parent.Fx)
local Rules: any = (require :: any)(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Main"))

local View = {}
View.__index = View

local V, C = Vector3.new, CFrame.new
local hex = Color3.fromHex
local PX = 1 / 16 -- studs to a pixel
local LANE = 1.85 / 16 -- studs of depth to a step up or down the road
local WIDE: number = Rules.VIEW_W
local FLOOR0: number = Rules.FLOOR0
local TRAM: any = Rules.TRAM
local AWAY = C(0, -500, 0)

-- how the camera stands: how far its view opens, how much it looks down, and where it looks
local FOV, TILT, FAR, DEEP = 40, math.rad(15), 30.9, 6

export type Placed = { model: Model, parts: { BasePart }, home: { CFrame } }
type Limb = { i: number, trail: Trail, last: Vector3 }
type Dressed = { body: Body.Body, group: Model, limbs: { Limb }, key: string, blob: BasePart, pistol: number? }
type Actor = {
	id: number, d: Dressed, pose: { number }, from: { number }, goal: { number }, anim: string, t0: number, t1: number, blend: number, span: number,
	tier: number, held: string, fade: number, tell: number, ghost: number, stars: { BasePart }?, muzzle: Vector3, floor: Vector3, seen: number,
}
type PropView = { it: Placed, state: number, gone: boolean }
type PickView = { it: Placed, glow: BasePart, kind: string, at: number }

export type Shot = { at: Vector3, far: number, tilt: number?, turn: number?, quick: number? }
export type View = typeof(setmetatable({} :: {
	origin: Vector3,
	street: Model?,
	name: string,
	streets: { [string]: Model },
	folder: Folder,
	fx: FxModule.Fx,
	actors: { [number]: Actor },
	wardrobe: { [string]: { Dressed } },
	props: { [number]: PropView },
	picks: { [number]: PickView },
	shots: { [number]: Placed },
	tiles: { [number]: Placed },
	larder: { [string]: { Placed } },
	lines: { BasePart },
	lineAt: number,
	tram: Placed?,
	tramOn: boolean,
	headlamp: PointLight,
	headhook: Attachment,
	key: PointLight,
	keyhook: Attachment,
	sky: Placed?,
	train: Placed?,
	trainT: number,
	wheel: { part: BasePart, home: CFrame, pod: boolean }?,
	spin: { { part: BasePart, home: CFrame, pod: boolean } },
	mist: { { part: BasePart, home: CFrame } },
	drops: { { part: BasePart, pos: Vector3 } },
	rain: number,
	lit: boolean,
	lamps: { { light: Light, on: boolean } },
	neon: { { part: BasePart, colour: Color3 } },
	parts: { BasePart },
	to: { CFrame },
	frame: number,
	plain: boolean,
	calm: boolean,
	low: boolean,
	shot: Shot?,
	shotW: number,
	shotFrom: Shot?,
	punch: number,
	centre: Vector3,
	clock: number,
	onTrain: () -> (),
	onThunder: (near: number) -> (),
	storm: number,
	mood: Mood.Look,
	edge: Color3,
}, View))

local function hide(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
end

local function gather(model: Model): Placed
	local parts, home = {}, {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(parts, p)
			table.insert(home, p.CFrame)
		end
	end
	return { model = model, parts = parts, home = home }
end

local function lamp(name: string): (Attachment, PointLight)
	local hook = Instance.new("Attachment")
	hook.Name = name
	hook.Parent = workspace.Terrain
	local light = Instance.new("PointLight")
	light.Shadows = false
	light.Parent = hook
	return hook, light
end

function View.new(): View
	local folder = Instance.new("Folder")
	folder.Name = "Stage"
	folder.Parent = workspace
	local streets: { [string]: Model } = {}
	local home = workspace:WaitForChild("Streets")
	for _, s in home:GetChildren() do
		if s:IsA("Model") then
			streets[s.Name] = s
		end
	end
	local headhook, headlamp = lamp("Headlamp")
	headlamp.Enabled = false
	headlamp.Color = hex("e8f2ff")
	headlamp.Range = 34
	local keyhook, key = lamp("Travelling lamp")
	key.Range = 42
	local self: any = setmetatable({
		origin = Vector3.zero, street = nil, name = "", streets = streets, folder = folder, actors = {}, wardrobe = {}, props = {}, picks = {}, shots = {}, tiles = {}, larder = {},
		lines = {}, lineAt = 0, tram = nil, tramOn = false, headlamp = headlamp, headhook = headhook, key = key, keyhook = keyhook, sky = nil, train = nil, trainT = 4, spin = {}, mist = {}, drops = {}, rain = 0,
		lit = true, lamps = {}, neon = {}, parts = {}, to = {}, frame = 0, plain = false, calm = false, low = false, shot = nil, shotW = 0, shotFrom = nil, punch = 0, centre = Vector3.zero, clock = 0,
		onTrain = function() end, onThunder = function() end, storm = 6, mood = Mood.looks.park, edge = hex(Mood.looks.park.rim),
	}, View)
	self.fx = FxModule.new(function(x: number, y: number, z: number): Vector3
		return self:at(x, y, z)
	end)
	return self
end

--- Where a place in the game is in the world.
function View.at(self: View, x: number, y: number, z: number): Vector3
	return self.origin + V(x * PX, z * PX, (y - FLOOR0) * LANE)
end

-- ---------------------------------------------------------------- the street itself
--- Put a street in front of the camera, and the others away.
function View.go(self: View, name: string)
	if self.name == name then
		return
	end
	self:lights(true)
	for id, s in self.streets do
		if id ~= name and s.Parent then
			s.Parent = nil
		end
	end
	local s = self.streets[name]
	s.Parent = workspace:FindFirstChild("Streets")
	self.street = s
	self.name = name
	self.origin = V(0, 0, (s:GetAttribute("Depth") :: number?) or 0)
	self.mood = Mood.apply(name)
	self.key.Color = hex(self.mood.key)
	self.edge = hex(self.mood.rim)
	self.key.Brightness = self.mood.lamp
	table.clear(self.spin)
	table.clear(self.mist)
	table.clear(self.lamps)
	table.clear(self.neon)
	local sky = s:FindFirstChild("Sky")
	self.sky = if sky then gather(sky :: Model) else nil
	local train = s:FindFirstChild("Train")
	self.train = if train then gather(train :: Model) else nil
	self.trainT = 4
	for _, group in { "Wheel", "Wheel pods" } do
		local m = s:FindFirstChild(group)
		if m then
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then
					table.insert(self.spin, { part = p, home = p.CFrame, pod = p.Name == "Pod" })
				end
			end
		end
	end
	local fog = s:FindFirstChild("Fog")
	if fog then
		for _, p in fog:GetDescendants() do
			if p:IsA("BasePart") and p.Name == "Mist" then
				table.insert(self.mist, { part = p, home = p.CFrame })
			end
		end
	end
	self:pour(self.mood.wet or 0)
	self:thin()
end

--- Rain. It falls through the part of the street the camera can see and nowhere else.
function View.pour(self: View, wet: number)
	self.rain = wet
	local n = math.floor((if self.low then 22 else 64) * wet)
	while #self.drops > n do
		(table.remove(self.drops) :: any).part:Destroy()
	end
	while #self.drops < n do
		local p = Instance.new("Part")
		hide(p)
		p.Material = Enum.Material.Neon
		p.Color = hex("a8c0f0")
		p.Transparency = 0.62
		p.Size = V(0.045, 1.5, 0.045)
		p.Parent = self.folder
		table.insert(self.drops, { part = p, pos = V(0, -math.random() * 30, 0) })
	end
end

--- The street lights and every sign, all at once.
function View.lights(self: View, on: boolean)
	if self.lit == on then
		return
	end
	self.lit = on
	local street = self.street
	if not street then
		return
	end
	if #self.lamps == 0 then
		for _, d in street:GetDescendants() do
			if d:IsA("Light") then
				table.insert(self.lamps, { light = d, on = d.Enabled })
			elseif d:IsA("BasePart") and d.Material == Enum.Material.Neon and d.Transparency < 0.9 then
				table.insert(self.neon, { part = d, colour = d.Color })
			end
		end
	end
	for _, l in self.lamps do
		l.light.Enabled = on and l.on
	end
	for _, n in self.neon do
		n.part.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		n.part.Color = if on then n.colour else n.colour:Lerp(hex("14121e"), 0.82)
	end
	local air = hex(self.mood.air)
	local Lighting = game:GetService("Lighting")
	Lighting.Ambient = if on then air else air:Lerp(hex("181830"), 0.62)
	Lighting.OutdoorAmbient = Lighting.Ambient
	self.key.Brightness = self.mood.lamp * (if on then 1 else 0.5)
end

--- On a slow device: fewer lamps, less rain and plainer people.
function View.thin(self: View)
	self.fx.light = self.low
	local street = self.street
	if not street or not self.low then
		return
	end
	local n = 0
	for _, d in street:GetDescendants() do
		if d:IsA("Light") then
			n += 1
			d.Enabled = n % 3 == 0
		end
	end
	table.clear(self.lamps)
	table.clear(self.neon)
end
function View.ease(self: View, low: boolean)
	if self.low == low then
		return
	end
	self.low = low
	self.plain = low
	self:thin()
	self:pour(self.rain)
end

-- ---------------------------------------------------------------- people
-- with friends about, everybody needs a suit of their own
local SUITS: { [number]: { [string]: { string } } } = {
	[2] = { top = { "3a4c78", "243054", "5a74ac" }, legs = { "324268", "202a48", "4c6292" }, tie = { "c89638", "8c6420", "f4cc70" } },
	[3] = { top = { "2f6a52", "1c4636", "4c9274" }, legs = { "285a46", "183c2e", "407c62" }, tie = { "d8d0c0", "a09888", "f8f0e0" } },
	[4] = { top = { "7a3450", "521f36", "a64e72" }, legs = { "6a2c46", "461a2e", "8e4462" }, tie = { "2a2a3a", "1a1a26", "48485c" } },
}
--- A suit for each player, in the order they joined.
function View.suit(n: number): any
	local look: any = Body.look("hero")
	local change = SUITS[n]
	if not change then
		return look
	end
	local out = table.clone(look)
	out.colour = table.clone(look.colour)
	for k, v in change do
		out.colour[k] = v
	end
	return out
end

local function sweep(part: BasePart, a: Vector3, b: Vector3): Trail
	local p = Instance.new("Attachment")
	p.Position = a
	p.Parent = part
	local q = Instance.new("Attachment")
	q.Position = b
	q.Parent = part
	local t = Instance.new("Trail")
	t.Attachment0 = p
	t.Attachment1 = q
	t.Lifetime = 0.13
	t.MinLength = 0.04
	t.FaceCamera = true
	t.LightEmission = 0.8
	t.LightInfluence = 0
	t.Transparency = NumberSequence.new(0.35, 1)
	t.WidthScale = NumberSequence.new(1, 0.1)
	t.Enabled = false
	t.Parent = part
	return t
end

function View.dress(self: View, kind: string, stage: number, seat: number): Dressed
	local key = `{kind} {stage} {seat} {self.plain}`
	local list = self.wardrobe[key]
	if list and #list > 0 then
		return table.remove(list) :: Dressed
	end
	local look = if kind == "hero" then View.suit(seat) else Body.look(kind, stage)
	local body = Body.new(look, self.plain)
	local limbs: { Limb } = {}
	local done: { [string]: boolean } = {}
	local pistol: number? = nil
	for i, b in (body :: any).bits do
		local hand = b.bone == "haL" or b.bone == "haR"
		if b.held == "pistol" and not pistol then
			pistol = i
		end
		-- the first part of each hand and foot, and the longest part of anything he swings
		local long = math.max(b.size.X, b.size.Y, b.size.Z)
		if b.held and b.held ~= "pistol" and long > 1.2 then
			local end1 = if b.size.X == long then V(long / 2, 0, 0) elseif b.size.Y == long then V(0, long / 2, 0) else V(0, 0, long / 2)
			table.insert(limbs, { i = i, trail = sweep(b.part, end1, end1 * 0.25), last = Vector3.zero })
		elseif (hand or b.bone == "ftL" or b.bone == "ftR") and not b.held and not done[b.bone] then
			done[b.bone] = true
			local w = b.size.Y * 0.5
			table.insert(limbs, { i = i, trail = sweep(b.part, V(0, w, 0), V(0, -w, 0)), last = Vector3.zero })
		end
	end
	local blob = Instance.new("Part")
	hide(blob)
	blob.Name = "Shadow"
	blob.Color = Color3.new(0, 0, 0)
	blob.Material = Enum.Material.SmoothPlastic
	blob.Transparency = 0.6
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = blob
	-- beside him and not part of him, or the light round his edge would go round his shadow too
	local group = Instance.new("Model")
	group.Name = kind
	body.model.Parent = group
	blob.Parent = group
	return { body = body, group = group, limbs = limbs, key = key, blob = blob, pistol = pistol }
end
local function undress(self: View, d: Dressed)
	d.group.Parent = nil
	for _, l in d.limbs do
		l.trail.Enabled = false
	end
	local list = self.wardrobe[d.key] or {}
	self.wardrobe[d.key] = list
	table.insert(list, d)
end
--- Build people before they are needed, so that nobody's arrival makes the picture stumble.
function View.cast(self: View, stage: any, players: number)
	local most: { [string]: number } = {}
	for _, z in stage.zones do
		for _, wave in z.waves do
			local n: { [string]: number } = {}
			for _, s in wave.spawns do
				n[s.kind] = (n[s.kind] or 0) + 1
			end
			for kind, c in n do
				most[kind] = math.max(most[kind] or 0, c)
			end
		end
	end
	local made: { Dressed } = {}
	for kind, n in most do
		for _ = 1, math.min(4, n + 1) do
			table.insert(made, self:dress(kind, stage.number, 1))
		end
	end
	table.insert(made, self:dress(stage.boss, 1, 1))
	for i = 1, players do
		table.insert(made, self:dress("hero", 1, i))
	end
	for _, d in made do
		undress(self, d)
	end
	for _, name in { "pie", "cob", "cash", "gun", "ammo" } do
		self:put(name, self:get(name))
	end
end

-- the same again for things: props, pickups and whatever is thrown
function View.get(self: View, name: string): Placed
	local list = self.larder[name]
	if list and #list > 0 then
		return table.remove(list) :: Placed
	end
	local models = ReplicatedStorage:WaitForChild("Models")
	return gather((models:FindFirstChild(name) :: Model):Clone())
end
function View.put(self: View, name: string, it: Placed)
	it.model.Parent = nil
	local list = self.larder[name] or {}
	self.larder[name] = list
	table.insert(list, it)
end
function View.place(self: View, it: Placed, cf: CFrame)
	local parts, to = self.parts, self.to
	for i, p in it.parts do
		table.insert(parts, p)
		table.insert(to, cf * it.home[i])
	end
end

-- ---------------------------------------------------------------- lines of light, drawn afresh each frame
function View.line(self: View, a: Vector3, b: Vector3, thick: number, colour: Color3, solid: number)
	self.lineAt += 1
	local p = self.lines[self.lineAt]
	if not p then
		local n = Instance.new("Part")
		hide(n)
		n.Material = Enum.Material.Neon
		n.Parent = self.folder
		self.lines[self.lineAt] = n
		p = n
	end
	local d = b - a
	local long = math.max(0.05, d.Magnitude)
	p.Size = V(thick, thick, long)
	p.Color = colour
	p.Transparency = 1 - solid
	table.insert(self.parts, p)
	table.insert(self.to, if long > 0.06 then CFrame.lookAt((a + b) / 2, b) else C(a))
end

-- ---------------------------------------------------------------- one fighter
local GOLD, RED, CYAN, PALE = hex("ffb52e"), hex("ff4a2a"), hex("7fe8ff"), hex("fff0c0")
local SOFT = hex("ff9a8a")
local STRIKES = { attack = true, airattack = true, act = true, gunfu = true, throw = true, toss = true, clinch = true } :: { [string]: boolean }

local function see(self: View, w: any, f: any): Actor
	local a = self.actors[f.id]
	if a then
		return a
	end
	local stage = if f.boss or f.kind == "hero" then 1 else w.stage.number
	local d = self:dress(f.kind, stage, if f.kind == "hero" then f.ai.who + 1 else 1)
	d.group.Parent = self.folder
	local anim = Poses.of(f.kind)[f.anim] or Poses.of(f.kind).idle
	local pose = Poses.sample(anim, f.animT, {})
	local made: Actor = {
		id = f.id, d = d, pose = pose, from = table.clone(pose), goal = {}, anim = f.anim, t0 = f.animT, t1 = f.animT, blend = 1, span = 4,
		tier = -1, held = "?", fade = 0, tell = 0, ghost = 0, stars = nil, muzzle = Vector3.zero, floor = Vector3.zero, seen = self.frame,
	}
	self.actors[f.id] = made
	return made
end

--- The game has moved on by one tick.
function View.ticked(self: View, w: any)
	for _, f in w.fighters do
		local a = self.actors[f.id]
		if a then
			a.t0 = a.t1
			a.t1 = f.animT
		end
	end
end

local function person(self: View, w: any, f: any, between: number, k: number)
	local a = see(self, w, f)
	a.seen = self.frame
	local d = a.d
	local body = d.body
	local mine = f == w.hero
	local x = f.px + (f.x - f.px) * between
	local y = f.py + (f.y - f.py) * between
	local z = f.pz + (f.z - f.pz) * between
	if f.state == "enter" then
		-- the street carries on past the edge of the picture, so he starts well outside it
		local left = f.x < w.cam + WIDE / 2
		local inside = if left then x - w.cam else w.cam + WIDE - x
		x += (if left then -70 else 70) * math.clamp(1 - (inside + 34) / 74, 0, 1)
	end
	local floor = self:at(x, y, z)
	a.floor = floor

	-- what he is doing, and how far into it he is
	local set = Poses.of(f.kind)
	local anim = set[f.anim] or set.idle
	if f.anim ~= a.anim or f.animT < a.t1 - 0.01 then
		a.anim = f.anim
		a.t0, a.t1 = f.animT, f.animT
		a.from = table.clone(a.pose)
		a.blend = 0
		a.span = if f.state == "attack" or f.state == "airattack" or f.state == "hurt" then 2 elseif f.state == "down" then 3 else 5
	elseif f.animT > a.t1 then
		a.t0, a.t1 = a.t1, f.animT
	end
	local t = a.t0 + (a.t1 - a.t0) * between
	a.blend = math.min(1, a.blend + k / a.span)
	if a.blend < 1 then
		Poses.sample(anim, t, a.goal)
		Poses.blend(a.from, a.goal, a.blend, a.pose)
	else
		Poses.sample(anim, t, a.pose)
	end
	local held = anim.held or (body.look :: any).weapon
	if held ~= a.held then
		a.held = held
		body:hold(held)
	end
	if f.kind == "hero" then
		local tier = f.tier or w.tier
		if tier ~= a.tier then
			a.tier = tier
			body:dress(tier)
			body:hold(held)
		end
	end
	body:pose(a.pose, floor, f.face)
	local parts, to, at = self.parts, self.to, body.at
	for i, p in body.parts do
		table.insert(parts, p)
		table.insert(to, at[i])
	end
	local pistol = d.pistol
	a.muzzle = if pistol and held == "pistol" then (at[pistol] * C(0, body.parts[pistol].Size.Y / 2, 0)).Position else floor + V(f.face * 2.1, 3.75, 0)

	-- a soft patch under his feet: it says where he is when he is off the ground
	local up = math.clamp(1 - z / 130, 0.45, 1)
	local lying = if f.state == "down" or f.state == "dead" then 1.5 else 1
	d.blob.Size = V(2.6 * up * lying * (if f.kind == "anvil" then 1.6 else 1), 0.05, 1.5 * up)
	table.insert(parts, d.blob)
	table.insert(to, C(self:at(x, y, 0) + V(0, 0.05, 0)))

	-- fists and feet leave a streak when they move fast
	local striking = STRIKES[f.state] or f.state == "dash"
	local gold = f.kind == "hero" and ((f.focusT or (if mine then w.focusT else 0)) > 0)
	for _, l in d.limbs do
		local p = at[l.i].Position - floor
		local speed = (p - l.last).Magnitude / math.max(0.25, k)
		l.last = p
		local on = striking and speed > 0.3 and not self.low
		if l.trail.Enabled ~= on then
			l.trail.Enabled = on
			if on then
				l.trail.Color = ColorSequence.new(if gold then GOLD elseif f.kind == "hero" then hex("fff6e0") else SOFT)
			end
		end
	end

	-- going: the last few ticks of somebody who is not getting up
	local fade = 0
	if f.state == "dead" and f.kind ~= "hero" and not f.boss then
		fade = math.floor(math.clamp(1 - (74 - f.t) / 22, 0, 1) * 6) / 6
	end
	if fade ~= a.fade then
		a.fade = fade
		for _, b in (body :: any).bits do
			if not b.held or b.held == held then
				b.part.Transparency = fade
			end
		end
		d.blob.Transparency = 0.6 + 0.4 * fade
	end

	-- white on impact, and a bright line round him when it matters
	local glow = body.glow
	local now = self.clock
	local beat = if self.calm then 0.7 else 0.55 + 0.45 * math.sin(now * 16)
	if f.flash > (if self.calm then 9 else 2) then
		body:flash(0.8, Color3.new(1, 1, 1))
	elseif f.flash > 0 then
		body:flash(0.35, SOFT)
	elseif f.kind == "hero" and f.invuln > 0 and f.state ~= "dash" and f.state ~= "focus" and f.state ~= "gunfu" then
		body:flash(if self.calm then 0.2 elseif math.floor(now * 18) % 2 == 0 then 0.4 else 0.05, Color3.new(1, 1, 1))
	else
		body:flash(0)
	end
	a.tell = math.max(0, a.tell - k)
	a.ghost -= k
	-- otherwise the light of the street catches the edge of him, or dark clothes would be lost against a dark road
	local line: Color3, solid: number = self.edge, 0.62
	if gold then
		line, solid = GOLD, 0.5 + 0.45 * beat
		if a.ghost <= 0 and (math.abs(f.vx) + math.abs(f.vy) > 1 or striking) then
			a.ghost = 5
			self:smear(f, "ff9a20", 2)
		end
	elseif f.state == "dash" then
		if a.ghost <= 0 then
			a.ghost = 3
			self:smear(f, "d8ecff", 2)
		end
	elseif f.state == "act" and f.ai.pattern == "counter" then
		line, solid = CYAN, 0.45 + 0.5 * beat
	elseif a.tell > 0 then
		line, solid = RED, math.clamp(a.tell / 14, 0.2, 1)
	elseif f.kind == "hero" and (f.primed or (if mine then w.primed else 0)) > 0 then
		line, solid = PALE, 0.35 + 0.35 * beat
	end
	glow.Enabled = not self.low or line ~= self.edge
	glow.OutlineColor = line
	glow.OutlineTransparency = 1 - (solid :: number)

	if f.state == "dazed" then
		local stars = a.stars
		if not stars then
			local made: { BasePart } = {}
			for i = 1, 3 do
				local s = Instance.new("Part")
				hide(s)
				s.Shape = Enum.PartType.Ball
				s.Size = V(0.3, 0.3, 0.3)
				s.Color = hex("ffe08a")
				s.Material = Enum.Material.Neon
				s.Parent = self.folder
				made[i] = s
			end
			stars = made
			a.stars = made
		end
		for i, s in stars :: { BasePart } do
			local r = now * 5 + i * math.pi * 2 / 3
			table.insert(parts, s)
			table.insert(to, C(floor + V(math.cos(r) * 1.1, f.h * PX + 0.5, math.sin(r) * 0.8)))
		end
	elseif a.stars then
		for _, s in a.stars do
			s:Destroy()
		end
		a.stars = nil
	end
end

--- The air left behind by somebody moving too fast to see.
function View.smear(self: View, f: any, colour: string, n: number)
	local way = if math.abs(f.vx) > 0.4 then math.sign(f.vx) else f.face
	for _ = 1, if self.low then 1 else n do
		local p = self:at(f.x - way * (8 + math.random() * 16), f.y, f.z + 12 + math.random() * (f.h - 16))
		self.fx:streak(p, p - V(way * (1.2 + math.random() * 1.6), 0, 0), 0.13, colour, 12, 0.5)
	end
end

local function leave(self: View, id: number, a: Actor)
	local stars = a.stars
	if stars then
		for _, s in stars do
			s:Destroy()
		end
	end
	if a.fade > 0 then
		for _, b in (a.d.body :: any).bits do
			b.part.Transparency = 0
		end
		a.d.blob.Transparency = 0.6
		a.d.body:hold((a.d.body.look :: any).weapon)
	end
	undress(self, a.d)
	self.actors[id] = nil
end
function View.who(self: View, id: number): Actor?
	return self.actors[id]
end

-- ---------------------------------------------------------------- furniture and things lying about
local function furniture(self: View, w: any)
	for _, p in w.props do
		local v = self.props[p.id]
		if not v then
			v = { it = self:get(p.kind), state = -1, gone = false }
			self.props[p.id] = v
			v.it.model.Parent = self.folder
		end
		if v.gone then
			continue
		end
		if p.state == 2 then
			-- it was already in pieces when he got here
			v.gone = true
			v.it.model.Parent = nil
		elseif v.state ~= p.state or p.shake > 0 then
			v.state = p.state
			local shake = if p.shake > 0 then (if p.shake % 4 < 2 then 0.09 else -0.09) else 0
			self:place(v.it, C(self:at(p.x, p.y, 0) + V(shake, 0, 0)) * (if p.state == 1 then CFrame.Angles(0.02, 0.14, if p.id % 2 == 0 then 0.05 else -0.05) else CFrame.identity))
		end
	end
end
--- Somebody has just broken this one.
function View.broke(self: View, id: number, dir: number)
	local v = self.props[id]
	if v and not v.gone then
		v.gone = true
		self.fx:shatter(v.it.model, dir)
	end
end

local LOOT: { [string]: string } = { gun = "80c8ff", ammo = "80c8ff", pie = "ffb050", cob = "ffb050", cash = "90ff90", watch = "ffe080" }
local function loot(self: View, w: any, between: number)
	local now = self.clock
	for _, p in w.pickups do
		local v = self.picks[p.id]
		if not v then
			local glow = Instance.new("Part")
			hide(glow)
			glow.Shape = Enum.PartType.Cylinder
			glow.Material = Enum.Material.Neon
			glow.Color = hex(LOOT[p.kind])
			glow.Size = V(0.05, 2, 2)
			glow.Parent = self.folder
			v = { it = self:get(p.kind), glow = glow :: BasePart, kind = p.kind :: string, at = 0 }
			self.picks[p.id] = v
			v.it.model.Parent = self.folder
		end
		v.at = self.frame
		local x, z = p.px + (p.x - p.px) * between, p.pz + (p.z - p.pz) * between
		local bob = if z > 0.5 then 0 else 7 + math.sin(now * 4 + p.id) * 2.5
		self:place(v.it, C(self:at(x, p.y, z + bob)) * CFrame.Angles(0, math.sin(now * 1.7 + p.id) * 0.7, 0))
		v.glow.Transparency = 0.62 + 0.2 * math.sin(now * 5 + p.id)
		table.insert(self.parts, v.glow)
		table.insert(self.to, C(self:at(x, p.y, 0) + V(0, 0.06, 0)) * CFrame.Angles(0, 0, math.pi / 2))
	end
	for id, v in self.picks do
		if v.at ~= self.frame then
			v.glow:Destroy()
			self:put(v.kind, v.it)
			self.picks[id] = nil
		end
	end
end

local function thrown(self: View, w: any, between: number)
	local live: { [number]: boolean } = {}
	for _, s in w.shots do
		live[s.id] = true
		local it = self.shots[s.id]
		if not it then
			it = self:get("gun")
			it.model.Parent = self.folder
			self.shots[s.id] = it
		end
		self:place(it, C(self:at(s.px + (s.x - s.px) * between, s.y, s.z)) * CFrame.Angles(0, 0, -math.sign(s.vx) * (s.t + between) * 0.5) * C(0, -0.8, 0))
	end
	for id, it in self.shots do
		if not live[id] then
			self:put("gun", it)
			self.shots[id] = nil
		end
	end
end

-- ---------------------------------------------------------------- sights, hazards and the tram
local HOT, WARM = hex("ff2a20"), hex("ff4438")
local function sights(self: View, w: any)
	local pulse = if self.calm then 1 elseif math.floor(self.clock * 20) % 2 == 0 then 1 else 0.55
	local edge0, edge1 = (w.cam - 30) * PX, (w.cam + WIDE + 30) * PX
	for _, f in w.fighters do
		if f.kind == "hero" or f.state ~= "act" then
			continue
		end
		local own = if f.sight ~= nil then f.sight elseif f.boss then Rules.bossBeads(f) else Rules.bead(f)
		local a = self.actors[f.id]
		if not own or not a then
			continue
		end
		local m = a.muzzle
		local far = self.origin.X + (if f.face > 0 then edge1 else edge0)
		for _, s in own.slopes or { own.slope } do
			-- a slope is so many steps across the road for each pixel along it
			local run = math.abs(far - m.X) / PX
			local over = V(far, m.Y, m.Z + s * run * LANE)
			local foot = V(m.X, self.origin.Y + 0.07, self:at(0, f.y, 0).Z + s * math.abs(m.X / PX - f.x) * LANE)
			local toe = V(far, foot.Y, foot.Z + s * run * LANE)
			if own.locked then
				self:line(m, over, 0.09, hex("ffd0c0"), pulse)
				self:line(m, over, 0.26, HOT, 0.4 * pulse)
				self:line(foot, toe, 0.24, HOT, 0.6 * pulse)
			else
				self:line(m, over, 0.07, WARM, 0.6)
				self:line(foot, toe, 0.09, WARM, 0.35)
			end
		end
	end
end

local function ring(self: View, at: Vector3, r: number, deep: number, from: number, round: number, thick: number, colour: Color3, solid: number)
	local last: Vector3? = nil
	for j = 0, 7 do
		local t = from + j / 7 * math.pi * 2 * round
		local p = at + V(math.cos(t) * r, 0, math.sin(t) * deep)
		if last then
			self:line(last, p, thick, colour, solid)
		end
		last = p
	end
end

local function wind(self: View, w: any)
	local b = w.boss
	if not b or b.state ~= "act" or (b.ai.pattern ~= "whirl" and b.ai.pattern ~= "coil") then
		return
	end
	local coil = b.ai.pattern == "coil"
	local k = if coil then math.min(1, b.ai.tick / 30) else 1
	local spin = (if self.calm then 4 else 12) * self.clock * (if coil then 0.5 else 1)
	for i = 0, if self.low then 2 else 4 do
		local r = ((if coil then 62 - 20 * k else 44) + i * 5 + math.sin(self.clock * 6 + i) * 3) * PX
		ring(self, self:at(b.x, b.y, i * 21 + 5), r, r * 0.8, spin + i * 1.9, 0.62, if i % 2 == 0 then 0.14 else 0.07, if i % 2 == 0 then hex("8cf0cc") else Color3.new(1, 1, 1), 0.6 * k)
	end
end

local DROP = 20 -- ticks a slate takes to come down, once it is in sight
local RAIL = V(0, 0, 27 / 16)
local function trouble(self: View, w: any, between: number)
	local live: { [number]: boolean } = {}
	local tram: any = nil
	for _, z in w.hazards do
		local left = z.at - (z.t + between)
		if z.kind == "tram" then
			tram = z
		elseif z.kind == "tile" then
			live[z.id] = true
			local it = self.tiles[z.id]
			if not it and left <= DROP then
				it = self:get("tile")
				it.model.Parent = self.folder
				self.tiles[z.id] = it
			end
			if it then
				self:place(it, C(self:at(z.x + left * (if z.id % 2 == 0 then -1.3 else 1.3), z.y, 4 + left * 15)) * CFrame.Angles(left * 0.34, left * 0.1, left * 0.2))
			end
		elseif z.kind == "bolt" then
			-- the air goes thin and bright above the spot
			local k = math.max(0, 1 - left / z.at) * (if self.calm then 1 else 0.6 + 0.4 * math.sin(self.clock * 50 + z.id))
			local foot = self:at(z.x, z.y, 0)
			self:line(foot, foot + V(0, 26, -2), 0.9, hex("c8b8ff"), 0.22 * k)
			self:line(foot, foot + V(0, 26, -2), 0.12, Color3.new(1, 1, 1), 0.5 * k)
		elseif z.kind == "volley" then
			local locked = left < 15
			local pulse = if self.calm then 1 elseif math.floor(self.clock * 20) % 2 == 0 then 1 else 0.5
			local a, b = self:at(w.cam - 30, z.y, 60), self:at(w.cam + WIDE + 30, z.y, 60)
			local down = V(0, 60 * PX - 0.07, 0)
			self:line(a, b, if locked then 0.1 else 0.06, if locked then hex("ffd0c0") else WARM, if locked then pulse else 0.5)
			self:line(a - down, b - down, if locked then 0.24 else 0.1, HOT, if locked then 0.7 * pulse else 0.4)
		elseif z.kind == "shock" and left <= 0 then
			local p = self:at(z.px + (z.x - z.px) * between, z.y, 0) + V(0, 0.2, 0)
			self:line(p - V(0.9, 0, 0), p + V(0.9, 0, 0), 0.4, hex("ffb050"), 0.9)
			self:line(p, p + V(0, 1.1, 0), 0.3, hex("fff0c8"), 0.9)
		end
	end
	for id, it in self.tiles do
		if not live[id] then
			self:put("tile", it)
			self.tiles[id] = nil
		end
	end

	-- its lights come round the corner well before it does
	self.headlamp.Enabled = tram ~= nil
	if not tram then
		if self.tramOn and self.tram then
			self.tramOn = false
			self.tram.model.Parent = nil
		end
		return
	end
	local dir = math.sign(tram.vx)
	local coming = tram.t >= tram.at
	local x = tram.px + (tram.x - tram.px) * between
	local nose = if coming then x + dir * (TRAM.half + 4) elseif dir > 0 then w.cam - 40 else w.cam + WIDE + 40
	self.headhook.WorldPosition = self:at(nose + dir * 26, FLOOR0, 34) + RAIL + V(0, 0, 1)
	self.headlamp.Brightness = (if coming then 1.7 else 1.4 * math.min(1, tram.t / tram.at)) * (if self.calm then 1 else 0.85 + 0.15 * math.sin(self.clock * 20))
	if coming then
		local it = self.tram or self:get("tram")
		self.tram = it
		if not self.tramOn then
			self.tramOn = true
			it.model.Parent = self.folder
		end
		self:place(it, C(self:at(x, FLOOR0, 0) + RAIL))
	end
end

-- ---------------------------------------------------------------- what moves by itself
--- `mid` is where the camera is looking along the street, in studs.
function View.scenery(self: View, mid: number, dt: number)
	self.clock += dt
	local parts, to = self.parts, self.to
	local sky = self.sky
	if sky then
		local go = V((mid - 20) * 0.9, 0, 0)
		for i, p in sky.parts do
			table.insert(parts, p)
			table.insert(to, sky.home[i] + go)
		end
	end
	local train = self.train
	if train then
		self.trainT -= dt
		if self.trainT < 0 then
			-- once across, and then a while before the next
			if self.trainT > -dt * 1.5 then
				self.onTrain()
			end
			local u = -self.trainT
			local go = V(-70 + u * 34, 0, 0)
			for i, p in train.parts do
				table.insert(parts, p)
				table.insert(to, train.home[i] + go)
			end
			if u > 7 then
				self.trainT = 16 + math.random() * 14
			end
		elseif self.trainT > 3.9 then
			for i, p in train.parts do
				table.insert(parts, p)
				table.insert(to, train.home[i] - V(160, 0, 0))
			end
		end
	end
	if #self.spin > 0 and mid > 180 then
		local hub = self.origin + V(4130, 210, -420) * PX
		local turn = C(hub) * CFrame.Angles(0, 0, self.clock * 0.12) * C(-hub)
		for _, s in self.spin do
			table.insert(parts, s.part)
			if s.pod then
				-- a pod hangs level however far round it is
				local hang = V(0, 6 * PX, 0)
				table.insert(to, C((turn * (s.home.Position + hang)) - hang))
			else
				table.insert(to, turn * s.home)
			end
		end
	end
	for i, m in self.mist do
		table.insert(parts, m.part)
		table.insert(to, m.home + V(math.sin(self.clock * 0.12 + i * 1.7) * 3.4, math.sin(self.clock * 0.3 + i) * 0.3, 0))
	end
	if self.rain > 0 then
		local fall = V(-9, -62, 0) * dt
		for _, d in self.drops do
			d.pos += fall
			if d.pos.Y < self.origin.Y then
				d.pos = V(self.origin.X + mid + math.random() * 52 - 23, 17 + math.random() * 9, self.origin.Z + math.random() * 17 - 4)
			end
			table.insert(parts, d.part)
			table.insert(to, C(d.pos) * CFrame.Angles(0, 0, -0.145))
		end
	end
	if self.mood.storm then
		self.storm -= dt
		if self.storm < 0 then
			self.storm = 7 + math.random() * 12
			self.onThunder(0.3 + math.random() * 0.7)
		end
	end
end

-- ---------------------------------------------------------------- the camera
--- Look at something in particular, or back at the fight with nil. It goes there by itself.
function View.film(self: View, shot: Shot?)
	if shot then
		self.shotFrom = shot
	end
	self.shot = shot
end
--- The same, without the journey.
function View.cut(self: View, shot: Shot)
	self:film(shot)
	self.shotW = 1
end
--- `cam` is the left edge of the picture on the street. The shakes are in the browser version's pixels.
function View.aim(self: View, cam: number, sx: number, sy: number, dt: number, touch: boolean)
	local camera = workspace.CurrentCamera :: Camera
	local size = camera.ViewportSize
	local open = math.tan(math.rad(FOV / 2)) * math.max(0.6, size.X / math.max(1, size.Y))
	-- always see 20 studs each way, and never so far that people can be seen waiting to come on
	local far = math.clamp(FAR, 20 / open, 21.5 / open) * (1 - self.punch * 0.07)
	self.punch = math.max(0, self.punch - dt * 2.6)
	local target = self.origin + V((cam + WIDE / 2 + sx) * PX, (if touch then 5.5 else 6.4) - sy * PX, DEEP)
	local tilt, turn = TILT, 0
	self.centre = target
	-- when somebody important walks on, the camera goes to meet them
	local want = self.shot
	self.shotW += ((if want then 1 else 0) - self.shotW) * math.min(1, dt * ((want or self.shotFrom or {} :: any).quick or 3.2))
	local s = self.shotFrom
	if s and self.shotW > 0.002 then
		local u = self.shotW * self.shotW * (3 - 2 * self.shotW)
		target = target:Lerp(s.at, u)
		far += (s.far - far) * u
		tilt += ((s.tilt or TILT) - tilt) * u
		turn = (s.turn or 0) * u
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = FOV
	camera.CFrame = C(target) * CFrame.Angles(0, turn, 0) * CFrame.Angles(-tilt, 0, 0) * C(0, 0, far)
	camera.Focus = C(target)
	self.keyhook.WorldPosition = self.centre + V(-7, 9, 13)
end

-- ---------------------------------------------------------------- a whole frame
--- `between` is how far the picture is from the last tick to the next, and `k` how many ticks have gone by.
function View.draw(self: View, w: any, between: number, k: number)
	self.frame += 1
	self.lineAt = 0
	for _, f in w.fighters do
		person(self, w, f, between, k)
	end
	for id, a in self.actors do
		if a.seen ~= self.frame then
			leave(self, id, a)
		end
	end
	furniture(self, w)
	loot(self, w, between)
	thrown(self, w, between)
	sights(self, w)
	trouble(self, w, between)
	wind(self, w)
	if w.lit ~= self.lit then
		self:lights(w.lit)
	end
end
--- Everything that has moved goes to its new place in one go.
function View.commit(self: View)
	for i = self.lineAt + 1, #self.lines do
		if self.lines[i].Transparency < 1 then
			self.lines[i].Transparency = 1
			table.insert(self.parts, self.lines[i])
			table.insert(self.to, AWAY)
		end
	end
	if #self.parts > 0 then
		workspace:BulkMoveTo(self.parts, self.to, Enum.BulkMoveMode.FireCFrameChanged)
	end
	table.clear(self.parts)
	table.clear(self.to)
end

--- The fight is over, one way or another: everybody off.
function View.clear(self: View)
	self.fx:clear()
	for id, a in self.actors do
		leave(self, id, a)
	end
	for id, v in self.props do
		v.it.model:Destroy()
		self.props[id] = nil
	end
	for id, v in self.picks do
		v.glow:Destroy()
		self:put(v.kind, v.it)
		self.picks[id] = nil
	end
	for id, it in self.shots do
		self:put("gun", it)
		self.shots[id] = nil
	end
	for id, it in self.tiles do
		self:put("tile", it)
		self.tiles[id] = nil
	end
	if self.tram and self.tramOn then
		self.tramOn = false
		self.tram.model.Parent = nil
	end
	self.headlamp.Enabled = false
	self.lineAt = 0
	self.shot = nil
	self.shotW = 0
	self.punch = 0
	self:lights(true)
end

return View
