--!nocheck
-- Handsworth Park, late golden hour: the gates on Grove Lane, the fountain canopy, the lake and boathouse, the bandstand.
local OAK = { "2f5a2c", "3f7030", "568236", "7a8a34", "b08a30" }
local FAR = { "566a34", "74803a", "98903e", "b89440" }
local IRON = "1c4a38"
local BRICK, STONE = "a4502f", "d8bc8c"

local function pier(S, x, h)
	S:box(x, 0, 0, 30, 10, 30, STONE, "Limestone")
	S:box(x, 10, 0, 25, h - 10, 25, BRICK, "Brick")
	S:box(x, h * 0.55, 0, 27, 5, 27, STONE, "Limestone")
	S:box(x, h, 0, 32, 7, 32, STONE, "Limestone")
	S:cone(x, h + 7, 0, 8, 5, 5, 2, STONE, "Limestone")
	S:ball(x, h + 20, 0, 10, STONE, "Limestone")
end

local function gates(S)
	S:at("Gates", 440, -26)
	pier(S, -92, 118)
	pier(S, 92, 118)
	pier(S, -214, 62)
	pier(S, 214, 62)
	for _, s in { -1, 1 } do
		S:wall(s * 153 - 46, s * 153 + 46, 0, 42, -9, 9, BRICK, "Brick")
		S:wall(s * 153 - 46, s * 153 + 46, 42, 48, -11, 11, STONE, "Limestone")
		for i = -4, 4 do
			S:rod(s * 153 + i * 10, 48, 0, 1, 26, IRON, "Metal")
			S:ball(s * 153 + i * 10, 76, 0, 2, "d8a840", "Metal")
		end
		S:wall(s * 153 - 46, s * 153 + 46, 66, 68, -1, 1, IRON, "Metal")
		-- one leaf each side, standing open
		local function leaf(u) return s * (76 - u * 20), -u * 34 end
		for i = 0, 7 do
			local u = i / 7
			local x, z = leaf(u)
			local top = 92 + 20 * math.sin(u * math.pi / 2)
			S:rod(x, 4, z, 1.3, top, IRON, "Metal")
			S:ball(x, top + 6, z, 2.2, "d8a840", "Metal")
		end
		for _, y in { 8, 46, 84 } do
			local x0, z0 = leaf(0)
			local x1, z1 = leaf(1)
			S:bar(x0, y, z0, x1, y, z1, 1.8, IRON, "Metal")
		end
	end
	-- an arch over the top with the park's name on it
	for i = 0, 11 do
		local a, b = math.rad(180 - i * 15), math.rad(165 - i * 15)
		S:bar(math.cos(a) * 80, 118 + math.sin(a) * 34, 0, math.cos(b) * 80, 118 + math.sin(b) * 34, 0, 1.6, IRON, "Metal")
		S:bar(math.cos(a) * 80, 128 + math.sin(a) * 38, 0, math.cos(b) * 80, 128 + math.sin(b) * 38, 0, 1.6, IRON, "Metal")
	end
	S:text(0, 138, 2, 118, 17, "HANDSWORTH PARK", "f0d080", IRON, { glow = 1, font = "Antique", d = 3 })
end

local function fountain(S)
	S:at("Fountain", 1066, -46)
	for i = 0, 2 do
		S:rod(0, i * 6, 0, 74 - i * 7, 6, if i == 1 then "b8704a" else "c8825a", "Sandstone")
	end
	-- the bowl, and the water in it
	S:cone(0, 18, 0, 12, 6, 12, 3, "c07850", "Sandstone", 0.6)
	S:cone(0, 30, 0, 8, 20, 10, 4, "c8825a", "Sandstone", 1.4)
	S:rod(0, 39, 0, 17, 2, "8ad0d8", "Glass", { t = 0.2 })
	S:cone(0, 40, 0, 4, 3, 14, 3, "c8825a", "Sandstone")
	S:ball(0, 57, 0, 4, "d89a6a", "Sandstone")
	for i = 0, 7 do
		local a = math.rad(22.5 + i * 45)
		local x, z = math.cos(a) * 50, math.sin(a) * 50
		S:rod(x, 18, z, 4, 10, IRON, "Metal")
		S:rod(x, 28, z, 2, 62, IRON, "Metal")
		S:rod(x, 86, z, 4, 4, "d8a840", "Metal")
		local b = math.rad(22.5 + (i + 1) * 45)
		local x2, z2 = math.cos(b) * 50, math.sin(b) * 50
		S:bar(x, 94, z, x2, 94, z2, 2.6, IRON, "Metal")
		local mx, mz = (x + x2) / 2, (z + z2) / 2
		S:bar(x, 82, z, mx, 92, mz, 1.3, IRON, "Metal")
		S:bar(mx, 92, mz, x2, 82, z2, 1.3, IRON, "Metal")
		-- ribs of the dome
		local last
		for j = 0, 5 do
			local t = math.rad(j * 15)
			local r, y = 52 * math.cos(t), 96 + 46 * math.sin(t)
			local p = { math.cos(a) * r, y, math.sin(a) * r }
			if last then S:bar(last[1], last[2], last[3], p[1], p[2], p[3], 1.8, "d8a840", "Metal") end
			last = p
		end
	end
	S:cone(0, 96, 0, 51, 9, 44, 9, { "24603f", "1c5036" }, "Metal", 2.2)
	S:rod(0, 138, 0, 7, 8, "d8a840", "Metal")
	S:cone(0, 146, 0, 8, 10, 7, 2, "e0b048", "Metal")
	for i = 0, 5 do
		local a = math.rad(i * 60)
		S:ball(math.cos(a) * 9, 156, math.sin(a) * 9, 2.4, "f0c860", "Metal")
	end
	S:ball(0, 160, 0, 3, "f0c860", "Metal")
end

local function bandstand(S)
	S:at("Bandstand", 3160, -104)
	local R = 100
	local function corner(i, r)
		local a = math.rad(22.5 + i * 45)
		return math.cos(a) * r, math.sin(a) * r
	end
	-- an eight-sided brick base
	for i = 0, 7 do
		local x0, z0 = corner(i, R)
		local x1, z1 = corner(i + 1, R)
		S:beam(x0, 20, z0, x1, 20, z1, 40, 12, BRICK, "Brick")
		S:beam(x0, 42, z0, x1, 42, z1, 5, 17, STONE, "Limestone")
		S:beam(x0, 3, z0, x1, 3, z1, 7, 17, STONE, "Limestone")
		S:rod(x0, 0, z0, 9, 46, STONE, "Limestone")
	end
	S:rod(0, 38, 0, R * 0.96, 6, "8a6a4a", "WoodPlanks")
	for i = 0, 3 do
		S:box(0, 0, R * 0.92 + 44 - i * 11, 58, 11 * (i + 1), 12, STONE, "Limestone")
	end
	for _, s in { -1, 1 } do
		S:box(s * 33, 0, R * 0.92 + 26, 9, 40, 48, BRICK, "Brick")
		S:box(s * 33, 40, R * 0.92 + 26, 12, 5, 50, STONE, "Limestone")
	end
	for i = 0, 7 do
		local x, z = corner(i, R - 8)
		local x2, z2 = corner(i + 1, R - 8)
		S:rod(x, 44, z, 5, 12, IRON, "Metal")
		S:rod(x, 44, z, 2.6, 84, IRON, "Metal")
		S:rod(x, 112, z, 5, 4, "d8a840", "Metal")
		S:bar(x, 128, z, x2, 128, z2, 3.6, IRON, "Metal")
		-- filigree in each corner of the arch
		for _, e in { { x, z, x2, z2 }, { x2, z2, x, z } } do
			local function at(u) return e[1] + (e[3] - e[1]) * u, e[2] + (e[4] - e[2]) * u end
			local ax, az = at(0.02)
			local bx, bz = at(0.16)
			local cx, cz = at(0.36)
			S:bar(ax, 104, az, bx, 118, bz, 1.5, IRON, "Metal")
			S:bar(bx, 118, bz, cx, 126, cz, 1.5, IRON, "Metal")
			S:ball(bx, 122, bz, 3, IRON, "Metal")
		end
		if i ~= 1 then
			S:bar(x, 66, z, x2, 66, z2, 1.6, IRON, "Metal")
			S:bar(x, 50, z, x2, 50, z2, 1.6, IRON, "Metal")
			for j = 1, 6 do
				local u = j / 7
				S:rod(x + (x2 - x) * u, 50, z + (z2 - z) * u, 0.9, 16, IRON, "Metal")
			end
		end
	end
	S:cone(0, 130, 0, R + 9, 24, 44, 10, { "2c6a52", "245a46" }, "RoofShingles", 0.72)
	for i = 0, 7 do
		local x, z = corner(i, R + 7)
		local x2, z2 = corner(i, 22)
		S:bar(x, 136, z, x2, 174, z2, 2.4, "3a8064", "Metal")
		S:ball(x, 136, z, 4, "d8a840", "Metal")
	end
	S:rod(0, 172, 0, 21, 12, "efe0b8", "Wood")
	S:cone(0, 184, 0, 26, 4, 20, 6, { "2c6a52", "245a46" }, "RoofShingles", 0.8)
	S:rod(0, 202, 0, 1.6, 24, "d8a840", "Metal")
	S:ball(0, 206, 0, 4, "e8b850", "Metal")
	-- the weather vane
	S:bar(-16, 220, 0, 14, 220, 0, 1.2, "e8b850", "Metal")
	S:gable(0, 223, 0, 12, 8, 2, "e8b850", "Metal")
	S:beam(-16, 216, 0, -16, 226, 0, 7, 1.6, "e8b850", "Metal")
	S:egg(16, 220, 0, 5, 3, 1.5, "e8b850", "Metal")
	S:light(0, 104, 20, "ffc070", 2.2, 22)
end

local function boathouse(S)
	S:at("Boathouse", 2440, -250)
	S:wall(-210, 210, -6, 6, -60, 40, "7a5638", "WoodPlanks")
	S:wall(-190, 190, 6, 70, -50, 10, BRICK, "Brick")
	S:roof(-204, 204, 70, -66, 22, 52, "5a5a4c", "RoofShingles")
	for i, x in { -118, 0, 118 } do
		local w = if i == 2 then 76 else 108
		S:wall(x - w / 2, x + w / 2, 6, 74, -40, 16, BRICK, "Brick")
		S:gable(x, 74, -12, w + 14, if i == 2 then 40 else 56, 56, "f0e2c0", "Plaster")
		S:beam(x - w / 2 - 10, 74, 18, x, 74 + (if i == 2 then 42 else 60), 18, 6, 5, "5a3a26", "Wood")
		S:beam(x + w / 2 + 10, 74, 18, x, 74 + (if i == 2 then 42 else 60), 18, 6, 5, "5a3a26", "Wood")
		S:wall(x - w / 2 - 6, x + w / 2 + 6, 72, 77, 14, 20, "5a3a26", "Wood")
		for _, u in { -0.22, 0, 0.22 } do
			S:box(x + w * u, 76, 17, 4, (if u == 0 then 44 else 26) * (if i == 2 then 0.7 else 1), 3, "5a3a26", "Wood")
		end
		-- the doors the boats come out of
		S:disc(x, 36, 15, w * 0.34, 5, "e8d0a0", "Limestone")
		S:wall(x - w * 0.34, x + w * 0.34, 6, 36, 12, 17.5, "e8d0a0", "Limestone")
		S:disc(x, 34, 17, w * 0.29, 5, "2a6a48", "Wood")
		S:wall(x - w * 0.29, x + w * 0.29, 6, 34, 14, 19.6, "2a6a48", "Wood")
	end
	S:box(0, 118, -14, 34, 30, 34, "f0e2c0", "Plaster")
	S:disc(0, 134, 4, 11, 3, "fff4d8", "SmoothPlastic")
	S:bar(0, 134, 6, 0, 142, 6, 0.9, "20140c")
	S:bar(0, 134, 6, 5, 131, 6, 0.9, "20140c")
	S:cone(0, 148, -14, 28, 2, 32, 8, "5a5a4c", "RoofShingles", 0.9)
	S:chimney(-176, 100, -30, 44)
	S:chimney(176, 100, -30, 44)
	-- three rowing boats tied up
	for i, x in { -150, -30, 96 } do
		S:at(nil, 2440 + x, -190, false, (i - 2) * 0.1)
		S:egg(0, 0, 0, 44, 9, 13, ({ "c84838", "3a78a0", "e0b040" })[i], "Wood")
		S:egg(0, 5, 0, 36, 5, 9, "5a3a26", "Wood")
		S:box(-10, 5, 0, 5, 4, 20, "c89860", "Wood")
		S:box(14, 5, 0, 5, 4, 20, "c89860", "Wood")
	end
end

return function(S)
	S:ground(-520, 4000, { back = "a88458", backm = "Sandstone", road = "6e5646", roadm = "Ground", kerb = "c8a878", front = "4a6a30", frontm = "Grass" })
	-- leaves and worn patches on the path
	for i = 1, 60 do
		local x = -500 + i * 74 + S:roll(-30, 30)
		S:patch(x, -0.3, S:roll(16, 182), S:roll(15, 45), S:roll(7, 20), if i % 3 == 0 then "80664e" else "5e4a3e", "Ground")
	end
	for i = 1, 90 do
		S:box(-500 + i * 50 + S:roll(-20, 20), -0.9, S:roll(10, 186), 5, 0.9, 4, S:pick({ "d88a30", "b85a24", "e0b040" }), nil, { shadow = false })
	end
	S:at("Lawn", 0, 0)
	for i = 0, 8 do
		S:wall(-520 + i * 502, -18 + i * 502, -16, 1, -170, -30, if i % 2 == 0 then "567a34" else "5e8438", "Grass", { shadow = false })
	end
	S:at("Lake", 0, 0)
	for i = 0, 3 do
		S:wall(-900 + i * 1400, 500 + i * 1400, -20, -6, -700, -165, "c88a48", "SmoothPlastic", { r = 0.3, shadow = false })
	end
	for i = 1, 46 do
		S:box(-700 + i * 112 + S:roll(-40, 40), -6.2, S:roll(-650, -190), S:roll(40, 110), 1, 2.4, S:pick({ "ffd890", "f0b060", "ffe8b8" }), "Neon", { t = 0.35, shadow = false })
	end
	S:at("FarBank", 0, 0)
	S:wall(-900, 4700, -20, 4, -900, -690, "78803c", "Grass", { shadow = false })
	for i = 0, 25 do
		local x = -700 + i * 205 + S:roll(-50, 50)
		for j = 0, 2 do
			S:egg(x + (j - 1) * 62, 46 + S:roll(0, 34), -730 - j * 18, S:roll(54, 74), S:roll(48, 72), 40, FAR[1 + (i + j) % #FAR], "Grass", { shadow = false })
		end
	end
	-- an island with a willow on it
	for _, at in { { 1720, -430 }, { 3000, -450 } } do
		S:at("Island", at[1], at[2])
		S:egg(0, -6, 0, 150, 16, 50, "7a6a3c", "Grass")
		for i = 0, 6 do
			S:egg(-110 + i * 37, 34 + S:roll(0, 26), S:roll(-16, 16), S:roll(30, 42), S:roll(30, 46), 26, FAR[1 + i % #FAR], "Grass")
		end
		S:rod(20, 0, 0, 5, 50, "5a3a26", "Wood")
	end
	gates(S)
	fountain(S)
	boathouse(S)
	bandstand(S)
	S:at("Railings", 0, -28)
	S:fence(690, 900, 0, 42, IRON, { spear = true, gap = 17 })
	for _, r in { { 1236, 1660 }, { 1668, 2090 }, { 2100, 2520 }, { 2530, 2950 } } do
		S:fence(r[1], r[2], 0, 42, IRON, { spear = true, gap = 17 })
	end
	S:at("Hedges", 0, -36)
	local green = { "3a6a2c", "4a7a32", "2f5a28" }
	S:hedge(-300, 200, 0, 34, green)
	S:hedge(905, 1000, 0, 30, green)
	S:hedge(1132, 1228, 0, 30, green)
	S:hedge(2960, 3050, 0, 28, green)
	S:hedge(3272, 3800, 0, 34, green)
	S:at("Trees", 0, 0)
	for _, t in { { -150, -84, 236 }, { 168, -96, 250 }, { 745, -92, 240 }, { 1395, -88, 232 }, { 1690, -100, 250 }, { 2020, -84, 236 }, { 2705, -92, 244 }, { 2905, -130, 220 }, { 3430, -90, 250 }, { 3700, -96, 236 } } do
		S:tree(t[1], t[2], t[3], OAK, "6a4226", { wide = 0.42, n = 13 })
	end
	for i, x in { 40, 330, 590, 860, 1180, 1540, 1860, 2230, 2640, 3320, 3560 } do
		S:tree(x, -150 + (i % 2) * 14, 150 + (i % 3) * 16, FAR, "6a4a30", { wide = 0.44, n = 7 })
	end
	S:at("Lamps", 0, -14)
	for _, x in { 170, 700, 1262, 1580, 1900, 2210, 2540, 2850, 3320 } do
		S:lantern(x, 0, 172, "1c3a30", "ffd070", { range = 18, bright = 2 })
	end
	-- leaves hanging into the top of the picture, close to the camera
	S:at("Near", 0, 0)
	for _, x in { 380, 1230, 2400 } do
		for i = 0, 5 do
			S:egg(x + i * 26, 262 + S:roll(-10, 10), 150 + S:roll(-10, 10), 22, 12, 16, OAK[1 + i % 3], "Grass", { shadow = false })
		end
	end
	S:sky({ { 0, "3a4a86" }, { 0.3, "8a6a90" }, { 0.52, "e88a54" }, { 0.66, "ffc060" }, { 1, "ffdc90" } }, function(s)
		s:disc(760, 330, -2280, 150, 4, "fff0b0", "Neon", { shadow = false })
		s:disc(760, 330, -2290, 220, 4, "ffc868", "Neon", { t = 0.7, shadow = false })
		for i = 1, 16 do
			local y = 260 + (i * 97) % 520
			s:egg(-2600 + i * 330, y, -2240 - i, s:roll(180, 380), s:roll(10, 26), 20, if y > 480 then "c87878" else "ffb070", nil, { t = 0.25, shadow = false })
		end
	end)
end
