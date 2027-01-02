--!strict
-- Every sound in the game. Written by tools/sounds.py, so change that and run it again rather than editing this.
-- Effects are by Pro Sound Effects and music is by APM, both licensed by Roblox for any game to use.

export type Take = { id: number, at: number, vol: number }
export type Cue = { takes: { Take }, rate: number?, cut: number? }

local cues: { [string]: Cue } = {
	punch = {
		takes = {
			{ id = 9117969687, at = 0.017, vol = 0.517 }, -- Punch Kit Beefy Hit 2
			{ id = 9117969990, at = 0.012, vol = 0.408 }, -- Punch Kit Beefy Hit 6
			{ id = 9117970227, at = 0.013, vol = 0.439 }, -- Punch Kit Beefy Hit 8
			{ id = 9117969584, at = 0.025, vol = 0.532 }, -- Punch Kit Beefy Hit 1
		},
	},
	kick = {
		takes = {
			{ id = 9117969717, at = 0.050, vol = 0.499 }, -- Punch Kit Beefy Hit 3
			{ id = 9117969892, at = 0.050, vol = 0.49 }, -- Punch Kit Beefy Hit 5
		},
		rate = 0.84,
	},
	elbow = {
		takes = {
			{ id = 9117969878, at = 0.028, vol = 0.434 }, -- Punch Kit Beefy Hit 4
			{ id = 9117970193, at = 0.016, vol = 0.374 }, -- Punch Kit Beefy Hit 7
		},
		rate = 1.08,
	},
	knee = {
		takes = {
			{ id = 9113524237, at = 0.025, vol = 1.052 }, -- Body Impact 2
			{ id = 9113524447, at = 0.153, vol = 0.789 }, -- Body Impact 3
		},
	},
	bat = {
		takes = {
			{ id = 9120888980, at = 0.000, vol = 1.181 }, -- Wood Hits Board Impacts On Fence Post 7
		},
		rate = 0.9,
	},
	baton = {
		takes = {
			{ id = 9113516204, at = 0.022, vol = 2.042 }, -- Body Hit Some Narrow End Hits 14
			{ id = 9120886741, at = 0.000, vol = 1.636 }, -- Wood Hit Hit Piano Bench Hard Soft 1
		},
	},
	slam = {
		takes = {
			{ id = 9113535048, at = 0.005, vol = 1.192 }, -- Body Slam 2
		},
		rate = 0.9,
	},
	whip = {
		takes = {
			{ id = 9117970193, at = 0.016, vol = 0.42 }, -- Punch Kit Beefy Hit 7
		},
		rate = 1.2,
	},
	blade = {
		takes = {
			{ id = 9113449585, at = 0.000, vol = 1.301 }, -- Blade Hits Metal Rod On Knife Impacts 10
			{ id = 9126013382, at = 0.091, vol = 1.406 }, -- Swish Med High End Sharp Swords Fast Punches
		},
	},
	body = {
		takes = {
			{ id = 9113535176, at = 0.003, vol = 1.06 }, -- Body Slam Low End Thump 1
		},
		cut = 0.5,
	},
	crit = {
		takes = {
			{ id = 9113963111, at = 0.318, vol = 1.525 }, -- Cracky Punch 10
			{ id = 9117971636, at = 0.187, vol = 1.669 }, -- Punch Some Crack And Thud 2
		},
		cut = 0.7,
	},
	ko = {
		takes = {
			{ id = 9114036511, at = 0.152, vol = 0.715 }, -- Deep Impacts 7
		},
	},
	hurt = {
		takes = {
			{ id = 9116451739, at = 0.105, vol = 1.114 }, -- Male Grunts Two Men Fighting With Spear 3
			{ id = 9125651373, at = 0.031, vol = 0.711 }, -- Male Scream Short Yelling Bursts Death Cries
		},
	},
	block = {
		takes = {
			{ id = 9113820124, at = 0.044, vol = 1.089 }, -- Cloth Flap 20
			{ id = 9113534863, at = 0.009, vol = 0.932 }, -- Body Pats Cloth Hits 34
		},
		cut = 0.3,
	},
	clank = {
		takes = {
			{ id = 9119072660, at = 0.000, vol = 0.47 }, -- Shield Clang As Hit Metal Sword Hubcap 1
			{ id = 9116224192, at = 0.000, vol = 1.783 }, -- Large Metal Triangle Single Ringing Hits 8
		},
		cut = 0.8,
	},
	guardbreak = {
		takes = {
			{ id = 9119915230, at = 0.000, vol = 1.011 }, -- Tank Impact 1
		},
	},
	whoosh = {
		takes = {
			{ id = 9126013382, at = 0.064, vol = 0.995 }, -- Swish Med High End Sharp Swords Fast Punches
			{ id = 9126013644, at = 0.088, vol = 1.254 }, -- Swish Med High End Sharp Swords Fast Punches
		},
		cut = 0.35,
	},
	whooshbig = {
		takes = {
			{ id = 9120728815, at = 0.077, vol = 0.756 }, -- Whoosh Heavy Punches 1
			{ id = 9120728883, at = 0.083, vol = 0.715 }, -- Whoosh Heavy Punches 2
			{ id = 9120729007, at = 0.064, vol = 0.923 }, -- Whoosh Heavy Punches 3
		},
	},
	dash = {
		takes = {
			{ id = 9126229255, at = 0.057, vol = 0.379 }, -- Whoosh By Fast Airy Swooshing Whipping Thuds
		},
		cut = 0.6,
	},
	jump = {
		takes = {
			{ id = 9120704978, at = 0.011, vol = 1.401 }, -- Whooshes Fast Wipes Quick Airy Slices 3
		},
	},
	pull = {
		takes = {
			{ id = 9113080265, at = 0.476, vol = 1.208 }, -- Airy Pass By Fast Breathing Rush Of Air 5
		},
	},
	tell = {
		takes = {
			{ id = 9126041608, at = 0.016, vol = 0.566 }, -- Switch Tones Tone Cluster Bursts Thuddy Atta
		},
		rate = 1.25,
	},
	tellbig = {
		takes = {
			{ id = 9119834423, at = 0.000, vol = 1.482 }, -- Synth Sparkle Tone High Pitch Tone Burst 7
		},
		rate = 0.9,
	},
	aim = {
		takes = {
			{ id = 9113399926, at = 0.001, vol = 1.744 }, -- Beeps Simple Multiple Variations 5
		},
	},
	glint = {
		takes = {
			{ id = 9125644410, at = 0.263, vol = 3.147 }, -- Magic Twirling Small High Pitch Spinning Chi
		},
		rate = 1.2,
	},
	land = {
		takes = {
			{ id = 9114523358, at = 0.000, vol = 2.821 }, -- Foot Stomp 4
			{ id = 9114523345, at = 0.000, vol = 3.407 }, -- Foot Stomp 3
		},
	},
	fall = {
		takes = {
			{ id = 9113480915, at = 0.078, vol = 1.354 }, -- Body Fall Thud 2
			{ id = 9113481839, at = 0.104, vol = 2.053 }, -- Body Fall Wood 2
		},
	},
	stomp = {
		takes = {
			{ id = 9125404769, at = 0.008, vol = 0.568 }, -- Boomy Footsteps Giant Thumpy Dinosaur Footst
		},
		cut = 0.55,
	},
	grab = {
		takes = {
			{ id = 9113482967, at = 0.000, vol = 1.245 }, -- Body Grabs 8
		},
		cut = 0.3,
	},
	charge = {
		takes = {
			{ id = 9126229409, at = 0.123, vol = 0.476 }, -- Whoosh By Fast Airy Swooshing Whipping Thuds
		},
		rate = 0.75,
	},
	quake = {
		takes = {
			{ id = 9125484709, at = 0.032, vol = 0.669 }, -- Deep Hits Big Reverberant Booms Rumbling Tai
		},
		cut = 2.2,
	},
	crash = {
		takes = {
			{ id = 9116546594, at = 0.258, vol = 0.867 }, -- Metal Crash 5
		},
		cut = 2.4,
	},
	crack = {
		takes = {
			{ id = 9125869504, at = 0.000, vol = 2.238 }, -- Rock Cracks Rock Hitting Rock Impact Debris
			{ id = 9125869495, at = 0.000, vol = 2.152 }, -- Rock Cracks Rock Hitting Rock Impact Debris
		},
	},
	shot = {
		takes = {
			{ id = 9117402631, at = 0.000, vol = 1.912 }, -- Pistol Single Shots 5
		},
		cut = 0.9,
	},
	shotfoe = {
		takes = {
			{ id = 9117396996, at = 0.030, vol = 1.2 }, -- Pistol Single Shots 1
		},
		cut = 0.8,
	},
	casing = {
		takes = {
			{ id = 9113105142, at = 0.000, vol = 2.194 }, -- Ammo Rounds Drop 2
			{ id = 9113105344, at = 0.000, vol = 2.377 }, -- Ammo Rounds Drop 3
		},
	},
	dry = {
		takes = {
			{ id = 9112910701, at = 0.000, vol = 2.037 }, -- 12 Gauge Shotgun 1
		},
	},
	cock = {
		takes = {
			{ id = 9117396156, at = 0.037, vol = 2.666 }, -- Pistol Clip 2
		},
	},
	mag = {
		takes = {
			{ id = 9113104176, at = 0.023, vol = 0.884 }, -- Ammo Magazine 1
		},
	},
	woodhit = {
		takes = {
			{ id = 9120886741, at = 0.000, vol = 1.3 }, -- Wood Hit Hit Piano Bench Hard Soft 1
		},
	},
	woodbreak = {
		takes = {
			{ id = 9126242477, at = 0.184, vol = 0.706 }, -- Wood Crate Smash Crunching Cracking Splinter
			{ id = 9126242455, at = 0.291, vol = 1.078 }, -- Wood Crate Smash Crunching Cracking Splinter
		},
	},
	metalhit = {
		takes = {
			{ id = 9116524438, at = 0.000, vol = 0.46 }, -- Metal Box Hits Bumps Second Has Clang 2
		},
		cut = 0.7,
	},
	metalbreak = {
		takes = {
			{ id = 9116546067, at = 0.000, vol = 0.735 }, -- Metal Container 1
		},
	},
	plastichit = {
		takes = {
			{ id = 9113720101, at = 0.006, vol = 0.801 }, -- Cardboard Box 8
		},
	},
	plasticbreak = {
		takes = {
			{ id = 9117447963, at = 0.175, vol = 0.855 }, -- Plastic Break Impact Plastic Window Thud 2
		},
	},
	tile = {
		takes = {
			{ id = 9119189704, at = 0.000, vol = 1.008 }, -- Slate Roof 4
			{ id = 9114593452, at = 0.000, vol = 3.2 }, -- Glass Breaks 20
		},
		cut = 1.0,
	},
	bolt = {
		takes = {
			{ id = 9126069487, at = 0.282, vol = 2.43 }, -- Synth Lightning Crack Sharp Some Rolling Tai
		},
		cut = 3.0,
	},
	thunder = {
		takes = {
			{ id = 9120021818, at = 0.038, vol = 0.595 }, -- Thunder Sharp Striking Rumbling Crackling 1
		},
	},
	trambell = {
		takes = {
			{ id = 9125485591, at = 0.191, vol = 1.338 }, -- Desk Bell Counter Service Single Ringing Din
		},
		rate = 0.8,
	},
	trampass = {
		takes = {
			{ id = 9126230781, at = 1.223, vol = 1.317 }, -- Whoosh Bys Air Mass Pass Bys Vehicle Passing
		},
		rate = 0.8,
	},
	eat = {
		takes = {
			{ id = 9113660664, at = 0.075, vol = 1.062 }, -- Cactus Crunches 1
		},
	},
	cash = {
		takes = {
			{ id = 9113849731, at = 0.000, vol = 1.757 }, -- Coin Throws 2
		},
		cut = 0.9,
	},
	surge = {
		takes = {
			{ id = 9120769331, at = 0.233, vol = 0.516 }, -- Wind Whoosh Sonic Boom Low End Impact 1
		},
		cut = 2.4,
	},
	focusend = {
		takes = {
			{ id = 9119228137, at = 0.042, vol = 2.343 }, -- Slow Whoosh Beefy Airy Pass By 6
		},
		rate = 0.7,
	},
	ready = {
		takes = {
			{ id = 9126073001, at = 0.102, vol = 2.094 }, -- Synth Sparkle Tone High Pitch Bell Tone Ding
		},
	},
	tier = {
		takes = {
			{ id = 9113827650, at = 0.000, vol = 1.674 }, -- Cloth Rip Linen 11
		},
	},
	rank = {
		takes = {
			{ id = 9126116299, at = 0.000, vol = 0.724 }, -- Tone Clusters Bursts Of High Pitch Beeps Ui
		},
	},
	perfect = {
		takes = {
			{ id = 9116224196, at = 0.000, vol = 1.921 }, -- Large Metal Triangle Single Ringing Hits 9
		},
		rate = 1.2,
		cut = 1.2,
	},
	go = {
		takes = {
			{ id = 9116224192, at = 0.000, vol = 1.125 }, -- Large Metal Triangle Single Ringing Hits 8
		},
		rate = 0.9,
		cut = 1.2,
	},
	down = {
		takes = {
			{ id = 9125484743, at = 0.033, vol = 0.532 }, -- Deep Hits Big Reverberant Booms Rumbling Tai
		},
		rate = 0.8,
	},
	clear = {
		takes = {
			{ id = 9114630421, at = 0.000, vol = 1.107 }, -- Gong Hit Resonant Trail 2
		},
	},
	sting = {
		takes = {
			{ id = 9125484511, at = 0.080, vol = 0.643 }, -- Deep Hits Big Reverberant Booms Rumbling Tai
		},
	},
	roar = {
		takes = {
			{ id = 9114628620, at = 0.046, vol = 1.324 }, -- Goliath Vocal Deep Growling Voice 21
		},
		rate = 1.15,
	},
	rasp = {
		takes = {
			{ id = 9125905515, at = 0.000, vol = 3.605 }, -- Scream Pass Bys Individuals Running Yelling
			{ id = 9125905538, at = 0.000, vol = 2.066 }, -- Scream Pass Bys Individuals Running Yelling
		},
		cut = 1.3,
	},
	laugh = {
		takes = {
			{ id = 9116239118, at = 0.112, vol = 0.801 }, -- Laugh Evil Male Various Versions 1
		},
		cut = 2.2,
	},
	powerdown = {
		takes = {
			{ id = 9125925576, at = 0.078, vol = 1.104 }, -- Servo Shut Off Giant Machine Mechanical Quic
		},
		rate = 0.8,
	},
	powerup = {
		takes = {
			{ id = 9119727134, at = 0.043, vol = 1.478 }, -- Switch Impact On Flip Up Large Metal 2
		},
		rate = 0.8,
	},
	unsheathe = {
		takes = {
			{ id = 9119751240, at = 0.374, vol = 2.448 }, -- Sword Whip 302
		},
		cut = 1.0,
	},
	move = {
		takes = {
			{ id = 9119717523, at = 0.001, vol = 1.723 }, -- Switch Click On Or Off Toggle Button 2
		},
	},
	ok = {
		takes = {
			{ id = 9126116299, at = 0.000, vol = 0.812 }, -- Tone Clusters Bursts Of High Pitch Beeps Ui
		},
		rate = 0.8,
	},
	swish = {
		takes = {
			{ id = 9120705181, at = 0.031, vol = 1.325 }, -- Whooshes Fast Wipes Quick Airy Slices 5
		},
	},
	blip = {
		takes = {
			{ id = 9113400139, at = 0.000, vol = 1.15 }, -- Beeps Simple Multiple Variations 8
		},
		cut = 0.08,
	},
	buzz = {
		takes = {
			{ id = 9113397572, at = 0.092, vol = 0.885 }, -- Beeps Light Shimmering 8
		},
		cut = 0.8,
	},
}

local tracks: { [string]: Take } = {
	title = { id = 1838873484, at = 0.245, vol = 0.272 }, -- Dark Story, 136 s
	park = { id = 1847401133, at = 0.119, vol = 0.233 }, -- Conflict A, 127 s
	parkboss = { id = 1837113614, at = 0.031, vol = 0.231 }, -- Space, 160 s
	bullring = { id = 9041936543, at = 0.000, vol = 0.38 }, -- Hella Wavy (b), 129 s
	bullringboss = { id = 1847862253, at = 0.145, vol = 0.293 }, -- Time For Grime B, 105 s
	digbeth = { id = 1837680348, at = 0.000, vol = 0.253 }, -- Dark Energy, 184 s
	digbethboss = { id = 1841236028, at = 0.009, vol = 0.291 }, -- Big Scary Monster, 184 s
	erdington = { id = 9042159897, at = 0.100, vol = 0.429 }, -- Cyber Heist (a), 141 s
	erdingtonboss = { id = 1837865409, at = 0.005, vol = 0.371 }, -- Paving the Road to Hell, 148 s
	ladypool = { id = 9047601010, at = 0.217, vol = 0.35 }, -- Bombay To Birmingham - Underscore, 122 s
	ladypoolboss = { id = 9047601655, at = 0.352, vol = 0.344 }, -- Golden Star - Underscore, 155 s
	broad = { id = 9041936757, at = 0.000, vol = 0.347 }, -- Respect Me (b), 153 s
	broadboss = { id = 1839689100, at = 0.546, vol = 0.346 }, -- The Big Battle, 132 s
	ending = { id = 1838652471, at = 0.123, vol = 0.381 }, -- Leave For A New Life (Strings Only), 102 s
}

local air: { [string]: Take } = {
	park = { id = 9116969962, at = 0, vol = 1.465 }, -- Morning Birds 3, 46 s
	bullring = { id = 9112905863, at = 0, vol = 1.149 }, -- Wet Traffic 1, 46 s
	digbeth = { id = 9112759731, at = 0, vol = 0.341 }, -- City Night Ambience 3, 62 s
	erdington = { id = 9113286969, at = 0, vol = 2.206 }, -- Barstow Wind Light Blustery Low Howl 2, 37 s
	ladypool = { id = 9112906151, at = 0, vol = 0.779 }, -- Wet Traffic 2, 56 s
	broad = { id = 9112853070, at = 0, vol = 0.662 }, -- Rain Distant Traffic 1, 46 s
}

return { cues = cues, tracks = tracks, air = air }
