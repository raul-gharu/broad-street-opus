--!strict
--[[
	Every menu, laid out as the browser version lays them out (src/ui/menus.ts and style.css). They work the same with a
	mouse, a finger, the keyboard or a pad: one thing is lit at a time, and the press that means yes is the same one that
	means Light in a fight. Playing with friends is the one part the browser version does not have.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Words = require(ReplicatedStorage:WaitForChild("Shared").Words)
local Audio = require(script.Parent.Audio)
local Letters = require(script.Parent.Letters)
local Screen = require(script.Parent.Screen)
local Store = require(script.Parent.Store)
local Ui = require(script.Parent.Ui)
local Rules: any = (require :: any)(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Main"))

local Menus = {}
--- A setting has changed.
Menus.onSetting = function(_: string) end

local hex = Color3.fromHex
local CREAM, DIM, GOLD, LINE, WELL, INK, MINT = Ui.CREAM, Ui.DIM, Ui.GOLD, Ui.LINE, Ui.WELL, Ui.INK, Ui.MINT
local RULE = hex("33293f")
local LEVELS = { "easy", "normal", "hard" }
local GRADE = { S = Ui.RED, A = GOLD, B = MINT, C = hex("8fd8ff"), D = DIM }

-- what can be pressed on a page, in the order the keys go through it. Things in one group are side by side, and up and
-- down step over them together; `across` is how many there are to a row
type Item = { hit: GuiObject, act: (() -> ())?, lit: (on: boolean) -> (), turn: ((way: number) -> ())?, group: number?, across: number?, id: string }
type Page = { build: (page: Page) -> (), items: { Item }, at: number, first: number, back: (() -> ())?, kind: string, from: string?, room: number?, moved: boolean? }

local glass = Screen.glass("Menus", 12)
local root: Frame? = nil
local stack: { Page } = {}
local deaf = 0 -- until then, a press is left over from the fight and does not mean yes

-- everything shrinks together until a page fits on a small screen
local K = 1
local function px(least: number, units: number): number
	return Ui.most(least, units) * K
end
local short, large = false, false

local function top(): Page?
	return stack[#stack]
end
function Menus.open(): boolean
	return #stack > 0
end
--- Something other than the title is up, and covers the street.
function Menus.modal(): boolean
	local page = top()
	return page ~= nil and page.kind ~= "title"
end

local function focus(page: Page, n: number, quiet: boolean?)
	local item = page.items[n]
	if not item or page.at == n then
		return
	end
	local old = page.items[page.at]
	if old then
		old.lit(false)
	end
	page.at = n
	item.lit(true)
	if not quiet then
		Audio.play("move", { gain = 0.35, vary = 0.02 })
	end
end

-- ---------------------------------------------------------------- pages, one on top of another
local function draw(keep: string?)
	local page = top()
	if root then
		root:Destroy()
		root = nil
	end
	glass.Enabled = page ~= nil
	if not page then
		return
	end
	short, large = Screen.vh <= 460, Screen.vw >= 900 and Screen.vh >= 461
	for _, k in { 1, 0.93, 0.86, 0.79, 0.72, 0.65, 0.58 } do
		K = k
		table.clear(page.items)
		page.at, page.first = 0, 1
		local f = Ui.box(glass, 0, 0, Screen.vw, Screen.vh)
		root = f
		page.build(page)
		if not f:GetAttribute("Spills") then
			break
		end
		if k > 0.58 then
			f:Destroy()
		end
	end
	local n = page.first
	for i, item in page.items do
		if keep and item.id == keep then
			n = i
		end
	end
	focus(page, n)
end
local function push(kind: string, build: (page: Page) -> (), back: (() -> ())?): Page
	local page: Page = { build = build, items = {}, at = 0, first = 1, back = back, kind = kind }
	table.insert(stack, page)
	draw()
	return page
end
local function only(kind: string, build: (page: Page) -> (), back: (() -> ())?): Page
	table.clear(stack)
	return push(kind, build, back)
end
function Menus.close()
	table.clear(stack)
	draw()
end
--- One step back, or out of the menu if that was the first page.
function Menus.back()
	local page = top()
	if not page then
		return
	end
	if #stack > 1 then
		table.remove(stack)
		local under = top() :: Page
		draw(under.from)
	elseif page.back then
		page.back()
	end
end
--- Something on this page has changed underneath it, or what he is holding has.
function Menus.refresh()
	local page = top()
	if page then
		local item = page.items[page.at]
		draw(if item then item.id else nil)
	end
end
Screen.watch(Menus.refresh)

local function run(page: Page, n: number)
	local item = page.items[n]
	local act = if item then item.act else nil
	if not act or top() ~= page or os.clock() < deaf then
		return
	end
	focus(page, n, true)
	local back = item.id == "back"
	Audio.play(if back then "move" else "ok", if back then { gain = 0.6, rate = 0.8, vary = 0 } else { gain = 0.6, vary = 0 })
	page.from = item.id
	act()
end

-- ---------------------------------------------------------------- moving about
local function near(page: Page, i: number, way: number): number
	local list = page.items
	if i == 0 then
		return 1
	end
	local item = list[i]
	local group = item.group
	if group and item.across then
		local n = i + way * item.across
		if list[n] and list[n].group == group then
			return n
		end
	end
	local n = i + way
	while group and math.abs(n - i) < #list do
		local o = list[(n - 1) % #list + 1]
		if o.group ~= group then
			break
		end
		n += way
	end
	return (n - 1) % #list + 1
end
function Menus.nav(way: string): boolean
	local page = top()
	if not page then
		return false
	end
	if way == "back" or way == "pause" then
		if #stack > 1 or page.back then
			Audio.play("move", { gain = 0.6, rate = 0.8, vary = 0 })
		end
		Menus.back()
		return true
	end
	local item = page.items[page.at]
	if way == "ok" then
		run(page, page.at)
	elseif way == "up" or way == "down" then
		page.moved = true
		focus(page, near(page, page.at, if way == "down" then 1 else -1))
	elseif #page.items > 0 then
		page.moved = true
		local dir = if way == "right" then 1 else -1
		if item and item.turn then
			item.turn(dir)
		else
			focus(page, (page.at + dir - 1) % #page.items + 1)
		end
	end
	return true
end

local function add(page: Page, item: Item)
	table.insert(page.items, item)
	local n = #page.items
	local hit = item.hit :: any
	hit.MouseEnter:Connect(function()
		if top() == page and page.items[n] == item and UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch then
			page.moved = true
			focus(page, n)
		end
	end)
	if hit:IsA("GuiButton") and item.act then
		hit.Activated:Connect(function()
			if page.items[n] == item then
				run(page, n)
			end
		end)
	end
end

-- ---------------------------------------------------------------- what pages are made of
type Style = { face: string, size: number, line: number, colour: Color3 }
local function body(size: number, colour: Color3?): Letters.Look
	return { face = "j10", size = size, line = 1.15, colour = colour or CREAM }
end

--- A line round something, for whatever is lit.
local function halo(hit: GuiObject): (on: boolean) -> ()
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = GOLD
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.LineJoinMode = Enum.LineJoinMode.Miter
	s.Enabled = false
	s.Parent = hit
	return function(on: boolean)
		s.Enabled = on and Words.device ~= "touch"
	end
end

--- One of the big plain choices. Returns how tall it is.
local function choice(page: Page, parent: Frame, x: number, y: number, w: number, id: string, label: string, act: () -> (), size: number?, pad: number?): (number, number)
	local s = size or px(22, 19)
	local h = math.max(34 * K, s * (1 + 2 * (pad or 0.24)))
	local wide = math.max(w, Letters.width(label, "j15", s) + s * 1.65)
	local b = Ui.press(parent, x, y, wide, h)
	local glow = Ui.box(b, 0, 0, wide, h, GOLD)
	Ui.fade(glow, 0.2, 0)
	local m = s * 0.42
	local tip = Ui.box(b, s * 0.3, (h - m) / 2, m, m)
	Ui.slant(tip, 0, 0, m, m / 2, "bl", GOLD)
	Ui.slant(tip, 0, m / 2, m, m / 2, "tl", GOLD)
	local say = Letters.put(b, s * 1.1, (h - s) / 2, label, { face = "j15", size = s, line = 1, colour = CREAM })
	local function lit(on: boolean)
		glow.Visible, tip.Visible = on, on
		say:colour(if on then GOLD else CREAM)
	end
	lit(false)
	add(page, { hit = b, act = act, lit = lit, id = id })
	return h, wide
end

type Panel = { box: Frame, x: number, y: number, w: number, gap: number, done: (h: number) -> () }
--- A panel in the middle of the screen. Fill it from `y` down, then say how far down that came to.
local function panel(w: number, gap: number?, padX: number?, padY: number?): Panel
	local f = root :: Frame
	local thin = (top() :: Page).kind == "thin"
	Ui.box(f, -400, -400, Screen.vw + 800, Screen.vh + 800, Ui.NIGHT, if thin then 0.6 else 0.34)
	local px0, py0 = (padX or (if short then 16 else px(16, 16))) + 3, (padY or (if short then 9 else px(14, 12))) + 3
	local drop = Ui.box(f, 0, 0, 10, 10, Color3.new(), 0.65)
	local ring = Ui.box(f, 0, 0, 10, 10, INK)
	local edge = Ui.box(f, 0, 0, 10, 10, LINE)
	local fill = Ui.box(f, 0, 0, 10, 10, Ui.PANEL)
	local box = Ui.box(f, 0, 0, 10, 10)
	return {
		box = box, x = px0, y = py0, w = w - px0 * 2, gap = gap or (if short then 3 else px(7, 5)),
		done = function(h: number)
			local tall = math.ceil(h + py0)
			local wide = math.round(w)
			local x = math.round((Screen.vw - wide) / 2)
			-- clear of Roblox's own buttons, if it would be under them
			local from = if x - 3 < Screen.wide then Screen.deep else 0
			local room = Screen.vh - from
			if tall + 15 > room then
				f:SetAttribute("Spills", true)
			end
			local y = from + math.max(3, math.round((room - tall) / 2))
			if from > 0 and math.round((Screen.vh - tall) / 2) >= Screen.deep + 3 then
				y = math.round((Screen.vh - tall) / 2)
			end
			local function put(i: Frame, out: number, down: number)
				i.Position, i.Size = UDim2.fromOffset(x - out, y - out + down), UDim2.fromOffset(wide + out * 2, tall + out * 2)
			end
			put(drop, 0, 12)
			put(ring, 3, 0)
			put(edge, 0, 0)
			put(fill, -3, 0)
			put(box, 0, 0)
		end,
	}
end
local function heading(p: Panel, text: string, colour: Color3?): number
	local s = if short then 26 * K else px(30, 28)
	Letters.put(p.box, p.x, p.y, text, { face = "j25", size = s, line = 1, colour = colour or CREAM })
	return s
end

--- The name of a setting. What goes on the right of it is up to whoever asked, and may be taller.
local function row(parent: Frame, x: number, y: number, label: string, t: number, tall: number?): number
	local s = t * 1.12
	local h = math.max((if short then 32 else 34) * K, s * 1.15, tall or 0)
	Letters.put(parent, x, y + (h - s * 1.15) / 2, label, body(s))
	return h
end
local function setting(key: string): any
	return (Store.settings :: any)[key]
end
local function switch(page: Page, parent: Frame, x: number, y: number, w: number, label: string, t: number, key: string): number
	local h = row(parent, x, y, label, t)
	local sw, sh = 54 * K, 28 * K
	local b = Ui.press(parent, x + w - sw, y + (h - sh) / 2, sw, sh)
	local rim = Ui.rim(b, 0, 0, sw, sh, 2, LINE, hex("241c32"))
	local knob = Ui.box(rim.fill, 4, 4, 22 * K, sh - 8, hex("7d6c92"))
	local function paint()
		local on = setting(key)
		rim.paint(if on then GOLD else LINE, hex(if on then "3b2d12" else "241c32"))
		knob.BackgroundColor3 = if on then GOLD else hex("7d6c92")
		knob.Position = UDim2.fromOffset(if on then b.Size.X.Offset - 4 - knob.Size.X.Offset else 4, 4)
	end
	paint()
	add(page, {
		hit = b, lit = halo(b), id = key,
		act = function()
			Store.set(key, not setting(key))
			paint()
			Menus.onSetting(key)
		end,
	})
	return h
end
local function slider(page: Page, parent: Frame, x: number, y: number, w: number, label: string, t: number, key: string): number
	local h = row(parent, x, y, label, t)
	local sw = w * 0.46
	local b = Ui.press(parent, x + w - sw, y + (h - 28 * K) / 2, sw, 28 * K)
	local bw, bh = b.Size.X.Offset, b.Size.Y.Offset
	local function bar(c: Color3, z: number): Frame
		local f = Ui.box(b, 0, bh / 2 - 4, bw, 8, c, 0, z)
		local r = Instance.new("UICorner")
		r.CornerRadius = UDim.new(0, 4)
		r.Parent = f
		return f
	end
	bar(hex("3b3b3b"), 1)
	local full = bar(GOLD, 2)
	local knob = Ui.box(b, 0, bh / 2 - 8, 16, 16, GOLD, 0, 3)
	local r = Instance.new("UICorner")
	r.CornerRadius = UDim.new(0.5, 0)
	r.Parent = knob
	local function paint()
		local v = setting(key)
		local at = math.round((bw - 16) * v)
		full.Size = UDim2.fromOffset(at + 8, 8)
		knob.Position = UDim2.fromOffset(at, bh / 2 - 8)
	end
	local function set(v: number)
		v = math.clamp(math.round(v * 20) / 20, 0, 1)
		if v ~= setting(key) then
			Store.set(key, v)
			paint()
			Menus.onSetting(key)
		end
	end
	paint()
	local holding: InputObject? = nil
	local function follow(input: InputObject)
		set((input.Position.X - b.AbsolutePosition.X - 8) / (bw - 16))
	end
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			holding = input
			follow(input)
		end
	end)
	local moved = UserInputService.InputChanged:Connect(function(input)
		if holding and (input == holding or (input.UserInputType == Enum.UserInputType.MouseMovement and holding.UserInputType == Enum.UserInputType.MouseButton1)) then
			follow(input)
		end
	end)
	local let = UserInputService.InputEnded:Connect(function(input)
		if input == holding then
			holding = nil
		end
	end)
	b.Destroying:Connect(function()
		moved:Disconnect()
		let:Disconnect()
	end)
	add(page, {
		hit = b, lit = halo(b), id = key,
		turn = function(way: number)
			set(setting(key) + way * 0.05)
		end,
	})
	return h
end
local groups = 0
--- A few things side by side, one of them chosen.
local function segments(page: Page, parent: Frame, x: number, y: number, w: number, label: string, t: number, key: string, options: { { string } }): number
	local s = t * 1.12
	local bh = math.max(32 * K, s * 1.75)
	local h = row(parent, x, y, label, t, bh + 4)
	local widths, total = {}, 4
	for i, o in options do
		widths[i] = Letters.width(o[2], "j10", s) + s * 1.24
		total += widths[i]
	end
	local rim = Ui.rim(parent, x + w - total, y + (h - bh - 4) / 2, total, bh + 4, 2, LINE, Ui.PANEL, 1)
	groups += 1
	local group, at = groups, 2
	local paints: { () -> () } = {}
	for i, o in options do
		local b = Ui.press(rim.fill, at, 2, widths[i], bh)
		local back = Ui.box(b, 0, 0, b.Size.X.Offset, b.Size.Y.Offset, GOLD)
		local say = Letters.put(b, s * 0.62, (bh - s * 1.15) / 2, o[2], body(s, DIM))
		paints[i] = function()
			local on = setting(key) == o[1]
			back.Visible = on
			say:colour(if on then hex("1a1208") else DIM)
		end
		paints[i]()
		add(page, {
			hit = b, lit = halo(b), id = `{key}:{o[1]}`, group = group,
			act = function()
				Store.set(key, o[1])
				for _, f in paints do
					f()
				end
				Menus.onSetting(key)
			end,
		})
		at += widths[i]
	end
	return h
end
local function difficulty(page: Page, parent: Frame, x: number, y: number, w: number, t: number): number
	local list = {}
	for i, d in LEVELS do
		list[i] = { d, Rules.DIFFICULTY[d].name }
	end
	return segments(page, parent, x, y, w, "Difficulty", t, "difficulty", list)
end
local SETTINGS = { { "mute", "Mute" }, { "music", "Music" }, { "sfx", "Effects" }, { "talk", "Dialogue" }, { "reduceShake", "Reduce shake" }, { "reduceFlash", "Reduce flashing" } }
local function choose(page: Page, parent: Frame, x: number, y: number, w: number, label: string, t: number, key: string): number
	if key == "music" or key == "sfx" then
		return slider(page, parent, x, y, w, label, t, key)
	end
	return switch(page, parent, x, y, w, label, t, key)
end
--- The settings, from `y` down.
local function options(page: Page, parent: Frame, x: number, y: number, w: number, gap: number, t: number): number
	for _, o in SETTINGS do
		y += choose(page, parent, x, y, w, o[2], t, o[1]) + gap
	end
	return y + segments(page, parent, x, y, w, "Touch controls", t, "touch", { { "auto", "Auto" }, { "on", "On" }, { "off", "Off" } })
end
--- A name on the left, a number on the right, and a line under both.
local function fact(parent: Frame, x: number, y: number, w: number, a: string, b: string, s: number, pad: number, ca: Color3, cb: Color3): number
	Letters.put(parent, x, y + s * pad, a, body(s, ca))
	local room = w - Letters.width(a, "j10", s) - 14
	local look = body(s, cb)
	look.w, look.side = room, 1
	local say = Letters.put(parent, x + w - room, y + s * pad, b, look)
	local h = say.h + s * pad * 2
	Ui.box(parent, x, y + h, w, 1, RULE)
	return h + 1
end

local function textSize(): number
	return px(17, 14)
end
local function back(page: Page, p: Panel, y: number, t: number, first: boolean?): number
	if first then
		page.first = #page.items + 1
	end
	return y + choice(page, p.box, p.x - t * 0.35, y, 0, "back", "Back", Menus.back)
end

-- ---------------------------------------------------------------- the pages
local function how()
	push("modal", function(page: Page)
		local t = if short then 16 * K else textSize()
		local p = panel(if short then math.min(Screen.vw * 0.94, 760) else math.min(Screen.vw * 0.96, px(340, 560)))
		local y = p.y + heading(p, "How to play") + p.gap
		local left = (p.w - 26) * 1.1 / 2.1
		local a, b = y, y
		for _, c in Words.CONTROLS[if Screen.thumbs() then "touch" else Words.device] do
			a += fact(p.box, p.x, a, left, c[1], c[2], t, 0.2, GOLD, CREAM)
		end
		local x, w = p.x + left + 26, p.w - left - 26
		for _, tip in Words.TIPS do
			b += Letters.put(p.box, x, b, tip[1], body(t, GOLD)).h
			local look = body(t)
			look.w = w
			b += Letters.put(p.box, x, b, tip[2], look).h + t * 0.5
		end
		p.done(back(page, p, math.max(a, b - t * 0.5) + p.gap, t))
	end)
end

local function optionsPage()
	push("modal", function(page: Page)
		local t = textSize()
		local wide = if short then math.min(Screen.vw * 0.94, 620) else math.min(Screen.vw * 0.94, px(330, 330))
		local p = panel(wide)
		local y = p.y + heading(p, "Options") + p.gap
		if short then
			-- two to a row
			local w = (p.w - 26) / 2
			local right = p.x + w + 26
			for i, o in SETTINGS do
				local h = choose(page, p.box, if i % 2 == 1 then p.x else right, y, w, o[2], t, o[1])
				if i % 2 == 0 then
					y += h + p.gap
				end
			end
			segments(page, p.box, p.x, y, w, "Touch", t, "touch", { { "auto", "Auto" }, { "on", "On" }, { "off", "Off" } })
			y += difficulty(page, p.box, right, y, w, t) + p.gap
		else
			y = options(page, p.box, p.x, y, p.w, p.gap, t) + p.gap
			y += difficulty(page, p.box, p.x, y, p.w, t) + p.gap
		end
		p.done(back(page, p, y, t, true))
	end)
end

local function streets(pick: (i: number) -> ())
	push("modal", function(page: Page)
		local t = if short then 16 * K else textSize()
		local p = panel(if short then math.min(Screen.vw * 0.94, 760) else math.min(Screen.vw * 0.96, px(340, 560)))
		local y = p.y + heading(p, "Stages") + p.gap
		local gx, gy = (if short then 8 else Screen.u * 8 * K), if short then 8 else Screen.u * 6 * K
		local w = (p.w - gx * 2) / 3
		groups += 1
		local group = groups
		local tall = 0
		for i, s in Rules.STAGES do
			local x = p.x + ((i - 1) % 3) * (w + gx)
			if i % 3 == 1 and i > 1 then
				y += tall + gy
			end
			local best = Store.data.best[s.id]
			local b = Ui.press(p.box, x, y, w, 10)
			local inner = b.Size.X.Offset
			local size = t * (if short then 1.2 else 1.34)
			local name: Letters.Look = { face = "j15", size = size, line = 1.05, colour = CREAM }
			local mark: Letters.Look = { face = "j15", size = size, line = 1.05, colour = GOLD }
			local small = body(t * 0.95, DIM)
			local rim: Ui.Rim
			if short then
				local iw = 84 * K
				local ih = iw * 112 / 200
				tall = math.max(ih, size * 1.05 + 1 + small.size * 1.15) + 14
				rim = Ui.rim(b, 0, 0, inner, tall, 3, LINE, WELL)
				Ui.pic(rim.fill, 7, (tall - ih) / 2, iw, ih, "thumb_" .. s.id)
				local ty = (tall - size * 1.05 - 1 - small.size * 1.15) / 2
				Letters.put(rim.fill, 7 + iw + 9, ty, s.name, name)
				Letters.put(rim.fill, 7 + iw + 9, ty + size * 1.05 + 1, s.time, small)
				if best then
					Letters.put(rim.fill, inner - 7 - Letters.width(best.grade, "j15", size), ty, best.grade, mark)
				end
			else
				local iw = inner - 18
				local ih = iw * 76 / 200
				tall = 9 + ih + 1 + 4 + size * 1.05 + 1 + small.size * 1.15 + 9
				rim = Ui.rim(b, 0, 0, inner, tall, 3, LINE, WELL)
				Ui.pic(rim.fill, 9, 9, iw, ih, "thumb_" .. s.id, 1, { 0, 22, 200, 76 })
				local ty = 9 + ih + 5
				Letters.put(rim.fill, 9, ty, s.name, name)
				Letters.put(rim.fill, 9, ty + size * 1.05 + 1, s.time, small)
				if best then
					Letters.put(rim.fill, inner - 9 - Letters.width(best.grade, "j15", size), ty, best.grade, mark)
				end
			end
			b.Size = UDim2.fromOffset(inner, math.round(tall))
			add(page, {
				hit = b, id = `stage:{i}`, group = group, across = 3,
				act = function()
					pick(i)
				end,
				lit = function(on: boolean)
					rim.paint(if on then GOLD else LINE, if on then hex("2c2240") else WELL)
				end,
			})
		end
		y += tall + p.gap
		y += difficulty(page, p.box, p.x, y, p.w, t) + p.gap
		p.done(back(page, p, y, t))
	end)
end

export type TitleActs = { start: () -> (), stage: (i: number) -> (), friends: () -> () }
function Menus.title(go: TitleActs)
	only("title", function(page: Page)
		local f = root :: Frame
		local u, sx, sy = Screen.u, Screen.x, Screen.y
		local size = px(24, 21)
		local list: { { any } } = {
			{ "start", "Start", go.start },
			{ "stages", "Stages", function()
				streets(go.stage)
			end },
			{ "friends", "Play with friends", go.friends },
			{ "how", "How to play", how },
			{ "options", "Options", optionsPage },
		}
		local h = math.max(34 * K, size * 1.34)
		local tall = (h + u) * #list - u + u * 16
		-- between the name of the game and the line at the bottom
		local y = sy + math.min(u * 146, Screen.h - u * 34 - tall)
		local wide = math.max(u * 170, Letters.width("Play with friends", "j15", size) + size * 1.65)
		local dark = Ui.box(f, sx + u * 34, y, wide, tall, Color3.new(1, 1, 1))
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(INK)
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.26), NumberSequenceKeypoint.new(0.6, 0.5), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = dark
		for i, l in list do
			choice(page, f, sx + u * 34, y + u * 8 + (i - 1) * (h + u), wide, l[1], l[2], l[3], size, 0.17)
		end
		local hint = if Screen.thumbs() then "Touch controls on" elseif Words.device == "pad" then "D-pad and A" else "Arrow keys and Enter, or click"
		local look = body(px(15, 13))
		local hx, hy = sx + u * 44, sy + Screen.h - u * 38
		look.colour = Color3.new()
		for _, o in { { 0, 1 }, { 0, 2 }, { 1, 0 }, { -1, 0 } } do
			Letters.put(f, hx + o[1], hy + o[2], hint, look)
		end
		look.colour = CREAM
		Letters.put(f, hx, hy, hint, look)
	end)
end

export type PauseActs = { resume: () -> (), restart: (() -> ())?, quit: () -> () }
function Menus.pause(go: PauseActs)
	only("modal", function(page: Page)
		local t = textSize()
		local p = panel(if short then math.min(Screen.vw * 0.94, 620) elseif large then math.min(Screen.vw * 0.94, Screen.u * 480 * K) else math.min(Screen.vw * 0.94, px(330, 330)))
		local y = p.y + heading(p, "Paused") + p.gap
		local two = short or large
		local between = if short then 26 else Screen.u * 20 * K
		local left = if not two then p.w elseif short then (p.w - between) / 2 else (p.w - between) * 0.75 / 2
		local a = y
		local function line(id: string, label: string, act: () -> ())
			a += choice(page, p.box, p.x, a, left, id, label, act)
		end
		line("resume", "Resume", go.resume)
		if go.restart then
			line("restart", "Restart stage", go.restart)
		end
		line("how", "How to play", how)
		line("quit", if go.restart then "Quit to title" else "Leave the others", go.quit)
		local b = options(page, p.box, if two then p.x + left + between else p.x, if two then y else a + p.gap, if two then p.w - left - between else p.w, p.gap, t)
		p.done(math.max(a, b))
	end, go.resume)
end

function Menus.down(go: { again: () -> (), restart: () -> (), quit: () -> () })
	only("thin", function(page: Page)
		local p = panel(math.min(Screen.vw * 0.92, px(300, 270)))
		local y = p.y + heading(p, "Knocked down", Ui.RED) + p.gap
		local look = body(textSize(), DIM)
		look.w = p.w
		y += Letters.put(p.box, p.x, y, "Get up and the fight carries on from here. It costs some score.", look).h + p.gap
		y += choice(page, p.box, p.x, y, p.w, "again", "Get up", go.again)
		y += choice(page, p.box, p.x, y, p.w, "restart", "Restart stage", go.restart)
		y += choice(page, p.box, p.x, y, p.w, "quit", "Quit to title", go.quit)
		p.done(y)
	end)
	deaf = os.clock() + 0.6
end

export type Result = { stage: number, grade: string, score: number, seconds: number, combo: number, damage: number, continues: number, best: boolean }
function Menus.results(r: Result, go: { next: (() -> ())?, replay: (() -> ())?, quit: () -> () }, waiting: string?)
	local s = Rules.STAGES[r.stage]
	local last = r.stage == #Rules.STAGES
	local said = Rules.STORY[s.id].last
	local sure = false
	only("modal", function(page: Page)
		local t = textSize()
		local p = panel(if short then math.min(Screen.vw * 0.94, 560) else math.min(Screen.vw * 0.94, px(330, 330)), if short then 3 else px(5, 4))
		local y = p.y
		local over = body(t * 1.05, GOLD)
		if r.best then
			local new = body(t * 1.05, MINT)
			Letters.put(p.box, p.x + p.w - Letters.width("New best score", "j10", new.size), y, "New best score", new)
		end
		y += Letters.put(p.box, p.x, y, `Stage {r.stage} clear`, over).h + p.gap
		p.y = y
		y += heading(p, s.name) + p.gap

		local g = px(92, 84)
		local facts = {
			{ "Score", Words.number(r.score) }, { "Time", Words.time(r.seconds) }, { "Best combo", if r.combo == 1 then "1 hit" else `{r.combo} hits` }, { "Damage taken", tostring(r.damage) }, { "Continues", tostring(r.continues) },
		}
		local fs = t * 1.12
		local ft = #facts * (fs * 1.35 + 1)
		local deep = math.max(g, ft)
		local fy = y + (deep - ft) / 2
		for _, l in facts do
			fy += fact(p.box, p.x + g + 20, fy, p.w - g - 20, l[1], l[2], fs, 0.1, DIM, CREAM)
		end
		local disc = Ui.rim(p.box, p.x, y + (deep - g) / 2, g, g, 4, if r.grade == "S" or r.grade == "A" then GOLD else LINE, WELL).fill
		local big = px(60, 56)
		local mark: Letters.Look = { face = "j25", size = big, line = 0.86, colour = GRADE[r.grade], w = g, side = 0 }
		local gy = (g - big * 0.86 - t * 1.15) / 2
		Letters.put(disc, 0, gy, r.grade, mark)
		local under = body(t, DIM)
		under.w, under.side = g, 0
		Letters.put(disc, 0, gy + big * 0.86, "Grade", under)
		y += deep + p.gap

		if Store.settings.talk then
			local pic = px(44, 28)
			local words: Letters.Look = { face = "j15", size = t * 1.12, line = 1.1, colour = CREAM, w = p.w - 4 - 6 - pic - 12 - 10 }
			local who = body(t * 0.92, DIM)
			local quote = `“{Words.line(said.say)}”`
			local qh = Letters.height(quote, words)
			local inner = math.max(pic, qh + who.size * 1.15)
			local q = Ui.box(p.box, p.x, y, p.w, inner + 12, WELL)
			Ui.box(q, 0, 0, 4, q.Size.Y.Offset, GOLD)
			Ui.pic(q, 10, 6 + (inner - pic) / 2, pic, pic, "p_" .. said.who)
			local qy = 6 + (inner - qh - who.size * 1.15) / 2
			Letters.put(q, 10 + pic + 12, qy, quote, words)
			Letters.put(q, 10 + pic + 12, qy + qh, Rules.PEOPLE[said.who].name, who)
			y += q.Size.Y.Offset + p.gap
		end

		local x = p.x
		local function line(id: string, label: string, act: () -> ())
			if short then
				local _, w = choice(page, p.box, x, y, 0, id, label, act)
				x += w
			else
				y += choice(page, p.box, p.x, y, p.w, id, label, act)
			end
		end
		if go.next then
			line("next", if last then "To the wedding" else `On to {Rules.STAGES[r.stage + 1].name}`, go.next)
		end
		if go.replay then
			line("replay", "Play it again", go.replay)
		end
		if waiting then
			-- it is the only thing he can press, so it takes two
			line("quit", if sure then "Press again to leave" else "Leave", function()
				if sure then
					go.quit()
				else
					sure = true
					Menus.refresh()
				end
			end)
		else
			line("quit", "Title", go.quit)
		end
		if short then
			y += math.max(34 * K, px(22, 19) * 1.48)
		end
		if waiting then
			local look = body(t, DIM)
			look.w = p.w
			y += Letters.put(p.box, p.x, y, waiting, look).h
		end
		p.done(y)
	end)
	deaf = os.clock() + 0.6
end

function Menus.ending(total: number, quit: () -> ())
	only("modal", function(page: Page)
		local t = textSize()
		local p = panel(if short then math.min(Screen.vw * 0.94, 560) else math.min(Screen.vw * 0.94, px(330, 330)), if short then 3 else px(5, 4))
		local y = p.y
		y += Letters.put(p.box, p.x, y, "Handsworth to Broad Street, one night", body(t * 1.05, GOLD)).h + p.gap
		p.y = y
		y += heading(p, "Tara-a-bit") + p.gap
		local say = body(t, DIM)
		say.w = p.w
		y += Letters.put(p.box, p.x, y, Words.END, say).h + p.gap
		if total > 0 then
			y += Letters.put(p.box, p.x, y, `Night’s total {Words.number(total)}`, body(t * 1.12, GOLD)).h + p.gap
		end
		local fine = body(t * 0.86, DIM)
		fine.w = p.w
		y += Letters.put(p.box, p.x, y, Words.THANKS, fine).h + p.gap
		y += choice(page, p.box, p.x, y, if short then 0 else p.w, "quit", "Back to the title", quit)
		p.done(y)
	end, quit)
end

-- ---------------------------------------------------------------- playing with friends
export type Room = { id: number, host: string, stage: number, difficulty: string, names: { string }, playing: boolean, mine: boolean, leads: boolean }
export type RoomActs = { open: () -> (), join: (id: number) -> (), leave: () -> (), start: (stage: number) -> (), back: () -> () }

local function middling(): Panel
	return panel(if short then math.min(Screen.vw * 0.94, 620) else math.min(Screen.vw * 0.94, px(340, 400)))
end

--- Who is playing in this server, and whether there is room for one more.
function Menus.rooms(list: { Room }, go: RoomActs)
	local function build(page: Page)
		local t = textSize()
		local p = middling()
		local y = p.y + heading(p, "Play with friends") + p.gap
		local say = body(t, DIM)
		say.w = p.w
		y += Letters.put(p.box, p.x, y, "Up to four people on one street. Everybody in this server can see these.", say).h + p.gap
		for i, r in list do
			if i > 5 then
				break
			end
			local id = r.id
			local about = `{r.host}, {#r.names} of 4`
			if #r.names >= 4 or r.playing then
				local s = px(22, 19)
				local h = math.max(34 * K, s * 1.48)
				Letters.put(p.box, p.x + s * 1.1, y + (h - s) / 2, about .. (if r.playing then `: on {Rules.STAGES[r.stage].name}` else ": full"), { face = "j15", size = s, line = 1, colour = hex("7d7390") })
				y += h
			else
				y += choice(page, p.box, p.x, y, p.w, `join {id}`, `Join {about}`, function()
					go.join(id)
				end)
			end
		end
		if #list == 0 then
			local look = body(t)
			look.w = p.w
			y += Letters.put(p.box, p.x, y, "Nobody has started a fight yet. Start one, and your friends can join it from this page.", look).h
		end
		y += p.gap
		y += choice(page, p.box, p.x, y, p.w, "open", "Start a fight", go.open)
		y += choice(page, p.box, p.x, y, p.w, "back", "Back", go.back)
		p.done(y)
	end
	local page = stack[1]
	if #stack == 1 and page.kind == "rooms" then
		-- the same page with different names on it
		page.build = build
		if page.moved then
			Menus.refresh()
		else
			-- he has not chosen anything yet, and if there is a friend to join that is what he came for
			deaf = os.clock() + 0.25
			draw()
		end
	else
		only("rooms", build, go.back)
	end
end

--- Inside one: who is here, and the host's choice of street.
function Menus.room(r: Room, go: RoomActs)
	local function build(page: Page)
		local t = textSize()
		local p = middling()
		local y = p.y + heading(p, if r.leads then "Your fight" else `{r.host}’s fight`) + p.gap
		local w = (p.w - 3 * 8) / 4
		local h = t * 3.9
		for i = 1, 4 do
			local who = r.names[i]
			local b = Ui.rim(p.box, p.x + (i - 1) * (w + 8), y, w, h, 3, if who then GOLD else LINE, WELL).fill
			local mark: Letters.Look = { face = "j25", size = t * 1.6, line = 1, colour = if who then GOLD else hex("5d4d70"), w = w, side = 0 }
			Letters.put(b, 0, t * 0.5, tostring(i), mark)
			local s = t
			local name = who or "Empty"
			while who and s > 9 and Letters.width(name, "j10", s) > w - 12 do
				s -= 1
			end
			local look = body(s, if who then CREAM else DIM)
			look.w, look.side = w, 0
			Letters.put(b, 0, h - t * 1.15 - s * 0.6, name, look)
		end
		y += h + p.gap
		local say = body(t, if r.leads then DIM else CREAM)
		say.w = p.w
		if r.leads then
			y += Letters.put(p.box, p.x, y, "Choose where, then start. More friends means more trouble.", say).h + p.gap
			y += choice(page, p.box, p.x, y, p.w, "start", `Start from {Rules.STAGES[1].name}`, function()
				go.start(1)
			end)
			y += choice(page, p.box, p.x, y, p.w, "stages", "Choose a stage", function()
				streets(go.start)
			end)
		else
			y += Letters.put(p.box, p.x, y, `Waiting for {r.host} to choose a stage. Leave this page open.`, say).h + p.gap
		end
		y += choice(page, p.box, p.x, y, p.w, "leave", "Leave", go.leave)
		p.done(y)
	end
	local page = stack[1]
	if page and page.room == r.id then
		page.build = build
		page.back = go.leave
		-- if he is choosing a street, change the page underneath and leave him to it
		if #stack == 1 then
			Menus.refresh()
		end
		return
	end
	only("modal", build, go.leave).room = r.id
end

--- Something to say, and one thing to press.
function Menus.notice(title: string, text: string, act: () -> ())
	only("modal", function(page: Page)
		local p = panel(math.min(Screen.vw * 0.92, px(300, 270)))
		local y = p.y + heading(p, title) + p.gap
		local look = body(textSize(), DIM)
		look.w = p.w
		y += Letters.put(p.box, p.x, y, text, look).h + p.gap
		y += choice(page, p.box, p.x, y, p.w, "ok", "OK", act)
		p.done(y)
	end, act)
end

return Menus
