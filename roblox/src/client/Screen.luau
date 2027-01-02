--!strict
--[[
	Where the picture goes. It is always sixteen by nine, as large as will fit, with the thumb controls beside it and
	never on it: the same sum as the browser version (src/ui/arrange.ts). The one thing a browser does not have is
	Roblox's own buttons in the top left corner, and the picture keeps clear of those.
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Store = require(script.Parent.Store)
local arrange: any = (require :: any)(script.Parent:WaitForChild("Show"):WaitForChild("ui_arrange"))

local Screen = {}

--- The whole screen.
Screen.vw, Screen.vh = 1280, 720
--- The picture on it, and how many screen pixels each of its 640 is across.
Screen.x, Screen.y, Screen.w, Screen.h = 0, 0, 1280, 720
Screen.u = 2
--- "plain", or with the thumb controls at the "sides" or "below"; and where messages go.
Screen.mode = "plain"
Screen.note = "in"
Screen.gutter = 0
--- How far Roblox's own buttons come in from the top left corner, and how much of the bottom a phone keeps for itself.
Screen.wide, Screen.deep = 0, 0
Screen.low = 0

local playing = false
local watchers: { () -> () } = {}

local home: Instance = Players.LocalPlayer:WaitForChild("PlayerGui")
--- A sheet of glass over everything, notch and all. Higher orders are nearer.
function Screen.glass(name: string, order: number, global: boolean?): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.DisplayOrder = order
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ClipToDeviceSafeArea = false
	gui.ZIndexBehavior = if global then Enum.ZIndexBehavior.Global else Enum.ZIndexBehavior.Sibling
	gui.Parent = home
	return gui
end
local ruler = Screen.glass("Ruler", 0)
local safe = Screen.glass("Safe", 0)
safe.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets

--- Is he playing with his thumbs? The setting decides, or else whether this is a phone.
function Screen.thumbs(): boolean
	local s = Store.settings.touch
	return s == "on" or (s ~= "off" and UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
end

local function settle()
	local size = ruler.AbsoluteSize
	if size.X < 2 or size.Y < 2 then
		return
	end
	local vw, vh = math.floor(size.X), math.floor(size.Y)
	local controls = playing and Screen.thumbs()
	local l = arrange.arrange(vw, vh, controls)
	local ok, bar = pcall(function(): Rect
		return GuiService.TopbarInset
	end)
	local deep = if ok then math.ceil(bar.Max.Y) else 0
	local wide = if ok and deep > 0 then math.ceil(bar.Min.X) else 0
	Screen.deep, Screen.wide = deep, wide
	Screen.low = math.clamp(vh - (safe.AbsolutePosition.Y - ruler.AbsolutePosition.Y) - safe.AbsoluteSize.Y, 0, 60)
	if deep > 0 and wide > 0 and l.y < deep and l.x < wide then
		-- either clear of the buttons sideways, or under them: whichever leaves the bigger picture
		local under = arrange.arrange(vw, vh - deep, controls)
		under.y += deep
		local w = math.floor(math.min(vw - wide * 2, vh * 16 / 9))
		if l.mode == "plain" and w > under.w then
			under = { mode = "plain", x = math.floor((vw - w) / 2), y = math.floor((vh - w * 9 / 16) / 2), w = w, h = w * 9 / 16, gutter = 0, note = "in" }
		end
		l = under
	end
	Screen.vw, Screen.vh = vw, vh
	Screen.x, Screen.y, Screen.w, Screen.h = l.x, l.y, l.w, math.floor(l.h + 0.5)
	Screen.u = l.w / 640
	Screen.mode, Screen.note, Screen.gutter = l.mode, l.note, l.gutter
	for _, f in watchers do
		f()
	end
end
Screen.settle = settle

--- Run this now, and again whenever the picture moves.
function Screen.watch(f: () -> ())
	table.insert(watchers, f)
	f()
end
--- Is there a fight on? If it is being played with thumbs, the picture makes room for them.
function Screen.fight(on: boolean)
	if on ~= playing then
		playing = on
		settle()
	end
end

settle()
ruler:GetPropertyChangedSignal("AbsoluteSize"):Connect(settle)
safe:GetPropertyChangedSignal("AbsoluteSize"):Connect(settle)
pcall(function()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(settle)
end)

return Screen
