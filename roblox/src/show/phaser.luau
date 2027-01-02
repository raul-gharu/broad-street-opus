--!nocheck
--!native
--!optimize 2
--[[
	The browser version is drawn by an engine called Phaser. This answers to the same names, as far as the game uses them,
	and draws with Roblox's own image labels. So the code that puts the game on the screen is the same code in both, turned
	into Roblox's language by tools/pack.mjs, and nothing about it had to be written again by hand.

	There are no parts, no camera and no characters. The picture is 640 by 360 and everything in it is a flat drawing.
]]
local Art = require(script.Parent.Art)
local Grade = require(script.Parent.view_grade)
local Screen = require(script.Parent.Parent.Screen)

local WHITE = Color3.new(1, 1, 1)
local SLOTS = 16384 -- things at one depth, before the count goes round again
local RESERVE = 256 -- of those, how many a drawing made of lines and boxes may use
local round, floor, max, min = math.round, math.floor, math.max, math.min

local function class(name, base)
	local c = { name = name, prototype = {}, ____super = base }
	c.__index = c
	c.prototype.__index = c.prototype
	c.prototype.constructor = c
	return c
end
local Image = class("Image")
local Thing = class("Thing")

-- ---------------------------------------------------------------- labels, and the last thing each was told
-- setting a property costs something even when it has not changed, so nothing is ever said twice
local function put(k, x, y, w, h)
	if k.x ~= x or k.y ~= y then
		k.x, k.y = x, y
		k.i.Position = UDim2.fromOffset(x, y)
	end
	if k.w ~= w or k.h ~= h then
		k.w, k.h = w, h
		k.i.Size = UDim2.fromOffset(w, h)
	end
end
local function lay(k, z, turn)
	if k.z ~= z then
		k.z = z
		k.i.ZIndex = z
	end
	if k.turn ~= turn then
		k.turn = turn
		k.i.Rotation = turn
	end
end
local function see(k, on)
	if k.on ~= on then
		k.on = on
		k.i.Visible = on
	end
end
--- A piece of a page. Width and height are negative to turn it round or over.
local function cut(k, page, x, y, w, h, smooth)
	if k.page ~= page then
		k.page = page
		k.i.ImageContent = page
	end
	if k.cx ~= x or k.cy ~= y then
		k.cx, k.cy = x, y
		k.i.ImageRectOffset = Vector2.new(x, y)
	end
	if k.cw ~= w or k.ch ~= h then
		k.cw, k.ch = w, h
		k.i.ImageRectSize = Vector2.new(w, h)
	end
	if k.smooth ~= smooth then
		k.smooth = smooth
		k.i.ResampleMode = if smooth then Enum.ResamplerMode.Default else Enum.ResamplerMode.Pixelated
	end
end
local function wash(k, colour, clear)
	if k.colour ~= colour then
		k.colour = colour
		if k.pic then
			k.i.ImageColor3 = colour
		else
			k.i.BackgroundColor3 = colour
		end
	end
	if k.clear ~= clear then
		k.clear = clear
		if k.pic then
			k.i.ImageTransparency = clear
		else
			k.i.BackgroundTransparency = clear
		end
	end
end
--- Solid at the top and gone at the bottom, for reflections.
local function fade(k, top, low)
	if k.top == top and k.low == low then
		return
	end
	k.top, k.low = top, low
	local g = k.fade
	if not top then
		if g then
			g.Enabled = false
		end
		return
	end
	if not g then
		g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Parent = k.i
		k.fade = g
	end
	g.Transparency = NumberSequence.new(1 - math.min(1, top), 1 - math.min(1, low))
	g.Enabled = true
end

local function newLabel(pic)
	local i = Instance.new(if pic then "ImageLabel" else "Frame")
	i.BorderSizePixel = 0
	if pic then
		i.BackgroundTransparency = 1
	end
	return { i = i, pic = pic, on = true, turn = 0 }
end
--- One that nobody is using, or a new one.
local function take(scene, pic, parent)
	local pool = scene._spare[if pic then 1 else 2]
	local k = table.remove(pool)
	if not k then
		k = newLabel(pic)
	elseif k.top then
		fade(k, nil, nil)
	end
	if k.parent ~= parent then
		k.parent = parent
		k.i.Parent = parent
	end
	return k
end
local function give(scene, k)
	see(k, false)
	local pool = scene._spare[if k.pic then 1 else 2]
	if #pool < 200 then
		table.insert(pool, k)
	else
		k.i:Destroy()
	end
end

-- ---------------------------------------------------------------- things on the screen
local function node(scene, kind, x, y)
	local o = setmetatable({
		x = x, y = y, scaleX = 1, scaleY = 1, originX = 0.5, originY = 0.5, alpha = 1, angle = 0, depth = 0, visible = true, flipX = false, flipY = false,
		width = 0, height = 0, displayWidth = 0, displayHeight = 0, active = true,
		scene = scene, _kind = kind, _tint = 0xffffff, _solid = false, _add = false, _sx = 1, _sy = 1, _dirty = true, _new = true,
	}, if kind == "image" then Image.prototype else Thing.prototype)
	scene._order += if kind == "graphics" then RESERVE else 1
	o._order = (scene._order - (if kind == "graphics" then RESERVE else 0)) % SLOTS
	local n = #scene._nodes + 1
	scene._nodes[n] = o
	o._at = n
	scene.children.length = n
	return o
end

local N = {}
function N:setPosition(x, y)
	self.x, self.y = x, y or x
	return self
end
function N:setX(x)
	self.x = x
	return self
end
function N:setY(y)
	self.y = y
	return self
end
function N:setOrigin(x, y)
	y = y or x
	if self.originX ~= x or self.originY ~= y then
		self.originX, self.originY, self._dirty = x, y, true
	end
	return self
end
function N:setScale(x, y)
	y = y or x
	if self.scaleX ~= x or self.scaleY ~= y then
		self.scaleX, self.scaleY, self._dirty = x, y, true
		if self._kind == "text" then
			self:_measure()
		end
	end
	return self
end
function N:setAngle(a)
	if self.angle ~= a then
		self.angle, self._dirty = a, true
	end
	return self
end
--- One number, or one for each corner of the picture: top left, top right, bottom left, bottom right.
function N:setAlpha(a, _, low)
	if a == nil then
		a = 1
	end
	if low ~= nil then
		if self._top ~= a or self._low ~= low then
			self._top, self._low, self._dirty = a, low, true
		end
		self.alpha = 1
	else
		if self._top then
			self._top, self._low, self._dirty = nil, nil, true
		end
		self.alpha = a
	end
	return self
end
function N:setTint(c)
	if self._tint ~= c then
		self._tint, self._dirty, self._look = c, true, true
	end
	return self
end
function N:setTintMode(m)
	local solid = m == 1
	if self._solid ~= solid then
		self._solid, self._dirty, self._look = solid, true, true
	end
	return self
end
function N:setBlendMode(m)
	local add = m == 1
	if self._add ~= add then
		self._add, self._dirty, self._look = add, true, true
	end
	return self
end
function N:setVisible(on)
	self.visible = on
	return self
end
function N:setDepth(z)
	if self.depth ~= z then
		self.depth, self._dirty = z, true
	end
	return self
end
function N:setScrollFactor(x, y)
	y = y or x
	if self._sx ~= x or self._sy ~= y then
		self._sx, self._sy, self._dirty, self._moved = x, y, true, true
	end
	return self
end
function N:setFlip(x, y)
	if self.flipX ~= x or self.flipY ~= y then
		self.flipX, self.flipY, self._dirty = x, y, true
	end
	return self
end
function N:setFlipX(x)
	return self:setFlip(x, self.flipY)
end
function N:setTexture(key, frame)
	if self.texture == nil or self.texture.key ~= key or self.frame.name ~= (frame or "__BASE") then
		self.texture = self.scene.textures:get(key)
		self.frame = { name = frame or "__BASE" }
		self._dirty, self._look = true, true
	end
	return self
end
function N:setFrame(frame)
	return self:setTexture(self.texture.key, frame)
end
function N:setSize(w, h)
	if self.width ~= w or self.height ~= h then
		self.width, self.height, self._dirty = w, h, true
		self.displayWidth, self.displayHeight = w, h
	end
	return self
end
function N:setData(k, v)
	self._data = self._data or {}
	self._data[k] = v
	return self
end
function N:getData(k)
	return self._data and self._data[k]
end
local function release(o)
	local scene = o.scene
	if o._hold then
		-- and everything in it
		o._hold.i:Destroy()
	elseif o._label then
		give(scene, o._label)
	end
	o._label, o._hold, o._parts, o._tiles = nil, nil, nil, nil
end
function N:destroy()
	if not self.active then
		return
	end
	self.active = false
	if self.list then
		for _, c in self.list do
			c:destroy()
		end
	end
	release(self)
	local list = self.scene._nodes
	local last = #list
	local at = self._at
	list[at] = list[last]
	list[at]._at = at
	list[last] = nil
	self.scene.children.length = last - 1
end

-- ---------------------------------------------------------------- lettering
--- Words as a list of letters, by number. What is not in the font is left out.
local function spell(font, text)
	local out = {}
	for _, c in utf8.codes(text) do
		if font.chars[c] then
			table.insert(out, c)
		end
	end
	return out
end
function N:_measure()
	local font = Art.fonts[self.font]
	local w = 0
	for _, c in self._spelt do
		w += font.chars[c][3]
	end
	self.width, self.height = w * self.scaleX, font.line * self.scaleY
	self.displayWidth, self.displayHeight = self.width, self.height
end
function N:setText(s)
	s = tostring(s)
	if self.text ~= s then
		self.text, self._dirty = s, true
		self._spelt = spell(Art.fonts[self.font], s)
		self:_measure()
	end
	return self
end

-- ---------------------------------------------------------------- lines, boxes and rings
function N:clear()
	if self._n > 0 then
		self._n = 0
		self._dirty = true
	end
	return self
end
local function mark(o, shape, a, b, c, d, colour, clear, thick)
	local n = o._n + 1
	o._n = n
	local m = o._marks[n]
	if not m then
		m = {}
		o._marks[n] = m
	end
	m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8] = shape, a, b, c, d, colour, clear, thick
	o._dirty = true
	return o
end
function N:fillStyle(c, a)
	self._fc, self._fa = c, a or 1
	return self
end
function N:lineStyle(w, c, a)
	self._lw, self._lc, self._la = w, c, a or 1
	return self
end
function N:fillRect(x, y, w, h)
	return mark(self, 1, x, y, w, h, self._fc, self._fa)
end
function N:lineBetween(x0, y0, x1, y1)
	return mark(self, 2, x0, y0, x1, y1, self._lc, self._la, self._lw)
end
function N:fillCircle(x, y, r)
	return mark(self, 3, x, y, r, 0, self._fc, self._fa)
end
function N:strokeCircle(x, y, r)
	return mark(self, 4, x, y, r, 0, self._lc, self._la, self._lw)
end

for k, f in N do
	Image.prototype[k] = f
	Thing.prototype[k] = f
end

-- ---------------------------------------------------------------- putting them on the glass
--- Everything that moves with the street at one speed shares a frame, so the street moves by moving the frame.
local function layer(scene, sx, sy)
	local row = scene._layers[sx]
	if not row then
		row = {}
		scene._layers[sx] = row
	end
	local l = row[sy]
	if not l then
		local f = Instance.new("Frame")
		f.Name = `{sx}`
		f.BackgroundTransparency = 1
		f.BorderSizePixel = 0
		f.Size = UDim2.fromOffset(1, 1)
		f.Parent = scene._root
		l = { f = f, sx = sx, sy = sy, gx = 0, gy = 0, ox = 0, oy = 0 }
		row[sy] = l
		table.insert(scene._all, l)
		scene:_scroll(l)
	end
	return l
end

--- Work out which page and which colour a drawing needs.
local lost = {}
local function choose(o)
	o._look = false
	local t, name, look = o.texture, o.frame.name, o.scene._colours
	local f = t:_find(name)
	o._f = f
	if not f then
		local what = `{t.key}, {name}`
		if not lost[what] then
			lost[what] = true
			warn("Broad Street has no drawing called " .. what)
		end
		return
	end
	local key, tint = t.key, o._tint
	local smooth = t.smooth == true
	local skin
	if smooth then
		skin = Art.now("light")
		o._lamp = if o._add then Art.lamp(look, o.x, o.y) else nil
		o._colour = if o._lamp then o._lamp.colour else Art.ink(look, tint)
	elseif o._solid then
		skin = Art.now(key, nil, true)
		o._colour = Art.ink(look, tint)
	elseif o._add or (tint ~= 0xffffff and t.sheet == "fx") then
		skin = Art.now(key, nil)
		o._colour = if o._add then (if tint == 0xffffff then WHITE else Art.glow(look, tint)) else Art.ink(look, tint)
	else
		if t.borrowed and not Art.ready(key, look) then
			-- a friend's suit is still being made, so for a moment he wears the same as everybody else
			o._look, o._dirty = true, true
			key = t.borrowed
		end
		skin = Art.now(key, look)
		o._colour = if tint == 0xffffff then WHITE else Art.stain(look, tint)
	end
	if not skin then
		o._f, o._look, o._dirty = nil, true, true
		return
	end
	o._smooth = smooth
	o._page = skin[f.p]
	-- pieces of a street have to meet exactly
	o._tight = t.tight
	o._w, o._h = t.w or f.w, t.h or f.h
end

local function depthOf(o)
	local p = o._in
	return floor((if p then p.depth else o.depth) * 100 + 0.5) * SLOTS + o._order
end

--- A picture that fades from one end to the other. Upside down, its own top is at the bottom.
local function ends(k, o)
	if o.flipY then
		fade(k, o._low, o._top)
	else
		fade(k, o._top, o._low)
	end
end

local draw = {}

function draw.image(o, l, x, y, alpha)
	local S = Screen.u
	local k = o._label
	local f = o._f
	local w, h = o._w * o.scaleX, o._h * o.scaleY
	local turn = o.angle
	local px, py, pw, ph
	if turn == 0 then
		local left, top = x - o.originX * w, y - o.originY * h
		if o._tight then
			px, py = round(left * S), round(top * S)
			pw, ph = round((left + w) * S) - px, round((top + h) * S) - py
		else
			px, py = round((left - l.ox) * S) + l.gx, round((top - l.oy) * S) + l.gy
			pw, ph = max(1, round(w * S)), max(1, round(h * S))
		end
	else
		local a = math.rad(turn)
		local c, s = math.cos(a), math.sin(a)
		local dx, dy = (0.5 - o.originX) * w, (0.5 - o.originY) * h
		pw, ph = max(1, round(w * S)), max(1, round(h * S))
		px = round((x + dx * c - dy * s - l.ox) * S - pw / 2) + l.gx
		py = round((y + dx * s + dy * c - l.oy) * S - ph / 2) + l.gy
	end
	put(k, px, py, pw, ph)
	if o._dirty then
		lay(k, depthOf(o), turn)
		local fx, fy = o.flipX, o.flipY
		cut(k, o._page, if fx then f.x + f.w else f.x, if fy then f.y + f.h else f.y, if fx then -f.w else f.w, if fy then -f.h else f.h, o._smooth)
		ends(k, o)
	end
	if o._smooth and o._add then
		if o._lamp then
			wash(k, o._colour, 1 - min(1, alpha * o._lamp.k))
		else
			wash(k, Art.glow(o.scene._colours, o._tint, alpha, y > 232), 1 - alpha)
		end
		return
	end
	wash(k, o._colour, if o._top then 0 else 1 - alpha)
end

--- A drawing repeated side by side.
function draw.tile(o, l, x, y, alpha)
	local S = Screen.u
	local k, f = o._label, o._f
	local left, top = x - o.originX * o.width, y - o.originY * o.height
	local px, py = round(left * S), round(top * S)
	local pw, ph = round((left + o.width) * S) - px, round((top + o.height) * S) - py
	put(k, px, py, pw, ph)
	local parts = o._tiles
	if not parts then
		parts = {}
		o._tiles = parts
		k.i.ClipsDescendants = true
	end
	local z = depthOf(o)
	lay(k, z, 0)
	wash(k, WHITE, 1)
	local off = -((o.tilePositionX or 0) % f.w)
	local n = 0
	while off < o.width do
		n += 1
		local q = parts[n]
		if not q then
			q = newLabel(true)
			q.i.Parent = k.i
			parts[n] = q
		end
		local a = round((left + off) * S)
		put(q, a - px, 0, round((left + off + f.w) * S) - a, ph)
		lay(q, z, 0)
		cut(q, o._page, if o.flipX then f.x + f.w else f.x, if o.flipY then f.y + f.h else f.y, if o.flipX then -f.w else f.w, if o.flipY then -f.h else f.h, false)
		ends(q, o)
		wash(q, o._colour, if o._top then 0 else 1 - alpha)
		see(q, true)
		off += f.w
	end
	for i = n + 1, #parts do
		see(parts[i], false)
	end
end

function draw.box(o, l, x, y, alpha)
	local S = Screen.u
	local k = o._label
	local left, top = x - o.originX * o.width, y - o.originY * o.height
	local px, py = round((left - l.ox) * S) + l.gx, round((top - l.oy) * S) + l.gy
	put(k, px, py, max(1, round(o.width * S)), max(1, round(o.height * S)))
	lay(k, depthOf(o), 0)
	local look = o.scene._colours
	local a = alpha * o._solidness
	wash(k, if o._add then Art.glow(look, o._tint, a, y > 232) else Art.ink(look, o._tint), 1 - a)
end
function draw.round(o, l, x, y, alpha)
	local S = Screen.u
	local k = o._label
	local f = Art.sheets.soft.frames.disc
	put(k, round((x - o.originX * o.width - l.ox) * S) + l.gx, round((y - o.originY * o.height - l.oy) * S) + l.gy, max(1, round(o.width * S)), max(1, round(o.height * S)))
	lay(k, depthOf(o), 0)
	cut(k, Art.skin("disc")[f.p], f.x, f.y, f.w, f.h, true)
	wash(k, Art.ink(o.scene._colours, o._tint), 1 - alpha)
end

function draw.text(o, l, x, y, alpha)
	local S = Screen.u
	local k = o._label
	put(k, round((x - o.originX * o.width - l.ox) * S) + l.gx, round((y - o.originY * o.height - l.oy) * S) + l.gy, 1, 1)
	local parts = o._parts
	if not parts then
		parts = { {} }
		o._parts = parts
		wash(k, WHITE, 1)
	end
	local list = parts[1]
	local z = depthOf(o)
	if o._dirty then
		lay(k, z, 0)
		local font, frames = Art.fonts[o.font], Art.sheets.ui.frames
		local page = Art.skin("ui")
		local at = 0
		local n = 0
		for _, c in o._spelt do
			local g = font.chars[c]
			local f = frames[`{o.font}:{c}`]
			if f and f.w > 0 then
				n += 1
				local q = list[n]
				if not q then
					q = newLabel(true)
					q.i.Parent = k.i
					list[n] = q
				end
				local a, b = (at + g[1]) * o.scaleX * S, g[2] * o.scaleY * S
				put(q, round(a), round(b), max(1, round(f.w * o.scaleX * S)), max(1, round(f.h * o.scaleY * S)))
				lay(q, z, 0)
				cut(q, page[f.p], f.x, f.y, f.w, f.h, false)
				see(q, true)
			end
			at += g[3]
		end
		for i = n + 1, #list do
			see(list[i], false)
		end
		o._letters = n
	end
	local colour = Art.ink(o.scene._colours, o._tint)
	for i = 1, o._letters do
		wash(list[i], colour, 1 - alpha)
	end
end

-- boxes and lines are plain frames. Round ones need a little more, so each kind is kept apart
local function part(o, kind, n)
	local list = o._parts[kind]
	local q = list[n]
	if not q then
		q = newLabel(false)
		if kind > 1 then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.5, 0)
			c.Parent = q.i
		end
		if kind == 3 then
			q.stroke = Instance.new("UIStroke")
			q.stroke.Parent = q.i
			q.i.BackgroundTransparency = 1
		end
		q.i.Parent = o._label.i
		list[n] = q
	end
	see(q, true)
	return q
end
function draw.graphics(o, l, x, y, alpha)
	local S = Screen.u
	local k = o._label
	-- it stays with the street, and each mark is placed on that
	put(k, 0, 0, 1, 1)
	wash(k, WHITE, 1)
	local z = depthOf(o)
	lay(k, z, 0)
	if not o._parts then
		o._parts = { {}, {}, {} }
	end
	local look = o.scene._colours
	local ox, oy, gx, gy = x - l.ox, y - l.oy, l.gx, l.gy
	local used = { 0, 0, 0 }
	for i = 1, o._n do
		local m = o._marks[i]
		local shape, a, b, c, d = m[1], m[2], m[3], m[4], m[5]
		local colour = if o._add then Art.glow(look, m[6]) else Art.ink(look, m[6])
		local clear = 1 - m[7] * alpha
		local kind = if shape <= 2 then 1 else shape - 1
		if shape == 1 and (c <= 0 or d <= 0) then
			continue
		end
		used[kind] += 1
		local q = part(o, kind, used[kind])
		lay(q, z + i % RESERVE, q.turn)
		if shape == 1 then
			local px, py = round((a + ox) * S), round((b + oy) * S)
			lay(q, q.z, 0)
			put(q, px + gx, py + gy, max(1, round((a + c + ox) * S) - px), max(1, round((b + d + oy) * S) - py))
			wash(q, colour, clear)
		elseif shape == 2 then
			local dx, dy = c - a, d - b
			local long = math.sqrt(dx * dx + dy * dy)
			local w, h = max(1, round(long * S)), max(1, round(m[8] * S))
			lay(q, q.z, if dy == 0 then 0 else math.deg(math.atan2(dy, dx)))
			put(q, round(((a + c) / 2 + ox) * S - w / 2) + gx, round(((b + d) / 2 + oy) * S - h / 2) + gy, w, h)
			wash(q, colour, clear)
		else
			local r = c
			put(q, round((a - r + ox) * S) + gx, round((b - r + oy) * S) + gy, round(r * 2 * S), round(r * 2 * S))
			if shape == 3 then
				wash(q, colour, clear)
			else
				local s = q.stroke
				s.Color, s.Transparency, s.Thickness = colour, clear, max(1, m[8] * S)
			end
		end
	end
	for kind = 1, 3 do
		for i = used[kind] + 1, #o._parts[kind] do
			see(o._parts[kind][i], false)
		end
	end
end

local PICTURE = { image = true, round = true }
local function show(o)
	local p = o._in
	local x, y, alpha, on = o.x, o.y, o.alpha, o.visible
	if p then
		x, y, alpha, on = x + p.x, y + p.y, alpha * p.alpha, on and p.visible
	end
	alpha = math.clamp(alpha, 0, 1)
	on = on and alpha > 0.004
	local slid = o.tilePositionX
	if not o._dirty and o._lx == x and o._ly == y and o._la == alpha and o._lon == on and o._ls == slid then
		return
	end
	o._lx, o._ly, o._la, o._lon, o._ls = x, y, alpha, on, slid
	local kind = o._kind
	if not on then
		if o._label then
			see(o._label, false)
		end
		return
	end
	local scene = o.scene
	local l = o._layer
	if not l or o._moved then
		l = layer(scene, o._sx, o._sy)
		o._layer = l
		o._moved = false
		if o._label and o._label.parent ~= l.f then
			o._label.parent = l.f
			o._label.i.Parent = l.f
		end
	end
	if kind == "image" or kind == "tile" then
		if o._look ~= false then
			choose(o)
		end
		if not o._f then
			if o._label then
				see(o._label, false)
			end
			return
		end
	end
	if not o._label then
		-- something that holds other labels is made for it, and goes when it goes
		o._label = if PICTURE[kind] or kind == "box" then take(scene, PICTURE[kind] == true, l.f) else newLabel(false)
		if o._label.parent ~= l.f then
			o._label.parent = l.f
			o._label.i.Parent = l.f
			o._hold = o._label
		end
		o._dirty = true
	end
	draw[kind](o, l, x, y, alpha)
	see(o._label, true)
	o._dirty = o._look == true
end

-- ---------------------------------------------------------------- making them
local function factory(scene)
	local add = {}
	function add:image(x, y, key, frame)
		local o = node(scene, "image", x, y)
		return o:setTexture(key, frame)
	end
	function add:tileSprite(x, y, w, h, key, frame)
		local o = node(scene, "tile", x, y)
		o.tilePositionX = 0
		o:setSize(w, h)
		return o:setTexture(key, frame)
	end
	function add:rectangle(x, y, w, h, c, a)
		local o = node(scene, "box", x, y)
		o._tint, o._solidness = c, a or 1
		return o:setSize(w, h)
	end
	function add:ellipse(x, y, w, h, c)
		local o = node(scene, "round", x, y)
		o._tint = c
		return o:setSize(w, h)
	end
	function add:graphics()
		local o = node(scene, "graphics", 0, 0)
		o._marks, o._n = {}, 0
		o._fc, o._fa, o._lw, o._lc, o._la = 0, 1, 1, 0, 1
		return o
	end
	function add:bitmapText(x, y, font, text)
		local o = node(scene, "text", x, y)
		o.font, o.originX, o.originY = font, 0, 0
		o.text, o._spelt, o._letters = "", {}, 0
		o:_measure()
		return o:setText(text or "")
	end
	function add:container(x, y, list)
		local o = node(scene, "container", x, y)
		o.list = list
		for _, c in list do
			c._in = o
			c._dirty = true
			-- they are painted in this order, whatever order they were made in
			scene._order += 1
			c._order = scene._order % SLOTS
		end
		return o
	end
	return add
end

-- ---------------------------------------------------------------- pictures, by name
local Texture = {}
Texture.__index = Texture
Texture.frameTotal = 2 -- they are cut up already
function Texture:_find(name)
	if self.own[name] then
		return self.own[name]
	end
	if self.whole then
		return self.whole
	end
	return if self.frames then self.frames[name] else nil
end
function Texture:has(name)
	return self.own[name] ~= nil
end
--- A piece of a piece.
function Texture:add(name, _, x, y, w, h)
	local f = self.whole
	if f then
		self.own[name] = { p = f.p, x = f.x + x, y = f.y + y, w = w, h = h }
	end
end
function Texture:getSourceImage()
	local f = self.whole
	return { width = if f then f.w else 1, height = if f then f.h else 1 }
end

local book = {}
local textures = {}
function textures:get(key)
	local t = book[key]
	if t then
		return t
	end
	t = setmetatable({ key = key, own = {} }, Texture)
	local plain = key:match("^(.-)@%d$")
	local k = Art.keys[plain or key]
	local r = tonumber(key:match("^light(%d+)$"))
	if r then
		t.smooth, t.whole = true, Art.sheets.soft.frames.light
		t.w, t.h = r * 2, r * 2
	elseif k then
		t.sheet = k.sheet
		t.frames = Art.sheets[k.sheet].frames
		t.whole = if k.frame then t.frames[k.frame] else nil
		t.tight = key:find(":") ~= nil
		t.borrowed = plain
	end
	book[key] = t
	return t
end
function textures:exists(key)
	return Art.keys[key] ~= nil or key:match("^light%d+$") ~= nil
end
function textures:remove() end

local cache = { json = {} }
function cache.json:get(key)
	return Art.sheets[key:match("^sheet:(.+)$")]
end

-- ---------------------------------------------------------------- scenes
local Scene = class("Scene")
local live = {} -- every scene there is, by name
local order = {}
local now = 1000

-- what sits over the picture and under the gauges: the dark it fades in from, and whatever covers the edges
local lid = Screen.glass("Lid", 3, false)
local veil = Instance.new("Frame")
veil.BorderSizePixel = 0
veil.Visible = false
veil.Parent = lid
local edges = {}
for i = 1, 4 do
	local e = Instance.new("Frame")
	e.BorderSizePixel = 0
	e.BackgroundColor3 = Color3.fromHex("07060c")
	e.Parent = lid
	edges[i] = e
end

local manager = {}
function manager:getScene(key)
	return live[key]
end
function manager:isActive(key)
	local s = live[key]
	return s ~= nil and s._on
end
function manager:stop(key)
	local s = live[key]
	if not s or not s._on then
		return
	end
	s._on = false
	for _, f in s._ends do
		f()
	end
	table.clear(s._ends)
	table.clear(s._later)
	for i = #s._nodes, 1, -1 do
		local o = s._nodes[i]
		o.active = false
		o._label, o._hold, o._parts, o._tiles = nil, nil, nil, nil
	end
	table.clear(s._nodes)
	s.children.length = 0
	s._spare = { {}, {} }
	s._layers, s._all = {}, {}
	s._root:ClearAllChildren()
	s._gui.Enabled = false
	if s._fade then
		s._fade = nil
		veil.Visible = false
	end
	if key ~= "Hud" then
		Grade.drop()
	end
end
--- Put a scene up. Its pictures should be ready: see `need`.
function manager:start(key, data)
	manager:stop(key)
	local s = live[key]
	s._on = true
	s._order = 0
	s._gui.Enabled = true
	s.cameras.main.scrollX, s.cameras.main.scrollY = 0, 0
	s:create(data)
end

local game = { scene = manager }

local function camera(scene)
	local cam = { scrollX = 0, scrollY = 0 }
	function cam:setScroll(x, y)
		cam.scrollX, cam.scrollY = x, y
	end
	function cam:setBackgroundColor(c)
		scene._root.BackgroundColor3 = Art.ink(scene._colours, tonumber(c:sub(2), 16))
		scene._root.BackgroundTransparency = 0
	end
	function cam:fadeIn(ms, r, g, b)
		veil.BackgroundColor3 = Color3.fromRGB(r, g, b)
		scene._fade = { t = 0, life = ms }
		veil.BackgroundTransparency = 0
		veil.Visible = true
	end
	return cam
end

function Scene.prototype:____constructor(key)
	self._key = key
	self._nodes, self._layers, self._all, self._spare = {}, {}, {}, { {}, {} }
	self._later, self._ends, self._order, self._on = {}, {}, 0, false
	self._wants = {}
	local gui = Screen.glass(key, if key == "Hud" then 4 else 1, true)
	gui.Enabled = false
	local root = Instance.new("Frame")
	root.Name = "Picture"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Parent = gui
	self._gui, self._root = gui, root
	self.children = { length = 0 }
	self.textures, self.cache, self.game = textures, cache, game
	self.cameras = { main = camera(self) }
	self.add = factory(self)
	local me = self
	self.sys = {
		isActive = function()
			return me._on
		end,
	}
	self.scene = {
		launch = function(_, k, data)
			manager:start(k, data)
		end,
		stop = function(_, k)
			manager:stop(k or key)
		end,
		get = function(_, k)
			return live[k]
		end,
		isActive = function(_, k)
			return manager:isActive(k or key)
		end,
	}
	self.events = {
		once = function(_, _, f)
			table.insert(me._ends, f)
		end,
	}
	self.time = {
		delayedCall = function(_, ms, f)
			table.insert(me._later, { left = ms, f = f })
		end,
	}
	self.load = {
		textureManager = {
			exists = function()
				return false
			end,
		},
		image = function(_, k)
			table.insert(me._wants, k)
		end,
		json = function() end,
	}
	live[key] = self
	table.insert(order, self)
end
function Scene.prototype:_scroll(l)
	local S, cam = Screen.u, self.cameras.main
	local ox, oy = cam.scrollX * l.sx, cam.scrollY * l.sy
	local gx, gy = round(ox * S), round(oy * S)
	l.ox, l.oy = ox, oy
	if l.gx ~= gx or l.gy ~= gy or not l.set then
		l.gx, l.gy, l.set = gx, gy, true
		l.f.Position = UDim2.fromOffset(-gx, -gy)
	end
end
--- Every picture the scene is going to ask for.
function Scene.prototype:need(data)
	table.clear(self._wants)
	if self.init then
		self:init(data)
	end
	if self.preload then
		self:preload()
	end
	return table.clone(self._wants)
end

local function place()
	local x, y, w, h = Screen.x, Screen.y, Screen.w, Screen.h
	veil.Position, veil.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	-- well past the edge of the glass, for the ends of anything that is turned
	local far = 4000
	edges[1].Position, edges[1].Size = UDim2.fromOffset(-far, -far), UDim2.fromOffset(far + x, far * 3)
	edges[2].Position, edges[2].Size = UDim2.fromOffset(x + w, -far), UDim2.fromOffset(far * 2, far * 3)
	edges[3].Position, edges[3].Size = UDim2.fromOffset(x, -far), UDim2.fromOffset(w, far + y)
	edges[4].Position, edges[4].Size = UDim2.fromOffset(x, y + h), UDim2.fromOffset(w, far)
	for _, s in order do
		s._root.Position, s._root.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
		for _, l in s._all do
			l.set = false
		end
		for _, o in s._nodes do
			o._dirty = true
		end
	end
end

--- One frame of whatever is up.
local function frame(dt)
	local ms = dt * 1000
	now += ms
	for _, s in order do
		if not s._on then
			continue
		end
		for i = #s._later, 1, -1 do
			local q = s._later[i]
			q.left -= ms
			if q.left <= 0 then
				table.remove(s._later, i)
				q.f()
			end
		end
		s:update(now, ms)
		local f = s._fade
		if f then
			f.t += ms
			veil.BackgroundTransparency = math.clamp(f.t / f.life, 0, 1)
			if f.t >= f.life then
				s._fade = nil
				veil.Visible = false
			end
		end
	end
	Grade.draw()
	for _, s in order do
		if s._on then
			for _, l in s._all do
				s:_scroll(l)
			end
			for _, o in s._nodes do
				if o._kind ~= "container" then
					show(o)
				end
			end
		end
	end
end

Screen.watch(place)

local Phaser = {
	Scene = Scene,
	GameObjects = { Image = Image },
	BlendModes = { NORMAL = 0, ADD = 1 },
	TintModes = { MULTIPLY = 0, FILL = 1 },
	Textures = { FilterMode = { LINEAR = 0 } },
	Scenes = { Events = { SHUTDOWN = "shutdown" } },
	-- and for the Roblox side of things
	manager = manager,
	frame = frame,
	--- Which street's colours a scene is drawn in.
	colours = function(scene, look)
		scene._colours = look
	end,
	place = place,
}
return { default = Phaser }
