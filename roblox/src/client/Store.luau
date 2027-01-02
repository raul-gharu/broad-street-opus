--!strict
-- His settings and best results. The server keeps them between visits; if it cannot, the game carries on without.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Record = require(Shared.Record)

local Store = {}
Store.data = Record.fresh()
Store.settings = Store.data.settings

local calm, known = pcall(function(): boolean
	return GuiService.ReducedMotionEnabled
end)
if calm and known then
	Store.settings.reduceShake = true
	Store.settings.reduceFlash = true
end

local loaded = false
--- Ask the server what it remembers. Waits for the answer, but never for long.
function Store.load()
	local thread = coroutine.running()
	local waiting = true
	local function go()
		if waiting then
			waiting = false
			task.spawn(thread)
		end
	end
	task.spawn(function()
		local ok, raw = pcall(function(): any
			return Net.load:InvokeServer()
		end)
		if ok and type(raw) == "table" then
			Store.data = Record.read(raw)
			Store.settings = Store.data.settings
			loaded = true
		end
		go()
	end)
	task.delay(6, go)
	coroutine.yield()
end

local due = false
--- Send it all back, a moment later, so that dragging a slider is one message and not fifty.
function Store.save()
	if due or not loaded then
		return
	end
	due = true
	task.delay(1.5, function()
		due = false
		Net.save:FireServer(Store.data)
	end)
end
function Store.set(key: string, value: any)
	(Store.settings :: any)[key] = value
	Store.save()
end
--- True if this is his best score here.
function Store.record(id: string, now: Record.Best): boolean
	local old = Store.data.best[id]
	Store.data.best[id] = Record.better(old, now)
	if id == "broad" then
		Store.data.finished = true
	end
	Store.save()
	return not old or now.score > old.score
end

return Store
