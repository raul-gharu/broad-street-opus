--!nocheck
--[[
	Everything on the street that can be broken, picked up or run over by. Each one is a model standing on its own spot, in
	the same sizes as the browser version's drawings. Change any of them in Studio: they live in ReplicatedStorage > Models.
]]
local Kit = require("./kit")
local CFrame = Kit.yaw(0).new
local FLAT = { shadow = false }

local make = {}

-- ---------------------------------------------------------------- street furniture
function make.bench(S)
	for _, x in { -27, 27 } do
		S:box(x, 0, -6, 4, 46, 4, "1d6a50", "Metal")
		S:box(x, 0, 9, 4, 20, 4, "1d6a50", "Metal")
		S:box(x, 20, 1, 4, 4, 20, "1d6a50", "Metal")
		S:box(x, 31, 2, 4, 3, 16, "e8b84a", "Metal", FLAT)
	end
	for i, z in { -4, 2, 8 } do S:box(0, 24, z, 64, 3, 5, if i % 2 == 0 then "b0683c" else "a05a34", "Wood") end
	for i, y in { 29, 38, 46 } do S:box(0, y, -7, 64, 6, 3, if i % 2 == 0 then "b0683c" else "a05a34", "Wood") end
end
function make.bin(S)
	S:rod(0, 0, 0, 10, 36, "1d6a50", "Metal")
	for i = 0, 11 do
		local a = i * math.pi / 6
		S:box(math.cos(a) * 10, 3, math.sin(a) * 10, 2, 30, 2, "15503c", "Metal", FLAT)
	end
	S:rod(0, 26, 0, 11, 4, "e0a830", "Metal")
	S:rod(0, 35, 0, 12, 4, "1d6a50", "Metal")
	S:egg(-2, 40, 1, 7, 4, 6, "1a1a24", "Fabric", FLAT)
	S:box(5, 39, 2, 7, 3, 5, "f0ece0", "Fabric", { shadow = false, turn = Kit.roll_z(0.3) })
end
function make.crate(S)
	S:box(0, 0, 0, 30, 32, 24, "b8864c", "WoodPlanks")
	for _, y in { 0, 28 } do S:box(0, y, 0, 33, 5, 27, "d8a868", "Wood") end
	for _, x in { -14.5, 14.5 } do for _, z in { -11.5, 11.5 } do S:box(x, 4, z, 5, 25, 5, "d8a868", "Wood", FLAT) end end
	S:beam(-12, 6, 13, 12, 27, 13, 4, 2, "d8a868", "Wood", FLAT)
end
function make.table(S)
	S:rod(0, 0, 0, 11, 3, "2c2c3a", "Metal")
	S:rod(0, 2, 0, 2.6, 38, "2c2c3a", "Metal")
	S:rod(0, 38, 0, 18, 3, "b8c4d4", "Metal")
	S:rod(-5, 41, 2, 2, 5, "d83038", nil, FLAT)
	S:rod(5, 41, -2, 2, 6, "f4f0e8", nil, FLAT)
	for _, s in { -1, 1 } do
		for _, z in { -6, 6 } do
			S:bar(s * 20, 0, z, s * 21, 22, z, 1, "b0b8c8", "Metal", FLAT)
			S:bar(s * 35, 0, z, s * 35, 47, z, 1, "b0b8c8", "Metal", FLAT)
		end
		S:box(s * 28, 21, 0, 18, 3, 15, "2458c8", nil)
		S:box(s * 35, 33, 0, 2, 13, 14, "2458c8", nil)
	end
end
function make.bollard(S)
	S:rod(0, 0, 0, 7, 8, "363644", "Metal")
	S:rod(0, 8, 0, 4.6, 36, "b4c0cc", "Metal")
	for _, y in { 14, 34 } do S:rod(0, y, 0, 5.4, 4, "b0683c", "Metal") end
	S:rod(0, 43, 0, 6, 4, "b0683c", "Metal")
	S:ball(0, 48, 0, 5, "c87c48", "Metal")
end
function make.citybin(S)
	S:box(0, 0, 0, 22, 4, 17, "30303e", "Metal")
	S:box(0, 4, 0, 20, 37, 15, "a8b4c8", "Metal")
	S:box(0, 41, 0, 24, 8, 19, "343442", "Metal")
	S:box(0, 33, 7.6, 13, 5, 1.5, "0c0c12", nil, FLAT)
	S:box(1, 35, 8, 7, 4, 2, "f0f0ee", "Fabric", FLAT)
	S:box(0, 22, 7.6, 18, 4, 1.2, "2458c8", nil, FLAT)
end
function make.market(S)
	S:box(1, 0, 3, 33, 18, 22, "c8965a", "WoodPlanks")
	for _, y in { 1, 15 } do S:box(1, y, 3, 35, 3, 24, "dcae70", "Wood", FLAT) end
	S:box(2, 18, -3, 27, 16, 15, "c8965a", "WoodPlanks")
	S:box(2, 31, -3, 29, 3, 17, "dcae70", "Wood", FLAT)
	local cs = { "70b438", "e88028", "d83038", "8cc850", "f0c030" }
	for i = 0, 8 do S:ball(-12 + i * 3.2, 20 + (i % 2), 9 + (i % 3) * 1.4, 2.8, cs[1 + i % #cs], nil, FLAT) end
	for i = 0, 7 do S:ball(-8 + i * 2.9, 35.5 + (i % 3), -2 + (i % 2) * 3, 3.2, if i > 4 then "d83038" else cs[1 + i % 3], nil, FLAT) end
end
function make.drum(S)
	S:rod(0, 0, 0, 11, 49, "1f648c", "Metal")
	for _, y in { 0, 15, 31, 47 } do S:rod(0, y, 0, 12, 3, "2c7cac", "Metal") end
	S:box(0, 20, 11, 8, 8, 1.4, "f0b820", nil, { shadow = false, turn = Kit.roll_z(math.pi / 4) })
	S:box(-6, 36, 10, 4, 6, 1.5, "9c5028", "CorrodedMetal", { shadow = false, turn = Kit.yaw(-0.5) })
	S:box(8, 6, 8, 3, 8, 1.5, "7c3c22", "CorrodedMetal", { shadow = false, turn = Kit.yaw(0.8) })
	S:rod(4, 49.5, 2, 2, 1.4, "18486a", "Metal", FLAT)
end
function make.pallet(S)
	for n = 0, 3 do
		local y, w = n * 8.4, if n % 2 == 0 then 52 else 56
		for _, x in { -w / 2 + 5, 0, w / 2 - 5 } do S:box(x + n, y, 0, 8, 4, 24, "9a6234", "Wood", FLAT) end
		for i = 0, 3 do S:box(n, y + 4, -11 + i * 7.3, w, 2.6, 5.6, if (i + n) % 2 == 0 then "c8965a" else "b8864c", "Wood") end
	end
end
function make.brew(S)
	-- milk crates
	local function crate(y, x, c, dark)
		S:box(x, y, 0, 30, 2, 22, dark, nil)
		for _, z in { -10.5, 10.5 } do
			S:box(x, y, z, 30, 6, 1.6, c, nil, FLAT)
			S:box(x, y + 14, z, 30, 5, 1.6, c, nil, FLAT)
			for i = 0, 4 do S:box(x - 13 + i * 6.5, y + 5, z, 2.4, 10, 1.6, c, nil, FLAT) end
		end
		for _, s in { -14.5, 14.5 } do
			S:box(x + s, y, 0, 1.6, 7, 22, c, nil)
			S:box(x + s, y + 14, 0, 1.6, 5, 22, c, nil)
		end
		for i = 0, 7 do
			local bx, bz = x - 10.5 + (i % 4) * 7, if i < 4 then -5 else 5
			S:rod(bx, y + 2, bz, 2.7, 13, "f6f2ea", nil, FLAT)
			S:rod(bx, y + 15, bz, 1.5, 4, "f6f2ea", nil, FLAT)
			S:rod(bx, y + 18.6, bz, 1.8, 1.4, if y > 0 then "d83038" else "3070c8", nil, FLAT)
		end
	end
	crate(0, 0, "b82430", "7c1820")
	crate(20, 1.4, "e0ac18", "a07408")
end
function make.alleybin(S)
	S:box(-1, 4, 0, 24, 38, 22, "2c4a34", nil)
	S:box(-1, 42, 0, 28, 5, 26, "35583e", nil)
	S:lean(-15, 13, 47, -12, 13, 7, "35583e", nil)
	S:box(-1, 24, 11.4, 10, 9, 1, "ece6da", "Fabric", FLAT)
	S:egg(-16, 6, 5, 8, 8, 8, "17171f", "Fabric")
	S:egg(15, 8, 3, 9, 10, 9, "1c1c26", "Fabric")
	S:ball(-13, 13, 4, 2, "24242e", "Fabric", FLAT)
	S:ball(17, 18, 2, 2, "24242e", "Fabric", FLAT)
	for _, x in { -9, 7 } do S:put("rod", Kit.spot(x, 3, 10) * Kit.yaw(math.pi / 2), Kit.v(3, 7, 7), "15151c", nil, FLAT) end
end
function make.trolley(S)
	local STEEL = "a8b4c4"
	for _, z in { -9, 9 } do
		S:bar(-16, 8, z, 18, 8, z, 1, STEEL, "Metal")
		S:bar(-16, 8, z, -20, 48, z, 1, STEEL, "Metal")
		S:bar(-18, 24, z, 17, 24, z, 1, STEEL, "Metal")
		S:bar(-20, 42, z, 23, 38, z, 1, STEEL, "Metal")
		S:bar(17, 24, z, 23, 38, z, 1, STEEL, "Metal")
		for i = 0, 7 do S:bar(-16 + i * 4.6, 24, z, -17 + i * 5.3, 41 - i * 0.4, z, 0.5, STEEL, "Metal", FLAT) end
		S:put("rod", Kit.spot(-14, 3.4, z) * Kit.yaw(math.pi / 2), Kit.v(2, 7, 7), "1a1a22", nil, FLAT)
		S:put("rod", Kit.spot(15, 3.4, z) * Kit.yaw(math.pi / 2), Kit.v(2, 7, 7), "1a1a22", nil, FLAT)
	end
	for i = 0, 4 do S:bar(23, 38, -9 + i * 4.5, 17, 24, -9 + i * 4.5, 0.5, STEEL, "Metal", FLAT) end
	S:box(0, 23, 0, 34, 1.4, 17, "8c98a8", "DiamondPlate", FLAT)
	S:bar(-21, 48, -10, -21, 48, 10, 1.8, "d83038", nil)
	S:box(-8, 24.4, 0, 9, 15, 12, "2c7cac", "Fabric")
	S:box(3, 24.4, -2, 8, 12, 10, "1a1a24", "Fabric")
	S:egg(12, 30, 1, 6, 7, 6, "b0683c", "Fabric")
end
function make.wheelie(S)
	S:box(0, 5, 0, 21, 37, 20, "2c4a34", nil)
	S:box(0, 41, 0, 24, 3, 23, "2c4a34", nil)
	S:lean(-12, 12, 44, -11, 12, 8, "b82430", nil)
	S:box(0, 24, 10.4, 9, 9, 1, "ece6da", "Fabric", FLAT)
	S:box(0, 30, 11, 5, 1.4, 1, "1a1a22", nil, FLAT)
	S:box(0, 26.4, 11, 5, 1.4, 1, "1a1a22", nil, FLAT)
	for _, x in { -8, 8 } do S:put("rod", Kit.spot(x, 4, -7) * Kit.yaw(math.pi / 2) * Kit.yaw(math.pi / 2), Kit.v(4, 8, 8), "15151c", nil, FLAT) end
	for _, x in { -8, 8 } do S:box(x, 0, 8, 4, 6, 4, "1e1e28", nil, FLAT) end
end
function make.barrier(S)
	for _, x in { -27, 27 } do
		S:box(x, 0, 0, 7, 6, 18, "1e1e28", nil)
		S:box(x, 5, 0, 4, 44, 4, "e87818", nil)
	end
	for _, y in { 20, 38 } do
		for i = 0, 5 do S:box(-27.5 + i * 11, y, 2.6, 11.2, 9, 3, if i % 2 == 0 then "f08820" else "f4f0e8", nil, FLAT) end
	end
	S:rod(23, 49, 0, 3.4, 7, "ffc830", "Neon", FLAT)
	S:light(23, 54, 4, "ffb020", 0.9, 7)
end
function make.fruit(S)
	for i = 0, 2 do S:box(-18 + i * 18, 0, 4, 17.6, 15, 18, "1d6a50", "WoodPlanks") end
	S:box(0, 15, 4, 56, 5, 22, "c8965a", "Wood")
	local row = { { "f08a28", "f8a840" }, { "70b438", "a8d050" }, { "d83038", "b82048" } }
	for c = 0, 2 do
		for i = 0, 11 do S:ball(-25 + c * 18 + (i % 4) * 4.4, 21.5 + math.floor(i / 4) * 2.2, 10 - math.floor(i / 4) * 4.6, 2.9, row[c + 1][1 + i % 2], nil, FLAT) end
	end
	for _, x in { -26, 26 } do S:box(x, 20, -7, 2.4, 22, 2.4, "3a2a24", "Wood", FLAT) end
	for i = 0, 5 do S:put("box", Kit.spot(-25 + i * 10, 41, 2) * Kit.pitch(0.34), Kit.v(10, 2, 26), if i % 2 == 0 then "e03c38" else "f8f4ec", "Fabric", { shadow = i % 2 == 0 }) end
end
function make.rail(S)
	for _, x in { -26, 26 } do
		S:rod(x, 3, 0, 1.4, 53, "a8b4c4", "Metal")
		S:bar(x, 4, -9, x, 4, 9, 1.4, "a8b4c4", "Metal", FLAT)
		for _, z in { -9, 9 } do S:ball(x, 2.4, z, 2.4, "1a1a22", nil, FLAT) end
	end
	S:bar(-27, 55, 0, 27, 55, 0, 1.4, "a8b4c4", "Metal")
	for i, c in { "b82430", "e0a818", "2458c8", "d82888", "1a6a50", "e87818", "6a30b8" } do
		local x = -24 + i * 6.1
		S:box(x, 18, 0, 5, 36, 12, c, "Fabric")
		S:box(x, 17, 0, 5.3, 2.4, 12.4, "f0c048", "Fabric", FLAT)
	end
end
function make.rope(S)
	for _, x in { -25, 25 } do
		S:rod(x, 0, 0, 7, 3, "e0a830", "Metal")
		S:rod(x, 2, 0, 1.9, 42, "f0c048", "Metal")
		S:ball(x, 46, 0, 3.6, "ffd868", "Metal")
	end
	local px, py
	for i = 0, 7 do
		local u = i / 7
		local x, y = -25 + u * 50, 40 - math.sin(u * math.pi) * 13
		if px then S:bar(px, py, 0, x, y, 0, 2, "b81c2c", "Fabric") end
		px, py = x, y
	end
end
function make.board(S)
	for _, s in { -1, 1 } do
		local t = Kit.pitch(-s * 0.16)
		S:put("box", Kit.spot(0, 23, s * 5) * t, Kit.v(28, 47, 2.4), "8c4c30", "Wood")
		S:put("box", Kit.spot(0, 23, s * 6) * t, Kit.v(22, 39, 2), "14121c", nil, FLAT)
	end
	for i, c in { "ff3a9c", "f4f0e8", "ffc030", "f4f0e8", "30a0f4" } do
		S:put("box", Kit.spot((i % 2) * 2 - 1, 39 - i * 5.6, 8.6 - (39 - i * 5.6 - 23) * 0.16) * Kit.pitch(-0.16), Kit.v(if i % 2 == 0 then 10 else 14, 2, 1), c, "Neon", FLAT)
	end
end
function make.keg(S)
	-- a band's equipment cases, waiting for a van
	local function case(x, y, w, h, c)
		S:box(x, y, 0, w, h, 20, c, nil)
		for _, e in { -w / 2 + 1, w / 2 - 1 } do S:box(x + e, y - 0.3, 0, 2.4, h + 0.6, 21, "b0bac8", "Metal", FLAT) end
		for _, e in { 0, h - 2 } do S:box(x, y + e, 0, w + 0.6, 2.2, 21, "b0bac8", "Metal", FLAT) end
		S:box(x, y + h * 0.42, 10.4, 7, 5, 1.2, "5a6474", "Metal", FLAT)
		S:box(x, y + h * 0.7, 10.3, w - 9, 4, 0.8, "e8e4da", "Fabric", FLAT)
	end
	case(-11.5, 2, 22, 27, "20202c")
	case(11.5, 2, 22, 27, "282834")
	case(0, 30, 27, 25, "7c1828")
	for _, x in { -20, -3, 3, 20 } do S:ball(x, 1.8, 7, 1.9, "101018", nil, FLAT) end
end

-- ---------------------------------------------------------------- things to pick up, drawn a little bigger than life
function make.pie(S)
	S:cone(0, 0, 0, 11, 16, 8, 3, "8c98a8", "Metal", 1)
	S:egg(0, 9, 0, 17, 6, 15, "e0963c", nil)
	for i = 0, 9 do
		local a = i * 0.63
		S:ball(math.cos(a) * 15, 9, math.sin(a) * 13, 3.2, "c87828", nil, FLAT)
	end
	S:egg(-3, 14, 3, 5, 2, 4, "b82c20", nil, FLAT)
	S:egg(5, 13.6, 2, 3, 2, 3, "60a038", nil, FLAT)
end
function make.cob(S)
	S:box(0, 0, 0, 34, 2, 24, "f0ece0", "Fabric")
	S:egg(0, 5, 0, 15, 4, 11, "d88c3c", nil)
	S:egg(0, 8.6, 1, 17, 2.4, 12.5, "c83c40", nil)
	S:egg(2, 10.4, 1, 15, 1.6, 12, "e87870", nil, FLAT)
	S:egg(0, 14, 0, 15.6, 8, 11.6, "e8a048", nil)
	for i = 0, 5 do S:egg(-8 + i * 3.2, 20.5 - math.abs(i - 2.5) * 0.9, 4 + (i % 2) * 3, 1.3, 0.8, 0.9, "fbe6b8", nil, FLAT) end
end
function make.cash(S)
	for i = 0, 2 do S:box(-1 + i * 1.4, i * 4.4, (i % 2) * 1.4, 30, 4.2, 15, if i % 2 == 0 then "2c9450" else "38a85e", "Fabric", { turn = Kit.yaw((i - 1) * 0.12) }) end
	S:box(0, -0.2, 0, 6, 14.4, 16.4, "f4f0e4", "Fabric", FLAT)
end
function make.watch(S)
	S:box(0, 0, 0, 7, 30, 2.4, "9a5a30", "Leather")
	S:disc(0, 15, 1.4, 10, 4, "f0c048", "Metal")
	S:disc(0, 15, 3, 7.6, 2, "fbf3dc", nil, FLAT)
	S:box(0, 14.4, 4.2, 1.4, 6, 0.8, "1a1620", nil, FLAT)
	S:box(1.8, 14.2, 4.2, 4, 1.4, 0.8, "1a1620", nil, FLAT)
	S:box(10.6, 13.6, 1.4, 2.6, 3, 3, "ffd868", "Metal", FLAT)
end
function make.gun(S)
	S:box(1, 12, 0, 32, 6.4, 4.4, "4c5464", "Metal")
	S:box(1, 16.6, 0, 32, 2.6, 4.8, "98a4b8", "Metal", FLAT)
	S:put("box", Kit.spot(-9, 6, 0) * Kit.roll_z(-0.2), Kit.v(8.6, 15, 4.4), "2a2c38", nil)
	S:arch(0, 9, 0, 4, 1.4, 2, 5, "343846", "Metal", 180, 360, FLAT)
	S:box(14.5, 19, 0, 2, 1.4, 1.4, "e8ecf4", "Metal", FLAT)
end
function make.ammo(S)
	S:put("box", Kit.spot(-4, 11, 0) * Kit.roll_z(0.16), Kit.v(9, 20, 5), "3a3e4c", "Metal")
	S:put("box", Kit.spot(-6, 22, 0) * Kit.roll_z(0.16), Kit.v(8, 3, 4), "f0b838", "Metal", FLAT)
	for i = 0, 2 do S:rod(8 + i * 5, 0, (i % 2) * 2, 2, 11, "f0b838", "Metal", FLAT) end
end
-- thrown, rather than lying about
function make.tile(S)
	S:put("box", Kit.spot(0, 0, 0), Kit.v(17, 3.4, 12), "8c4030", "Brick")
	S:put("box", Kit.spot(0, 1.4, 4), Kit.v(17, 2, 3), "cc7048", "Brick", FLAT)
end

-- ---------------------------------------------------------------- the last tram
function make.tram(S)
	local BLUE, DARK, SIDE, GLASS = "2f67b8", "16203c", "3f83d4", "17264a"
	local L = 344
	S:wall(-L, L, 14, 150, -19, 19, BLUE, nil)
	S:wall(-L, L, 54, 126, -19.6, 19.6, DARK, nil, FLAT)
	S:wall(-L + 4, L - 4, 150, 158, -17, 17, "e8eef8", nil)
	S:wall(-L, L, 34, 38, -20, 20, "ff5a9c", "Neon", FLAT)
	S:wall(-L, L, 10, 20, -17, 17, "0c0e18", "Metal")
	-- three cars, joined
	for _, x in { -116, 116 } do
		S:wall(x - 7, x + 7, 12, 154, -18, 20.4, "0e1222", "Fabric", FLAT)
		for i = -2, 2 do S:wall(x + i * 2.6 - 0.5, x + i * 2.6 + 0.5, 12, 154, 20, 21, "24304c", nil, FLAT) end
	end
	-- lit windows and doors, with people standing in some of them
	for car = -1, 1 do
		local mid = car * 232
		for i = -3, 3 do
			local x = mid + i * 31
			if car ~= 0 and x * car > 318 then continue end
			local door = i == -2 or i == 2
			if door then
				S:wall(x - 13, x + 13, 20, 130, 19, 20.6, "5a9ae0", nil, FLAT)
				S:wall(x - 11, x - 1, 34, 122, 20, 21.2, "ffe6b0", "Neon", FLAT)
				S:wall(x + 1, x + 11, 34, 122, 20, 21.2, "ffe6b0", "Neon", FLAT)
			else
				S:wall(x - 13.5, x + 13.5, 66, 120, 19, 20.8, "ffdc98", "Neon", FLAT)
				if (i + car) % 3 == 0 then
					S:box(x - 4, 66, 21.2, 11, 22, 0.8, "2c2438", nil, FLAT)
					S:disc(x - 4, 94, 21.4, 5, 0.8, "2c2438", nil, FLAT)
				end
			end
		end
		S:wall(mid - 60, mid + 60, 158, 166, -11, 11, "2a3450", "Metal")
	end
	-- a nose at each end, sloping back
	for _, s in { -1, 1 } do
		S:put("wedge", Kit.spot(s * (L + 9), 82, 0) * Kit.yaw(-s * math.pi / 2), Kit.v(38, 136, 20), BLUE, nil)
		S:put("wedge", Kit.spot(s * (L + 7), 92, 0) * Kit.yaw(-s * math.pi / 2), Kit.v(34, 76, 20), GLASS, "Glass", { shadow = false, r = 0.15 })
		for _, z in { -13, 13 } do S:ball(s * (L + 15), 30, z, 4.4, "fdfdff", "Neon", FLAT) end
		S:wall(s * L - 9, s * L + 9, 130, 142, -12, 12, "0c0e18", nil, FLAT)
	end
	S:text(-258, 132, 19.8, 96, 13, "LAST TRAM", "ffb020", "0c0e18", { glow = 2, d = 2, font = "Code" })
	S:text(258, 132, 19.8, 96, 13, "LAST TRAM", "ffb020", "0c0e18", { glow = 2, d = 2, font = "Code" })
	for i = -5, 5 do S:put("rod", Kit.spot(i * 62 + 8, 8, 15) * Kit.yaw(math.pi / 2), Kit.v(4, 16, 16), "2a2e3c", "Metal", FLAT) end
	S:bar(-20, 166, 0, 6, 190, 0, 1.4, "2a3450", "Metal", FLAT)
	S:bar(6, 190, 0, -12, 212, 0, 1.4, "2a3450", "Metal", FLAT)
	S:bar(-12, 212, -14, -12, 212, 14, 1.4, "2a3450", "Metal", FLAT)
	S:light(-180, 90, 40, "ffe0a0", 1.6, 18)
	S:light(0, 90, 40, "ffe0a0", 1.6, 18)
	S:light(180, 90, 40, "ffe0a0", 1.6, 18)
end

--- Build every one of them under `parent`.
return function(parent)
	local names = {}
	for name in make do table.insert(names, name) end
	table.sort(names)
	local total = 0
	for _, name in names do
		local S = Kit.new(name, parent)
		make[name](S)
		total += S.count
	end
	return names, total
end
