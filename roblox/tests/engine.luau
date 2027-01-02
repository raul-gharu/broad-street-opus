--!nocheck
--[[
	A stand-in for Roblox, good enough to run the real game scripts on a build machine.
	Lune supplies real Roblox instances and number types, and rejects any property that does not exist. What it lacks is
	everything that moves: signals, time, input and the services. Those are filled in here.
]]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local Engine = {}
Engine.now = 0
Engine.warnings = {}

-- ---------------------------------------------------------------- signals
local function signal()
	local s = { list = {} }
	function s:Connect(fn)
		local c = { Connected = true, fn = fn }
		function c:Disconnect()
			c.Connected = false
			local i = table.find(s.list, c)
			if i then table.remove(s.list, i) end
		end
		table.insert(s.list, c)
		return c
	end
	function s:Once(fn)
		local c
		c = s:Connect(function(...)
			c:Disconnect()
			fn(...)
		end)
		return c
	end
	function s:Wait()
		local me = coroutine.running()
		s:Once(function(...)
			Engine.resume(me, ...)
		end)
		return coroutine.yield()
	end
	function s:Fire(...)
		for _, c in table.clone(s.list) do
			if c.Connected then Engine.resume(coroutine.create(c.fn), ...) end
		end
	end
	return s
end
Engine.signal = signal

function Engine.resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then error(debug.traceback(co, tostring(err)), 0) end
end

-- ---------------------------------------------------------------- time
local waiting = {}
local task = {}
function task.spawn(f, ...)
	local co = if type(f) == "thread" then f else coroutine.create(f)
	Engine.resume(co, ...)
	return co
end
function task.defer(f, ...)
	return task.delay(0, f, ...)
end
function task.delay(t, f, ...)
	local co = if type(f) == "thread" then f else coroutine.create(f)
	table.insert(waiting, { at = Engine.now + (t or 0), co = co, args = { ... }, from = Engine.now })
	return co
end
function task.wait(t)
	table.insert(waiting, { at = Engine.now + (t or 0), co = coroutine.running(), from = Engine.now, wait = true, args = {} })
	return coroutine.yield()
end
function task.cancel(co)
	for i = #waiting, 1, -1 do
		if waiting[i].co == co then table.remove(waiting, i) end
	end
	pcall(coroutine.close, co)
end
Engine.task = task

--- Let `dt` seconds go by, the way one frame does.
function Engine.step(dt)
	Engine.now += dt
	local due = {}
	for i = #waiting, 1, -1 do
		if waiting[i].at <= Engine.now then table.insert(due, 1, table.remove(waiting, i)) end
	end
	for _, w in due do
		if w.wait then Engine.resume(w.co, Engine.now - w.from) else Engine.resume(w.co, table.unpack(w.args)) end
	end
	local run = Engine.service("RunService")
	for _, name in { "PreRender", "PreAnimation", "PreSimulation", "PostSimulation", "Heartbeat" } do
		Engine.fire(run, name, dt)
	end
	Engine.fire(run, "RenderStepped", dt)
end

-- ---------------------------------------------------------------- things Lune's instances cannot do
-- anything not stored on the instance itself is kept here, by instance
local extra = {}
local function bag(inst)
	local id = inst
	for k, v in extra do
		if k == id then return v end
	end
	local b = {}
	extra[id] = b
	return b
end
local function signalOf(inst, name)
	local b = bag(inst)
	local key = "signal " .. name
	if not b[key] then b[key] = signal() end
	return b[key]
end
Engine.signalOf = signalOf
function Engine.fire(inst, name, ...)
	signalOf(inst, name):Fire(...)
end
local function gives(class, ...)
	for _, name in { ... } do
		roblox.implementProperty(class, name, function(self)
			return signalOf(self, name)
		end)
	end
end
Engine.gives = gives
Engine.implement = roblox.implementMethod
Engine.property = roblox.implementProperty
Engine.bag = bag
Engine.roblox = roblox

function Engine.service(name)
	return Engine.game:GetService(name)
end

-- ---------------------------------------------------------------- running scripts
local loaded = {}
local env
local function load(inst)
	local own = table.clone(env)
	own.script = inst
	return luau.load(inst.Source, { debugName = inst:GetFullName(), environment = own })
end
local function req(inst)
	for k, v in loaded do
		if k == inst then return v.value end
	end
	local v = { value = nil }
	local result = load(inst)()
	v.value = result
	loaded[inst] = v
	return result
end
Engine.require = req
function Engine.run(inst)
	local f = load(inst)
	return task.spawn(f)
end

env = {
	require = req,
	task = task,
	Instance = roblox.Instance,
	Enum = roblox.Enum,
	warn = function(...)
		local s = {}
		for _, v in { ... } do table.insert(s, tostring(v)) end
		table.insert(Engine.warnings, table.concat(s, " "))
		print("WARN", table.concat(s, " "))
	end,
	time = function()
		return Engine.now
	end,
	tick = function()
		return Engine.now
	end,
	elapsedTime = function()
		return Engine.now
	end,
	typeof = function(v)
		if type(v) == "table" and v.Connect and v.Fire then return "RBXScriptSignal" end
		return typeof(v)
	end,
}
-- not the same numbers Roblox would draw, only the same kind
env.Random = {
	new = function(seed)
		local state = (seed or 1) * 7919 % 2147483647
		local function draw()
			state = state * 48271 % 2147483647
			return state / 2147483647
		end
		local r = {}
		function r:NextNumber(a, b)
			return if a then a + (b - a) * draw() else draw()
		end
		function r:NextInteger(a, b)
			return a + math.floor(draw() * (b - a + 1))
		end
		return r
	end,
}
for _, name in { "CFrame", "Vector3", "Vector2", "Color3", "UDim", "UDim2", "Rect", "Ray", "Region3", "Font", "BrickColor", "ColorSequence", "ColorSequenceKeypoint", "NumberSequence", "NumberSequenceKeypoint", "NumberRange", "PhysicalProperties" } do
	env[name] = roblox[name]
end
Engine.env = env

--- Put a folder of scripts into the game, the way Rojo does.
function Engine.mount(path, name, parent)
	local folder = roblox.Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	local function fill(dir, into)
		for _, file in fs.readDir(dir) do
			local at = dir .. "/" .. file
			if fs.isDir(at) then
				local sub = roblox.Instance.new("Folder")
				sub.Name = file
				sub.Parent = into
				fill(at, sub)
			elseif file:sub(-5) == ".luau" then
				local base = file:sub(1, -6)
				local class = "ModuleScript"
				if base:sub(-7) == ".client" then
					class, base = "LocalScript", base:sub(1, -8)
				elseif base:sub(-7) == ".server" then
					class, base = "Script", base:sub(1, -8)
				end
				local s = roblox.Instance.new(class)
				s.Name = base
				s.Source = fs.readFile(at)
				s.Parent = into
			end
		end
	end
	fill(path, folder)
	return folder
end
Engine.fs = fs
Engine.serde = serde

Engine.game = roblox.Instance.new("DataModel")
env.game = Engine.game
env.workspace = Engine.game:GetService("Workspace")
return Engine
