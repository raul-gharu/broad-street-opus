--!nocheck
-- Broad Street, the storm, half past three: the corner house, the neon strip, the old chapel, the canal and the tram stop,
-- Symphony Hall, and Centenary Square with the library, the golden statue and the big wheel.
local RED, TERRA, DARK = "b8482e", "e08050", "24304a"
local PINK, CYAN, VIOLET, SCARLET = "ff3a9c", "30dcf4", "a060ff", "ff3c48"

local function granite(S, x0, x1)
	S:at("Granite wall", 0, -38)
	S:wall(x0, x1, 0, 116, -14, 0, "4a4468", "Granite")
	S:wall(x0, x1, 116, 124, -18, 5, "6a6488", "Granite")
	S:wall(x0, x1, 30, 32.5, 0, 2, CYAN, "Neon", { shadow = false })
	local n = math.max(1, math.floor((x1 - x0) / 60))
	for i = 1, n - 1 do S:wall(x0 + (x1 - x0) * i / n - 1, x0 + (x1 - x0) * i / n + 1, 0, 116, -1, 1, "2e2a48", nil, { shadow = false }) end
end

local function cornerhouse(S)
	S:at("The Crucible", 350, -34)
	S:wall(-170, 170, 0, 92, -80, 0, "1c4a48", "Wood")
	S:wall(-170, 170, 92, 176, -80, -2, RED, "Brick")
	S:wall(-176, 176, 88, 96, -84, 8, TERRA, "Sandstone")
	S:wall(-176, 176, 168, 178, -84, 8, TERRA, "Sandstone")
	for i = -1, 1 do
		local x, big = i * 112, i == 0
		local w = if big then 92 else 76
		S:wall(x - w / 2, x + w / 2, 92, 178, -40, 5, RED, "Brick")
		-- a curly Dutch gable, in steps
		local h = if big then 46 else 34
		for j = 0, 5 do
			local u = j / 5
			local half = w / 2 * (1 - u ^ 1.5 * 0.78)
			S:wall(x - half, x + half, 176 + h * j / 6, 178 + h * (j + 1) / 6, -14, 5, RED, "Brick")
			S:wall(x - half - 3, x + half + 3, 176 + h * (j + 1) / 6, 179.5 + h * (j + 1) / 6, -16, 8, TERRA, "Sandstone", { shadow = false })
		end
		S:ball(x, 184 + h, -4, 6, TERRA, "Sandstone")
		S:disc(x, 192 + (big and 4 or 0), 7, 9, 3, TERRA, "Sandstone")
		S:disc(x, 192 + (big and 4 or 0), 8.4, 6, 3, "2a2444")
		S:window(x, 106, if big then 54 else 42, 30, 6, { arch = true, lit = if i == 1 then "ffb048" else "ffc060", frame = TERRA, cols = 4, rows = 2 })
		for _, s in { -1, 1 } do
			S:wall(x + s * (w / 2 + 2) - 5, x + s * (w / 2 + 2) + 5, 92, 182, -6, 9, TERRA, "Sandstone")
			S:ball(x + s * (w / 2 + 2), 188, 2, 6, "3a5aa0")
		end
	end
	-- the bar front is a coffee room now: brass, lamps and hanging baskets
	S:text(0, 72, 8, 196, 17, "THE CRUCIBLE", "ffe0a0", "163c3a", { glow = 2.2, d = 3 })
	S:wall(-172, 172, 90, 93, -4, 10, "f0c060", nil)
	for _, s in { -1, 1 } do
		S:wall(s * 88 - 42, s * 88 + 42, 20, 66, -4, 1, "ffb040", "Neon", { shadow = false })
		for j = 0, 5 do S:wall(s * 88 - 42 + j * 16.8 - 1, s * 88 - 42 + j * 16.8 + 1, 18, 68, 0, 3, "1c4a48", "Wood", { shadow = false }) end
		S:wall(s * 88 - 42, s * 88 + 42, 50, 52, 0, 3, "1c4a48", "Wood", { shadow = false })
		S:wall(s * 88 - 46, s * 88 + 46, 66, 70, 0, 4, "f0c060", nil, { shadow = false })
		S:door(s * 152, 20, 58, 0, "143634", "ffb040", { frame = "f0c060" })
		for _, x in { s * 34, s * 136 } do
			S:wall(x - 4, x + 4, 0, 70, 0, 6, "143634", "Wood")
			S:bar(x, 62, 6, x, 60, 15, 1, "f0c060", "Metal", { shadow = false })
			S:cone(x, 46, 15, 3.5, 5, 10, 2, "ffd080", "Neon", 1, { shadow = false })
			S:light(x, 52, 24, "ffb850", 1.5, 12)
		end
		for _, x in { s * 112, s * 170 } do
			S:egg(x, 64, 18, 13, 10, 11, "3a7a4a", "Grass")
			for j = 0, 4 do S:ball(x + math.cos(j * 1.25) * 9, 64 + (j % 2) * 5, 20 + math.sin(j * 1.25) * 8, 3, ({ "ff6090", "ffd050", "f4f0ff" })[1 + j % 3], nil, { shadow = false }) end
		end
	end
	S:door(0, 34, 52, 1, "1c5450", "ffc060", { frame = "f0c060" })
	S:disc(0, 52, 2, 17, 3, "ffc060", "Neon", { shadow = false })
	S:chimney(-112, 196, -50, 30)
	S:chimney(112, 196, -50, 30)
	S:light(0, 40, 44, "ffb448", 2.6, 24)
	S:light(-110, 130, 50, "ff5a80", 1.6, 20)
	S:light(120, 130, 50, "40a0ff", 2, 20)
end

--- The strip: four fronts side by side, each with its own neon.
local function strip(S, x, flip)
	S:at("The strip", x, -34, flip)
	local w = 129
	local fronts = {
		{ c = "3a3a5c", n = PINK, top = "4a4a70", name = "DOWNSTAIRS" },
		{ c = "2a5470", n = CYAN, top = "8a86a8", name = "PALM COURT" },
		{ c = "8c2430", n = SCARLET, top = "a03038", name = "THE LATE SHOW" },
		{ c = "3c2468", n = VIOLET, top = "4a3c74", name = "VOLT" },
	}
	for i, f in fronts do
		local x0 = -258 + (i - 1) * w
		local x1, mid = x0 + w, x0 + w / 2
		local top = ({ 184, 190, 180, 186 })[i]
		S:wall(x0, x1, 0, top, -80, 0, f.top, if i == 2 then "Concrete" else "Brick")
		S:wall(x0 - 1, x1 + 1, top - 2, top + 7, -84, 6, "6a6488", "Concrete")
		S:windows(x0 + 8, x1 - 8, 3, 132, 24, 32, 1, { chance = 0.75, frame = if i == 2 then "4a4870" else "2a2444", cols = 2, rows = 2 })
		-- the big sign panel
		S:wall(x0 + 2, x1 - 2, 66, 118, -4, 6, if i == 3 then "5c1420" else "1a1634", nil)
		S:wall(x0 + 2, x1 - 2, 64, 67, -4, 9, f.n, "Neon", { shadow = false })
		S:wall(x0 + 2, x1 - 2, 117, 120, -4, 9, f.n, "Neon", { shadow = false })
		if i == 1 then
			S:beam(mid, 108, 8, mid, 84, 8, 11, 2.5, PINK, "Neon", { shadow = false })
			S:beam(mid - 17, 91, 8, mid, 74, 8, 9, 2.5, PINK, "Neon", { shadow = false })
			S:beam(mid + 17, 91, 8, mid, 74, 8, 9, 2.5, PINK, "Neon", { shadow = false })
			for _, s in { -1, 1 } do for j = 0, 1 do S:box(mid + s * (38 + j * 10), 74, 7, 3, 38, 2, PINK, "Neon", { shadow = false }) end end
		elseif i == 2 then
			S:beam(mid - 3, 70, 8, mid + 2, 94, 8, 4, 2.5, CYAN, "Neon", { shadow = false })
			for j = 0, 5 do
				local a = math.rad(-10 + j * 40)
				S:beam(mid + 2, 95, 8, mid + 2 + math.cos(a) * 15, 97 + math.sin(a) * 13, 8, 4, 2.5, CYAN, "Neon", { shadow = false })
				S:beam(mid + 2 + math.cos(a) * 15, 97 + math.sin(a) * 13, 8, mid + 2 + math.cos(a) * 25, 91 + math.sin(a) * 10, 8, 3.4, 2.5, CYAN, "Neon", { shadow = false })
			end
		elseif i == 3 then
			for j = 0, 13 do
				for r = 0, 1 do S:ball(x0 + 9 + j * (w - 18) / 13, 73 + r * 38, 9, 2.6, if (j + r) % 2 == 0 then "ffe090" else "ff8a50", "Neon", { shadow = false }) end
			end
			S:text(mid, 80, 8, 108, 24, "THE LATE SHOW", "ffe8b0", "5c1420", { glow = 2.6, d = 2 })
		else
			S:beam(mid + 9, 112, 8, mid - 9, 92, 8, 7, 2.5, VIOLET, "Neon", { shadow = false })
			S:beam(mid - 9, 93, 8, mid + 9, 91, 8, 6, 2.5, VIOLET, "Neon", { shadow = false })
			S:beam(mid + 9, 92, 8, mid - 7, 71, 8, 6, 2.5, VIOLET, "Neon", { shadow = false })
			for _, s in { -1, 1 } do for j = 0, 1 do S:box(mid + s * 38, 86 + j * 9, 7, 34, 3, 2, VIOLET, "Neon", { shadow = false }) end end
		end
		if i ~= 3 then S:text(mid, 48, 7, #f.name * 9 + 10, 13, f.name, "ffffff", "141028", { glow = 2.4, d = 2 }) end
		-- the way in
		S:wall(x0 + 4, x1 - 4, 0, 62, -4, 2, f.c, nil)
		S:wall(mid - 24, mid + 24, 0, 46, 0, 3, f.n, "Neon", { shadow = false })
		S:wall(mid - 22, mid + 22, 0, 44, 0, 4, "1a1430", "Glass")
		for _, s in { -1, 1 } do
			S:wall(mid + s * 11 - 10, mid + s * 11 + 10, 2, 42, 2, 5, if i == 3 then "4a1420" else "262048", nil)
			S:box(mid + s * 3, 18, 5, 1.6, 12, 1.6, "f0c060", "Metal", { shadow = false })
			S:wall(mid + s * 44 - 12, mid + s * 44 + 12, 12, 42, 0, 3.4, if i % 2 == 0 then f.n else "ffb050", "Neon", { t = 0.25, shadow = false })
			for j = -1, 1 do S:box(mid + s * 44 + j * 8, 10, 3.6, 1.6, 34, 1.6, "1a1430", nil, { shadow = false }) end
		end
		S:light(mid, 54, 34, f.n, 3, 20)
		S:light(mid, 96, 40, f.n, 1.6, 15)
		for _, u in { -40, 30 } do S:box(mid + u, top + 7, -40, 26, 16, 24, "5a5878", "Metal", { shadow = false }) end
	end
end

local function chapel(S)
	S:at("The old chapel", 1562, -40)
	local st, lt = "6c6484", "b8a890"
	S:wall(-72, 72, 0, 104, -80, -6, st, "Limestone")
	S:wall(-62, 62, 0, 10, -6, 20, lt, "Limestone")
	S:wall(-58, 58, 10, 16, -6, 14, lt, "Limestone")
	S:wall(-50, 50, 16, 86, -8, -4, "2a1c50", nil)
	S:wall(-50, 50, 16, 84, -5, -3, VIOLET, "Neon", { t = 0.45, shadow = false })
	for i = 0, 5 do
		local x = -50 + i * 20
		S:rod(x, 16, 8, 5.4, 4, lt, "Limestone")
		S:rod(x, 20, 8, 3.8, 52, lt, "Limestone")
		S:rod(x, 72, 8, 5.6, 5, lt, "Limestone")
		if i < 5 then S:arch(x + 10, 76, 8, 8.5, 4, 8, 6, lt, "Limestone", 0, 180) end
	end
	-- beams of light between the columns
	for i = 0, 4 do S:beam(-40 + i * 20, 20, -2, -28 + i * 14, 78, -2, 5, 1, if i % 2 == 0 then PINK else CYAN, "Neon", { t = 0.3, shadow = false }) end
	S:wall(-60, 60, 86, 94, -8, 16, lt, "Limestone")
	S:gable(0, 94, 2, 126, 28, 26, lt, "Limestone")
	S:gable(0, 97, 15, 96, 20, 3, "7c7290", "Limestone")
	S:wall(-44, 44, 104, 132, -66, -14, st, "Limestone")
	S:wall(-48, 48, 130, 136, -70, -10, lt, "Limestone")
	S:rod(0, 134, -40, 32, 10, st, "Limestone")
	S:rod(0, 144, -40, 20, 46, PINK, "Neon", { t = 0.25, shadow = false })
	for i = 0, 7 do local a = i * math.pi / 4 + 0.2 S:rod(math.cos(a) * 27, 144, -40 + math.sin(a) * 27, 4, 46, lt, "Limestone") end
	S:rod(0, 190, -40, 32, 7, lt, "Limestone")
	S:cone(0, 197, -40, 28, 5, 32, 8, { "4a6a90", "3e5a80" }, "Metal", 2.1)
	S:rod(0, 228, -40, 4, 10, lt, "Limestone")
	S:ball(0, 240, -40, 4, "f0c860")
	for _, s in { -1, 1 } do S:cone(s * 66, 0, -6, 12, 7, 104, 3, st, "Limestone") end
	S:light(-24, 50, 34, PINK, 3, 18)
	S:light(28, 50, 34, CYAN, 3, 18)
	S:light(0, 168, 20, PINK, 2, 16)
end

local function canal(S)
	S:at("Gas Street basin", 2464, -40)
	S:wall(-280, 280, -70, -26, -330, -4, "1c2c58", nil, { r = 0.35, shadow = false })
	S:wall(-280, 280, -70, -12, -24, 2, "5a5478", "Granite")
	-- the road goes over the tunnel, and the old warehouse stands by the water
	S:wall(-280, -96, -70, 52, -330, -210, "8a3c34", "Brick")
	S:arch(-188, -26, -204, 52, 14, 20, 11, { "c05a40", "a04a36" }, "Brick", 0, 180)
	S:disc(-188, -26, -208, 46, 10, "241430")
	for i = 0, 3 do S:ball(-216 + i * 18, 0, -200, 3, "ffb050", "Neon", { shadow = false }) end
	S:wall(-284, -92, 48, 58, -334, -200, "a88a90", "Sandstone")
	S:wall(-94, 250, -30, 124, -330, -232, "a8432e", "Brick")
	S:roof(-98, 254, 122, -336, -226, 44, "3a4880", "Slate")
	for i = 0, 2 do S:gable(-50 + i * 122, 124, -236, 62, 44, 20, "a8432e", "Brick") end
	for r = 0, 2 do
		for i = 0, 7 do S:window(-72 + i * 42, -14 + r * 46, 19, 24, -231, { arch = true, lit = if (i * 3 + r * 5) % 7 < 5 then ({ "ffb048", "ffc060", "ffa038" })[1 + (i + r) % 3] else false, frame = "e08858", cols = 2, rows = 2, sill = false }) end
	end
	for i = 0, 3 do S:chimney(-60 + i * 96, 146, -290, 30) end
	-- the white iron footbridge
	for i = -7, 7 do
		local x = i * 20 + 30
		local function y(k) return 30 - k * k * 0.62 end
		S:box(x, y(i) - 4, -150, 21, 5, 26, "d8dcf0", "Metal")
		for _, z in { -138 } do
			S:rod(x, y(i), z, 1.4, 24, "f0f4ff", "Metal", { shadow = false })
			if i < 7 then
				S:bar(x, y(i) + 24, z, x + 20, y(i + 1) + 24, z, 1.6, "f0f4ff", "Metal", { shadow = false })
				S:bar(x, y(i) + 2, z, x + 20, y(i + 1) + 22, z, 1, "f0f4ff", "Metal", { shadow = false })
				S:bar(x, y(i) + 22, z, x + 20, y(i + 1) + 2, z, 1, "f0f4ff", "Metal", { shadow = false })
			end
		end
	end
	for _, s in { -1, 1 } do S:wall(30 + s * 148 - 14, 30 + s * 148 + 14, -40, 6, -170, -130, "a8432e", "Brick") end
	-- two narrowboats
	for i, b in { { 130, -80, "1c5a50", "c83040" }, { -120, -96, "283c80", "e0a030" } } do
		S:at(nil, 2464 + b[1], -40 + b[2])
		S:wall(-64, 60, -30, -12, -13, 13, b[3], "Wood")
		S:egg(62, -21, 0, 26, 9, 12, b[3], "Wood")
		S:wall(-48, 44, -12, 8, -11, 11, b[4], "Wood")
		S:wall(-52, 48, 8, 11, -13, 13, "f0e0c0", "Wood")
		for j = 0, 4 do S:disc(-38 + j * 19, -2, 11.6, 4.4, 2, "ffc860", "Neon", { shadow = false }) end
		S:at(nil, 2464, -40)
	end
	S:light(0, 30, -170, "ffa850", 2.4, 24)
	S:light(160, 30, -180, "ffa850", 2, 22)
	S:light(-188, 0, -170, "ffa040", 1.8, 18)
	S:light(20, 10, -60, "60a0ff", 1.6, 20)
	S:at("Bridge parapet", 2464, -30)
	S:wall(-278, 278, 34, 40, -4, 5, "8a88b0", "Metal")
	S:wall(-278, 278, 2, 6, -3, 3, "6a6890", "Metal")
	for i = 0, 18 do
		S:box(-276 + i * 30.6, 0, 0, 4, 36, 5, "6a6890", "Metal", { shadow = false })
		if i < 18 then
			S:beam(-274 + i * 30.6, 7, 0, -248 + i * 30.6, 34, 0, 2, 1.6, "6a6890", "Metal", { shadow = false })
			S:beam(-274 + i * 30.6, 34, 0, -248 + i * 30.6, 7, 0, 2, 1.6, "6a6890", "Metal", { shadow = false })
		end
	end
end

local function tramstop(S)
	S:at("Tram stop", 2424, -14)
	S:wall(-98, 98, 0, 3, -14, 12, "8a88a8", "Pavement")
	for _, x in { -86, -29, 29, 86 } do S:box(x, 0, -10, 3.4, 92, 3.4, "a8b0d0", "Metal") end
	S:wall(-88, 88, 18, 90, -11, -9.6, "90b4e0", "Glass", { t = 0.62, shadow = false })
	S:wall(-98, 98, 90, 97, -18, 14, "2a50c0", "Metal")
	S:wall(-96, 96, 88, 90, -14, 10, "cfe4ff", "Neon", { shadow = false })
	S:wall(-76, 8, 20, 24, -9, 2, "b8c0dc", "Metal")
	for _, x in { -66, 0 } do S:box(x, 3, -4, 4, 18, 4, "8a92b0", "Metal") end
	S:box(58, 26, -8, 34, 54, 2, "f0f4ff", nil)
	S:box(58, 66, -6.6, 30, 12, 1.4, "2a50c0", nil, { shadow = false })
	for i = 0, 5 do S:box(54, 32 + i * 5.4, -6.6, 22 - (i % 3) * 5, 2, 1.4, "5a6080", nil, { shadow = false }) end
	S:text(-10, 99, 2, 106, 15, "TRAM  2 MIN", "ffb040", "141020", { glow = 2.4, font = "Code", d = 5 })
	S:light(0, 80, 10, "cfe4ff", 2, 17)
end

local function hall(S)
	S:at("Symphony Hall", 3112, -48)
	for _, s in { -1, 1 } do
		S:wall(s * 182 - 58, s * 182 + 58, 0, 74, -80, 0, "a82438", "Brick")
		S:wall(s * 182 - 60, s * 182 + 60, 74, 84, -84, 6, "c83448", nil)
		for i = 0, 2 do
			S:wall(s * 182 - 46 + i * 34, s * 182 - 22 + i * 34, 2, 46, -2, 1.6, "ffb448", "Neon", { shadow = false })
			S:wall(s * 182 - 35 + i * 34, s * 182 - 33 + i * 34, 2, 46, 0, 3, "3a1428", nil, { shadow = false })
		end
		for i = 0, 3 do S:wall(s * 182 - 54 + i * 34, s * 182 - 48 + i * 34, 0, 74, -2, 5, "7c1a2c", "Brick") end
		S:light(s * 182, 34, 34, "ffb448", 2, 17)
		-- the steep frame either side of the glass
		S:beam(s * 124, 96, 6, 0, 232, 6, 11, 22, "c8c4e0", "Metal")
		S:wall(s * 119 - 5, s * 119 + 5, 0, 102, -20, 17, "c8c4e0", "Metal")
		S:beam(s * 128, 100, 8, 0, 240, 8, 3, 24, if s < 0 then CYAN else PINK, "Neon", { shadow = false })
	end
	-- the glass hall, with every floor lit up behind it
	local function roofline(x) return 228 - math.abs(x) * 1.1 end
	for i = -6, 6 do
		local x = i * 18
		local h = roofline(x)
		for j = 0, math.floor(h / 27) do
			local y0 = 2 + j * 27
			local y1 = math.min(h, y0 + 25)
			if y1 - y0 < 6 then continue end
			local k = (i * 3 + j * 5) % 7
			S:wall(x - 8.2, x + 8.2, y0, y1, -6, -3, if j < 3 then ({ "ffb040", "ffc860", "ffa030" })[1 + k % 3] elseif k < 3 then "ff9a48" elseif k < 5 then "4a58c0" else "2c3a90", if j < 3 or k < 3 then "Neon" else "Glass", { shadow = false })
		end
		S:box(x + 9, 0, 0, 1.8, roofline(x + 9) + 2, 3, "d8dcf4", "Metal", { shadow = false })
	end
	for j = 1, 7 do
		local y = j * 27
		local half = math.min(118, (228 - y) / 1.1)
		if half > 6 then S:wall(-half, half, y, y + 1.8, -2, 3, "d8dcf4", "Metal", { shadow = false }) end
	end
	-- curved ribs, and a chandelier like falling rain
	for _, s in { -1, 1 } do
		for k = 0, 1 do
			local last
			for j = 0, 6 do
				local u = j / 6
				local x, y = s * (108 - k * 40) * (1 - u ^ 1.8), 20 + (196 - k * 16) * u
				if last then S:bar(last[1], last[2], 5, x, y, 5, 2, "f0f0ff", "Metal", { shadow = false }) end
				last = { x, y }
			end
		end
	end
	for i = 0, 14 do
		local a = i * 2.4
		local r = 26 * math.sqrt(i / 15)
		S:box(math.cos(a) * r, 92 + (i * 7) % 40, 4 + math.sin(a) * 6, 2.2, 40 + (i * 11) % 34, 2.2, if i % 3 == 0 then "d0f8ff" else CYAN, "Neon", { shadow = false })
	end
	S:wall(-116, 116, 44, 52, -4, 12, "7c1a2c", "Metal")
	S:text(0, 42, 13, 150, 15, "SYMPHONY HALL", "ffffff", "5c1424", { glow = 2.4, d = 2 })
	for i = -2, 2 do S:wall(i * 22 - 9, i * 22 + 9, 1, 38, -2, 4, "3a2450", "Glass", { t = 0.2, shadow = false }) end
	S:light(0, 110, 40, CYAN, 2.6, 24)
	S:light(0, 30, 50, "ffb448", 3, 26)
end

local function library(S)
	S:at("The library", 3824, -230)
	S:wall(-206, 206, 0, 64, -120, -12, "3a3050", nil)
	S:wall(-200, 200, 3, 60, -14, -8, "ffb438", "Neon", { shadow = false })
	for i = 0, 22 do S:box(-200 + i * 18.2, 0, -6, if i % 4 == 0 then 4 else 1.8, 62, 3, "2a2444", "Metal", { shadow = false }) end
	for _, x in { -170, -62, 62, 170 } do S:wall(x - 7, x + 7, 0, 64, -20, 12, "5a2c50", nil) end
	S:wall(-246, 246, 62, 68, -130, 26, "c84a78", nil)
	local function tier(x0, x1, y0, y1, z, seed)
		S:wall(x0, x1, y0, y1, -120, z - 7, "2c2c58", nil)
		S:wall(x0 + 3, x1 - 3, y0 + 3, y1 - 3, z - 8, z - 5, "ffb438", "Neon", { shadow = false })
		-- some of the glass has the storm in it
		for i = 0, 11 do S:wall(x0 + 6 + (x1 - x0 - 12) * i / 12, x0 + 4 + (x1 - x0 - 12) * (i + 1) / 12, y0 + 4 + (i * 13) % 20, y0 + 20 + (i * 17) % 26, z - 6, z - 4.2, if i % 2 == 0 then "4a6ac8" else "ffd878", if i % 2 == 0 then "Glass" else "Neon", { shadow = false }) end
		for _, y in { y0, y1 } do S:wall(x0 - 3, x1 + 3, y - 3, y + 3, z - 12, z + 4, "3a3460", "Metal") end
		for _, x in { x0, x1 } do S:wall(x - 3, x + 3, y0, y1, z - 12, z + 4, "3a3460", "Metal") end
		-- the circles: big ones along the middle, small ones in the gaps
		local h = y1 - y0
		local n = math.round((x1 - x0) / (h * 0.94))
		for i = 0, n - 1 do
			local x = x0 + (x1 - x0) * (i + 0.5) / n
			S:arch(x, (y0 + y1) / 2, z, h * 0.44, 3.4, 4, 14, "1c1838", "Metal", 0, 360, { shadow = false })
			S:arch(x + (i % 2 == 0 and -6 or 7), (y0 + y1) / 2 + (if (i + seed) % 2 == 0 then 6 else -6), z + 2, h * 0.27, 2.6, 3, 12, "2a2450", "Metal", 0, 360, { shadow = false })
			if i < n - 1 then
				local g = x0 + (x1 - x0) * (i + 1) / n
				for _, s in { -1, 1 } do S:arch(g, (y0 + y1) / 2 + s * h * 0.34, z + 1, h * 0.12, 2.4, 3, 8, "1c1838", "Metal", 0, 360, { shadow = false }) end
			end
		end
	end
	tier(-246, 246, 70, 130, 24, 0)
	tier(-200, 180, 136, 192, 12, 1)
	S:wall(-206, 186, 192, 198, -120, 18, CYAN, "Neon", { shadow = false })
	S:wall(-206, 186, 198, 202, -124, 14, "3a3460", nil)
	-- the golden drum on the roof, where they keep the oldest books
	S:rod(-20, 200, -50, 70, 40, "ffc850", "Neon", { shadow = false })
	for i = 0, 17 do local a = math.pi * (i / 17) S:box(-20 + math.cos(a) * 71, 200, -50 + math.sin(a) * 71, 3, 40, 3, "b87828", "Metal", { shadow = false }) end
	S:rod(-20, 240, -50, 75, 6, "e0a040", "Metal")
	S:light(-150, 100, 90, "ffb440", 2, 26)
	S:light(0, 40, 70, "ffb440", 3, 28)
	S:light(150, 100, 90, "ffb440", 2, 26)
end

local function statue(S)
	S:at("The golden men", 4010, -36)
	local G, D, L = "e8a838", "b87820", "ffd878"
	local shiny = { r = 0.12 }
	S:wall(-40, 40, 0, 8, -28, 28, "a8a0b8", "Marble")
	S:wall(-33, 33, 8, 52, -22, 22, "d8d0dc", "Marble")
	S:wall(-26, 26, 14, 46, 21, 23.6, "b8b0c4", "Marble", { shadow = false })
	S:wall(-38, 38, 52, 59, -26, 26, "c4bccc", "Marble")
	for i = -1, 1 do
		local x, z = i * 20, if i == 0 then -8 else 4
		local y = 59 + (if i == 0 then 5 else 0)
		S:bar(x - 4, y, z, x - 3, y + 24, z, 4, D, nil, shiny)
		S:bar(x + 4, y, z + 3, x + 3, y + 24, z, 4, D, nil, shiny)
		S:cone(x, y + 12, z - 1, 11, 8, 20, 3, D, nil, 1, shiny)
		S:egg(x, y + 40, z, 10, 16, 8, G, nil, shiny)
		S:ball(x, y + 61, z, 6.6, L, nil, shiny)
		S:egg(x, y + 65, z - 2, 7.6, 5, 7, G, nil, shiny)
		S:bar(x - 9, y + 48, z, x - 7 - i * 4, y + 32, z + 11, 3.2, G, nil, shiny)
		S:bar(x + 9, y + 48, z, x + 7 - i * 4, y + 32, z + 11, 3.2, G, nil, shiny)
	end
	-- the plans they are arguing over
	S:put("box", S.spot(0, 92, 20) * S.pitch(0.5), S.v(52, 2, 20), L, nil, shiny)
	S:bar(-26, 92, 20, -26, 86, 30, 2.4, L, nil, shiny)
	S:bar(26, 92, 20, 26, 86, 30, 2.4, L, nil, shiny)
	S:light(0, 84, 60, "ffd060", 3, 18)
	S:light(-30, 20, 50, "ffd060", 1.4, 12)
end

local function wheel(S)
	-- src/client/View turns it
	S:at("Wheel", 4130, -420)
	local R = 176
	local y = 210
	S:arch(0, y, 10, R, 6, 7, 30, { "6a78c8", "8a5ac8" }, "Metal", 0, 360, { shadow = false })
	S:arch(0, y, -14, R, 6, 7, 30, { "6a78c8", "8a5ac8" }, "Metal", 0, 360, { shadow = false })
	S:arch(0, y, 14, R - 12, 2.6, 2, 30, { PINK, CYAN, VIOLET }, "Neon", 0, 360, { shadow = false })
	for i = 0, 11 do
		local a = i * math.pi / 6
		S:bar(0, y, 0, math.cos(a) * R, y + math.sin(a) * R, 0, 1.6, "9aa4e0", "Metal", { shadow = false })
	end
	S:put("rod", S.spot(0, y, 0) * S.yaw(math.pi / 2), S.v(40, 34, 34), "4a58a8", "Metal")
	S:disc(0, y, 21, 10, 3, PINK, "Neon", { shadow = false })
	S:at("Wheel pods", 4130, -420)
	for i = 0, 11 do
		local a = i * math.pi / 6
		S:box(math.cos(a) * R, y + math.sin(a) * R - 16, 0, 24, 20, 22, "e8ecff", nil, { name = "Pod", shadow = false })
	end
	S:at("Wheel legs", 4130, -420)
	for _, s in { -1, 1 } do
		S:bar(0, y, 20, s * 90, -40, 30, 5, "4a58a8", "Metal", { shadow = false })
		S:bar(0, y, -20, s * 90, -40, -30, 5, "4a58a8", "Metal", { shadow = false })
	end
	S:light(0, y, 60, VIOLET, 2, 30)
end

return function(S)
	S:ground(-520, 4700, { back = "5c5880", backm = "Pavement", road = "4c4a72", roadm = "Asphalt", kerb = "7c78a4", front = "54507a", frontm = "Pavement", puddles = "4a5a9a" })
	-- the tram rails, in their own paved track
	S:at("Tram rails", 0, 0)
	for i = 0, 10 do
		S:wall(-520 + i * 475, -45 + i * 475, -2, -0.5, 8, 46, "5c5674", "Cobblestone", { shadow = false })
		for _, z in { 15, 37 } do S:wall(-520 + i * 475, -45 + i * 475, -1, 0, z - 1.2, z + 1.2, "c8d0f0", "Metal", { shadow = false, r = 0.25 }) end
	end
	S:at("Wet light", 0, 0)
	for _, g in { { 350, "ffb448", 240 }, { 812, PINK }, { 944, CYAN }, { 1078, SCARLET }, { 1206, VIOLET }, { 1540, PINK, 60 }, { 1590, CYAN, 60 }, { 1734, VIOLET }, { 1862, SCARLET }, { 1996, CYAN }, { 2124, PINK }, { 2424, "a8d0ff", 180 }, { 2940, "ffb448" }, { 3112, CYAN, 120 }, { 3112, "ffb448", 200 }, { 3290, "ffb448" }, { 3700, "ffb440", 220 }, { 3920, "ffb440", 160 }, { 4010, "ffd060", 80 } } do
		S:shine(g[1], g[3] or 110, g[2], 9)
	end
	S:at("Behind", 0, 0)
	S:wall(-900, 5600, -420, 90, -1010, -990, "2c2a5c", nil, { shadow = false })
	S:wall(-520, 2180, -30, 0, -460, -40, "3c3a5c", "Pavement", { shadow = false })
	S:wall(2748, 4700, -30, 0, -460, -40, "4a486c", "Pavement", { shadow = false })
	for i = 1, 15 do
		local x = -700 + i * 400 + S:roll(-80, 80)
		local w, h = S:roll(130, 240), S:roll(260, 560)
		S:wall(x - w / 2, x + w / 2, -60, h, -960, -880, S:pick({ "343466", "2c2e5e", "3e3a70" }), "Concrete", { shadow = false })
		S:wall(x - w / 2, x + w / 2, h, h + 5, -962, -876, S:pick({ PINK, CYAN, VIOLET, "ffb448" }), "Neon", { shadow = false })
		for j = 1, 14 do S:box(x + S:roll(-0.42, 0.42) * w, S:roll(0.2, 0.95) * h, -878, 13, 10, 2, S:pick({ "ffc060", "80b0ff", "ff90b0", "ffd890" }), "Neon", { shadow = false }) end
	end
	granite(S, -520, 158)
	cornerhouse(S)
	granite(S, 542, 752)
	strip(S, 1010)
	granite(S, 1268, 1486)
	chapel(S)
	granite(S, 1638, 1672)
	strip(S, 1930, true)
	canal(S)
	tramstop(S)
	granite(S, 2744, 2868)
	hall(S)
	granite(S, 3358, 3470)
	library(S)
	wheel(S)
	statue(S)
	S:at("Square", 0, -30)
	for x = 3520, 4640, 84 do
		S:wall(x, x + 62, 0, 13, -8, 8, "8a86a8", "Granite")
		S:wall(x + 2, x + 60, 1, 4, 7, 9, if (x // 84) % 2 == 0 then PINK else CYAN, "Neon", { shadow = false })
	end
	S:at("Ropes", 0, -8)
	for _, x in { 740, 874, 1000, 1140, 1266, 1672, 1800, 1926, 2060, 2186 } do
		S:rod(x, 0, 0, 5, 3, "f0c050", "Metal")
		S:rod(x, 0, 0, 1.6, 36, "f0c050", "Metal", { shadow = false })
		S:ball(x, 37, 0, 3, "f8d878", "Metal")
	end
	S:at("Lamps", 0, -12)
	for _, x in { 64, 620, 1380, 1668, 2230, 2640, 2810, 3410, 3570, 3760, 4160, 4400 } do
		S:streetlamp(x, 0, 200, "8a90c0", "c8f0ff", { arms = { -1, 1 }, reach = 20, range = 20, bright = 1.8 })
	end
	-- the wires the trams run under
	S:at("Tram wires", 0, 26)
	for i = 0, 5 do S:bar(-520 + i * 870, 236, 0, 350 + i * 870, 236, 0, 0.7, "14142c", nil, { shadow = false }) end
	S:sky({ { 0, "0a0c28" }, { 0.34, "1a1c4c" }, { 0.56, "34306e" }, { 0.7, "5c3a80" }, { 0.8, "9c4880" }, { 1, "9c4880" } }, function(s)
		for i = 1, 26 do
			local big = i % 2 == 0
			s:egg(-2900 + i * 220, 330 + (i * 149) % 520, -2230 - i, s:roll(240, 460), s:roll(40, 84), 24, ({ "262a58", "30346a", "1c2048", "3e3c74" })[1 + i % 4], nil, { t = if big then 0.15 else 0.35, shadow = false })
		end
	end)
end
