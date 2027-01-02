--!strict
--[[
	Every word on the screen that is not part of the story, including what each control is called on whatever the player
	is holding. Change the wording here.
]]
local Words = {}

export type Device = "keys" | "touch" | "pad"

Words.TITLE = "Broad Street"
Words.SUIT = { "Pristine", "Marked", "Bloodied", "Ruined" }
Words.KIND = {
	hero = "Ellis",
	brawler = "Brawler",
	striker = "Striker",
	thug = "Enforcer",
	gunman = "Gunman",
	fiend = "Live wire",
	anvil = "Anvil",
	magpie = "Magpie",
	sable = "Sable",
	gauntlet = "Gauntlet",
	tempest = "Tempest",
	alderman = "The Alderman",
} :: { [string]: string }

local NAMES: { [string]: { [string]: string } } = {
	keys = { move = "WASD or arrows", light = "J", heavy = "K", jump = "Space", dash = "Shift", shoot = "L", focus = "E", pause = "P" },
	touch = { move = "the stick", light = "Light", heavy = "Heavy", jump = "Jump", dash = "Dash", shoot = "Shoot", focus = "Focus", pause = "Pause" },
	pad = { move = "the left stick", light = "X", heavy = "Y", jump = "A", dash = "B", shoot = "RT", focus = "LB", pause = "View" },
}
Words.device = "keys" :: string

--- What to press for something, on whatever he is holding now.
function Words.say(action: string, device: string?): string
	return NAMES[device or Words.device][action]
end

Words.CONTROLS = {
	keys = {
		{ "WASD / Arrows", "Move" },
		{ "J / Z", "Light attack: jab, cross, hook, uppercut" },
		{ "K / X", "Heavy kick: high, or low with up or down" },
		{ "Space", "Jump, then kick" },
		{ "Shift", "Dash: dodge, then strike on the run" },
		{ "L / C", "Shoot, when armed" },
		{ "E / Q", "Focus, when the gauge is full" },
		{ "P", "Pause" },
		{ "F11, M", "Full screen, sound" },
	},
	touch = {
		{ "Stick", "Move" },
		{ "Light", "Jab, cross, hook, uppercut" },
		{ "Heavy", "High kick, or low with up or down" },
		{ "Jump", "Jump, then kick" },
		{ "Dash", "Dodge, then strike on the run" },
		{ "Shoot", "Fire, when armed" },
		{ "Focus", "When the gauge is full" },
	},
	pad = {
		{ "Left stick", "Move" },
		{ "X", "Light attack: jab, cross, hook, uppercut" },
		{ "Y", "Heavy kick: high, or low with up or down" },
		{ "A", "Jump, then kick" },
		{ "B", "Dash: dodge, then strike on the run" },
		{ "RT", "Shoot, when armed" },
		{ "LB", "Focus, when the gauge is full" },
		{ "View", "Pause" },
	},
} :: { [string]: { { string } } }
Words.TIPS = {
	{ "Mix it up", "Follow any light attack with a heavy one. Variety raises your rank." },
	{ "Grab", "Walk into someone to hold them. Light for knees, heavy and a direction to throw." },
	{ "Read the glint", "A flash over the head means a big swing. Dash as it lands for a certain critical." },
	{ "Get off the red", "Red on the ground is about to hurt: a bullet, a falling slate or a tram. Step out of it." },
}

-- Roblox is for children too, so a line that means something else in the browser version says something kinder here
local SWAP: { [string]: string } = {
	["They’re not his soldiers. They’re his customers."] = "They’re not soldiers. Somebody has wound them up and let them go.",
}
function Words.line(say: string): string
	return SWAP[say] or say
end

Words.END = "Grace has her husband back. The Syndicate has nobody left to run it. The suit has not survived, and the dry cleaner on Corporation Street opens at nine."
Words.THANKS = "Everybody in this story is made up, and so is every shop and club. The streets are real: map data © OpenStreetMap contributors. Effects by Pro Sound Effects and music by APM, licensed by Roblox. Lettering: Jersey and Silkscreen, SIL Open Font Licence."

function Words.time(seconds: number): string
	return string.format("%d:%02d", seconds // 60, math.floor(seconds % 60))
end
--- 12345 as 12,345.
function Words.number(n: number): string
	local s = tostring(math.floor(n + 0.5))
	while true do
		local out, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2")
		s = out
		if k == 0 then
			return s
		end
	end
end

return Words
