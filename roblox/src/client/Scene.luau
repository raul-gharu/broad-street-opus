--!strict
-- The pictures behind the menus: Ellis on Broad Street for the title, a slow look along each street, and the last dance.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Body = require(Shared.Body)
local Mood = require(Shared.Mood)
local People = require(Shared.People)
local Poses = require(Shared.Poses)
local ViewModule = require(script.Parent.View)
local Rules: any = (require :: any)(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Main"))

local Scene = {}

type Extra = { body: Body.Body, pose: { number }, x: number, y: number, face: number, shadow: BasePart, move: (e: Extra, t: number) -> () }

local view: ViewModule.View
local extras: { Extra } = {}
local name = ""
local clock = 0
local cam = 0
local kind = ""
local V = Vector3.new

function Scene.use(v: ViewModule.View)
	view = v
end

local function shadow(): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Color = Color3.new(0, 0, 0)
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = 0.6
	p.Size = V(2.6, 0.05, 1.6)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end
local function stand(look: any, x: number, y: number, face: number, move: (e: Extra, t: number) -> ()): Extra
	local body = Body.new(look)
	body:hold("")
	body.glow.OutlineTransparency = 0.25
	body.model.Parent = view.folder
	local s = shadow()
	s.Parent = body.model
	local e = { body = body, pose = table.clone(Poses.REST), x = x, y = y, face = face, shadow = s, move = move }
	table.insert(extras, e)
	return e
end
local function empty()
	for _, e in extras do
		e.body:destroy()
	end
	table.clear(extras)
end

-- breathing, and the small shifts of weight that make somebody look alive
local function breathe(e: Extra, t: number)
	local p = e.pose
	local b = math.sin(t * 1.5)
	p[2] = 0.9 + b * 0.004
	p[8] = 2 + b * 1.1
	p[11] = 3 - b * 0.8
	p[14], p[17] = 0.88 + b * 0.005, 0.88 + b * 0.005
	p[1] = math.sin(t * 0.43) * 0.012
end

--- Everybody off, ready for a fight or for a different picture.
function Scene.close()
	if kind == "" then
		return
	end
	kind, name = "", ""
	empty()
	view:film(nil)
	view.shotW = 0
end

function Scene.title(suit: any?)
	Scene.close()
	kind = "title"
	view:go("broad")
	clock = 0
	cam = 1660
	local hero = stand(suit or Body.look("hero"), 1990, 292, -1, function(e, t)
		breathe(e, t)
		e.pose[51] = 40 + math.sin(t * 0.21) * 4
		e.pose[10] = math.sin(t * 0.31) * 9
	end)
	hero.body:dress(2)
	hero.body:hold("")
	view:cut({ at = view:at(1900, 300, 62), far = 13.5, tilt = math.rad(2), turn = math.rad(-8) })
end

--- One street, slowly, for the list of them.
function Scene.street(id: string)
	if kind == "street" and name == id then
		return
	end
	Scene.close()
	kind, name = "street", id
	view:go(id)
	clock = 0
	cam = 260
	view.shotW = 0
end

-- holding somebody, and being held
local function dance(e: Extra, t: number, lead: boolean)
	local p = e.pose
	local a = math.sin(t * 0.62)
	local way = e.face
	-- round each other, a little one way and then a little back
	local r = a * 24
	p[51] = r * way + (if lead then 6 else 10)
	e.x = 320 - way * math.cos(math.rad(r)) * 21
	e.y = 296 + way * math.sin(math.rad(r)) * 44
	p[1] = math.sin(t * 1.24) * 0.03
	p[2] = 0.89 + math.abs(math.sin(t * 1.24)) * 0.008
	p[6] = math.sin(t * 1.24) * 2.4
	if lead then
		p[13], p[14], p[15] = 0.46, 1.03, -0.19
		p[16], p[17], p[18] = 0.46, 1.06, 0.19
		p[11] = 12
	else
		p[13], p[14], p[15] = 0.5, 1.4, -0.17
		p[16], p[17], p[18] = 0.5, 1.4, 0.17
		p[11] = 15
		p[8] = 5
	end
	p[19], p[20], p[21] = -0.2, -0.8, -0.6
	p[22], p[23], p[24] = -0.2, -0.8, 0.6
	p[41], p[42] = 1, 1
	-- small steps
	p[26] = 0.075 + math.max(0, math.sin(t * 1.24)) * 0.03
	p[29] = 0.075 + math.max(0, -math.sin(t * 1.24)) * 0.03
end

--- The last picture. He stays in the doorway.
function Scene.hall(tier: number, suit: any?)
	Scene.close()
	kind = "hall"
	view:go("hall")
	clock = 0
	cam = 0
	stand(People.haris, 300, 296, 1, function(e, t)
		dance(e, t, true)
	end)
	stand(People.grace, 340, 296, -1, function(e, t)
		dance(e, t, false)
	end)
	local hero = stand(suit or Body.look("hero"), 92, 262, 1, function(e, t)
		breathe(e, t)
		e.pose[51] = 26
		e.pose[10] = 6
	end)
	hero.body:dress(math.max(2, tier))
	hero.body:hold("")
	view:cut({ at = view:at(330, 300, 50), far = 11.5, tilt = math.rad(4), turn = math.rad(7), quick = 0.35 })
	-- and then, slowly, back to where he is
	task.delay(7, function()
		if kind == "hall" then
			view:film({ at = view:at(236, 292, 58), far = 19, tilt = math.rad(5), turn = math.rad(-4), quick = 0.4 })
			view.shotW = 0.999
		end
	end)
end

function Scene.on(): boolean
	return kind ~= ""
end

local slow = V(0, 0, 0)
function Scene.frame(dt: number)
	if kind == "" then
		return
	end
	clock += dt
	local parts, to = view.parts, view.to
	for _, e in extras do
		e.move(e, clock)
		local floor = view:at(e.x, e.y, 0)
		e.body:pose(e.pose, floor, e.face)
		for i, p in e.body.parts do
			table.insert(parts, p)
			table.insert(to, e.body.at[i])
		end
		table.insert(parts, e.shadow)
		table.insert(to, CFrame.new(floor + V(0, 0.05, 0)))
	end
	if kind == "street" then
		-- along it and back again, a few steps a second
		local long = (Rules.STAGES :: any)[1].length
		for _, s in Rules.STAGES do
			if s.id == name then
				long = s.length
			end
		end
		local u = clock * 34 % (2 * (long - 1000))
		cam = 200 + (if u > long - 1000 then 2 * (long - 1000) - u else u)
	end
	local drift = V(math.sin(clock * 0.17) * 0.25, math.sin(clock * 0.23) * 0.1, 0)
	local s = view.shotFrom
	if s and kind ~= "street" then
		s.at += drift - slow
	end
	slow = drift
	local mid = if s and kind ~= "street" then s.at.X else (cam + Rules.VIEW_W / 2) / 16
	view.fx:update(dt * 60)
	view:scenery(mid, dt)
	view:aim(cam, 0, 0, dt, false)
	view:commit()
end

--- How this street is lit, for anybody who needs to put it back.
Scene.mood = Mood.apply

return Scene
