--!strict
-- How finely things are drawn. Here the picture is made of whole screen pixels however big it is, so there is nothing to choose.
local Detail = {}

Detail.W = 640
Detail.H = 360
Detail.HAZED = true
-- blood leaves the ground in four seconds. Roblox only lets over-18s play a game with "a lot" of it, and pools count
Detail.STAIN = 240
Detail.FIXED = 0
Detail.DETAIL = 3
-- positions are worked out to a quarter of one of the picture's pixels, then rounded to the screen's own
Detail.PX = 4

local few = false
--- True on a device that is struggling: no reflections, and half the weather.
function Detail.lite(): boolean
	return few
end
function Detail.ease(on: boolean)
	few = on
end
function Detail.setDetail() end
function Detail.useGrid() end
function Detail.snap(v: number): number
	return math.round(v * 4) / 4
end

return Detail
