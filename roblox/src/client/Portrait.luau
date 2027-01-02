--!strict
-- Faces for the gauges, the messages and the conversations. Each is the real fighter, in a little window of his own.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Body = require(Shared.Body)
local People = require(Shared.People)
local Poses = require(Shared.Poses)
local Ui = require(script.Parent.Ui)

local Portrait = {}
Portrait.__index = Portrait

export type Style = "face" | "bust" | "eyes"
type Sitter = { body: Body.Body, tier: number }
export type Portrait = typeof(setmetatable({} :: { frame: ViewportFrame, camera: Camera, sitters: { [string]: Sitter }, who: string, style: Style, side: number, suit: any }, Portrait))

local V = Vector3.new
-- how far off the camera stands, how far down from the eyes it looks, and how wide its view is
local VIEW: { [string]: { number } } = { face = { 5.2, 0.12, 16 }, bust = { 8.6, 0.62, 17 }, eyes = { 4, -0.02, 7 } }

function Portrait.new(parent: Instance, x: number, y: number, w: number, h: number, style: Style): Portrait
	local frame: ViewportFrame = Ui.make("ViewportFrame", parent, {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Ambient = Color3.fromHex("a49ab4"),
		LightColor = Color3.fromHex("fff0dc"),
		LightDirection = V(-0.5, -0.7, -1),
	})
	local camera = Instance.new("Camera")
	camera.FieldOfView = VIEW[style][3]
	camera.Parent = frame
	frame.CurrentCamera = camera
	return setmetatable({ frame = frame, camera = camera, sitters = {}, who = "", style = style, side = 1, suit = nil }, Portrait) :: any
end

--- Who to show. `side` is which way he faces: 1 for right, -1 for left.
function Portrait.show(self: Portrait, who: string, tier: number?, side: number?)
	local way = side or 1
	local kind = if who == "ellis" then "hero" else who
	local sitter = self.sitters[kind]
	if not sitter then
		local look = People[kind] or (if kind == "hero" then self.suit else nil) or Body.look(kind)
		sitter = { body = Body.new(look), tier = 0 }
		sitter.body.glow:Destroy()
		sitter.body:hold("")
		self.sitters[kind] = sitter
	end
	local s = sitter :: Sitter
	if kind == "hero" and tier and tier ~= s.tier then
		s.tier = tier
		s.body:dress(tier)
		s.body:hold("")
	end
	if self.who == kind and self.side == way then
		return
	end
	self.who = kind
	self.side = way
	for name, other in self.sitters do
		other.body.model.Parent = if name == kind then self.frame else nil
	end
	-- turned a little towards us
	local pose = table.clone(Poses.REST)
	pose[51] = 48
	pose[11] = 3
	s.body:pose(pose, Vector3.zero, way)
	local head = Vector3.zero
	for i, b in (s.body :: any).bits do
		b.part.CFrame = s.body.at[i]
		if b.bone == "head" and head.Y < 1 then
			head = s.body.at[i].Position
		end
	end
	local v = VIEW[self.style]
	local size = (s.body.look :: any).size * math.sqrt((s.body.look :: any).head_r / 1.05)
	local at = head + V(0, 0.02 - v[2] * size, 0)
	self.camera.CFrame = CFrame.lookAt(at + V(way * v[1] * 0.1, 0.12, v[1] * size), at)
	-- nobody knows what this one looks like
	self.frame.ImageColor3 = if kind == "unknown" then Color3.new(0, 0, 0) else Color3.new(1, 1, 1)
end

function Portrait.destroy(self: Portrait)
	for _, s in self.sitters do
		s.body:destroy()
	end
	self.frame:Destroy()
end

return Portrait
