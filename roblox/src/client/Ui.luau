--!strict
--[[
	What the menus are made of. In the browser version they are a web page with a style sheet (src/ui/style.css), and these
	are the same colours, the same sizes and the same shapes, in screen pixels. Most sizes are the larger of a number of
	pixels anybody can read and a number of the picture's own units, so the menus grow with the picture.
]]
local Art = require(script.Parent:WaitForChild("Show").Art)
local Letters = require(script.Parent.Letters)
local Screen = require(script.Parent.Screen)

local Ui = {}

local hex = Color3.fromHex
Ui.INK = hex("0c0a14")
Ui.NIGHT = hex("07060c")
Ui.PANEL = hex("171221")
Ui.LINE = hex("4a3c58")
Ui.CREAM = hex("f6ecd2")
Ui.DIM = hex("b9aec8")
Ui.GOLD = hex("ffbe3c")
Ui.RED = hex("ff6a74")
Ui.MINT = hex("46dba4")
Ui.WELL = hex("211a2e")

local round = math.round

--- So many pixels, or so many of the picture's units if that is more.
function Ui.most(px: number, units: number): number
	return math.max(px, units * Screen.u)
end

function Ui.box(parent: Instance?, x: number, y: number, w: number, h: number, colour: Color3?, clear: number?, z: number?): Frame
	local f = Instance.new("Frame")
	local left, top = round(x), round(y)
	f.Position = UDim2.fromOffset(left, top)
	f.Size = UDim2.fromOffset(round(x + w) - left, round(y + h) - top)
	f.BorderSizePixel = 0
	f.BackgroundTransparency = if colour then clear or 0 else 1
	if colour then
		f.BackgroundColor3 = colour
	end
	f.ZIndex = z or 1
	f.Parent = parent
	return f
end

export type Rim = { fill: Frame, paint: (line: Color3, fill: Color3?) -> () }
--- A box with a line round the inside of its edge.
function Ui.rim(parent: Instance?, x: number, y: number, w: number, h: number, thick: number, line: Color3, colour: Color3?, clear: number?, z: number?): Rim
	local fill = Ui.box(parent, x, y, w, h, colour, clear, z)
	local fw, fh = fill.Size.X.Offset, fill.Size.Y.Offset
	local sides = {
		Ui.box(fill, 0, 0, fw, thick, line, 0, z), Ui.box(fill, 0, fh - thick, fw, thick, line, 0, z),
		Ui.box(fill, 0, thick, thick, fh - thick * 2, line, 0, z), Ui.box(fill, fw - thick, thick, thick, fh - thick * 2, line, 0, z),
	}
	return {
		fill = fill,
		paint = function(c: Color3, f: Color3?)
			for _, s in sides do
				s.BackgroundColor3 = c
			end
			if f then
				fill.BackgroundColor3 = f
			end
		end,
	}
end

--- Half a box, cut from corner to corner. It is the half by `corner`: "tl", "tr", "bl" or "br".
function Ui.slant(parent: Instance?, x: number, y: number, w: number, h: number, corner: string, colour: Color3, clear: number?, z: number?): ImageLabel
	local f = Art.sheets.soft.frames.slope
	local i = Instance.new("ImageLabel") :: any
	local left, top = round(x), round(y)
	i.Position = UDim2.fromOffset(left, top)
	i.Size = UDim2.fromOffset(round(x + w) - left, round(y + h) - top)
	i.BackgroundTransparency = 1
	i.BorderSizePixel = 0
	i.ImageContent = Art.skin("slope")[f.p]
	local fx, fy = corner:sub(2) == "l", corner:sub(1, 1) == "t"
	i.ImageRectOffset = Vector2.new(if fx then f.x + f.w else f.x, if fy then f.y + f.h else f.y)
	i.ImageRectSize = Vector2.new(if fx then -f.w else f.w, if fy then -f.h else f.h)
	i.ImageColor3 = colour
	i.ImageTransparency = clear or 0
	i.ZIndex = z or 1
	i.Parent = parent
	return i
end

--- One of the game's own drawings, or a piece of one.
function Ui.pic(parent: Instance?, x: number, y: number, w: number, h: number, key: string, z: number?, crop: { number }?): ImageLabel
	local k = Art.keys[key]
	local f = Art.sheets[k.sheet].frames[k.frame :: string]
	local i = Instance.new("ImageLabel") :: any
	local left, top = round(x), round(y)
	i.Position = UDim2.fromOffset(left, top)
	i.Size = UDim2.fromOffset(round(x + w) - left, round(y + h) - top)
	i.BackgroundTransparency = 1
	i.BorderSizePixel = 0
	i.ImageContent = Art.skin(key)[f.p]
	local c = crop or { 0, 0, f.w, f.h }
	i.ImageRectOffset = Vector2.new(f.x + c[1], f.y + c[2])
	i.ImageRectSize = Vector2.new(c[3], c[4])
	i.ResampleMode = Enum.ResamplerMode.Pixelated
	i.ZIndex = z or 1
	i.Parent = parent
	return i
end

--- Little drawings made of squares, sixteen to a side: { across, down, wide, tall }.
local SPEAKER = { { 1, 6, 3, 4 }, { 4, 5, 1, 6 }, { 5, 4, 1, 8 }, { 6, 3, 1, 10 }, { 7, 2, 1, 12 } }
Ui.ICONS = {
	pause = { { 3, 2, 4, 12 }, { 9, 2, 4, 12 } },
	sound = { { 10, 6, 1, 4 }, { 12, 4, 1, 2 }, { 12, 10, 1, 2 }, { 13, 5, 1, 6 } },
	muted = { { 10, 5, 1, 1 }, { 14, 5, 1, 1 }, { 11, 6, 1, 1 }, { 13, 6, 1, 1 }, { 12, 7, 1, 2 }, { 11, 9, 1, 1 }, { 13, 9, 1, 1 }, { 10, 10, 1, 1 }, { 14, 10, 1, 1 } },
} :: { [string]: { { number } } }
for _, n in { "sound", "muted" } do
	for _, r in SPEAKER do
		table.insert(Ui.ICONS[n], r)
	end
end
function Ui.icon(parent: Instance, x: number, y: number, size: number, name: string, colour: Color3): Frame
	local f = Ui.box(parent, x, y, size, size)
	f.Name = "Icon"
	local k = size / 16
	for _, r in Ui.ICONS[name] do
		Ui.box(f, r[1] * k, r[2] * k, r[3] * k, r[4] * k, colour)
	end
	return f
end

--- Something to press, with nothing to see of its own.
function Ui.press(parent: Instance?, x: number, y: number, w: number, h: number, z: number?): TextButton
	local b = Instance.new("TextButton")
	local left, top = round(x), round(y)
	b.Position = UDim2.fromOffset(left, top)
	b.Size = UDim2.fromOffset(round(x + w) - left, round(y + h) - top)
	b.BackgroundTransparency = 1
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	b.Text = ""
	b.Selectable = false
	b.ZIndex = z or 1
	b.Parent = parent
	return b
end

--- Strong at one end and gone at the other. `turn` is which way: 0 is left to right, 90 is top to bottom.
function Ui.fade(f: GuiObject, from: number, to: number, turn: number?, by: number?): UIGradient
	local g = Instance.new("UIGradient")
	local keys = { NumberSequenceKeypoint.new(0, 1 - from), NumberSequenceKeypoint.new(1, 1 - to) }
	if by then
		table.insert(keys, 2, NumberSequenceKeypoint.new(by, 1 - to))
	end
	g.Transparency = NumberSequence.new(keys)
	g.Rotation = turn or 0
	g.Parent = f
	return g
end

-- every letter was drawn for the size the screen was
local was = Screen.u
Screen.watch(function()
	if Screen.u ~= was then
		was = Screen.u
		Letters.forget()
	end
end)

return Ui
