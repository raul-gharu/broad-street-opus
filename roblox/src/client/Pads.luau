--!strict
--[[
	One pad out of a keyboard, a gamepad or a touch screen, as in the browser version (src/ui/input.ts and touch.ts). The
	game never knows which one is being used. While a menu is open the same things move the choice up and down instead.
]]
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Letters = require(script.Parent.Letters)
local Screen = require(script.Parent.Screen)
local Ui = require(script.Parent.Ui)
local Words = require(ReplicatedStorage:WaitForChild("Shared").Words)

local Pads = {}

export type Pad = { x: number, y: number, light: boolean, heavy: boolean, jump: boolean, dash: boolean, shoot: boolean, focus: boolean }
local BUTTONS = { "light", "heavy", "jump", "dash", "shoot", "focus" }

local K = Enum.KeyCode
local HOLD: { [Enum.KeyCode]: string } = {
	[K.J] = "light", [K.Z] = "light", [K.K] = "heavy", [K.X] = "heavy", [K.L] = "shoot", [K.C] = "shoot", [K.Space] = "jump",
	[K.LeftShift] = "dash", [K.RightShift] = "dash", [K.E] = "focus", [K.Q] = "focus",
	[K.ButtonX] = "light", [K.ButtonY] = "heavy", [K.ButtonA] = "jump", [K.ButtonB] = "dash",
	[K.ButtonR1] = "shoot", [K.ButtonR2] = "shoot", [K.ButtonL1] = "focus", [K.ButtonL2] = "focus",
}
local WAY: { [Enum.KeyCode]: { number } } = {
	[K.W] = { 0, -1 }, [K.Up] = { 0, -1 }, [K.S] = { 0, 1 }, [K.Down] = { 0, 1 }, [K.A] = { -1, 0 }, [K.Left] = { -1, 0 }, [K.D] = { 1, 0 }, [K.Right] = { 1, 0 },
	[K.DPadUp] = { 0, -1 }, [K.DPadDown] = { 0, 1 }, [K.DPadLeft] = { -1, 0 }, [K.DPadRight] = { 1, 0 },
}
local NAV: { [Enum.KeyCode]: string } = {
	[K.W] = "up", [K.Up] = "up", [K.DPadUp] = "up", [K.S] = "down", [K.Down] = "down", [K.DPadDown] = "down",
	[K.A] = "left", [K.Left] = "left", [K.DPadLeft] = "left", [K.D] = "right", [K.Right] = "right", [K.DPadRight] = "right",
	[K.Return] = "ok", [K.Space] = "ok", [K.J] = "ok", [K.Z] = "ok", [K.ButtonA] = "ok", [K.KeypadEnter] = "ok",
	[K.Backspace] = "back", [K.P] = "pause", [K.ButtonSelect] = "pause", [K.ButtonB] = "back", [K.K] = "back", [K.X] = "back",
}

--- True while there is a fight to steer. Otherwise presses go to `nav`.
Pads.active = false
Pads.onPause = function() end
Pads.onNav = function(_: string) end
Pads.onDevice = function(_: string) end
--- Any press at all, for screens that only want to be moved on.
Pads.onPress = function() end
--- Enter, in a fight, where it only means something to somebody who is talking.
Pads.onEnter = function() end
Pads.onMute = function() end

local down: { [any]: boolean } = {}
local taps: { [string]: boolean } = {}
local stick = Vector2.zero
local thumb = Vector2.zero -- the stick on the glass
local glass: { [string]: boolean } = {}

local function use(device: string)
	if Words.device == device then
		return
	end
	Words.device = device
	Pads.onDevice(device)
end

function Pads.clear()
	table.clear(down)
	table.clear(taps)
	table.clear(glass)
	stick = Vector2.zero
	thumb = Vector2.zero
	Pads.rest()
end

--- What he is doing right now. Call it once for each step of the game: a tap shorter than a frame still counts.
function Pads.read(): Pad
	local p: Pad = { x = 0, y = 0, light = false, heavy = false, jump = false, dash = false, shoot = false, focus = false }
	local q = p :: any
	for key in down do
		local way = WAY[key]
		if way then
			p.x += way[1]
			p.y += way[2]
		end
		local b = HOLD[key]
		if b then
			q[b] = true
		end
	end
	p.x = math.clamp(p.x, -1, 1)
	p.y = math.clamp(p.y, -1, 1)
	if stick.Magnitude > 0.24 then
		p.x, p.y = stick.X, -stick.Y
	end
	if thumb.Magnitude > 0 then
		p.x, p.y = thumb.X, thumb.Y
	end
	for _, b in BUTTONS do
		if glass[b] or taps[b] then
			q[b] = true
		end
	end
	table.clear(taps)
	return p
end

-- ---------------------------------------------------------------- the controls on the glass
--[[
	They live beside or below the picture, never on it. The sizes and places are those of src/ui/style.css.
]]
type Button = { id: string, hit: Frame, disc: Frame, line: UIStroke, glow: UIStroke, label: Letters.Block, x: number, y: number, size: number, fill: Color3, edge: Color3 }
local hex = Color3.fromHex
local LOOK = {
	light = { "5d2433", "a5485a" }, heavy = { "6b3f16", "c07a30" }, dash = { "1d3f56", "3f7ea6" }, jump = { "1d4a3a", "3f9474" }, shoot = { "2a2038", "4a3c58" }, focus = { "2a2038", "4a3c58" },
}
local glassy = Screen.glass("Touch", 5)
glassy.Enabled = false
local buttons: { Button } = {}
local knob: Frame? = nil
local stickX, stickY, reach = 0, 0, 1
local stickTouch: InputObject? = nil
local held: { [InputObject]: string } = {}
local up = { shoot = false, focus = false }
local fighting = false

--- The very corner of the screen, in the numbers that touches come in. Those start below Roblox's own bar.
local function spot(input: InputObject): (number, number)
	local o = glassy.AbsolutePosition
	return input.Position.X - o.X, input.Position.Y - o.Y
end
local function round(f: Instance)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
end
local function ring(f: Instance, thick: number, colour: Color3): UIStroke
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Thickness = thick
	s.Color = colour
	s.Parent = f
	return s
end

local function paint(b: Button)
	local on = false
	for _, id in held do
		if id == b.id then
			on = true
		end
	end
	local special = b.id == "shoot" or b.id == "focus"
	local live = not special or (up :: any)[b.id]
	local k = if on then 0.93 else 1
	b.disc.Size = UDim2.fromOffset(math.round((b.size - 6) * k), math.round((b.size - 6) * k))
	local h, s, v = b.fill:ToHSV()
	b.disc.BackgroundColor3 = if on then Color3.fromHSV(h, s, math.min(1, v * 1.5)) else b.fill
	b.disc.BackgroundTransparency = if live then 0 else 0.58
	b.line.Color = if special and live then Ui.GOLD else b.edge
	b.line.Transparency = if live then 0 else 0.58
	b.glow.Enabled = special and live
	b.label:clear(if live then 0 else 0.58)
end
local function home()
	if knob then
		knob.Position = UDim2.fromOffset(stickX, stickY)
		knob.BackgroundColor3 = hex("5d4d70");
		(knob:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = hex("8b789f")
	end
end

--- Put them where they go on a screen of this shape.
local function build()
	glassy:ClearAllChildren()
	table.clear(buttons)
	knob = nil
	glassy.Enabled = Screen.mode ~= "plain"
	if Screen.mode == "plain" then
		return
	end
	local vw, vh, g = Screen.vw, Screen.vh, Screen.gutter
	local sides = Screen.mode == "sides"
	local d = if sides then math.min(108, g - 14) else math.min(150, vw * 0.38)
	local b = if sides then math.min(56, (g - 18) / 2) else math.min(74, vw * 0.185)
	local base = if sides then math.max(20, Screen.low) else math.max(34, Screen.low + 18)
	stickX = if sides then g / 2 else 18 + d / 2
	stickY = vh - d / 2 - (if sides then math.max(26, Screen.low) else base + 30)
	reach = d * 0.36
	local well = Ui.box(glassy, stickX - d / 2 + 3, stickY - d / 2 + 3, d - 6, d - 6, hex("261e34"), 0.3)
	round(well)
	ring(well, 3, Ui.LINE)
	local kd = d * 0.46
	local k = Ui.box(glassy, 0, 0, kd - 6, kd - 6, hex("5d4d70"), 0, 2)
	k.AnchorPoint = Vector2.new(0.5, 0.5)
	round(k)
	ring(k, 3, hex("8b789f"))
	knob = k
	home()
	local function button(id: string, right: number, bottom: number)
		local x, y = vw - right - b / 2, vh - bottom - b / 2
		local hit = Ui.box(glassy, x - b / 2, y - b / 2, b, b)
		local look = (LOOK :: any)[id]
		local disc = Ui.box(hit, 0, 0, b - 6, b - 6, hex(look[1]))
		disc.AnchorPoint = Vector2.new(0.5, 0.5)
		disc.Position = UDim2.fromScale(0.5, 0.5)
		round(disc)
		local line = ring(disc, 3, hex(look[2]))
		local halo = Ui.box(hit, 0, 0, b, b)
		round(halo)
		local glow = ring(halo, 3, Ui.GOLD)
		glow.Transparency = 0.7
		local size = if sides then 16 else 19
		local label = (Words.say :: any)(id, "touch")
		local say = Letters.put(hit, 0, (b - size) / 2, label, { face = "j10", size = size, line = 1, w = hit.Size.X.Offset, side = 0, colour = Ui.CREAM, z = 3 })
		table.insert(buttons, { id = id, hit = hit, disc = disc, line = line, glow = glow, label = say, x = x, y = y, size = b, fill = hex(look[1]), edge = hex(look[2]) })
	end
	local far, near, step = b + (if sides then 10 else 22), if sides then 6 else 12, b + (if sides then 6 else 10)
	local high = if sides then 18 else 26
	button("light", far, base)
	button("heavy", near, base + high)
	button("dash", far, base + step)
	button("jump", near, base + step + high)
	button("shoot", far, base + step * 2)
	button("focus", near, base + step * 2 + high)
	for _, q in buttons do
		paint(q)
	end
end
Screen.watch(build)

--- The stick goes home and every button comes up.
function Pads.rest()
	stickTouch = nil
	table.clear(held)
	home()
	for _, b in buttons do
		paint(b)
	end
end
--- They are only there in a fight. `listening` is whether they do anything yet.
function Pads.show(listening: boolean)
	fighting = listening
	if not listening then
		Pads.rest()
	end
end
--- Light up what matters now: the gun when he has one, Focus when it is full.
function Pads.state(armed: boolean, ready: boolean)
	if up.shoot ~= armed or up.focus ~= ready then
		up.shoot, up.focus = armed, ready
		for _, b in buttons do
			paint(b)
		end
	end
end

local function press(id: string, on: boolean)
	glass[id] = if on then true else nil :: any
	if on then
		taps[id] = true
	end
	for _, b in buttons do
		if b.id == id then
			paint(b)
		end
	end
end
-- a thumb may slide from one button to the next, as it does on a real pad
local function slide(input: InputObject)
	local x, y = spot(input)
	local hit: string? = nil
	local best = math.huge
	for _, b in buttons do
		local d = math.sqrt((x - b.x) ^ 2 + (y - b.y) ^ 2)
		if d < b.size * 0.68 and d < best then
			best, hit = d, b.id
		end
	end
	local old = held[input]
	if hit == old then
		return
	end
	held[input] = hit :: any
	if old then
		press(old, false)
	end
	if hit then
		press(hit, true)
	end
end
local function push(input: InputObject)
	local x, y = spot(input)
	local v = Vector2.new(x - stickX, y - stickY) / reach
	if v.Magnitude > 1 then
		v = v.Unit
	end
	if knob then
		knob.Position = UDim2.fromOffset(math.round(stickX + v.X * reach), math.round(stickY + v.Y * reach))
		knob.BackgroundColor3 = Ui.GOLD;
		(knob:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = hex("ffe2a0")
	end
	thumb = if v.Magnitude < 0.2 then Vector2.zero else v
end

local right: { [InputObject]: boolean } = {} -- thumbs that came down on the side with the buttons
UserInputService.TouchStarted:Connect(function(input, taken)
	use("touch")
	if not fighting or taken or Screen.mode == "plain" then
		return
	end
	local x, y = spot(input)
	local below = Screen.mode == "below"
	if below and y < Screen.y + Screen.h then
		return
	end
	if x < (if below then Screen.vw * 0.46 else Screen.gutter) then
		if not stickTouch then
			stickTouch = input
			push(input)
		end
	elseif below or x > Screen.vw - Screen.gutter then
		right[input] = true
		slide(input)
	end
end)
UserInputService.TouchMoved:Connect(function(input)
	if input == stickTouch then
		push(input)
	elseif right[input] and fighting then
		slide(input)
	end
end)
UserInputService.TouchEnded:Connect(function(input)
	if input == stickTouch then
		stickTouch = nil
		thumb = Vector2.zero
		home()
	end
	right[input] = nil
	local b = held[input]
	if b then
		held[input] = nil
		press(b, false)
	end
end)

-- ---------------------------------------------------------------- keys, mouse and gamepad
local function isPad(input: InputObject): boolean
	return input.UserInputType.Name:sub(1, 7) == "Gamepad"
end

local nudged = false -- the stick has already moved the choice once, and has to come back before it does again
UserInputService.InputBegan:Connect(function(input)
	local kind = input.UserInputType
	if (kind ~= Enum.UserInputType.Keyboard and not isPad(input)) or UserInputService:GetFocusedTextBox() then
		return
	end
	local key = input.KeyCode
	if key == K.M and kind == Enum.UserInputType.Keyboard then
		Pads.onMute()
		return
	end
	if Pads.active then
		if key == K.P or key == K.ButtonSelect then
			Pads.onPause()
			return
		end
		if key == K.Return or key == K.KeypadEnter then
			Pads.onEnter()
			return
		end
		local b = HOLD[key]
		if not b and not WAY[key] then
			return
		end
		use(if isPad(input) then "pad" else "keys")
		if b then
			taps[b] = true
		end
		down[key] = true
		return
	end
	local way = NAV[key]
	use(if isPad(input) then "pad" else "keys")
	if way then
		Pads.onNav(way)
	end
	if key.Value ~= 0 and key ~= K.Escape then
		Pads.onPress()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	down[input.KeyCode] = nil
end)
UserInputService.InputChanged:Connect(function(input)
	if input.KeyCode ~= K.Thumbstick1 then
		return
	end
	stick = Vector2.new(input.Position.X, input.Position.Y)
	local far = stick.Magnitude
	if far > 0.5 then
		use("pad")
	end
	if Pads.active or far < 0.35 then
		nudged = false
	elseif far > 0.6 and not nudged then
		nudged = true
		Pads.onNav(if math.abs(stick.X) > math.abs(stick.Y) then (if stick.X > 0 then "right" else "left") else (if stick.Y > 0 then "up" else "down"))
	end
end)
UserInputService.WindowFocusReleased:Connect(Pads.clear)

-- a good first guess, put right by the first thing he touches
if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
	Words.device = "touch"
elseif UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then
	Words.device = "pad"
end

return Pads
