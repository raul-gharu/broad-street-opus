--!strict
-- Everything the server does: it remembers people, and it runs the fights they share. A fight for one never comes here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)
local Rooms = require(script.Parent.Rooms)
local Saves = require(script.Parent.Saves)

Net.load.OnServerInvoke = Saves.load
local last: { [Player]: number } = {}
Net.save.OnServerEvent:Connect(function(player: Player, raw: any)
	local now = os.clock()
	if now - (last[player] or 0) > 0.5 then
		last[player] = now
		Saves.keep(player, raw)
	end
end)
Players.PlayerRemoving:Connect(function(player: Player)
	last[player] = nil
	Rooms.gone(player)
	Saves.gone(player)
end)
Saves.start()
Rooms.start()
