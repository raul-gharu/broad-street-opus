--!strict
--!native
--!optimize 2
--[[
	Lettering for the menus and for people talking, in the browser version's own three fonts. Roblox does not have them, so
	each letter is drawn here at the size it is wanted, the way a browser would do it: a pixel is as bright as the share of
	it that the letter covers. Letters are drawn twice as fine as the screen and kept, so each one is only drawn once.
]]
local AssetService = game:GetService("AssetService")
local Art = require(script.Parent:WaitForChild("Show").Art)

local Letters = {}

local FINE = 2
local SIDE = 1024
local PAD = 2 -- clear pixels round each letter
local floor, ceil, round = math.floor, math.ceil, math.round

type Glyph = { page: number, x: number, y: number, w: number, h: number, left: number, top: number }
type Set = { face: string, scale: number, glyphs: { [number]: Glyph } }
type Page = { image: EditableImage, content: Content, x: number, y: number, row: number }

local sets: { [string]: Set } = {}
local pages: { Page } = {}
-- this device will not let anything be drawn, so the letters are stretched to size instead
local plain = false

local function setOf(face: string, size: number): Set
	local key = `{face} {size}`
	local s = sets[key]
	if not s then
		s = { face = face, scale = size / Art.fonts[face].em, glyphs = {} }
		sets[key] = s
	end
	return s
end

local function newPage(): Page?
	local ok, image = pcall(function(): EditableImage
		return (AssetService :: any):CreateEditableImage({ Size = Vector2.new(SIDE, SIDE) })
	end)
	if not ok or not image then
		plain = true
		return nil
	end
	local p: Page = { image = image, content = Content.fromObject(image :: any), x = 0, y = 0, row = 0 }
	table.insert(pages, p)
	return p
end

-- the letters as they were packed, one byte to a pixel
local source: buffer? = nil
local wide = 0
local function read(): buffer?
	if source then
		return source
	end
	local raw = Art.raw("letters.1")
	if not raw then
		plain = true
		return nil
	end
	local n = raw.w * raw.h
	local out = buffer.create(n)
	local on = table.create(#raw.colours, 0)
	for i, c in raw.colours do
		on[i] = bit32.extract(c, 24, 8)
	end
	for i = 0, n - 1 do
		local c = if raw.wide then buffer.readu16(raw.b, raw.at + i * 2) else buffer.readu8(raw.b, raw.at + i)
		buffer.writeu8(out, i, on[c + 1])
	end
	source, wide = out, raw.w
	return out
end

local function draw(s: Set, code: number): Glyph?
	local from = read()
	local f = Art.sheets.letters.frames[`{s.face}:{code}`]
	local c = Art.fonts[s.face].chars[code]
	if not from or not f or not c then
		return nil
	end
	local k = s.scale * FINE
	local left, top = c[1] * k, c[2] * k
	local x0, y0 = floor(left + 1e-6), floor(top + 1e-6)
	local w, h = ceil(left + f.w * k - 1e-6) - x0, ceil(top + f.h * k - 1e-6) - y0
	local cw, ch = w + PAD * 2, h + PAD * 2

	-- somewhere to put it
	local page = pages[#pages]
	if page and page.x + cw > SIDE then
		page.x, page.y, page.row = 0, page.y + page.row, 0
	end
	if not page or page.y + ch > SIDE then
		page = newPage() :: any
		if not page then
			return nil
		end
	end

	-- across first, then down: how much of each pixel is covered by each pixel of the letter as it was packed
	local across = table.create(w * f.h, 0)
	for x = 0, w - 1 do
		local a, b = math.max(0, (x0 + x - left) / k), math.min(f.w, (x0 + x + 1 - left) / k)
		for sx = floor(a), ceil(b) - 1 do
			local share = (math.min(b, sx + 1) - math.max(a, sx)) * k
			if share > 0 then
				for sy = 0, f.h - 1 do
					local v = buffer.readu8(from, (f.y + sy) * wide + f.x + sx)
					if v > 0 then
						across[sy * w + x + 1] += v * share
					end
				end
			end
		end
	end
	local out = buffer.create(cw * ch * 4)
	for i = 0, cw * ch - 1 do
		-- clear, but white, so that nothing dark creeps in at the edges
		buffer.writeu32(out, i * 4, 0xffffff)
	end
	for y = 0, h - 1 do
		local a, b = math.max(0, (y0 + y - top) / k), math.min(f.h, (y0 + y + 1 - top) / k)
		local r0, r1 = floor(a), ceil(b) - 1
		for x = 0, w - 1 do
			local v = 0
			for sy = r0, r1 do
				v += across[sy * w + x + 1] * (math.min(b, sy + 1) - math.max(a, sy))
			end
			v = math.min(255, round(v * k))
			if v > 0 then
				buffer.writeu8(out, ((y + PAD) * cw + x + PAD) * 4 + 3, v)
			end
		end
	end
	page.image:WritePixelsBuffer(Vector2.new(page.x, page.y), Vector2.new(cw, ch), out)
	local g: Glyph = { page = #pages, x = page.x + PAD, y = page.y + PAD, w = w, h = h, left = x0, top = y0 }
	page.x += cw
	page.row = math.max(page.row, ch)
	s.glyphs[code] = g
	return g
end

--- The screen has changed size, and so has every letter on it.
function Letters.forget()
	table.clear(sets)
	for _, p in pages do
		p.image:Destroy()
	end
	table.clear(pages)
end

-- ---------------------------------------------------------------- words
local function codes(text: string): { number }
	local out = {}
	for _, c in utf8.codes(text) do
		table.insert(out, c)
	end
	return out
end
local function advance(face: string, size: number): (c: number) -> number
	local font = Art.fonts[face]
	local k = size / font.em
	return function(c: number): number
		local g = font.chars[c]
		return if g then g[3] * k else 0
	end
end
--- How wide some words are on one line.
function Letters.width(text: string, face: string, size: number): number
	local go = advance(face, size)
	local w = 0
	for _, c in codes(text) do
		w += go(c)
	end
	return w
end

type Row = { from: number, to: number, w: number }
local SPACE = 32
--- Which letters go on which line.
local function breakUp(list: { number }, go: (c: number) -> number, most: number): { Row }
	local rows: { Row } = {}
	local from, w = 1, 0 -- of the line being filled
	local gap, gapW = 0, 0 -- the last space on it, and how wide it was up to there
	local i = 1
	while i <= #list do
		local c = list[i]
		if c == 10 then
			table.insert(rows, { from = from, to = i - 1, w = w })
			from, w, gap = i + 1, 0, 0
			i += 1
			continue
		end
		if c == SPACE then
			gap, gapW = i, w
		end
		w += go(c)
		if w > most and c ~= SPACE and gap > 0 then
			table.insert(rows, { from = from, to = gap - 1, w = gapW })
			from, w, i, gap = gap + 1, 0, gap + 1, 0
			continue
		end
		i += 1
	end
	table.insert(rows, { from = from, to = #list, w = w })
	return rows
end

export type Look = {
	face: string,
	size: number,
	colour: Color3?,
	--- how tall a line is, as a multiple of the size
	line: number?,
	--- where it has to turn back, and where the words sit in that: -1 left, 0 middle, 1 right
	w: number?,
	side: number?,
	z: number?,
	clear: number?,
	--- lines of much the same length, rather than full ones and a short one
	even: boolean?,
}
export type Block = {
	box: Frame,
	w: number,
	h: number,
	rows: number,
	--- where the last line ends, across and down to the line its letters stand on
	endX: number,
	endY: number,
	letters: { ImageLabel },
	places: { number },
	colour: (self: Block, c: Color3) -> (),
	clear: (self: Block, t: number) -> (),
	--- show the first `n` letters
	reveal: (self: Block, n: number) -> (),
}
local Block = {}
Block.__index = Block
function Block:colour(c: Color3)
	for _, l in self.letters do
		l.ImageColor3 = c
	end
end
function Block:clear(t: number)
	for _, l in self.letters do
		l.ImageTransparency = t
	end
end
function Block:reveal(n: number)
	for i, l in self.letters do
		local on = self.places[i] <= n
		if l.Visible ~= on then
			l.Visible = on
		end
	end
end

local function lay(list: { number }, o: Look): ({ Row }, (c: number) -> number)
	local go = advance(o.face, o.size)
	local most = o.w or math.huge
	local rows = breakUp(list, go, most)
	if #rows > 1 and o.w then
		if o.even then
			-- the narrowest it can be without needing another line
			local lo, hi = most / #rows * 0.8, most
			for _ = 1, 8 do
				local mid = (lo + hi) / 2
				if #breakUp(list, go, mid) <= #rows then
					hi = mid
				else
					lo = mid
				end
			end
			rows = breakUp(list, go, hi)
		else
			-- one word is not left on a line by itself
			local last, above = rows[#rows], rows[#rows - 1]
			local single = last.w < most * 0.3
			for i = last.from, last.to do
				if list[i] == SPACE then
					single = false
				end
			end
			if single then
				for i = above.to, above.from, -1 do
					if list[i] == SPACE then
						local moved = 0
						for j = i, above.to do
							moved += go(list[j])
						end
						local w = last.w + moved
						if i > above.from and w <= most then
							above.to, above.w = i - 1, above.w - moved
							last.from, last.w = i + 1, w
						end
						break
					end
				end
			end
		end
	end
	return rows, go
end
--- How tall some words will be, without drawing them.
function Letters.height(text: string, o: Look): (number, number)
	local rows = lay(codes(text), o)
	return #rows * o.size * (o.line or 1.15), #rows
end

--- Words on the screen, with their top left corner at x, y.
function Letters.put(parent: Instance, x: number, y: number, text: string, o: Look): Block
	local font = Art.fonts[o.face]
	local k = o.size / font.em
	local list = codes(text)
	local rows, go = lay(list, o)
	local tall = o.size * (o.line or 1.15)
	local up, down = round(font.up * k), round(font.down * k)
	local w = o.w or rows[1].w

	local box = Instance.new("Frame")
	box.Name = text:sub(1, 20)
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	box.Position = UDim2.fromOffset(round(x), round(y))
	box.Size = UDim2.fromOffset(ceil(w), ceil(#rows * tall))
	box.ZIndex = o.z or 1
	local me: any = setmetatable({ box = box, w = w, h = #rows * tall, rows = #rows, endX = 0, endY = 0, letters = {}, places = {} }, Block)

	local set = setOf(o.face, o.size)
	local colour, clear, z = o.colour or Color3.new(1, 1, 1), o.clear or 0, o.z or 1
	-- what it is put at has been rounded already, and the letters have to know by how much
	local fx, fy = x - round(x), y - round(y)
	local function label(content: Content, rx: number, ry: number, rw: number, rh: number, lx: number, ly: number, lw: number, lh: number, place: number)
		local i = Instance.new("ImageLabel") :: any
		i.BackgroundTransparency = 1
		i.BorderSizePixel = 0
		i.ImageContent = content
		i.ImageRectOffset = Vector2.new(rx, ry)
		i.ImageRectSize = Vector2.new(rw, rh)
		i.Position = UDim2.fromOffset(lx, ly)
		i.Size = UDim2.fromOffset(lw, lh)
		i.ImageColor3 = colour
		i.ImageTransparency = clear
		i.ZIndex = z
		i.Parent = box
		table.insert(me.letters, i)
		table.insert(me.places, place)
	end
	for n, r in rows do
		local pen = fx + (if o.side == 0 then (w - r.w) / 2 elseif o.side == 1 then w - r.w else 0)
		local base = round(fy + (n - 1) * tall + (tall - up - down) / 2 + up)
		for i = r.from, r.to do
			local c = list[i]
			if c ~= SPACE and font.chars[c] then
				local g = if plain then nil else set.glyphs[c] or draw(set, c)
				if g then
					local ax, ay = round(pen * FINE) + g.left, base * FINE + g.top
					local lx, ly = floor(ax / FINE), floor(ay / FINE)
					local ox, oy = ax - lx * FINE, ay - ly * FINE
					local lw, lh = ceil((g.w + ox) / FINE), ceil((g.h + oy) / FINE)
					label(pages[g.page].content, g.x - ox, g.y - oy, lw * FINE, lh * FINE, lx, ly, lw, lh, i)
				else
					local f = Art.sheets.letters.frames[`{o.face}:{c}`]
					local m = font.chars[c]
					label(Art.skin("letters")[f.p], f.x, f.y, f.w, f.h, round(pen + m[1] * k), round(base + m[2] * k), math.max(1, round(f.w * k)), math.max(1, round(f.h * k)), i)
				end
			end
			pen += go(c)
		end
		me.endX, me.endY = pen - fx, base - fy
	end
	box.Parent = parent
	return me
end

return Letters
