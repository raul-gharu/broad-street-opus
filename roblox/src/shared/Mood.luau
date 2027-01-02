--!strict
--[[
	How each street is lit: the light from the sky, the haze, and a lamp that travels with the camera so that faces are
	never lost in the dark. Change a colour here to change the time of night.
]]
local Lighting = game:GetService("Lighting")

local Mood = {}

export type Look = {
	clock: number, -- time of day, which decides how high the sun or moon is
	bright: number, -- how strong it is
	tint: string, -- its colour
	air: string, -- the light that comes from everywhere at once
	key: string, -- the travelling lamp
	lamp: number, -- its strength. Anything near 1 shows clothes and walls in the colours they were given
	expose: number?,
	fog: { colour: string, from: number, to: number }?,
	grade: { contrast: number, saturation: number, tint: string },
	rim: string, -- light catching the edge of everybody
	wet: number?, -- how much rain is falling, 0 to 1
	storm: boolean?,
}

Mood.looks = {
	park = {
		clock = 16.7, bright = 3, tint = "8a4a18", air = "8c7484", key = "ffc890", lamp = 0.4,
		grade = { contrast = 0.08, saturation = 0.1, tint = "fff4e4" }, rim = "ffc878",
	},
	bullring = {
		clock = 0, bright = 1.3, tint = "283068", air = "5c64a0", key = "d8dcff", lamp = 0.6,
		grade = { contrast = 0.1, saturation = 0.12, tint = "f2f2ff" }, rim = "a8caff", wet = 0.35,
	},
	digbeth = {
		clock = 0, bright = 2, tint = "38205c", air = "74609a", key = "ffd8c0", lamp = 0.75,
		grade = { contrast = 0.12, saturation = 0.12, tint = "fff0f4" }, rim = "ffa25a",
	},
	erdington = {
		clock = 0, bright = 2.2, tint = "404c48", air = "8c9a94", key = "ffe8d0", lamp = 0.5,
		fog = { colour = "98a69c", from = 42, to = 190 },
		grade = { contrast = 0.06, saturation = -0.06, tint = "f4fff8" }, rim = "ffbe84",
	},
	ladypool = {
		clock = 0, bright = 2.2, tint = "581c48", air = "8c5f86", key = "ffe0c8", lamp = 0.75,
		grade = { contrast = 0.1, saturation = 0.16, tint = "fff0f6" }, rim = "ff9ccc",
	},
	broad = {
		clock = 0, bright = 2.2, tint = "283468", air = "6c70b0", key = "e0e4ff", lamp = 0.75,
		grade = { contrast = 0.12, saturation = 0.14, tint = "f2f2ff" }, rim = "a9b6ff", wet = 1, storm = true,
	},
	hall = {
		clock = 0, bright = 1, tint = "402010", air = "7a5648", key = "ffd8a0", lamp = 0.5,
		grade = { contrast = 0.08, saturation = 0.1, tint = "fff2e2" }, rim = "ffc878",
	},
} :: { [string]: Look }

local hex = Color3.fromHex

local function child(class: string, name: string, parent: Instance): any
	local i = parent:FindFirstChild(name)
	if not i then
		i = Instance.new(class :: any)
		local made = i :: Instance
		made.Name = name
		made.Parent = parent
	end
	return i
end

--- The things that colour the whole picture. The grade flashes and fades while he fights, so the stage keeps hold of it.
function Mood.tools(): { grade: ColorCorrectionEffect, bloom: BloomEffect, blur: BlurEffect }
	local blur: BlurEffect = child("BlurEffect", "Blur", Lighting)
	local bloom: BloomEffect = child("BloomEffect", "Glow", Lighting)
	return { grade = child("ColorCorrectionEffect", "Grade", Lighting), bloom = bloom, blur = blur }
end

--- Light a street.
function Mood.apply(name: string): Look
	local m = Mood.looks[name]
	Lighting.ClockTime = m.clock
	Lighting.Brightness = m.bright
	Lighting.ColorShift_Top = hex(m.tint)
	Lighting.ColorShift_Bottom = Color3.new(0, 0, 0)
	Lighting.Ambient = hex(m.air)
	Lighting.OutdoorAmbient = hex(m.air)
	Lighting.ExposureCompensation = m.expose or 0
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.2
	Lighting.EnvironmentSpecularScale = 0.35
	local fog = m.fog
	Lighting.FogColor = if fog then hex(fog.colour) else Color3.new(0, 0, 0)
	Lighting.FogStart = if fog then fog.from else 2000
	Lighting.FogEnd = if fog then fog.to else 4000
	-- the light should fall on the fronts of things, which is the side the camera is on, whichever way this works out
	Lighting.GeographicLatitude = 38
	local ok, from = pcall(function(): Vector3
		local night = m.clock < 6 or m.clock > 18
		return if night then Lighting:GetMoonDirection() else Lighting:GetSunDirection()
	end)
	if ok and from.Z < 0 then
		Lighting.GeographicLatitude = -38
	end
	local t = Mood.tools()
	t.grade.Contrast = m.grade.contrast
	t.grade.Saturation = m.grade.saturation
	t.grade.TintColor = hex(m.grade.tint)
	t.grade.Brightness = 0
	t.bloom.Intensity = 0.55
	t.bloom.Size = 22
	t.bloom.Threshold = 1.1
	t.blur.Size = 0
	return m
end

return Mood
