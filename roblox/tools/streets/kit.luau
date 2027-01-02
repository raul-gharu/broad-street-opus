--!nocheck
--[[
	What the streets are built with. Everything is measured in the browser version's own pixels, 16 to a stud, so a shop
	that starts 930 along the street there starts 930 along it here. X runs down the street, Y is up, and Z comes towards
	the camera with the back edge of the pavement at nought.
]]
local roblox = require("@lune/roblox")
local Instance, Enum, CFrame, Vector3, Color3 = roblox.Instance, roblox.Enum, roblox.CFrame, roblox.Vector3, roblox.Color3
local V = Vector3.new
local P = 16

local K = {}
K.__index = K
K.PX = P

local function face(name, weight)
	return roblox.Font.new("rbxasset://fonts/families/" .. name .. ".json", Enum.FontWeight[weight])
end
local FACE = { Plain = face("Montserrat", "Heavy"), Antique = face("RomanAntique", "Regular"), Code = face("Inconsolata", "Bold"), Kalam = face("Kalam", "Bold") }
local SHAPE = { rod = Enum.PartType.Cylinder, ball = Enum.PartType.Ball, wedge = Enum.PartType.Wedge }
local STAND = CFrame.Angles(0, 0, math.pi / 2)
local AHEAD = CFrame.Angles(0, math.pi / 2, 0)

function K.new(name, parent)
	local root = Instance.new("Model")
	root.Name = name
	root.Parent = parent
	local self = setmetatable({ root = root, into = root, cf = CFrame.new(), flip = false, seed = 7, count = 0 }, K)
	return self
end

--- The same dice every time, so that the street is the same street every time it is built.
function K:roll(a, b)
	self.seed = self.seed * 48271 % 2147483647
	local u = self.seed / 2147483647
	return if a then a + (b - a) * u else u
end
function K:pick(list)
	return list[1 + math.floor(self:roll() * #list * 0.999999)]
end

--- Start a new building: what follows is measured from here.
function K:at(name, x, z, flip, turn)
	if name then
		local m = Instance.new("Model")
		m.Name = name
		m.Parent = self.root
		self.into = m
	end
	self.cf = CFrame.new(x / P, 0, (z or 0) / P) * CFrame.Angles(0, turn or 0, 0)
	self.flip = flip or false
	return self
end

local function colour(c)
	return if type(c) == "string" then Color3.fromHex(c) else c
end
K.colour = colour
--- The same colour, darker.
local function tint(c, k)
	return Color3.new():Lerp(colour(c), k)
end

local function mirror(c)
	local x, y, z, a, b, d, e, g, h, i, j, l = c:GetComponents()
	return CFrame.new(-x, y, z, a, -b, -d, -e, g, h, -i, j, l)
end

--- Everything ends up here. `at` is in pixels; `o` is for see-through, shiny and the like.
function K:put(shape, at, size, c, m, o)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if SHAPE[shape] then
		p.Shape = SHAPE[shape]
	elseif shape == "egg" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	p.Material = Enum.Material[m or "SmoothPlastic"]
	p.Color = colour(c)
	p.Size = size / P
	local w = at - at.Position + at.Position / P
	p.CFrame = self.cf * (if self.flip then mirror(w) else w)
	p.CastShadow = math.max(size.X, size.Y, size.Z) > 14 and m ~= "Neon"
	p.Name = m or shape
	if o then
		if o.t then p.Transparency = o.t end
		if o.r then p.Reflectance = o.r end
		if o.name then p.Name = o.name end
		if o.shadow ~= nil then p.CastShadow = o.shadow end
	end
	p.Parent = self.into
	self.count += 1
	return p
end

-- ---------------------------------------------------------------- plain shapes
--- A block standing on `y`, with its middle at x and z.
function K:box(x, y, z, w, h, d, c, m, o)
	return self:put("box", CFrame.new(x, y + h / 2, z) * (o and o.turn or CFrame.new()), V(w, h, d), c, m, o)
end
--- A block from corner to corner.
function K:wall(x0, x1, y0, y1, z0, z1, c, m, o)
	return self:put("box", CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), V(x1 - x0, y1 - y0, math.abs(z1 - z0)), c, m, o)
end
--- A post.
function K:rod(x, y, z, r, h, c, m, o)
	return self:put("rod", CFrame.new(x, y + h / 2, z) * STAND, V(h, r * 2, r * 2), c, m, o)
end
--- A disc that faces the camera.
function K:disc(x, y, z, r, d, c, m, o)
	return self:put("rod", CFrame.new(x, y, z) * AHEAD, V(d, r * 2, r * 2), c, m, o)
end
--- A flat oval on the ground, with its top at `y`.
function K:patch(x, y, z, rx, rz, c, m, o)
	o = o or {}
	o.shadow = false
	return self:egg(x, y - 1, z, rx, 1, rz, c, m, o)
end
--- A disc turned to follow a curved wall.
function K:spun(x, y, z, r, yaw, pitch, c)
	return self:put("rod", CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0) * AHEAD, V(3, r * 2, r * 2), c, nil, { shadow = false, r = 0.08 })
end
function K.yaw(a)
	return CFrame.Angles(0, a, 0)
end
K.v = V
function K.spot(x, y, z)
	return CFrame.new(x, y, z)
end
function K.stand(x, y, z)
	return CFrame.new(x, y, z) * STAND
end
function K.pitch(a)
	return CFrame.Angles(a, 0, 0)
end
function K.roll_z(a)
	return CFrame.Angles(0, 0, a)
end
function K:ball(x, y, z, r, c, m, o)
	return self:put("ball", CFrame.new(x, y, z), V(r, r, r) * 2, c, m, o)
end
function K:egg(x, y, z, rx, ry, rz, c, m, o)
	return self:put("egg", CFrame.new(x, y, z) * (o and o.turn or CFrame.new()), V(rx, ry, rz) * 2, c, m, o)
end
local function between(a, b)
	local d = b - a
	local x = d.Unit
	local z = if math.abs(x.Z) < 0.95 then Vector3.zAxis else Vector3.yAxis
	z = (z - x * z:Dot(x)).Unit
	return CFrame.fromMatrix((a + b) / 2, x, z:Cross(x), z), d.Magnitude
end
--- A round bar between two points.
function K:bar(ax, ay, az, bx, by, bz, r, c, m, o)
	local f, n = between(V(ax, ay, az), V(bx, by, bz))
	return self:put("rod", f, V(n, r * 2, r * 2), c, m, o)
end
--- A flat beam between two points, `h` across and `d` from front to back.
function K:beam(ax, ay, az, bx, by, bz, h, d, c, m, o)
	local f, n = between(V(ax, ay, az), V(bx, by, bz))
	return self:put("box", f, V(n, h, d), c, m, o)
end
--- The triangle at the end of a roof, facing the camera.
function K:gable(x, y, z, w, h, d, c, m, o)
	self:put("wedge", CFrame.new(x - w / 4, y + h / 2, z) * CFrame.Angles(0, math.pi / 2, 0), V(d, h, w / 2), c, m, o)
	self:put("wedge", CFrame.new(x + w / 4, y + h / 2, z) * CFrame.Angles(0, -math.pi / 2, 0), V(d, h, w / 2), c, m, o)
end
--- A pitched roof with its ridge along the street.
function K:roof(x0, x1, y, z0, z1, h, c, m, o)
	local mid, deep = (z0 + z1) / 2, (z1 - z0) / 2
	self:put("wedge", CFrame.new((x0 + x1) / 2, y + h / 2, mid + deep / 2) * CFrame.Angles(0, math.pi, 0), V(x1 - x0, h, deep), c, m, o)
	self:put("wedge", CFrame.new((x0 + x1) / 2, y + h / 2, mid - deep / 2), V(x1 - x0, h, deep), c, m, o)
end
--- One slope, low at the front.
function K:lean(x0, x1, y, z0, z1, h, c, m, o)
	return self:put("wedge", CFrame.new((x0 + x1) / 2, y + h / 2, (z0 + z1) / 2) * CFrame.Angles(0, math.pi, 0), V(x1 - x0, h, z1 - z0), c, m, o)
end
--- A dome, a spire or a tiled round roof, as rings that get smaller. `bend` above 1 makes it rounder, below 1 sharper.
function K:cone(x, y, z, r0, r1, h, n, c, m, bend, o)
	for i = 0, n - 1 do
		local u = i / math.max(1, n - 1)
		local r = r1 + (r0 - r1) * (1 - u ^ (bend or 1))
		self:rod(x, y + h * i / n, z, math.max(r, 0.6), h / n + 0.5, if type(c) == "table" then c[1 + i % #c] else c, m, o)
	end
end
--- A ring of blocks, or part of one. Angles are in degrees, anticlockwise from three o'clock.
function K:arch(x, y, z, r, thick, d, n, c, m, a0, a1, o)
	a0, a1 = a0 or 0, a1 or 180
	local step = math.rad(a1 - a0) / n
	local long = 2 * (r + thick / 2) * math.tan(step / 2)
	for i = 0, n - 1 do
		local a = math.rad(a0) + step * (i + 0.5)
		local f = CFrame.new(x + math.cos(a) * r, y + math.sin(a) * r, z) * CFrame.Angles(0, 0, a + math.pi / 2)
		self:put("box", f, V(long, thick, d), if type(c) == "table" then c[1 + i % #c] else c, m, o)
	end
end

-- ---------------------------------------------------------------- words and light
--- A board with words on it.
function K:text(x, y, z, w, h, words, c, back, o)
	o = o or {}
	local p = self:box(x, y, z, w, h, o.d or 3, back or "101018", o.m or "SmoothPlastic", { t = o.t, shadow = false, name = "Sign" })
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Back
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 50
	g.LightInfluence = o.lit == false and 1 or 0
	g.Brightness = o.glow or 1.4
	local t = Instance.new("TextLabel")
	t.Size = roblox.UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = words
	t.TextScaled = true
	t.TextColor3 = colour(c)
	t.FontFace = FACE[o.font or "Plain"]
	t.Parent = g
	g.Parent = p
	return p
end
--- A light with nothing to hold it up.
-- Roblox holds a lamp at full strength over most of its range, and several of these reach the same wall
local LAMP = 0.2
function K:light(x, y, z, c, b, r, o)
	local p = self:box(x, y, z, 2, 2, 2, c, "SmoothPlastic", { t = 1, shadow = false, name = "Light" })
	local l = Instance.new(if o and o.spot then "SpotLight" else "PointLight")
	l.Color = colour(c)
	l.Brightness = b * LAMP
	l.Range = r
	l.Shadows = false
	if o and o.spot then
		l.Angle = o.spot
		l.Face = Enum.NormalId[o.face or "Bottom"]
	end
	l.Parent = p
	return p
end

-- ---------------------------------------------------------------- bits of building
local WARM = { "ffb248", "ffc264", "ffa23c", "f79a3a" }
--[[ A window on a wall whose face is at `z`. `o.lit` is its colour, or false for nobody home. ]]
function K:window(x, y, w, h, z, o)
	o = o or {}
	local frame = o.frame or "e8dcc0"
	local lit = o.lit
	if lit == nil then
		lit = self:roll() < (o.chance or 0.7)
	end
	local c, m = "1c2440", "Glass"
	if lit then
		c, m = if type(lit) == "string" then lit else self:pick(o.warm or WARM), "Neon"
	end
	local top = y + h
	if o.arch then
		self:disc(x, top - 1, z, w / 2 + 2.5, 3, frame)
		self:disc(x, top - 1, z + 0.6, w / 2, 3, c, m)
	end
	self:wall(x - w / 2 - 2.5, x + w / 2 + 2.5, y - 2, top + (if o.arch then 0 else 2.5), z - 1.5, z + 1.5, frame, nil, { shadow = false })
	self:wall(x - w / 2, x + w / 2, y, top, z - 1, z + 2.1, c, m, { shadow = false })
	local cols, rows = o.cols or 2, o.rows or 2
	local high = top + (if o.arch then w / 2 - 1 else 0)
	for i = 1, cols - 1 do
		local u = x - w / 2 + w * i / cols
		self:wall(u - 0.7, u + 0.7, y, high, z, z + 2.8, frame, nil, { shadow = false })
	end
	for i = 1, rows - 1 do
		local v = y + h * i / rows
		self:wall(x - w / 2, x + w / 2, v - 0.7, v + 0.7, z, z + 2.8, frame, nil, { shadow = false })
	end
	if o.sill ~= false then
		self:wall(x - w / 2 - 4, x + w / 2 + 4, y - 5, y - 2, z - 1, z + 5, o.sill or frame, nil, { shadow = false })
	end
end
--- The same window several times over, evenly spread from x0 to x1.
function K:windows(x0, x1, n, y, w, h, z, o)
	for i = 0, n - 1 do
		self:window(x0 + (x1 - x0) * (i + 0.5) / n, y, w, h, z, o)
	end
end
function K:chimney(x, y, z, h, c)
	self:box(x, y, z, 20, h, 16, c or "8c3a2c", "Brick")
	self:box(x, y + h, z, 24, 4, 20, "4a2a28")
	for _, u in { -5, 5 } do
		self:rod(x + u, y + h + 4, z, 3, 8, "b0603c")
	end
end
function K:door(x, w, h, z, c, lit, o)
	o = o or {}
	self:wall(x - w / 2 - 3, x + w / 2 + 3, 0, h + 3, z - 1, z + 1.6, o.frame or "2a2030", nil, { shadow = false })
	self:wall(x - w / 2, x + w / 2, 2, h, z, z + 2.4, c)
	if lit then
		self:wall(x - w / 2 + 3, x + w / 2 - 3, h * 0.42, h - 4, z, z + 3, lit, "Neon", { shadow = false })
		self:wall(x - 0.7, x + 0.7, h * 0.42, h - 4, z, z + 3.6, c, nil, { shadow = false })
	end
	self:ball(x + w / 2 - 4, h * 0.36, z + 3.4, 1.4, "e8c060", "Metal")
end
--- Stripes of cloth leaning out over a shopfront.
function K:awning(x0, x1, y, z, out, drop, c1, c2, n)
	n = n or math.max(4, math.round((x1 - x0) / 11))
	local w = (x1 - x0) / n
	local long = math.sqrt(out * out + drop * drop)
	local turn = CFrame.Angles(math.atan2(drop, out), 0, 0)
	for i = 0, n - 1 do
		local c = if i % 2 == 0 then c1 else c2
		local x = x0 + w * (i + 0.5)
		self:put("box", CFrame.new(x, y - drop / 2, z + out / 2) * turn, V(w, 2.4, long), c, "Fabric", { shadow = i % 3 == 1 })
		self:box(x, y - drop - 6, z + out, w, 7, 1.6, c, "Fabric", { shadow = false })
	end
end

--[[
	A shopfront from x0 to x1, up to height `h`, with its face at `z`.
	o.c the paintwork, o.trim its edges, o.name and o.sign the words, o.lit the light inside, o.door where the way in is,
	o.goods what is in the window.
]]
function K:shop(x0, x1, h, z, o)
	local c, trim = o.c, o.trim or "f0c060"
	local mid, w = (x0 + x1) / 2, x1 - x0
	local lit = o.lit or "ffb048"
	self:wall(x0, x1, 0, h, z - 24, z - 3, c)
	for _, x in { x0 + 3.5, x1 - 3.5 } do
		self:wall(x - 3.5, x + 3.5, 0, h - 2, z - 4, z + 2, c, "Wood")
		self:wall(x - 4.5, x + 4.5, 0, 9, z - 4, z + 3, trim, nil, { shadow = false })
		self:wall(x - 4.5, x + 4.5, h - 26, h - 22, z - 4, z + 3, trim, nil, { shadow = false })
	end
	-- the name over the door
	self:wall(x0, x1, h - 22, h - 2, z - 4, z + 3, c)
	self:wall(x0 - 1, x1 + 1, h - 4, h, z - 4, z + 6, trim, nil, { shadow = false })
	if o.name then
		self:text(mid, h - 20, z + 3.4, math.min(w - 12, #o.name * 11 + 10), 15, o.name, o.sign or "ffffff", c, { glow = 2, font = o.font, d = 1.5 })
	end
	local door = o.door or "R"
	local dw = o.doorw or 24
	local a, b = x0 + 9, x1 - 9
	local function pane(p0, p1)
		if p1 - p0 < 14 then return end
		self:wall(p0, p1, 0, 15, z - 3, z + 1.5, c, "Wood")
		self:wall(p0, p1, 14, 17, z - 3, z + 3, trim, nil, { shadow = false })
		self:wall(p0, p1, 17, h - 23, z - 6, z - 2.4, lit, "Neon", { shadow = false })
		self:goods(o.goods, p0 + 3, p1 - 3, 17, h - 26, z - 1.5)
		local n = math.max(1, math.round((p1 - p0) / 34))
		for i = 0, n do
			local u = p0 + (p1 - p0) * i / n
			self:wall(u - 1, u + 1, 17, h - 22, z - 3, z + 1.4, c, nil, { shadow = false })
		end
		self:wall(p0, p1, h - 36, h - 34, z - 3, z + 1.4, c, nil, { shadow = false })
	end
	local dh = math.min(h - 25, 62)
	if door == "M" then
		pane(a, mid - dw / 2 - 3)
		pane(mid + dw / 2 + 3, b)
		self:door(mid, dw, dh, z - 2, o.doorc or c, lit, { frame = trim })
	elseif door == "L" then
		self:door(a + dw / 2, dw, dh, z - 2, o.doorc or c, lit, { frame = trim })
		pane(a + dw + 3, b)
	elseif door == "R" then
		self:door(b - dw / 2, dw, dh, z - 2, o.doorc or c, lit, { frame = trim })
		pane(a, b - dw - 3)
	else
		pane(a, b)
	end
	if o.awning then
		self:awning(x0 + 1, x1 - 1, h - 22, z + 2, o.out or 26, 13, o.awning[1], o.awning[2])
	end
	if o.glow ~= false then
		self:light(mid, h * 0.5, z + 22, o.glow or lit, o.bright or 1.6, o.range or 15)
	end
end

--- What is in the window, between two heights.
function K:goods(kind, x0, x1, y0, y1, z)
	if not kind then return end
	local w = x1 - x0
	local flat = { shadow = false }
	if kind == "cloth" then
		local n = math.floor(w / 7)
		local cs = { "d8305c", "2ca8a0", "f0a030", "7a3cc0", "e85aa0", "3a7ad8", "e8d8b0" }
		for i = 0, n - 1 do
			self:wall(x0 + i * w / n + 0.8, x0 + (i + 1) * w / n - 0.8, y0 + 2, y1 - self:roll(4, 12), z - 1.5, z + 1, cs[1 + (i * 3) % #cs], "Fabric", flat)
		end
	elseif kind == "dress" then
		local n = math.floor(w / 17)
		local cs = { "d8305c", "1f9a78", "c02848", "8a3cc0", "f0a030" }
		for i = 0, n - 1 do
			local x, c = x0 + (i + 0.5) * w / n, cs[1 + i % #cs]
			self:gable(x, y0 + 2, z - 1, 15, 26, 2, c, "Fabric", flat)
			self:box(x, y0 + 18, z - 1, 8, 14, 2, c, "Fabric", flat)
			self:ball(x, y0 + 36, z - 1, 3, "e8c8a0", nil, flat)
		end
	elseif kind == "fruit" then
		local cs = { "f08a28", "e04030", "8ac040", "f0c838", "b0305c" }
		for row = 0, 1 do
			local n = math.floor(w / 9)
			for i = 0, n - 1 do
				self:ball(x0 + (i + 0.5) * w / n, y0 + 5 + row * 15, z - 1, 4, cs[1 + (math.floor(i / 2) + row) % #cs], nil, flat)
			end
		end
	elseif kind == "sweets" then
		local cs = { "f0a030", "60b860", "e85a90", "f4e0a0", "c86838" }
		local n = math.floor(w / 15)
		for i = 0, n - 1 do
			local x = x0 + (i + 0.5) * w / n
			for j = 0, 2 do
				self:box(x, y0 + 3 + j * 5, z - 1, 12 - j * 4, 5, 3, cs[1 + (i + j) % #cs], nil, flat)
			end
			self:box(x, y0 + 26, z - 1, 11, 4, 3, cs[1 + (i + 2) % #cs], nil, flat)
		end
		self:wall(x0, x1, y0 + 23, y0 + 25, z - 2, z + 1, "fff0d0", nil, flat)
	elseif kind == "gold" then
		self:wall(x0, x1, y0, y1, z - 3, z - 2, "7a1428", "Fabric", flat)
		local n = math.floor(w / 15)
		for i = 0, n - 1 do
			local x = x0 + (i + 0.5) * w / n
			self:box(x, y0 + 14, z - 1, 11, 20, 1.5, "3a0c18", "Fabric", flat)
			self:arch(x, y0 + 29, z, 3.6, 1.4, 1.6, 4, "ffe070", "Neon", 190, 350, flat)
			self:ball(x, y0 + 22.5, z, 1.8, "fff0b0", "Neon", flat)
			self:box(x, y0 + 4, z, 6, 3, 3, "ffe070", "Neon", flat)
		end
	elseif kind == "shoes" then
		local cs = { "e0503c", "f0c060", "30a890", "e890b0" }
		for row = 0, 2 do
			self:wall(x0, x1, y0 + row * 14, y0 + row * 14 + 2, z - 2, z + 1, "f0e0c0", nil, flat)
			local n = math.floor(w / 11)
			for i = 0, n - 1 do
				self:box(x0 + (i + 0.5) * w / n, y0 + row * 14 + 2, z - 1, 7, 4, 3, cs[1 + (i + row) % #cs], nil, flat)
			end
		end
	elseif kind == "pots" then
		local n = math.floor(w / 20)
		for i = 0, n - 1 do
			local x = x0 + (i + 0.5) * w / n
			self:bar(x, y1, z, x, y1 - 12, z, 0.6, "3a2818", nil, flat)
			self:ball(x, y1 - 15, z, 4.4, "ffe090", "Neon", flat)
			self:box(x, y0 + 2, z - 1, 13, 7, 4, "2a5a9a", nil, flat)
			self:egg(x, y0 + 14, z - 1, 5, 4, 2, "c87838", "Metal", flat)
		end
	elseif kind == "cafe" then
		local n = math.floor(w / 24)
		for i = 0, n - 1 do
			local x = x0 + (i + 0.5) * w / n
			self:box(x, y0 + 1, z - 1, 15, 2, 4, "5a3826", "Wood", flat)
			self:box(x - 9, y0 - 1, z - 1, 3, 16, 3, "5a3826", "Wood", flat)
			self:bar(x, y1, z, x, y1 - 9, z, 0.5, "2a1a14", nil, flat)
			self:cone(x, y1 - 14, z, 5, 1.5, 6, 2, "c04838", nil, 1, flat)
		end
	end
end

-- ---------------------------------------------------------------- street furniture
function K:fence(x0, x1, z, h, c, o)
	o = o or {}
	local gap = o.gap or 16
	local n = math.max(1, math.round((x1 - x0) / gap))
	for i = 0, n do
		local x = x0 + (x1 - x0) * i / n
		self:box(x, 0, z, o.thick or 1.8, h, o.thick or 1.8, c, "Metal", { shadow = false })
		if o.spear then
			self:put("egg", CFrame.new(x, h + 2, z), V(4, 9, 3), c, "Metal", { shadow = false })
		end
	end
	for _, y in o.rails or { 0.2, 0.86 } do
		self:wall(x0, x1, h * y - 1.2, h * y + 1.2, z - 1.2, z + 1.2, c, "Metal")
	end
end

--- Leaves are a heap of round lumps, lit from wherever the light is.
function K:tree(x, z, h, leaves, trunk, o)
	o = o or {}
	local wide = o.wide or 0.4
	self:cone(x, 0, z, h * 0.055, h * 0.032, h * 0.5, 4, trunk or "6a4428", "Wood", 1)
	self:cone(x, 0, z, h * 0.08, h * 0.05, h * 0.05, 2, trunk or "6a4428", "Wood", 1)
	for _, s in { -1, 1 } do
		self:bar(x, h * 0.34, z, x + s * h * 0.17, h * 0.58, z + s * 6, h * 0.022, trunk or "6a4428", "Wood")
	end
	local n = o.n or 11
	for i = 0, n - 1 do
		local a = i * 2.4
		local u = math.sqrt((i + 0.5) / n)
		local r = h * (0.2 - 0.07 * u) * self:roll(0.9, 1.12)
		self:egg(x + math.cos(a) * u * h * wide * 0.82, h * (0.7 + 0.2 * math.sin(a) * u) + self:roll(-3, 3), z + math.sin(a * 1.7) * h * 0.1, r * 1.12, r * 0.94, r, leaves[1 + i % #leaves], "Grass")
	end
end
--- A tree in January.
function K:bare(x, z, h, c, lean)
	local function grow(a, dir, long, r, left)
		local b = a + dir * long
		self:bar(a.X, a.Y, a.Z, b.X, b.Y, b.Z, r, c, "Wood", { shadow = left > 1 })
		if left == 0 then return end
		local n = if left > 2 then 3 else 2
		for i = 1, n do
			local s = (i - (n + 1) / 2) * 0.95 + self:roll(-0.25, 0.25)
			local d = (dir + V(s * 0.9, self:roll(-0.15, 0.2), self:roll(-0.4, 0.4))).Unit
			grow(b - dir * 0.5, d, long * self:roll(0.62, 0.78), r * 0.62, left - 1)
		end
	end
	self:cone(x, 0, z, h * 0.085, h * 0.05, h * 0.07, 3, c, "Wood", 1)
	grow(V(x, h * 0.03, z), V(lean or 0, 1, 0).Unit, h * 0.34, h * 0.045, 3)
end
function K:hedge(x0, x1, z, h, c)
	self:wall(x0, x1, 0, h - 5, z - 9, z + 9, c[1], "Grass")
	local n = math.max(2, math.round((x1 - x0) / 17))
	for i = 0, n - 1 do
		self:egg(x0 + (x1 - x0) * (i + 0.5) / n, h - 7, z, 12, self:roll(6, 9), 11, c[1 + i % #c], "Grass")
	end
end

--- The old lamps, with a lantern on top.
function K:lantern(x, z, h, c, glow, o)
	o = o or {}
	self:rod(x, 0, z, 6, 6, c, "Metal")
	self:rod(x, 6, z, 4, 12, c, "Metal")
	self:rod(x, 0, z, 2, h - 26, c, "Metal")
	self:rod(x, h * 0.42, z, 3, 3, c, "Metal")
	self:bar(x - 9, h - 32, z, x + 9, h - 32, z, 1.2, c, "Metal")
	self:cone(x, h - 26, z, 5, 8, 16, 2, glow, "Neon", 1, { shadow = false })
	for i = 0, 3 do
		local a = math.pi / 4 + i * math.pi / 2
		self:bar(x + math.cos(a) * 5.4, h - 26, z + math.sin(a) * 5.4, x + math.cos(a) * 9, h - 10, z + math.sin(a) * 9, 0.9, c, "Metal", { shadow = false })
	end
	self:cone(x, h - 10, z, 10.5, 2, 9, 4, c, "Metal", 1)
	self:ball(x, h + 1, z, 2, c, "Metal")
	self:light(x, h - 20, z + 6, glow, o.bright or 1.8, o.range or 17)
end
--- A tall modern one, with an arm one way or both.
function K:streetlamp(x, z, h, c, glow, o)
	o = o or {}
	self:rod(x, 0, z, 4, h * 0.26, c, "Metal")
	self:rod(x, 0, z, 2.2, h, c, "Metal")
	for _, s in o.arms or { -1 } do
		self:bar(x, h - 1, z, x + s * (o.reach or 26), h + 4, z + 5, 1.4, c, "Metal")
		self:box(x + s * (o.reach or 26), h + 1, z + 5, 18, 4, 9, c, "Metal")
		self:box(x + s * (o.reach or 26), h - 0.6, z + 5, 15, 2, 7, glow, "Neon")
		self:light(x + s * (o.reach or 26), h - 6, z + 12, glow, o.bright or 2, o.range or 20)
	end
end

--- Coloured light lying on a wet road: short bright strokes, thinning out towards the camera.
function K:shine(x, wide, c, n)
	for i = 1, n or 9 do
		local u = i / (n or 9)
		local z = 10 + 150 * u ^ 1.3 + self:roll(-4, 4)
		local w = self:roll(14, 44) * (1.15 - 0.6 * u)
		self:box(x + self:roll(-0.5, 0.5) * wide, -1, z, w, 0.5, self:roll(1.2, 2.6), c, "Neon", { t = 0.35 + 0.4 * u, shadow = false })
	end
end
--- Puddles, and the pavement under them. `o` gives the colours of the back kerb, the road and the front.
function K:ground(x0, x1, o)
	self:at("Ground", 0, 0)
	-- parts cannot be longer than 2048 studs, and light falls more evenly on shorter ones
	local n = math.ceil((x1 - x0) / 480)
	for i = 0, n - 1 do
		local a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
		self:wall(a, b, -16, 0, -30, 6, o.back, o.backm or "Concrete", { shadow = false })
		self:wall(a, b, -16, -1, 6, 190, o.road, o.roadm or "Asphalt", { shadow = false })
		self:wall(a, b, -16, 1.5, 190, 200, o.kerb or o.back, "Concrete", { shadow = false })
		self:wall(a, b, -16, 0.6, 200, 620, o.front or o.road, o.frontm or "Concrete", { shadow = false })
		if o.frontm ~= "Grass" then
			self:wall(a, b, 0, 0.9, 236, 237.4, tint(o.front or o.road, 0.6), "SmoothPlastic", { shadow = false })
		end
	end
	if o.frontm ~= "Grass" then
		-- slabs, and the joints between the kerbstones
		for i = 0, math.floor((x1 - x0) / 64) do
			local x = x0 + i * 64
			self:wall(x, x + 1.4, 0, 1.8, 189.4, 200, tint(o.kerb or o.back, 0.62), "SmoothPlastic", { shadow = false })
			self:wall(x + 20, x + 21.4, 0, 0.9, 200, 236, tint(o.front or o.road, 0.6), "SmoothPlastic", { shadow = false })
			self:wall(x + 52, x + 53.4, 0, 0.9, 237, 300, tint(o.front or o.road, 0.6), "SmoothPlastic", { shadow = false })
		end
		-- a cover in the road every so often, and a drain against the kerb
		for i = 1, math.floor((x1 - x0) / 620) do
			local x = x0 + (i - 0.5) * 620 + self:roll(-160, 160)
			self:patch(x, -0.3, self:roll(60, 150), 17, 9, tint(o.road, 0.62), "DiamondPlate", { t = 0 })
			self:wall(x + 210, x + 238, -1, -0.5, 181, 188.5, tint(o.road, 0.4), "DiamondPlate", { shadow = false })
		end
	else
		-- long grass, close enough to touch
		for i = 1, math.floor((x1 - x0) / 34) do
			local x = x0 + (i - 0.5) * 34 + self:roll(-14, 14)
			local h = self:roll(5, 13)
			self:box(x, h / 2, self:roll(204, 236), 2.2, h, 2.2, if i % 3 == 0 then "7a9440" else "57783a", "Grass", { shadow = false, turn = K.roll_z(self:roll(-0.3, 0.3)) })
		end
	end
	if o.puddles then
		for i = 1, math.floor((x1 - x0) / 120) do
			local x = x0 + (i - 0.5) * 120 + self:roll(-50, 50)
			self:patch(x, -0.4, self:roll(24, 170), self:roll(26, 74), self:roll(12, 26), o.puddles, "SmoothPlastic", { r = 0.3, t = 0.25 })
		end
	end
	if o.lines then
		for _, z in o.lines do
			for i = 0, n - 1 do
				local a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
				self:wall(a, b, -1, -0.6, z, z + 3, o.line or "e0b040", "SmoothPlastic", { shadow = false })
			end
		end
	end
end

--[[
	The sky, and whatever is so far off that it might as well be. It goes with the camera, a little slower than the
	street does. `bands` are its colours from the top down.
]]
function K:sky(bands, make)
	local m = Instance.new("Model")
	m.Name = "Sky"
	m.Parent = self.root
	self.into = m
	self.cf = CFrame.new()
	self.flip = false
	local p = self:wall(-3600, 3600, -900, 1500, -2310, -2300, bands[#bands][2], nil, { shadow = false, name = "Board" })
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Back
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.CanvasSize = roblox.Vector2.new(600, 200)
	g.LightInfluence = 0
	g.Brightness = 1
	local f = Instance.new("Frame")
	f.Size = roblox.UDim2.fromScale(1, 1)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	local u = Instance.new("UIGradient")
	u.Rotation = 90
	local keys = {}
	for i, b in bands do
		table.insert(keys, roblox.ColorSequenceKeypoint.new(b[1], colour(b[2])))
	end
	u.Color = roblox.ColorSequence.new(keys)
	u.Parent = f
	f.Parent = g
	g.Parent = p
	p.Color = colour(bands[#bands][2])
	if make then make(self) end
end

return K
