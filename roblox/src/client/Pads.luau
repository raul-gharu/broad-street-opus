--!strict
--[[
	One pad out of a keyboard, a mouse, a gamepad or a touch screen. The game never knows which one is being used. While a
	menu is open the same things move the choice up and down instead.
]]
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ui = require(script.Parent.Ui)
local Words = require(ReplicatedStorage.Shared.Words)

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
type Button = { id: string, ring: Frame, label: TextLabel, size: number, x: number, y: number }
local layer: Frame? = nil
local base: Frame
local knob: Frame
local buttons: { Button } = {}
local stickTouch: InputObject? = nil
local held: { [InputObject]: string } = {}
local shown = false
local veiled = false
local REACH = 62

local COLOUR = { light = "f6ecd2", heavy = "ff9a5a", jump = "8fd8ff", dash = "7df0b0", shoot = "ffd060", focus = "ffbe3c" }
-- from the bottom right corner, in units
local PLACE = {
	{ id = "light", x = 214, y = 84, size = 118 },
	{ id = "heavy", x = 84, y = 112, size = 118 },
	{ id = "dash", x = 196, y = 212, size = 96 },
	{ id = "jump", x = 76, y = 240, size = 96 },
	{ id = "shoot", x = 322, y = 70, size = 80 },
	{ id = "focus", x = 300, y = 176, size = 80 },
}

local function paint(b: Button, on: boolean)
	b.ring.BackgroundTransparency = if on then 0.25 else 0.62
	b.ring.BackgroundColor3 = if on then Color3.fromHex((COLOUR :: any)[b.id]) else Ui.INK
	b.label.TextColor3 = if on then Ui.INK else Ui.CREAM
end

--- The stick goes home and every button comes up.
function Pads.rest()
	stickTouch = nil
	table.clear(held)
	if not layer then
		return
	end
	knob.Position = UDim2.fromScale(0.5, 0.5)
	base.Position = UDim2.new(0, 158, 1, -150)
	for _, b in buttons do
		paint(b, false)
	end
end

local function build()
	local root = Ui.layer("Touch", 4)
	layer = root
	root.Visible = false
	base = Ui.make("Frame", root, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(176, 176), Position = UDim2.new(0, 158, 1, -150), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.66, BorderSizePixel = 0 })
	Ui.round(base, 1)
	Ui.border(base, 3, Ui.CREAM).Transparency = 0.55
	knob = Ui.make("Frame", base, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(78, 78), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Ui.CREAM, BackgroundTransparency = 0.3, BorderSizePixel = 0 })
	Ui.round(knob, 1)
	for _, p in PLACE do
		local ring: Frame = Ui.make("Frame", root, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -p.x, 1, -p.y), Size = UDim2.fromOffset(p.size, p.size), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.62, BorderSizePixel = 0 })
		Ui.round(ring, 1)
		Ui.border(ring, 3, Color3.fromHex((COLOUR :: any)[p.id])).Transparency = 0.25
		local label = Ui.text(ring, 0, 0, p.size, p.size, (Words.say :: any)(p.id), if p.size > 100 then 26 else 21, Ui.CREAM, 0, Ui.BOLD)
		table.insert(buttons, { id = p.id, ring = ring, label = label, size = p.size, x = p.x, y = p.y })
	end
end

--- Put the controls on the glass, or take them off.
function Pads.show(on: boolean)
	shown = on and Words.device == "touch"
	if shown and not layer then
		build()
	end
	if layer then
		(layer :: Frame).Visible = shown and not veiled
		if not shown then
			Pads.rest()
		end
	end
end
--- They stand aside while people talk. A thumb that is already down is still down afterwards.
function Pads.veil(on: boolean)
	if on == veiled then
		return
	end
	veiled = on
	if layer then
		(layer :: Frame).Visible = shown and not veiled
	end
end
--- Light up what matters now: the gun when he has one, Focus when it is full.
function Pads.state(armed: boolean, ready: boolean)
	for _, b in buttons do
		if b.id == "shoot" then
			b.ring.Visible = armed
		elseif b.id == "focus" then
			b.ring.Visible = ready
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
			paint(b, on)
		end
	end
end

-- a thumb may slide from one button to the next, as it does on a real pad
local function slide(input: InputObject)
	local hit: string? = nil
	local best = math.huge
	for _, b in buttons do
		if not b.ring.Visible then
			continue
		end
		local c = b.ring.AbsolutePosition + b.ring.AbsoluteSize / 2
		local d = (Vector2.new(input.Position.X, input.Position.Y) - c).Magnitude
		if d < b.ring.AbsoluteSize.X * 0.68 and d < best then
			best, hit = d, b.id
		end
	end
	local was = held[input]
	if hit == was then
		return
	end
	if was then
		press(was, false)
	end
	if hit then
		held[input] = hit
		press(hit, true)
	end
end
local function push(input: InputObject)
	local c = base.AbsolutePosition + base.AbsoluteSize / 2
	local v = (Vector2.new(input.Position.X, input.Position.Y) - c) / (REACH * Ui.scale)
	if v.Magnitude > 1 then
		v = v.Unit
	end
	knob.Position = UDim2.new(0.5, v.X * REACH, 0.5, v.Y * REACH)
	thumb = if v.Magnitude < 0.2 then Vector2.zero else v
end

UserInputService.TouchStarted:Connect(function(input, taken)
	use("touch")
	if not shown or taken then
		return
	end
	local root = layer :: Frame
	if input.Position.X < root.AbsolutePosition.X + root.AbsoluteSize.X * 0.42 then
		if not stickTouch then
			stickTouch = input
			-- it comes to the thumb, so nobody has to look for it
			local at = (Vector2.new(input.Position.X, input.Position.Y) - root.AbsolutePosition) / Ui.scale
			local size = Ui.size
			base.Position = UDim2.fromOffset(math.clamp(at.X, 92, size.X * 0.4), math.clamp(at.Y, size.Y * 0.4, size.Y - 92))
			push(input)
		end
	else
		slide(input)
	end
end)
UserInputService.TouchMoved:Connect(function(input)
	if input == stickTouch then
		push(input)
	elseif held[input] then
		slide(input)
	end
end)
UserInputService.TouchEnded:Connect(function(input)
	if input == stickTouch then
		stickTouch = nil
		thumb = Vector2.zero
		knob.Position = UDim2.fromScale(0.5, 0.5)
		base.Position = UDim2.new(0, 158, 1, -150)
	end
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
UserInputService.InputBegan:Connect(function(input, taken)
	local kind = input.UserInputType
	local mouse = kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.MouseButton2
	if kind ~= Enum.UserInputType.Keyboard and not mouse and not isPad(input) then
		return
	end
	if kind == Enum.UserInputType.Keyboard and UserInputService:GetFocusedTextBox() then
		return
	end
	local key = input.KeyCode
	if Pads.active then
		if key == K.P or key == K.ButtonSelect then
			Pads.onPause()
			return
		end
		local b = if mouse then (if kind == Enum.UserInputType.MouseButton1 then "light" else "heavy") else HOLD[key]
		if mouse and (taken or Words.device == "touch") then
			return
		end
		if not b and not WAY[key] then
			return
		end
		use(if isPad(input) then "pad" else "keys")
		if b then
			taps[b] = true
		end
		down[if mouse then kind else key] = true
		if mouse then
			glass[b :: string] = true
		end
		return
	end
	if mouse then
		if not taken then
			Pads.onPress()
		end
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
	local kind = input.UserInputType
	if kind == Enum.UserInputType.MouseButton1 then
		down[kind] = nil
		glass.light = nil
	elseif kind == Enum.UserInputType.MouseButton2 then
		down[kind] = nil
		glass.heavy = nil
	else
		down[input.KeyCode] = nil
	end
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
