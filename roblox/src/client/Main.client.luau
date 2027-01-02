--!strict
--[[
	Starts everything and decides what is on the screen: the title, a fight, a menu over a fight, or the end.
	Nobody has a Roblox character here. Ellis is the character, and the camera belongs to the street.
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
-- the streets are part of the place, and have to have arrived before anybody can walk down one
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Words = require(Shared.Words)
local Audio = require(script.Parent.Audio)
local Hud = require(script.Parent.Hud)
local Local = require(script.Parent.Local)
local Menus = require(script.Parent.Menus)
local Pads = require(script.Parent.Pads)
local Scene = require(script.Parent.Scene)
local Stage = require(script.Parent.Stage)
local Store = require(script.Parent.Store)
local Talk = require(script.Parent.Talk)
local Ui = require(script.Parent.Ui)
local ViewModule = require(script.Parent.View)
local Friends = require(script.Parent.Friends)
local Rules: any = (require :: any)(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Main"))

-- ---------------------------------------------------------------- Roblox's own panels would only be in the way
for _, kind in { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Health, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.Chat } do
	pcall(function()
		StarterGui:SetCoreGuiEnabled(kind, false)
	end)
end
pcall(function()
	GuiService.AutoSelectGuiEnabled = false
	GuiService.GuiNavigationEnabled = false
end)
task.spawn(function()
	-- there is nobody to reset. This is refused until Roblox's own menu has loaded
	for _ = 1, 20 do
		if pcall(function()
			StarterGui:SetCore("ResetButtonCallback", false)
		end) then
			break
		end
		task.wait(0.5)
	end
end)

type Mode = "boot" | "title" | "tale" | "playing" | "paused" | "down" | "after" | "results" | "ending" | "friends"
local mode: Mode = "boot"
local index = 1
local total = 0
local view = ViewModule.new()
Scene.use(view)
Stage.use(view)
Audio.listen(function(): Vector3
	return view.centre
end)

local title: () -> ()
local begin: (i: number, fresh: boolean?, zone: number?) -> ()

-- ---------------------------------------------------------------- the pause button
local corner = Ui.layer("Corner", 7)
local hold: TextButton = Ui.make("TextButton", corner, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(58, 46), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.3, BorderSizePixel = 0, AutoButtonColor = true, Text = "", Visible = false })
Ui.border(hold, 2, Ui.EDGE)
Ui.onSize(function()
	hold.Position = UDim2.fromOffset(Ui.gap, 10)
end)
for i = 0, 1 do
	Ui.frame(hold, 19 + i * 13, 13, 7, 20, Ui.CREAM)
end
local function be(m: Mode)
	mode = m
	hold.Visible = m == "playing"
end

-- ---------------------------------------------------------------- a fight, and the menus over it
local function halt(m: Mode)
	be(m)
	Pads.active = false
	Pads.clear()
	Pads.show(false)
	Stage.frozen = not Friends.fighting()
end
local function carryOn()
	Menus.close()
	Pads.clear()
	Pads.active = not Talk.open()
	Pads.show(true)
	be("playing")
	Hud.dim(false)
	Stage.frozen = false
	local w = Stage.world()
	Audio.muffle(w ~= nil and w.phase == "bossintro")
end
local function pause()
	if mode ~= "playing" then
		return
	end
	halt("paused")
	Hud.dim(true)
	Audio.muffle(true)
	Audio.play("ok", { gain = 0.5, rate = 0.8, vary = 0 })
	if Friends.fighting() then
		Menus.pause({ resume = carryOn, restart = nil, quit = Friends.leave })
	else
		Menus.pause({
			resume = carryOn,
			restart = function()
				begin(index)
			end,
			quit = title,
		})
	end
end
hold.Activated:Connect(pause)

local function down()
	-- with friends about, the server has everybody up again in a few seconds
	if Friends.fighting() then
		Hud.card("", "Everybody is down", "", 3.4, Ui.CRIMSON)
		return
	end
	halt("down")
	Audio.muffle(true)
	Menus.down({
		again = function()
			Stage.world():revive()
			carryOn()
		end,
		restart = function()
			begin(index)
		end,
		quit = title,
	})
end

local function ending(tier: number)
	be("ending")
	Stage.stop()
	Menus.close()
	Scene.hall(tier, ViewModule.suit(Friends.seat()))
	Audio.air(nil)
	Audio.music("ending")
	local function close()
		Menus.ending(total, title)
	end
	if Store.settings.talk then
		Talk.tell(Rules.EPILOGUE, true, close)
	else
		close()
	end
end

local function tally(w: any): Menus.Result
	local s = Rules.STAGES[index]
	local seconds = w.tick / 60
	local grade = Rules.grade({ score = w.score, bestCombo = w.bestCombo, damageTaken = w.damageTaken, continues = w.continues, ticks = w.tick, par = s.par * 60 })
	total += w.score
	local best = Store.record(s.id, { score = w.score, grade = grade, seconds = seconds })
	return { stage = index, grade = grade, score = w.score, seconds = seconds, combo = w.bestCombo, damage = w.damageTaken, continues = w.continues, best = best }
end
local function score(w: any, r: Menus.Result)
	halt("results")
	Hud.dim(true)
	if Friends.fighting() then
		Friends.results(r)
		return
	end
	local tier = w.tier
	Menus.results(r, {
		next = function()
			if Rules.STAGES[index + 1] then
				begin(index + 1)
			else
				ending(tier)
			end
		end,
		replay = function()
			total -= r.score
			begin(index)
		end,
		quit = title,
	})
end
local function clear(w: any)
	-- it is his from this moment, whatever he does next
	local r = tally(w)
	local after = Rules.STORY[Rules.STAGES[index].id].after
	if not after or not Store.settings.talk then
		score(w, r)
		return
	end
	-- one more thing to say before anybody counts the score
	halt("after")
	Hud.startCine()
	Talk.tier = w.tier
	Talk.meet(after, function()
		Hud.endCine()
		score(w, r)
	end)
end

function begin(i: number, fresh: boolean?, zone: number?)
	if fresh then
		total = 0
	end
	index = i
	Scene.close()
	Menus.close()
	Stage.begin(Local(i, Store.settings.difficulty, Store.settings.talk, zone), { down = down, clear = clear })
	be("playing")
	-- the next street's music, while nobody is waiting for it
	local later = Rules.STAGES[i + 1]
	Audio.warm(if later then { Rules.STAGES[i].id .. "boss", later.id } else { "broadboss", "ending" })
end

-- from the title: three lines on a dark screen, then the first street
local function open()
	if not Store.settings.talk then
		begin(1, true)
		return
	end
	be("tale")
	Menus.close()
	Talk.tell(Rules.PROLOGUE, false, function()
		begin(1, true)
	end)
end

local peek = 0
function title()
	be("title")
	Stage.stop()
	Menus.close()
	Scene.title()
	Audio.muffle(false)
	Audio.air(nil)
	Audio.music("title")
	Menus.title({
		start = open,
		stage = function(i: number)
			begin(i, true)
		end,
		friends = Friends.acts.friends,
	})
end
Menus.onPeek = function(id: string)
	-- not for every one he passes on the way down the list
	peek += 1
	local mine = peek
	task.delay(0.22, function()
		if peek == mine and Menus.open() and not Stage.on() then
			Scene.street(id)
			Audio.air(id)
		end
	end)
end
Menus.onSetting = function(_: string)
	Stage.settings()
end

-- ---------------------------------------------------------------- friends
Friends.acts = {
	title = title,
	friends = function()
		be("friends")
		Friends.look()
	end,
	--- A shared fight is starting.
	begin = function(feed: Stage.Feed, i: number, fresh: boolean, again: number)
		total = if fresh then 0 else total - again
		index = i
		Talk.clear()
		Scene.close()
		Menus.close()
		Stage.begin(feed, { down = down, clear = clear })
		be("playing")
	end,
	ending = ending,
}

-- ---------------------------------------------------------------- presses
Pads.onPause = pause
Pads.onNav = function(way: string)
	if Talk.telling() then
		return
	end
	if Talk.open() and mode ~= "paused" then
		if way == "pause" and mode == "playing" then
			pause()
		else
			Talk.nav(way)
		end
		return
	end
	Menus.nav(way)
end
Pads.onPress = function()
	if Talk.telling() then
		Talk.turn()
	end
end
Pads.onDevice = function(_: string)
	Menus.device()
	Talk.device()
	if mode == "playing" then
		Pads.show(true)
	end
end
-- going off to do something else, or opening Roblox's own menu, should never cost him a fight
pcall(function()
	GuiService.MenuOpened:Connect(pause)
end)
UserInputService.WindowFocusReleased:Connect(pause)

-- ---------------------------------------------------------------- every frame
local slowT, slowN = 0, 0
local function frame(dt: number)
	dt = math.min(dt, 0.25)
	if Stage.on() then
		Stage.frame(dt)
	elseif Scene.on() then
		Scene.frame(dt)
	end
	if mode ~= "paused" and mode ~= "down" and mode ~= "results" then
		Talk.update(dt)
	end
	-- if this device cannot keep up, it gets fewer lamps and plainer people rather than a slow fight
	if mode == "playing" and not view.low then
		slowT += dt
		slowN += 1
		if slowT > 5 then
			if slowN / slowT < 36 then
				view:ease(true)
			end
			slowT, slowN = 0, 0
		end
	end
end
RunService:BindToRenderStep("Broad Street", Enum.RenderPriority.Camera.Value, frame)

-- ---------------------------------------------------------------- go
Store.load()
Stage.settings()
title()
local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
local loading = gui:FindFirstChild("Loading")
if loading then
	loading:Destroy()
end
Audio.warm()
Audio.warm({ "title", "park", "parkboss" })

-- for the tests, which play the game from outside. There is none of this in the real thing
if RunService:IsStudio() then
	_G.Broad = {
		begin = begin, title = title, pause = pause, stage = Stage, view = view, store = Store, menus = Menus, talk = Talk, scene = Scene, pads = Pads, friends = Friends, words = Words, hud = Hud, ending = ending,
		tally = function(w: any)
			score(w, tally(w))
		end,
		mode = function(): string
			return mode
		end,
	}
end
