--!strict
--[[
	Every menu. They work the same with a mouse, a finger, the keyboard or a pad: one thing is lit at a time, up and down
	move it, left and right change it, and the press that means yes is the same one that means Light in a fight.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Words = require(ReplicatedStorage:WaitForChild("Shared").Words)
local Audio = require(script.Parent.Audio)
local Portrait = require(script.Parent.Portrait)
local Store = require(script.Parent.Store)
local Ui = require(script.Parent.Ui)
local Rules: any = (require :: any)(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Main"))

local Menus = {}
--- A setting has changed.
Menus.onSetting = function(_: string) end
--- A street has been lit up in the list, and could be shown behind it.
Menus.onPeek = function(_: string) end

local hex = Color3.fromHex
local DIM = hex("8f86a0")
local LEVELS = { "easy", "normal", "hard" }
local GRADE = { S = "ffd24a", A = "7df0b0", B = "8fd8ff", C = "d8d0e8", D = "a89cb4" }

type Item = { box: GuiObject, row: number, col: number, act: (() -> ())?, lit: (on: boolean) -> (), turn: ((way: number) -> ())? }
type Page = { build: (page: Page) -> Frame, root: Frame?, items: { Item }, at: number, back: (() -> ())?, portraits: { Portrait.Portrait }, plain: boolean?, list: boolean?, room: number? }

local layer = Ui.layer("Menus", 10)
local veilLayer = Ui.layer("Veil", 9, true)
local veil: Frame = Ui.make("Frame", veilLayer, { BackgroundColor3 = hex("07060c"), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Visible = false })
local stack: { Page } = {}
local deaf = 0 -- until then, a press is left over from the fight and does not mean yes

local function top(): Page?
	return stack[#stack]
end
function Menus.open(): boolean
	return #stack > 0
end

local function focus(page: Page, n: number, quiet: boolean?)
	local item = page.items[n]
	if not item then
		return
	end
	local old = page.items[page.at]
	if page.at ~= n and old then
		old.lit(false)
	end
	if page.at ~= n and not quiet then
		Audio.play("move", { gain = 0.35, vary = 0.02 })
	end
	page.at = n
	item.lit(true)
end

local function wipe(page: Page)
	for _, p in page.portraits do
		p:destroy()
	end
	table.clear(page.portraits)
	table.clear(page.items)
	if page.root then
		page.root:Destroy()
		page.root = nil
	end
end
local function draw(still: boolean?)
	local page = top()
	veil.Visible = page ~= nil
	veil.BackgroundTransparency = if page and page.plain then 1 else 0.42
	if not page then
		return
	end
	wipe(page)
	local at = page.at
	page.at = 0
	local root = page.build(page)
	page.root = root
	if #page.items > 0 then
		focus(page, math.clamp(at, 1, #page.items), true)
	end
	if not still then
		local home = root.Position
		root.Position = home + UDim2.fromOffset(0, 22)
		TweenService:Create(root, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { Position = home }):Play()
	end
end
local function push(build: (page: Page) -> Frame, back: (() -> ())?, plain: boolean?)
	local was = top()
	if was then
		wipe(was)
	end
	table.insert(stack, { build = build, root = nil, items = {}, at = 1, back = back, portraits = {}, plain = plain })
	draw()
end
function Menus.close()
	for _, p in stack do
		wipe(p)
	end
	table.clear(stack)
	draw()
end
local function only(build: (page: Page) -> Frame, back: (() -> ())?, plain: boolean?)
	for _, p in stack do
		wipe(p)
	end
	table.clear(stack)
	push(build, back, plain)
end
--- One step back, or out of the menu if that was the first page.
function Menus.back()
	local page = top()
	if not page then
		return
	end
	if #stack > 1 then
		Audio.play("move", { gain = 0.5, rate = 0.8, vary = 0 })
		wipe(page)
		table.remove(stack)
		draw()
	elseif page.back then
		page.back()
	end
end
--- Something on this page has changed underneath it.
function Menus.refresh()
	draw(true)
end

-- ---------------------------------------------------------------- moving about
function Menus.nav(way: string): boolean
	local page = top()
	if not page then
		return false
	end
	if way == "back" or way == "pause" then
		Menus.back()
		return true
	end
	local item = page.items[page.at]
	if not item then
		return true
	end
	if way == "ok" then
		if item.act and os.clock() >= deaf then
			Audio.play("ok", { gain = 0.6, vary = 0 })
			item.act()
		end
		return true
	end
	local sideways = way == "left" or way == "right"
	local dir = if way == "down" or way == "right" then 1 else -1
	if sideways and item.turn then
		item.turn(dir)
		return true
	end
	-- the nearest thing in the next row, or along this one
	local best, near = nil :: number?, math.huge
	for n, o in page.items do
		if n == page.at then
			continue
		end
		local d: number
		if sideways then
			d = (o.col - item.col) * dir
			if d <= 0 then
				continue
			end
			d += math.abs(o.row - item.row) * 3
		else
			d = (o.row - item.row) * dir
			if d <= 0 then
				continue
			end
			d = d * 10 + math.abs(o.col - item.col)
		end
		if d < near then
			near, best = d, n
		end
	end
	if not best and not sideways then
		-- round to the other end
		for n, o in page.items do
			local d = (o.row - item.row) * dir * 10 + math.abs(o.col - item.col)
			if n ~= page.at and d < near then
				near, best = d, n
			end
		end
	end
	if best then
		focus(page, best)
	end
	return true
end

-- ---------------------------------------------------------------- what pages are made of
local function add(page: Page, item: Item, hit: GuiObject)
	table.insert(page.items, item)
	local n = #page.items
	hit.MouseEnter:Connect(function()
		if page.items[n] == item and top() == page and Words.device == "keys" then
			focus(page, n)
		end
	end)
	if hit:IsA("GuiButton") and item.act then
		hit.Activated:Connect(function()
			if top() == page and page.items[n] == item and os.clock() >= deaf then
				focus(page, n, true)
				Audio.play("ok", { gain = 0.6, vary = 0 })
				local act = item.act
				if act then
					act()
				end
			end
		end)
	end
end

local function button(page: Page, parent: Instance, x: number, y: number, w: number, h: number, label: string, row: number, col: number, act: () -> (), size: number?, middle: boolean?): TextButton
	local b: TextButton = Ui.make("TextButton", parent, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.1, BorderSizePixel = 0, AutoButtonColor = false, Text = "" })
	local line = Ui.frame(b, 0, 0, 5, h, Ui.EDGE)
	local say = Ui.text(b, if middle then 0 else 22, 0, if middle then w else w - 30, h - 2, label, size or 29, Ui.CREAM, if middle then 0 else -1, Ui.HEAD)
	add(page, {
		box = b, row = row, col = col, act = act,
		lit = function(on: boolean)
			b.BackgroundColor3 = if on then Ui.GOLD else Ui.PANEL
			b.BackgroundTransparency = if on then 0 else 0.1
			say.TextColor3 = if on then Ui.INK else Ui.CREAM
			line.BackgroundColor3 = if on then Ui.CREAM else Ui.EDGE
		end,
	}, b)
	return b
end

--- A panel in the middle of the screen with a heading.
local function panel(w: number, h: number, title: string, colour: Color3?): Frame
	local p = Ui.frame(layer, 0, 0, w, h, Ui.INK, 0.06)
	p.AnchorPoint = Vector2.new(0.5, 0.5)
	p.Position = UDim2.fromScale(0.5, 0.52)
	Ui.border(p, 3, Ui.EDGE)
	local bar = Ui.frame(p, 0, 0, w, 6, colour or Ui.GOLD)
	bar.Name = "Bar"
	Ui.text(p, 34, 20, w - 68, 56, title, 46, colour or Ui.CREAM, -1, Ui.HEAD)
	return p
end

local function row(page: Page, parent: Instance, y: number, w: number, label: string, n: number, turn: (way: number) -> (), act: (() -> ())?): (TextButton, Frame)
	local b: TextButton = Ui.make("TextButton", parent, { Position = UDim2.fromOffset(34, y), Size = UDim2.fromOffset(w, 44), BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "" })
	local say = Ui.text(b, 14, 0, w * 0.5, 42, label, 25, Ui.CREAM, -1, Ui.BODY)
	local line = Ui.frame(b, 0, 0, 4, 44, Ui.GOLD)
	line.Visible = false
	local hold = Ui.frame(b, 0, 0, 10, 44)
	add(page, {
		box = b, row = n, col = 1, turn = turn, act = act,
		lit = function(on: boolean)
			b.BackgroundTransparency = if on then 0 else 1
			b.BackgroundColor3 = hex("2c2440")
			line.Visible = on
			say.TextColor3 = if on then Ui.GOLD else Ui.CREAM
		end,
	}, b)
	return b, hold
end

local function switch(page: Page, parent: Instance, y: number, w: number, label: string, n: number, key: string)
	local track: Frame, knob: Frame
	local function paint()
		local on = (Store.settings :: any)[key]
		track.BackgroundColor3 = if on then Ui.MINT else hex("3a3148")
		knob.Position = UDim2.fromOffset(if on then 37 else 4, 4)
		knob.BackgroundColor3 = if on then Ui.CREAM else DIM
	end
	local function flip()
		Store.set(key, not (Store.settings :: any)[key])
		paint()
		Menus.onSetting(key)
	end
	local b = row(page, parent, y, w, label, n, flip, flip)
	track = Ui.frame(b, w - 84, 8, 66, 28, hex("3a3148"))
	knob = Ui.frame(track, 4, 4, 25, 20, Ui.CREAM)
	paint()
end

local function slider(page: Page, parent: Instance, y: number, w: number, label: string, n: number, key: string)
	local bits: { TextButton } = {}
	local function paint()
		local v = (Store.settings :: any)[key]
		for i, b in bits do
			b.BackgroundColor3 = if v >= i / 10 - 0.01 then Ui.GOLD else hex("3a3148")
		end
	end
	local function set(v: number)
		Store.set(key, math.clamp(math.round(v * 10) / 10, 0, 1))
		paint()
		Menus.onSetting(key)
		Audio.play("move", { gain = 0.5, vary = 0 })
	end
	local b = row(page, parent, y, w, label, n, function(way: number)
		set((Store.settings :: any)[key] + way * 0.1)
	end, nil)
	for i = 1, 10 do
		local seg: TextButton = Ui.make("TextButton", b, { Position = UDim2.fromOffset(w - 18 - (11 - i) * 21, 10), Size = UDim2.fromOffset(17, 24), BackgroundColor3 = Ui.GOLD, BorderSizePixel = 0, AutoButtonColor = false, Text = "" })
		seg.Activated:Connect(function()
			-- the first one again means off
			set(if i == 1 and (Store.settings :: any)[key] <= 0.11 then 0 else i / 10)
		end)
		bits[i] = seg
	end
	paint()
end

--- A few things side by side, one of them chosen.
local function choice(page: Page, parent: Instance, y: number, w: number, label: string, n: number, names: { string }, get: () -> number, set: (i: number) -> ())
	local cells: { TextButton } = {}
	local cw = 104
	local function paint()
		for i, c in cells do
			local on = i == get()
			c.BackgroundColor3 = if on then Ui.CREAM else hex("2a2338")
			c.TextColor3 = if on then Ui.INK else Ui.SOFT
		end
	end
	local function pick(i: number)
		if i >= 1 and i <= #names then
			set(i)
			paint()
			Audio.play("move", { gain = 0.5, vary = 0 })
		end
	end
	local b = row(page, parent, y, w, label, n, function(way: number)
		pick(get() + way)
	end, nil)
	for i, name in names do
		local c: TextButton = Ui.make("TextButton", b, { Position = UDim2.fromOffset(w - 12 - (#names - i + 1) * (cw + 5), 4), Size = UDim2.fromOffset(cw, 36), BorderSizePixel = 0, AutoButtonColor = false, Text = name, TextSize = 21, FontFace = Ui.BOLD, BackgroundColor3 = Ui.PANEL, TextColor3 = Ui.SOFT })
		c.Activated:Connect(function()
			pick(i)
		end)
		cells[i] = c
	end
	paint()
end
local function difficulty(page: Page, parent: Instance, y: number, w: number, n: number)
	local names = {}
	for i, d in LEVELS do
		names[i] = Rules.DIFFICULTY[d].name
	end
	choice(page, parent, y, w, "Difficulty", n, names, function(): number
		return table.find(LEVELS, Store.settings.difficulty) or 2
	end, function(i: number)
		Store.set("difficulty", LEVELS[i])
		Menus.onSetting("difficulty")
	end)
end

-- ---------------------------------------------------------------- the pages
local function how()
	push(function(page: Page): Frame
		local p = panel(1020, 560, "How to play")
		local list = Words.CONTROLS[Words.device]
		for i, c in list do
			local y = 92 + (i - 1) * 46
			local key = Ui.frame(p, 34, y, 158, 36, hex("2a2338"))
			Ui.border(key, 2, Ui.EDGE)
			Ui.text(key, 0, 0, 158, 34, c[1], 20, Ui.GOLD, 0, Ui.BOLD)
			Ui.text(p, 208, y, 330, 36, c[2], 21, Ui.CREAM, -1, Ui.BODY)
		end
		for i, t in Words.TIPS do
			local y = 92 + (i - 1) * 92
			Ui.text(p, 580, y, 410, 28, t[1], 24, Ui.GOLD, -1, Ui.BOLD)
			local say = Ui.text(p, 580, y + 28, 410, 56, t[2], 20, Ui.SOFT, -1, Ui.BODY)
			say.TextWrapped = true
			say.TextYAlignment = Enum.TextYAlignment.Top
		end
		button(page, p, 820, 486, 166, 50, "Back", 1, 1, Menus.back, 27, true)
		return p
	end)
end

local function options()
	push(function(page: Page): Frame
		local p = panel(660, 540, "Options")
		switch(page, p, 84, 592, "Mute everything", 1, "mute")
		slider(page, p, 132, 592, "Music", 2, "music")
		slider(page, p, 180, 592, "Effects", 3, "sfx")
		switch(page, p, 228, 592, "Dialogue", 4, "talk")
		switch(page, p, 276, 592, "Reduce shaking", 5, "reduceShake")
		switch(page, p, 324, 592, "Reduce flashing", 6, "reduceFlash")
		difficulty(page, p, 372, 592, 7)
		button(page, p, 460, 464, 166, 50, "Back", 8, 1, Menus.back, 27, true)
		return p
	end)
end

--- The six streets down the side, with the one that is lit up showing behind.
local function streets(pick: (i: number) -> (), title: string, go: string)
	local chosen = 1
	push(function(page: Page): Frame
		local p = Ui.frame(layer, 0, 0, 512, 622, Ui.INK, 0.06)
		p.AnchorPoint = Vector2.new(0, 0.5)
		p.Position = UDim2.new(0, 54, 0.5, 18)
		Ui.border(p, 3, Ui.EDGE)
		Ui.frame(p, 0, 0, 512, 6, Ui.GOLD)
		Ui.text(p, 28, 14, 440, 54, title, 42, Ui.CREAM, -1, Ui.HEAD)
		for i, s in Rules.STAGES do
			local y = 74 + (i - 1) * 68
			local b: TextButton = Ui.make("TextButton", p, { Position = UDim2.fromOffset(20, y), Size = UDim2.fromOffset(472, 62), BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.1, BorderSizePixel = 0, AutoButtonColor = false, Text = "" })
			local num = Ui.text(b, 0, 0, 58, 60, tostring(i), 40, DIM, 0, Ui.HEAD)
			local name = Ui.text(b, 62, 5, 330, 32, s.name, 27, Ui.CREAM, -1, Ui.HEAD)
			local when = Ui.text(b, 62, 34, 330, 22, s.time, 18, DIM, -1, Ui.BODY)
			local best = Store.data.best[s.id]
			local mark = Ui.text(b, 396, 0, 62, 60, if best then best.grade else "", 42, hex(GRADE[if best then best.grade else "D"]), 0, Ui.HEAD)
			add(page, {
				box = b, row = i, col = 1,
				act = function()
					chosen = i
					pick(i)
				end,
				lit = function(on: boolean)
					b.BackgroundColor3 = if on then Ui.GOLD else Ui.PANEL
					b.BackgroundTransparency = if on then 0 else 0.1
					name.TextColor3 = if on then Ui.INK else Ui.CREAM
					when.TextColor3 = if on then hex("4a3a20") else DIM
					num.TextColor3 = if on then Ui.INK else DIM
					mark.TextColor3 = if on then Ui.INK else hex(GRADE[if best then best.grade else "D"])
					if on and chosen ~= i then
						chosen = i
						Menus.onPeek(s.id)
					end
				end,
			}, b)
		end
		-- the difficulty goes with the choice, so it sits under it
		local foot = Ui.frame(p, -14, 484, 512, 50)
		difficulty(page, foot, 0, 472, 7)
		button(page, p, 20, 552, 166, 50, "Back", 8, 1, Menus.back, 27, true)
		local hint = Ui.text(p, 200, 552, 292, 50, if Words.device == "touch" then "Tap a street to " .. go else go:sub(1, 1):upper() .. go:sub(2) .. " with " .. (if Words.device == "pad" then "A" else "Enter"), 19, DIM, 1, Ui.BODY)
		hint.Name = "Hint"
		return p
	end, nil, true)
	Menus.onPeek(Rules.STAGES[1].id)
end

export type TitleActs = { start: () -> (), stage: (i: number) -> (), friends: () -> () }
function Menus.title(go: TitleActs)
	only(function(page: Page): Frame
		local p: Frame = Ui.make("Frame", layer, { BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) })
		-- the street is dimmed behind the words and left alone behind him
		local dark = Ui.frame(p, -400, -200, 1060, Ui.size.Y + 400, hex("07060c"), 0)
		Ui.make("UIGradient", dark, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(0.6, 0.3), NumberSequenceKeypoint.new(1, 1) }) })
		local y = math.floor(Ui.size.Y / 2 - 262)
		local big = Ui.text(p, 76, y, 640, 128, "Broad", 138, Ui.CREAM, -1, Ui.HEAD)
		Ui.outline(big, 5)
		local two = Ui.text(p, 76, y + 112, 640, 128, "Street", 138, Ui.GOLD, -1, Ui.HEAD)
		Ui.outline(two, 5)
		local under = Ui.text(p, 82, y + 244, 560, 30, "Birmingham. One night. One suit.", 26, Ui.SOFT, -1, Ui.BODY)
		Ui.outline(under, 2)
		local list: { { any } } = {
			{ if Store.data.finished then "Play again" else "Start", go.start },
			{ "Choose a street", function()
				streets(go.stage, "Choose a street", "play it")
			end },
			{ "Play with friends", go.friends },
			{ "How to play", how },
			{ "Options", options },
		}
		for i, l in list do
			button(page, p, 78, y + 292 + (i - 1) * 51, 330, 46, l[1], i, 1, l[2], 27)
		end
		return p
	end, nil, true)
end

export type PauseActs = { resume: () -> (), restart: (() -> ())?, quit: () -> () }
function Menus.pause(go: PauseActs)
	only(function(page: Page): Frame
		local p = panel(460, if go.restart then 420 else 360, "Paused")
		local y, n = 92, 1
		local function line(label: string, act: () -> ())
			button(page, p, 34, y, 392, 54, label, n, 1, act)
			y += 62
			n += 1
		end
		line("Carry on", go.resume)
		if go.restart then
			line("Restart this street", go.restart)
		end
		line("How to play", how)
		line("Options", options)
		line(if go.restart then "Quit to the title" else "Leave the others to it", go.quit)
		return p
	end, go.resume)
end

function Menus.down(go: { again: () -> (), restart: () -> (), quit: () -> () })
	only(function(page: Page): Frame
		local p = panel(560, 380, "Knocked down", Ui.CRIMSON)
		local say = Ui.text(p, 34, 84, 492, 64, "Get up and the fight carries on from here. It costs some score.", 24, Ui.SOFT, -1, Ui.BODY)
		say.TextWrapped = true
		say.TextYAlignment = Enum.TextYAlignment.Top
		button(page, p, 34, 166, 492, 56, "Get up", 1, 1, go.again)
		button(page, p, 34, 232, 492, 56, "Restart this street", 2, 1, go.restart)
		button(page, p, 34, 298, 492, 56, "Quit to the title", 3, 1, go.quit)
		return p
	end)
	deaf = os.clock() + 0.7
end

export type Result = { stage: number, grade: string, score: number, seconds: number, combo: number, damage: number, continues: number, best: boolean }
function Menus.results(r: Result, go: { next: (() -> ())?, replay: (() -> ())?, quit: () -> () }, waiting: string?)
	local s = Rules.STAGES[r.stage]
	local last = r.stage == #Rules.STAGES
	local said = Rules.STORY[s.id].last
	local first = true
	only(function(page: Page): Frame
		local p = panel(980, 560, s.name)
		Ui.text(p, 34, 76, 500, 28, `Stage {r.stage} clear`, 24, Ui.GOLD, -1, Ui.BOLD)
		if r.best then
			local tag = Ui.frame(p, 790, 34, 156, 36, Ui.GOLD)
			Ui.text(tag, 0, 0, 156, 34, "New best", 24, Ui.INK, 0, Ui.BOLD)
		end
		local disc = Ui.frame(p, 34, 122, 206, 206, hex("1f1a2c"))
		Ui.border(disc, 4, hex(GRADE[r.grade]))
		local letter = Ui.text(disc, 0, -6, 206, 170, r.grade, 168, hex(GRADE[r.grade]), 0, Ui.HEAD)
		Ui.text(disc, 0, 164, 206, 32, "Grade", 23, Ui.SOFT, 0, Ui.BODY)
		if first then
			first = false
			local grow = letter:FindFirstChildOfClass("UIScale") :: UIScale
			local home = grow.Scale
			grow.Scale = home * 2.2
			letter.AnchorPoint = Vector2.new(0.5, 0.5)
			letter.Position = UDim2.fromOffset(103, 79)
			TweenService:Create(grow, TweenInfo.new(0.34, Enum.EasingStyle.Back), { Scale = home }):Play()
		end
		for i, l in {
			{ "Score", Words.number(r.score) }, { "Time", Words.time(r.seconds) }, { "Best combo", if r.combo == 1 then "1 hit" else `{r.combo} hits` }, { "Damage taken", tostring(r.damage) }, { "Times knocked down", tostring(r.continues) },
		} do
			local y = 122 + (i - 1) * 41
			Ui.text(p, 272, y, 240, 38, l[1], 24, Ui.SOFT, -1, Ui.BODY)
			Ui.text(p, 452, y, 160, 38, l[2], 27, Ui.CREAM, 1, Ui.BOLD)
			Ui.frame(p, 272, y + 39, 340, 1, Ui.EDGE, 0.4)
		end
		local y, n = 122, 1
		local function line(label: string, act: () -> ()): TextButton
			local b = button(page, p, 650, y, 296, 58, label, n, 1, act, 26)
			y += 68
			n += 1
			return b
		end
		if go.next then
			line(if last then "To the wedding" else `On to {Rules.STAGES[r.stage + 1].name}`, go.next)
		end
		if go.replay then
			line("Play it again", go.replay)
		end
		if not waiting then
			line("Title", go.quit)
		else
			-- it is the only thing he can press, so it takes two
			local sure = false
			local b: TextButton
			b = line("Leave", function()
				if sure then
					go.quit()
				else
					sure = true
					(b:FindFirstChildOfClass("TextLabel") :: TextLabel).Text = "Press again to leave"
				end
			end)
			local w = Ui.text(p, 650, y + 2, 296, 60, waiting, 21, Ui.SOFT, 0, Ui.BODY)
			w.TextWrapped = true
		end
		if Store.settings.talk then
			local c = hex(Rules.PEOPLE[said.who].colour)
			local quote = Ui.frame(p, 34, 360, 912, 166, hex("171325"))
			Ui.frame(quote, 0, 0, 6, 166, c)
			local frame = Ui.frame(quote, 26, 18, 130, 130, hex("281f34"))
			local pic = Portrait.new(frame, 0, 0, 130, 130, "face")
			pic:show(said.who, nil, 1)
			table.insert(page.portraits, pic)
			Ui.text(quote, 184, 24, 600, 32, Rules.PEOPLE[said.who].name, 25, c, -1, Ui.BOLD)
			local words = Ui.text(quote, 184, 58, 700, 84, `“{Words.line(said.say)}”`, 31, Ui.CREAM, -1, Ui.BODY)
			words.TextWrapped = true
			words.TextYAlignment = Enum.TextYAlignment.Top
		end
		return p
	end)
	deaf = os.clock() + 0.7
end

function Menus.ending(total: number, quit: () -> ())
	only(function(page: Page): Frame
		local p = panel(860, 500, "Tara-a-bit")
		Ui.text(p, 34, 78, 700, 28, "Handsworth to Broad Street, one night", 23, Ui.GOLD, -1, Ui.BOLD)
		local say = Ui.text(p, 34, 120, 792, 110, Words.END, 25, Ui.CREAM, -1, Ui.BODY)
		say.TextWrapped = true
		say.TextYAlignment = Enum.TextYAlignment.Top
		if total > 0 then
			Ui.text(p, 34, 236, 792, 40, `The night’s total: {Words.number(total)}`, 31, Ui.GOLD, -1, Ui.HEAD)
		end
		local fine = Ui.text(p, 34, 292, 792, 96, Words.THANKS, 19, DIM, -1, Ui.BODY)
		fine.TextWrapped = true
		fine.TextYAlignment = Enum.TextYAlignment.Top
		button(page, p, 530, 412, 296, 56, "Back to the title", 1, 1, quit, 27, true)
		return p
	end, quit)
end

-- ---------------------------------------------------------------- playing with friends
export type Room = { id: number, host: string, stage: number, difficulty: string, names: { string }, playing: boolean, mine: boolean, leads: boolean }
export type RoomActs = { open: () -> (), join: (id: number) -> (), leave: () -> (), start: (stage: number) -> (), back: () -> () }

--- Who is playing in this server, and whether there is room for one more.
function Menus.rooms(list: { Room }, go: RoomActs)
	local function build(page: Page): Frame
		local p = panel(760, 540, "Play with friends")
		Ui.text(p, 34, 78, 690, 28, "Up to four people on one street. Everybody in this server can see these.", 21, Ui.SOFT, -1, Ui.BODY)
		local y, n = 122, 1
		for _, r in list do
			if n > 5 then
				break
			end
			local full = #r.names >= 4
			local id = r.id
			local say = `{r.host}, {#r.names} of 4` .. (if r.playing then `: fighting on {Rules.STAGES[r.stage].name}` else ": getting ready")
			if full or r.playing then
				local b = Ui.frame(p, 34, y, 692, 54, Ui.PANEL, 0.3)
				Ui.text(b, 22, 0, 640, 52, say, 24, DIM, -1, Ui.BODY)
			else
				button(page, p, 34, y, 692, 54, `Join {say}`, n, 1, function()
					go.join(id)
				end, 25)
			end
			y += 60
			n += 1
		end
		if #list == 0 then
			Ui.text(p, 34, 130, 690, 60, "Nobody has started a fight yet. Start one, and your friends can join it from this page.", 24, Ui.CREAM, -1, Ui.BODY).TextWrapped = true
		end
		button(page, p, 34, 460, 340, 54, "Start a fight", 8, 1, go.open, 27)
		button(page, p, 560, 460, 166, 54, "Back", 8, 2, go.back, 27, true)
		return p
	end
	local page = stack[1] :: any
	if #stack == 1 and page.list then
		-- the same page with different names on it
		page.build = build
		draw(true)
	else
		only(build, go.back)
		page = stack[1]
		page.list = true
	end
end

--- Inside one: who is here, and the host's choice of street.
function Menus.room(r: Room, go: RoomActs)
	local again = #stack == 1 and (stack[1] :: any).room == r.id
	local at = if again then stack[1].at else 1
	local function build(page: Page): Frame
		local p = panel(760, 500, if r.leads then "Your fight" else `{r.host}’s fight`)
		for i = 1, 4 do
			local who = r.names[i]
			local x = 34 + (i - 1) * 176
			local b = Ui.frame(p, x, 92, 164, 118, if who then hex("2a2338") else Ui.PANEL, if who then 0 else 0.5)
			Ui.border(b, 2, if who then Ui.GOLD else Ui.EDGE)
			Ui.text(b, 8, 16, 148, 44, if who then tostring(i) else "", 40, Ui.GOLD, 0, Ui.HEAD)
			local nameText = Ui.text(b, 8, 66, 148, 38, who or "Empty", 21, if who then Ui.CREAM else DIM, 0, Ui.BODY)
			nameText.TextTruncate = Enum.TextTruncate.AtEnd
		end
		if r.leads then
			local names = {}
			for i, s in Rules.STAGES do
				names[i] = s.name
			end
			Ui.text(p, 34, 228, 690, 28, "Choose where, then start. More friends means more trouble.", 21, Ui.SOFT, -1, Ui.BODY)
			button(page, p, 34, 270, 692, 58, "Start from Handsworth Park", 1, 1, function()
				go.start(1)
			end, 27)
			button(page, p, 34, 336, 692, 58, "Choose a street", 2, 1, function()
				streets(go.start, "Choose a street", "start there")
			end, 27)
		else
			local say = Ui.text(p, 34, 250, 692, 80, `Waiting for {r.host} to choose a street. Leave this page open.`, 27, Ui.CREAM, 0, Ui.BODY)
			say.TextWrapped = true
		end
		button(page, p, 560, 418, 166, 54, "Leave", 3, 1, go.leave, 27, true)
		return p
	end
	if #stack > 1 and (stack[1] :: any).room == r.id then
		-- he is choosing a street: change the page underneath, and leave him to it
		stack[1].build = build
		return
	end
	only(build, go.leave)
	local page = stack[1] :: any
	page.room = r.id
	if again then
		focus(stack[1], at, true)
	end
end

--- Something to say, and one thing to press.
function Menus.notice(title: string, text: string, act: () -> ())
	only(function(page: Page): Frame
		local p = panel(620, 280, title)
		local say = Ui.text(p, 34, 86, 552, 90, text, 25, Ui.CREAM, -1, Ui.BODY)
		say.TextWrapped = true
		say.TextYAlignment = Enum.TextYAlignment.Top
		button(page, p, 370, 200, 216, 54, "OK", 1, 1, act, 27, true)
		return p
	end, act)
end

--- He has put one thing down and picked up another, so the names of the buttons are out of date.
function Menus.device()
	local page = top()
	if page then
		draw(true)
	end
end
-- the title measures the screen, so it has to be laid out again when that changes
Ui.onSize(function()
	if #stack > 0 then
		draw(true)
	end
end)

return Menus
