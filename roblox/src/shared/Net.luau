--!strict
-- The ways the server and the players' screens talk to each other. They are made by tools/place.luau.
local folder = script.Parent.Parent:WaitForChild("Net")

return {
	--- What is remembered about a player, and sending it back.
	load = folder:WaitForChild("Load") :: RemoteFunction,
	save = folder:WaitForChild("Save") :: RemoteEvent,
	--- Opening, joining and starting a shared fight, and who is in it.
	room = folder:WaitForChild("Room") :: RemoteEvent,
	--- What a player is pressing.
	pad = folder:WaitForChild("Pad") :: RemoteEvent,
	--- Where everybody is, many times a second. Losing one does not matter.
	snap = folder:WaitForChild("Snap") :: UnreliableRemoteEvent,
	--- Things that happened. Losing one would matter.
	news = folder:WaitForChild("News") :: RemoteEvent,
}
