--!nocheck
-- Ladypool Road, neon after the rain: gabled fabric shops, the old picture house, the sweet centre, Noor's, and the school with no tower.
local RED, RED2, CREAM, SLATE = "b04434", "8c3430", "f0dcb8", "3a4a80"

local function gables(S, x, flip, names)
	S:at("Fabric shops", x, -32, flip)
	S:wall(-176, 176, 0, 90, -80, -6, RED2, "Brick")
	S:wall(-176, 176, 90, 142, -80, 0, RED, "Brick")
	S:roof(-182, 182, 140, -84, 6, 50, SLATE, "Slate")
	for i = 0, 2 do
		local x0, x1 = -174 + i * 117, -174 + (i + 1) * 117
		local mid = (x0 + x1) / 2
		local c = ({ { "5a2a9c", "c8a0ff" }, { "d02858", "ffb0c8" }, { "1f7a58", "a0f0c8" } })[1 + i]
		-- a white-painted gable with a bay window under it
		S:gable(mid, 142, 0, 104, 60, 12, RED, "Brick")
		for _, s in { -1, 1 } do
			S:beam(mid + s * 58, 140, 9, mid, 206, 9, 6.5, 8, CREAM, "Wood")
			S:beam(mid + s * 30, 158, 8, mid, 190, 8, 3.5, 4, CREAM, "Wood", { shadow = false })
		end
		S:beam(mid - 46, 156, 8, mid + 46, 156, 8, 4, 5, CREAM, "Wood", { shadow = false })
		for j = -2, 2 do S:box(mid + j * 13, 156, 8, 3, 34 - math.abs(j) * 13, 3, CREAM, "Wood", { shadow = false }) end
		S:wall(mid - 34, mid + 34, 92, 140, -2, 14, CREAM, "Wood")
		S:window(mid, 104, 38, 30, 14, { lit = ({ "ffbc58", "ffa848", "ffc870" })[1 + i], frame = CREAM, cols = 3, rows = 2 })
		for _, s in { -1, 1 } do S:box(mid + s * 30, 104, 8, 9, 30, 13, "ffb04c", "Neon", { shadow = false }) end
		S:wall(mid - 38, mid + 38, 138, 143, -2, 18, CREAM, "Wood")
		S:shop(x0, x1, 90, 6, { c = c[1], trim = "ffd070", name = names[1 + i], sign = c[2], lit = ({ "ffb860", "ff9cb0", "ffd080" })[1 + i], door = if i == 0 then "L" else if i == 1 then "N" else "R", doorw = 20, goods = ({ "dress", "cloth", "shoes" })[1 + i], glow = ({ "c078ff", "ff5a98", "4ce0a0" })[1 + i], bright = 2.2, range = 17 })
		-- a row of bulbs along the top of each sign
		for j = 0, 8 do S:ball(x0 + 8 + j * (x1 - x0 - 16) / 8, 92, 11, 1.8, "ffe8a0", "Neon", { shadow = false }) end
	end
	S:chimney(-118, 184, -40, 34)
	S:chimney(118, 184, -40, 34)
end

local function shuttered(S, x, flip)
	S:at("Closed shop", x, -32, flip)
	S:wall(-64, 64, 0, 172, -80, 0, "6c3c50", "Brick")
	S:wall(-66, 66, 164, 174, -84, 6, "8a5a70", "Concrete")
	S:windows(-64, 64, 2, 108, 30, 42, 1, { lit = false, frame = "d8c8b8", cols = 2, rows = 2 })
	S:wall(-64, 64, 78, 92, -4, 7, "2a6a78", "Wood")
	S:wall(-60, 60, 0, 78, -2, 2, "6a5aa0", "Metal")
	for i = 0, 10 do S:wall(-60, 60, i * 7, i * 7 + 1.4, 2, 3.4, "4a3c78", "Metal", { shadow = false }) end
end

local function jewel(S, x, flip, gold, juice)
	S:at("Gold and juice", x, -32, flip)
	S:wall(-126, 126, 0, 176, -80, 0, RED, "Brick")
	S:wall(-130, 130, 170, 180, -84, 7, "5a3040", "Concrete")
	S:roof(-128, 128, 178, -84, -4, 26, SLATE, "Slate")
	for i = 0, 3 do S:window(-94 + i * 62.6, 112, 26, 34, 1, { arch = true, lit = ({ "ffb048", "ffc060", "ff7ab0", "ff9a50" })[1 + i], frame = CREAM, cols = 2, rows = 2 }) end
	S:shop(-126, 1, 102, 6, { c = "1c1620", trim = "f0b840", name = gold, sign = "ffd050", lit = "ff8a48", door = "M", goods = "gold", glow = "ffb040", bright = 2.4, range = 17 })
	S:shop(1, 126, 102, 6, { c = "128c98", trim = "f4ecdc", name = juice, sign = "a8fff4", lit = "ffd080", door = "R", doorc = "e02870", goods = "sweets", glow = "40e0e8", bright = 2, range = 16 })
	S:chimney(-100, 188, -40, 34)
	S:chimney(100, 188, -40, 34)
end

local function cinema(S)
	S:at("The old picture house", 1146, -36)
	S:wall(-185, 185, 0, 104, -90, -4, RED2, "Brick")
	for _, s in { -1, 1 } do
		S:wall(s * 148 - 38, s * 148 + 38, 100, 156, -90, 0, RED, "Brick")
		S:wall(s * 148 - 40, s * 148 + 40, 156, 163, -94, 4, "1f8a88", nil)
		S:window(s * 142, 110, 24, 38, 1, { lit = "ffb048", frame = CREAM, cols = 3, rows = 3 })
		-- the stepped front, like an old wireless
		for i = 0, 4 do
			S:wall(s * (60 + i * 11) - 6, s * (60 + i * 11) + 6, 100, 200 - i * 9, -60, 10 - i * 2, if i % 2 == 0 then CREAM else "d8bc90", "Plaster")
			if i % 2 == 1 then S:box(s * (60 + i * 11), 108, 11 - i * 2, 3, 84 - i * 9, 2, if s < 0 then "ff5a90" else "30d8d0", "Neon", { shadow = false }) end
		end
	end
	S:wall(-56, 56, 100, 212, -60, 12, CREAM, "Plaster")
	S:wall(-34, 34, 212, 220, -50, 10, CREAM, "Plaster")
	S:wall(-58, 58, 208, 213, -62, 15, "1f8a88", nil)
	S:disc(0, 158, 13, 40, 4, "2a3a5c")
	S:disc(0, 158, 15, 35, 4, "ffa850", "Neon", { shadow = false })
	for i = -2, 2 do
		local h = math.sqrt(35 * 35 - (i * 12) ^ 2)
		S:box(i * 12, 158 - h, 17.5, 1.8, h * 2, 2, "2a3a5c", nil, { shadow = false })
		S:wall(-h, h, 158 + i * 12 - 0.9, 158 + i * 12 + 0.9, 16.5, 18.5, "2a3a5c", nil, { shadow = false })
	end
	-- now it sells fruit
	S:wall(-176, 176, 84, 104, -6, 9, "1c5a40", "Wood")
	S:text(0, 86, 10, 168, 16, "PICTURE HOUSE FRUIT & VEG", "fff0b0", "1c5a40", { glow = 2.2, d = 2 })
	S:wall(-180, 180, 103, 107, -6, 12, "f0c860", nil)
	S:awning(-182, 182, 84, 6, 40, 20, "1f7a50", "f4ecd0", 30)
	S:wall(-172, 172, 2, 64, -4, -1, "ffb850", "Neon", { shadow = false })
	for i = 0, 12 do S:box(-172 + i * 28.6, 0, 0, 3, 66, 3, "5a2c30", "Wood", { shadow = false }) end
	S:door(0, 26, 58, 1, "1c6a78", "ffd080", { frame = "f0c860" })
	local fruit = { "f08a28", "e0402c", "6a2a70", "58a038", "f4d040", "f0a030", "b8d050", "c83050", "f08a28" }
	for i = 0, 11 do
		local x = -168 + i * 28 + (if i > 5 then 28 else 0)
		if math.abs(x) < 20 then continue end
		S:put("box", S.spot(x, 20, 14) * S.pitch(0.42), S.v(26, 12, 32), "8a5430", "WoodPlanks")
		S:box(x, 0, 12, 24, 14, 22, "6a4028", "Wood")
		local c = fruit[1 + i % #fruit]
		for j = 0, 8 do
			S:ball(x - 8 + (j % 3) * 8, 32 - math.floor(j / 3) * 4.4, 4 + math.floor(j / 3) * 9, 4.5, c, nil, { shadow = false })
		end
	end
	S:light(-90, 50, 44, "ffc060", 2.4, 20)
	S:light(90, 50, 44, "90f0a0", 1.8, 20)
	S:light(0, 158, 50, "ffb060", 1.8, 18)
end

local function sweets(S)
	S:at("Sweet centre", 1578, -32)
	S:wall(-132, 132, 0, 172, -80, 0, CREAM, "Plaster")
	S:wall(-137, 137, 164, 174, -84, 8, "3a3c78", nil)
	S:roof(-136, 136, 172, -84, 2, 24, SLATE, "Slate")
	for i = 0, 3 do
		local x = -96 + i * 64
		S:window(x, 106, 30, 34, 1, { lit = ({ "ffc060", "ffb048", "ffa850", "ffc870" })[1 + i], frame = "ffffff", cols = 2, rows = 2 })
		S:awning(x - 20, x + 20, 150, 2, 16, 12, "2a48b0", "3a5cc8", 5)
	end
	S:shop(-132, 132, 98, 6, { c = "1c2c78", trim = "ffd860", name = "SHABNAM SWEET CENTRE", sign = "ffe070", lit = "ffb448", door = "M", doorw = 28, goods = "sweets", glow = "ffb850", bright = 2.6, range = 20 })
	for j = 0, 17 do S:ball(-124 + j * 14.6, 74, 11, 2, if j % 2 == 0 then "ffe890" else "ff90c0", "Neon", { shadow = false }) end
	for _, s in { -1, 1 } do
		for j = 0, 4 do S:box(s * 128, 4 + j * 15, 8, 9, 8, 4, if j % 2 == 0 then "f4ecdc" else "ffd860", nil, { shadow = false }) end
	end
	S:chimney(-96, 184, -40, 30)
	S:chimney(96, 184, -40, 30)
	S:light(-90, 40, 40, "ff78b0", 1.6, 15)
end

local function balti(S)
	S:at("Noor's", 2422, -32)
	S:wall(-106, 106, 0, 188, -80, 0, RED, "Brick")
	S:wall(-112, 112, 182, 194, -84, 8, "2a3a88", nil)
	S:roof(-110, 110, 192, -84, 0, 20, SLATE, "Slate")
	for i = 0, 2 do
		local x = -62 + i * 62
		S:window(x, 124, 32, 44, 1, { lit = ({ "ffb048", "88a0e0", "ffc060" })[1 + i], frame = "223070", cols = 2, rows = 2 })
		-- curtains, because she lives up there
		for _, s in { -1, 1 } do S:box(x + s * 12, 126, 3, 8, 42, 1.4, if i == 1 then "5a70c0" else "e04a70", "Fabric", { shadow = false }) end
	end
	S:shop(-106, 106, 108, 6, { c = "16388c", trim = "ffd070", name = "NOOR'S BALTI HOUSE", sign = "ffe080", lit = "ffb040", door = "R", doorw = 30, goods = "pots", glow = "ffb848", bright = 3, range = 20 })
	S:awning(-104, 104, 88, 8, 12, 7, "f4ecdc", "2a58c0", 24)
	-- the steel flue from the kitchen
	S:rod(112, 74, -2, 6, 138, "c8d0e0", "Metal")
	S:bar(112, 76, -2, 100, 62, -2, 6, "c8d0e0", "Metal")
	S:cone(112, 212, -2, 10, 4, 9, 3, "a8b0c4", "Metal")
	S:chimney(-66, 200, -40, 26)
	S:chimney(50, 200, -40, 26)
	S:box(70, 0, 14, 34, 5, 20, "8a8098", "Concrete")
	-- a lamp in her window, so that he knows she is up
	S:light(-62, 146, 24, "ffc070", 1.6, 12)
end

local function alley(S, x0, x1)
	S:at("Alley wall", 0, -40)
	S:wall(x0, x1, 0, 140, -12, 0, "743a48", "Brick")
	S:wall(x0, x1, 140, 148, -16, 5, "8a5a70", "Concrete")
	local n = math.floor((x1 - x0) / 40)
	for i = 0, n - 1 do
		local x, c = x0 + (i + 0.5) * (x1 - x0) / n, ({ "f0b030", "28a080", "e04080", "f4ecdc", "5a70d8" })[1 + (i + math.floor(x0)) % 5]
		S:box(x, 46 + (i % 2) * 8, 1, 27, 38, 1.5, c, nil, { shadow = false })
		for j = 0, 4 do
			local a = j * math.pi / 2.5
			S:egg(x + math.cos(a) * 6, 68 + (i % 2) * 8 + math.sin(a) * 6, 2, 3.4, 3.4, 1, if c == "f4ecdc" then "3a5a9a" else "f8f0e0", nil, { shadow = false })
		end
		S:box(x, 51 + (i % 2) * 8, 1.6, 18, 3, 1, "3a2030", nil, { shadow = false })
	end
end

local function school(S)
	S:at("The school with no tower", 3156, -52)
	local b, t, d = "b4442e", "d87848", "8a3028"
	S:wall(-236, 236, 0, 130, -90, -6, b, "Brick")
	S:roof(-240, 240, 128, -92, 0, 50, "34508a", "Slate")
	S:wall(-240, 240, 64, 69, -90, 0, t, "Sandstone")
	S:wall(-240, 240, 0, 12, -90, 2, d, "Sandstone")
	S:wall(-240, 240, 124, 131, -94, 3, t, "Sandstone")
	local function spike(x, z, y0, w)
		S:wall(x - w, x + w, 0, y0, z - w - 4, z + w, b, "Brick")
		for _, y in { 0.34, 0.68, 0.99 } do S:wall(x - w - 2, x + w + 2, y0 * y - 3, y0 * y, z - w - 5, z + w + 2, t, "Sandstone", { shadow = false }) end
		S:cone(x, y0, z - 2, w + 1, 0.8, 26, 5, t, "Sandstone", 0.8)
		S:ball(x, y0 + 27, z - 2, 2.4, t, "Sandstone")
	end
	for _, s in { -1, 1 } do
		-- the two big gables
		local x = s * 150
		S:wall(x - 52, x + 52, 0, 132, -80, 12, b, "Brick")
		S:gable(x, 132, -30, 104, 56, 84, b, "Brick")
		for _, q in { -1, 1 } do S:beam(x + q * 56, 130, 14, x, 192, 14, 7, 7, t, "Sandstone") end
		S:disc(x, 152, 13, 9, 3, t, "Sandstone")
		S:disc(x, 152, 14, 6, 3, "ff9a50", "Neon", { shadow = false })
		for i = -1, 1 do
			S:window(x + i * 26, 78, 18, 30 + (i == 0 and 8 or 0), 13, { arch = true, lit = ({ "ffb048", "ff8a50", "ffc060" })[i + 2], frame = t, cols = 2, rows = 3 })
			S:window(x + i * 26, 20, 18, 24, 13, { arch = true, lit = if i == 0 then false else "ffa040", frame = t, cols = 2, rows = 2 })
		end
		S:wall(x - 54, x + 54, 64, 69, -6, 15, t, "Sandstone")
		for _, q in { -1, 1 } do spike(x + q * 56, 10, 140, 6) end
		-- the parts in between
		for i = 0, 1 do
			S:window(s * (56 + i * 24), 76, 15, 26, -5, { arch = true, lit = if i == 0 then "ffb048" else "ff70a0", frame = t, cols = 2, rows = 2 })
			S:window(s * (56 + i * 24), 20, 15, 24, -5, { arch = true, lit = "ffa040", frame = t, cols = 2, rows = 2 })
		end
		S:window(s * 224, 76, 14, 26, -5, { arch = true, lit = "ffb048", frame = t, cols = 2, rows = 2 })
		S:window(s * 224, 20, 14, 24, -5, { arch = true, lit = false, frame = t, cols = 2, rows = 2 })
		spike(s * 242, 0, 118, 6)
	end
	-- what the wind left of the tower
	S:wall(-26, 26, 0, 190, -50, 18, b, "Brick")
	S:wall(-26, 2, 190, 214, -46, 14, b, "Brick")
	S:wall(-26, -10, 214, 224, -40, 10, b, "Brick")
	S:wall(2, 15, 190, 201, -44, 12, d, "Brick")
	S:wall(-29, 29, 150, 155, -52, 21, t, "Sandstone")
	S:wall(-29, 29, 100, 105, -52, 21, t, "Sandstone")
	for _, s in { -1, 1 } do
		S:window(s * 9, 164, 11, 22, 19, { arch = true, lit = false, frame = t, cols = 1, rows = 2, sill = false })
		spike(s * 32, 16, 120, 6)
		for j = 0, 9 do S:box(s * 24, 108 + j * 8, 19, if j % 2 == 0 then 7 else 4, 6, 2, t, "Sandstone", { shadow = false }) end
	end
	S:window(0, 112, 20, 22, 19, { arch = true, lit = "ffb048", frame = t, cols = 2, rows = 2 })
	S:gable(0, 66, 20, 62, 36, 12, t, "Sandstone")
	S:arch(0, 44, 24, 22, 8, 8, 9, t, "Sandstone", 0, 180)
	S:disc(0, 44, 21, 18, 4, "22406a", "Wood")
	S:wall(-18, 18, 0, 44, 16, 23, "22406a", "Wood")
	S:wall(-1, 1, 0, 60, 22, 24, "152a48", nil, { shadow = false })
	S:at("School railings", 3156, -24)
	S:wall(-250, -26, 0, 12, -5, 5, d, "Brick")
	S:wall(26, 250, 0, 12, -5, 5, d, "Brick")
	for _, r in { { -250, -26 }, { 26, 250 } } do S:fence(r[1], r[2], 0, 44, "1c2036", { gap = 15, rails = { 0.4, 0.9 }, spear = true }) end
	S:light(0, 60, 40, "ff9050", 2.2, 22)
	S:light(-150, 70, 60, "ff5a90", 1.8, 26)
	S:light(150, 70, 60, "ffa048", 2, 26)
end

return function(S)
	S:ground(-520, 4000, { back = "80708c", backm = "Pavement", road = "54486a", roadm = "Asphalt", kerb = "9a86a0", front = "665a7a", frontm = "Pavement", puddles = "8a5a8a", lines = { 168, 175 }, line = "e0a838" })
	S:at("Wet light", 0, 0)
	for _, g in { { 176, "c078ff" }, { 292, "ff5a98" }, { 408, "4ce0a0" }, { 664, "ffb040" }, { 788, "40e0e8" }, { 1060, "ffc060" }, { 1240, "80f098" }, { 1520, "ffb850" }, { 1640, "ff78b0" }, { 1774, "4ce0a0" }, { 1890, "ff5a98" }, { 2006, "c078ff" }, { 2390, "ffb848" }, { 2470, "ffb848" }, { 2600, "40e0e8" }, { 2724, "ffb040" }, { 3060, "ff5a90" }, { 3270, "ffa048" } } do
		S:shine(g[1], 110, g[2], 9)
	end
	S:at("Behind", 0, 0)
	S:wall(-900, 4800, -420, 70, -1010, -990, "4a2a5c", nil, { shadow = false })
	S:wall(-520, 4000, -30, 0, -420, -50, "4a3c58", "Ground", { shadow = false })
	-- the next street over: a row of roofs and chimneys with a few lights on
	for i = 0, 23 do
		local x = -460 + i * 192
		local c = ({ "6a3450", "5c2e4c", "74384a" })[1 + i % 3]
		S:wall(x - 95, x + 95, 0, 128, -330, -270, c, "Brick", { shadow = false })
		S:roof(x - 96, x + 96, 126, -338, -262, 48, "3a3266", "Slate", { shadow = false })
		if i % 2 == 0 then S:gable(x, 128, -272, 90, 52, 30, c, "Brick", { shadow = false }) end
		S:box(x + 60, 160, -300, 18, 34, 14, "7a3a48", "Brick", { shadow = false })
		for j = -1, 1, 2 do S:box(x + j * 40, 84, -268, 22, 26, 3, if (i + j) % 3 == 0 then "ffb050" else "3a3060", if (i + j) % 3 == 0 then "Neon" else "Glass", { shadow = false }) end
	end
	alley(S, -520, 114)
	gables(S, 292, false, { "SILKS", "FABRICS", "SHOES" })
	shuttered(S, 532)
	jewel(S, 724, false, "GOLD", "JUICE BAR")
	S:at("Yard gate", 0, -40)
	S:wall(852, 960, 0, 110, -12, 0, "6a3850", "Brick")
	cinema(S)
	alley(S, 1334, 1444)
	sweets(S)
	gables(S, 1890, true, { "SILKS", "FABRICS", "SHOES" })
	S:at("Yard gate", 0, -40)
	S:wall(2068, 2180, 0, 110, -12, 0, "6a3850", "Brick")
	shuttered(S, 2244, true)
	balti(S)
	jewel(S, 2664, true, "GOLD", "JUICE BAR")
	alley(S, 2792, 2904)
	school(S)
	alley(S, 3410, 4000)
	S:at("Guard rails", 0, -2)
	for _, r in { { 852, 960 }, { 2068, 2180 } } do S:fence(r[1], r[2], 0, 32, "8a94b0", { gap = 18, rails = { 0.3, 0.95 } }) end
	-- lights strung across the road, lamp to lamp
	S:at("Festoon", 0, 0)
	local bulbs = { "ff5a90", "40e0a0", "ffe060", "50c8ff" }
	for i = 0, 15 do
		local x0 = -60 + i * 190
		for j = 0, 9 do
			local u, v = j / 10, (j + 1) / 10
			local function y(t) return 212 - math.sin(t * math.pi) * 26 end
			S:bar(x0 + 190 * u, y(u), 6, x0 + 190 * v, y(v), 6, 0.7, "20182c", nil, { shadow = false })
			S:ball(x0 + 190 * (u + 0.05), y(u + 0.05) - 4, 6, 2.8, bulbs[1 + (i + j) % 4], "Neon", { shadow = false })
		end
	end
	S:at("Lamps", 0, -10)
	for _, x in { 36, 486, 596, 906, 1386, 1726, 2120, 2300, 2560, 2850, 3440, 3700 } do
		S:lantern(x, 0, 192, "2c2a48", "ffd070", { range = 16, bright = 1.6 })
	end
	S:sky({ { 0, "1c1048" }, { 0.36, "48206c" }, { 0.56, "8c2e74" }, { 0.7, "d84c70" }, { 0.8, "ff8a60" }, { 1, "ff8a60" } }, function(s)
		for i = 1, 16 do
			s:egg(-2700 + i * 330, 250 + (i * 149) % 620, -2240 - i, s:roll(240, 460), s:roll(18, 46), 20, if i % 3 == 0 then "c04880" else "4a2470", nil, { t = 0.3, shadow = false })
		end
	end)
end
