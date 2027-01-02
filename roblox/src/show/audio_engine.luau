--!strict
-- Sound, for the code that came from the browser version.
local Audio = require(script.Parent.Parent.Audio)
return {
	audio = {
		play = function(_: any, name: string, o: any?)
			if name == "train" then
				-- over the viaduct: a tram, a long way off
				Audio.play("trampass", { gain = o and o.gain, rate = 0.78, vary = 0 })
			else
				Audio.play(name, o)
			end
		end,
		--- The browser has one piece of music for a street and a second that joins it for the boss. Here they are two pieces.
		music = function(_: any, track: string?, boss: boolean?)
			Audio.music(if track and boss then track .. "boss" else track)
			if track == nil or not boss then
				Audio.air(track)
			end
		end,
		muffle = function(_: any, on: boolean)
			Audio.muffle(on)
		end,
	},
}
