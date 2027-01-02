--!strict
--[[
	The part of each street's look that moves: the dark round the edge, gold for Focus, red when he is nearly finished, and
	the flash when something lands. The colours themselves are in the pictures already (see Art.luau).
]]
local Art = require(script.Parent.Art)
local Screen = require(script.Parent.Parent.Screen)

local Grade = {}
Grade.LOOKS = {} :: { [string]: any }
for name, look in Art.looks do
	Grade.LOOKS[name] = { name = name, vignette = look.vignette }
end

export type Controller = { look: any, focus: number, time: number, low: number, grey: number, dark: number, flash: { number } }

local gui = Screen.glass("Grade", 2, true)
local hold = Instance.new("Frame")
hold.BackgroundTransparency = 1
hold.BorderSizePixel = 0
hold.Parent = gui
local soft = Art.skin("edge")[1]
local function sheet(frame: string?, z: number, colour: Color3): any
	local i: any = Instance.new(if frame then "ImageLabel" else "Frame")
	i.BorderSizePixel = 0
	i.Size = UDim2.fromScale(1, 1)
	i.ZIndex = z
	i.Visible = false
	if frame then
		local f = Art.sheets.soft.frames[frame]
		i.BackgroundTransparency = 1
		i.ImageContent = soft
		i.ImageRectOffset = Vector2.new(f.x, f.y)
		i.ImageRectSize = Vector2.new(f.w, f.h)
		i.ImageColor3 = colour
	else
		i.BackgroundColor3 = colour
	end
	i.Parent = hold
	return i
end
local grey = sheet(nil, 1, Color3.fromRGB(64, 66, 78))
local dark = sheet(nil, 2, Color3.fromRGB(0, 0, 14))
local edge = sheet("edge", 3, Color3.new())
local gold = sheet("rim", 4, Color3.fromRGB(255, 168, 62))
local red = sheet("rim", 5, Color3.fromRGB(158, 8, 20))
local flash = sheet(nil, 6, Color3.new(1, 1, 1))

local live: Controller? = nil
function Grade.addGrade(_: any, look: any): Controller
	local g = { look = look, focus = 0, time = 0, low = 0, grey = 0, dark = 0, flash = { 1, 1, 1, 0 } }
	live = g
	return g
end
function Grade.drop()
	live = nil
	gui.Enabled = false
end

local function put(i: any, a: number)
	a = math.clamp(a, 0, 1)
	local on = a > 0.004
	if i.Visible ~= on then
		i.Visible = on
	end
	if on then
		local t = 1 - math.round(a * 250) / 250
		if i:IsA("ImageLabel") then
			i.ImageTransparency = t
		else
			i.BackgroundTransparency = t
		end
	end
end
--- Once a frame, after the street has said how it wants things.
function Grade.draw()
	local g = live
	if not g then
		return
	end
	if not gui.Enabled then
		gui.Enabled = true
	end
	local beat = 0.5 + 0.5 * math.sin(g.time * 7)
	put(grey, g.grey * 0.5)
	put(dark, g.dark * 0.2)
	put(edge, g.look.vignette + 0.18 * g.dark)
	put(gold, g.focus * (0.46 + 0.16 * beat))
	put(red, g.low * (0.55 + 0.25 * beat))
	local f = g.flash
	if f[4] > 0 then
		flash.BackgroundColor3 = Color3.new(f[1], f[2], f[3])
	end
	put(flash, f[4])
end

Screen.watch(function()
	hold.Position = UDim2.fromOffset(Screen.x, Screen.y)
	hold.Size = UDim2.fromOffset(Screen.w, Screen.h)
end)
gui.Enabled = false

return Grade
