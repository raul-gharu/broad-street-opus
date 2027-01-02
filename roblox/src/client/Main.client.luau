--!strict
--[[
	Starts everything and decides what is on the screen: the title, a fight, a menu over a fight, or the end. It is the
	browser version's src/main.ts, done Roblox's way. Nobody has a Roblox character here and there is no world to walk
	about in: Ellis is the character, and the whole game is a flat picture.
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
-- the pictures are part of the place, and have to have arrived before any of them can be shown
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Words = require(Shared.Words)
local Show = script.Parent:WaitForChild("Show")
local Art = require(Show.Art)
local Detail = require(Show.view_detail)
local Phaser: any = ((require :: any)(Show.phaser)).default
local Scenes: any = (require :: any)(Show:WaitForChild("Show"))
local Audio = require(script.Parent.Audio)
local Letters = require(script.Parent.Letters)
local Menus = require(script.Parent.Menus)
local Pads = require(script.Parent.Pads)
local Screen = require(script.Parent.Screen)
local Store = require(script.Parent.Store)
local Talk = require(script.Parent.Talk)
local Ui = require(script.Parent.Ui)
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

type Mode = "boot" | "loading" | "title" | "tale" | "playing" | "paused" | "down" | "after" | "results" | "ending" | "friends"
local mode: Mode = "boot"
local index = 1
local total = 0
local turn = 0 -- goes up each time something new is asked for, so that what was being fetched before it can tell it is too late
local stage, hud = Scenes.newShow(), Scenes.newHud()
local scene = Scenes.newTitle()
local manager = Phaser.manager

local title: () -> ()
local begin: (i: number, fresh: boolean?, zone: number?, feed: any?) -> ()

-- ---------------------------------------------------------------- pictures
local loading = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Loading")
--- Get these ready. If that will take more than a moment, the loading screen goes up while it does.
local function fetch(list: { Art.Want })
	if Art.missing(list) then
		loading:SetAttribute("Part", 0)
		loading:SetAttribute("On", true)
		task.wait()
		Art.load(list, function(k: number)
			loading:SetAttribute("Part", k)
		end)
		task.wait()
	end
	loading:SetAttribute("On", false)
end
local SWITCH = "in Roblox Studio open Experience Settings, choose Security and turn on \"Allow Mesh / Image APIs\". Then open the game again."
local told = false
local TITLE: { Art.Want } = {
	{ key = "title", look = "title" }, { key = "logo", look = "title" }, { key = "fx" }, { key = "fx", look = "title" }, { key = "light" }, { key = "ui" }, { key = "letters" },
}
--- Everything one street will ask for, with its colours on. What matters most is first, in case the device runs short of room.
local function street(i: number, args: any, people: number): { Art.Want }
	local id = Rules.STAGES[i].id
	local list: { Art.Want } = { { key = "ui" }, { key = "light" }, { key = "fx" }, { key = "fx", look = id }, { key = "props" }, { key = "props", look = id } }
	local last: { Art.Want } = { { key = "talk_anvil" } }
	local white: { [string]: boolean } = {}
	local function person(key: string)
		table.insert(list, { key = key, look = id })
		local sheet = Art.sheetOf(key)
		if not white[sheet] then
			white[sheet] = true
			table.insert(last, { key = key, white = true })
		end
	end
	for tier = 0, 3 do
		person(`hero-{tier}`)
	end
	for _, key in stage:need(args) do
		local sheet = Art.sheetOf(key)
		if sheet == "ui" or sheet == "talk" then
			table.insert(last, { key = key })
		elseif Art.sheets[sheet].anims then
			person(key)
		else
			table.insert(list, { key = key, look = id })
		end
	end
	-- the others' first suits. What those come to look like is made while they fight
	for seat = 1, people - 1 do
		table.insert(list, { key = `hero-0@{seat}`, look = id })
	end
	return table.move(last, 1, #last, #list + 1, list)
end

-- ---------------------------------------------------------------- pause and sound
local corner = Screen.glass("Corner", 6)
local cine = false
local pause: () -> ()
local function mute()
	Store.set("mute", not Store.settings.mute)
	Menus.onSetting("mute")
	Menus.refresh()
end
local function corners()
	corner:ClearAllChildren()
	local fight = mode == "playing" or mode == "after" or mode == "tale"
	corner.Enabled = (fight and not cine and mode ~= "tale") or (mode == "title" and not Menus.modal())
	if not corner.Enabled then
		return
	end
	local u = Screen.u
	local names = if fight then { "pause", "sound" } else { "sound" }
	local thumbs = fight and Screen.mode ~= "plain"
	local size = if thumbs then 46 elseif fight then math.max(26, u * 20) else math.max(44, u * 24)
	local gap = if thumbs then 8 else u * 4
	local wide = #names * size + (#names - 1) * gap
	local x, y = Screen.x + (Screen.w - wide) / 2, Screen.y + u * 6
	if thumbs then
		x, y = Screen.vw - 10 - wide, if Screen.mode == "sides" then 10 else Screen.y + Screen.h + 16
	elseif not fight then
		x, y = Screen.x + Screen.w - u * 10 - wide, Screen.y + u * 10
	end
	corner.DisplayOrder = if fight then 6 else 13
	for i, n in names do
		local b = Ui.press(corner, x + (i - 1) * (size + gap), y, size, size)
		local s = b.Size.X.Offset
		local rim = if thumbs then Ui.rim(b, 0, 0, s, s, 3, Ui.LINE, Color3.fromHex("1d1729")) else Ui.rim(b, 0, 0, s, s, 2, Ui.LINE, Ui.INK, 0.28)
		local art = if n == "sound" and Store.settings.mute then "muted" else n
		local across = math.round(s * 0.41)
		local at = math.floor((s - across) / 2)
		local icon = Ui.icon(rim.fill, at, at, across, art, Ui.CREAM)
		local function lit(on: boolean)
			rim.paint(if on then Ui.GOLD else Ui.LINE)
			for _, q in icon:GetChildren() do
				(q :: Frame).BackgroundColor3 = if on then Ui.GOLD else Ui.CREAM
			end
		end
		b.MouseEnter:Connect(function()
			lit(UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch)
		end)
		b.MouseLeave:Connect(function()
			lit(false)
		end)
		b.Activated:Connect(function()
			if n == "pause" then
				pause()
			else
				mute()
			end
		end)
	end
end
local function be(m: Mode)
	mode = m
	corners()
end
--- The boss's entrance has the screen to itself: the small buttons step aside.
local function show(on: boolean)
	cine = on
	corners()
end
Screen.watch(corners)

-- ---------------------------------------------------------------- a fight, and the menus over it
local function halt(m: Mode)
	be(m)
	Pads.active = false
	Pads.clear()
	Pads.show(false)
	-- the others will not wait
	stage.frozen = not Friends.fighting()
end
local function carryOn()
	Menus.close()
	Pads.clear()
	Pads.active = true
	Pads.show(true)
	be("playing")
	stage.frozen = false
	Audio.muffle(stage.world.phase == "bossintro")
end
function pause()
	if mode ~= "playing" then
		return
	end
	halt("paused")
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

local function down()
	-- with friends about, the server has everybody up again in a few seconds
	if Friends.fighting() then
		hud:say("Everybody is down", 3)
		return
	end
	halt("down")
	Audio.muffle(true)
	Menus.down({
		again = function()
			stage.world:revive()
			carryOn()
		end,
		restart = function()
			begin(index)
		end,
		quit = title,
	})
end

local function ending(_: number)
	be("ending")
	Audio.muffle(false)
	Audio.air(nil)
	Audio.music("ending")
	local function close()
		Menus.ending(total, title)
	end
	if Store.settings.talk then
		Art.load({ { key = "end" } }, nil)
		Menus.close()
		Talk.tell(Rules.EPILOGUE, "end", close)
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
	Pads.active = true
	show(true)
	Talk.tier = w.tier
	Talk:meet(after, function()
		show(false)
		score(w, r)
	end)
end

function begin(i: number, fresh: boolean?, zone: number?, feed: any?)
	turn += 1
	local mine = turn
	if fresh then
		total = 0
	end
	index = i
	be("loading")
	cine = false
	Menus.close()
	Talk.clear()
	Audio.muffle(false)
	manager:stop("Title")
	manager:stop("Stage")
	manager:stop("Hud")
	Screen.fight(true)
	local id = Rules.STAGES[i].id
	local args = {
		index = i - 1, difficulty = Store.settings.difficulty, zone = zone or 0, feed = feed, talk = Talk,
		onReady = function()
			Pads.clear()
			Pads.active = true
			Pads.show(true)
			be("playing")
		end,
		onDown = down,
		onClear = function(_: any, w: any)
			clear(w)
		end,
		onMeters = function(_: any, w: any)
			Pads.state(w.armed, w.focus >= Rules.FOCUS.max and not w:focusOn())
		end,
		onCine = function(_: any, on: boolean)
			show(on)
		end,
	}
	Talk.together = feed ~= nil and #feed.names > 1
	Art.clear(id)
	fetch(street(i, args, if feed then #feed.names else 1))
	if turn ~= mine then
		return
	end
	Phaser.colours(stage, id)
	Phaser.colours(hud, nil)
	manager:start("Stage", args)
	-- the next street's music, while nobody is waiting for it
	local later = Rules.STAGES[i + 1]
	Audio.warm(if later then { id .. "boss", later.id } else { "broadboss", "ending" })
end

-- from the title: three lines on a dark screen, then the first street
local function open()
	if not Store.settings.talk then
		begin(1, true)
		return
	end
	be("tale")
	Menus.close()
	Talk.tell(Rules.PROLOGUE, nil, function()
		begin(1, true)
	end)
end

function title()
	turn += 1
	local mine = turn
	be("loading")
	cine = false
	Pads.active = false
	Pads.clear()
	Pads.show(false)
	Menus.close()
	Talk.clear()
	manager:stop("Stage")
	manager:stop("Hud")
	Screen.fight(false)
	fetch(TITLE)
	if turn ~= mine then
		return
	end
	if Art.failed then
		-- nothing to see, so nothing to play. This is for whoever can do something about it
		loading:SetAttribute("Why", `Broad Street could not draw its pictures here.\n\nIf this is your game: {SWITCH}`)
		loading:SetAttribute("On", true)
		return
	end
	Phaser.colours(scene, "title")
	manager:start("Title")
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
	be("title")
	if Art.plain and not told and Players.LocalPlayer.UserId == game.CreatorId then
		-- it can be played like this, so only its owner needs to know
		told = true
		Menus.notice("Colours are missing", `Only you can see this. To give each street its own colours, {SWITCH}`, title)
	end
end
Menus.onSetting = function(key: string)
	local s = Store.settings
	if key == "music" or key == "sfx" or key == "mute" then
		Audio.set(s.music, s.sfx, s.mute)
	end
	if key == "mute" then
		corners()
	elseif key == "touch" then
		Screen.settle()
	elseif (key == "reduceShake" or key == "reduceFlash") and manager:isActive("Stage") then
		stage:applySettings()
	end
end

-- ---------------------------------------------------------------- friends
Friends.acts = {
	title = title,
	friends = function()
		be("friends")
		Friends.look()
	end,
	--- A shared fight is starting.
	begin = function(feed: any, i: number, fresh: boolean, again: number)
		total = if fresh then 0 else total - again
		begin(i, false, 0, feed)
	end,
	ending = ending,
}

-- ---------------------------------------------------------------- presses
Pads.onPause = function()
	pause()
end
Pads.onMute = mute
Pads.onEnter = function()
	Talk.nav("ok")
end
Pads.onNav = function(way: string)
	if not Talk.telling() then
		Menus.nav(way)
		if mode == "title" then
			corners()
		end
	end
end
Pads.onPress = function()
	Talk.turn()
end
Pads.onDevice = function(_: string)
	Menus.refresh()
	Talk.refresh()
end
-- going off to do something else, or opening Roblox's own menu, should never cost him a fight
pcall(function()
	GuiService.MenuOpened:Connect(function()
		pause()
	end)
end)
UserInputService.WindowFocusReleased:Connect(function()
	pause()
end)

-- ---------------------------------------------------------------- every frame
local slowT, slowN = 0, 0
local modal = false
RunService:BindToRenderStep("Broad Street", Enum.RenderPriority.Camera.Value, function(dt: number)
	dt = math.min(dt, 0.25)
	local ms = dt * 1000
	if mode == "after" then
		Talk:pad(Pads.read())
	end
	if mode == "playing" or mode == "after" then
		Talk.update(ms)
	end
	Talk.frame(ms)
	Phaser.frame(dt)
	-- the sound button is only on the title itself
	if Menus.modal() ~= modal then
		modal = Menus.modal()
		corners()
	end
	-- if this device cannot keep up, it gets less weather and no reflections rather than a slow fight
	if mode == "playing" and not Detail.lite() then
		slowT += dt
		slowN += 1
		if slowT > 5 then
			if slowN / slowT < 36 then
				Detail.ease(true)
			end
			slowT, slowN = 0, 0
		end
	end
end)

-- ---------------------------------------------------------------- go
Store.load()
Audio.set(Store.settings.music, Store.settings.sfx, Store.settings.mute)
Screen.settle()
title()
Audio.warm()
Audio.warm({ "title", "park", "parkboss" })

-- for the tests, which play the game from outside. There is none of this in the real thing
if RunService:IsStudio() then
	_G.Broad = {
		title = title, pause = pause, stage = stage, hud = hud, scene = scene, store = Store, menus = Menus, talk = Talk, pads = Pads, friends = Friends, words = Words, ending = ending, phaser = Phaser, art = Art, screen = Screen, letters = Letters, detail = Detail,
		begin = function(i: number, fresh: boolean?, zone: number?)
			begin(i, fresh, zone)
		end,
		tally = function(w: any)
			score(w, tally(w))
		end,
		world = function(): any
			return if manager:isActive("Stage") then stage.world else nil
		end,
		mode = function(): string
			return mode
		end,
	}
end
