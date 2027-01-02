--!strict
-- What is remembered about a player, and how to trust something that has been stored or sent.
local Record = {}

export type Best = { score: number, grade: string, seconds: number }
export type Settings = { music: number, sfx: number, mute: boolean, reduceShake: boolean, reduceFlash: boolean, touch: string, talk: boolean, difficulty: string }
export type Data = { v: number, settings: Settings, best: { [string]: Best }, learned: boolean, trammed: boolean, finished: boolean }

local STAGES = { "park", "bullring", "digbeth", "erdington", "ladypool", "broad" }
local GRADES = { "D", "C", "B", "A", "S" }
local LEVELS = { "easy", "normal", "hard" }
local TOUCH = { "auto", "on", "off" }

function Record.fresh(): Data
	return {
		v = 1,
		settings = { music = 0.7, sfx = 0.85, mute = false, reduceShake = false, reduceFlash = false, touch = "auto", talk = true, difficulty = "normal" },
		best = {},
		learned = false,
		trammed = false,
		finished = false,
	}
end

local function num(v: any, lo: number, hi: number, default: number): number
	-- a number that is not equal to itself is not a number
	return if type(v) == "number" and v == v then math.clamp(v, lo, hi) else default
end
local function bool(v: any, default: boolean): boolean
	return if type(v) == "boolean" then v else default
end

--- Whatever this is, return something the game can trust.
function Record.read(raw: any): Data
	local out = Record.fresh()
	if type(raw) ~= "table" or raw.v ~= 1 then
		return out
	end
	local s = if type(raw.settings) == "table" then raw.settings else {}
	local d = out.settings
	d.music = num(s.music, 0, 1, d.music)
	d.sfx = num(s.sfx, 0, 1, d.sfx)
	d.mute = bool(s.mute, d.mute)
	d.reduceShake = bool(s.reduceShake, d.reduceShake)
	d.reduceFlash = bool(s.reduceFlash, d.reduceFlash)
	d.talk = bool(s.talk, d.talk)
	if table.find(TOUCH, s.touch) then
		d.touch = s.touch
	end
	if table.find(LEVELS, s.difficulty) then
		d.difficulty = s.difficulty
	end
	local best = if type(raw.best) == "table" then raw.best else {}
	for _, id in STAGES do
		local b = best[id]
		if type(b) == "table" and type(b.score) == "number" and table.find(GRADES, b.grade) then
			out.best[id] = { score = math.floor(num(b.score, 0, 1e8, 0)), grade = b.grade, seconds = num(b.seconds, 0, 1e6, 0) }
		end
	end
	out.learned = bool(raw.learned, false)
	out.trammed = bool(raw.trammed, false)
	out.finished = bool(raw.finished, false)
	return out
end

--- Keeps the better grade and the better score separately, so a careful run never hides a quick one.
function Record.better(old: Best?, now: Best): Best
	if not old then
		return now
	end
	return {
		score = math.max(old.score, now.score),
		grade = if (table.find(GRADES, now.grade) or 0) > (table.find(GRADES, old.grade) or 0) then now.grade else old.grade,
		seconds = math.min(old.seconds, now.seconds),
	}
end

return Record
