--!strict
-- A fight for one, worked out on his own device at sixty steps a second, so that nothing stands between a press and a punch.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Pads = require(script.Parent.Pads)
local Rules: any = (require :: any)(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Main"))

local TICK = 1 / 60

return function(stage: number, difficulty: string, talks: boolean, zone: number?): any
	local w = Rules.newWorld({ stage = Rules.STAGES[stage], difficulty = difficulty, seed = math.random(1, 65535), zone = zone or 0, talks = talks })
	local acc = 0
	local feed: any = { world = w, seat = 1 }
	function feed.go(dt: number, tick: () -> (), tell: (e: any) -> (), halted: () -> boolean): number
		dt = math.min(dt, 0.1)
		-- a 60 Hz screen never reports exactly a sixtieth; rounding stops the odd doubled or missed step
		if math.abs(dt - TICK) < 0.0016 then
			dt = TICK
		end
		acc += dt * w:timeScale()
		while acc >= TICK do
			acc -= TICK
			w:step(Pads.read())
			tick()
			local list = w.events
			w.events = {}
			for _, e in list do
				tell(e)
			end
			if halted() then
				break
			end
		end
		return math.clamp(acc / TICK, 0, 1)
	end
	function feed.talked()
		w:endTalk()
	end
	function feed.stop() end
	return feed
end
