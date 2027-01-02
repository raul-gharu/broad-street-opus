--!strict
--[[
	One moment of a shared fight, small enough to send thirty times a second: where everybody is, what they are doing, and
	everybody's own gauges. The server writes it out of the real thing. Each player's device has a world of its own that is
	never played, only overwritten with what arrives, so everything that draws a fight works the same either way.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sheets: any = (require :: any)(ReplicatedStorage:WaitForChild("Art"):WaitForChild("Sheets"))
local Rules: any = (require :: any)(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Main"))

local Pack = {}

--- A message that may go missing has to be shorter than this. Anything longer goes the slow, certain way.
Pack.LIMIT = 900

-- ---------------------------------------------------------------- names, as numbers
-- both ends work these out from the same tables, so they always agree
local function numbered(list: { string }): { [string]: number }
	local out: { [string]: number } = {}
	for i, v in list do
		out[v] = i
	end
	return out
end
local function keys(t: any): { string }
	local out: { string } = {}
	for k in t do
		table.insert(out, k)
	end
	table.sort(out)
	return out
end

local KINDS = keys(Rules.FOES)
table.insert(KINDS, "hero")
local STATES = {
	"idle", "walk", "run", "attack", "air", "airattack", "land", "dash", "hurt", "fall", "down", "getup", "dead", "clinch", "held", "throw",
	"shoot", "gunfu", "toss", "focus", "pickup", "win", "enter", "dazed", "act",
}
local PHASES = { "advance", "fight", "bossintro", "boss", "won", "clear", "down" }
-- of everything a boss can be up to, these are the ones that are drawn differently
local PATTERNS = { "", "counter", "whirl", "coil", "guard" }
local HAZARDS = { "shock", "tile", "bolt", "volley", "tram" }
local PICKUPS = keys(Rules.PICKUPS)
local KIND, STATE, PHASE, PATTERN, HAZARD, PICKUP = numbered(KINDS), numbered(STATES), numbered(PHASES), numbered(PATTERNS), numbered(HAZARDS), numbered(PICKUPS)

local ANIMS: { [string]: { string } } = {}
local ANIM: { [string]: { [string]: number } } = {}
for _, k in KINDS do
	ANIMS[k] = keys(Sheets.sheets[k].anims)
	ANIM[k] = numbered(ANIMS[k])
end
-- what the last move was called
local TAGS: { string } = { "" }
local ARTS: { string } = { "" }
do
	local art: { [string]: string } = {}
	for _, m in Rules.HERO_MOVES do
		if m.label then
			art[m.label] = m.art or ""
		end
	end
	for _, label in keys(art) do
		table.insert(TAGS, label)
		table.insert(ARTS, art[label])
	end
end
local TAG = numbered(TAGS)

-- ---------------------------------------------------------------- writing
local page = buffer.create(8192)
local at = 0
local function u8(v: number)
	buffer.writeu8(page, at, math.clamp(math.round(v), 0, 255))
	at += 1
end
local function i8(v: number)
	buffer.writei8(page, at, math.clamp(math.round(v), -128, 127))
	at += 1
end
local function u16(v: number)
	buffer.writeu16(page, at, math.clamp(math.round(v), 0, 65535))
	at += 2
end
local function i16(v: number)
	buffer.writei16(page, at, math.clamp(math.round(v), -32768, 32767))
	at += 2
end
local function u32(v: number)
	buffer.writeu32(page, at, math.clamp(math.round(v), 0, 4294967295))
	at += 4
end
-- a place along the street or across it, to an eighth of a pixel. It can be a little off the end
local function spot(v: number)
	u16((v + 400) * 8)
end

local function mine(w: any)
	u8(w.focus)
	u8(w.focusT / 2)
	u16(w.combo)
	u8(w.comboT)
	u16(w.bestCombo)
	u8(w.rank)
	u8(if w.armed then w.ammo else 255)
	u32(w.score)
	u16(w.damageTaken)
	u8(w.continues)
	u8(TAG[w.tag] or 1)
end

local function person(f: any, tier: number, focus: boolean, primed: boolean)
	u16(f.id)
	u8(KIND[f.kind])
	u8(STATE[f.state] or 1)
	u8(ANIM[f.kind][f.anim] or 0)
	u16(f.animT * 8 % 65536)
	spot(f.x)
	spot(f.y)
	u16(f.z * 16)
	i8(f.vx * 8)
	i8(f.vy * 8)
	local sight: any = nil
	if f.state == "act" then
		sight = if f.boss then Rules.bossBeads(f) else Rules.bead(f)
	end
	u8((if f.face > 0 then 1 else 0) + (if f.invuln > 0 then 2 else 0) + (if focus then 4 else 0) + (if primed then 8 else 0) + tier * 16 + (if sight then 64 else 0) + (if sight and sight.locked then 128 else 0))
	u8(f.flash)
	u8(f.t)
	u16(f.hp / f.max * 65535)
	u8(PATTERN[f.ai.pattern] or 0)
	if sight then
		local slopes = sight.slopes or { sight.slope }
		u8(#slopes)
		for _, s in slopes do
			i16(s * 8192)
		end
	end
	if f.boss then
		u8(f.ai.phase)
		u8(f.ai.tick)
		u8(f.ai.step)
		u8(f.ai.posture)
	end
end

--- `fight` tells one fight's messages from the next one's, and `clock` is how long it has been going, in seconds.
function Pack.write(w: any, fight: number, clock: number): buffer
	at = 0
	u8(fight)
	u32(clock * 1000)
	u32(w.tick)
	u8(PHASE[w.phase] or 1)
	i8(w.zone)
	i8(w.wave)
	u8((if w.lit then 1 else 0) + (if w.slow > 0 then 2 else 0))
	u16(w.cam * 8)
	u16(w.camMax * 8)
	u16(if w.boss then w.boss.id else 0)
	local seats = #w.heroes
	local tiers, focused, primed = {}, {}, {}
	u8(seats)
	for i = 1, seats do
		w:as(i - 1)
		mine(w)
		tiers[i], focused[i], primed[i] = w.tier, w.focusT > 0, w.primed > 0
	end
	local n = at
	local count = 0
	u8(0)
	for _, f in w.fighters do
		local who = if f.kind == "hero" then f.ai.who + 1 else 0
		-- somebody who has gone home is not shown
		if who > 0 and w.empty[who] then
			continue
		end
		person(f, tiers[who] or 0, focused[who] == true, primed[who] == true)
		count += 1
	end
	buffer.writeu8(page, n, count)
	-- four pieces of furniture to a byte
	local props = w.props
	u8(#props)
	for i = 1, #props, 4 do
		local v = 0
		for j = 0, 3 do
			local p = props[i + j]
			if p then
				v += p.state * 4 ^ j
			end
		end
		u8(v)
	end
	n, count = at, 0
	u8(0)
	for _, p in w.pickups do
		if w:onScreen(p.x, 120) then
			u16(p.id)
			u8(PICKUP[p.kind])
			spot(p.x)
			spot(p.y)
			u8(p.z * 4)
			count += 1
		end
	end
	buffer.writeu8(page, n, count)
	u8(#w.shots)
	for _, s in w.shots do
		u16(s.id)
		spot(s.x)
		spot(s.y)
		u8(s.z)
		i8(s.vx * 8)
		u8(s.t)
	end
	u8(#w.hazards)
	for _, z in w.hazards do
		u16(z.id)
		u8(HAZARD[z.kind])
		spot(z.x)
		spot(z.y)
		i8(z.vx * 8)
		u16(z.t)
		u16(z.at)
		u8(z.r)
	end
	local out = buffer.create(at)
	buffer.copy(out, 0, page, 0, at)
	return out
end

--- Which fight this belongs to, and when it was, in seconds since that began.
function Pack.stamp(b: buffer): (number, number)
	return buffer.readu8(b, 0), buffer.readu32(b, 1) / 1000
end

-- ---------------------------------------------------------------- reading
local from: buffer = page
local function ru8(): number
	at += 1
	return buffer.readu8(from, at - 1)
end
local function ri8(): number
	at += 1
	return buffer.readi8(from, at - 1)
end
local function ru16(): number
	at += 2
	return buffer.readu16(from, at - 2)
end
local function ri16(): number
	at += 2
	return buffer.readi16(from, at - 2)
end
local function ru32(): number
	at += 4
	return buffer.readu32(from, at - 4)
end
local function rspot(): number
	return ru16() / 8 - 400
end

--- Overwrite a world with what has arrived. Everything it had is kept as where things were a moment ago. `seat` starts at 1.
function Pack.read(b: buffer, w: any, seat: number, known: { [number]: any })
	from, at = b, 5
	w.tick = ru32()
	w.phase = PHASES[ru8()]
	w.zone = ri8()
	w.wave = ri8()
	local bits = ru8()
	w.lit = bit32.btest(bits, 1)
	w.slow = if bit32.btest(bits, 2) then 1 else 0
	w.camPrev = w.cam
	w.cam = ru16() / 8
	w.camMax = ru16() / 8
	local boss = ru16()
	for i = 1, ru8() do
		local focus, focusT, combo, comboT, best, rank, ammo, score, damage, continues, tag = ru8(), ru8() * 2, ru16(), ru8(), ru16(), ru8(), ru8(), ru32(), ru16(), ru8(), ru8()
		if i == seat then
			w.focus, w.focusT, w.combo, w.comboT, w.bestCombo, w.rank = focus, focusT, combo, comboT, best, rank
			w.armed, w.ammo = ammo < 255, if ammo < 255 then ammo else 0
			w.score, w.damageTaken, w.continues = score, damage, continues
			w.tag, w.tagArt = TAGS[tag] or "", ARTS[tag] or ""
		end
	end
	local fighters = {}
	local now: { [number]: boolean } = {}
	for _ = 1, ru8() do
		local id, kind, state, anim, animT, x, y, z, vx, vy, flags, flash, t, hp, pattern =
			ru16(), KINDS[ru8()], STATES[ru8()], ru8(), ru16() / 8, rspot(), rspot(), ru16() / 16, ri8() / 8, ri8() / 8, ru8(), ru8(), ru8(), ru16() / 65535, ru8()
		local f = known[id]
		if not f then
			f = w:make(kind, x, y)
			f.id = id
			f.pz = z
			known[id] = f
		else
			f.px, f.py, f.pz = f.x, f.y, f.z
		end
		now[id] = true
		f.x, f.y, f.z, f.vx, f.vy = x, y, z, vx, vy
		f.state, f.animT, f.flash, f.t = state, animT, flash, t
		f.anim = ANIMS[kind][anim] or "idle"
		f.hp = f.max * hp
		f.face = if bit32.btest(flags, 1) then 1 else -1
		f.invuln = if bit32.btest(flags, 2) then 1 else 0
		f.focusT = if bit32.btest(flags, 4) then 1 else 0
		f.primed = if bit32.btest(flags, 8) then 1 else 0
		f.tier = bit32.extract(flags, 4, 2)
		f.ai.pattern = PATTERNS[pattern] or "other"
		-- false means he is not aiming at anybody, which is not the same as not knowing
		f.sight = false
		if bit32.btest(flags, 64) then
			local slopes = {}
			for i = 1, ru8() do
				slopes[i] = ri16() / 8192
			end
			f.sight = { locked = bit32.btest(flags, 128), slopes = slopes }
		end
		if f.boss then
			f.ai.phase, f.ai.tick, f.ai.step, f.ai.posture = ru8(), ru8(), ru8(), ru8()
		end
		table.insert(fighters, f)
	end
	for id, f in known do
		if not now[id] and f.kind ~= "hero" then
			known[id] = nil
		end
	end
	w.fighters = fighters
	w.boss = if boss > 0 then known[boss] else nil
	w.tier = w.hero.tier or 0
	w.primed = w.hero.primed or 0
	local props = w.props
	local n = ru8()
	for i = 1, n, 4 do
		local v = ru8()
		for j = 0, 3 do
			local p = props[i + j]
			if p then
				p.state = bit32.extract(v, j * 2, 2)
				if p.shake > 0 then
					p.shake -= 1
				end
			end
		end
	end
	local pickups = {}
	local old: { [number]: any } = {}
	for _, p in w.pickups do
		old[p.id] = p
	end
	for _ = 1, ru8() do
		local id, kind, x, y, z = ru16(), PICKUPS[ru8()], rspot(), rspot(), ru8() / 4
		local p = old[id] or { id = id, kind = kind, x = x, y = y, z = z, px = x, pz = z, t = 0 }
		p.px, p.pz = p.x, p.z
		p.x, p.y, p.z = x, y, z
		table.insert(pickups, p)
	end
	w.pickups = pickups
	table.clear(old)
	for _, s in w.shots do
		old[s.id] = s
	end
	local shots = {}
	for _ = 1, ru8() do
		local id, x, y, z, vx, t = ru16(), rspot(), rspot(), ru8(), ri8() / 8, ru8()
		local s = old[id] or { id = id, x = x }
		s.px = s.x
		s.x, s.y, s.z, s.vx, s.t = x, y, z, vx, t
		table.insert(shots, s)
	end
	w.shots = shots
	table.clear(old)
	for _, z in w.hazards do
		old[z.id] = z
	end
	local hazards = {}
	for _ = 1, ru8() do
		local id, kind, x, y, vx, t, when, r = ru16(), HAZARDS[ru8()], rspot(), rspot(), ri8() / 8, ru16(), ru16(), ru8()
		local z = old[id] or { id = id, kind = kind, x = x, r = r }
		z.px = z.x
		z.x, z.y, z.vx, z.t, z.at = x, y, vx, t, when
		table.insert(hazards, z)
	end
	w.hazards = hazards
end

return Pack
