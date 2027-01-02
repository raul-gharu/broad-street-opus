--!nocheck
-- The wedding hall at ten to four: the band gone, the chairs going up on the tables, and one song left.
local RED, GOLD, CREAM, WOOD = "a82440", "f0c060", "f4e8d4", "7a4a2c"

local function drape(S, x, w, c)
	for i = 0, 5 do
		local u = x - w / 2 + w * (i + 0.5) / 6
		S:rod(u, 6, 0, w / 12 + 1.4, 176, if i % 2 == 0 then c else CREAM, "Fabric", { shadow = false })
	end
end

local function round(S, x, z, up)
	S:at("Table", x, z)
	S:rod(0, 0, 0, 3, 34, "3a2a2a", "Metal")
	S:rod(0, 34, 0, 42, 3, CREAM, "Fabric")
	S:cone(0, 6, 0, 46, 42, 28, 5, CREAM, "Fabric", 1, { shadow = false })
	if up then
		-- already put away: chairs on the table, legs in the air
		for i = 0, 3 do
			local a = i * math.pi / 2 + 0.5
			local cx, cz = math.cos(a) * 22, math.sin(a) * 22
			S:box(cx, 38, cz, 17, 4, 17, GOLD)
			for _, l in { { -7, -7 }, { 7, -7 }, { -7, 7 }, { 7, 7 } } do S:rod(cx + l[1], 42, cz + l[2], 1, 22, GOLD, nil, { shadow = false }) end
		end
	else
		S:rod(0, 37, 0, 5, 12, "d8e8f0", "Glass", { t = 0.3, shadow = false })
		for i = 0, 6 do
			local a = i * 0.9
			S:ball(math.cos(a) * 8, 53 + (i % 3) * 4, math.sin(a) * 8, 5.4, ({ RED, "f4f0ff", "ff9fb0" })[1 + i % 3], nil, { shadow = false })
		end
		for i = 0, 2 do S:rod(math.cos(i * 2.1) * 26, 37, math.sin(i * 2.1) * 26, 2.4, 5, "ffcf70", "Neon", { shadow = false }) end
		S:light(0, 50, 0, "ffb860", 1, 9)
	end
	for i = 0, 3 do
		if up then break end
		local a = i * math.pi / 2 + 0.8
		local cx, cz = math.cos(a) * 58, math.sin(a) * 58
		S:box(cx, 22, cz, 18, 4, 18, GOLD)
		S:box(cx + math.cos(a) * 9, 26, cz + math.sin(a) * 9, 16, 30, 4, GOLD, nil, { turn = S.yaw(-a + math.pi / 2) })
		for _, l in { { -7, -7 }, { 7, -7 }, { -7, 7 }, { 7, 7 } } do S:rod(cx + l[1], 0, cz + l[2], 1, 22, GOLD, nil, { shadow = false }) end
	end
end

return function(S)
	S:at("Floor", 320, 0)
	S:wall(-520, 620, -12, 0, -260, 260, "5a3424", "WoodPlanks")
	-- the floor they laid for dancing
	S:wall(-190, 210, 0, 1.2, -40, 170, "a86c3c", "WoodPlanks", { r = 0.06 })
	for _, x in { -192, 212 } do S:wall(x - 3, x + 3, 0, 2, -42, 172, GOLD, nil, { shadow = false }) end
	S:wall(-192, 212, 0, 2, -45, -39, GOLD, nil, { shadow = false })

	S:at("Back wall", 320, -170)
	S:wall(-520, 620, 0, 230, -20, -6, "4a2230", "Brick")
	S:wall(-520, 620, 0, 40, -6, 0, WOOD, "Wood")
	S:wall(-520, 620, 40, 44, -6, 3, GOLD, nil, { shadow = false })
	for i = 0, 6 do
		S:at("Drapes", 20 + i * 130, -164)
		drape(S, 0, 96, if i % 2 == 0 then RED else "c84058")
	end
	S:at("Swags", 320, -158)
	for i = -4, 4 do
		-- the middle is kept clear, for their names
		if math.abs(i) > 1 then
			S:arch(i * 78, 196, 4, 38, 9, 5, 7, if i % 2 == 0 then RED else CREAM, "Fabric", 190, 350, { shadow = false })
			S:ball(i * 78 + (if i < 0 then 39 else -39), 192, 7, 7, GOLD, nil, { shadow = false })
		end
	end

	-- where the band was
	S:at("Stage", 560, -120)
	S:wall(-130, 130, 0, 26, -44, 34, "2c1c24", "Wood")
	S:wall(-130, 130, 24, 28, 30, 37, GOLD, nil, { shadow = false })
	for _, s in { -1, 1 } do
		S:box(s * 104, 28, 0, 34, 66, 26, "18141c")
		for _, y in { 48, 76 } do S:disc(s * 104, y, 14, 11, 2, "2c2834", nil, { shadow = false }) end
	end
	S:rod(-20, 28, 6, 1.2, 62, "8a8a98", "Metal", { shadow = false })
	S:ball(-20, 92, 6, 3.4, "3a3a48", "Metal", { shadow = false })
	-- and the speaker somebody found
	S:box(38, 28, 14, 22, 34, 16, "20242c")
	S:disc(38, 40, 22.5, 7, 1.5, "46506a", nil, { shadow = false })
	S:disc(38, 54, 22.5, 4, 1.5, "46506a", nil, { shadow = false })
	S:box(38, 30, 22.6, 8, 1.6, 1, "60f0b0", "Neon", { shadow = false })

	-- the sign
	S:at("Sign", 320, -152)
	S:text(0, 148, 6, 200, 46, "Grace & Haris", "ffe0a8", "4a2230", { glow = 2.6, t = 1, d = 2, font = "Kalam" })
	S:light(0, 160, 40, "ffb870", 2, 20)

	for _, t in { { 60, -96, false }, { 200, -112, true }, { 400, -104, false }, { 742, -60, true }, { 690, 92, false } } do round(S, t[1], t[2], t[3]) end

	-- strings of bulbs, from one side to the other
	S:at("Bulbs", 320, 0)
	for k = 0, 3 do
		local z = -130 + k * 66
		for i = 0, 13 do
			local u = i / 13
			local x = -420 + u * 900
			local y = 208 - math.sin(u * math.pi) * 34 - (k % 2) * 9
			S:ball(x, y, z, 3, ({ "ffcf70", "ffe2a8", "ffb050" })[1 + (i + k) % 3], "Neon", { shadow = false })
			if i < 13 then
				local v = (i + 1) / 13
				S:bar(x, y + 2, z, -420 + v * 900, 210 - math.sin(v * math.pi) * 34 - (k % 2) * 9, z, 0.5, "2a1c20", nil, { shadow = false })
			end
		end
	end
	for _, l in { { -60, 150, 40, "ffc880", 2.4, 30 }, { 160, 160, -20, "ff9a70", 1.8, 26 }, { 0, 120, 90, "ffe0b0", 1.6, 24 } } do S:light(l[1], l[2], l[3], l[4], l[5], l[6]) end

	-- petals all over the floor
	S:at("Petals", 320, 60)
	for i = 1, 46 do
		S:patch(S:roll(-180, 200), 1.9, S:roll(-90, 100), S:roll(1.6, 3), S:roll(1, 1.8), ({ "e85a78", "f4c0c8", RED })[1 + i % 3])
	end

	-- the way in, with the night behind it
	S:at("Door", 64, 6)
	S:wall(-64, -40, 0, 190, -150, 10, "4a2230", "Brick")
	S:wall(-64, -40, 118, 190, 10, 90, "4a2230", "Brick")
	S:wall(-64, -40, 0, 190, 90, 260, "4a2230", "Brick")
	S:wall(-60, -36, 0, 122, 6, 12, GOLD, "Wood")
	S:wall(-60, -36, 0, 122, 88, 94, GOLD, "Wood")
	S:wall(-60, -36, 116, 123, 6, 94, GOLD, "Wood")
	S:wall(-200, -64, -2, 0.4, 0, 110, "2c3048", "Concrete")
	S:wall(-206, -200, 0, 150, -60, 180, "1c2444", "Neon", { shadow = false })
	S:light(-90, 90, 50, "8fa8ff", 2.6, 16)
	for i = 0, 5 do S:ball(-198, 40 + (i * 37) % 96, 10 + i * 17, 2.4, ({ "ffb060", "ff7060", "a0c0ff" })[1 + i % 3], "Neon", { shadow = false }) end
	S:at("Floor lamp", 120, -60)
	S:rod(0, 0, 0, 8, 2, "3a2a2a", "Metal")
	S:rod(0, 2, 0, 1.2, 84, "3a2a2a", "Metal")
	S:cone(0, 80, 0, 15, 9, 20, 3, "ffd890", "Neon", 1, { shadow = false })
	S:light(0, 88, 10, "ffc070", 1.8, 16)
end
