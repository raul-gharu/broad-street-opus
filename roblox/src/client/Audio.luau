--!strict
--[[
	Plays everything in Sounds.luau. A sound comes from where it happened on the street, so a blow on the left is heard on
	the left, and the music steps back for a moment when something big lands.
]]
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Sounds = require(script.Parent.Sounds)

local Audio = {}

export type Options = { gain: number?, rate: number?, vary: number?, delay: number?, at: Vector3? }

local function group(name: string): SoundGroup
	local g = Instance.new("SoundGroup")
	g.Name = name
	g.Parent = SoundService
	return g
end
local musicGroup = group("Music")
local effects = group("Effects")
local filter = Instance.new("EqualizerSoundEffect")
filter.Enabled = false
filter.LowGain = 2
filter.MidGain = -8
filter.HighGain = -34
filter.Parent = musicGroup

-- a part far below the street that holds the sounds, each on its own hook so that it can be moved
local stand = Instance.new("Part")
stand.Name = "Speaker"
stand.Anchored = true
stand.CanCollide = false
stand.CanQuery = false
stand.CanTouch = false
stand.Transparency = 1
stand.Size = Vector3.one
stand.Parent = workspace

type Voice = { hook: Attachment, sound: Sound, ends: number }
local voices: { [string]: { Voice } } = {}
local last: { [string]: number } = {} -- which recording was used last, so that it is not used twice running
local MOST = 3 -- of any one recording at once

local set = { music = 0.7, sfx = 0.85, mute = false }
local ducked = 0
local function level()
	effects.Volume = if set.mute then 0 else set.sfx * 1.1
	musicGroup.Volume = if set.mute then 0 else set.music * 1.5 * (1 - ducked)
end
function Audio.set(music: number, sfx: number, mute: boolean)
	set.music, set.sfx, set.mute = music, sfx, mute
	level()
end

local function voice(take: Sounds.Take, key: string): Voice
	local list = voices[key]
	if not list then
		list = {}
		voices[key] = list
	end
	local now = os.clock()
	local oldest: Voice? = nil
	for _, v in list do
		if v.ends <= now then
			return v
		end
		if not oldest or v.ends < (oldest :: Voice).ends then
			oldest = v
		end
	end
	if #list >= MOST then
		return oldest :: Voice
	end
	local hook = Instance.new("Attachment")
	hook.Parent = stand
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. take.id
	s.SoundGroup = effects
	-- as loud at the far end of the street as it is here: only the side it comes from changes
	s.RollOffMode = Enum.RollOffMode.Inverse
	s.RollOffMinDistance = 90
	s.RollOffMaxDistance = 400
	s.Parent = hook
	local v = { hook = hook, sound = s, ends = 0 }
	table.insert(list, v)
	return v
end

local where: () -> Vector3 = function()
	return Vector3.zero
end
--- Where a sound with no place of its own should come from.
function Audio.listen(f: () -> Vector3)
	where = f
end

function Audio.play(name: string, o: Options?)
	local cue = Sounds.cues[name]
	if not cue or set.mute or set.sfx <= 0 then
		return
	end
	local opt: Options = o or {}
	if opt.delay and opt.delay > 0.01 then
		local later = table.clone(opt)
		later.delay = nil
		task.delay(opt.delay, Audio.play, name, later)
		return
	end
	local n = math.random(1, #cue.takes)
	if n == last[name] and #cue.takes > 1 then
		n = n % #cue.takes + 1
	end
	last[name] = n
	local take = cue.takes[n]
	local v = voice(take, name .. n)
	local s = v.sound
	local vary = opt.vary or 0.05
	local rate = (cue.rate or 1) * (opt.rate or 1) * (1 + (math.random() * 2 - 1) * vary)
	v.hook.WorldPosition = opt.at or where()
	s.PlaybackSpeed = rate
	s.Volume = take.vol * (opt.gain or 1)
	s.TimePosition = take.at
	s:Play()
	-- starting a sound can put it back at its beginning, and some of these begin with silence
	if take.at > 0 then
		s.TimePosition = take.at
	end
	local cut = cue.cut
	local length = if cut then cut / rate elseif s.TimeLength > 0 then (s.TimeLength - take.at) / rate else 1.5
	v.ends = os.clock() + math.min(length, 6)
	if cut then
		local mine = v.ends
		task.delay(cut / rate, function()
			if v.ends == mine then
				s:Stop()
			end
		end)
	end
end

-- ---------------------------------------------------------------- music, and the sound of the street behind it
local decks: { [string]: Sound } = {}
local playing: { [string]: string? } = {}
local function deck(slot: string, name: string?, list: { [string]: Sounds.Take }, fade: number)
	if playing[slot] == name then
		return
	end
	local was = decks[slot]
	playing[slot] = name
	if was then
		decks[slot] = nil :: any
		TweenService:Create(was, TweenInfo.new(fade), { Volume = 0 }):Play()
		task.delay(fade + 0.1, function()
			was:Destroy()
		end)
	end
	local take = if name then list[name] else nil
	if not take then
		return
	end
	local s = Instance.new("Sound")
	s.Name = name :: string
	s.SoundId = "rbxassetid://" .. take.id
	s.Looped = true
	s.Volume = 0
	s.SoundGroup = musicGroup
	s.Parent = SoundService
	s.TimePosition = take.at
	s:Play()
	decks[slot] = s
	TweenService:Create(s, TweenInfo.new(fade * 0.8), { Volume = take.vol }):Play()
end
function Audio.music(name: string?)
	deck("music", name, Sounds.tracks, 1.1)
end
--- Rain, traffic, wind: whatever this street sounds like when nobody is talking.
function Audio.air(name: string?)
	deck("air", name, Sounds.air, 1.6)
end

--- As if heard from the far end of the street.
function Audio.muffle(on: boolean)
	filter.Enabled = on
end
local ducks = 0
--- Turn the music down by this much, for this long.
function Audio.duck(amount: number, seconds: number)
	ducks += 1
	local mine = ducks
	ducked = amount
	level()
	task.delay(seconds, function()
		for i = 1, 8 do
			if ducks ~= mine then
				return
			end
			ducked = amount * (1 - i / 8)
			level()
			task.wait(0.03)
		end
	end)
end

--- Fetch sounds before they are wanted.
function Audio.warm(names: { string }?)
	local list = {}
	local function want(take: Sounds.Take)
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. take.id
		table.insert(list, s)
	end
	if names then
		for _, n in names do
			if Sounds.tracks[n] then
				want(Sounds.tracks[n])
			end
			if Sounds.air[n] then
				want(Sounds.air[n])
			end
		end
	else
		for _, cue in Sounds.cues do
			for _, take in cue.takes do
				want(take)
			end
		end
	end
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(list)
		end)
		for _, s in list do
			s:Destroy()
		end
	end)
end

level()
return Audio
