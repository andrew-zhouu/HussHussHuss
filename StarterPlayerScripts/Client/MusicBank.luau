-- The venues' music and the places' sounds, as data. VenueMusic.luau and Soundscape.luau play it;
-- nothing here does anything.
--
-- Every track is in Roblox's licensed music library, uploaded by the rights holder's own Roblox
-- account (Monstercat, APM Music), found with AssetService:SearchAudio and kept to those accounts.
-- They are licensed for use inside Roblox experiences only (assets/SOURCES.md). Every ambience and
-- effect is from Pro Sound Effects or APM Music on the same terms.
--
-- Measured in Studio from each track's waveform (2026-11-25), not judged by ear: the tempo, where
-- the first beat falls, the loop (whole bars, with the intro and outro left out), where the drops
-- and builds land, and a gain that evens out their loudness. Andrew picks the tracks by listening
-- (F7 → VENUE AUDIO).
--
--   bpm, first   the beat grid: bar 1 starts `first` seconds in, every bar is four beats
--   loop         { first bar, the bar after the last }: played round and round. Missing: the
--                whole file loops (a track whose beat could not be measured)
--   drops        bars where the energy lands: the dance floor cheers, the DJ throws his hands up
--   builds       bars where it climbs to one: the DJ raises a hand (for two bars)
--   gain         loudness matched: an AudioAnalyzer's RMS at four points of the loop, brought to
--                0.26, the level the old tracks played at. (RMS is not loudness as heard: a
--                bass-heavy track reads louder than it sounds.)
--   checked      the beat grid was checked against the waveform all through the track

local MusicBank = {}

MusicBank.tracks = {
	-- OVERTIME ----------------------------------------------------------------------------------------
	iCant = {
		id = 5410082805, title = "I Can't", artist = "Tony Romera", library = "Monstercat",
		style = "House, four-on-the-floor with a vocal hook, 126 bpm",
		why = "A commercial house release (Monstercat: Dance, House, Vocal). Two drops with a breakdown between: a club arc with room for the chant. The vocal is a hook: whether it sings too much over the chant is for your ear.",
		bpm = 126.003, first = 0.043, loop = { 25, 89 }, drops = { 25, 65 }, builds = { 63 }, gain = 0.79, checked = true,
	},
	youGotIt = {
		id = 1842830516, title = "You Got It", artist = "Keith Goodey", library = "APM Music",
		style = "House, steady and driving, 125 bpm",
		why = "Production house that keeps its groove from the first bar; one breakdown, then the longest high-energy stretch of any candidate. No vocal credited.",
		bpm = 125.023, first = 0.019, loop = { 1, 81 }, drops = { 49 }, builds = { 47 }, gain = 0.85, checked = true,
	},
	crabRave = {
		id = 5410086218, title = "Crab Rave", artist = "Noisestorm", library = "Monstercat",
		style = "House, instrumental with a bright lead, 125 bpm",
		why = "The catchiest instrumental house track in the library, two big drops. Careful: it is famous as a meme of its own, which may pull attention from the HUSS.",
		bpm = 124.917, first = 0.017, loop = { 17, 73 }, drops = { 25, 57 }, builds = { 23, 55 }, gain = 0.63, checked = true,
	},
	-- The party ----------------------------------------------------------------------------------------
	poolParty = {
		id = 1840134072, title = "Pool Party (a)", artist = "Juice on Demand", library = "APM Music",
		style = "Disco-house groove: keys, mallets, electric guitar, 125 bpm",
		why = "APM: \"Cool, sun-kissed groove with a pulsing disco feel\". A house party with a pool: easy-going, no big drops, lighter in the bass than the club.",
		bpm = 125.011, first = 0.244, loop = { 1, 105 }, drops = {}, builds = {}, gain = 1.0, checked = true,
	},
	electroFunk = {
		id = 1836160504, title = "Playful Electro Funk", artist = "AXS", library = "APM Music",
		style = "Electro funk, 115 bpm",
		why = "The loosest and slowest of the candidates: funk rather than house, which keeps the party clearly apart from the club.",
		bpm = 115.0, first = 0.01, loop = { 1, 81 }, drops = {}, builds = {}, gain = 0.89, checked = true,
	},
	fratParty = {
		id = 1838028790, title = "Frat Party Frontin (c)", artist = "Jump", library = "APM Music",
		style = "Party pop with an 80s edge, 132 bpm",
		why = "APM: \"College dance party fun pop vibes\": the closest description of a house party in the library. One breakdown and a lift back.",
		bpm = 132.012, first = 0.03, loop = { 1, 89 }, drops = { 77 }, builds = { 75 }, gain = 0.88, checked = true,
	},
	discoSapiens = {
		id = 1835725225, title = "Disco Sapiens", artist = "Eddy David Abidi", library = "APM Music",
		style = "Disco funk, 122 bpm",
		why = "A playful disco groove, steady all through; between the funk and the pool party in feel.",
		bpm = 122.003, first = 0.27, loop = { 5, 73 }, drops = {}, builds = {}, gain = 1.19, checked = true,
	},
	-- Lock-in: kept for every venue (Andrew, 2026-11-25) -------------------------------------------------
	aura = {
		id = 95131770144654, title = "AURA = ∞", artist = "AURA x PHONK", library = "DistroKid",
		style = "Phonk, 146 bpm",
		why = "The lock-in track since the first pass.",
		bpm = 145.965, first = 0.358, loop = { 1, 57 }, drops = { 11 }, builds = { 9 }, entry = 11, gain = 1.28, checked = true,
	},
	-- The tracks before this pass, playable in the new engine too, to compare one change at a time ------
	partyHype = {
		id = 1847444965, title = "Party Hype A", artist = "Sonoton Vanguard", library = "APM Music",
		style = "Four-on-the-floor pop, 140 bpm",
		why = "The party's track before this pass (APM: \"Aggressive four-on-the-floor groove\").",
		bpm = 139.998, first = 0.147, loop = { 1, 89 }, drops = {}, builds = {}, gain = 1.25, checked = true,
	},
	edmPartyTime = {
		id = 1847692770, title = "Edm Party Time", artist = "Sonoton Vanguard", library = "APM Music",
		style = "EDM, big synth riff, 122 bpm",
		why = "OVERTIME's track before this pass. Its beat could not be measured reliably: it loops whole.",
		bpm = 122.0, first = 0.398, drops = {}, builds = {}, gain = 1.17, checked = false,
	},
}

-- Each venue's candidates, the default first. One track plays until Andrew approves a rotation
-- (`rotation`, off): then the playlist turns over every ROTATE seconds, on a bar.
MusicBank.playlists = {
	overtime = { "iCant", "youGotIt", "crabRave", "edmPartyTime" },
	party = { "poolParty", "electroFunk", "fratParty", "discoSapiens", "partyHype" },
}
MusicBank.lockIn = "aura"
MusicBank.ROTATE = 180

-- How each venue's music carries. `near`/`fade`: inside `near` studs of the floor the track is
-- open; this much further only its low end is left. `wall`: the club's music heard through a wall
-- (outside, away from a door) is cut above this many Hz; through an open door, above `door`.
-- `bassNear`: the low-end lift (dB) on the dance floor, fading to none by the door.
MusicBank.venues = {
	party = { near = 55, fade = 110, outdoor = true, low = 600, bassNear = 1.5 },
	overtime = { wall = 160, door = 900, low = 260, bassNear = 4, bassRange = 70 },
}

-- The DJ's breakdowns at OVERTIME when a show-off converts the crowd: the beat drops out, the chant
-- takes the room, the beat comes back on a bar. One style at a time, never the same twice running
-- (with a weight each), longer and bigger for a bigger crowd.
--   style      filter (high-pass up and back), cut (silence, then the filtered beat),
--              echo (the beat echoes away), lowpass (everything but the bass falls away)
--   bars       how long the beat stays out, by how much of the crowd turned
MusicBank.breakdowns = {
	{ name = "filter", weight = 1.2 },
	{ name = "cut", weight = 1, min = 0.25 },
	{ name = "echo", weight = 1 },
	{ name = "lowpass", weight = 0.8 },
}
MusicBank.breakdownBars = { { 0.25, 2 }, { 0.6, 3 }, { 1.01, 4 } }

-- Ambience ---------------------------------------------------------------------------------------------
-- A bed is a short recording played as a continuous sound: chunks of it, from random points, each
-- crossfaded into the next, so it never loops audibly. { id, from, to (s), volume, chunk (s) }
MusicBank.beds = {
	-- The court at night: insects, faint ("Night Insects Orchestra", APM Music).
	insects = { id = 1836178589, from = 0.2, to = 7.6, volume = 0.16, chunk = 3.2 },
	-- The alley: an air-conditioning unit humming on the wall ("Command Room Tone Deep AC Hum", PSE).
	hum = { id = 9125446267, from = 0.3, to = 7.0, volume = 0.2, chunk = 3.0 },
	-- The party: guests talking and laughing round the pool and the bar ("Teens Party Walla 2", PSE).
	walla = { id = 9119957697, from = 0.6, to = 8.9, volume = 0.26, chunk = 2.6 },
	-- The line outside OVERTIME ("Crowd Exterior Club 2", PSE: a quiet recording).
	queue = { id = 9114010433, from = 0.5, to = 9.5, volume = 2.2, chunk = 3.0 },
}

-- One-shots, played now and then where they belong: { id, start, length, gain }.
MusicBank.oneShots = {
	laugh = { bus = "Crowd", volume = 0.32, variants = {
		{ 9119957175, 0.7, 1.4, 1 }, { 9119957158, 0.25, 2.5, 0.9 }, { 9119957449, 0.8, 1.4, 1 },
		{ 9119957454, 0.75, 1.0, 1.2 }, { 9119958043, 1.3, 1.5, 1 },
	} }, -- "Teen Laughter" (PSE)
	splash = { bus = "Effects", volume = 0.5, variants = {
		{ 9117823374, 0.05, 1.8, 1.2 }, { 9117822127, 0.1, 2.5, 1.3 }, { 9117822998, 0.15, 2.1, 0.9 },
	} }, -- "Pool Jumps Splashes" (PSE)
	dumpster = { bus = "Effects", volume = 0.22, variants = { { 9114203990, 0.1, 1.0, 1 } } }, -- "Dumpster Bangs 1" (PSE)
	fence = { bus = "Effects", volume = 0.28, variants = { { 9113755459, 0.4, 2.0, 1 } } }, -- "Chain-Link Fence Rattle 2" (PSE)
	-- Sneakers on the court: the loud end of a long squeak ("Sneaker Squeak Long Rubbery Squeak", PSE).
	squeak = { bus = "Effects", volume = 0.3, variants = { { 9119303968, 2.55, 0.55, 1 }, { 9119304133, 2.8, 0.5, 1.2 } } },
}

-- How often the one-shots come: a Moments spec each (chance per try, a try every `every` seconds,
-- at most one per `cooldown`). Ambience runs at priority 0: it waits while the crowd celebrates and
-- never takes a celebration's place (Moments.MAX_LAYERS).
MusicBank.life = {
	party = { every = 3.5, chance = 0.45, cooldown = 4, priority = 0, length = 1.5, variants = {
		{ name = "laugh", weight = 3 }, { name = "splash", weight = 1.2 },
	} },
	alley = { every = 6, chance = 0.3, cooldown = 14, priority = 0, length = 1.5, variants = {
		{ name = "dumpster", weight = 1 }, { name = "fence", weight = 1 },
	} },
	club = { every = 5, chance = 0.35, cooldown = 7, priority = 0, length = 1.5, variants = {
		{ name = "whoop", weight = 2 }, { name = "whistleCall", weight = 1 },
	} },
}

return MusicBank
