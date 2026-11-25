-- The game's sound palette, as data. Audio.luau plays it; nothing here does anything.
--
-- Every effect comes from Roblox's licensed libraries (Pro Sound Effects, APM Music), found with
-- AssetService:SearchAudio and kept to those official accounts. The exception is the HUSS's voice
-- (`recorded`): a take Andrew chose from a video as a TEMPORARY reference, for development and
-- testing only, whose source and licence are not established (assets/SOURCES.md). It must be
-- replaced before the game is published. Its words are measured into VoiceTakes.luau; swapping it
-- is a data change (assets/audio/voice.json). Roblox's text-to-speech, the voice before it, stays
-- here for the sound lab's comparisons only (`voices`).
--
-- A cue is one sound event made from several variants, so a sound repeated hundreds of times never
-- repeats exactly: each variant is a slice of a library recording (where the hit starts, measured
-- from the waveform, and how long to keep), with a gain that evens out their levels. Variants play
-- round-robin, never the same one twice running, with a little pitch and level drift. `gap` is the
-- least time between two plays of a cue: a burst of triggers becomes one sound, not a wall of them.
--
-- Buses are what the three volume controls in SETTINGS move: Music, Effects (the player's own
-- sounds and the interface) and Crowd (the crowd, its chant, its reactions).

local Bank = {}

-- A variant: { asset id, start (s), gain }. A cue's `length` is how much of each to play.
Bank.cues = {
	-- The ball on the floor: fourteen dribble takes ("Basketball Dribble N", Pro Sound Effects), one
	-- to three bounces each, cut on the hit. The attack is the whole sound: about 50 ms, then the ring.
	-- On the "Ball" bus: the Effects volume, and the alley's walls when you train there.
	ball = {
		bus = "Ball", volume = 0.62, length = 0.24, pitch = { 0.95, 1.05 }, level = { 0.9, 1 }, gap = 0.03, spatial = true,
		variants = {
			{ 9113336143, 0.278, 1.25 }, -- Dribble 2
			{ 9113336397, 0.318, 1.05 }, -- 3
			{ 9113336427, 0.297, 0.89 }, -- 5
			{ 9113336670, 0.315, 1.11 }, -- 6
			{ 9113336673, 0.271, 0.82 }, -- 8
			{ 9113336866, 0.248, 0.82 }, -- 9
			{ 9113336866, 1.256, 0.82 }, -- 9, second bounce
			{ 9113336886, 0.368, 0.95 }, -- 11
			{ 9113336886, 1.336, 0.95 }, -- 11, second
			{ 9113337116, 0.494, 1.0 }, -- 12
			{ 9113337138, 0.410, 1.0 }, -- 14
			{ 9113337138, 1.087, 1.0 }, -- 14, second
			{ 9113337335, 0.308, 1.25 }, -- 16
			{ 9113337337, 0.392, 0.98 }, -- 17
			{ 9113337337, 1.137, 0.98 }, -- 17, second
			{ 9113337337, 1.854, 0.98 }, -- 17, third
			{ 9113337486, 0.492, 1.18 }, -- 18
		},
	},
	-- The third beat's ball: one close, hard bounce ("Basketball 3"), under the ordinary one.
	ballBig = {
		bus = "Ball", volume = 0.5, length = 0.3, pitch = { 0.9, 0.97 }, gap = 0.08, spatial = true,
		variants = { { 9113329573, 0.008, 1.0 } },
	},
	-- Weight: the body landing into the pound ("Body Hits Thuds", Pro Sound Effects). Third beats only.
	body = {
		bus = "Effects", volume = 0.42, length = 0.22, pitch = { 0.82, 0.92 }, gap = 0.08,
		variants = {
			{ 9113518281, 0.009, 1.04 },
			{ 9113518286, 0.004, 0.74 },
			{ 9113518280, 0.002, 1.85 },
			{ 9113518397, 0.004, 1.72 },
		},
	},
	-- The breath out: the HUSS when there is no voice, a breath under it when there is.
	breath = {
		bus = "Effects", volume = 0.36, length = 0.45, pitch = { 0.94, 1.08 }, gap = 0.05,
		variants = { { 9116406610, 0, 1 } }, -- "Magic Poofs Thumpy Wheezy Exhale"
	},
	breathBig = {
		bus = "Effects", volume = 0.48, length = 0.6, pitch = { 0.86, 0.94 }, gap = 0.1,
		variants = { { 9125640290, 0, 1 } }, -- "Magic Poofs Short Breathy Bursts"
	},
	-- A beat for the build: when HUSSing is locked in, the third beat lands on a kick
	-- ("PERCUSSIVE NOISE 07-Kick 04", APM Music: four hits in one file).
	kick = {
		bus = "Effects", volume = 0.5, length = 0.2, pitch = { 0.97, 1.03 }, gap = 0.1,
		variants = {
			{ 9043367506, 0.053, 0.62 },
			{ 9043367506, 0.258, 0.62 },
			{ 9043367506, 0.501, 0.62 },
		},
	},
	-- The crowd: feet and hands in time ("Foot Stomp N", "Group Clapping Rhythmic Constant Hits N",
	-- Pro Sound Effects), and a heavier kick for when a whole crowd is HUSSing.
	stomp = {
		bus = "Crowd", volume = 0.55, length = 0.3, pitch = { 0.92, 1.04 }, gap = 0.05,
		variants = {
			{ 9114523161, 0.01, 0.76 },
			{ 9114523345, 0.004, 2.27 },
			{ 9114523358, 0.003, 1.67 },
			{ 9114523612, 0.001, 2.08 },
			{ 9114523629, 0.005, 1.32 },
		},
	},
	clap = {
		bus = "Crowd", volume = 0.5, length = 0.3, pitch = { 0.96, 1.04 }, gap = 0.05,
		variants = {
			{ 9114680863, 0.055, 0.77 },
			{ 9114678693, 0.001, 1.0 },
			{ 9114678784, 0.002, 0.77 },
			{ 9114677797, 0.001, 1.33 },
			{ 9114668934, 0.003, 1.82 },
		},
	},
	crowdKick = {
		bus = "Crowd", volume = 0.55, length = 0.25, pitch = { 0.9, 0.96 }, gap = 0.1,
		variants = {
			{ 9043367738, 0.133, 0.8 }, -- "PERCUSSIVE NOISE 12-Distorted FX Kick" (APM Music)
			{ 9043367738, 0.330, 0.8 },
			{ 9043367738, 0.534, 0.8 },
		},
	},
	-- The audience (CrowdReact), cut from the waveforms (start of the sound, gain to even the takes).
	-- A crowd surging, cheers and whistles ("Wrestling Crowd" 4, 5, 6, 8 and 9, the takes without
	-- boos, Pro Sound Effects).
	cheer = {
		bus = "Cheer", volume = 0.55, length = 3.4, pitch = { 0.97, 1.03 }, gap = 0.6,
		variants = {
			{ 9120974515, 0.40, 1.05 },
			{ 9120974700, 0.50, 1.0 },
			{ 9120974708, 0.60, 1.45 },
			{ 9120974402, 0.60, 1.6 },
			{ 9120974507, 0.50, 1.05 },
		},
	},
	-- A party going off: rowdy bursts of applause, yells and whoops ("Bar Crowd Yelling 2").
	rowdy = {
		bus = "Cheer", volume = 0.42, length = 2.9, pitch = { 0.97, 1.04 }, gap = 0.8,
		variants = { { 9113273642, 0.25, 1 }, { 9113273642, 3.1, 1 } },
	},
	-- One guest calling out: a playful whistle and whoop ("Whistle Two People Short Playful Blows
	-- Whoop", four takes). Played where that guest stands (Audio.cueAt).
	whoop = {
		bus = "Cheer", volume = 0.5, length = 0.85, pitch = { 0.94, 1.08 }, gap = 0.05,
		variants = {
			{ 9126216037, 0.08, 1.7 },
			{ 9126215756, 0.12, 0.65 },
			{ 9126216801, 0.10, 2.0 },
			{ 9126216488, 0.15, 1.5 },
		},
	},
	-- Whistles from the crowd: a piercing stadium whistle, a wolf whistle.
	whistleCall = {
		bus = "Cheer", volume = 0.42, length = 1.25, pitch = { 0.97, 1.03 }, gap = 0.3,
		variants = { { 9125997043, 0.06, 3.2 }, { 9120689345, 0.0, 1.2 } },
	},
	-- A burst of applause ("Applause", APM Music).
	applause = {
		bus = "Cheer", volume = 0.4, length = 1.4, pitch = { 0.97, 1.03 }, gap = 0.5,
		variants = { { 1839316147, 0.35, 1 } },
	},
	-- Reactions, whole: the crowd noticing, and the crowd erupting ("Crowd Reaction N", "Wrestling
	-- Crowd N", Pro Sound Effects).
	notice = { bus = "Crowd", volume = 0.5, length = 2.5, pitch = { 0.98, 1.02 }, gap = 1, variants = { { 9114013034, 0, 1 }, { 9114013354, 0, 1 } } },
	erupt = { bus = "Crowd", volume = 0.55, length = 4.5, pitch = { 0.98, 1.02 }, gap = 1, variants = { { 9120974911, 0, 1 }, { 9120975307, 0, 1 }, { 9120974507, 0, 1 } } },
	-- Moves.
	whoosh = { bus = "Effects", volume = 0.45, length = 0.8, pitch = { 0.95, 1.08 }, gap = 0.05, variants = { { 9126229255, 0, 1 }, { 9125648149, 0, 1 } } },
	spinWhoosh = { bus = "Effects", volume = 0.5, length = 1.6, pitch = { 0.95, 1.05 }, gap = 0.2, variants = { { 9119226861, 0, 1 }, { 9119226670, 0, 1 }, { 9119226053, 0, 1 } } },
	fireWhoosh = { bus = "Effects", volume = 0.5, length = 1.2, pitch = { 0.95, 1.05 }, gap = 0.1, variants = { { 9114446852, 0, 1 }, { 9114446802, 0, 1 }, { 9114444052, 0, 1 } } },
	squeak = { bus = "Effects", volume = 0.32, length = 0.45, pitch = { 0.95, 1.12 }, gap = 0.12, variants = { { 9119303968, 0, 1 }, { 9119304133, 0, 1 } } },
	-- The music giving out when a crowd turns ("Power Down N", Pro Sound Effects).
	powerDown = { bus = "Music", volume = 0.5, length = 1.6, pitch = { 1, 1 }, gap = 1, variants = { { 9117869243, 0, 1 }, { 9117872810, 0, 1 } } },
	drumRoll = { bus = "Crowd", volume = 0.4, length = 3, pitch = { 1, 1 }, gap = 1, variants = { { 1842251033, 0, 1 } } }, -- "Snare Drum Roll" (APM Music)
	stab = { bus = "Effects", volume = 0.5, length = 2.5, pitch = { 1, 1 }, gap = 0.5, variants = { { 1843054270, 0, 1 } } }, -- "Orchestra Hit D (No Choir)" (APM Music)
}

-- The recorded voice: the mix around VoiceTakes.luau (which holds the measured words and the ids).
Bank.recorded = {
	-- The player's HUSS: the take's three words, each on its own ball contact (HussFeel). `choke`:
	-- how fast a word still sounding fades when the next one starts.
	-- Volume 0.7 puts the words 2 to 6 dB over the ball as heard (`fx levels`, 2026-11-24): the
	-- voice leads without burying the bounce. Not yet judged by ear.
	player = { bus = "Effects", volume = 0.7, choke = 0.035 },
	-- The crowd: the take said by different people (the crowd voices rendered from it), each one a
	-- guest in the crowd. Seats join in this order as the crowd grows. `late` is that person's habit
	-- against the beat (seconds; negative is eager), `stress` how much harder they lean on the third
	-- HUSS, `gain` their level. Each beat adds `jitter` either way, so nobody lands on the same
	-- millisecond, and a locked-in crowd tightens up.
	crowd = {
		bus = "Crowd", volume = 0.9, rollMin = 28, rollMax = 260, jitter = 0.006, choke = 0.03,
		seats = {
			{ voice = "lead", late = 0.000, stress = 1.0, gain = 1.0 },
			{ voice = "bass", late = 0.012, stress = 1.15, gain = 1.0 },
			{ voice = "alto", late = -0.008, stress = 1.1, gain = 0.85 },
			{ voice = "tenor", late = -0.004, stress = 1.05, gain = 0.9 },
			{ voice = "bari", late = 0.016, stress = 1.2, gain = 0.95 },
			{ voice = "rough", late = 0.007, stress = 1.25, gain = 0.85 },
			{ voice = "low", late = 0.021, stress = 1.1, gain = 0.9 },
			{ voice = "big", late = -0.012, stress = 1.15, gain = 0.85 },
		},
		-- How many seats chant: { while the turned fraction is under this, this many }. A locked-in
		-- venue has them all. Loudness grows with the crowd but not in proportion (ShowFeel).
		sizes = { { 0.25, 3 }, { 0.6, 5 }, { 0.999, 7 } },

		-- The clear mix (ShowFeel "clear", 2026-11-25): who chants, in the order they join as the
		-- crowd grows. The first three are the core: the take itself and two voices close to it,
		-- tight together and a little louder, so the word stays a word. The rest are the crowd
		-- around them: looser, softer, a quarter of a beat's worth of variety in which of the take's
		-- words they use, and their hiss cut a little short so the chant does not wash. `more`: in
		-- the second crowd file (VoiceTakes.crowd2), so only once it is uploaded.
		ensemble = {
			{ voice = "lead", core = true, late = 0.000, stress = 1.0, gain = 1.0 },
			{ voice = "big", core = true, late = -0.003, stress = 1.1, gain = 0.95 },
			{ voice = "rough", core = true, late = 0.004, stress = 1.15, gain = 0.9 },
			{ voice = "bass", late = 0.014, stress = 1.15, gain = 1.0 },
			{ voice = "alto", late = -0.010, stress = 1.1, gain = 0.85 },
			{ voice = "bari", late = 0.018, stress = 1.2, gain = 0.95 },
			{ voice = "tenor", late = -0.006, stress = 1.05, gain = 0.9 },
			{ voice = "low", late = 0.024, stress = 1.1, gain = 0.9 },
			{ voice = "husky", late = 0.010, stress = 1.2, gain = 0.9, more = true },
			{ voice = "bright", late = -0.014, stress = 1.1, gain = 0.85, more = true },
			{ voice = "warm", late = 0.020, stress = 1.15, gain = 0.9, more = true },
			{ voice = "nasal", late = -0.002, stress = 1.0, gain = 0.8, more = true },
		},
		-- How many chant at most (the sound lab compares 6, 8, 10 and 12), and the share of them
		-- by how much of the crowd has turned: a few, about half, most (everyone: all of them).
		ensembleSize = 10,
		ensembleShare = { { 0.25, 0.35 }, { 0.6, 0.6 }, { 0.999, 0.85 } },
		core = { weight = 1.3, tight = 0.35 }, -- louder, and this much of their habit's looseness
		extras = { weight = 0.85, loose = 1.2, trim = 0.12, otherWord = 0.25 },
	},
	-- Guests calling out on their own (CrowdReact: as they turn, and the expressive moments): this
	-- many speakers, each a 3D sound moved to them.
	joins = 8,
	-- The bed of whooping under a big chant ("Crowd Yell 2": constant, distant whooping and
	-- hollering, Pro Sound Effects), looped between these seconds.
	bed = { id = 9114015739, from = 0.25, to = 6.8, volume = 2.2 },
}

-- Expressive moments (Moments.luau): the optional layers on top of the dependable ones, and the
-- dice for them, so a repeated event never sounds quite the same. Only ever extras: the HUSS's
-- contact, a show-off's impact, the chant itself and the achievement cues always play.
--   chance     how likely, 0..1, or a function of the context (ctx.hype: the crowd's excitement,
--              ctx.fraction: how much of it has turned)
--   cooldown   seconds before this moment can come again
--   big        one of the biggest: never within Moments.BIG_GAP of another big one
--   layers     how many of the few optional layers it takes (Moments.MAX_LAYERS at once), for
--   length     seconds
--   priority   3 a show-off's or an achievement's extras, 2 the tank's, 1 a chant's chatter: a
--              moment only counts layers of its own priority or higher, so chatter never crowds
--              out an extra that matters
--   variants   what it can be, weighted; never the one it was last time (nor the time before,
--              with four or more); `when` keeps a variant for some contexts. CrowdReact performs them.
local function hype(ctx)
	return ctx.hype or 0
end
Bank.moments = {
	-- The tank on its way up, if a crowd can see the player (nothing at the empty court).
	energy50 = { priority = 2, chance = 0.15, cooldown = 30, length = 1.2, variants = {
		{ name = "quickHuss", weight = 3 }, -- one guest: a short, excited HUSS!
		{ name = "whoop", weight = 2 },
	} },
	energy75 = { priority = 2, chance = 0.25, cooldown = 30, length = 2, variants = {
		{ name = "callOuts", weight = 2 }, -- a few guests calling out
		{ name = "hussRelay", weight = 2 }, -- three guests, a word each: HUSS-HUSS-HUSS
		{ name = "applause", weight = 1 },
	} },
	-- The tank fills: the big word always (HussFeel); sometimes drawn out into a shout.
	energy100 = { priority = 3, chance = 0.4, cooldown = 12, length = 1, variants = { { name = "longShout", weight = 1 } } },
	-- ...and a crowd that can see it may answer.
	energy100Crowd = { priority = 2, chance = function(ctx) return 0.3 + 0.5 * hype(ctx) end, cooldown = 12, length = 2, variants = {
		{ name = "applause", weight = 2 },
		{ name = "callOuts", weight = 2 },
		{ name = "hussRelay", weight = 1 },
	} },
	-- A show-off lands: on top of the dependable reaction for its size.
	impactSmall = { priority = 3, chance = 0.35, cooldown = 6, length = 2.5, variants = {
		{ name = "extraCheer", weight = 2 },
		{ name = "hussRelay", weight = 2 },
		{ name = "whoopChorus", weight = 1 },
	} },
	impactHalf = { priority = 3, chance = 0.6, cooldown = 6, length = 3, layers = 2, variants = {
		{ name = "eruption", weight = 3 }, -- a bigger surge of cheering on top
		{ name = "sideSurge", weight = 2 }, -- one side of the crowd going off: HUSS!es and whoops
		{ name = "whistleChorus", weight = 2 },
	} },
	impactMost = { priority = 3, chance = 0.5, cooldown = 6, length = 3, layers = 2, variants = {
		{ name = "sideSurge", weight = 2 },
		{ name = "longShout", weight = 2 }, -- a guest's drawn-out HUUUSS!
		{ name = "whistleChorus", weight = 2 },
	} },
	-- The whole crowd turns: the second eruption always; half the time something dramatic on top.
	wholeCrowd = { priority = 3, chance = 0.5, cooldown = 40, big = true, length = 4, layers = 2, variants = {
		{ name = "shoutTrio", weight = 2 }, -- three guests' drawn-out HUUUSS!, low, middle, high
		{ name = "echo", weight = 2 }, -- call and response: one side answers the chant for a cycle
		{ name = "whistleStorm", weight = 1 },
	} },
	-- The chant: after its big third word, someone calls out, likelier the more excited the crowd.
	chantGap = { priority = 1, chance = function(ctx) return 0.12 + 0.6 * hype(ctx) end, cooldown = 0.9, length = 0.9, variants = {
		{ name = "whoop", weight = 5 },
		{ name = "quickHuss", weight = 3 },
		{ name = "whistle", weight = 2, when = function(ctx) return hype(ctx) > 0.6 end },
		{ name = "longShout", weight = 1, when = function(ctx) return hype(ctx) > 0.7 end },
	} },
	-- Now and then a few guests get ahead of the chant: a HUSS on the off-beat, or an echo.
	chantFill = { priority = 1, chance = function(ctx) return hype(ctx) > 0.5 and 0.14 or 0 end, cooldown = 5, length = 1.3, variants = {
		{ name = "offbeat", weight = 2 },
		{ name = "echo", weight = 1 },
	} },
	-- An ovation: its cheer always; sometimes more.
	ovation = { priority = 3, chance = 0.5, cooldown = 15, length = 2.5, variants = {
		{ name = "whistleChorus", weight = 1 },
		{ name = "shoutTrio", weight = 1 },
		{ name = "hussRelay", weight = 1 },
	} },
}

-- Text-to-speech voices: the HUSS's voice before the recording, kept for the sound lab's comparisons
-- (Audio.loadTts loads them only when asked). A take is text-to-speech ({ say = words, voice = Roblox
-- voice id, rate = playback speed }) or a recording ({ id = asset id }). `unison` voices sound
-- together (a crowd).
Bank.voices = {
	-- The player's HUSS: one voice, three readings so a run of them is never identical.
	huss = { bus = "Effects", volume = 1.1, takes = { { say = "Huss!", voice = "3", rate = 1.0 }, { say = "Huss!", voice = "3", rate = 1.06 }, { say = "Huss!", voice = "3", rate = 0.96 } } },
	-- The third beat: the same voice, lower and louder.
	hussBig = { bus = "Effects", volume = 1.4, takes = { { say = "Huss!", voice = "3", rate = 0.88 } } },
	-- The crowd: up to five different people saying it together, a little apart.
	chant = {
		bus = "Crowd", volume = 0.9, unison = true,
		takes = { { say = "Huss!", voice = "7" }, { say = "Huss!", voice = "1" }, { say = "Huss!", voice = "9" }, { say = "Huss!", voice = "2" }, { say = "Huss!", voice = "8" } },
	},
}

-- The voice of the player's HUSS can be any of Roblox's voices; the UI lab lists them to choose by ear.
Bank.VOICE_IDS = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11" }

return Bank
