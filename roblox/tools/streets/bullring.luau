--!nocheck
-- The Bullring, rain-slicked dusk: the bronze bull, West Mall, the glass canopies, Nelson, the market, the disc-covered store and St Martin's.
local BRONZE, DARK, GLEAM = "b9803f", "8a5a30", "e0a85c"
local SHINE = { r = 0.1 }
local STEEL, PALE = "5a6a9a", "b8c4e4"
local SAND = "a89a9c"

local function bull(S)
	S:at("Bull", 268, 10)
	S:egg(0, 4, 0, 88, 8, 30, "4a4a66", "Slate")
	S:egg(0, 10, 0, 76, 6, 24, "6a5040", "Metal")
	-- he is twisting round to look at you, head low, tail up
	S:egg(20, 62, 0, 40, 23, 19, BRONZE, nil, SHINE)
	S:egg(-16, 66, 0, 34, 28, 21, BRONZE, nil, SHINE)
	S:egg(-30, 84, 0, 24, 18, 16, GLEAM, nil, SHINE)
	S:egg(46, 66, 0, 20, 22, 17, BRONZE, nil, SHINE)
	S:egg(-48, 68, 6, 20, 19, 15, BRONZE, nil, SHINE)
	S:egg(-66, 62, 12, 17, 15, 13, BRONZE, nil, SHINE)
	S:egg(-78, 54, 16, 11, 10, 10, DARK, nil, SHINE)
	S:ball(-82, 52, 24, 2.2, "2a1a14")
	for _, s in { -1, 1 } do
		S:bar(-64, 74, 12 + s * 8, -74, 84, 12 + s * 20, 4, GLEAM, nil, SHINE)
		S:bar(-74, 84, 12 + s * 20, -88, 92, 12 + s * 22, 2.4, "f0c888", "Metal")
		S:ball(-72, 66, 12 + s * 9, 2.2, "1a1010")
		S:egg(-58, 72, 12 + s * 14, 7, 4, 3, DARK, nil, SHINE)
	end
	local function leg(x0, y0, z0, x1, y1, x2, y2, z2)
		S:bar(x0, y0, z0, x1, y1, (z0 + z2) / 2, 8.5, BRONZE, nil, SHINE)
		S:ball(x1, y1, (z0 + z2) / 2, 8, BRONZE, nil, SHINE)
		S:bar(x1, y1, (z0 + z2) / 2, x2, y2, z2, 5, DARK, nil, SHINE)
		S:cone(x2, y2 - 8, z2, 7, 5, 9, 2, "3a2818", "Metal")
	end
	leg(-22, 56, 13, -38, 36, -30, 18, 16)
	leg(-16, 56, -13, -12, 34, -20, 16, -16)
	leg(44, 58, 12, 56, 38, 46, 16, 15)
	leg(40, 58, -12, 34, 38, 44, 16, -15)
	local pts = { { 62, 78 }, { 76, 86 }, { 84, 98 }, { 80, 110 }, { 70, 114 } }
	for i = 1, #pts - 1 do
		S:bar(pts[i][1], pts[i][2], 0, pts[i + 1][1], pts[i + 1][2], 0, 3, BRONZE, nil, SHINE)
	end
	S:egg(68, 114, 0, 8, 6, 5, DARK, nil, SHINE)
	S:light(-30, 30, 60, "ffc880", 2, 14)
end

local function westmall(S)
	S:at("West Mall", 452, -30)
	S:wall(-211, 211, 0, 150, -90, -12, SAND, "Limestone")
	S:wall(-211, 211, 150, 160, -94, -8, PALE, "Metal")
	for _, s in { -1, 1 } do
		-- the stone wings, and the two fins either side of the glass
		S:wall(s * 158 - 52, s * 158 + 52, 0, 138, -60, 0, "b8a8a4", "Limestone")
		S:wall(s * 158 - 54, s * 158 + 54, 138, 146, -62, 4, PALE, "Metal")
		S:wall(s * 104 - 11, s * 104 + 11, 0, 178, -40, 12, "c4b4ae", "Limestone")
		S:wall(s * 104 - 13, s * 104 + 13, 178, 184, -42, 14, PALE, "Metal")
		S:box(s * 158 - 24, 52, 2, 26, 74, 3, "3a50c8", "Fabric")
		S:box(s * 158 + 24, 52, 2, 26, 74, 3, "b02878", "Fabric")
		for i = 0, 3 do
			S:box(s * 158 - 24, 60 + i * 16, 4, 16 - i * 3, 5, 1, "8ab0ff", nil, { shadow = false })
			S:box(s * 158 + 24, 60 + i * 16, 4, 5 + i * 3, 5, 1, "ff8ac8", nil, { shadow = false })
		end
		S:wall(s * 158 - 42, s * 158 + 42, 4, 40, -2, 1.5, "ffb860", "Neon", { shadow = false })
		for i = 0, 4 do S:box(s * 158 - 42 + i * 21, 2, 1.5, 3, 40, 3, "4a4a70") end
		S:wall(s * 158 - 46, s * 158 + 46, 40, 45, -2, 14, STEEL, "Metal")
	end
	-- the curved glass front
	local n = 11
	for i = 0, n - 1 do
		local a = math.rad(-62 + 124 * (i + 0.5) / n)
		local x, z = math.sin(a) * 100, math.cos(a) * 62 - 36
		local turn = S.yaw(a)
		for j = 0, 4 do
			local lit = (i * 3 + j * 5) % 7
			S:box(x, 40 + j * 24, z, 18.6, 22.5, 2, if lit < 2 then "ffc070" elseif lit < 4 then "6a8ae8" else "3a5ac0", if lit < 2 then "Neon" else "Glass", { turn = turn, shadow = false, r = if lit >= 2 then 0.15 else nil })
		end
		S:box(x, 0, z, 18.6, 38, 2, if i % 3 == 1 then "ffd090" else "ffb050", "Neon", { turn = turn, shadow = false })
		local b = math.rad(-62 + 124 * i / n)
		S:rod(math.sin(b) * 101, 0, math.cos(b) * 63 - 36, 1.4, 160, PALE, "Metal")
		S:box(x, 37, z + 2, 20, 3, 4, PALE, "Metal", { turn = turn })
		S:box(x, 158, z + 1, 21, 5, 14, PALE, "Metal", { turn = turn })
	end
	for j = 1, 4 do
		for i = 0, n - 1 do
			local a = math.rad(-62 + 124 * (i + 0.5) / n)
			S:box(math.sin(a) * 101, 38 + j * 24, math.cos(a) * 63 - 36, 19.4, 1.6, 2, PALE, "Metal", { turn = S.yaw(a), shadow = false })
		end
	end
	S:text(0, 42, 34, 92, 15, "BULLRING", "ffffff", "2a3470", { glow = 2.2, d = 3 })
	S:light(0, 60, 70, "ffc070", 2.2, 24)
	S:light(-158, 30, 30, "ffb860", 1.4, 15)
	S:light(158, 30, 30, "ffb860", 1.4, 15)
end

local function skyplane(S, x, flip)
	S:at("SkyPlane", x, -34, flip)
	-- two rows of shops with a walkway between them
	S:wall(-325, 325, 0, 98, -96, -44, "6a6688", "Concrete")
	S:wall(-325, 325, 48, 56, -46, -8, PALE, "Concrete")
	S:wall(-325, 325, 96, 104, -96, -36, PALE, "Concrete")
	local cs = { "ffb850", "ffd898", "ffa040", "ffc878", "ffe0b0" }
	local names = { "RADIO", "KITE", "NORTH", "FABLE", "OPAL", "LUNA" }
	local tint = { "ffffff", "ff90c0", "90d0ff", "ffe080", "a0ffd0", "ffb080" }
	for i = 0, 5 do
		local a, b = -322 + i * 108, -322 + (i + 1) * 108 - 5
		S:wall(a, b, 2, 40, -46, -42, cs[1 + i % 5], "Neon", { shadow = false })
		S:text((a + b) / 2, 38, -38, 62, 10, names[1 + i], tint[1 + i], "2a2a50", { glow = 2, d = 3 })
		S:wall(a, b, 58, 92, -46, -43, cs[1 + (i + 2) % 5], if i % 3 == 1 then "Glass" else "Neon", { shadow = false })
		for j = 0, 4 do
			S:box(a + (b - a) * j / 4, 0, -41, 2, 94, 2.4, "4a4a74", "Metal", { shadow = false })
		end
		-- people shapes in the windows, so they do not look empty
		for j = 0, 2 do
			local u = a + 16 + j * 32 + S:roll(-6, 6)
			S:box(u, 3, -40.5, 6, 20, 1, S:pick({ "6a3a50", "3a4a7a", "7a4a30", "4a6a60" }), nil, { shadow = false })
			S:ball(u, 27, -40.5, 3, "8a5a40", nil, { shadow = false })
		end
	end
	S:wall(-325, 325, 70, 72, -10, -8, PALE, "Metal")
	for i = 0, 20 do S:box(-325 + i * 32.5, 56, -9, 1.6, 15, 1.6, PALE, "Metal", { shadow = false }) end
	S:wall(-325, 325, 57, 69, -10, -9, "8ab0ff", "Glass", { t = 0.6, shadow = false })
	-- the canopy: glass leaves that rise and fall, held up by steel trees
	local N = 26
	local function top(u) return 134 + math.sin(u * math.pi * 4 + 0.6) * 11 end
	for i = 0, N - 1 do
		local u0, u1 = i / N, (i + 1) / N
		local x0, x1 = -325 + 650 * u0, -325 + 650 * u1
		S:beam(x0, top(u0), -28, x1, top(u1), -28, 2, 96, if i % 2 == 0 then "7aa0f0" else "98b8ff", "Glass", { t = 0.35, shadow = false })
		S:beam(x0, top(u0) + 1, 21, x1, top(u1) + 1, 21, 4.5, 3, "e0e8ff", "Metal")
		S:bar(x0, top(u0) - 1, -74, x0, top(u0) + 1, 20, 1.2, "e0e8ff", "Metal", { shadow = false })
	end
	for i = 0, 5 do
		local u = (i + 0.5) / 6
		local cx = -325 + 650 * u
		S:rod(cx, 0, 2, 3.4, 92, "d0d8f4", "Metal")
		for _, s in { -1, -0.4, 0.4, 1 } do
			local v = math.clamp(u + s * 0.062, 0, 1)
			S:bar(cx, 88, 2, -325 + 650 * v, top(v) - 2, 10 - math.abs(s) * 14, 1.6, "d0d8f4", "Metal")
		end
	end
	S:light(-210, 30, 14, "ffb85c", 1.6, 20)
	S:light(0, 30, 14, "ffb85c", 1.6, 20)
	S:light(210, 30, 14, "ffb85c", 1.6, 20)
end

local function stall(S, x, c1, c2)
	S:at("Market stall", x, -16)
	for _, a in { -58, 58 } do
		for _, z in { -18, 16 } do S:rod(a, 0, z, 1.8, 74, "d8dcf0", "Metal") end
	end
	S:awning(-64, 64, 92, -22, 46, 16, c1, c2, 12)
	S:wall(-58, 58, 0, 26, -14, 12, "6a4a3a", "WoodPlanks")
	for i = 0, 5 do
		local u = -48 + i * 19
		S:box(u, 26, 4, 17, 7, 18, "9a6a40", "Wood")
		local c = ({ "f08a28", "d83a30", "7ab83c", "f0d040", "a83868", "e8a050" })[1 + i]
		for j = 0, 3 do S:ball(u - 5 + (j % 2) * 10, 35, 0 + math.floor(j / 2) * 9, 4.6, c, nil, { shadow = false }) end
	end
	S:light(0, 68, 14, "ffd080", 2, 15)
end

local function nelson(S)
	S:at("Nelson", 2440, -46)
	S:rod(0, 0, 0, 52, 5, "9a8c94", "Limestone")
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		local x, z = math.cos(a) * 46, math.sin(a) * 46
		S:rod(x, 5, z, 1.2, 20, "20263c", "Metal")
		S:ball(x, 27, z, 2.2, "20263c", "Metal")
		local b = (i + 1) / 16 * math.pi * 2
		S:bar(x, 20, z, math.cos(b) * 46, 20, math.sin(b) * 46, 1, "20263c", "Metal", { shadow = false })
	end
	S:cone(0, 5, 0, 36, 27, 16, 3, "b0a098", "Limestone", 1)
	S:rod(0, 20, 0, 27, 34, "c0b0a4", "Limestone")
	S:rod(0, 34, 0, 28.5, 8, "a8988c", "Limestone")
	S:rod(0, 54, 0, 32, 6, "cabaae", "Limestone")
	S:rod(0, 60, 0, 22, 6, "8a7a78", "Limestone")
	local B = "4e6a70"
	S:bar(-6, 66, 0, -5, 92, 0, 5, B, "Metal")
	S:bar(7, 66, 2, 5, 92, 0, 5, B, "Metal")
	S:egg(0, 106, 0, 13, 20, 9, B, "Metal")
	S:bar(-12, 116, 0, -18, 96, 6, 4, B, "Metal")
	S:bar(12, 116, 0, 18, 100, 4, 4, B, "Metal")
	S:bar(18, 100, 4, 20, 84, 8, 3, B, "Metal")
	S:ball(0, 133, 0, 7.5, "6a868a", "Metal")
	S:egg(0, 142, 0, 15, 5, 7, B, "Metal")
	S:egg(0, 147, 0, 8, 6, 5, B, "Metal")
	-- the anchor beside him, and the bow of his ship
	S:bar(22, 66, 6, 22, 92, 6, 1.8, B, "Metal")
	S:arch(22, 72, 6, 9, 3, 3, 6, B, "Metal", 180, 360)
	S:egg(-24, 74, -4, 9, 14, 8, B, "Metal")
	S:light(0, 40, 62, "ffd8a0", 1.8, 16)
end

--- The department store: a soft blue shape with thousands of spun discs on it. Here it is four hundred.
local function selfridges(S)
	S:at("Disc store", 2950, -190)
	local function shape(u)
		-- how high it is, and how far forward it comes, along its length
		local h = 182 + 20 * math.sin(u * math.pi * 1.3 + 0.5) - 78 * math.max(0, u - 0.74)
		local d = 78 * math.sin(math.clamp(u * 1.04 - 0.02, 0.012, 0.988) * math.pi) ^ 0.45
		return h, d
	end
	local function swell(v)
		return 1 + 0.16 * math.sin(v * math.pi * 1.15 + 0.3) - (if v > 0.84 then (v - 0.84) * 1.9 else 0)
	end
	local W, N = 440, 33
	for i = 0, 15 do
		local u = (i + 0.5) / 16
		local h, d = shape(u)
		for j = 0, 4 do
			local v = (j + 0.5) / 5
			S:box(-W / 2 + W * u, h * j / 5, -40, W / 16 + 1, h / 5 + 1, (d * swell(v) + 36) * 2 - 46, if j % 2 == 0 then "3250b8" else "2c48ac", nil, { shadow = j == 4 })
		end
		S:egg(-W / 2 + W * u, h, -30, W / 16, 9, d * 0.7, "3250b8", nil, { shadow = false })
	end
	for i = 0, N - 1 do
		local u = (i + 0.5) / N
		local h, d = shape(u)
		local _, d2 = shape(math.min(1, u + 0.02))
		local yaw = -math.atan2(d2 - d, W * 0.02) * 0.8
		for j = 0, math.floor(h / 13.2) do
			local y = 8 + j * 13.2 + (i % 2) * 6.6
			local v = y / h
			if v > 1 or (y < 44 and math.abs(u - 0.5) < 0.25) then continue end
			local pitch = -math.cos(v * math.pi * 1.15 + 0.3) * 0.4 - (if v > 0.84 then 0.7 else 0)
			local bright = (i * 5 + j * 3) % 11
			S:spun(-W / 2 + W * u, y, d * swell(v) - 1, 6.3, yaw, pitch, if bright == 0 then "ffffff" elseif bright < 5 then "c4d6ff" else "a0b8f8")
		end
	end
	-- the way in, and the glass bridge to the car park
	S:egg(0, 4, 58, 104, 38, 30, "ffb050", "Neon", { shadow = false })
	S:egg(0, 4, 52, 114, 46, 30, "24306a", nil)
	for i = -3, 3 do S:box(i * 26, 0, 87, 2, 34 - math.abs(i) * 5, 3, "24306a") end
	for i = 0, 9 do
		S:arch(212 + i * 15, 132 - i * 1.2, 10, 15, 2, 3, 7, "d8e6ff", nil, 0, 180)
	end
	S:beam(206, 130, 10, 360, 118, 10, 4, 30, "c8d8ff")
	S:light(0, 40, 124, "ffb860", 2.4, 26)
	S:light(-120, 130, 130, "b0c4ff", 2, 26)
	S:light(140, 110, 120, "b0c4ff", 1.6, 24)
end

local function church(S)
	S:at("St Martin's", 3262, -210)
	local st, dk, lt = "8a7c84", "6a6074", "a89a9c"
	-- the tower and its spire
	S:wall(-150, -84, 0, 168, -40, 26, st, "Limestone")
	for _, s in { -1, 1 } do
		S:wall(-117 + s * 33 - 6, -117 + s * 33 + 6, 0, 150, -46, 34, lt, "Limestone")
		S:wall(-117 + s * 33 - 5, -117 + s * 33 + 5, 150, 186, -10, 30, lt, "Limestone")
		S:cone(-117 + s * 33, 186, 24, 6, 0.8, 26, 5, lt, "Limestone")
		S:cone(-117 + s * 33, 168, -34, 6, 0.8, 30, 5, lt, "Limestone")
	end
	S:window(-117, 18, 26, 26, 28, { arch = true, lit = "ffb048", frame = lt, cols = 3 })
	S:window(-117, 78, 20, 28, 28, { arch = true, lit = "ffb048", frame = lt, cols = 2 })
	S:disc(-117, 64, 29, 9, 3, "f0e8d8")
	for _, s in { -10, 10 } do S:window(-117 + s, 122, 11, 30, 28, { arch = true, lit = false, frame = lt, sill = false }) end
	S:cone(-117, 168, -6, 34, 1.4, 142, 20, { dk, st }, "Slate", 1)
	S:bar(-117, 308, -6, -117, 328, -6, 1.2, "e0b050", "Metal")
	-- the nave
	S:wall(-84, 150, 0, 66, -60, 10, st, "Limestone")
	S:wall(-84, 150, 66, 92, -44, -8, lt, "Limestone")
	S:roof(-84, 154, 92, -52, 0, 40, "4a5284", "Slate")
	S:lean(-84, 154, 66, -12, 16, 20, "4a5284", "Slate")
	for i = 0, 4 do
		local x = -60 + i * 46
		S:wall(x - 27, x - 20, 0, 74, 8, 20, lt, "Limestone")
		S:cone(x - 23.5, 74, 14, 5, 0.8, 16, 3, lt, "Limestone")
		S:window(x, 20, 20, 22, 10.5, { arch = true, lit = if i % 2 == 0 then "ffb048" else "ff9040", frame = lt, cols = 3, rows = 1 })
		S:window(x, 72, 9, 8, -7, { arch = true, lit = "ffb048", frame = lt, cols = 1, rows = 1, sill = false })
	end
	S:gable(168, 92, -24, 58, 46, 40, st, "Limestone")
	S:wall(140, 196, 0, 92, -44, 20, st, "Limestone")
	S:window(168, 26, 30, 40, 21, { arch = true, lit = "ffb048", frame = lt, cols = 3, rows = 2 })
	S:light(-60, 40, 60, "ffb870", 1.6, 20)
end

local function rotunda(S, x, z)
	S:at("Rotunda", x, z)
	S:rod(0, 0, 0, 170, 40, "3a4484", "Concrete")
	S:rod(0, 8, 0, 168, 26, "ffb860", "Neon", { shadow = false })
	S:rod(0, 40, 0, 180, 10, "8a98cc", "Concrete")
	for i = 0, 17 do
		S:rod(0, 54 + i * 26, 0, 118, 12, if i % 3 == 0 then "7a8cd0" else "6a7ac0", "Concrete")
		S:rod(0, 66 + i * 26, 0, 114, 14, if i % 4 == 2 then "3a3a68" else "222c60", "Glass")
	end
	for i = 1, 44 do
		local a = S:roll(-1.3, 1.3)
		S:box(math.sin(a) * 114, 68 + math.floor(S:roll(0, 18)) * 26, math.cos(a) * 114, 16, 10, 5, "ffc070", "Neon", { turn = S.yaw(a), shadow = false })
	end
	S:rod(0, 522, 0, 100, 18, "8a98cc", "Concrete")
end

return function(S)
	S:ground(-520, 4000, { back = "7a7e98", backm = "Slate", road = "5c6284", roadm = "Slate", kerb = "8a90ac", front = "565c7c", frontm = "Slate", puddles = "4a568a" })
	S:at("Paving", 0, 0)
	for i = 0, 44 do S:box(-500 + i * 100, -1, 98, 1.6, 0.3, 184, "40466c", nil, { shadow = false }) end
	for _, z in { 46, 92, 138 } do for i = 0, 8 do S:box(-270 + i * 500, -1, z, 500, 0.3, 1.4, "40466c", nil, { shadow = false }) end end
	rotunda(S, 980, -900)
	S:at("Far buildings", 0, 0)
	S:wall(-900, 4800, -420, 84, -1010, -990, "3a4478", "Concrete", { shadow = false })
	for i = 1, 50 do S:box(-800 + i * 110 + S:roll(-40, 40), S:roll(8, 66), -988, 26, 10, 2, S:pick({ "ffc878", "90b0ff", "ffb050" }), "Neon", { shadow = false }) end
	S:wall(-520, 4000, -30, 0, -420, -54, "5a6084", "Slate", { shadow = false })
	for i, b in { { 1700, 260, 300 }, { 2000, 220, 380 }, { 2300, 300, 300 }, { 2560, 180, 430 }, { 3640, 280, 380 }, { 3960, 240, 460 }, { -100, 300, 340 }, { 360, 200, 420 } } do
		S:wall(b[1] - b[2] / 2, b[1] + b[2] / 2, 0, b[3], -1100, -1000, if i % 2 == 0 then "3c4680" else "4a5490", "Concrete", { shadow = false })
		for j = 1, 12 do
			S:box(b[1] + S:roll(-0.44, 0.44) * b[2], S:roll(0.3, 0.94) * b[3], -998, 15, 10, 2, S:pick({ "ffc878", "90b0ff", "ffb050" }), "Neon", { shadow = false })
		end
	end
	westmall(S)
	skyplane(S, 1110)
	skyplane(S, 1758, true)
	selfridges(S)
	church(S)
	nelson(S)
	stall(S, 2216, "d84860", "f4ecdc")
	stall(S, 2640, "3a78d0", "f4ecdc")
	-- a low stone wall with lights let into it, all the way along the square
	S:at("Square wall", 0, -44)
	for _, r in { { -520, 232 }, { 2092, 4000 } } do
		local n = math.ceil((r[2] - r[1]) / 400)
		for i = 0, n - 1 do
			local a, b = r[1] + (r[2] - r[1]) * i / n, r[1] + (r[2] - r[1]) * (i + 1) / n
			S:wall(a, b, 0, 27, -8, 8, "9c94a4", "Limestone")
			S:wall(a, b, 27, 32, -11, 11, "c0b8c0", "Limestone")
		end
		for x = r[1] + 40, r[2] - 20, 88 do S:box(x, 8, 8.4, 13, 9, 1.4, "ffd090", "Neon", { shadow = false }) end
	end
	bull(S)
	S:at("Planters", 0, -16)
	for _, x in { 716, 1440, 2080, 2340, 2544, 2770, 2900, 3410, 3700 } do
		S:cone(x, 0, 0, 15, 19, 22, 3, "4a5078", "Slate")
		for i = 0, 6 do
			local a = i * 0.9
			S:egg(x + math.cos(a) * 9, 28 + (i % 3) * 7, math.sin(a) * 9, 11, 11, 10, ({ "2c6a5a", "3a7a60", "246050" })[1 + i % 3], "Grass")
		end
	end
	S:at("Lamps", 0, -12)
	for _, x in { 90, 690, 1434, 2090, 2560, 2960, 3390, 3760 } do
		S:streetlamp(x, 0, 186, "8a96c8", "f4f4ff", { arms = { -1, 1 }, reach = 22, range = 18, bright = 1.5 })
	end
	S:sky({ { 0, "10163e" }, { 0.35, "24306e" }, { 0.55, "4a4c94" }, { 0.66, "9a6a9c" }, { 0.74, "e8a088" }, { 1, "e8a088" } }, function(s)
		for i = 1, 18 do
			s:egg(-2700 + i * 300, 250 + (i * 131) % 620, -2240 - i, s:roll(240, 460), s:roll(18, 44), 20, if i % 3 == 0 then "5a5a9c" else "2e3874", nil, { t = 0.3, shadow = false })
		end
	end)
end
