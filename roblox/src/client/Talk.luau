--!strict
--[[
	People talking, as the browser version shows it (src/ui/talk.ts, tale.ts and style.css). Messages slide in over the sky
	and never stop play. The meeting before a boss takes the screen: a press moves it on, a press of Heavy or the Skip
	button ends it, and left alone it carries on by itself.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Words = require(ReplicatedStorage:WaitForChild("Shared").Words)
local Art = require(script.Parent:WaitForChild("Show").Art)
local Audio = require(script.Parent.Audio)
local Letters = require(script.Parent.Letters)
local Screen = require(script.Parent.Screen)
local Ui = require(script.Parent.Ui)
local Rules: any = (require :: any)(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Main"))

local Talk = {}
--- How his suit looks tonight.
Talk.tier = 0
--- No sliding about.
Talk.calm = false
--- The middle of the screen is taken by a name card, so messages hang on.
Talk.wait = false
--- With friends, everybody has to have read it before it goes on.
Talk.together = false

type Line = { who: string, say: string }
type Room = { x: number, y: number, w: number, h: number }

local TYPE = 52 -- letters a second
local DEAF = 420 -- the first moment of a scene ignores buttons, because he was still running when it began
-- where each boss's eyes are in their tall portrait: top left of a 104 x 28 strip
local EYES: { [string]: { number } } = { anvil = { 58, 55 }, magpie = { 50, 70 }, sable = { 58, 70 }, gauntlet = { 50, 58 }, tempest = { 58, 74 }, alderman = { 58, 52 } }
-- a low voice and a light one should not click the same way
local VOICE: { [string]: number } = { ellis = 1, grace = 1.5, noor = 1.3, haris = 1.1, unknown = 0.62, anvil = 0.6, magpie = 1.45, sable = 0.78, gauntlet = 0.7, tempest = 1.05, alderman = 0.84 }
local EMPTY = { x = 0, y = 0, light = false, heavy = false, jump = false, dash = false, shoot = false, focus = false }

local function linger(s: string): number
	return 1900 + (utf8.len(s) or #s) * 58
end
local function colour(who: string): Color3
	return Color3.fromHex(Rules.PEOPLE[who].colour)
end
local function face(who: string, small: boolean): string
	return (if small then "p_" else "talk_") .. (if who == "ellis" then `hero{Talk.tier}` else who)
end
--- Quick at first, then settling.
local function out(t: number): number
	return 1 - (1 - math.clamp(t, 0, 1)) ^ 3
end

-- ---------------------------------------------------------------- things that come and go
type Card = { frame: Frame, x: number, y: number, see: { { any } }, k: number, room: Room, t: number, leaving: number }
--- Everything in a frame that can be seen through, and how much it can be when it is all there.
local function seen(f: Instance): { { any } }
	local list: { { any } } = {}
	for _, i in f:GetDescendants() do
		if i:IsA("ImageLabel") then
			table.insert(list, { i, "ImageTransparency", i.ImageTransparency })
		elseif i:IsA("Frame") and i.BackgroundTransparency < 1 then
			table.insert(list, { i, "BackgroundTransparency", i.BackgroundTransparency })
		end
	end
	return list
end
local function show(c: Card, k: number)
	if c.k == k then
		return
	end
	c.k = k
	for _, s in c.see do
		s[1][s[2]] = 1 - (1 - s[3]) * k
	end
end
local glass = Screen.glass("Talk", 7)
--- One put together at x, y on the picture. `fill` says how big it came to, in screen pixels.
local function card(fill: (f: Frame) -> (number, number, number, number)): Card
	local f = Ui.box(glass, 0, 0, 1, 1)
	local x, y, w, h = fill(f)
	local u = Screen.u
	f.Position = UDim2.fromOffset(math.round(x), math.round(y))
	return { frame = f, x = math.round(x), y = math.round(y), see = seen(f), k = 1, t = 0, leaving = 0, room = { x = (x - Screen.x) / u - 4, y = (y - Screen.y) / u - 4, w = w / u + 8, h = h / u + 8 } }
end

-- ---------------------------------------------------------------- a message: between the health bars, over the sky
local notes: { { who: string, say: string, hold: number } } = {}
local noteT = 0
local note: Card? = nil
local noteLine: Line? = nil

local function drawNote(l: Line): Card
	return card(function(f: Frame): (number, number, number, number)
		local u = Screen.u
		local where = Screen.note
		local off = where ~= "in"
		-- a screen held upright has room to spare off the picture, and a picture too small to write on
		local wide = if Screen.mode == "below" then (if off then Screen.vw - 28 else Screen.w - 12) else u * 240
		local edge, pic = if off then 4 else u * 3, if off then 40 else u * 28
		local gap = if off then 10 else u * 7
		local padL, padR = if off then 8 else u * 7, if off then 16 else u * 12
		local padT, padB = if off then 5 else u * 4, if off then 6 else u * 5
		local c = colour(l.who)
		local name: Letters.Look = { face = "j10", size = if off then 15 else math.max(12, u * 12), line = 1, colour = c }
		local say: Letters.Look = {
			face = "j15", size = if where == "under" then 18 elseif off then 16 else math.max(14, u * 14), line = 1.02, w = wide - edge - padL - pic - gap - padR,
			colour = if l.who == "ellis" then Color3.fromHex("d8cdb4") else Ui.CREAM,
		}
		local rows = Letters.height(l.say, say)
		local inner = math.max(pic + (if off then 2 else u * 2), name.size + rows)
		local h = inner + padT + padB
		local cut = u * 9
		Ui.box(f, 0, 0, wide - cut, h, Ui.INK, 0.1)
		Ui.slant(f, math.round(wide - cut), 0, cut, math.round(h), "tl", Ui.INK, 0.1)
		Ui.box(f, 0, 0, edge, h, c)
		Ui.pic(f, edge + padL, padT + (if off then 2 else u * 2), pic, pic, face(l.who, true))
		local x, y = edge + padL + pic + gap, padT + (inner - name.size - rows) / 2
		Letters.put(f, x, y, Rules.PEOPLE[l.who].name, name)
		Letters.put(f, x, y + name.size, l.say, say)
		if where == "under" then
			return 14, Screen.y + Screen.h + 76, wide, h
		elseif where == "over" then
			return 14, Screen.y - 5 - h, wide, h
		elseif Screen.mode == "below" then
			return Screen.x + 6, Screen.y + u * 47, wide, h
		end
		return Screen.x + u * 250, Screen.y + u * 30, wide, h
	end)
end

-- ---------------------------------------------------------------- a shout: a strip with their eyes in it
local barkT = 0
local bark: Card? = nil
local barkLine: Line? = nil

local function drawBark(l: Line): Card
	return card(function(f: Frame): (number, number, number, number)
		local u = Screen.u
		local c = colour(l.who)
		local size = math.max(12.5, u * 20)
		local wide = math.max(u * 300, u * 144 + Letters.width(l.say, "j25", size))
		local h, cut = u * 34, u * 12
		Ui.slant(f, 0, 0, cut, h, "br", Ui.INK)
		Ui.box(f, cut, 0, wide - cut * 2, h, Ui.INK)
		Ui.slant(f, math.round(wide - cut), 0, cut, h, "tl", Ui.INK)
		-- cut on a slant at both ends, one row of the drawing at a time
		local key = face(l.who, false)
		local ex, ey = EYES[l.who][1], EYES[l.who][2]
		for i = 0, 27 do
			local from = math.round(12 * (1 - (i + 3.5) / 34))
			local to = math.round(112 - 10 * (i + 0.5) / 28)
			Ui.pic(f, from * u, (3 + i) * u, (to - from) * u, u, key, 1, { ex + from, ey + i, to - from, 1 })
		end
		Ui.box(f, cut, 0, wide - cut, u * 3, c)
		Ui.box(f, 0, h - u * 3, wide - cut, u * 3, c)
		Letters.put(f, u * 118, (h - size) / 2, l.say, { face = "j25", size = size, line = 1, colour = Ui.CREAM })
		return Screen.x + (Screen.w - u * 20 - wide) / 2, Screen.y + u * 96, wide, h
	end)
end

-- ---------------------------------------------------------------- a meeting: one face, one line, and a slash of their colour
local lines: { Line } = {}
local at, t, age, shown = 0, 0, 0, 0
local done: (() -> ())? = nil
local was: any = EMPTY
local letters = 0
local meet: Frame? = nil
local words: Letters.Block? = nil
local arrow: Frame? = nil
local bust: { { any } } = {} -- each of its pictures, and where that stands
local tag: { any }? = nil
local slid = 1
local side = 1
local hush: { { any } }? = nil -- the last of it, on its way out
local hushT = 0
local hushed: Frame? = nil

local function wipe()
	if meet then
		meet:Destroy()
	end
	meet, words, arrow, tag = nil, nil, nil, nil
	table.clear(bust)
end
local function place()
	local k = if Talk.calm then 1 else out(slid)
	local far = math.round((1 - k) * Screen.u * 70) * side
	for _, b in bust do
		b[1].Position = UDim2.fromOffset(b[2] + far, b[3])
		b[1].ImageTransparency = 1 - (1 - b[4]) * k
	end
	if tag then
		tag[1].Position = UDim2.fromOffset(tag[2] - math.round((1 - k) * Screen.u * 24), tag[3])
	end
end

--- Put up whoever is speaking, and what they are saying.
local function stand()
	wipe()
	local l = lines[at]
	local u, W, H = Screen.u, Screen.w, Screen.h
	local f = Ui.box(glass, Screen.x, Screen.y, W, H)
	f.ClipsDescendants = true
	meet = f
	local left = l.who == "ellis"
	side = if left then -1 else 1
	local c = colour(l.who)
	local h = math.max(u * 132, 128)
	local top = H - h
	local low = if left then "bl" else "br"
	local hit = Ui.press(f, 0, 0, W, H, 1)
	hit.InputBegan:Connect(function(input)
		if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and age > DEAF then
			Talk.next()
		end
	end)
	Ui.slant(f, 0, top - h * 0.07, W, h * 0.27, low, c, 0, 2)
	Ui.box(f, 0, top + h * 0.2, W, h * 0.3, c, 0, 2)
	Ui.slant(f, 0, top, W, h * 0.27, low, Ui.INK, 0.05, 3)
	Ui.box(f, 0, top + h * 0.27, W, h * 0.73 + 2, Ui.INK, 0.05, 3)

	local key = face(l.who, false)
	local pw, ph = Art.size(key)
	local bw, bh = u * 217 * pw / ph, u * 217
	local bx = math.round(if left then u * 4 else W - u * 4 - bw)
	for i, o in { { -side * u * 5, u * 4, 0.55 }, { 0, 0, 0 } } do
		local p = Ui.pic(f, bx + o[1], H - bh + o[2], bw, bh, key, 3 + i)
		if i == 1 then
			p.ImageColor3 = Color3.new()
		end
		p.ImageTransparency = o[3]
		table.insert(bust, { p, p.Position.X.Offset, p.Position.Y.Offset, o[3] })
	end

	-- the name, on a slip of their colour
	local size = math.max(17, u * 19)
	local wide = u * 388
	local x = if left then W - u * 16 - wide else u * 24
	local look: Letters.Look = { face = "j15", size = size, line = 1.1, w = wide, colour = Ui.CREAM, z = 6 }
	local rows = Letters.height(l.say, look)
	local ns = math.max(17, u * 21)
	local th = ns * 1.06 + u
	local nw = Letters.width(Rules.PEOPLE[l.who].name, "j25", ns)
	local tw, lean = nw + u * 24, 0.2126 * th
	local y = H - u * 13 - math.max(h * 0.64, th + u * 5 + rows)
	local a = math.rad(-3)
	local cx = x + math.cos(a) * (tw + lean) / 2 + math.sin(a) * th / 2
	local cy = y + th + math.sin(a) * (tw + lean) / 2 - math.cos(a) * th / 2
	local slip = Ui.box(f, cx - (tw + lean) / 2, cy - th / 2, tw + lean, th, nil, nil, 6)
	slip.Rotation = -3
	local lw = math.round(lean)
	local fw, fh = slip.Size.X.Offset, slip.Size.Y.Offset
	Ui.slant(slip, 0, 0, lw, fh, "br", c, 0, 6)
	Ui.box(slip, lw, 0, fw - lw * 2, fh, c, 0, 6)
	Ui.slant(slip, fw - lw, 0, lw, fh, "tl", c, 0, 6)
	Letters.put(slip, (fw - nw) / 2, 0, Rules.PEOPLE[l.who].name, { face = "j25", size = ns, line = 1.06, colour = Color3.fromHex("17101c"), z = 7 })
	tag = { slip, slip.Position.X.Offset, slip.Position.Y.Offset }

	local text = Letters.put(f, x, y + th + u * 5, l.say, look)
	words = text
	text:reveal(shown)
	local m = size * 0.42
	local more = Ui.box(f, x + text.endX + size * 0.35, y + th + u * 5 + text.endY - m, m, m, nil, nil, 6)
	Ui.slant(more, 0, 0, m / 2, m, "tr", c, 0, 6)
	Ui.slant(more, m / 2, 0, m / 2, m, "tl", c, 0, 6)
	more.Visible = false
	arrow = more

	-- what to press
	local fs = math.max(16, u * 14)
	local label = if Talk.together then "Ready" else "Skip"
	local sh = math.max(30, u * 24)
	local sw = Letters.width(label, "j10", fs) + math.max(12, u * 11) * 2 + 4
	local sx, sy = W - u * 10 - sw, u * 4
	local skip = Ui.press(f, sx, sy, sw, sh, 8)
	local rim = Ui.rim(skip, 0, 0, sw, sh, 2, Ui.LINE, Ui.INK, 0.28, 8)
	local say = Letters.put(skip, (sw - Letters.width(label, "j10", fs)) / 2, (sh - fs * 1.15) / 2, label, { face = "j10", size = fs, line = 1.15, colour = Ui.CREAM, z = 9 })
	skip.MouseEnter:Connect(function()
		rim.paint(Ui.GOLD)
		say:colour(Ui.GOLD)
	end)
	skip.MouseLeave:Connect(function()
		rim.paint(Ui.LINE)
		say:colour(Ui.CREAM)
	end)
	skip.Activated:Connect(function()
		Talk.skip()
	end)
	local ks = math.max(14, u * 13)
	local keys = if Words.device == "touch" then "Tap to go on" else `{Words.say("light")} to go on, {Words.say("heavy")} to skip`
	Letters.put(f, sx - u * 10 - Letters.width(keys, "j10", ks), sy + (sh - ks * 1.15) / 2, keys, { face = "j10", size = ks, line = 1.15, colour = Ui.DIM, z = 6 })
	place()
end

--- Somebody has the screen.
function Talk.open(): boolean
	return #lines > 0
end

local function start()
	local l = lines[at]
	local before = lines[at - 1]
	letters = utf8.len(l.say) or #l.say
	t, shown = 0, if Talk.calm then letters else 0
	if not before or before.who ~= l.who then
		slid = 0
		Audio.play("swish", { gain = 0.5, vary = 0.05 })
	end
	stand()
end

local function finish()
	if #lines == 0 then
		return
	end
	local f = done
	lines = {}
	done = nil
	if meet then
		hushed = meet
		hush = seen(meet)
		hushT = 0
		meet = nil
	end
	wipe()
	Audio.play("swish", { gain = 0.35, rate = 0.8 })
	if f then
		f()
	end
end

function Talk.next()
	if #lines == 0 or age < DEAF then
		return
	end
	if shown < letters then
		shown = letters
		t = letters / TYPE * 1000
		if words then
			words:reveal(shown)
		end
		return
	end
	at += 1
	if at > #lines then
		finish()
	else
		start()
	end
end
--- The rest of it can go unsaid.
function Talk.skip()
	if age > DEAF then
		finish()
	end
end
--- A press that is not one of the fight's own. True if it was used.
function Talk.nav(way: string): boolean
	if #lines == 0 then
		return false
	end
	if way == "ok" then
		Talk.next()
	elseif way == "back" then
		Talk.skip()
	end
	return true
end
--- What he is holding down, while a conversation is open.
function Talk.pad(_: any, p: any)
	local before = was
	was = table.clone(p)
	if #lines == 0 or age < DEAF then
		return
	end
	if p.heavy and not before.heavy then
		finish()
	elseif (p.light and not before.light) or (p.jump and not before.jump) then
		Talk.next()
	end
end

function Talk.meet(_: any, list: { Line }, after: () -> ())
	Talk.drop()
	lines = {}
	for i, l in list do
		lines[i] = { who = l.who, say = Words.line(l.say) }
	end
	done = after
	at, age = 1, 0
	was = { light = true, heavy = true, jump = true }
	start()
end

--- Something on his phone, or on his mind. `hold` waits that long first, in milliseconds.
function Talk.note(_: any, l: Line, hold: number?)
	table.insert(notes, { who = l.who, say = Words.line(l.say), hold = hold or 0 })
end
--- Shouted across the street in the middle of a fight.
function Talk.bark(_: any, who: string, text: string)
	if bark then
		bark.frame:Destroy()
	end
	barkLine = { who = who, say = Words.line(text) }
	bark = drawBark(barkLine :: Line)
	barkT = 2700
end
--- Which parts of the picture are covered by words, in the picture's own units, so that floating numbers can keep off them.
function Talk.rooms(_: any): { Room }
	local list = {}
	if note and noteT > 0 then
		table.insert(list, note.room)
	end
	if bark and barkT > 0 then
		table.insert(list, bark.room)
	end
	return list
end

-- ---------------------------------------------------------------- a few lines on a dark screen
local night = Screen.glass("Tale", 14)
night.Enabled = false
local tale: { string } = {}
local taleAt, taleT, taleStay, taleOut, taleAge = 0, 0, 0, 0, 0
local taleDone: (() -> ())? = nil
local picture: string? = nil
local sky: Frame? = nil -- what stays from one line to the next
local told: Letters.Block? = nil
local photo: ImageLabel? = nil
local tails: { { any } } = {}

local function lineUp()
	if told then
		told.box:Destroy()
		told = nil
	end
	local s, pane = tale[taleAt], sky
	if not s or not pane then
		return
	end
	local u = Screen.u
	local look: Letters.Look = { face = "j15", line = 1.15, size = 1, colour = Ui.CREAM, side = 0, even = true, z = 5 }
	if picture then
		look.size, look.w = math.max(18, u * 20), Screen.w - u * 80
		local h = Letters.height(s, look)
		told = Letters.put(pane, Screen.x + u * 40, Screen.y + Screen.h - u * 74 + (u * 74 - h) / 2, s, look)
	else
		look.size, look.w = math.max(24, u * 25), math.min(Screen.vw * 0.88, u * 480)
		local h = Letters.height(s, look)
		told = Letters.put(pane, (Screen.vw - (look.w :: number)) / 2, (Screen.vh - h) / 2, s, look)
	end
end
local function setting()
	if sky then
		sky:Destroy()
	end
	told, photo = nil, nil
	local u = Screen.u
	local f = Ui.box(night, -400, -400, Screen.vw + 800, Screen.vh + 800, Ui.NIGHT)
	local pane = Ui.box(f, 400, 400, Screen.vw, Screen.vh)
	sky = pane
	if picture then
		photo = Ui.pic(pane, Screen.x, Screen.y, Screen.w, Screen.h, picture, 2)
		local low = Ui.box(pane, Screen.x, Screen.y + Screen.h - u * 74, Screen.w, u * 74, Ui.NIGHT, 0, 3)
		Ui.fade(low, 0, 0.9, 90, 0.34)
	else
		local press = if Screen.thumbs() then "Tap" elseif Words.device == "pad" then "Any button" else "Any key"
		local size = math.max(14, u * 12)
		Letters.put(pane, 0, Screen.vh - math.max(18, Screen.low) - size * 1.15, press, { face = "j10", size = size, line = 1.15, colour = Color3.fromHex("7d7390"), w = Screen.vw, side = 0, z = 5 })
	end
	local hit = Ui.press(f, 0, 0, Screen.vw + 800, Screen.vh + 800, 9)
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			Talk.turn()
		end
	end)
	lineUp()
end
function Talk.telling(): boolean
	return #tale > 0
end
local function turn()
	taleAt += 1
	local s = tale[taleAt]
	if not s then
		local f = taleDone
		tale = {}
		taleDone = nil
		taleOut = 420
		if sky then
			tails = seen(sky)
			if sky.Parent then
				table.insert(tails, { sky.Parent, "BackgroundTransparency", 0 })
			end
		end
		if f then
			f()
		end
		return
	end
	lineUp()
	taleT = 0
	taleStay = 1500 + (utf8.len(s) or #s) * 52 + (if picture and taleAt == 1 then 1400 else 0)
	if taleAt == 1 then
		Audio.play("swish", { gain = 0.25, rate = 0.7 })
	end
end
function Talk.turn()
	-- the press that opened this must not also turn its first page
	if #tale > 0 and taleT > 220 then
		turn()
	end
end
--- No more of it.
function Talk.untell()
	if #tale > 0 then
		taleAt = #tale
		turn()
	end
end
--- Each line replaces the one before. With a picture, it is behind them.
function Talk.tell(list: { string }, over: string?, after: () -> ())
	tale = table.clone(list)
	taleAt, taleOut, taleAge, picture = 0, 0, 0, over
	taleDone = after
	table.clear(tails)
	night.Enabled = true
	setting()
	turn()
end

-- ---------------------------------------------------------------- every frame
local function come(c: Card, ms: number, life: number, dx: number, dy: number): boolean
	if c.leaving > 0 then
		c.leaving -= ms
		if c.leaving <= 0 then
			c.frame:Destroy()
			return false
		end
		show(c, math.clamp(c.leaving / 200, 0, 1))
		return true
	end
	c.t += ms
	local k = out(c.t / life)
	if Talk.calm then
		k = 1
	end
	show(c, k)
	c.frame.Position = UDim2.fromOffset(c.x + math.round((1 - k) * dx * Screen.u), c.y + math.round((1 - k) * dy * Screen.u))
	return true
end
--- Messages, shouts and meetings. Not called while the game is paused, so a pause never eats a line.
function Talk.update(ms: number)
	if #lines > 0 then
		age += ms
		t += ms
		if slid < 1 then
			slid = math.min(1, slid + ms / 220)
			place()
		end
		local l = lines[at]
		if shown < letters then
			local want = math.min(letters, math.floor(t / 1000 * TYPE))
			if want > shown then
				-- one click for every third letter
				if want // 3 ~= shown // 3 then
					Audio.play("blip", { gain = 0.16, rate = VOICE[l.who] or 1, vary = 0.07 })
				end
				shown = want
				if words then
					words:reveal(shown)
				end
			end
		elseif t > letters / TYPE * 1000 + linger(l.say) then
			Talk.next()
		end
		if arrow then
			arrow.Visible = shown >= letters
			local y = math.floor(t / 350) % 2
			for _, i in arrow:GetChildren() do
				(i :: any).Position = UDim2.fromOffset((i :: any).Position.X.Offset, if Talk.calm then 0 else math.round(y * 0.16 * math.max(17, Screen.u * 19)))
			end
		end
		return
	end
	if barkT > 0 then
		barkT -= ms
		if barkT <= 0 and bark then
			bark.leaving = 200
		end
	end
	if noteT > 0 then
		noteT -= ms
		if noteT <= 0 and note then
			note.leaving = 200
		end
		return
	end
	local n = notes[1]
	if not n then
		return
	end
	n.hold -= ms
	if n.hold > 0 or Talk.wait then
		return
	end
	table.remove(notes, 1)
	if note then
		note.frame:Destroy()
	end
	noteLine = { who = n.who, say = n.say }
	note = drawNote(noteLine :: Line)
	noteT = 2600 + (utf8.len(n.say) or #n.say) * 62
	if n.who ~= "ellis" then
		Audio.play("buzz", { gain = 0.55, vary = 0 })
	end
end
--- What moves whether or not anybody is being listened to.
function Talk.frame(ms: number)
	if note and not come(note, ms, 260, 0, -16) then
		note = nil
	end
	if bark and not come(bark, ms, 200, 70, 0) then
		bark = nil
	end
	if hush and hushed then
		hushT += ms
		local k = math.clamp(1 - hushT / 200, 0, 1)
		for _, s in hush do
			s[1][s[2]] = 1 - (1 - s[3]) * k
		end
		if k <= 0 then
			hushed:Destroy()
			hush, hushed = nil, nil
		end
	end
	if #tale > 0 then
		taleT += ms
		taleAge += ms
		if told then
			told:clear(1 - math.clamp(taleT / 600, 0, 1))
		end
		if photo then
			photo.ImageTransparency = 1 - math.clamp(taleAge / 1400, 0, 1)
		end
		if taleT > taleStay then
			turn()
		end
	elseif taleOut > 0 then
		taleOut -= ms
		local k = math.clamp(taleOut / 400, 0, 1)
		for _, s in tails do
			s[1][s[2]] = 1 - (1 - s[3]) * k
		end
		if taleOut <= 0 then
			night.Enabled = false
			if sky and sky.Parent then
				sky.Parent:Destroy()
			end
			sky, told, photo = nil, nil, nil
		end
	end
end

--- Messages and shouts go, whatever they were.
function Talk.drop(_: any?)
	table.clear(notes)
	if note and noteT > 0 then
		note.leaving = 200
	end
	if bark and barkT > 0 then
		bark.leaving = 200
	end
	noteT, barkT = 0, 0
end
--- The stage has gone, and whoever was speaking with it.
function Talk.clear(_: any?)
	Talk.drop()
	lines = {}
	done = nil
	Talk.wait = false
	wipe()
	if note then
		note.frame:Destroy()
		note = nil
	end
	if bark then
		bark.frame:Destroy()
		bark = nil
	end
	if hushed then
		hushed:Destroy()
		hush, hushed = nil, nil
	end
end

--- He has put the keyboard down and picked up a pad, or the screen has changed shape.
function Talk.refresh()
	if #lines > 0 then
		stand()
	end
	if note and noteT > 0 and noteLine then
		local old = note.t
		note.frame:Destroy()
		note = drawNote(noteLine)
		note.t = old
	end
	if bark and barkT > 0 and barkLine then
		local old = bark.t
		bark.frame:Destroy()
		bark = drawBark(barkLine)
		bark.t = old
	end
	if #tale > 0 then
		setting()
	end
end
Screen.watch(Talk.refresh)

return Talk
