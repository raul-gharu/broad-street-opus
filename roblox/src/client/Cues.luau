--!strict
-- Which sound each thing that happens in the game makes.
local Audio = require(script.Parent.Audio)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules: any = (require :: any)(ReplicatedStorage.Rules.Main)

-- how low each of them growls. The Alderman does not raise his voice: the lights go out instead.
local ROAR: { [string]: number } = { anvil = 0.85, magpie = 1.3, sable = 1.15, gauntlet = 0.78, tempest = 1.08 }
local BIG = { thug = true, magpie = true, gauntlet = true, alderman = true } :: { [string]: boolean }

local play, duck = Audio.play, Audio.duck

local on: { [string]: (e: any, w: any, at: Vector3?) -> () } = {}

function on.hit(e, _, at)
	local heavy = e.weight ~= "light"
	play(e.sfx, { at = at, gain = if heavy then 1 else 0.8, vary = 0.07 })
	if heavy then
		play("body", { at = at, gain = 0.7, vary = 0.1 })
	end
	if e.crit then
		play("crit", { at = at, gain = 0.85 })
	end
	if e.ko then
		play("ko", { at = at, gain = if e.boss then 1 else 0.8, vary = 0.06 })
		duck(if e.boss then 0.8 else 0.35, if e.boss then 0.9 else 0.12)
	end
	if e.onHero then
		play("hurt", { at = at, gain = 0.8 })
	end
end
function on.block(e, w, at)
	-- a guard made of plate steel rings differently from a pair of forearms
	play(if w.boss and w.boss.kind == "gauntlet" and e.id == w.boss.id then "clank" else "block", { at = at })
end
function on.guard(_, _, at)
	play("guardbreak", { at = at, vary = 0 })
	duck(0.5, 0.3)
end
function on.swing(e)
	if BIG[e.kind] then
		play("whooshbig", { gain = 0.34, vary = 0.1, delay = 0.2 })
	else
		play(if e.heavy then "whooshbig" else "whoosh", { gain = if e.hero then 0.4 else 0.22, vary = 0.14, delay = if e.hero then 0.02 else 0.18 })
	end
end
function on.tell(e, _, at)
	play(if e.heavy then "tellbig" else "tell", { at = at, gain = if e.heavy then 0.6 else 0.3 })
end
function on.jump(e, _, at)
	play("jump", { at = at, gain = if e.heavy then 0.9 else 0.5, rate = if e.heavy then 0.7 else 1 })
end
function on.land(_, _, at)
	play("land", { at = at, gain = 0.5 })
end
function on.dash(e, _, at)
	play("dash", { at = at, gain = 0.6, rate = if e.heavy then 1.25 else 1 })
end
function on.bodyfall(e, _, at)
	play("fall", { at = at, gain = if e.heavy then 0.9 else 0.5, vary = 0.1 })
end
function on.step(_, _, at)
	play("stomp", { at = at, gain = 0.55, vary = 0.1 })
end
function on.perfect()
	play("perfect", { gain = 0.9, vary = 0 })
	duck(0.5, 0.25)
end
function on.clinch(_, _, at)
	play("grab", { at = at, gain = 0.7 })
end
on["throw"] = function(_, _, at)
	play("whooshbig", { at = at, gain = 0.6, rate = 0.85 })
end
function on.shot(e, _, at)
	play(if e.hero then "shot" else "shotfoe", { at = at, gain = if e.hero then 0.9 else 0.75, vary = 0.04 })
	if e.hero then
		play("casing", { at = at, gain = 0.34, vary = 0.12, delay = 0.34 })
	end
end
function on.aim(_, _, at)
	play("aim", { at = at, gain = 0.5, vary = 0 })
end
function on.toss(_, _, at)
	play("whoosh", { at = at, gain = 0.6, rate = 0.8 })
end
on["empty"] = function()
	play("dry", { gain = 0.7 })
end
function on.prop(e, _, at)
	local s = Rules.PROPS[e.kind].stuff
	local m = if s == "metal" then "metal" elseif s == "wood" then "wood" else "plastic"
	play(m .. (if e.broke then "break" else "hit"), { at = at, gain = if e.broke then 0.9 else 0.6, vary = 0.09 })
end
function on.pickup(e)
	play(if e.kind == "gun" then "cock" elseif e.kind == "ammo" then "mag" elseif e.kind == "pie" or e.kind == "cob" then "eat" else "cash", { gain = 0.8, vary = 0 })
end
function on.focus(e)
	play(if e.on then "surge" else "focusend", { gain = if e.on then 1 else 0.6, vary = 0 })
	if e.on then
		duck(0.55, 0.35)
	end
end
function on.focusready()
	play("ready", { gain = 0.7, vary = 0 })
end
function on.tier(e)
	if e.tier > 0 then
		play("tier", { gain = 0.7, vary = 0 })
	end
end
function on.rank(e)
	if e.rank >= 2 then
		play("rank", { gain = 0.5, vary = 0, rate = 0.84 + e.rank * 0.12 })
	end
end
function on.go()
	play("go", { gain = 0.8, vary = 0 })
end
function on.bossintro()
	play("sting", { gain = 0.95, vary = 0 })
end
function on.bossphase(e)
	if ROAR[e.kind] then
		play("roar", { vary = 0, rate = ROAR[e.kind] })
	end
	duck(0.6, 0.6)
end
function on.power(e)
	play(if e.on then "powerup" else "powerdown", { vary = 0 })
	duck(0.7, if e.on then 0.3 else 0.9)
end
function on.draw(_, _, at)
	play("unsheathe", { at = at, gain = 0.95, vary = 0 })
end
function on.crack(_, _, at)
	play("crack", { at = at, gain = 0.5, vary = 0.14 })
end
function on.tile(_, _, at)
	play("tile", { at = at, gain = 0.75, vary = 0.12 })
end
function on.bolt(_, _, at)
	play("bolt", { at = at, gain = 0.95, vary = 0.06 })
	duck(0.45, 0.2)
end
function on.tram(e)
	if e.stage == "bell" then
		play("trambell", { gain = 0.8, vary = 0 })
	else
		play("trampass", { gain = 0.9, vary = 0.02 })
	end
end
function on.seize(e, _, at)
	if e.on then
		play("grab", { at = at, gain = 0.9 })
		play("clank", { at = at, gain = 0.5, rate = 0.8 })
	end
end
function on.pull(_, _, at)
	play("pull", { at = at, gain = 0.5, vary = 0.12 })
end
function on.scream(_, _, at)
	play("rasp", { at = at, gain = 0.95, vary = 0.14 })
end
function on.charge(_, _, at)
	play("charge", { at = at, gain = 0.8 })
end
function on.slam(_, _, at)
	play("quake", { at = at })
end
function on.crash(_, _, at)
	play("crash", { at = at, gain = 0.9 })
end
function on.counter(e, _, at)
	if e.on then
		play("glint", { at = at, gain = 0.8, vary = 0 })
	end
end
function on.herodown()
	play("down", { gain = 0.9, vary = 0 })
end
function on.revive()
	play("surge", { gain = 0.7, vary = 0, rate = 1.1 })
end
function on.clear()
	play("clear", { gain = 0.95, vary = 0 })
end

--- `at` is where it happened, if it happened anywhere in particular.
return function(e: any, w: any, at: Vector3?)
	local f = on[e.e]
	if f then
		f(e, w, at)
	end
end
