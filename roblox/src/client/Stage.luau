--!strict
--[[
	A fight on the screen: it asks for the next moment of the game, turns everything that happened into pictures and sound,
	and teaches the first few moves. Where the fight is worked out, here or on the server, is somebody else's business: see
	Local.luau and Mirror.luau.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Mood = require(Shared.Mood)
local Words = require(Shared.Words)
local Audio = require(script.Parent.Audio)
local Cues = require(script.Parent.Cues)
local Hud = require(script.Parent.Hud)
local Pads = require(script.Parent.Pads)
local Store = require(script.Parent.Store)
local Talk = require(script.Parent.Talk)
local Ui = require(script.Parent.Ui)
local ViewModule = require(script.Parent.View)
local Rules: any = (require :: any)(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Main"))

local Stage = {}

--- Where a fight comes from. `go` moves it on and says how far the picture is between the last moment and the next.
export type Feed = {
	world: any,
	seat: number,
	names: { string }?,
	go: (dt: number, tick: () -> (), tell: (e: any) -> (), halted: () -> boolean) -> number,
	pad: (() -> ())?,
	talked: () -> (),
	stop: () -> (),
}
export type Acts = { down: () -> (), clear: (w: any) -> () }

--- Set while a menu is open.
Stage.frozen = false
--- For the tests: how many pictures have been drawn, and how many steps the game has taken.
Stage.count = { frames = 0, ticks = 0 }

local hex = Color3.fromHex
local view: ViewModule.View
local feed: Feed? = nil
local acts: Acts
local stage: any = nil
local told: { [string]: boolean } = {}
local lesson, lessonT = 0, 0
local over = false
local clock = 0
local flash, flashColour = 0, Color3.new(1, 1, 1)
local trauma = 0
local focusW, lowW, greyW = 0, 0, 0
local between = 0
local waiting = 0 -- seconds until the name of the street is shown
local lead = 0 -- seconds the camera stays with a beaten boss
local tools = Mood.tools()
local lastSmear = 0
local floored = false

-- the whole screen in one colour for a moment, and the edges of it when he is nearly done for or unstoppable
local glass = Ui.layer("Glass", 1, true)
local wash: Frame = Ui.make("Frame", glass, { BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) })
local edges: { Frame } = {}
for i, e in {
	{ UDim2.fromScale(0, 0), UDim2.fromScale(0.2, 1), 0 }, { UDim2.fromScale(0.8, 0), UDim2.fromScale(0.2, 1), 180 }, { UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.26), 90 }, { UDim2.fromScale(0, 0.74), UDim2.fromScale(1, 0.26), 270 },
} :: { { any } } do
	local f: Frame = Ui.make("Frame", glass, { Position = e[1], Size = e[2], BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false })
	Ui.make("UIGradient", f, { Rotation = e[3], Transparency = NumberSequence.new(0, 1) })
	edges[i] = f
end

local shade: { Frame } = {}
for i, e in { { UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.17), 90, 0.5 }, { UDim2.fromScale(0, 0.8), UDim2.fromScale(1, 0.2), 270, 0.28 } } :: { { any } } do
	local f: Frame = Ui.make("Frame", glass, { Position = e[1], Size = e[2], BackgroundColor3 = Color3.fromHex("08060e"), BackgroundTransparency = 0, BorderSizePixel = 0, Visible = false })
	Ui.make("UIGradient", f, { Rotation = e[3], Transparency = NumberSequence.new(e[4], 1) })
	shade[i] = f
end
local function shaded(on: boolean)
	for _, f in shade do
		f.Visible = on
	end
end

-- ---------------------------------------------------------------- shaking
local function hash(n: number): number
	local v = math.sin(n * 127.1 + 74.7) * 43758.5453
	return v - math.floor(v)
end
local function noise(t: number): number
	local i = math.floor(t)
	local f = t - i
	local u = f * f * (3 - 2 * f)
	return (hash(i) * (1 - u) + hash(i + 1) * u) * 2 - 1
end
local function shake(v: number)
	trauma = math.min(1, trauma + v)
end
local function burn(colour: string, a: number)
	if not Store.settings.reduceFlash then
		flash, flashColour = a, hex(colour)
	end
end

-- ---------------------------------------------------------------- the story
--- Whatever the story has to say at this point, once each time through. Nothing waits for it.
local function tell(at: string, hold: number)
	if not Store.settings.talk or told[at] then
		return
	end
	told[at] = true
	Talk.tier = (feed :: Feed).world.tier
	for _, n in Rules.STORY[stage.id].notes do
		local key = if type(n.at) == "table" then `{n.at[1]},{n.at[2]}` else tostring(n.at)
		if key == at then
			Talk.note(n, hold)
		end
	end
end

--- Put the camera where two people talking can both be seen.
local function pair(w: any)
	local b = w.boss
	if not b then
		return
	end
	local h = w.hero
	local wide = math.abs(b.x - h.x) / 16
	view:film({ at = view:at((b.x + h.x) / 2, (b.y + h.y) / 2, 66), far = math.clamp(wide * 1.15 + 7, 13, 25), tilt = math.rad(5), turn = math.rad(6), quick = 2.4 })
end

-- ---------------------------------------------------------------- what happened, as pictures
local function word(say: string, x: number, y: number, z: number, o: any?)
	view.fx:word(say, x, y, z, o)
end

-- the colour each boss leaves behind when they move too fast to see
local TRAIL: { [string]: string } = { anvil = "ff8a50", magpie = "50a0ff", sable = "b060ff", gauntlet = "9fd8d0", tempest = "40e090", alderman = "ffd060" }
local on: { [string]: (e: any, w: any) -> () } = {}

function on.hit(e, w)
	local fx = view.fx
	local heavy = e.weight ~= "light"
	if e.crit then
		fx:star(e.x, e.y, e.z, 3.6, "ffb040", "fff4d0")
		fx:flare(e.x, e.y, e.z, 16, "ff8a20", 3, 14)
		word(tostring(e.dmg), e.x, e.y, e.z + 26, { big = true, colour = "ffd24a", life = 40, rise = 44 })
		burn("ff6b28", 0.2)
	elseif e.onHero then
		fx:star(e.x, e.y, e.z, if heavy then 2.6 else 1.9, "ff5a48", "ffe0d8")
	else
		fx:star(e.x, e.y, e.z, if heavy then 2.7 else 1.7, if heavy then "ffd890" else "fff6e0")
	end
	if heavy then
		fx:sparks(e.x, e.y, e.z, if e.crit then 10 else 5, e.dir, if e.onHero then "ff7060" else "ffd070")
		fx:flare(e.x, e.y, e.z, 9, if e.onHero then "ff4030" else "ffc060", 1.6, 7)
	end
	if heavy or e.ko or math.random() < 0.35 then
		fx:sweat(e.x, e.y, e.z, e.dir, e.ko or e.crit)
	end
	if e.ko then
		fx:ping(e.x, e.y, e.z, if e.boss then 4 else 2.4, "ffffff")
		if e.boss then
			burn("ffffff", 0.75)
		end
	end
	if e.ko or e.crit then
		view.punch = math.max(view.punch, if e.ko then 1 else 0.6)
	end
	if e.onHero then
		if e.id == w.hero.id then
			Hud.heroHurt()
		end
	else
		local shared = (feed :: Feed).names ~= nil
		if not shared then
			Hud.comboUp()
		end
		for _, f in w.fighters do
			-- with friends about, only the ones near him are his
			if f.id == e.id and (not shared or math.abs(f.x - w.hero.x) < 120) then
				Hud.struck(f)
			end
		end
	end
end
--- His own count has gone up, when somebody else is doing the counting.
function on.combo()
	Hud.comboUp()
end
function on.block(e, w)
	view.fx:ping(e.x, e.y, e.z, 1.6, "9fe8ff")
	view.fx:sparks(e.x, e.y, e.z, 8, -e.dir, "9fe8ff")
	local b = w.boss
	-- off a forearm it only needs saying once; the spark says it after that
	if not b or b.ai.pattern ~= "guard" then
		word("Countered", e.x, e.y, 100, { colour = "9fe8ff" })
	elseif b.ai.step == 1 then
		word("Blocked", e.x, e.y, 112, { colour = "9fd8d0" })
	end
end
function on.guard(e)
	view.fx:ping(e.x, e.y, 66, 3, "ffe0a0")
	view.fx:sparks(e.x, e.y, 66, 14, 1, "ffe0a0")
	view.fx:sparks(e.x, e.y, 66, 14, -1, "ffe0a0")
	word("Guard broken", e.x, e.y, 112, { big = true, colour = "ffd24a", life = 54 })
end
function on.tell(e)
	local a = view:who(e.id)
	if a and e.heavy then
		a.tell = 16
	end
	view.fx:glint(e.x, e.y, e.z + 8, if e.heavy then 1.3 else 0.85, if e.heavy then "ff7a5a" else "ffffff")
end
local function wet(): boolean
	return (view.mood.wet or 0) > 0
end
function on.jump(e)
	view.fx:dust(e.x, e.y, if e.heavy then 5 else 2, if e.heavy then 1.2 else 0.8, wet())
end
function on.land(e)
	view.fx:dust(e.x - 8, e.y, 2, 0.8, wet())
	view.fx:dust(e.x + 8, e.y, 2, 0.8, wet())
end
function on.dash(e)
	view.fx:dust(e.x, e.y, 4, 1, wet())
end
function on.bodyfall(e)
	view.fx:dust(e.x - 14, e.y, 3, 1, wet())
	view.fx:dust(e.x + 14, e.y, 3, 1, wet())
	if e.heavy then
		shake(0.1)
	end
end
function on.step(e)
	view.fx:dust(e.x, e.y, 3, 1, wet())
	shake(0.05)
end
function on.perfect(e)
	view.fx:ping(e.x, e.y, 50, 3.4, "bfeaff")
	word("Perfect dodge", e.x, e.y, 104, { big = true, colour = "bfeaff", life = 54 })
	burn("80ccff", 0.13)
end
function on.clinch(e)
	view.fx:dust(e.x, e.y, 2, 0.7)
end
local function shooter(w: any, e: any): any
	local best, near = nil, math.huge
	for _, f in w.fighters do
		local d = math.abs(f.x - e.x) + math.abs(f.y - e.y) * 8
		if (if e.hero then f.kind == "hero" else f.kind == "gunman" or f.kind == "sable") and d < near then
			best, near = f, d
		end
	end
	return best and view:who(best.id)
end
function on.shot(e, w)
	local fx = view.fx
	local a = shooter(w, e)
	-- out of the end of the gun, and not out of thin air
	local x, z = e.x, e.z
	if a then
		x = (a.muzzle.X - view.origin.X) * 16
		z = (a.muzzle.Y - view.origin.Y) * 16
	end
	fx:star(x + e.dir * 5, e.y, z, 1.5, "ffd060", "ffffff")
	fx:flare(x, e.y, z, 13, "ffb040", 3.2, 6)
	fx:tracer(x, e.tx, e.y, z, e.hero)
	fx:casing(x - e.dir * 16, e.y, z, e.dir)
	fx:smoke(x + e.dir * 8, e.y, z, 0.35)
	shake(if e.hero then 0.14 else 0.08)
end
function on.prop(e)
	local stuff = Rules.PROPS[e.kind].stuff
	view.fx:debris(e.x, e.y, stuff, e.dir, if e.broke then 9 else 3)
	if stuff == "metal" then
		view.fx:sparks(e.x, e.y, 26, if e.broke then 9 else 4, e.dir)
	end
	view.fx:star(e.x - e.dir * 6, e.y, 28, 1.5, "fff6e0")
	if e.broke then
		view.fx:smoke(e.x, e.y, 14, 1)
		view:broke(e.id, e.dir)
	end
end
function on.pickup(e, w)
	local d = Rules.PICKUPS[e.kind]
	local label = stage.menu and stage.menu[e.kind] or d.label
	local good = if e.kind == "gun" or e.kind == "ammo" then "9fd4ff" elseif d.heal then "7df0b0" else "ffd24a"
	view.fx:glint(e.x, e.y, 20, 1.5, good)
	word(if d.heal then `{label} +{d.heal}` elseif d.score then `{label} +{d.score}` else label, e.x, e.y, 104, { colour = good, life = 70 })
	if e.kind == "gun" and w.armed then
		Hud.say(`{Words.say("shoot")} to fire. Up close it becomes a finisher. When it is empty, throw it.`, 6)
	end
end
function on.focus(e)
	if not e.on then
		return
	end
	local fx = view.fx
	fx:wave(e.x, e.y, 5, "ffb040")
	fx:ping(e.x, e.y, 46, 5, "ffc860")
	fx:flare(e.x, e.y, 46, 26, "ffa030", 4, 22)
	fx:sparks(e.x, e.y, 40, 12, 1)
	fx:sparks(e.x, e.y, 40, 12, -1)
	burn("ffc050", 0.3)
	Hud.hush()
end
function on.focusready(_, w)
	view.fx:ping(w.hero.x, w.hero.y, 48, 2.6, "ffd060")
end
function on.tier(e, w)
	if e.tier > 0 then
		view.fx:smoke(w.hero.x, w.hero.y, 50, 0.6, "b0a498")
	end
end
function on.rank()
	Hud.rankUp()
end
function on.wave(e)
	Hud.goOn = false
	if e.wave == 0 then
		Hud.card("", stage.zones[e.zone + 1].name, "", 1.5)
	end
	tell(`{e.zone},{e.wave}`, 0.9)
end
function on.zoneclear(e)
	tell(tostring(e.zone), 0.7)
end
function on.go()
	Hud.goOn = true
end
function on.bossintro(e, w)
	Hud.goOn = false
	Hud.hush()
	Talk.drop()
	Hud.bossCard(e.kind, stage.bossName, stage.bossTag, 2.7)
	-- the music drops to the far end of the street while they talk, and comes back with everything when they stop
	Audio.muffle(true)
	local at = w.camMax + Rules.VIEW_W - 130
	view:film({ at = view:at(at - 14, Rules.laneY(0.5), 62), far = 13, tilt = math.rad(3), turn = math.rad(14), quick = 1.5 })
end
function on.bossstart(_, w)
	Hud.endCine()
	Hud.hush()
	Audio.muffle(false)
	Audio.music(stage.id .. "boss")
	view:film(nil)
	if w.boss then
		Hud.setBoss(w.boss)
	end
end
function on.talk(_, w)
	Talk.tier = w.tier
	Hud.uncard()
	pair(w)
	Pads.active = false
	Pads.clear()
	local f = feed :: Feed
	local function over()
		if feed == f then
			Pads.clear()
			Pads.active = true
			f.talked()
			if f.names and #f.names > 1 then
				Hud.say("Waiting for the others", 40)
			end
		end
	end
	if Store.settings.talk then
		Talk.meet(Rules.STORY[stage.id].meet, over)
	else
		over()
	end
end
function on.bossphase(e)
	if Store.settings.talk then
		local said = Rules.STORY[stage.id].barks[e.turn]
		if said then
			Talk.bark(e.kind, Words.line(said))
		end
	end
	view.fx:wave(e.x, e.y, 6, "ff8070")
	view.fx:flare(e.x, e.y, 60, 26, "ff3020", 3.4, 24)
	burn("ff3326", 0.24)
end
function on.slam(e)
	view.fx:wave(e.x, e.y, e.r / 16, "ffd0a0")
	for i = 0, 7 do
		local t = i / 8 * math.pi * 2
		view.fx:dust(e.x + math.cos(t) * e.r * 0.7, e.y + math.sin(t) * e.r * 0.28, 2, 1.3, wet())
	end
	view.fx:debris(e.x, e.y, "mixed", 0, 8)
end
function on.charge(e)
	view.fx:dust(e.x - e.dir * 24, e.y, 5, 1.4, wet())
end
function on.crash(e, w)
	view.fx:star(e.x, e.y, 60, 3, "ffd890")
	view.fx:smoke(e.x, e.y, 30, 1.5)
	view.fx:debris(e.x, e.y, "mixed", 0, 8)
	if w.phase == "boss" then
		word("Open", e.x, e.y, 126, { big = true, life = 60 })
	end
end
function on.mark(e)
	view.fx:mark(e.x, e.y, e.r, e.ticks)
end
function on.lane(e)
	view.fx:band(e.x0, e.x1, e.y, 26, "ff2a20", 0.5, e.ticks + 10)
end
function on.counter(e)
	if e.on then
		view.fx:glint(e.x, e.y, 62, 2, "9fe8ff")
	end
end
function on.ghost(e, w)
	if clock - lastSmear > 0.03 then
		lastSmear = clock
		for _, f in w.fighters do
			if f.id == e.id then
				view:smear(f, TRAIL[stage.boss], 2)
			end
		end
	end
end
function on.crack(e)
	view.fx:fissure(e.x, e.y, e.dir)
	view.fx:dust(e.x - e.dir * 10, e.y, 1, 0.9, wet())
end
function on.tile(e)
	view.fx:star(e.x, e.y, 8, 1.6, "fff6e0")
	view.fx:dust(e.x, e.y, 4, 1, wet())
	view.fx:debris(e.x, e.y, "mixed", 0, 7)
end
function on.bolt(e)
	view.fx:lightning(e.x, e.y)
	view.fx:flare(e.x, e.y, 20, 26, "b8a8ff", 4, 14)
	view.fx:sparks(e.x, e.y, 6, 10, 1, "d8d0ff")
	view.fx:sparks(e.x, e.y, 6, 10, -1, "d8d0ff")
	burn("ccc2ff", 0.24)
end
function on.seize(e, w)
	if not e.on then
		Hud.hush()
		return
	end
	view.fx:star(e.x, e.y, 70, 2.4, "ffd890")
	-- only whoever he has hold of needs telling
	if math.abs(w.hero.x - e.x) < 90 and w.hero.state == "held" then
		Hud.say(`Tap {Words.say("light")} to break his grip`, 4)
	end
end
function on.pull(e)
	view.fx:gust(e.x, e.y, "bfffe0")
end
function on.scream(e)
	view.fx:ping(e.x, e.y, 82, 1.6, "ffb0c0")
end
function on.power(e)
	-- everything electric, all at once
	shake(if e.on then 0.3 else 0.2)
	if e.on then
		burn("ffe6ff", 0.3)
	end
end
function on.draw(e, w)
	local face = if w.boss then w.boss.face else 1
	view.fx:wave(e.x, e.y, 6, "ffe0a0")
	view.fx:glint(e.x + face * 20, e.y, 110, 2.4, "ffffff")
	view.fx:flare(e.x, e.y, 70, 28, "ffd080", 4, 30)
	view.fx:lightning(e.x + face * 18, e.y, 104)
end
function on.tram(e)
	if e.stage == "pass" then
		shake(0.35)
	elseif not Store.data.trammed then
		Store.data.trammed = true
		Store.save()
		Hud.say("Tram. Get off the rails at the back of the street", 4)
	end
end
function on.shake(e)
	shake(e.amount)
end
function on.revive(_, w)
	view.fx:wave(w.hero.x, w.hero.y, 4, "7df0b0")
end
function on.herodown()
	acts.down()
end
function on.ko(e, w)
	if not e.boss then
		return
	end
	Audio.music(nil)
	Talk.drop()
	lead = 2.6
	local b = w.boss
	if b then
		view:film({ at = view:at(b.x, b.y, 44), far = 15, tilt = math.rad(8), turn = math.rad(-10), quick = 5 })
	end
end
function on.clear(_, w)
	if not over then
		over = true
		Hud.hideBoss()
		acts.clear(w)
	end
end

local function happen(e: any)
	local w = (feed :: Feed).world
	local at: Vector3? = if e.x and e.y then view:at(e.x, e.y, e.z or 40) else nil
	Cues(e, w, at)
	local f = on[e.e]
	if f then
		f(e, w)
	end
end

-- ---------------------------------------------------------------- first-time lessons, one at a time
local KICKS = { spinkick = true, elbow = true, lowkick = true, roundhouse = true, flyknee = true, airkick = true } :: { [string]: boolean }
local function teach(w: any)
	if lesson == 0 then
		return
	end
	local function step(at: number, when: boolean, text: string)
		if lesson == at and when then
			Hud.say(text, 60)
			lesson = at + 0.5
			lessonT = w.tick
		end
	end
	local function next(at: number, when: boolean)
		-- done, or ignored for long enough that it is only in the way
		if lesson == at + 0.5 and (when or w.tick - lessonT > 60 * 11) then
			Hud.hush()
			lesson = at + 1
		end
	end
	local say = Words.say
	step(1, w.tick > 170, `Move with {say("move")}`)
	next(1, w.hero.x > 210)
	local seen = false
	for _, f in w:foes() do
		seen = seen or w:onScreen(f.x, -60)
	end
	step(2, seen, `{say("light")} to strike. Keep going and it chains`)
	next(2, w.combo >= 3)
	step(3, true, `{say("heavy")} kicks. End a chain with one`)
	local kicked = false
	for _, m in w.recent do
		kicked = kicked or KICKS[m] == true
	end
	next(3, kicked)
	step(4, w.phase == "fight" and w.wave > 0, `{say("dash")} dodges. Do it just as a blow lands`)
	next(4, w.hero.state == "dash")
	step(5, w.zone == 1 and w.phase == "fight", "Walk into someone to grab them")
	next(5, w.hero.state == "clinch")
	step(6, true, `{say("light")} for knees, {say("heavy")} to throw`)
	next(6, w.hero.state == "throw" or w.knees > 0 or w.zone > 1)
	step(7, w.focus >= 100, `Focus is full. {say("focus")} to let go`)
	next(7, w:focusOn())
	if lesson >= 8 or w.zone >= 3 then
		if lesson < 8 then
			Hud.hush()
		end
		lesson = 0
		Store.data.learned = true
		Store.save()
	end
end

-- ---------------------------------------------------------------- starting and stopping
function Stage.use(v: ViewModule.View)
	view = v
	view.fx.busy = function(): { Rect }
		local list = Hud.busy()
		for _, r in Talk.rooms() do
			table.insert(list, r)
		end
		return list
	end
	view.onTrain = function() end
	view.onThunder = function(near: number)
		if Store.settings.reduceFlash then
			return
		end
		flash, flashColour = 0.05 + 0.1 * near, hex("c0c8ff")
	end
end
function Stage.settings()
	local s = Store.settings
	Hud.calm = s.reduceFlash
	view.calm = s.reduceFlash
	view.fx.calm = s.reduceFlash
	Talk.calm = s.reduceShake
	Audio.set(s.music, s.sfx, s.mute)
end
function Stage.world(): any
	return feed and feed.world
end
function Stage.on(): boolean
	return feed ~= nil
end

function Stage.begin(from: Feed, to: Acts)
	Stage.stop()
	feed, acts = from, to
	local w = from.world
	stage = w.stage
	table.clear(told)
	over = false
	clock, flash, trauma, between, lead = 0, 0, 0, 0, 0
	focusW, lowW, greyW = 0, 0, 0
	Stage.frozen = false
	lesson = if stage.number == 1 and not Store.data.learned and w.zone < 0 and not from.names then 1 else 0
	view:go(stage.id)
	view:cast(stage, #w.heroes)
	local suit = ViewModule.suit(from.seat)
	Hud.begin(w, suit)
	Talk.suit(suit)
	Talk.from = 150 + (#w.heroes - 1) * 34
	Talk.together = from.names ~= nil
	Stage.settings()
	Audio.muffle(false)
	Audio.music(stage.id)
	Audio.air(stage.id)
	waiting = 0.25
	floored = false
	shaded(true)
	Pads.clear()
	Pads.active = true
	Pads.show(true)
end
function Stage.stop()
	local f = feed
	if not f then
		return
	end
	feed = nil
	f.stop()
	Talk.clear()
	Hud.close()
	view:clear()
	Pads.active = false
	Pads.clear()
	Pads.show(false)
	Audio.muffle(false)
	wash.BackgroundTransparency = 1
	shaded(false)
	for _, e in edges do
		e.Visible = false
	end
	local g = view.mood.grade
	tools.grade.Saturation, tools.grade.TintColor, tools.grade.Brightness = g.saturation, hex(g.tint), 0
end

-- ---------------------------------------------------------------- every frame
local function near(from: number, to: number, rate: number, dt: number): number
	return from + (to - from) * math.min(1, dt * rate)
end

local function colour(w: any, dt: number)
	local h = w.hero
	local won = w.phase == "won" or w.phase == "clear"
	focusW = near(focusW, if w:focusOn() then 1 else 0, 6, dt)
	lowW = near(lowW, if won then 0 else math.clamp((0.32 - h.hp / h.max) / 0.32, 0, 1), 5, dt)
	greyW = near(greyW, if h.state == "dead" or w.phase == "down" then 0.9 else 0, 3, dt)
	flash = math.max(0, flash - dt * 5.5)
	wash.BackgroundColor3 = flashColour
	wash.BackgroundTransparency = 1 - flash * 0.8
	local g = view.mood.grade
	tools.grade.Saturation = g.saturation * (1 - greyW) - greyW * 0.85 + focusW * 0.12 - lowW * 0.3
	tools.grade.TintColor = hex(g.tint):Lerp(hex("ffe2b0"), focusW * 0.5)
	tools.grade.Contrast = g.contrast + focusW * 0.06
	local beat = if Store.settings.reduceFlash then 0.7 else 0.6 + 0.4 * math.sin(clock * 7)
	local a = math.max(lowW * 0.5 * beat, focusW * 0.22)
	local tint = if lowW * 0.5 * beat > focusW * 0.22 then hex("d01020") else hex("ffa020")
	for _, e in edges do
		e.Visible = a > 0.01
		e.BackgroundTransparency = 1 - a
		e.BackgroundColor3 = tint
	end
end

--- Names over heads, and what to expect when he falls and the others do not.
local function together(w: any, names: { string })
	local up: { Vector2 } = {}
	for i, h in w.heroes do
		local a = view:who(h.id)
		if a and i <= #names and h.state ~= "dead" then
			local p, seen = view.fx:screen(a.floor + Vector3.new(0, h.h / 16 + 1.1, 0))
			-- shoulder to shoulder, one name goes above the other
			for _, q in up do
				if math.abs(q.X - p.X) < 96 and math.abs(q.Y - p.Y) < 24 then
					p = Vector2.new(p.X, q.Y - 24)
				end
			end
			table.insert(up, p)
			Hud.tag(i, if seen then names[i] else nil, p, h == w.hero)
		else
			Hud.tag(i, nil)
		end
	end
	local fallen = w.hero.state == "dead" and w.phase ~= "down"
	if fallen ~= floored then
		floored = fallen
		if fallen then
			Hud.say("You get up again if a friend stays standing", 9)
		else
			Hud.hush()
		end
	end
end

local function halted(): boolean
	return Stage.frozen or feed == nil
end

function Stage.frame(dt: number)
	local f = feed
	if not f then
		return
	end
	local w = f.world
	Stage.count.frames += 1
	clock += dt
	Talk.wait = Hud.carded()
	if waiting > 0 then
		waiting -= dt
		if waiting <= 0 then
			Hud.card(`Stage {stage.number}`, stage.name, stage.time, 2.5)
			-- once the name of the street has had its say
			if w.zone < 0 then
				tell("start", 2.5)
			end
		end
	end
	local k = 0
	if not Stage.frozen then
		between = f.go(dt, function()
			Stage.count.ticks += 1
			view:ticked(w)
		end, happen, halted)
		-- something that happened may have ended it
		if feed ~= f then
			return
		end
		k = dt * 60 * (if w.slow > 0 then 0.4 else 1)
		teach(w)
	end
	Pads.state(w.armed, w.focus >= 100 and not w:focusOn())
	local stepped = if Stage.frozen then 0 else dt
	Hud.update(w, stepped, f.names)
	Pads.veil(Hud.filming())

	-- with somebody beaten the camera stays on them for a moment, and then comes home
	if lead > 0 then
		lead -= stepped
		if lead <= 0 and w.phase ~= "bossintro" then
			view:film(nil)
		end
	end
	trauma = math.max(0, trauma - 1.7 * dt)
	local s = trauma * trauma * 9 * (if Store.settings.reduceShake then 0.18 else 1)
	local t = clock * 38
	local sx, sy = s * noise(t), s * 0.62 * noise(t + 97.3)
	local cam = w.camPrev + (w.cam - w.camPrev) * between
	view:draw(w, between, k)
	view:scenery((cam + Rules.VIEW_W / 2) / 16, stepped)
	view:aim(cam, sx, sy, dt, Words.device == "touch")
	if f.names then
		together(w, f.names)
	end
	view.fx:update(k)
	view:commit()
	colour(w, dt)
end

return Stage
