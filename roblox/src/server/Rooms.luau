--!strict
--[[
	Fights shared by up to four people. The real one happens here: players send what they are pressing, and get back where
	everybody is. Nothing a player sends can do more than press a button or choose a street.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Pack = require(Shared.Pack)
local Rules: any = (require :: any)(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Main"))

local Rooms = {}

local MOST = 4
local LEVELS = { easy = true, normal = true, hard = true } :: { [string]: boolean }
local BUTTONS = { "light", "heavy", "jump", "dash", "shoot", "focus" }
local EVERY = 1 / 30 -- seconds between one picture of the fight and the next
local PATIENCE = 10 -- seconds to wait for a slow device to build the street
local LONGEST = 45 -- seconds a conversation can hold everybody up
local LIE = 4 -- seconds on the floor when nobody is left standing

type Press = { bits: number, x: number, y: number }
type Seat = { player: Player?, name: string, now: Press, queue: { Press }, ready: boolean, talked: boolean }
type Room = {
	id: number, members: { Player }, difficulty: string, stage: number,
	world: any, seats: { Seat }, fight: number, going: boolean, clock: number, acc: number, sent: number, wait: number, talk: number?, down: number, news: { any },
}

local rooms: { [number]: Room } = {}
local home: { [Player]: Room } = {}
local looking: { [Player]: boolean } = {}
local nextId = 1
local stale = false

--- What to call somebody. The game's lettering has the English alphabet and no more, and every user name fits that.
local function called(p: Player): string
	return if p.DisplayName:match("^[%w%p ]+$") then p.DisplayName else p.Name
end

-- ---------------------------------------------------------------- telling people about it
local function describe(r: Room, player: Player): any
	local names = {}
	for i, p in r.members do
		names[i] = called(p)
	end
	return { id = r.id, host = names[1] or "", stage = r.stage, difficulty = r.difficulty, names = names, playing = r.world ~= nil, mine = home[player] == r, leads = r.members[1] == player }
end
local function inform(r: Room)
	stale = true
	for _, p in r.members do
		Net.room:FireClient(p, "room", describe(r, p))
	end
end
local function list(player: Player)
	local out: { any } = {}
	for _, r in rooms do
		table.insert(out, describe(r, player))
	end
	table.sort(out, function(a: any, b: any): boolean
		return a.id < b.id
	end)
	Net.room:FireClient(player, "rooms", out)
end

-- ---------------------------------------------------------------- coming and going
local function leave(player: Player)
	local r = home[player]
	if not r then
		return
	end
	home[player] = nil
	local i = table.find(r.members, player)
	if i then
		table.remove(r.members, i)
	end
	for n, s in r.seats do
		if s.player == player then
			s.player = nil
			if r.world then
				r.world:leave(n - 1)
			end
		end
	end
	if #r.members == 0 then
		rooms[r.id] = nil
		stale = true
	else
		inform(r)
	end
end

local function open(player: Player, difficulty: string)
	leave(player)
	local r: Room = {
		id = nextId, members = { player }, difficulty = difficulty, stage = 1, world = nil, seats = {}, fight = 0, going = false, clock = 0, acc = 0, sent = 0, wait = 0, talk = nil, down = 0, news = {},
	}
	nextId += 1
	rooms[r.id] = r
	home[player] = r
	looking[player] = nil
	inform(r)
end

local function join(player: Player, id: number)
	local r = rooms[id]
	local no = if not r then "That fight has finished." elseif r.world then "That fight has already started." elseif #r.members >= MOST then "That fight is full." else nil
	if no or home[player] == r then
		if no then
			Net.room:FireClient(player, "shut", no)
		end
		return
	end
	leave(player)
	table.insert(r.members, player)
	home[player] = r
	looking[player] = nil
	inform(r)
end

local function start(player: Player, stage: number, difficulty: string)
	local r = home[player]
	if not r or r.members[1] ~= player or r.world then
		return
	end
	r.stage, r.difficulty = stage, difficulty
	r.seats = {}
	local names = {}
	for i, p in r.members do
		names[i] = called(p)
		r.seats[i] = { player = p, name = names[i], now = { bits = 0, x = 0, y = 0 }, queue = {}, ready = false, talked = false }
	end
	r.world = Rules.newWorld({ stage = Rules.STAGES[stage], difficulty = difficulty, seed = math.random(1, 65535), zone = 0, talks = true, players = #r.members })
	r.fight = (r.fight + 1) % 256
	r.going, r.clock, r.acc, r.sent, r.wait, r.talk, r.down = false, 0, 0, 0, 0, nil, 0
	r.news = {}
	for i, p in r.members do
		Net.room:FireClient(p, "begin", { fight = r.fight, stage = stage, difficulty = difficulty, seat = i, names = names })
	end
	stale = true
end

-- ---------------------------------------------------------------- the fight
--- What he is pressing at this step. A tap that came and went between two steps still counts.
local function press(s: Seat): any
	local q = s.queue
	local bits = 0
	if #q > 0 then
		repeat
			s.now = table.remove(q, 1) :: Press
			bits = bit32.bor(bits, s.now.bits)
		until #q <= 2
	else
		bits = s.now.bits
	end
	local pad: any = { x = s.now.x / 100, y = s.now.y / 100 }
	for i, b in BUTTONS do
		pad[b] = s.player ~= nil and bit32.btest(bits, 2 ^ (i - 1))
	end
	if not s.player then
		pad.x, pad.y = 0, 0
	end
	return pad
end

-- each player's device works these out for itself from his own gauges
local OWN = { rank = true, tier = true, focusready = true, move = true } :: { [string]: boolean }
local function note(r: Room, e: any)
	if OWN[e.e] then
		return
	end
	-- the one thing that happens all the time, without the parts nobody needs
	table.insert(r.news, if e.e == "swing" then { e = "swing", kind = e.kind, heavy = e.heavy, hero = e.hero } else e)
end

local function everyone(r: Room, what: "ready" | "talked"): boolean
	for _, s in r.seats do
		if s.player and not (s :: any)[what] then
			return false
		end
	end
	return true
end

local function send(r: Room, certain: boolean)
	local b = Pack.write(r.world, r.fight, r.clock)
	for _, s in r.seats do
		if s.player then
			if certain or buffer.len(b) > Pack.LIMIT then
				Net.news:FireClient(s.player, b)
			else
				Net.snap:FireClient(s.player, b)
			end
		end
	end
end

local function step(r: Room, dt: number)
	local w = r.world
	if not r.going then
		r.wait += dt
		if everyone(r, "ready") or r.wait > PATIENCE then
			r.going = true
			send(r, true)
		end
		return
	end
	r.clock += dt
	r.acc += math.min(dt, 0.1) * 60 * w:timeScale()
	local over = false
	while r.acc >= 1 and not over do
		r.acc -= 1
		local pads = {}
		for i, s in r.seats do
			pads[i] = press(s)
		end
		w:stepAll(pads)
		local events = w.events
		w.events = {}
		for _, e in events do
			note(r, e)
			if e.e == "talk" then
				r.talk = 0
				for _, s in r.seats do
					s.talked = false
				end
			elseif e.e == "clear" then
				over = true
			end
		end
	end
	local talk = r.talk
	if talk then
		r.talk = talk + dt
		if everyone(r, "talked") or talk > LONGEST then
			r.talk = nil
			w:endTalk()
		end
	end
	if w.phase == "down" then
		r.down += dt
		if r.down > LIE then
			w:revive()
		end
	else
		r.down = 0
	end
	r.sent += dt
	if r.sent >= EVERY - 0.004 or over then
		r.sent = 0
		send(r, over)
	end
	if #r.news > 0 then
		for _, s in r.seats do
			if s.player then
				Net.news:FireClient(s.player, r.fight, r.clock, r.news)
			end
		end
		r.news = {}
	end
	if over then
		-- everybody goes back to the room, to see how they did and to choose what is next
		r.world = nil
		r.seats = {}
		inform(r)
	end
end

-- ---------------------------------------------------------------- what players may ask for
local spent: { [Player]: number } = {}
--- A few at once is fine. A flood is not.
local function allowed(player: Player): boolean
	local n = spent[player] or 0
	spent[player] = n + 1
	return n < 12
end
local function level(v: any): string
	return if type(v) == "string" and LEVELS[v] then v else "normal"
end

local asks: { [string]: (player: Player, a: any, b: any) -> () } = {
	list = function(player)
		looking[player] = true
		list(player)
	end,
	enough = function(player)
		looking[player] = nil
	end,
	open = function(player, difficulty)
		open(player, level(difficulty))
	end,
	join = function(player, id)
		if type(id) == "number" then
			join(player, id)
		end
	end,
	leave = function(player)
		leave(player)
	end,
	start = function(player, stage, difficulty)
		if type(stage) == "number" and stage % 1 == 0 and Rules.STAGES[stage] then
			start(player, stage, level(difficulty))
		end
	end,
	ready = function(player)
		local r = home[player]
		for _, s in if r then r.seats else {} do
			if s.player == player then
				s.ready = true
			end
		end
	end,
	talked = function(player)
		local r = home[player]
		for _, s in if r then r.seats else {} do
			if s.player == player then
				s.talked = true
			end
		end
	end,
}

local function whole(v: any, lo: number, hi: number): boolean
	return type(v) == "number" and v % 1 == 0 and v >= lo and v <= hi
end

function Rooms.start()
	Net.room.OnServerEvent:Connect(function(player: Player, verb: any, a: any, b: any)
		local f = if type(verb) == "string" then asks[verb] else nil
		if f and allowed(player) then
			f(player, a, b)
		end
	end)
	Net.pad.OnServerEvent:Connect(function(player: Player, bits: any, x: any, y: any)
		local r = home[player]
		if not r or not r.world or not (whole(bits, 0, 63) and whole(x, -100, 100) and whole(y, -100, 100)) then
			return
		end
		for _, s in r.seats do
			if s.player == player then
				-- nobody can press buttons faster than the fight can hear them
				if #s.queue > 12 then
					table.remove(s.queue, 1)
				end
				table.insert(s.queue, { bits = bits, x = x, y = y })
			end
		end
	end)
	local slow = 0
	RunService.Heartbeat:Connect(function(dt: number)
		for _, r in rooms do
			if r.world then
				step(r, dt)
			end
		end
		slow += dt
		if slow > 0.4 then
			slow = 0
			for p, n in spent do
				spent[p] = math.max(0, n - 3)
			end
			if stale then
				stale = false
				for p in looking do
					list(p)
				end
			end
		end
	end)
end

--- Somebody has left the server altogether.
function Rooms.gone(player: Player)
	leave(player)
	looking[player] = nil
	spent[player] = nil
end

return Rooms
