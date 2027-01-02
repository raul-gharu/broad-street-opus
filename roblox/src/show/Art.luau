--!strict
--!native
--!optimize 2
--[[
	The browser version's own pictures. They come as pages of small drawings, each kept as a list of its colours and one
	number for each pixel (see tools/art.py). In the browser a shader gives each street its own colours. Roblox has no
	shaders, so the same sum is done here on the list of colours, once, before anybody sees the street.
]]
local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local folder = ReplicatedStorage:WaitForChild("Art")
local Pages = require(ReplicatedStorage:WaitForChild("Shared").Pages)
local Sheets: any = (require :: any)(folder:WaitForChild("Sheets"))

local Art = {}

export type Frame = { p: number, x: number, y: number, w: number, h: number, px: number?, py: number?, mx: number?, my: number? }
export type Sheet = { pages: { { number } }, hazy: number?, frames: { [string]: Frame }, anims: any? }
export type Skin = { Content }

Art.sheets = Sheets.sheets :: { [string]: Sheet }
Art.keys = Sheets.keys :: { [string]: { sheet: string, frame: string? } }
Art.fonts = Sheets.fonts :: any
Art.looks = Sheets.looks :: any
--- Set if this device or this game will not show them, with the reason.
Art.failed = nil :: string?
--- Set if it will, but not in the colours of each street.
Art.plain = false

-- ---------------------------------------------------------------- the sum: src/view/grade.ts, without what moves
local function smooth(lo: number, hi: number, v: number): number
	local t = math.clamp((v - lo) / (hi - lo), 0, 1)
	return t * t * (3 - 2 * t)
end
local function grade(look: any, r: number, g: number, b: number): (number, number, number)
	local lift, gain, shadow, light = look.lift, look.gain, look.shadow, look.light
	r = r * gain[1] + lift[1] * (1 - r)
	g = g * gain[2] + lift[2] * (1 - g)
	b = b * gain[3] + lift[3] * (1 - b)
	local l = r * 0.299 + g * 0.587 + b * 0.114
	-- shadows lean one way, highlights the other
	local t, s = smooth(0.12, 0.85, l), look.split
	local k = (l + 0.18) * s
	r = r * (1 - s) + (shadow[1] + (light[1] - shadow[1]) * t) * k
	g = g * (1 - s) + (shadow[2] + (light[2] - shadow[2]) * t) * k
	b = b * (1 - s) + (shadow[3] + (light[3] - shadow[3]) * t) * k
	local sat, con = look.sat, look.contrast
	r = (l + (r - l) * sat - 0.42) * con + 0.42
	g = (l + (g - l) * sat - 0.42) * con + 0.42
	b = (l + (b - l) * sat - 0.42) * con + 0.42
	return math.clamp(r, 0, 1), math.clamp(g, 0, 1), math.clamp(b, 0, 1)
end
local function split(c: number): (number, number, number)
	return bit32.extract(c, 16, 8) / 255, bit32.extract(c, 8, 8) / 255, bit32.extract(c, 0, 8) / 255
end

-- colours that code asks for, worked out once each
local inks: { [string]: { [number]: Color3 } } = {}
local function remember(name: string, c: number, make: () -> Color3): Color3
	local list = inks[name]
	if not list then
		list = {}
		inks[name] = list
	end
	local was = list[c]
	if not was then
		was = make()
		list[c] = was
	end
	return was
end
--- 0xffbe3c, as it looks on this street. With no street, as it is.
function Art.ink(look: string?, c: number): Color3
	return remember(look or "", c, function()
		local r, g, b = split(c)
		if look then
			r, g, b = grade(Art.looks[look], r, g, b)
		end
		return Color3.new(r, g, b)
	end)
end
--- To colour a picture that already has this street's colours in it.
function Art.stain(look: string?, c: number): Color3
	return remember((look or "") .. "*", c, function()
		local r, g, b = split(c)
		if look then
			local wr, wg, wb = grade(Art.looks[look], 1, 1, 1)
			r, g, b = grade(Art.looks[look], r, g, b)
			r, g, b = math.min(1, r / wr), math.min(1, g / wg), math.min(1, b / wb)
		end
		return Color3.new(r, g, b)
	end)
end
--- Light is added to what it falls on. Roblox can only lay one thing over another, so this is the colour which, laid on at
--- strength `a`, comes to the same. What it falls on is guessed: the buildings on average, or the ground on average.
function Art.glow(look: string?, c: number, a: number?, ground: boolean?): Color3
	local k = math.clamp(math.round((a or 1) * 20), 1, 20)
	return remember(`{look}+{k}{ground}`, c, function()
		local r, g, b = split(c)
		if look then
			local l = Art.looks[look]
			local m, s = if ground then l.floor else l.mean, k / 20
			local ur, ug, ub = grade(l, m[1], m[2], m[3])
			r, g, b = grade(l, math.min(1, m[1] + r * s), math.min(1, m[2] + g * s), math.min(1, m[3] + b * s))
			r, g, b = (r - (1 - s) * ur) / s, (g - (1 - s) * ug) / s, (b - (1 - s) * ub) / s
		end
		return Color3.new(math.clamp(r, 0, 1), math.clamp(g, 0, 1), math.clamp(b, 0, 1))
	end)
end
export type Lamp = { colour: Color3, k: number }
local lamps: { [string]: { [string]: Lamp } } = {}
for name, l in Art.looks do
	local list = {}
	for at, v in l.lights do
		list[at] = { colour = Color3.new(v[1], v[2], v[3]), k = v[4] }
	end
	lamps[name] = list
end
--- The lights that stay where they are have been worked out already, against what is really behind them (tools/lights.py).
function Art.lamp(look: string?, x: number, y: number): Lamp?
	return if look then lamps[look][`{x}:{y}`] else nil
end

-- ---------------------------------------------------------------- what friends wear
-- cream is his. The others have the same suit in another cloth
local CLOTH = { { 0.55, 0.78, 0.98 }, { 0.5, 0.9, 0.7 }, { 1, 0.64, 0.84 } }
local function recloth(seat: number, r: number, g: number, b: number): (number, number, number)
	local hi, lo = math.max(r, g, b), math.min(r, g, b)
	local sat = if hi > 0 then (hi - lo) / hi else 0
	if r < hi or hi < 0.4 or sat < 0.07 or sat > 0.3 or (r > 0.99 and g > 0.89 and g < 0.91) then
		return r, g, b
	end
	local c, l = CLOTH[seat], r * 0.299 + g * 0.587 + b * 0.114
	return math.min(1, l * (0.34 + 0.74 * c[1])), math.min(1, l * (0.34 + 0.74 * c[2])), math.min(1, l * (0.34 + 0.74 * c[3]))
end

-- ---------------------------------------------------------------- pages
type Raw = Pages.Raw
--- A page's own pixels, for anything that wants to draw with them.
function Art.raw(name: string): Raw?
	local ok, raw = pcall(function(): Raw?
		return Pages.open(name) or Pages.fetch(name)
	end)
	return if ok then raw else nil
end

local BLANK = (Content :: any).none
--- The same colours on another street. `haze` is what hangs over the far end of it.
local function change(raw: Raw, look: string?, white: boolean, seat: number, haze: { number }?): { number }
	local out = table.create(#raw.colours, 0)
	local hr, hg, hb = 0, 0, 0
	if haze then
		hr, hg, hb = haze[1], haze[2], haze[3]
	end
	for i, c in raw.colours do
		local r, g, b, a = bit32.extract(c, 0, 8) / 255, bit32.extract(c, 8, 8) / 255, bit32.extract(c, 16, 8) / 255, bit32.extract(c, 24, 8)
		if white then
			r, g, b = 1, 1, 1
		else
			if seat > 0 then
				r, g, b = recloth(seat, r, g, b)
			end
			if look then
				r, g, b = grade(Art.looks[look], math.min(1, r + hr), math.min(1, g + hg), math.min(1, b + hb))
			end
		end
		out[i] = math.round(r * 255) + math.round(g * 255) * 0x100 + math.round(b * 255) * 0x10000 + a * 0x1000000
	end
	return out
end

--[[
	There are two ways to keep a picture. A live one is exactly what was drawn, but a device only has room for so many. A
	still one takes none of that room, but Roblox squeezes it as it does any picture, and pixels do not like being squeezed.
	So they are live for as long as there is room, and some is always left: for the lettering, and to make the next one in.
]]
local BIG = Vector2.new(1024, 1024)
-- once there is no room there is no use asking again, until something is thrown away
local full = false
local function room(): boolean
	if full then
		return false
	end
	local one, two = AssetService:CreateEditableImage({ Size = BIG }), AssetService:CreateEditableImage({ Size = BIG })
	for _, spare in { one or false, two or false } :: { any } do
		if spare then
			spare:Destroy()
		end
	end
	full = not (one and two)
	return not full
end
local function bake(w: number, h: number, px: buffer, still: boolean): (Content, EditableImage?)
	local image = AssetService:CreateEditableImage({ Size = Vector2.new(w, h) })
	assert(image, "there is no room left for pictures on this device")
	image:WritePixelsBuffer(Vector2.zero, Vector2.new(w, h), px)
	local live = Content.fromObject(image)
	if not still and room() then
		return live, image
	end
	local ok, how, done = pcall(function(): (any, any)
		return (AssetService :: any):CreateDataModelContentAsync(live)
	end)
	if ok and done and how == Enum.CreateContentResult.Success then
		image:Destroy()
		return done, nil
	end
	return live, image
end

-- Pictures reach the screen one to a frame, when they are first shown. So that nobody has to watch, each is shown for a
-- moment underneath the street before anything needs it.
local under = Instance.new("ScreenGui")
under.Name = "Under"
under.DisplayOrder = -10
under.ResetOnSpawn = false
under.ScreenInsets = Enum.ScreenInsets.None
under.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local owed = 0
RunService.RenderStepped:Connect(function()
	owed = math.max(0, owed - 1)
end)
local function present(pages: { Content }): { ImageLabel }
	local out = {}
	for _, page in pages do
		if page ~= BLANK then
			local i = Instance.new("ImageLabel") :: any
			i.AnchorPoint = Vector2.new(0.5, 0.5)
			i.Position = UDim2.fromScale(0.5, 0.6)
			i.Size = UDim2.fromOffset(200, 200)
			i.BackgroundTransparency = 1
			i.ImageContent = page
			i.Parent = under
			table.insert(out, i)
			owed += 1
		end
	end
	return out
end
--- Wait for all of these to have been on the screen, but not for ever.
local function seen(list: { ImageLabel })
	local till = os.clock() + 2.5
	repeat
		task.wait()
		local waiting = owed > 0
		for _, i in list do
			if not i.IsLoaded then
				waiting = true
			end
		end
	until not waiting or os.clock() > till
	for _, i in list do
		i:Destroy()
	end
end

-- ---------------------------------------------------------------- what is ready to draw with
type Kept = { pages: Skin, images: { EditableImage }, sheet: string, used: number }
local kept: { [string]: Kept } = {}

--- hero-2@1 is his suit, well worn, as the second player's.
local function read(key: string): (string, number)
	local plain, seat = key:match("^(.-)@(%d)$")
	return plain or key, tonumber(seat or "0") or 0
end
function Art.sheetOf(key: string): string
	local k = Art.keys[(read(key))]
	return if k then k.sheet else key
end
function Art.size(key: string): (number, number)
	local k = Art.keys[key]
	local f = if k and k.frame then Art.sheets[k.sheet].frames[k.frame] else nil
	if f then
		return f.w, f.h
	end
	return 1, 1
end

local function name(set: string, look: string?, white: boolean): string
	return set .. (if white then "|white" else "|" .. (look or ""))
end
--- Which pages a picture is on. All the drawings of one kind of person share their outlines, so those are kept once.
local function setOf(key: string, white: boolean): string
	local plain = (read(key))
	local sheet = Art.sheetOf(plain)
	if white then
		return sheet
	end
	local k = Art.keys[plain]
	return if k and k.frame then sheet else key
end

local function make(key: string, look: string?, white: boolean, breathe: (() -> ())?): Kept
	local sheet = Art.sheetOf(key)
	local plain, seat = read(key)
	local k = Art.keys[plain]
	local base = (if k and k.frame then sheet else plain):gsub(":", "_")
	if white and Art.keys[plain] and not Art.keys[plain].frame then
		base = plain
	end
	local pages: Skin = {}
	local images: { EditableImage } = {}
	for i, size in Art.sheets[sheet].pages do
		pages[i] = BLANK
		local ok, why = pcall(function()
			local raw = Pages.open(`{base}.{i}`) or Pages.fetch(`{base}.{i}`)
			assert(raw, `there is no picture called {base}.{i}`)
			assert(raw.w == size[1] and raw.h == size[2], `{base}.{i} is the wrong size`)
			local haze = if look and i <= (Art.sheets[sheet].hazy or 0) then Art.looks[look].haze else nil
			-- a plain white shape loses nothing by being squeezed
			local content, image = bake(raw.w, raw.h, Pages.paint(raw, change(raw, look, white, seat, haze)), white)
			pages[i] = content
			if image then
				table.insert(images, image)
			end
		end)
		if not ok then
			-- last chance: the picture as it was uploaded, without the street's colours
			local id = Pages.id(`{base}.{i}`)
			if id then
				pages[i] = Content.fromAssetId(id)
				Art.plain = true
			else
				Art.failed = Art.failed or tostring(why)
				warn("Broad Street could not draw a picture: " .. tostring(why))
			end
		end
		if breathe then
			breathe()
		end
	end
	return { pages = pages, images = images, sheet = sheet, used = 0 }
end

local age = 0
--- The pages for a picture, in the colours of a street. Made now if they have not been made already.
function Art.skin(key: string, look: string?, white: boolean?): Skin
	local n = name(setOf(key, white == true), look, white == true)
	local got = kept[n]
	if not got then
		got = make(key, look, white == true, nil)
		kept[n] = got
	end
	got.used = age
	return got.pages
end
local busy: { [string]: boolean } = {}
--- Make it in the background, a page at a time.
local function start(n: string, key: string, look: string?, white: boolean)
	if busy[n] then
		return
	end
	busy[n] = true
	task.spawn(function()
		local made = make(key, look, white, function()
			task.wait()
		end)
		seen(present(made.pages))
		busy[n] = nil
		if not kept[n] then
			made.used = age
			kept[n] = made
		end
	end)
end
--- Is it ready? Asking also gets it started, and until it is ready something else can stand in.
function Art.ready(key: string, look: string?): boolean
	local n = name(setOf(key, false), look, false)
	if kept[n] then
		return true
	end
	start(n, key, look, false)
	return false
end
--- The pages for a picture, for use halfway through drawing a frame, when there is no time to make anything. If nobody
--- thought of it beforehand there is nothing to show for a moment.
function Art.now(key: string, look: string?, white: boolean?): Skin?
	local n = name(setOf(key, white == true), look, white == true)
	local got = kept[n]
	if got then
		got.used = age
		return got.pages
	end
	if not busy[n] then
		warn("Broad Street did not have this ready: " .. n)
		start(n, key, look, white == true)
	end
	return nil
end

export type Want = { key: string, look: string?, white: boolean? }
--- Make all of these, a little at a time, so that the screen never freezes. `tell` hears how far it has got, from 0 to 1.
function Art.load(list: { Want }, tell: ((k: number) -> ())?)
	age += 1
	local started = os.clock()
	local function breathe()
		if os.clock() - started > 0.03 then
			task.wait()
			started = os.clock()
		end
	end
	local showing: { ImageLabel } = {}
	for i, o in list do
		local n = name(setOf(o.key, o.white == true), o.look, o.white == true)
		local got = kept[n]
		if not got then
			got = make(o.key, o.look, o.white == true, breathe)
			kept[n] = got
			table.move(present(got.pages), 1, #got.pages, #showing + 1, showing)
		end
		got.used = age
		if tell then
			tell(i / #list)
		end
	end
	if #showing > 0 then
		seen(showing)
	end
end
--- Is there anything here that has not been made yet?
function Art.missing(list: { Want }): boolean
	for _, o in list do
		if not kept[name(setOf(o.key, o.white == true), o.look, o.white == true)] then
			return true
		end
	end
	return false
end
--- Forget every picture in a street's colours, except this street's.
function Art.clear(but: string?)
	for n, got in kept do
		local look = n:match("|(.*)$")
		if look ~= "" and look ~= "white" and look ~= but then
			for _, image in got.images do
				image:Destroy()
				full = false
			end
			kept[n] = nil
		end
	end
end

return Art
