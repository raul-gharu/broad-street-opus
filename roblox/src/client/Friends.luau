--!strict
--[[
	Playing with other people: the list of fights in this server, the room before one starts, and what to do when it is
	over. The fight itself is on the server, and Mirror.luau is this player's view of it.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Menus = require(script.Parent.Menus)
local Mirror = require(script.Parent.Mirror)
local Store = require(script.Parent.Store)
local Rules: any = (require :: any)(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Main"))

local Friends = {}
--- Filled in by Main: what the rest of the game can do for this part of it.
Friends.acts = nil :: any

local room: Menus.Room? = nil
local feed: any = nil
local seat = 1
local looking = false
local result: Menus.Result? = nil
local show: () -> ()

local function forget()
	room, feed, result = nil, nil, nil
	seat = 1
end
local function stopLooking()
	if looking then
		looking = false
		Net.room:FireServer("enough")
	end
end

local go: Menus.RoomActs = {
	open = function()
		stopLooking()
		Net.room:FireServer("open", Store.settings.difficulty)
	end,
	join = function(id: number)
		Net.room:FireServer("join", id)
	end,
	leave = function()
		Net.room:FireServer("leave")
		forget()
		Friends.look()
	end,
	start = function(stage: number)
		Net.room:FireServer("start", stage, Store.settings.difficulty)
	end,
	back = function()
		stopLooking()
		Friends.acts.title()
	end,
}

--- He is in a fight with other people in it.
function Friends.fighting(): boolean
	return feed ~= nil
end
--- Which of them he is, and so which suit he has on.
function Friends.seat(): number
	return seat
end
--- How far behind the server his picture is, in seconds.
function Friends.lag(): number
	return if feed then feed.delay else 0
end
--- He has had enough, and goes back to the title. The others carry on.
function Friends.leave()
	Net.room:FireServer("leave")
	forget()
	Friends.acts.title()
end
--- Show who is playing in this server.
function Friends.look()
	looking = true
	Menus.rooms({}, go)
	Net.room:FireServer("list")
end

function show()
	local r, mine = result, room
	if not r or not mine then
		return
	end
	if r.stage == #Rules.STAGES then
		-- the night is over for everybody, and they can each watch the end of it in their own time
		Menus.results(r, {
			next = function()
				local tier = feed.world.tier
				Net.room:FireServer("leave")
				room, feed, result = nil, nil, nil
				Friends.acts.ending(tier)
				seat = 1
			end,
			quit = Friends.leave,
		})
	elseif mine.leads then
		Menus.results(r, {
			next = function()
				go.start(r.stage + 1)
			end,
			replay = function()
				go.start(r.stage)
			end,
			quit = Friends.leave,
		})
	else
		Menus.results(r, { quit = Friends.leave }, `Waiting for {mine.host} to go on`)
	end
end
--- The street is clear and the score is counted.
function Friends.results(r: Menus.Result)
	result = r
	show()
end

local hear: { [string]: (a: any) -> () } = {
	rooms = function(list: { Menus.Room })
		if looking and not room then
			Menus.rooms(list, go)
		end
	end,
	room = function(r: Menus.Room)
		local was = room
		looking = false
		room = r
		if result then
			-- the choice of what is next may have come to him. Nothing else about the score changes, so nothing moves
			if result.stage ~= #Rules.STAGES and (not was or was.leads ~= r.leads or was.host ~= r.host) then
				show()
			end
		elseif not feed then
			Menus.room(r, go)
		end
	end,
	begin = function(b: Mirror.Begin)
		-- the score adds up from the first street he plays with them, and a street played twice counts once
		local first = feed == nil
		local again = if result and result.stage == b.stage then result.score else 0
		result = nil
		seat = b.seat
		local f = Mirror(b)
		feed = f
		Friends.acts.begin(f, b.stage, first, again)
		Net.room:FireServer("ready")
	end,
	shut = function(why: string)
		if not feed and not room then
			looking = false
			Menus.notice("Too late", why, Friends.look)
		end
	end,
}
Net.room.OnClientEvent:Connect(function(verb: string, a: any)
	local f = hear[verb]
	if f then
		f(a)
	end
end)
Net.snap.OnClientEvent:Connect(function(b: buffer)
	if feed then
		feed.take(b)
	end
end)
Net.news.OnClientEvent:Connect(function(a: any, clock: number, list: { any })
	if not feed then
		return
	end
	if type(a) == "buffer" then
		feed.take(a)
	else
		feed.hear(a, clock, list)
	end
end)

return Friends
