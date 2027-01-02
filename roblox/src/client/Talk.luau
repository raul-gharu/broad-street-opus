--!strict
--[[
	People talking. Messages slide in at the side and never stop play. The meeting before a boss takes the screen: a press
	moves it on, a press of Heavy or the Skip button ends it, and left alone it carries on by itself.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Words = require(ReplicatedStorage:WaitForChild("Shared").Words)
local Audio = require(script.Parent.Audio)
local Portrait = require(script.Parent.Portrait)
local Ui = require(script.Parent.Ui)
local Rules: any = (require :: any)(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Main"))

local Talk = {}
--- How his suit looks tonight.
Talk.tier = 0
--- No sliding about.
Talk.calm = false
--- The middle of the screen is taken by a name card, so messages hang on.
Talk.wait = false
--- How far down the screen messages start: lower when friends' names are up there too.
Talk.from = 150
--- With friends, everybody has to have read it before it goes on.
Talk.together = false

type Line = { who: string, say: string }

local TYPE = 52 -- letters a second
local DEAF = 0.42 -- the first moment of a scene ignores buttons, because he was still running when it began
-- a low voice and a light one should not click the same way
local VOICE: { [string]: number } = { ellis = 1, grace = 1.5, noor = 1.3, haris = 1.1, unknown = 0.62, anvil = 0.6, magpie = 1.45, sable = 0.78, gauntlet = 0.7, tempest = 1.05, alderman = 0.84 }

local function linger(s: string): number
	return 1.9 + #s * 0.058
end
local function colour(who: string): Color3
	return Color3.fromHex(Rules.PEOPLE[who].colour)
end
local function out(t: number): number
	return 1 - (1 - t) ^ 3
end

local root = Ui.layer("Talk", 6)
local black = Ui.layer("Tale", 20, true)
black.Visible = false

-- ---------------------------------------------------------------- a message
local note = Ui.frame(root, 14, 150, 480, 96, Ui.INK, 0.1)
note.Visible = false
local noteBar = Ui.frame(note, 0, 0, 6, 96, Ui.GOLD)
noteBar.Size = UDim2.new(0, 6, 1, 0)
local notePic = Ui.frame(note, 16, 10, 76, 76, Color3.fromHex("281f34"))
local noteFace = Portrait.new(notePic, 0, 0, 76, 76, "face")
local noteName = Ui.text(note, 106, 6, 360, 26, "", 21, Ui.GOLD, -1, Ui.BOLD)
local noteSay = Ui.text(note, 106, 32, 362, 60, "", 22, Ui.CREAM, -1, Ui.BODY)
noteSay.TextWrapped = true
noteSay.TextYAlignment = Enum.TextYAlignment.Top

-- a shout, with the eyes of whoever is shouting
local bark = Ui.frame(root, 0, 128, 620, 62, Ui.INK, 0.06)
bark.AnchorPoint = Vector2.new(0.5, 0)
bark.Visible = false
local barkEdge = Ui.border(bark, 3, Ui.CRIMSON)
local barkPic = Ui.frame(bark, 0, 0, 168, 62, Color3.fromHex("2a1420"))
local barkEyes = Portrait.new(barkPic, 0, 0, 168, 62, "eyes")
local barkSay = Ui.text(bark, 188, 0, 420, 60, "", 31, Ui.CREAM, -1, Ui.HEAD)

-- ---------------------------------------------------------------- the meeting
local meet: Frame = Ui.make("Frame", root, { BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Visible = false })
local touch: TextButton = Ui.make("TextButton", meet, { BackgroundTransparency = 1, Text = "", Size = UDim2.new(1, 800, 1, 800), Position = UDim2.fromOffset(-400, -400), AutoButtonColor = false, ZIndex = 1 })
local shade: Frame = Ui.make("Frame", meet, { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, -400, 1, 200), Size = UDim2.new(1, 800, 0, 620), ZIndex = 1 })
Ui.make("UIGradient", shade, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0.35), NumberSequenceKeypoint.new(1, 0) }) })
-- a slab of their own colour, on a slant, behind whoever is speaking
local slab = Ui.frame(meet, 0, 0, 250, 1100, Ui.GOLD, 0.25)
slab.AnchorPoint = Vector2.new(0.5, 0.5)
slab.Rotation = 13
slab.ZIndex = 1
local slit = Ui.frame(meet, 0, 0, 22, 1100, Ui.GOLD)
slit.AnchorPoint = Vector2.new(0.5, 0.5)
slit.Rotation = 13
slit.ZIndex = 1
local bust = Portrait.new(meet, 0, 0, 470, 470, "bust")
bust.frame.ZIndex = 2
local band: Frame = Ui.make("Frame", meet, { BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.04, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 140), Size = UDim2.new(1, 500, 0, 352), Rotation = -1, ZIndex = 3 })
local edge: Frame = Ui.make("Frame", band, { BackgroundColor3 = Ui.GOLD, BorderSizePixel = 0, Position = UDim2.fromOffset(0, -6), Size = UDim2.new(1, 0, 0, 6), ZIndex = 3 })
local plate = Ui.frame(meet, 0, 0, 220, 50, Ui.GOLD)
plate.Rotation = -3.5
plate.ZIndex = 4
local plateSay = Ui.text(plate, 0, 0, 220, 48, "", 33, Ui.INK, 0, Ui.HEAD)
plateSay.Size = UDim2.fromScale(1, 1)
plateSay.ZIndex = 4
local say = Ui.text(meet, 0, 0, 1000, 104, "", 35, Ui.CREAM, -1, Ui.BODY)
say.TextWrapped = true
say.TextYAlignment = Enum.TextYAlignment.Top
say.ZIndex = 4
local keys = Ui.text(meet, 0, 0, 640, 34, "", 21, Ui.SOFT, -1, Ui.BODY)
keys.AnchorPoint = Vector2.new(0, 1)
keys.ZIndex = 4
local skip: TextButton = Ui.make("TextButton", meet, { AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(116, 44), BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.1, BorderSizePixel = 0, AutoButtonColor = true, Text = "Skip", TextSize = 23, TextColor3 = Ui.CREAM, FontFace = Ui.BOLD, ZIndex = 5 })
Ui.border(skip, 2, Ui.EDGE)
local more = Ui.frame(meet, 0, 0, 15, 15, Ui.GOLD)
more.AnchorPoint = Vector2.new(0.5, 0.5)
more.Rotation = 45
more.ZIndex = 4

local notes: { { who: string, say: string, hold: number } } = {}
local noteT, noteLife, barkT = 0, 0, 0
local lines: { Line } = {}
local at, t, age, shown, slide, side = 0, 0, 0, 0, 0, 1
local done: (() -> ())? = nil
local letters = 0
local margin = 110

local function settle()
	margin = math.max(40, math.floor(Ui.size.X * 0.085))
	bark.Position = UDim2.new(0.5, 0, 0, 128)
	say.Position = UDim2.new(0, margin, 1, -188)
	say.Size = UDim2.new(1, -margin * 2, 0, 108)
	keys.Position = UDim2.new(0, margin, 1, -14)
	skip.Position = UDim2.new(1, -margin, 1, -10)
	more.Position = UDim2.new(1, -margin - 10, 1, -86)
end
Ui.onSize(settle)

local function place()
	local u = if Talk.calm then 0 else slide
	local x = if side > 0 then margin + 170 else Ui.size.X - margin - 170
	local go = u * u * 260 * side
	bust.frame.Position = UDim2.new(0, math.floor(x - 235 - go), 1, -212 - 462)
	slab.Position = UDim2.new(0, math.floor(x - go * 2.2), 0.5, 0)
	slit.Position = UDim2.new(0, math.floor(x + side * 172 - go * 3), 0.5, 0)
	local w = plate.Size.X.Offset
	plate.Position = UDim2.new(0, math.floor((if side > 0 then margin - 14 else Ui.size.X - margin - w + 14) - go * 0.5), 1, -240)
end

--- Somebody has the screen.
function Talk.open(): boolean
	return #lines > 0
end

local function start()
	local l = lines[at]
	local who: string = l.who
	local p = Rules.PEOPLE[who]
	local before = lines[at - 1]
	t, shown = 0, 0
	local words = Words.line(l.say)
	letters = utf8.len(words) or #words
	say.Text = words
	say.MaxVisibleGraphemes = if Talk.calm then -1 else 0
	shown = if Talk.calm then letters else 0
	if not before or before.who ~= who then
		side = if who == "ellis" then 1 else -1
		local c = colour(who)
		slab.BackgroundColor3, slit.BackgroundColor3, edge.BackgroundColor3, plate.BackgroundColor3 = c, c, c, c
		plateSay.Text = p.name
		plate.Size = UDim2.fromOffset(#p.name * 17 + 62, 50)
		bust:show(who, Talk.tier, side)
		slide = 1
		Audio.play("swish", { gain = 0.5, vary = 0.05 })
	end
	place()
end

local function finish()
	if #lines == 0 then
		return
	end
	local f = done
	lines = {}
	done = nil
	meet.Visible = false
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
		say.MaxVisibleGraphemes = -1
		t = letters / TYPE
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
touch.Activated:Connect(Talk.next)
skip.Activated:Connect(Talk.skip)
--- A press while a conversation is open. True if it was used.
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
--- He has put the keyboard down and picked up a pad, or the other way round.
function Talk.device()
	keys.Text = if Words.device == "touch" then "Tap to go on" else `{Words.say("light")} to go on, {Words.say("heavy")} to skip`
end

function Talk.meet(list: { Line }, after: () -> ())
	Talk.drop()
	lines = table.clone(list)
	done = after
	at, age = 1, 0
	skip.Text = if Talk.together then "Ready" else "Skip"
	Talk.device()
	meet.Visible = true
	start()
end

--- Something on his phone, or on his mind. `hold` waits that long first, in seconds.
function Talk.note(l: Line, hold: number?)
	table.insert(notes, { who = l.who, say = Words.line(l.say), hold = hold or 0 })
end
local function put(n: { who: string, say: string })
	local c = colour(n.who)
	noteBar.BackgroundColor3 = c
	noteName.TextColor3 = c
	noteName.Text = Rules.PEOPLE[n.who].name
	noteSay.Text = n.say
	noteFace:show(n.who, Talk.tier, 1)
	local rows = math.max(2, math.ceil(#n.say * 10.6 / 362))
	note.Size = UDim2.fromOffset(480, 44 + rows * 24)
	noteLife = 2.6 + #n.say * 0.062
	noteT = noteLife
	note.Visible = true
	if n.who ~= "ellis" then
		Audio.play("buzz", { gain = 0.55, vary = 0 })
	end
end
--- Shouted across the street in the middle of a fight.
function Talk.bark(who: string, text: string)
	barkEdge.Color = colour(who)
	barkEyes:show(who, nil, -1)
	barkSay.Text = text
	bark.Size = UDim2.fromOffset(math.max(380, 220 + #text * 14.5), 62)
	barkT = 2.7
	bark.Visible = true
end
--- Parts of the screen covered by words, so that floating numbers can keep off them.
function Talk.rooms(): { Rect }
	local list = {}
	if noteT > 0 then
		table.insert(list, Rect.new(0, note.Position.Y.Offset - 6, 500, note.Position.Y.Offset + note.Size.Y.Offset + 6))
	end
	if barkT > 0 then
		local w = bark.Size.X.Offset / 2
		table.insert(list, Rect.new(Ui.size.X / 2 - w, 120, Ui.size.X / 2 + w, 196))
	end
	return list
end

-- ---------------------------------------------------------------- a few lines on a dark screen
local back: Frame = Ui.make("Frame", black, { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) })
local low: Frame = Ui.make("Frame", black, { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.5) })
Ui.make("UIGradient", low, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.25), NumberSequenceKeypoint.new(1, 0) }) })
local told = Ui.text(black, 0, 0, 100, 160, "", 43, Ui.CREAM, 0, Ui.BODY)
told.AnchorPoint = Vector2.new(0.5, 0.5)
told.TextWrapped = true
local press = Ui.text(black, 0, 0, 400, 30, "", 21, Ui.SOFT, 0, Ui.BODY)
press.AnchorPoint = Vector2.new(0.5, 1)
press.Position = UDim2.new(0.5, 0, 1, -26)
local tap: TextButton = Ui.make("TextButton", black, { BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), AutoButtonColor = false, ZIndex = 9 })
local tale: { string } = {}
local taleAt, taleT, taleStay, taleOut = 0, 0, 0, 0
local taleDone: (() -> ())? = nil
local scene = false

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
		taleOut = 0.4
		if f then
			f()
		end
		return
	end
	told.Text = s
	taleT = 0
	taleStay = 1.5 + #s * 0.052 + (if scene and taleAt == 1 then 1.4 else 0)
	if taleAt == 1 then
		Audio.play("swish", { gain = 0.25, rate = 0.7 })
	end
end
function Talk.turn()
	-- the press that opened this must not also turn its first page
	if #tale > 0 and taleT > 0.25 then
		turn()
	end
end
tap.Activated:Connect(Talk.turn)
--- Each line replaces the one before. `over` leaves the picture showing above them.
function Talk.tell(list: { string }, over: boolean, after: () -> ())
	tale = list
	taleAt, taleOut, scene = 0, 0, over
	taleDone = after
	back.Visible = not over
	back.BackgroundTransparency = 0
	low.Visible = over
	told.Position = if over then UDim2.new(0.5, 0, 1, -130) else UDim2.fromScale(0.5, 0.48)
	told.Size = UDim2.new(1, -160, 0, 120)
	press.Text = if Words.device == "touch" then "Tap" elseif Words.device == "pad" then "Any button" else "Any key"
	press.Visible = true
	tap.Visible = true
	black.Visible = true
	turn()
end

-- ---------------------------------------------------------------- every frame
--- Not called while the game is paused, so a pause never eats a line.
function Talk.update(dt: number)
	if #tale > 0 then
		taleT += dt
		told.TextTransparency = 1 - math.clamp(taleT / 0.5, 0, 1)
		if taleT > taleStay then
			turn()
		end
	elseif taleOut > 0 then
		taleOut -= dt
		local k = math.clamp(taleOut / 0.4, 0, 1)
		back.BackgroundTransparency = 1 - k
		told.TextTransparency = 1 - k
		press.Visible = false
		tap.Visible = false
		low.Visible = false
		if taleOut <= 0 then
			black.Visible = false
		end
	end
	if #lines > 0 then
		age += dt
		t += dt
		if slide > 0 then
			slide = math.max(0, slide - dt * 4.5)
			place()
		end
		local l = lines[at]
		if shown < letters then
			local want = math.min(letters, math.floor(t * TYPE))
			if want > shown then
				-- one click for every third letter
				if want // 3 ~= shown // 3 then
					Audio.play("blip", { gain = 0.16, rate = VOICE[l.who] or 1, vary = 0.07 })
				end
				shown = want
				say.MaxVisibleGraphemes = if want >= letters then -1 else want
			end
			more.Visible = false
		else
			more.Visible = Talk.calm or math.floor(t * 2.6) % 2 == 0
			if t > letters / TYPE + linger(l.say) then
				Talk.next()
			end
		end
		return
	end
	if barkT > 0 then
		barkT -= dt
		local k = math.min(math.clamp((2.7 - barkT) / 0.16, 0, 1), math.clamp(barkT / 0.16, 0, 1))
		bark.Position = UDim2.new(0.5, if Talk.calm then 0 else math.floor((1 - out(k)) * 300), 0, 128)
		bark.Visible = barkT > 0
	end
	if noteT > 0 then
		noteT -= dt
		local k = math.min(math.clamp((noteLife - noteT) / 0.22, 0, 1), math.clamp(noteT / 0.22, 0, 1))
		note.Position = UDim2.fromOffset(if Talk.calm then 14 else math.floor(14 - (1 - out(k)) * 520), Talk.from)
		note.Visible = noteT > 0
		return
	end
	local n = notes[1]
	if not n then
		return
	end
	n.hold -= dt
	if n.hold > 0 or Talk.wait then
		return
	end
	table.remove(notes, 1)
	put(n)
end

--- Messages and shouts go, whatever they were.
function Talk.drop()
	table.clear(notes)
	noteT, barkT = 0, 0
	note.Visible = false
	bark.Visible = false
end
--- The stage has gone, and whoever was speaking with it.
function Talk.clear()
	Talk.drop()
	lines = {}
	done = nil
	Talk.wait = false
	meet.Visible = false
	if #tale > 0 then
		tale = {}
		taleDone = nil
		black.Visible = false
	end
end
--- His suit, when friends have their own.
function Talk.suit(look: any)
	for _, p in { noteFace, bust } do
		p.suit = look
		p.who = ""
		local s = p.sitters.hero
		if s then
			s.body:destroy()
			p.sitters.hero = nil :: any
		end
	end
end

return Talk
