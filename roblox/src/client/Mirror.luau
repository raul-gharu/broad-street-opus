--!strict
--[[
	A fight that is being worked out on the server. What arrives is a moment late and not always evenly spaced, so it is
	shown a very little behind, and that little is adjusted to whatever the connection is like. To the rest of the game it
	looks exactly like Local.luau.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Pack = require(Shared.Pack)
local Pads = require(script.Parent.Pads)
local Rules: any = (require :: any)(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Main"))

local BUTTONS = { "light", "heavy", "jump", "dash", "shoot", "focus" }

export type Begin = { fight: number, stage: number, difficulty: string, seat: number, names: { string } }

return function(o: Begin): any
	local seat = o.seat
	-- a world of his own that never moves by itself: everything in it is written over by what arrives
	local w = Rules.newWorld({ stage = Rules.STAGES[o.stage], difficulty = o.difficulty, seed = 1, zone = 0, talks = true, players = #o.names })
	w:as(seat - 1)
	local known: { [number]: any } = {}
	for _, h in w.heroes do
		known[h.id] = h
	end

	local queue: { { clock: number, b: buffer } } = {}
	local news: { { clock: number, list: { any } } } = {}
	local now = -1 -- when the newest thing being shown happened
	local before = -1 -- and the one it is moving on from
	local head = 0 -- how far through the fight the picture is
	local low, slack = math.huge, 0.02
	local alive = true
	local said = ""
	local was = { rank = 0, tier = 0, focus = 0, combo = 0 }

	local feed: any = { world = w, seat = seat, names = o.names, delay = 0 }

	--- A moment of the fight has arrived.
	function feed.take(b: buffer)
		local fight, clock = Pack.stamp(b)
		if not alive or fight ~= o.fight or clock <= now then
			return
		end
		-- how late is this, next to the quickest there has been?
		local late = os.clock() - clock
		low = math.min(low + 0.0004, late)
		slack = math.max(slack * 0.985, math.min(0.25, late - low))
		local i = #queue
		while i > 0 and queue[i].clock > clock do
			i -= 1
		end
		if i == 0 or queue[i].clock < clock then
			table.insert(queue, i + 1, { clock = clock, b = b })
		end
	end
	--- So have some things that happened.
	function feed.hear(fight: number, clock: number, list: { any })
		if alive and fight == o.fight then
			table.insert(news, { clock = clock, list = list })
		end
	end

	local function press()
		local p = Pads.read() :: any
		local bits = 0
		for i, b in BUTTONS do
			if p[b] then
				bits += 2 ^ (i - 1)
			end
		end
		local x, y = math.round(p.x * 100), math.round(p.y * 100)
		local key = `{bits} {x} {y}`
		if key ~= said then
			said = key
			Net.pad:FireServer(bits, x, y)
		end
	end

	function feed.go(dt: number, tick: () -> (), tell: (e: any) -> (), halted: () -> boolean): number
		if now < 0 then
			if #queue == 0 then
				return 1
			end
			head = queue[1].clock
		end
		press()
		local newest = if #queue > 0 then queue[#queue].clock else now
		local want = 0.042 + slack
		local lead = newest - head
		feed.delay = lead
		if lead > 0.7 then
			-- it has been away. Catch up in one go
			head = newest - want
		else
			head += dt * (1 + math.clamp((lead - want) * 3, -0.4, 0.5))
		end
		head = math.min(head, newest)
		while #queue > 0 and head >= now do
			local next = table.remove(queue, 1) :: { clock: number, b: buffer }
			before = if now < 0 then next.clock else now
			now = next.clock
			Pack.read(next.b, w, seat, known)
			tick()
			while #news > 0 and news[1].clock <= now + 0.0005 do
				local n = table.remove(news, 1) :: { clock: number, list: { any } }
				for _, e in n.list do
					if e.e == "prop" then
						for _, p in w.props do
							if p.id == e.id then
								p.shake = 5
							end
						end
					end
					tell(e)
				end
			end
			-- his own gauges, which the server leaves to him
			if w.tier > was.tier then
				tell({ e = "tier", tier = w.tier })
			end
			if w.rank > was.rank then
				tell({ e = "rank", rank = w.rank })
			end
			if w.focus >= Rules.FOCUS.max and was.focus < Rules.FOCUS.max then
				tell({ e = "focusready" })
			end
			if w.combo > was.combo then
				tell({ e = "combo" })
			end
			was.tier, was.rank, was.focus, was.combo = w.tier, w.rank, w.focus, w.combo
			if halted() then
				break
			end
		end
		return if now > before then math.clamp((head - before) / (now - before), 0, 1) else 1
	end
	function feed.talked()
		Net.room:FireServer("talked")
	end
	function feed.stop()
		alive = false
		table.clear(queue)
		table.clear(news)
	end
	return feed
end
