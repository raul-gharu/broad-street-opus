--!strict
--[[
	What is on the screen while the pictures arrive, and again for a moment before each street. It looks like the browser
	version's own, and it goes up before anything else has loaded, so the name of the game is made of plain boxes.
	Main.client.luau says how far along things are, in `Part`, and puts it away with `On`. If the pictures cannot be had at
	all it says so here with `Why`, and that is as far as the game goes.
]]
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")

-- "Broad Street" in the browser version's lettering, as boxes: across, down, wide, tall. Written by tools/art.py
local NAME: { { number } } = (require :: any)(script.Parent:WaitForChild("Name"))

local gui = Instance.new("ScreenGui")
gui.Name = "Loading"
gui.DisplayOrder = 100
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ResetOnSpawn = false
gui:SetAttribute("Part", 0)
gui:SetAttribute("On", true)
local function box(parent: Instance, x: number, y: number, w: number, h: number, colour: string): Frame
	local f = Instance.new("Frame")
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = Color3.fromHex(colour)
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end
local back = box(gui, 0, 0, 0, 0, "07060c")
back.Size = UDim2.fromScale(1, 1)
local middle = box(back, 0, 0, 0, 0, "07060c")
middle.AnchorPoint = Vector2.new(0.5, 0.5)
middle.Position = UDim2.fromScale(0.5, 0.5)
local wide = 0
for _, r in NAME do
	wide = math.max(wide, r[1] + r[3])
end
local name = box(middle, -math.floor(wide / 2), -36, wide, 1, "07060c")
name.BackgroundTransparency = 1
for _, r in NAME do
	box(name, r[1], r[2], r[3], r[4], "f6ecd2")
end
local track = box(middle, -110, 12, 220, 10, "4a3c58")
box(track, 2, 2, 216, 6, "07060c")
local bar = box(track, 2, 2, 0, 6, "ffbe3c")
-- in Roblox's own lettering, because the browser version's is one of the pictures
local why = Instance.new("TextLabel")
why.AnchorPoint = Vector2.new(0.5, 0)
why.Position = UDim2.new(0.5, 0, 0.5, 8)
why.Size = UDim2.new(1, -40, 0, 140)
why.BackgroundTransparency = 1
why.Font = Enum.Font.BuilderSans
why.TextSize = 20
why.TextWrapped = true
why.TextYAlignment = Enum.TextYAlignment.Top
why.TextColor3 = Color3.fromHex("f6ecd2")
why.Text = ""
why.Parent = back
gui:GetAttributeChangedSignal("Why"):Connect(function()
	why.Text = tostring(gui:GetAttribute("Why") or "")
	track.Visible = why.Text == ""
end)
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
pcall(function()
	ReplicatedFirst:RemoveDefaultLoadingScreen()
end)

local solid: { Frame } = { back }
for _, i in back:GetDescendants() do
	if i:IsA("Frame") and i.BackgroundTransparency == 0 then
		table.insert(solid, i)
	end
end
local shown, clear = 0, 0
RunService.RenderStepped:Connect(function(dt: number)
	local on = gui:GetAttribute("On") == true
	if on then
		if clear > 0 then
			clear, shown = 0, 0
			for _, f in solid do
				f.BackgroundTransparency = 0
			end
			gui.Enabled = true
		end
		local part = gui:GetAttribute("Part") :: number
		shown = if part < shown then part else shown + (part - shown) * math.min(1, dt * 14)
		bar.Size = UDim2.fromOffset(math.round(216 * math.clamp(shown, 0, 1)), 6)
	elseif clear < 1 then
		clear = math.min(1, clear + dt / 0.35)
		for _, f in solid do
			f.BackgroundTransparency = clear
		end
		if clear >= 1 then
			gui.Enabled = false
		end
	end
end)
