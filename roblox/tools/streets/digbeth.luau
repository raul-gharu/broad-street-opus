--!nocheck
-- Digbeth, gritty midnight: the railway viaduct, the canal bridge, painted warehouses and the Custard Factory.
local BRICK, BLUE, DARKB = "9a4a3c", "4a4a78", "6a3438"

local function oldwall(S, x0, x1, h)
	S:at("Old wall", 0, -28)
	S:wall(x0, x1, 0, h, -14, 0, BRICK, "Brick")
	S:wall(x0, x1, 0, 30, -14, 2, BLUE, "Brick")
	S:wall(x0, x1, h, h + 7, -18, 5, "7a7088", "Concrete")
	for x = x0 + 50, x1 - 20, 96 do
		S:wall(x - 9, x + 9, 0, h - 8, -12, 6, DARKB, "Brick")
	end
end

local POSTERS = { { "ff4a8a", "2a1030" }, { "30d0e0", "0a2038" }, { "ffc030", "3a1a10" }, { "f4ecdc", "b02838" }, { "9a50f0", "180a30" } }
local function hoarding(S, x0, x1)
	S:at("Hoarding", 0, -26)
	S:wall(x0, x1, 0, 86, -6, -2, "3a5a68", "WoodPlanks")
	local n = math.floor((x1 - x0) / 32)
	for i = 0, n do S:box(x0 + (x1 - x0) * i / n, 0, 0, 4, 90, 4, "2a3a48", "Wood") end
	S:wall(x0, x1, 84, 90, -7, 3, "2a3a48", "Wood")
	for i = 0, n - 1 do
		local c = POSTERS[1 + (i + math.floor(x0 / 50)) % #POSTERS]
		local x = x0 + (x1 - x0) * (i + 0.5) / n
		S:box(x, 24, -1, 24, 46, 1.5, c[1], "SmoothPlastic", { shadow = false })
		S:disc(x, 52, 0.4, 8, 1, c[2], nil, { shadow = false })
		S:box(x, 30, 0.2, 17, 4, 1, c[2], nil, { shadow = false })
		S:box(x, 37, 0.2, 12, 3, 1, c[2], nil, { shadow = false })
	end
end

local function viaduct(S)
	S:at("Viaduct", 0, -300)
	for i = 0, 9 do
		local x = -260 + i * 250
		S:wall(x - 30, x + 30, -60, 116, -50, 20, "6a4250", "Brick")
		S:wall(x - 36, x + 36, 104, 114, -54, 26, "8a7a90", "Concrete")
		S:arch(x + 125, 106, 0, 88, 18, 64, 12, { "a0503c", "8c4438" }, "Brick", 0, 180)
		-- brick above the arch, in steps that follow its curve
		for j = -4, 4 do
			local u = j * 21
			local top = 106 + math.sqrt(math.max(0, 97 * 97 - u * u))
			S:wall(x + 125 + u - 10.5, x + 125 + u + 10.5, top - 4, 214, -46, 14, "5c3a4a", "Brick", { shadow = false })
		end
		S:wall(x - 31, x + 31, 114, 214, -46, 15, "5c3a4a", "Brick", { shadow = false })
		S:light(x + 125, 60, 10, "ff8a3c", 1.2, 18)
	end
	for i = 0, 5 do
		local a = -520 + i * 480
		S:wall(a, a + 480, 212, 228, -56, 24, "7a6a80", "Concrete")
		S:wall(a, a + 480, 228, 244, 16, 22, "6a4250", "Brick")
	end
	S:wall(-520, 2400, -60, 90, -130, -110, "241830", nil, { shadow = false })
end
local function train(S)
	-- it goes back and forth over the viaduct while you fight; src/client/View moves it
	S:at("Train", 400, -316)
	for c = 0, 2 do
		local x = (c - 1) * 176
		S:wall(x - 84, x + 84, 250, 286, -16, 14, "e8dcc8", nil)
		S:wall(x - 84, x + 84, 244, 252, -16, 15, "7a2850", nil)
		S:wall(x - 84, x + 84, 284, 292, -14, 12, "5a5a70", "Metal")
		for i = 0, 7 do
			local u = x - 72 + i * 20.5
			S:box(u, 262, 14.5, if i == 2 or i == 5 then 9 else 15, 15, 1.4, if i == 2 or i == 5 then "3a2a48" else "ffe0a0", if i == 2 or i == 5 then nil else "Neon", { shadow = false })
		end
		for _, u in { -56, 56 } do S:box(x + u, 236, 0, 40, 9, 26, "2a2434", "Metal") end
	end
end

local function canal(S)
	S:at("Canal bridge", 1062, -40)
	S:wall(-300, 300, -60, -22, -230, -4, "2a3458", "SmoothPlastic", { r = 0.35, shadow = false })
	S:wall(-300, 300, -60, -8, -26, 2, "5a5470", "Concrete")
	S:wall(-300, 300, -60, 4, -250, -226, "4a3a48", "Brick", { shadow = false })
	-- a humped bridge in brick, over the water
	S:arch(0, -40, -60, 112, 22, 60, 15, { "b05a40", "944a38" }, "Brick", 14, 166)
	for i = -8, 8 do
		local x = i * 30
		local top = 92 - (i * i) * 1.06
		local low = if math.abs(x) < 118 then -40 + math.sqrt(math.max(0, 122 * 122 - x * x)) else -40
		if top > low then S:wall(x - 15.5, x + 15.5, low, top, -86, -32, "8c4438", "Brick") end
		S:box(x, top - 2, -60, 31, 8, 66, "8a8098", "Concrete", { turn = S.roll_z(-i * 0.066) })
		if i < 8 then
			local nx, nt = (i + 1) * 30, 92 - ((i + 1) ^ 2) * 1.06
			S:bar(x, top + 26, -30, nx, nt + 26, -30, 1.8, "2a2a44", "Metal")
			S:bar(x, top + 15, -30, nx, nt + 15, -30, 1.2, "2a2a44", "Metal")
		end
		S:rod(x, top, -30, 1.8, 28, "2a2a44", "Metal")
	end
	-- a narrowboat moored under it
	S:wall(-96, 130, -26, -4, -38, -8, "1f4a3a", "Wood")
	S:egg(128, -14, -23, 34, 12, 15, "1f4a3a", "Wood")
	S:egg(-98, -14, -23, 22, 12, 15, "1f4a3a", "Wood")
	S:wall(-70, 96, -4, 16, -35, -11, "b02c34", "Wood")
	S:wall(-76, 102, 16, 20, -37, -9, "f0d070", "Wood")
	for i = 0, 5 do S:disc(-54 + i * 27, 6, -10.5, 5, 2, "ffc860", "Neon", { shadow = false }) end
	S:text(20, -18, -7.4, 76, 11, "LADY OF THE LOCKS", "f8e0a0", "1f4a3a", { glow = 1, font = "Antique", d = 1.5 })
	S:rod(-40, 20, -24, 4, 16, "2a2430", "Metal")
	S:light(0, 20, 20, "ffb050", 2, 20)
	S:light(-210, 60, 10, "ff8a3c", 1.6, 18)
	-- the railing along the towpath
	S:at("Towpath rail", 1062, -22)
	S:fence(-290, 290, 0, 34, "2a2a44", { gap = 29, rails = { 0.5, 0.95 } })
end

--- A warehouse with a painting on the front of it, as big as the building.
local PAINT = { "ff3a90", "28d0e8", "ffc828", "8a3cf0", "ff7030", "30e090" }
local function mural1(S)
	S:at("Painted warehouse", 1764, -30)
	S:wall(-226, 226, 0, 178, -70, 0, "8a4038", "Brick")
	S:wall(-232, 232, 178, 188, -74, 7, "b0684a", "Brick")
	S:wall(-226, 226, 0, 12, -66, 3, BLUE, "Brick")
	-- bold bands of colour that run out from the middle
	for s = -1, 1, 2 do
		for i = 0, 6 do
			local y = 24 + i * 22
			local c = PAINT[1 + (i + (if s > 0 then 2 else 0)) % #PAINT]
			S:beam(s * 52, 92 + (i - 3) * 9, 1, s * 132, y, 1, 13, 2, c, nil, { shadow = false })
			S:beam(s * 130, y, 1, s * 216, y + (if i % 2 == 0 then 20 else -14), 1, 11, 2, c, nil, { shadow = false })
		end
		for i = 0, 2 do S:disc(s * (164 + i * 20), 40 + i * 48, 1.6, 10 - i * 2, 2, PAINT[1 + (i + 3) % 6], nil, { shadow = false }) end
	end
	-- a lion in the middle of it
	for i = 0, 15 do
		local a = math.rad(i * 22.5)
		S:beam(math.cos(a) * 34, 100 + math.sin(a) * 34, 2, math.cos(a) * 68, 100 + math.sin(a) * 66, 2, 15, 2.5, PAINT[1 + i % 3], nil, { shadow = false })
	end
	S:disc(0, 100, 3.4, 42, 3, "ff8a30", nil, { shadow = false })
	S:egg(0, 88, 4, 26, 20, 4, "ffd070", nil, { shadow = false })
	S:egg(0, 78, 6, 17, 13, 4, "4a1024", nil, { shadow = false })
	for _, s in { -1, 1 } do
		S:egg(s * 17, 114, 5, 8, 5, 3, "fff4c0", "Neon", { shadow = false })
		S:ball(s * 16, 114, 7, 2.6, "2a0a18")
		S:beam(s * 8, 120, 6, s * 28, 127, 6, 4, 2, "4a1024", nil, { shadow = false })
		S:gable(s * 9, 82, 8, 6, 8, 2, "fff8e8", nil, { shadow = false })
		S:box(s * 8, 67, 8, 5, 7, 2, "fff8e8", nil, { shadow = false })
		S:disc(s * 34, 136, 3, 13, 3, "ff8a30", nil, { shadow = false })
	end
	S:egg(0, 98, 8, 8, 5, 3, "4a1024", nil, { shadow = false })
	-- windows and a loading door get in the way of the picture
	for _, x in { -190, -150, 150, 190 } do
		S:window(x, 118, 22, 30, 1, { arch = true, lit = if x == -150 or x == 190 then "ffa840" else false, frame = "4a2a38", cols = 3, rows = 3 })
	end
	S:wall(66, 122, 2, 52, -2, 3, "3a3450", "CorrodedMetal")
	for i = 0, 6 do S:wall(66, 122, 6 + i * 6.6, 7.4 + i * 6.6, 2, 4, "55507a", "Metal", { shadow = false }) end
	S:light(0, 90, 74, "ff50a0", 1.8, 26)
	S:light(-170, 90, 60, "40d0f0", 1.4, 20)
	S:light(170, 90, 60, "ffb040", 1.4, 20)
end

local function mural2(S)
	S:at("Painted gable", 2392, -30)
	S:wall(-50, 62, 0, 176, -90, 0, "80384a", "Brick")
	S:gable(6, 176, -45, 124, 36, 92, "80384a", "Brick")
	S:wall(-157, -50, 0, 112, -80, -4, "6a3a60", "Brick")
	S:lean(-160, -50, 112, -80, 2, 34, "4a3a60", "Slate")
	S:wall(62, 157, 0, 168, -80, -6, "4a3468", "Brick")
	S:wall(58, 160, 168, 178, -84, 0, "8a7098", "Concrete")
	-- a hummingbird, wings up, across all three
	local function wing(x, y, n, a0, a1, long, cs)
		for i = 0, n - 1 do
			local a = math.rad(a0 + (a1 - a0) * i / (n - 1))
			local l = long * (0.62 + 0.38 * math.sin((i + 1) / n * math.pi))
			S:beam(x, y, 2 + i * 0.3, x + math.cos(a) * l, y + math.sin(a) * l, 2 + i * 0.3, 15, 2.4, cs[1 + i % #cs], nil, { shadow = false })
		end
	end
	wing(-4, 92, 9, 60, 172, 104, { "ff3a90", "ff70b0", "ffc828", "28d0e8" })
	wing(8, 92, 6, -18, 52, 84, { "28d0e8", "8a3cf0", "30e090" })
	S:egg(-2, 78, 7, 13, 34, 5, "30e090", nil, { shadow = false })
	S:ball(-6, 116, 9, 13, "28d0e8")
	S:ball(-11, 119, 20, 3, "ffffff", "Neon")
	S:beam(-16, 116, 9, -54, 124, 9, 3, 3, "ffc828", nil, { shadow = false })
	for i = -1, 1 do S:beam(0, 50, 5, 6 + i * 14, 16, 5, 9, 2, ({ "ff3a90", "8a3cf0", "28d0e8" })[i + 2], nil, { shadow = false }) end
	for _, x in { -130, 84 } do
		S:wall(x - 24, x + 24, 2, 46, -6, 1, "2c2840", "CorrodedMetal")
		for i = 0, 5 do S:wall(x - 24, x + 24, 6 + i * 6.6, 7.4 + i * 6.6, 0, 2, "55507a", "Metal", { shadow = false }) end
	end
	S:window(84, 128, 24, 26, -5, { lit = "ffa840", frame = "2a1a38", cols = 3, rows = 2 })
	S:window(134, 128, 24, 26, -5, { lit = false, frame = "2a1a38", cols = 3, rows = 2 })
	S:window(6, 150, 30, 22, 1, { arch = true, lit = "ffa840", frame = "2a1a38", cols = 3, rows = 2 })
	S:window(-106, 78, 30, 20, -3, { lit = "ffa840", frame = "2a1a38", cols = 4, rows = 2 })
	-- a neon arrow, and a fire escape
	S:beam(104, 90, 2, 146, 90, 2, 6, 3, "ff50b0", "Neon")
	S:beam(146, 90, 2, 132, 102, 2, 5, 3, "ff50b0", "Neon")
	S:beam(146, 90, 2, 132, 78, 2, 5, 3, "ff50b0", "Neon")
	S:text(124, 104, 0, 52, 13, "GIBB STREET", "30e0f0", "1a1430", { glow = 2.4 })
	for _, y in { 60, 118 } do S:wall(64, 156, y, y + 2.5, -4, 16, "2a2a40", "DiamondPlate") S:bar(64, y + 15, 15, 156, y + 15, 15, 1, "2a2a40", "Metal") end
	S:beam(66, 62, 10, 150, 118, 10, 3, 12, "2a2a40", "DiamondPlate")
	S:light(120, 92, 26, "ff50b0", 1.8, 16)
	S:light(-10, 90, 70, "30d0f0", 1.6, 24)
end

local function custard(S)
	S:at("Custard Factory", 3164, -44)
	local W = 150
	local tone = { "ff8a28", "ffc828", "f03a80", "20b0b8", "ffb020", "e85a30" }
	S:wall(-W, W, 0, 204, -80, 0, "b8482c", "Brick")
	S:wall(-W - 5, W + 5, 204, 213, -84, 7, "d8683c", "Brick")
	S:text(0, 214, -6, 176, 20, "CUSTARD FACTORY", "ffd860", "3a1830", { glow = 2, d = 4 })
	local bays = 6
	for b = 0, bays - 1 do
		local x0 = -W + 2 * W * b / bays
		local x1 = x0 + 2 * W / bays
		local mid = (x0 + x1) / 2
		S:wall(x0 - 4, x0 + 4, 0, 204, -4, 6, "9a3a28", "Brick")
		for f = 0, 3 do
			local y = 44 + f * 40
			S:wall(x0 + 4, x1 - 4, y, y + 11, -2, 3.5, tone[1 + (b + f * 2) % #tone], "SmoothPlastic", { shadow = false })
			local lit = (b * 7 + f * 3) % 5 ~= 0
			S:wall(x0 + 5, x1 - 5, y + 11, y + 37, -2, 2, if lit then ({ "ffb040", "ffd070", "ff9838" })[1 + (b + f) % 3] else "24305c", if lit then "Neon" else "Glass", { shadow = false })
			for i = 0, 3 do S:box(x0 + 5 + (x1 - x0 - 10) * i / 3, y + 11, 2.6, 1.6, 26, 1.6, "3a1c28", "Metal", { shadow = false }) end
			S:wall(x0 + 4, x1 - 4, y + 23, y + 24.6, 1.6, 3.4, "3a1c28", "Metal", { shadow = false })
		end
		S:wall(x0 + 6, x1 - 6, 2, 34, -2, 2, if b % 2 == 0 then "ffc060" else "ffa838", "Neon", { shadow = false })
		S:wall(x0 + 4, x1 - 4, 34, 44, -2, 6, tone[1 + (b * 5 + 2) % #tone], nil, { shadow = false })
		for i = 0, 2 do S:box(x0 + 6 + (x1 - x0 - 12) * i / 2, 0, 3, 2, 34, 2, "3a1c28", "Metal", { shadow = false }) end
		S:cone(mid, 36, 14, 3, 6, 5, 2, "2a2030", "Metal", 1, { shadow = false })
	end
	-- the two wings come forward, with balconies all the way up
	for _, s in { -1, 1 } do
		S:wall(s * 192 - 40, s * 192 + 40, 0, 176, -60, 20, "24507c", "Brick")
		S:wall(s * 192 - 43, s * 192 + 43, 176, 184, -64, 24, "ff8a28", nil)
		for f = 0, 3 do
			local y = 12 + f * 42
			for _, u in { -18, 18 } do S:window(s * 192 + u, y, 24, 26, 21, { lit = (f + u) % 4 ~= 0 and "ffb040" or false, frame = "e85a30", cols = 2, rows = 2, sill = false }) end
			if f > 0 then
				S:wall(s * 192 - 40, s * 192 + 40, y - 8, y - 5, 20, 38, tone[1 + (f + (s + 1)) % #tone], "Metal")
				S:bar(s * 192 - 40, y + 9, 37, s * 192 + 40, y + 9, 37, 1.2, "f0e0c0", "Metal")
				for i = 0, 8 do S:box(s * 192 - 40 + i * 10, y - 5, 37, 1, 14, 1, "f0e0c0", "Metal", { shadow = false }) end
			end
		end
		-- strings of bulbs over to the main block
		for f = 0, 2 do
			for i = 0, 7 do
				local u = i / 7
				S:ball(s * (152 - 2 * u + 8), 150 - f * 40 - math.sin(u * math.pi) * 8, 4 + u * 20, 1.9, "ffe08a", "Neon", { shadow = false })
			end
		end
	end
	-- the chimney, painted like a stick of rock
	for i = 0, 7 do S:rod(126, 200 + i * 15, -50, 13 - i * 0.5, 16, ({ "f03a80", "ffc828", "20b0b8", "ff8a28" })[1 + i % 4], "Brick") end
	S:rod(126, 318, -50, 12, 7, "5a2a30", "Brick")
	S:light(0, 60, 60, "ffb040", 2.4, 28)
	S:light(-110, 130, 50, "ff5090", 1.4, 20)
	S:light(110, 130, 50, "30c0d0", 1.4, 20)
end

return function(S)
	S:ground(-520, 4000, { back = "74708c", backm = "Pavement", road = "565470", roadm = "Asphalt", kerb = "8c88a4", front = "605c78", frontm = "Pavement", puddles = "5a5a86", lines = { 168, 175 }, line = "e0a838" })
	S:at("Behind", 0, 0)
	S:wall(-900, 4800, -420, 110, -1010, -990, "3a2a50", nil, { shadow = false })
	S:wall(-520, 790, -30, 0, -420, -40, "3a3450", "Ground", { shadow = false })
	S:wall(1340, 4000, -30, 0, -420, -40, "3a3450", "Ground", { shadow = false })
	for i = 1, 12 do
		local x = -700 + i * 420 + S:roll(-80, 80)
		local w, h = S:roll(180, 320), S:roll(150, 330)
		S:wall(x - w / 2, x + w / 2, -60, h, -900, -840, S:pick({ "3c2c54", "48345c", "34264c" }), nil, { shadow = false })
		for j = 1, 9 do S:box(x + S:roll(-0.42, 0.42) * w, S:roll(0.2, 0.92) * h, -838, 15, 11, 2, S:pick({ "ffa840", "ff7a50", "ffd080" }), "Neon", { shadow = false }) end
	end
	viaduct(S)
	train(S)
	oldwall(S, -520, 172, 146)
	hoarding(S, 172, 300)
	oldwall(S, 300, 636, 118)
	hoarding(S, 636, 764)
	canal(S)
	oldwall(S, 1352, 1536, 146)
	mural1(S)
	oldwall(S, 1990, 2234, 146)
	mural2(S)
	hoarding(S, 2550, 2678)
	oldwall(S, 2678, 2926, 146)
	custard(S)
	oldwall(S, 3402, 4000, 146)
	S:at("Pipes", 0, -14)
	for _, x in { 1362, 2022, 2762, 3470 } do
		S:bar(x, 0, 0, x, 138, 0, 4, "5a6a8a", "Metal")
		S:bar(x, 112, 0, x + 34, 112, 0, 4, "5a6a8a", "Metal")
		S:bar(x + 34, 0, 0, x + 34, 112, 0, 4, "5a6a8a", "Metal")
		for _, y in { 30, 80 } do S:rod(x, y, 0, 5.5, 4, "3a4460", "Metal") S:rod(x + 34, y, 0, 5.5, 4, "3a4460", "Metal") end
	end
	S:at("Lamps", 0, -12)
	for _, x in { 84, 470, 860, 1290, 1560, 2060, 2600, 2880, 3440, 3800 } do
		S:streetlamp(x, 0, 196, "4a4a68", "ffae50", { arms = { 1 }, reach = 20, range = 24, bright = 2.6 })
	end
	S:sky({ { 0, "140a30" }, { 0.34, "2a1450" }, { 0.56, "5a2060" }, { 0.68, "a83c5c" }, { 0.78, "e87048" }, { 1, "e87048" } }, function(s)
		for i = 1, 16 do
			s:egg(-2700 + i * 330, 230 + (i * 149) % 640, -2240 - i, s:roll(260, 480), s:roll(20, 50), 20, if i % 3 == 0 then "7a3060" else "341850", nil, { t = 0.3, shadow = false })
		end
	end)
end
