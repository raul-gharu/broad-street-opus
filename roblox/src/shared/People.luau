--!strict
--[[
	The people he meets or hears from who never throw a punch. Each is one of the fighters' builds in different clothes,
	so there is nothing here but the differences.
]]
local Body = require(script.Parent.Body)

local function from(kind: string, change: { [string]: any }): any
	local out = table.clone(Body.look(kind) :: any)
	out.colour = table.clone(out.colour)
	out.weapon = ""
	for k, v in change do
		if k == "colour" then
			for name, ramp in v do
				out.colour[name] = ramp or nil
			end
		else
			out[k] = v
		end
	end
	return out
end

return {
	grace = from("magpie", {
		top = "gown",
		hair = "bun",
		face = { scowl = 0.1 },
		size = 0.95,
		colour = {
			top = { "a81c34", "701022", "d03a50" },
			legs = { "a81c34", "701022", "d03a50" },
			trim = { "f0c050", "a87c20", "ffe08c" },
			shawl = { "c42840", "841428", "e8566a" },
			skin = { "e0a47c", "ac6c56", "f8cda4" },
			hair = { "231c2b", "15101c", "43394f" },
			eye = { "2a1a2a", "1a1020", "fbf3e6" },
			flower = { "fbf1e2", "f2d8d0", "ffffff" },
			gold = { "f0c050", "a87c20", "ffe08c" },
		},
	}),
	noor = from("magpie", {
		top = "gown",
		hair = "bun",
		face = { scowl = 0.22 },
		size = 0.93,
		colour = {
			top = { "1c4a54", "102c36", "2c6c78" },
			legs = { "1c4a54", "102c36", "2c6c78" },
			trim = { "e8a830", "a06c14", "ffd060" },
			shawl = { "dc9c20", "98640c", "f8c850" },
			skin = { "b87450", "824838", "d89a70" },
			hair = { "2c2634", "1a1622", "4c4456" },
			streak = { "a8a4b0", "7c7886", "d4d0da" },
			eye = { "2a1a2a", "1a1020", "fbf3e6" },
			gold = { "f0c050", "a87c20", "ffe08c" },
		},
	}),
	haris = from("tempest", {
		top = "sherwani",
		legs = "trouser",
		hair = "curls",
		face = { scowl = 0.15, beard = true },
		colour = {
			top = { "dcc49a", "a48c70", "f4e2bc" },
			trim = { "c89638", "8c6420", "f4cc70" },
			legs = { "d4bc94", "9c8468", "ecd8b0" },
			skin = { "c08a5c", "84543c", "e0b084" },
			glove = false,
		},
	}),
	unknown = from("alderman", { face = { scowl = 0.5 } }),
} :: { [string]: any }
