--!strict
--[[
	What is remembered about each player: settings, and the best result on each street. If Roblox cannot be reached the
	game is played just the same, and nothing that was stored before is written over.
]]
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Record = require(ReplicatedStorage:WaitForChild("Shared").Record)

local Saves = {}

type Card = { data: Record.Data, known: boolean, due: boolean }
local cards: { [Player]: Card } = {}

local store: DataStore? = nil
local ok, why = pcall(function()
	store = DataStoreService:GetDataStore("Players")
end)
if not ok then
	-- this is what happens in Studio until the place is published and allowed to use its data
	print("Results are not being saved here:", why)
end

local function key(player: Player): string
	return "player " .. player.UserId
end
--- Try something that Roblox may refuse for a moment.
local function persist(f: () -> ()): boolean
	for try = 1, 3 do
		if pcall(f) then
			return true
		end
		if try < 3 then
			task.wait(try)
		end
	end
	return false
end

--- Waits for the answer. The same player asking twice gets the same card.
function Saves.load(player: Player): Record.Data
	local card = cards[player]
	if card then
		return card.data
	end
	local raw: any = nil
	local s = store
	local known = s ~= nil and persist(function()
		raw = (s :: DataStore):GetAsync(key(player))
	end)
	card = { data = Record.read(raw), known = known, due = false }
	-- he may have gone while that was happening
	if player.Parent then
		cards[player] = card
	end
	return (card :: Card).data
end

local function best(into: Record.Data, other: Record.Data)
	for id, b in other.best do
		into.best[id] = Record.better(into.best[id], b)
	end
	into.learned = into.learned or other.learned
	into.trammed = into.trammed or other.trammed
	into.finished = into.finished or other.finished
end

--- He has changed something. It is written down before long.
function Saves.keep(player: Player, raw: any)
	local card = cards[player]
	if not card then
		return
	end
	local now = Record.read(raw)
	best(now, card.data)
	card.data = now
	card.due = true
end

local function write(player: Player, card: Card)
	local s = store
	if not s or not card.known or not card.due then
		return
	end
	card.due = false
	local done = persist(function()
		s:UpdateAsync(key(player), function(old: any): any
			-- he may have played somewhere else since this was read
			local out = card.data
			if old then
				best(out, Record.read(old))
			end
			return out :: any
		end)
	end)
	card.due = card.due or not done
end

--- He is leaving.
function Saves.gone(player: Player)
	local card = cards[player]
	cards[player] = nil
	if card then
		write(player, card)
	end
end

function Saves.start()
	task.spawn(function()
		while true do
			task.wait(60)
			for player, card in cards do
				task.spawn(write, player, card)
			end
		end
	end)
	game:BindToClose(function()
		-- everybody at once, and no longer than Roblox allows
		local left = 0
		for player, card in cards do
			left += 1
			task.spawn(function()
				write(player, card)
				left -= 1
			end)
		end
		local t = 0
		while left > 0 and t < 20 do
			t += task.wait()
		end
	end)
end

return Saves
