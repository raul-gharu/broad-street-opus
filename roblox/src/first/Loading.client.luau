--!strict
-- What is on the screen while the streets arrive.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")

local gui = Instance.new("ScreenGui")
gui.Name = "Loading"
gui.DisplayOrder = 100
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
local back = Instance.new("Frame")
back.Size = UDim2.fromScale(1, 1)
back.BackgroundColor3 = Color3.fromHex("07060c")
back.BorderSizePixel = 0
back.Parent = gui
local face = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local function line(say: string, y: number, h: number, colour: string)
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, y)
	t.Size = UDim2.fromScale(0.8, h)
	t.BackgroundTransparency = 1
	t.Text = say
	t.TextScaled = true
	t.FontFace = face
	t.TextColor3 = Color3.fromHex(colour)
	t.Parent = back
end
line("Broad Street", 0.44, 0.15, "f6ecd2")
line("Walking over from Handsworth", 0.57, 0.04, "c8b8d8")
local track = Instance.new("Frame")
track.AnchorPoint = Vector2.new(0.5, 0.5)
track.Position = UDim2.fromScale(0.5, 0.66)
track.Size = UDim2.fromScale(0.26, 0.008)
track.BackgroundColor3 = Color3.fromHex("2a2338")
track.BorderSizePixel = 0
track.Parent = back
local bar = Instance.new("Frame")
bar.Size = UDim2.fromScale(0.25, 1)
bar.BackgroundColor3 = Color3.fromHex("ffbe3c")
bar.BorderSizePixel = 0
bar.Parent = track
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
pcall(function()
	ReplicatedFirst:RemoveDefaultLoadingScreen()
end)
-- there is no telling how long it will be, so it only shows that something is happening
local t = 0
local tick: RBXScriptConnection
tick = RunService.RenderStepped:Connect(function(dt: number)
	if not gui.Parent then
		tick:Disconnect()
		return
	end
	t += dt
	bar.Position = UDim2.fromScale((math.sin(t * 2.4) * 0.5 + 0.5) * 0.75, 0)
end)
