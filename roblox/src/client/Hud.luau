--!strict
-- The gauges, the combo counter, the name cards and the hints. It reads the game and never changes it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Words = require(Shared.Words)
local Portrait = require(script.Parent.Portrait)
local Ui = require(script.Parent.Ui)
local Rules: any = (require :: any)(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Main"))

local Hud = {}
Hud.calm = false
Hud.goOn = false

local hex = Color3.fromHex
local INK, CREAM, GOLD, CRIMSON, MINT, SOFT = Ui.INK, Ui.CREAM, Ui.GOLD, Ui.CRIMSON, Ui.MINT, Ui.SOFT
local RANK = { hex("b8b4c8"), hex("8fd8ff"), hex("7df0b0"), hex("ffc640"), hex("ff5a6a") }
local SUIT = { CREAM, hex("ffd0a0"), hex("ffa060"), hex("ff6a50") }

-- ---------------------------------------------------------------- the pieces
type Bar = { box: Frame, lag: Frame, fill: Frame, w: number, v: number, l: number, c: Color3? }
local function bar(parent: Instance, x: number, y: number, w: number, h: number): Bar
	local box = Ui.frame(parent, x - 3, y - 3, w + 6, h + 6, INK)
	local back = Ui.frame(box, 3, 3, w, h, hex("2a2436"))
	back.ClipsDescendants = true
	local lag = Ui.frame(back, 0, 0, w, h, hex("fff0e0"))
	local fill = Ui.frame(back, 0, 0, w, h, CREAM)
	Ui.make("UIGradient", fill, { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.5, hex("e4e0ec")), ColorSequenceKeypoint.new(1, hex("a8a2b8")) }) })
	return { box = box, lag = lag, fill = fill, w = w, v = -1, l = -1, c = nil }
end
local function fill(b: Bar, v: number, l: number, c: Color3)
	v, l = math.clamp(v, 0, 1), math.clamp(l, 0, 1)
	if math.abs(v - b.v) > 0.0005 then
		b.v = v
		b.fill.Size = UDim2.new(v, 0, 1, 0)
	end
	if math.abs(l - b.l) > 0.0005 then
		b.l = l
		b.lag.Size = UDim2.new(l, 0, 1, 0)
	end
	if b.c ~= c then
		b.c = c
		b.fill.BackgroundColor3 = c
	end
end
-- writing to the screen costs more than comparing, and most of this is the same as it was last frame
local said: { [Instance]: string } = {}
local function write(label: TextLabel, s: string)
	if said[label] ~= s then
		said[label] = s
		label.Text = s
	end
end
local function show(o: GuiObject, on: boolean)
	if o.Visible ~= on then
		o.Visible = on
	end
end

local whole = Ui.layer("Letterbox", 5, true)
local root = Ui.layer("Hud", 3)
root.Visible = false
whole.Visible = false
local top: Frame = Ui.make("Frame", whole, { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0) })
local low: Frame = Ui.make("Frame", whole, { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1) })

-- the hero's corner
local left = Ui.frame(root, 14, 10, 470, 190)
local face = Ui.frame(left, 0, 0, 96, 96, INK)
local faceIn = Ui.frame(face, 4, 4, 88, 88, hex("281f34"))
local faceEdge = Ui.border(faceIn, 3, Ui.EDGE)
local portrait = Portrait.new(faceIn, 0, 0, 88, 88, "face")
local badge = Ui.frame(left, 0, 96, 96, 34, INK, 0.14)
local badgeText = Ui.text(badge, 0, 1, 96, 18, "", 16, CREAM, 0, Ui.BOLD)
local pips: { Frame } = {}
for i = 1, 3 do
	pips[i] = Ui.frame(badge, 23 + (i - 1) * 18, 21, 13, 7, hex("4a4256"))
end
local BAR = 338
local name = Ui.text(left, 110, -6, 200, 36, "Ellis", 30, CREAM, -1, Ui.HEAD)
Ui.outline(name)
local score = Ui.text(left, 110, -6, BAR, 36, "000000", 28, hex("d8d0e8"), 1, Ui.HEAD)
Ui.outline(score)
local hp = bar(left, 111, 33, BAR - 2, 19)
local focus = bar(left, 111, 61, BAR - 2, 11)
for i = 1, 3 do
	Ui.frame(focus.box, 3 + math.floor((BAR - 2) * i / 4), 3, 2, 11, INK, 0.3)
end
local focusText = Ui.text(left, 110, 76, BAR, 22, "Focus", 18, hex("b0a8bc"), 0, Ui.BOLD)
Ui.outline(focusText, 1.6)
local ammo = Ui.text(left, 110, 98, 260, 26, "", 22, CREAM, -1, Ui.BOLD)
Ui.outline(ammo)
local rounds: { Frame } = {}
for i = 1, 24 do
	rounds[i] = Ui.frame(left, 152 + (i - 1) * 9, 103, 5, 16, if i <= Rules.HERO.clip then hex("e8b850") else hex("b8c4d8"))
	rounds[i].Visible = false
end
-- friends
type Friend = { box: Frame, name: TextLabel, hp: Bar }
local friends: { Friend } = {}
for i = 1, 3 do
	local box = Ui.frame(left, 0, 140 + (i - 1) * 34, 230, 30)
	local label = Ui.text(box, 0, -2, 220, 20, "", 17, CREAM, -1, Ui.BOLD)
	Ui.outline(label, 1.6)
	friends[i] = { box = box, name = label, hp = bar(box, 3, 20, 180, 7) }
	box.Visible = false
end

-- and their names, over their heads
local tags: { TextLabel } = {}
for i = 1, 4 do
	local t = Ui.text(root, 0, 0, 300, 28, "", 21, CREAM, 0, Ui.BOLD)
	t.AnchorPoint = Vector2.new(0.5, 1)
	t.Visible = false
	t.ZIndex = 0
	Ui.outline(t, 2)
	tags[i] = t
end

-- whoever he is hitting, and the boss
local right = Ui.frame(root, 0, 10, 500, 120)
right.AnchorPoint = Vector2.new(1, 0)
local foeName = Ui.text(right, 200, -6, 300, 34, "", 26, CREAM, 1, Ui.HEAD)
Ui.outline(foeName)
local foeBar = bar(right, 234, 32, 263, 13)
local bossBox = Ui.frame(right, 0, 0, 500, 120)
local bossFace = Ui.frame(bossBox, 404, 0, 96, 96, INK)
local bossIn = Ui.frame(bossFace, 4, 4, 88, 88, hex("3a1824"))
local bossEdge = Ui.border(bossIn, 3, hex("7a3040"))
local bossPic = Portrait.new(bossIn, 0, 0, 88, 88, "face")
local bossName = Ui.text(bossBox, 60, -6, 332, 36, "", 30, CREAM, 1, Ui.HEAD)
Ui.outline(bossName)
local BOSS = 384
local bossBar = bar(bossBox, 7, 33, BOSS, 19)
local notches: { Frame } = {}
for i = 1, 2 do
	notches[i] = Ui.frame(bossBar.box, 0, 3, 3, 19, INK, 0.1)
end
local posture = bar(bossBox, 7, 60, BOSS, 5)
local bossTag = Ui.text(bossBox, 60, 70, 332, 24, "", 19, SOFT, 1, Ui.BOLD)
Ui.outline(bossTag, 1.8)

-- the combo
local combo = Ui.frame(root, 0, 150, 330, 190)
combo.AnchorPoint = Vector2.new(1, 0)
local comboN = Ui.text(combo, 0, -14, 262, 84, "", 78, CREAM, 1, Ui.HEAD)
Ui.outline(comboN, 4)
local comboGrow: UIScale = Ui.make("UIScale", comboN, { Scale = 1 })
comboN.AnchorPoint = Vector2.new(1, 0)
comboN.Position = UDim2.fromOffset(262, -14)
local hits = Ui.text(combo, 266, 24, 60, 32, "hits", 27, CREAM, -1, Ui.HEAD)
Ui.outline(hits)
local window = Ui.frame(combo, 186, 70, 140, 8, INK, 0.2)
local windowIn: Frame = Ui.make("Frame", window, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundColor3 = CREAM, BorderSizePixel = 0 })
local rank = Ui.text(combo, 0, 80, 326, 48, "", 42, CREAM, 1, Ui.HEAD)
Ui.outline(rank, 3)
local rankGrow: UIScale = Ui.make("UIScale", rank, { Scale = 1 })
rank.AnchorPoint = Vector2.new(1, 0)
rank.Position = UDim2.fromOffset(326, 80)
local art = Ui.text(combo, 0, 128, 326, 24, "", 20, SOFT, 1, Ui.BOLD)
Ui.outline(art, 1.8)
local tag = Ui.text(combo, 0, 150, 326, 28, "", 24, CREAM, 1, Ui.BOLD)
Ui.outline(tag, 2)

-- go on, and the hint
local go = Ui.text(root, 0, 0, 200, 80, "Go", 66, GOLD, 1, Ui.HEAD)
Ui.outline(go, 4)
go.AnchorPoint = Vector2.new(1, 0.5)
local arrow = Ui.frame(root, 0, 0, 62, 62)
arrow.AnchorPoint = Vector2.new(1, 0.5)
for i = 0, 1 do
	local a = Ui.frame(arrow, 31, if i == 0 then 21 else 41, 44, 13, GOLD)
	a.AnchorPoint = Vector2.new(0.5, 0.5)
	a.Rotation = if i == 0 then 45 else -45
	Ui.border(a, 3, INK)
end
local hint: Frame = Ui.make("Frame", root, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(400, 42), BackgroundColor3 = INK, BackgroundTransparency = 0.2, BorderSizePixel = 0, Visible = false })
local hintText = Ui.text(hint, 0, 0, 400, 42, "", 24, CREAM, 0, Ui.BODY)
hintText.Size = UDim2.fromScale(1, 1)

local leftSize: UIScale = Ui.make("UIScale", left, { Scale = 1 })
local rightSize: UIScale = Ui.make("UIScale", right, { Scale = 1 })
Ui.onSize(function()
	leftSize.Scale, rightSize.Scale = Ui.gauge, Ui.gauge
	left.Position = UDim2.fromOffset(Ui.topLeft + 10, 10)
	right.Position = UDim2.fromOffset(Ui.topRight - 10, 10)
	combo.Position = UDim2.fromOffset(Ui.size.X - 14, 138)
	local y = Ui.size.Y * 0.5
	go.Position = UDim2.fromOffset(Ui.size.X - 92, y)
	arrow.Position = UDim2.fromOffset(Ui.size.X - 20, y)
end)

-- ---------------------------------------------------------------- state
type Banner = { box: CanvasGroup, t: number, life: number, room: Rect, x: number, portrait: Portrait.Portrait? }
local banners: { Banner } = {}
local lag, bossLag, foeLag = 1, 1, 1
local foe: any, foeT = nil, 0
local boss: any = nil
local shown, bump, rankBump, tierBump, lastTier, hurt = 0, 0, 0, 0, -1, 0
local cine, cineTo = 0, 0
local hintT = 0
local clock = 0
local stage: any = nil

function Hud.begin(w: any, suit: any?)
	stage = w.stage
	foe, boss = nil, nil
	lag, bossLag, foeLag = 1, 1, 1
	shown, lastTier, hurt, foeT, hintT = 0, -1, 0, 0, 0
	cine, cineTo = 0, 0
	Hud.goOn = false
	hint.Visible = false
	for _, b in banners do
		if b.portrait then
			b.portrait:destroy()
		end
		b.box:Destroy()
	end
	table.clear(banners)
	if suit then
		portrait.suit = suit
		portrait.who = ""
		for _, s in portrait.sitters do
			s.body:destroy()
		end
		table.clear(portrait.sitters)
	end
	root.Visible = true
	whole.Visible = true
end
function Hud.close()
	root.Visible = false
	whole.Visible = false
	for _, t in tags do
		t.Visible = false
	end
end
--- A name over somebody's head, or none.
function Hud.tag(i: number, who: string?, at: Vector2?, mine: boolean?)
	local t = tags[i]
	if t.Visible ~= (who ~= nil) then
		t.Visible = who ~= nil
	end
	if who and at then
		write(t, who)
		t.TextColor3 = if mine then GOLD else CREAM
		t.Position = UDim2.fromOffset(math.floor(at.X + 0.5), math.floor(at.Y + 0.5))
	end
end
--- Out of the way while a menu is open over the fight.
function Hud.dim(on: boolean)
	root.Visible = not on
end

function Hud.struck(f: any)
	if f.boss then
		return
	end
	if foe ~= f then
		foeLag = math.clamp(f.hp / f.max + 0.2, 0, 1)
	end
	foe = f
	foeT = 2.5
end
function Hud.comboUp()
	bump = 1
end
function Hud.rankUp()
	rankBump = 1
end
function Hud.heroHurt()
	hurt = 1
end
function Hud.setBoss(f: any)
	boss = f
	bossLag = 0
	bossPic:show(f.kind, nil, -1)
	local turns = Rules.TURNS[f.kind]
	for i, n in notches do
		n.Visible = turns[i] ~= nil
		if turns[i] then
			n.Position = UDim2.fromOffset(3 + math.floor(BOSS * turns[i]), 3)
		end
	end
end
function Hud.hideBoss()
	boss = nil
end
function Hud.say(text: string, seconds: number?)
	hintText.Text = text
	hint.Size = UDim2.fromOffset(math.min(Ui.size.X - 40, #text * 11.2 + 46), 42)
	hint.Visible = true
	hintT = seconds or 5
end
function Hud.hush()
	hintT = math.min(hintT, 0.25)
end

--- Whatever is written across the middle goes.
function Hud.uncard()
	for _, b in banners do
		b.life = math.min(b.life, b.t + 0.16)
	end
end
function Hud.carded(): boolean
	return #banners > 0
end
local function post(w: number, h: number, y: number, life: number, wait: number, parent: Instance?): CanvasGroup
	local box: CanvasGroup = Ui.make("CanvasGroup", parent or root, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, BorderSizePixel = 0, GroupTransparency = 1 })
	table.insert(banners, { box = box, t = wait, life = life, room = Rect.new(Ui.size.X / 2 - w / 2, y, Ui.size.X / 2 + w / 2, y + h), x = 0, portrait = nil })
	return box
end
--- A card across the middle: a small line, a big one and a small one. A new card takes the place of the one before.
function Hud.card(over: string, big: string, under: string, life: number?, tint: Color3?)
	local busy = #banners > 0
	Hud.uncard()
	local main = over ~= "" or under ~= ""
	local size = if main then 76 else 46
	local w = math.max(if main then 520 else 300, #big * size * 0.47 + 120)
	local h = if main then 190 else 74
	local c = tint or CREAM
	local box = post(w, h, if main then 150 else 158, life or 2.6, if main or not busy then 0 else -0.18)
	local y = if main then 46 else 6
	local deep = if main and under ~= "" then 138 elseif main then 100 else 60
	local panel = Ui.frame(box, 0, y, w, deep, INK, 0.3)
	Ui.make("UIGradient", panel, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.16, 0), NumberSequenceKeypoint.new(0.84, 0), NumberSequenceKeypoint.new(1, 1) }) })
	for _, at in { y, y + deep - 3 } do
		local rule = Ui.frame(box, 0, at, w, 3, c)
		Ui.make("UIGradient", rule, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.16, 0), NumberSequenceKeypoint.new(0.84, 0), NumberSequenceKeypoint.new(1, 1) }) })
	end
	Ui.text(box, 0, y, w, if main then 96 else deep - 4, big, size, c, 0, Ui.HEAD)
	if over ~= "" then
		Ui.outline(Ui.text(box, 0, 4, w, 36, over, 30, GOLD, 0, Ui.HEAD))
	end
	if under ~= "" then
		Ui.text(box, 0, y + 92, w, 34, under, 27, hex("e6dcf0"), 0, Ui.BODY)
	end
end
--- Black bars, a big portrait and a name.
function Hud.bossCard(kind: string, called: string, line: string, life: number)
	cineTo = 1
	Hud.uncard()
	local long = math.max(430, #called * 42 + 90)
	local w = 260 + long
	local box = post(w, 270, Ui.size.Y * 0.5 - 150, life, 0, whole)
	local band = Ui.frame(box, 120, 74, w - 120, 132, INK, 0.18)
	Ui.make("UIGradient", band, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0), NumberSequenceKeypoint.new(1, 1) }) })
	for _, y in { 74, 203 } do
		local rule = Ui.frame(box, 120, y, w - 120, 4, CRIMSON)
		Ui.make("UIGradient", rule, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0), NumberSequenceKeypoint.new(1, 1) }) })
	end
	local frame = Ui.frame(box, 18, 14, 240, 240, CRIMSON)
	frame.Rotation = 0
	local inside = Ui.frame(frame, 6, 6, 228, 228, hex("2a1420"))
	inside.ClipsDescendants = true
	local pic = Portrait.new(inside, 0, 0, 228, 228, "face")
	pic:show(kind, nil, 1)
	Ui.text(box, 284, 78, long, 74, called, 72, CREAM, -1, Ui.HEAD)
	Ui.text(box, 286, 152, long, 36, line, 30, GOLD, -1, Ui.BODY)
	banners[#banners].portrait = pic
end
function Hud.endCine()
	cineTo = 0
end
--- Black bars on their own, for a conversation.
function Hud.startCine()
	cineTo = 1
end
--- The black bars are in, so nothing he could press belongs on the screen.
function Hud.filming(): boolean
	return cine > 0.4
end
--- Parts of the screen that floating words have to keep off.
function Hud.busy(): { Rect }
	local out = {}
	if root.Visible and cine < 0.5 then
		local p = left.Position
		table.insert(out, Rect.new(p.X.Offset, 0, p.X.Offset + 460, 124))
		local q = right.Position.X.Offset
		table.insert(out, if boss then Rect.new(q - 500, 0, q, 110) else Rect.new(q - 280, 0, q, 60))
		table.insert(out, Rect.new(Ui.size.X - 250, 138, Ui.size.X, 320))
	end
	for _, b in banners do
		table.insert(out, b.room)
	end
	return out
end

-- ---------------------------------------------------------------- every frame
--- `names` are everybody's names, for when there is more than one of them.
function Hud.update(w: any, dt: number, names: { string }?)
	local calm = Hud.calm
	clock += dt
	local beat = if calm then 1 else 0.5 + 0.5 * math.sin(clock * 12)
	local h = w.hero
	cine += (cineTo - cine) * math.min(1, dt * 7)
	if cine < 0.002 then
		cine = 0
	end
	local deep = UDim2.new(1, 0, 0, math.floor(Ui.size.Y * 0.1 * cine + 0.5))
	top.Size, low.Size = deep, deep
	local on = cine < 0.4
	show(left, on)
	show(right, on)

	-- the hero
	hurt = math.max(0, hurt - dt * 3.4)
	face.Position = UDim2.fromOffset(if hurt > 0 and not calm then math.floor(math.sin(clock * 90) * 6 * hurt + 0.5) else 0, 0)
	if lastTier ~= w.tier then
		if lastTier >= 0 and w.tier > lastTier then
			tierBump = 1
		end
		lastTier = w.tier
		portrait:show("hero", w.tier, 1)
		badgeText.Text = Words.SUIT[w.tier + 1]
		badgeText.TextColor3 = SUIT[w.tier + 1]
		for i, p in pips do
			p.BackgroundColor3 = if i <= w.tier then CRIMSON else hex("4a4256")
		end
	end
	tierBump = math.max(0, tierBump - dt * 1.6)
	local inFocus = w:focusOn()
	faceEdge.Color = if tierBump > 0 then CRIMSON elseif inFocus then GOLD else Ui.EDGE
	local v = math.clamp(h.hp / h.max, 0, 1)
	lag = if lag > v then math.max(v, lag - dt * 0.5) else v
	fill(hp, v, lag, if v < 0.3 then (if beat > 0.5 then hex("ff5a5a") else CRIMSON) else MINT)
	local full = w.focus >= Rules.FOCUS.max or inFocus
	local f = w.focus / Rules.FOCUS.max
	fill(focus, f, f, if inFocus then hex("ff9a20") elseif full then (if beat > 0.5 then hex("ffe08a") else GOLD) else hex("c98a2a"))
	write(focusText, if inFocus then "In focus" elseif full then "Focus ready: " .. Words.say("focus") else "Focus")
	focusText.TextColor3 = if full then hex("ffe08a") else hex("b0a8bc")
	shown = if shown < w.score then math.min(w.score, shown + math.max(7, (w.score - shown) * dt * 6)) else w.score
	write(score, string.format("%06d", math.floor(shown + 0.5)))
	show(ammo, w.armed)
	if w.armed then
		write(ammo, if w.ammo > 0 then tostring(w.ammo) else `Empty: {Words.say("shoot")} to throw`)
		ammo.TextColor3 = if w.ammo > 3 then CREAM else hex("ff8a70")
	end
	for i, r in rounds do
		show(r, w.armed and i <= w.ammo)
	end

	-- friends, when he has any
	local n = 0
	for i, o in w.heroes do
		if o ~= h then
			n += 1
			local row = friends[n]
			if row then
				show(row.box, true)
				write(row.name, (if names then names[i] else nil) or `Player {i}`)
				local u = math.clamp(o.hp / o.max, 0, 1)
				fill(row.hp, u, u, if o.state == "dead" then CRIMSON else MINT)
			end
		end
	end
	for i = n + 1, 3 do
		show(friends[i].box, false)
	end

	-- the combo
	bump = math.max(0, bump - dt * 7)
	rankBump = math.max(0, rankBump - dt * 3)
	local chain = w.combo >= 2 and on
	show(combo, chain)
	if chain then
		local tint = RANK[w.rank + 1]
		write(comboN, tostring(w.combo))
		comboN.TextColor3 = tint
		comboGrow.Scale = 1 + bump * 0.22
		windowIn.Size = UDim2.new(math.clamp(w.comboT / Rules.COMBO_WINDOW, 0, 1), -4, 1, -4)
		windowIn.BackgroundColor3 = tint
		write(rank, Rules.STYLE[w.rank + 1])
		rank.TextColor3 = tint
		rankGrow.Scale = 1 + rankBump * 0.18
		write(art, if w.tag ~= "" then w.tagArt else "")
		write(tag, w.tag)
	end

	-- whoever he hit last
	foeT = math.max(0, foeT - dt)
	local target = not boss and foe and foeT > 0
	show(foeName, target)
	show(foeBar.box, target)
	if target then
		local u = math.clamp(foe.hp / foe.max, 0, 1)
		foeLag = if foeLag > u then math.max(u, foeLag - dt * 0.9) else u
		write(foeName, Words.KIND[foe.kind])
		fill(foeBar, u, foeLag, CRIMSON)
	end

	-- the boss
	show(bossBox, boss ~= nil)
	if boss then
		local b = boss
		local u = math.clamp(b.hp / b.max, 0, 1)
		bossLag = if bossLag < u and bossLag < 0.999 and b.hp == b.max then math.min(1, bossLag + dt * 1.3) elseif bossLag > u then math.max(u, bossLag - dt * 0.4) else u
		bossEdge.Color = if b.ai.phase > 0 then CRIMSON else hex("7a3040")
		write(bossName, stage.bossName)
		write(bossTag, stage.bossTag)
		fill(bossBar, math.min(u, bossLag), bossLag, if b.ai.phase > 0 then hex("ff5a30") else CRIMSON)
		-- fill this and he is open
		fill(posture, if b.state == "dazed" then 1 else b.ai.posture / 100, 0, if b.state == "dazed" then Color3.new(1, 1, 1) else hex("7fc8ff"))
	end

	-- prompts
	local blink = Hud.goOn and on and (calm or math.floor(clock * 3.8) % 3 < 2)
	show(go, blink)
	show(arrow, blink)
	if blink then
		arrow.Position = UDim2.fromOffset(Ui.size.X - 26 + (if calm then 0 else math.abs(math.sin(clock * 6)) * 14), Ui.size.Y * 0.5)
	end
	if hintT > 0 then
		hintT -= dt
		local a = 1 - math.clamp(hintT / 0.25, 0, 1)
		hint.BackgroundTransparency = 0.2 + 0.8 * a
		hintText.TextTransparency = a
		if hintT <= 0 then
			hint.Visible = false
		end
	end
	for i = #banners, 1, -1 do
		local b = banners[i]
		b.t += dt
		if b.t >= b.life then
			if b.portrait then
				b.portrait:destroy()
			end
			b.box:Destroy()
			table.remove(banners, i)
		elseif b.t >= 0 then
			local came = math.clamp(b.t / 0.26, 0, 1)
			local left2 = math.clamp((b.life - b.t) / 0.26, 0, 1)
			local e = 1 - (1 - came) ^ 3
			b.box.GroupTransparency = 1 - math.min(e, left2)
			b.box.Position = UDim2.new(0.5, math.floor((1 - e) * 120 - (1 - left2) * 80 + 0.5), 0, b.box.Position.Y.Offset)
		end
	end
end

return Hud
