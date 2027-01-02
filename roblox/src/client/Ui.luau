--!strict
--[[
	Small helpers for drawing on the screen. Everything is laid out in units: a screen is always about 720 units high, so
	a phone and a television show the same thing at different sizes.
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

local Ui = {}

Ui.INK = Color3.fromHex("0c0a14")
Ui.PANEL = Color3.fromHex("171325")
Ui.EDGE = Color3.fromHex("5a4c66")
Ui.CREAM = Color3.fromHex("f6ecd2")
Ui.SOFT = Color3.fromHex("c8b8d8")
Ui.GOLD = Color3.fromHex("ffbe3c")
Ui.CRIMSON = Color3.fromHex("e0384a")
Ui.MINT = Color3.fromHex("46dba4")
Ui.SKY = Color3.fromHex("8fd8ff")

Ui.HEAD = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
Ui.BODY = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Medium)
Ui.BOLD = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)

--- The screen, in units, and how many pixels each one is.
Ui.size = Vector2.new(1280, 720)
Ui.scale = 1
-- the strip at the top that Roblox's own buttons leave free, in units
Ui.topLeft = 0
Ui.topRight = 1280
-- how big the gauges in the two corners can be, and the middle of the gap between them, where the pause button goes
Ui.gauge = 1
Ui.gap = 640

type Layer = { gui: ScreenGui, root: Frame, scale: UIScale }
local layers: { Layer } = {}
local watchers: { () -> () } = {}

local home: Instance = Players.LocalPlayer:WaitForChild("PlayerGui")

--- Something with its settings filled in, and put somewhere.
function Ui.make(class: string, parent: Instance?, props: { [string]: any }): any
	local i: any = Instance.new(class :: any)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end

function Ui.frame(parent: Instance?, x: number, y: number, w: number, h: number, colour: Color3?, clear: number?): Frame
	return Ui.make("Frame", parent, {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = colour or Ui.INK,
		BackgroundTransparency = if colour then clear or 0 else 1,
		BorderSizePixel = 0,
	})
end

--- Lettering. `side` is -1 for left, 0 for the middle and 1 for right.
function Ui.text(parent: Instance?, x: number, y: number, w: number, h: number, say: string, size: number, colour: Color3, side: number?, face: Font?): TextLabel
	-- Roblox will not set type larger than 100, so anything bigger is that and a magnifying glass
	local big = math.max(1, size / 100)
	local label: TextLabel = Ui.make("TextLabel", parent, {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w / big, h / big),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = say,
		TextSize = size / big,
		TextColor3 = colour,
		FontFace = face or Ui.BODY,
		TextXAlignment = if side == 1 then Enum.TextXAlignment.Right elseif side == 0 then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
	})
	if big > 1 then
		Ui.make("UIScale", label, { Name = "Big", Scale = big })
	end
	return label
end

--- A dark line round lettering, so that it reads over any street.
function Ui.outline(label: Instance, thick: number?, colour: Color3?): UIStroke
	return Ui.make("UIStroke", label, { Thickness = thick or 2, Color = colour or Ui.INK, LineJoinMode = Enum.LineJoinMode.Round })
end
function Ui.border(frame: Instance, thick: number, colour: Color3): UIStroke
	return Ui.make("UIStroke", frame, { Thickness = thick, Color = colour, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Miter })
end
function Ui.round(frame: Instance, r: number)
	Ui.make("UICorner", frame, { CornerRadius = if r >= 0.5 and r <= 1 then UDim.new(r, 0) else UDim.new(0, r) })
end

local function measure()
	local view = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	for _, l in layers do
		if l.gui.AbsoluteSize.X > 1 and l.gui.ScreenInsets == Enum.ScreenInsets.DeviceSafeInsets then
			view = l.gui.AbsoluteSize
			break
		end
	end
	if view.X < 2 or view.Y < 2 then
		return
	end
	-- short screens get bigger letters than they strictly should, or nobody could read them
	local k = math.max(0.6, math.min(view.Y / 720, view.X / 1120))
	k = math.min(k, view.Y / 600, view.X / 900)
	Ui.scale = k
	Ui.size = view / k
	local ok, bar = pcall(function(): Rect
		return GuiService.TopbarInset
	end)
	Ui.topLeft = if ok and bar.Width > 1 then bar.Min.X / k else 0
	Ui.topRight = if ok and bar.Width > 1 then math.min(Ui.size.X, bar.Max.X / k) else Ui.size.X
	Ui.topLeft = math.max(4, Ui.topLeft)
	Ui.topRight = math.min(Ui.size.X - 4, Ui.topRight)
	Ui.gauge = math.clamp((Ui.topRight - Ui.topLeft - 106) / 950, 0.6, 1)
	Ui.gap = Ui.topLeft + 10 + 450 * Ui.gauge + 43
	for _, l in layers do
		l.scale.Scale = k
		l.root.Size = UDim2.fromScale(1 / k, 1 / k)
	end
end

--- A sheet of glass over the picture. `whole` ones cover the notch and everything; the rest keep clear of it.
function Ui.layer(name: string, order: number, whole: boolean?): Frame
	local gui: ScreenGui = Ui.make("ScreenGui", nil, {
		Name = name,
		DisplayOrder = order,
		ResetOnSpawn = false,
		ScreenInsets = if whole then Enum.ScreenInsets.None else Enum.ScreenInsets.DeviceSafeInsets,
		-- words keep clear of a notch, but a dark band behind them runs right to the edge of the glass
		ClipToDeviceSafeArea = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	local root: Frame = Ui.make("Frame", gui, { Name = "Root", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) })
	local scale: UIScale = Ui.make("UIScale", root, { Scale = 1 })
	table.insert(layers, { gui = gui, root = root, scale = scale })
	gui.Parent = home
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		Ui.settle()
	end)
	measure()
	return root
end

--- Run something now, and again whenever the screen changes shape.
function Ui.onSize(f: () -> ())
	table.insert(watchers, f)
	f()
end
function Ui.settle()
	measure()
	for _, f in watchers do
		f()
	end
end
pcall(function()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(Ui.settle)
end)

--- Where the very corner of the screen is, the way AbsolutePosition counts. It starts below Roblox's own bar.
function Ui.origin(): Vector2
	local inset = GuiService:GetGuiInset()
	return -inset
end

--- Is this point, as the input events report it, on that thing?
function Ui.over(o: GuiObject, at: Vector3, slack: number?): boolean
	local p, s, m = o.AbsolutePosition, o.AbsoluteSize, slack or 0
	return at.X >= p.X - m and at.X <= p.X + s.X + m and at.Y >= p.Y - m and at.Y <= p.Y + s.Y + m
end

return Ui
