--!nocheck
-- Erdington, fog, twenty past one: under the flyover, Six Ways, the High Street, the rail bridge, the library and St Barnabas.
local CON, CON2 = "8a9890", "76857e"
local RED, STONE, SLATE = "9c4a3c", "cdb896", "5a6a70"

local function flyover(S)
	S:at("Flyover", 0, -20)
	for i = 0, 1 do
		local a = -700 + i * 720
		S:wall(a, a + 720, 196, 224, -190, -6, CON, "Concrete")
		S:wall(a, a + 720, 224, 242, -12, -4, CON2, "Concrete")
		S:bar(a, 256, -8, a + 720, 256, -8, 2.4, "a8b4ae", "Metal")
		S:bar(a, 248, -8, a + 720, 248, -8, 1.6, "a8b4ae", "Metal")
	end
	for i = 0, 29 do
		S:wall(-700 + i * 48, -686 + i * 48, 182, 198, -186, -10, CON2, "Concrete", { shadow = false })
		if i % 2 == 0 then S:rod(-700 + i * 48, 240, -8, 1.4, 18, "a8b4ae", "Metal", { shadow = false }) end
	end
	for i, x in { -320, 66, 352, 640 } do
		S:at("Flyover", x, -58)
		S:rod(0, 0, 0, 40, 8, CON2, "Concrete")
		S:rod(0, 8, 0, 34, 160, CON, "Concrete")
		S:cone(0, 160, 0, 34, 62, 26, 4, CON, "Concrete", 1)
		for _, y in { 50, 102 } do S:rod(0, y, 0, 34.6, 1.6, CON2, "Concrete", { shadow = false }) end
		-- bands of paint on each one, where somebody has tried to cheer it up
		local c = ({ { "d06a40", "f0c878" }, { "4a9a90", "e8dcc0" }, { "d8a840", "9a4a40" }, { "8a5a9a", "f0b8a0" } })[i]
		for j = 0, 3 do S:rod(0, 16 + j * 9, 0, 34.5, 6, c[1 + j % 2], "Concrete", { shadow = false }) end
		S:at("Flyover", 0, -20)
	end
	for _, x in { 210, 500 } do
		S:box(x, 190, -40, 40, 4, 10, "ffd090", "Neon", { shadow = false })
		S:light(x, 176, -30, "ffb868", 2.2, 24)
	end
end

local function junction(S)
	S:at("Spaghetti Junction", 0, 0)
	local function road(pts, z, w)
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			S:beam(a[1], a[2], z, b[1], b[2], z, 20, w, CON2, "Concrete", { shadow = false })
			S:beam(a[1], a[2] + 16, z + w / 2, b[1], b[2] + 16, z + w / 2, 7, 3, "9aa8a2", "Metal", { shadow = false })
		end
	end
	road({ { -900, 210 }, { 300, 214 }, { 900, 236 }, { 1500, 250 }, { 2100, 250 } }, -620, 70)
	road({ { 200, 120 }, { 700, 126 }, { 980, 150 }, { 1260, 200 }, { 1560, 262 }, { 2100, 300 } }, -500, 54)
	road({ { -900, 120 }, { 700, 116 }, { 1700, 110 } }, -700, 64)
	for i = 0, 12 do S:rod(-600 + i * 210, -60, -620, 22, 290, CON2, "Concrete", { shadow = false }) end
	for i = 0, 8 do
		local x = -500 + i * 290
		S:bar(x, 236, -600, x, 330, -600, 2.6, "8a9a94", "Metal", { shadow = false })
		S:ball(x + 14, 330, -598, 6, "ffd090", "Neon", { shadow = false })
		S:bar(x, 330, -600, x + 14, 332, -599, 2, "8a9a94", "Metal", { shadow = false })
	end
end

local function corner(S)
	S:at("Six Ways Cafe", 930, -34)
	-- a rounded end to the row
	S:wall(-83, 83, 0, 84, -80, 0, "34444c", "Wood")
	S:wall(-83, 83, 84, 196, -80, -2, RED, "Brick")
	S:wall(-88, 88, 82, 90, -84, 8, STONE, "Limestone")
	S:wall(-88, 88, 190, 200, -84, 8, STONE, "Limestone")
	S:wall(-84, 84, 138, 142, -80, 2, STONE, "Limestone")
	S:gable(0, 200, -14, 92, 24, 26, RED, "Brick")
	S:roof(-84, 84, 198, -84, -8, 26, SLATE, "Slate")
	for f = 0, 1 do
		for i = -1, 1 do S:window(i * 52, 98 + f * 52, 26, 32, -1, { lit = ({ "ffc060", false, "ffb048", false, "ffc870", false })[1 + f * 3 + i + 1] or false, frame = "e8e0cc", cols = 3, rows = 2, sill = STONE }) end
	end
	S:shop(-83, 83, 84, 6, { c = "34444c", trim = "c8a860", name = "SIX WAYS CAFE", sign = "ffd890", lit = "ffb850", door = "M", goods = "cafe", bright = 2 })
	S:chimney(-66, 210, -44, 34)
	S:chimney(66, 210, -44, 34)
end

local function terrace(S, x, z, plain)
	S:at("Mock Tudor shops", x, z)
	local W, units = 204, 4
	S:wall(-W, W, 0, 92, -70, -4, RED, "Brick")
	S:wall(-W, W, 92, 140, -70, 2, "e8dcc4", "Plaster")
	S:roof(-W - 6, W + 6, 138, -74, 10, 44, SLATE, "Slate")
	S:wall(-W - 2, W + 2, 88, 94, -70, 8, "2a221e", "Wood")
	local murals = {
		{ "2a8a90", "e8e0cc", "9a3a4a" }, { "b83a3a", "ffc040", "2a3a6a" }, { "2a4a70", "ffb040", "e8dcc0" }, { "3a4450", "ffc870", "c89850" },
	}
	for i = 0, units - 1 do
		local x0, x1 = -W + 2 * W * i / units, -W + 2 * W * (i + 1) / units
		local mid = (x0 + x1) / 2
		local tall = i == 1 or i == 2
		local gw, gh = if tall then 100 else 78, if tall then 62 else 44
		S:gable(mid, 138, 2, gw, gh, 14, "e8dcc4", "Plaster")
		for _, s in { -1, 1 } do
			S:beam(mid + s * (gw / 2 + 5), 137, 11, mid, 138 + gh + 4, 11, 6, 7, "2a221e", "Wood")
			S:beam(mid + s * gw * 0.36, 140, 10, mid + s * gw * 0.14, 138 + gh * 0.66, 10, 3.6, 2, "2a221e", "Wood", { shadow = false })
		end
		for j = -3, 3 do S:box(mid + j * 15, 93, 3, 3.6, 47, 2.4, "2a221e", "Wood", { shadow = false }) end
		S:wall(mid - 50, mid + 50, 136, 141, 1, 11, "2a221e", "Wood")
		S:wall(mid - 50, mid + 50, 112, 115, 2, 4.6, "2a221e", "Wood", { shadow = false })
		S:window(mid, 100, 40, 28, 6, { lit = if (i + (plain and 1 or 0)) % 2 == 1 then "ffc060" else false, frame = "2a221e", cols = 4, rows = 2 })
		local m = murals[1 + i]
		S:wall(x0 + 2, x0 + 8, 0, 90, -4, 4, RED, "Brick")
		S:wall(x0 + 8, x1 - 2, 72, 88, -4, 6, m[1], "Wood")
		if i == 3 then
			S:wall(x0 + 8, x1 - 26, 14, 70, -4, 2, "ffc060", "Neon", { shadow = false })
			S:wall(x0 + 8, x1 - 26, 0, 14, -4, 3, "2a3a50", "Wood")
			S:door(x1 - 15, 20, 62, 0, "2a3a50", "ffc060")
			S:text(mid, 73, 7, 74, 13, "SAM'S CHIPS", "ffe0a0", m[1], { glow = 2, d = 2 })
			for j = 0, 2 do S:box(x0 + 8 + j * 33, 14, 3, 2, 56, 2, "2a3a50", "Wood", { shadow = false }) end
			S:light(mid, 44, 34, "ffc060", 2.4, 18)
		else
			-- shutters down, painted by somebody who cared
			S:wall(x0 + 8, x1 - 2, 0, 72, -4, 1, m[1], "SmoothPlastic")
			for j = 0, 8 do S:wall(x0 + 8, x1 - 2, j * 8, j * 8 + 1, 1, 1.8, "1c2428", nil, { shadow = false }) end
			if i == 0 then
				for k = 0, 2 do
					for j = 0, 7 do
						local u = x0 + 10 + (x1 - x0 - 14) * j / 8
						S:beam(u, 16 + k * 20 + math.sin(j * 1.3) * 6, 2, u + 12.4, 16 + k * 20 + math.sin((j + 1) * 1.3) * 6, 2, 9, 1.4, m[2 + k % 2], nil, { shadow = false })
					end
				end
			elseif i == 1 then
				S:beam(mid - 30, 56, 2, mid + 10, 40, 2, 14, 1.6, m[2], nil, { shadow = false })
				S:beam(mid + 10, 40, 2.4, mid - 14, 32, 2.4, 13, 1.6, m[2], nil, { shadow = false })
				S:beam(mid - 14, 32, 2, mid + 32, 12, 2, 14, 1.6, m[2], nil, { shadow = false })
			else
				for k = 0, 11 do
					local a = math.rad(k * 30)
					S:beam(mid + 3 + math.cos(a) * 20, 36 + math.sin(a) * 14, 1.6, mid + 3 + math.cos(a) * 42, 36 + math.sin(a) * 32, 1.6, 7, 1.2, m[2], nil, { shadow = false })
				end
				S:egg(mid + 3, 36, 2, 32, 17, 2, m[3], nil, { shadow = false })
				S:disc(mid + 3, 36, 4, 12, 2, "2a90a0", nil, { shadow = false })
				S:disc(mid + 3, 36, 5.2, 5.5, 2, "101820", nil, { shadow = false })
			end
		end
	end
	S:chimney(-100, 172, -32, 36)
	S:chimney(100, 172, -32, 36)
end

local function bridge(S)
	S:at("Rail bridge", 1806, -60)
	local W = 286
	for _, s in { -1, 1 } do
		S:wall(s * 232 - 54, s * 232 + 54, 0, 190, -110, 14, "8a4a3c", "Brick")
		S:wall(s * 232 - 60, s * 232 + 60, 0, 16, -114, 22, "5a6a6c", "Limestone")
		S:wall(s * 232 - 58, s * 232 + 58, 66, 74, -112, 20, "5a6a6c", "Limestone")
		S:wall(s * 250 - 22, s * 250 + 22, 16, 196, -100, 20, "7a4034", "Brick")
		S:wall(s * 232 - 60, s * 232 + 60, 190, 200, -114, 22, "5a6a6c", "Limestone")
		S:light(s * 200, 40, 50, "ffa040", 2.2, 20)
	end
	-- a shallow iron arch, striped so that lorries see it
	local n = 20
	for i = 0, n - 1 do
		local u0, u1 = -1 + 2 * i / n, -1 + 2 * (i + 1) / n
		local function y(u) return 74 + 64 * (1 - u * u) end
		S:beam(u0 * 182, y(u0), 6, u1 * 182, y(u1), 6, 17, 20, if i % 2 == 0 then "e0b030" else "20282c", "Metal", { shadow = false })
		local lo = math.min(y(u0), y(u1))
		S:wall(u0 * 182, u1 * 182, lo + 4, 190, -90, 4, "34464c", "Brick", { shadow = i % 4 == 0 })
	end
	S:wall(-W - 6, W + 6, 182, 192, -112, 18, "5a6a6c", "Limestone")
	for i = 0, 12 do S:box(-W + i * W / 6, 192, 8, 5, 30, 5, "3a5058", "Metal") end
	for _, y in { 200, 210, 221 } do S:bar(-W, y, 8, W, y, 8, 1.6, "3a5058", "Metal") end
	S:text(0, 158, 18, 92, 17, "ERDINGTON", "202020", "f0ece0", { lit = false, glow = 1, d = 3 })
	-- the line goes dark on the far side, with somebody's headlights in it
	S:wall(-182, 182, -10, 190, -210, -200, "26343a", nil, { shadow = false })
	S:wall(-182, 182, -14, -1, -210, 20, "4a5654", "Asphalt", { shadow = false })
	for _, s in { -1, 1 } do S:disc(s * 15, 22, -190, 6, 3, "fff4d0", "Neon", { shadow = false }) end
	S:light(0, 24, -170, "fff0c8", 2, 22)
	S:bar(-30, 196, -40, -30, 262, -40, 3, "3a5058", "Metal")
	S:bar(-30, 256, -40, 46, 256, -40, 2, "3a5058", "Metal")
	S:bar(-30, 240, -40, 20, 256, -40, 1.4, "3a5058", "Metal")
	S:bar(-700, 250, -40, 700, 250, -40, 0.8, "3a5058", "Metal", { shadow = false })
end

local function library(S)
	S:at("Library", 2422, -40)
	S:wall(-231, 231, 0, 122, -80, 0, RED, "Brick")
	S:wall(-234, 234, 0, 14, -80, 4, STONE, "Limestone")
	S:wall(-234, 234, 118, 130, -84, 8, STONE, "Limestone")
	S:wall(-231, 231, 66, 70, -80, 3, STONE, "Limestone")
	S:roof(-190, 190, 128, -80, 2, 34, SLATE, "Slate")
	for _, s in { -1, 1 } do
		local x = s * 188
		S:wall(x - 44, x + 44, 0, 130, -80, 14, RED, "Brick")
		S:gable(x, 130, -30, 96, 40, 90, STONE, "Limestone")
		S:disc(x, 144, 16, 9, 3, "a88a68", "Limestone")
		for _, q in { -1, 1 } do
			for j = 0, 7 do S:box(x + q * 39, 14 + j * 14, 15, if j % 2 == 0 then 11 else 7, 11, 3, STONE, "Limestone", { shadow = false }) end
		end
		S:wall(x - 47, x + 47, 124, 132, -10, 20, STONE, "Limestone")
		S:window(x, 30, 44, 76, 15, { lit = "ffbc50", frame = STONE, cols = 3, rows = 4 })
		for _, q in { 62, 118 } do
			S:window(s * q, 18, 34, 42, 1, { lit = "ffb048", frame = STONE, cols = 3, rows = 2 })
			S:window(s * q, 80, 30, 26, 1, { lit = if q == 62 then "ffbc50" else false, frame = STONE, cols = 3, rows = 2 })
		end
		S:wall(s * 90 - 4, s * 90 + 4, 0, 126, -2, 6, STONE, "Limestone")
		S:lantern(s * 44, 24, 66, "2a3a3a", "ffc860", { range = 12, bright = 1.4 })
	end
	-- the door, in an arch with the city's arms over it
	S:wall(-36, 36, 0, 126, -20, 14, STONE, "Limestone")
	S:arch(0, 42, 14, 26, 9, 8, 9, "e0cca8", "Limestone", 0, 180)
	S:disc(0, 42, 13, 21, 5, "ffb850", "Neon", { shadow = false })
	S:wall(-21, 21, 0, 42, 10, 15.5, "2a3c48", "Wood")
	for _, x in { -10, 10 } do S:wall(x - 6, x + 6, 20, 38, 15, 16.5, "ffb850", "Neon", { shadow = false }) end
	S:text(0, 76, 15, 64, 12, "LIBRARY", "5a4630", "e0cca8", { lit = false, glow = 1, font = "Antique", d = 2 })
	for i = -1, 1 do S:window(i * 21, 96, 13, 18, 14, { lit = "ffbc50", frame = STONE, cols = 1, rows = 2, sill = false }) end
	S:gable(0, 126, 0, 84, 26, 40, STONE, "Limestone")
	-- a little green lantern on the roof
	S:rod(0, 150, -36, 17, 14, STONE, "Limestone")
	S:rod(0, 164, -36, 11, 24, "ffcf80", "Neon", { shadow = false })
	for i = 0, 5 do local a = i * math.pi / 3 S:rod(math.cos(a) * 13, 164, -36 + math.sin(a) * 13, 2, 24, "4a9a88", "Metal") end
	S:cone(0, 188, -36, 17, 2, 22, 7, "4a9a88", "Metal", 2)
	S:rod(0, 208, -36, 1, 16, "e0b850", "Metal")
	S:light(0, 50, 60, "ffc060", 2.2, 24)
	S:light(-188, 50, 50, "ffb850", 1.6, 18)
	S:light(188, 50, 50, "ffb850", 1.6, 18)
end

local function church(S)
	S:at("St Barnabas", 3210, -210)
	local st, lt, dk = "8c9088", "a8aaa0", "6c746e"
	S:wall(96, 156, 0, 196, -40, 24, st, "Limestone")
	for _, s in { -1, 1 } do
		S:wall(126 + s * 30 - 6, 126 + s * 30 + 6, 0, 186, -46, 32, lt, "Limestone")
		S:wall(126 + s * 30 - 5, 126 + s * 30 + 5, 186, 218, 14, 28, lt, "Limestone")
		S:cone(126 + s * 30, 218, 21, 6, 0.8, 24, 5, lt, "Limestone")
		S:cone(126 + s * 30, 206, -36, 6, 0.8, 24, 5, lt, "Limestone")
	end
	for i = -2, 2 do S:box(126 + i * 12, 196, 20, 7, 9, 6, lt, "Limestone", { shadow = false }) end
	S:window(126, 50, 24, 44, 26, { arch = true, lit = "ffb850", frame = lt, cols = 3, rows = 2 })
	S:disc(126, 128, 26, 12, 3, "2a3438")
	S:arch(126, 128, 27, 12, 2, 3, 12, "e0c070", "Metal", 0, 360)
	S:bar(126, 128, 29, 126, 137, 29, 0.9, "f0d890")
	S:bar(126, 128, 29, 132, 125, 29, 0.9, "f0d890")
	for _, s in { -9, 9 } do S:window(126 + s, 150, 11, 26, 26, { arch = true, lit = false, frame = lt, sill = false }) end
	S:disc(126, 24, 26, 11, 3, "2a3438")
	S:wall(115, 137, 0, 24, 20, 27.5, "2a3438", "Wood")
	S:wall(-70, 96, 0, 64, -60, 10, st, "Limestone")
	S:wall(-70, 96, 64, 84, -44, -8, lt, "Limestone")
	S:roof(-74, 98, 84, -54, 2, 40, "5c6c70", "Slate")
	S:lean(-74, 98, 64, -12, 16, 16, "5c6c70", "Slate")
	for i = 0, 3 do
		local x = -46 + i * 40
		S:wall(x - 24, x - 17, 0, 70, 8, 20, lt, "Limestone")
		S:cone(x - 20.5, 70, 14, 5, 0.8, 14, 3, lt, "Limestone")
		S:window(x, 18, 18, 22, 10.5, { arch = true, lit = "ffb048", frame = lt, cols = 3, rows = 1 })
	end
	-- after the fire they gave it a new front, all glass
	for i = 0, 10 do
		local a = math.rad(200 - i * 20)
		if math.sin(a) < -0.35 then continue end
		local x, z = -116 + math.cos(a) * 62, math.sin(a) * 44 - 10
		local turn = S.yaw(math.pi / 2 - a)
		S:box(x, 0, z, 23, 30, 2, "ffb850", "Neon", { turn = turn, shadow = false })
		S:box(x, 32, z, 23, 40, 2, if i % 2 == 0 then "ffd090" else "88a8a8", if i % 2 == 0 then "Neon" else "Glass", { turn = turn, shadow = false })
		S:box(x, 29, z + 1, 23, 4, 4, "c8d4d0", "Metal", { turn = turn, shadow = false })
		local b = math.rad(210 - i * 20)
		S:rod(-116 + math.cos(b) * 63, 0, math.sin(b) * 45 - 10, 1.3, 74, "c8d4d0", "Metal")
	end
	S:put("rod", S.stand(-116, 76, -12), S.v(7, 138, 104), "b8c4c0", "Metal")
	S:light(-116, 40, 60, "ffc070", 2.4, 24)
	S:light(60, 60, 60, "ffc070", 1.4, 20)
end

local function angel(S)
	S:at("Angel", 2968, -42)
	local c, d = "a89c84", "8a8070"
	S:wall(-27, 27, 0, 10, -22, 22, d, "Limestone")
	S:wall(-21, 21, 10, 46, -17, 17, c, "Limestone")
	S:wall(-26, 26, 46, 52, -21, 21, d, "Limestone")
	S:cone(0, 52, 0, 17, 9, 46, 6, c, "Limestone", 0.9)
	S:egg(0, 100, 0, 12, 15, 9, c, "Limestone")
	S:ball(0, 122, 1, 8, c, "Limestone")
	S:egg(0, 125, -2, 9, 8, 8, d, "Limestone")
	for _, s in { -1, 1 } do
		S:bar(s * 11, 108, 2, s * 13, 92, 8, 3.6, c, "Limestone")
		S:bar(s * 13, 92, 8, s * 2, 98, 12, 3.2, c, "Limestone")
		for i = 0, 5 do
			S:beam(s * 9, 112 - i * 3, -8, s * (24 + i * 1.6), 142 - i * 15, -11, 8, 3, if i % 2 == 0 then c else d, "Limestone")
			S:beam(s * (24 + i * 1.6), 142 - i * 15, -11, s * (29 - i * 1.5), 116 - i * 17, -10, 7, 3, if i % 2 == 0 then d else c, "Limestone", { shadow = false })
		end
	end
	S:light(-10, 40, 40, "ffb868", 1.8, 14)
end

return function(S)
	S:ground(-520, 4000, { back = "8a8a82", backm = "Pavement", road = "5c625e", roadm = "Asphalt", kerb = "9a9c92", front = "74786f", frontm = "Pavement", puddles = "78867e", lines = { 168, 175 }, line = "d8b040" })
	S:at("Behind", 0, 0)
	S:wall(-900, 4800, -420, 60, -1010, -990, "9aaaa4", nil, { shadow = false })
	S:wall(-520, 4000, -30, -0.4, -900, -40, "66705f", "Grass", { shadow = false })
	for i = 1, 11 do
		local x = -600 + i * 420 + S:roll(-90, 90)
		local w, h = S:roll(110, 190), S:roll(230, 400)
		S:wall(x - w / 2, x + w / 2, -60, h, -960, -900, S:pick({ "8a9a95", "93a39d", "7f908b" }), "Concrete", { shadow = false })
		for j = 1, 7 do S:box(x + S:roll(-0.4, 0.4) * w, S:roll(0.3, 0.94) * h, -898, 13, 10, 2, S:pick({ "ffd090", "ffc070" }), "Neon", { t = 0.25, shadow = false }) end
	end
	junction(S)
	flyover(S)
	S:at("Crash barrier", 0, -26)
	S:wall(-520, 730, 20, 32, -2, 2, "a8b4b0", "Metal")
	for i = 0, 20 do S:box(-510 + i * 61, 0, -3, 5, 30, 5, "8a9692", "Metal") end
	S:at("Yards", 0, -44)
	for _, r in { { 730, 846 }, { 1014, 1042 }, { 1452, 1520 }, { 2096, 2190 } } do
		S:wall(r[1], r[2], 0, 96, -10, 0, "8a4a40", "Brick")
		S:wall(r[1], r[2], 96, 102, -14, 4, "7a8480", "Concrete")
	end
	corner(S)
	terrace(S, 1247, -36)
	terrace(S, 1640, -330, true)
	bridge(S)
	library(S)
	church(S)
	S:at("Churchyard", 0, -30)
	S:wall(2660, 4000, 0, 22, -8, 8, "8a8c80", "Cobblestone")
	S:wall(2660, 4000, 22, 27, -11, 11, "a4a698", "Limestone")
	S:at("Churchyard railings", 0, -30)
	for i = 0, 76 do
		local x = 2666 + i * 17
		S:box(x, 26, 0, 1.8, 32, 1.8, "26343a", "Metal", { shadow = false })
		S:put("egg", S.spot(x, 60, 0), S.v(4, 9, 3), "26343a", "Metal", { shadow = false })
	end
	for _, y in { 33, 52 } do S:wall(2660, 4000, y - 1, y + 1, -1, 1, "26343a", "Metal") end
	S:at("Graves", 0, 0)
	for i, g in { { 2850, -74 }, { 2900, -96 }, { 3040, -84 }, { 3080, -110 }, { 3130, -80 }, { 3262, -92 }, { 3310, -76 }, { 3352, -104 }, { 3500, -84 }, { 3560, -100 } } do
		local h = 26 + (i * 7) % 16
		local lean = S.roll_z(((i * 5) % 7 - 3) * 0.035)
		S:box(g[1], 0, g[2], 20, h, 6, if i % 2 == 0 then "848a7e" else "9a9c8c", "Limestone", { turn = lean })
		if i % 3 ~= 0 then S:disc(g[1], h, g[2], 10, 6, if i % 2 == 0 then "848a7e" else "9a9c8c", "Limestone") end
		S:egg(g[1], 1, g[2] + 6, 15, 4, 8, "5a6a48", "Grass", { shadow = false })
	end
	angel(S)
	S:at("Yew", 3116, -66)
	S:cone(0, 0, 0, 28, 5, 84, 8, { "2c443a", "34503f" }, "Grass", 1.3)
	S:at("Trees", 0, 0)
	S:bare(2730, -70, 250, "5c4a3c", 0.05)
	S:bare(3436, -84, 250, "5c4a3c", -0.06)
	S:bare(2850, -190, 200, "6a5c50", 0.02)
	S:bare(3640, -76, 240, "5c4a3c", 0.04)
	for i = 0, 8 do S:bare(760 + i * 190 + S:roll(-40, 40), -420 - (i % 2) * 30, 170, "7a8078", 0) end
	S:at("Lamps", 0, -12)
	for _, x in { 812, 1072, 1498, 2120, 2640, 2800, 3184, 3470, 3800 } do
		S:streetlamp(x, 0, 206, "6a7a78", "ffbe70", { arms = { -1 }, reach = 24, range = 25, bright = 2.6 })
	end
	S:at("Fog", 0, 0)
	for i = 0, 13 do
		S:egg(-300 + i * 330, 40 + S:roll(-10, 30), S:roll(-180, -110), S:roll(200, 330), S:roll(18, 34), 24, "c0d0c8", nil, { t = 0.86, shadow = false, name = "Mist" })
	end
	S:sky({ { 0, "5c6c6c" }, { 0.4, "84948e" }, { 0.62, "a8b6ac" }, { 0.74, "c8ccb8" }, { 1, "c8ccb8" } }, function(s)
		s:disc(700, 430, -2250, 60, 4, "f0f4e4", "Neon", { t = 0.35, shadow = false })
		s:disc(700, 430, -2260, 110, 4, "dce6d8", "Neon", { t = 0.82, shadow = false })
	end)
end
