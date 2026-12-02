-- Sound effects, voices and music: one mixer.
--
-- Every asset here comes from Roblox's licensed libraries (Pro Sound Effects, APM Music,
-- DistroKid via the Creator Store), found with AssetService:SearchAudio and filtered to those
-- official accounts. Nothing is taken from the original meme video. The palette of designed cues
-- and voices is data, in SoundBank.luau.
--
-- Three buses, one volume control each in SETTINGS: Music, Effects (the player's own sounds and the
-- interface) and Crowd. Cues (Audio.cue) are sounds made of variants played without repeating.
-- The HUSS's voice is a recording cut into words (Audio.say, VoiceTakes.luau): a temporary
-- reference take, development only, to be replaced before release (SoundBank.luau says why).
-- Text-to-speech voices (Audio.voice) run through Roblox's audio graph; they are the voice before
-- the recording and load only when the sound lab asks (Audio.loadTts).
--
-- Music tells the story on its own: wherever you train you hear a lonely lo-fi loop while the
-- nearest venue's track thumps, muffled, through the night (or through the club's wall); it opens
-- up as you walk in. Every venue plays its own track from its own DJ booth. A show-off dips it; a
-- crowd turning stops it like a tape (Audio.musicDip, Audio.musicStop).

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Venues = require(ReplicatedStorage.Shared.Venues)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local SoundBank = require(script.Parent.SoundBank)
local State = require(script.Parent.State)
local VoiceTakes = require(script.Parent.VoiceTakes)
local Config = require(ReplicatedStorage.Shared.Config)

-- The recorded voice (VoiceTakes) is a development reference whose licence is not established (Known Issues:
-- release blocker; Andrew, 2026-11-24: not to be distributed beyond development and testing). It plays in
-- Studio only. Anywhere else its files' ids are taken away, so the HUSS is unvoiced (the breath) and the chant
-- instrumental, the designed fallback, until a take we have the rights to replaces it and
-- Config.RECORDED_VOICE_CLEARED is set to true.
if not (RunService:IsStudio() or Config.RECORDED_VOICE_CLEARED == true) then
	local function withoutFile(take)
		if type(take) ~= "table" then
			return nil
		end
		local copy = table.clone(take)
		copy.asset = nil
		return copy
	end
	VoiceTakes = { player = withoutFile(VoiceTakes.player) or {}, crowd = withoutFile(VoiceTakes.crowd) or { voices = {} }, crowd2 = nil }
end

local Audio = {}

-- The sounds the game had before the sound pass of 2026-11-24 (the HUSS's exhale, the crowd's
-- chant, a ding for every guest a show-off converts). They stay one switch away: true until
-- HussFeel and ShowFeel start (so if either fails, the game still sounds as it did), and the UI
-- lab flips it to compare (`fx mode classic`).
Audio.classic = true
Audio.voicesReady = false -- the text-to-speech takes have loaded (only once the sound lab asks)
Audio.voiceFailed = false -- ... or could not be made
Audio.trace = nil -- for the UI lab: function(kind, name) called for every cue and voice played
Audio.sayLog = nil -- for the UI lab: function(name, beatClock) for every recorded word, when its beat lands
-- The recorded voice (Audio.say): whether its two files loaded, and if not, why (the output says so
-- too). Nothing falls back to text-to-speech: an unloaded voice leaves the HUSS unvoiced (the
-- breath) and the chant instrumental.
Audio.recorded = {
	ready = false, -- the player's take
	crowdReady = false, -- the crowd's voices
	crowd2Ready = false, -- the second crowd file (more people, shouts), once uploaded
	failed = nil :: string?,
	player = VoiceTakes.player,
	crowd = VoiceTakes.crowd,
	crowd2 = VoiceTakes.crowd2,
}
-- The clear mix (ShowFeel): around each word of the chant the crowd's celebration steps back to
-- `cheer` of itself and the music to `music`, so the words cut through without the rest being
-- turned down for good. The sound lab switches it off to compare.
Audio.wordDuck = { enabled = true, cheer = 0.5, music = 0.75 }

local function asset(id: number): string
	return "rbxassetid://" .. tostring(id)
end

-- name = { id, volume, voices }
local SOUNDS = {
	huss = { id = 9116406610, volume = 0.38, voices = 4 }, -- "Magic Poofs Thumpy Wheezy Exhale" (Pro Sound Effects)
	hussBig = { id = 9125640290, volume = 0.5, voices = 3 }, -- "Magic Poofs Short Breathy Bursts" (Pro Sound Effects)
	punch = { id = 9117969687, volume = 0.5, voices = 3 }, -- "Punch Kit Beefy Hit 2" (Pro Sound Effects)
	whistle = { id = 9118114334, volume = 0.4, voices = 1 }, -- "Referee Whistle Interior Gymnasium" (Pro Sound Effects)
	impact = { id = 9120769331, volume = 0.7, voices = 2 }, -- "Wind Whoosh Sonic Boom Low End Impact" (Pro Sound Effects)
	rise = { id = 9117297453, volume = 0.4, voices = 1 }, -- "Phasey Synth Power Up High Pitched Rise" (Pro Sound Effects)
	ding = { id = 9126073001, volume = 0.35, voices = 6 }, -- "Synth Sparkle Tone ... Ding" (Pro Sound Effects)
	chime = { id = 9126073318, volume = 0.45, voices = 2 }, -- "Synth Sparkle Tone ... Ding" long (Pro Sound Effects)
	shimmer = { id = 9119447936, volume = 0.4, voices = 1 }, -- "Sparkle Bell Tree Wind Chimes" (Pro Sound Effects)
	buzzer = { id = 9119561249, volume = 0.3, voices = 1 }, -- "Stadium Buzzer 2" (Pro Sound Effects)
	zap = { id = 9114249288, volume = 0.3, voices = 2 }, -- "Electricity Static 18" (Pro Sound Effects)
	boom = { id = 94467136212002, volume = 0.55, voices = 1 }, -- "Boom Power Up" (APM Music)
	bounce = { id = 9113342352, volume = 0.5, voices = 4 }, -- "Basketball On Concrete 68" (Pro Sound Effects)
	gasp = { id = 9114013034, volume = 0.6, voices = 1, bus = "Crowd" }, -- "Crowd Reaction 2" - startled "Oh!" (Pro Sound Effects)
	cheer = { id = 9113137529, volume = 0.55, voices = 1, bus = "Crowd" }, -- "Applause Nightclub 1" (Pro Sound Effects)
	roar = { id = 9120975204, volume = 0.5, voices = 1, bus = "Crowd" }, -- "Wrestling Crowd 2" - cheers (Pro Sound Effects)
	scratch = { id = 9118086936, volume = 0.5, voices = 1 }, -- "Record Scratch 1" (Pro Sound Effects)
	whoosh = { id = 9120972321, volume = 0.4, voices = 3 }, -- "Wood Whoosh Slicing Air Quick Swings" (Pro Sound Effects)
	sub = { id = 9126009582, volume = 0.6, voices = 1 }, -- "Subwoofer Impact Deep Rumbling" (Pro Sound Effects)
	click = { id = 15675032796, volume = 0.5, voices = 3 }, -- "Roblox_UI_Small_Click" (Roblox)
	open = { id = 15674975792, volume = 0.35, voices = 2 }, -- "Roblox_UI_Whoosh_03" (Roblox)
	buy = { id = 9113728625, volume = 0.4, voices = 2 }, -- "Cash Register 1" (Pro Sound Effects)
	stinger = { id = 15675043410, volume = 0.5, voices = 1 }, -- "Roblox_UI_Tonal_Stinger" (Roblox)
	shutter = { id = 9113024908, volume = 0.35, voices = 2 }, -- "35 Mm Camera Flash 1" (Pro Sound Effects)
	co2 = { id = 9125579343, volume = 0.55, voices = 2 }, -- "Giant Steam Chuff Air Burst Through The Tube" (Pro Sound Effects)
	fanfare = { id = 1844584907, volume = 0.5, voices = 1 }, -- "Glamour Fanfare 7" (APM Music)
}

local MUSIC = {
	court = 114213622974713, -- "The Loneliest Hour" - Chilled Monkey LoFi (DistroKid)
	party = 1847444965, -- "Party Hype A" - Sonoton Vanguard, 140 bpm (APM Music)
	club = 1847692770, -- "Edm Party Time" - "Big synth riff in this powerful EDM club track" (APM Music)
	clubAlt = 9042018046, -- "Bet On Yourself" - "Focused, pulsing electro house for ... clubbing" (APM Music); spare
	locked = 95131770144654, -- "AURA = ∞" - AURA x PHONK (DistroKid)
}
-- Which track each venue plays, and how its sound carries.
local VENUE_MUSIC = {
	party = { track = "party", volume = 1.2, minDistance = 45, maxDistance = 440 },
	overtime = { track = "club", volume = 1.15, minDistance = 112, maxDistance = 400 },
}
Audio.SOUNDS = SOUNDS
Audio.MUSIC = MUSIC

local pools = {}
local sfxGroup, musicGroup, crowdGroup, cheerGroup, ballGroup
local courtSound
local venueTracks = {} -- [venue id] = { sound, eq, volume, track, locked, duckUntil, dips, stopped, stopToken }
local musicOn, sfxOn = true, true
local busVolume = { Music = 1, Effects = 1, Crowd = 1 }
-- "Cheer" is the crowd's celebration (cheers, call-outs, whistles, the bed): the Crowd volume in
-- SETTINGS, on a group of its own so it can step back under each word of the chant (Audio.duckWord).
-- "Ball" is the ball on the floor: the Effects volume, on a group of its own so a place's walls
-- can give it their sound (Audio.ballRoom) and leave the voice dry.
local function groupOf(bus: string?)
	if bus == "Cheer" then
		return cheerGroup
	elseif bus == "Ball" then
		return ballGroup
	end
	return bus == "Crowd" and crowdGroup or (bus == "Music" and musicGroup or sfxGroup)
end

-- The venue music's new host (VenueMusic, the venue audio pass of 2026-11-25). For a venue it
-- owns, the music calls below are its and the venue's Sound here stays silent; for any other (the
-- previous soundscape chosen, or its track not loaded) everything here is as it was.
Audio.musicHost = nil
local function hostOf(venueId: string?)
	local host = Audio.musicHost
	if host and host.owns(venueId or "party") then
		return host
	end
	return nil
end

local function makeSound(parent, id: number, volume: number, group)
	local sound = Instance.new("Sound")
	sound.SoundId = asset(id)
	sound.Volume = volume
	sound.SoundGroup = group
	sound.Parent = parent
	return sound
end

-- Registers (or replaces) a sound effect at runtime.
function Audio.define(name: string, id: number, volume: number?, voices: number?)
	SOUNDS[name] = { id = id, volume = volume or 0.5, voices = voices or 2 }
	pools[name] = nil
end

-- options: pitch (PlaybackSpeed), volume (multiplier). The bus's volume (SETTINGS) applies.
function Audio.play(name: string, options)
	local spec = SOUNDS[name]
	if not spec or spec.id == 0 then
		return
	end
	local pool = pools[name]
	if not pool then
		pool = { voices = {}, cursor = 0 }
		for _ = 1, spec.voices or 2 do
			table.insert(pool.voices, makeSound(SoundService, spec.id, spec.volume, groupOf(spec.bus)))
		end
		pools[name] = pool
	end
	pool.cursor = pool.cursor % #pool.voices + 1
	local sound = pool.voices[pool.cursor]
	sound.PlaybackSpeed = options and options.pitch or 1
	sound.Volume = spec.volume * (options and options.volume or 1)
	sound.TimePosition = 0
	sound:Play()
end

-- Cues ------------------------------------------------------------------------------------------------
-- One Sound per variant, cut to its slice; variants round-robin without repeating (SoundBank.luau).
local cueState = {} -- [name] = { spec, sounds, last, lastAt }

local function cueOf(name: string)
	local state = cueState[name]
	if state then
		return state
	end
	local spec = SoundBank.cues[name]
	if not spec then
		return nil
	end
	state = { spec = spec, sounds = {}, last = 0, lastAt = -math.huge }
	for index, variant in spec.variants do
		local sound = makeSound(SoundService, variant[1], spec.volume * (variant[3] or 1), groupOf(spec.bus))
		sound.Name = "Cue_" .. name .. index
		sound.PlaybackRegionsEnabled = true
		sound.PlaybackRegion = NumberRange.new(variant[2], variant[2] + (spec.length or 1))
		state.sounds[index] = sound
	end
	cueState[name] = state
	return state
end

-- Plays a cue. options: volume and pitch (multipliers), delay (seconds). A cue asked for again
-- within its `gap` stays one sound. Returns whether it played.
function Audio.cue(name: string, options): boolean
	local state = cueOf(name)
	if not state then
		return false
	end
	local spec = state.spec
	local clock = os.clock()
	if clock - state.lastAt < (spec.gap or 0) then
		return false
	end
	state.lastAt = clock
	local count = #state.sounds
	local index = math.random(1, count)
	if count > 1 and index == state.last then
		index = index % count + 1
	end
	state.last = index
	local sound = state.sounds[index]
	local variant = spec.variants[index]
	local pitch = spec.pitch and (spec.pitch[1] + math.random() * (spec.pitch[2] - spec.pitch[1])) or 1
	local level = spec.level and (spec.level[1] + math.random() * (spec.level[2] - spec.level[1])) or 1
	sound.PlaybackSpeed = pitch * (options and options.pitch or 1)
	sound.Volume = spec.volume * (variant[3] or 1) * level * (options and options.volume or 1)
	local function start()
		sound.TimePosition = variant[2]
		sound:Play()
		if Audio.trace then
			Audio.trace("cue", name)
		end
	end
	local delay = options and options.delay
	if delay and delay > 0 then
		task.delay(delay, start)
	else
		start()
	end
	return true
end

-- A cue from a point in the world (a guest calling out): a 3D sound there, so a crowd's voices come
-- from across it. Each cue keeps a few spots it moves about. options: as Audio.cue.
local spatial = {} -- [name] = { slots = { { spot, sounds = { [variant] = Sound } } }, cursor }
local spatialAnchor = nil

function Audio.cueAt(name: string, position: Vector3, options): boolean
	local state = cueOf(name)
	if not state then
		return false
	end
	local spec = state.spec
	local clock = os.clock()
	if clock - state.lastAt < (spec.gap or 0) then
		return false
	end
	state.lastAt = clock
	local pool = spatial[name]
	if not pool then
		if not spatialAnchor then
			spatialAnchor = Instance.new("Part")
			spatialAnchor.Name = "CrowdCalls"
			spatialAnchor.Anchored = true
			spatialAnchor.CanCollide = false
			spatialAnchor.CanQuery = false
			spatialAnchor.CanTouch = false
			spatialAnchor.Transparency = 1
			spatialAnchor.Size = Vector3.new(0.2, 0.2, 0.2)
			spatialAnchor.Parent = workspace:FindFirstChild("ClientFX") or workspace
		end
		pool = { slots = {}, cursor = 0 }
		for s = 1, 4 do
			local spot = Instance.new("Attachment")
			spot.Name = name .. s
			spot.Parent = spatialAnchor
			local sounds = {}
			for index, variant in spec.variants do
				local sound = makeSound(spot, variant[1], spec.volume * (variant[3] or 1), groupOf(spec.bus))
				sound.PlaybackRegionsEnabled = true
				sound.PlaybackRegion = NumberRange.new(variant[2], variant[2] + (spec.length or 1))
				sound.RollOffMode = Enum.RollOffMode.InverseTapered
				sound.RollOffMinDistance = 45
				sound.RollOffMaxDistance = 280
				sounds[index] = sound
			end
			pool.slots[s] = { spot = spot, sounds = sounds }
		end
		spatial[name] = pool
	end
	pool.cursor = pool.cursor % #pool.slots + 1
	local slot = pool.slots[pool.cursor]
	slot.spot.WorldPosition = position
	local count = #spec.variants
	local index = math.random(1, count)
	if count > 1 and index == state.last then
		index = index % count + 1
	end
	state.last = index
	local variant = spec.variants[index]
	local sound = slot.sounds[index]
	local pitch = spec.pitch and (spec.pitch[1] + math.random() * (spec.pitch[2] - spec.pitch[1])) or 1
	local level = spec.level and (spec.level[1] + math.random() * (spec.level[2] - spec.level[1])) or 1
	sound.PlaybackSpeed = pitch * (options and options.pitch or 1)
	sound.Volume = spec.volume * (variant[3] or 1) * level * (options and options.volume or 1)
	local function start()
		sound.TimePosition = variant[2]
		sound:Play()
		if Audio.trace then
			Audio.trace("cue", name)
		end
	end
	local delay = options and options.delay
	if delay and delay > 0 then
		task.delay(delay, start)
	else
		start()
	end
	return true
end

-- Voices ----------------------------------------------------------------------------------------------
-- Takes play through Roblox's audio graph: take -> bus fader (-> a room for the crowd) -> output.
-- Each take is measured once it has loaded: where the word starts, so it plays from there and lands
-- on the beat it was asked for, text-to-speech or a recording alike.
local voiceFolder, voiceOut
local voiceBus = {} -- [bus] = AudioFader
local voiceTakes = {} -- [name] = { spec, takes = { { node, onset, rate } }, cursor }

local function connect(from: Instance, to: Instance)
	local link = Instance.new("Wire")
	link.SourceInstance = from
	link.TargetInstance = to
	link.Parent = from
	return link
end

-- Where a take's word starts (the first sound, less a breath), and its beat: how long after that it
-- gets loud, the vowel, which is where a listener hears the word land. A spoken HUSS has its beat
-- about 50 ms in; a recording is measured the same way.
local function onsetOf(node): (number, number)
	local ok, wave = pcall(function()
		return node:GetWaveformAsync(NumberRange.new(0, node.TimeLength), 600)
	end)
	if not ok or not wave or #wave == 0 then
		return 0, 0
	end
	local max = 0
	for _, value in wave do
		max = math.max(max, math.abs(value))
	end
	local step = node.TimeLength / #wave
	local onset = nil
	for index, value in wave do
		local level = math.abs(value)
		if not onset and level > max * 0.12 then
			onset = math.max(0, (index - 1) * step - 0.012)
		end
		if onset and level > max * 0.5 then
			return onset, (index - 1) * step - onset
		end
	end
	return onset or 0, 0
end

local function loadTake(take, bus: string)
	local node
	if take.id then
		node = Instance.new("AudioPlayer")
		node.AssetId = "rbxassetid://" .. tostring(take.id)
	else
		node = Instance.new("AudioTextToSpeech")
		node.Text = take.say
		node.VoiceId = tostring(take.voice)
	end
	node.Name = "Take"
	node.Volume = 0
	node.Parent = voiceFolder
	connect(node, voiceBus[bus] or voiceBus.Effects)
	local tts = node:IsA("AudioTextToSpeech")
	if tts then
		-- Text-to-speech is made the first time it plays (silently, here).
		pcall(function()
			node:Play()
		end)
	end
	local deadline = os.clock() + 6
	repeat
		task.wait(0.1)
	until (tts and node.IsLoaded) or (not tts and node.IsReady) or os.clock() > deadline
	pcall(function()
		node:Pause()
	end)
	if not ((tts and node.IsLoaded) or (not tts and node.IsReady)) then
		node:Destroy()
		return nil
	end
	local onset, beat = onsetOf(node)
	return { node = node, onset = onset, beat = beat, rate = take.rate or 1 }
end

-- (Re)loads a voice's takes, one at a time (the speech service refuses many at once).
local function loadVoice(name: string)
	local spec = SoundBank.voices[name]
	if not spec then
		return
	end
	local old = voiceTakes[name]
	local entry = { spec = spec, takes = {}, cursor = 0 }
	for _, take in spec.takes do
		local loaded = loadTake(take, spec.bus)
		if loaded then
			table.insert(entry.takes, loaded)
		end
	end
	voiceTakes[name] = entry
	if old then
		for _, take in old.takes do
			take.node:Destroy()
		end
	end
	return #entry.takes
end

-- Says a voice. options: volume and pitch (multipliers); at (seconds from now when the word should
-- land: each take starts early by its own beat, so the vowel is on time; without it, as soon as
-- possible); for a unison voice, count (how many of its people) and spread (seconds between them).
-- Returns whether anything played.
function Audio.voice(name: string, options): boolean
	local entry = voiceTakes[name]
	if not entry or #entry.takes == 0 then
		return false
	end
	options = options or {}
	local spec = entry.spec
	local function play(take, volume: number, pitch: number)
		local node = take.node
		pcall(function()
			node:Pause()
			node.TimePosition = take.onset
		end)
		node.PlaybackSpeed = take.rate * pitch
		node.Volume = volume
		node:Play()
		if Audio.trace then
			Audio.trace("voice", name)
		end
	end
	local function say(take, volume: number, pitch: number, offset: number)
		local wait = offset
		if options.at then
			wait += options.at - take.beat / (take.rate * pitch)
		end
		if wait > 0.002 then
			task.delay(wait, play, take, volume, pitch)
		else
			play(take, volume, pitch)
		end
	end
	if spec.unison then
		local count = math.clamp(math.floor(options.count or #entry.takes), 1, #entry.takes)
		for index = 1, count do
			local offset = (index - 1) * (options.spread or 0.02) + math.random() * 0.012
			local pitch = (options.pitch or 1) * (0.96 + math.random() * 0.08)
			local volume = spec.volume * (options.volume or 1) * (index == 1 and 1 or 0.8)
			say(entry.takes[index], volume, pitch, offset)
		end
	else
		entry.cursor = entry.cursor % #entry.takes + 1
		say(entry.takes[entry.cursor], spec.volume * (options.volume or 1), options.pitch or 1, 0)
	end
	return true
end

-- For the UI lab: give the player's HUSS another of Roblox's voices (SoundBank.VOICE_IDS).
function Audio.setVoiceActor(voiceId: string)
	for _, name in { "huss", "hussBig" } do
		for _, take in SoundBank.voices[name].takes do
			if not take.id then
				take.voice = tostring(voiceId)
			end
		end
	end
	task.spawn(function()
		loadVoice("huss")
		loadVoice("hussBig")
	end)
	return SoundBank.voices.huss.takes[1].voice
end

-- Text-to-speech is made the first time the sound lab asks for it (comparisons only), one take at a
-- time, in the background.
local ttsLoading = false
function Audio.loadTts()
	if ttsLoading or Audio.voicesReady then
		return
	end
	ttsLoading = true
	task.spawn(function()
		local loaded = 0
		for _, name in { "huss", "hussBig", "chant" } do
			loaded += loadVoice(name) or 0
		end
		Audio.voicesReady = loaded > 0
		Audio.voiceFailed = loaded == 0
		ttsLoading = false
	end)
end

-- Recorded voices ---------------------------------------------------------------------------------
-- A recording cut into words (VoiceTakes.luau, measured from its waveform). A word is asked to land
-- its beat at a moment and starts that much early; when the frame comes late it skips as much of its
-- breath in, so the beat still lands on time. A speaker says one word at a time: a new word fades the
-- one still sounding (`choke`), so quick HUSSes never pile up. Plain Sounds cut with PlaybackRegion,
-- like the cues, on the same buses.
local speakers = {} -- [key] = { sounds, cursor, last, choke }
local fades = {} -- [Sound] = the Tween fading it
local plays = {} -- [Sound] = how many words it has started (a late fade checks it is still its word)
local seatSpots = {} -- [seat] = Attachment: where that person in the crowd stands (Audio.seatAt)
local speakerSpots = {} -- [speaker key] = Attachment, for every 3D speaker (Audio.place)
local crowdVoices = {} -- [voice name] = its entry in VoiceTakes.crowd.voices

local function newSpeaker(key: string, parent: Instance, assetId: string, group, count: number, choke: number)
	local speaker = { sounds = {}, cursor = 0, last = nil, choke = choke }
	for index = 1, count do
		local sound = Instance.new("Sound")
		sound.Name = key .. "_" .. index
		sound.SoundId = assetId
		sound.SoundGroup = group
		sound.PlaybackRegionsEnabled = true
		sound.Volume = 0
		sound.Parent = parent
		speaker.sounds[index] = sound
	end
	speakers[key] = speaker
	return speaker
end

local function hush(sound: Sound, seconds: number)
	local tween = fades[sound]
	if tween then
		tween:Cancel()
		fades[sound] = nil
	end
	if seconds <= 0 then
		sound:Stop()
		return
	end
	tween = TweenService:Create(sound, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Volume = 0 })
	fades[sound] = tween
	tween.Completed:Connect(function(state)
		if fades[sound] == tween then
			fades[sound] = nil
			if state == Enum.PlaybackState.Completed then
				sound:Stop()
			end
		end
	end)
	tween:Play()
end

-- Says one word on a speaker ("player", a crowd seat "seat1"..., a guest turning "join1"...).
-- word = { start, beat, stop }, seconds into its recording. options: at (seconds from now when its
-- beat should land; without it, it starts now), volume, pitch (playback speed, so its pace too),
-- rollMin (a 3D speaker's full-volume distance), trim (fade the word out this long after its beat:
-- its hiss cut short), trace (the name the UI lab sees; false for none). Returns whether it will
-- play.
function Audio.say(key: string, word, options): boolean
	local speaker = speakers[key]
	if not speaker or not word then
		return false
	end
	options = options or {}
	local pitch = options.pitch or 1
	local volume = options.volume or 1
	local lead = (word.beat - word.start) / pitch
	local startAt = os.clock() + (options.at and options.at - lead or 0)
	local function go()
		local late = os.clock() - startAt
		local from = word.start
		if late > 0.002 then
			from = math.min(word.start + late * pitch, math.max(word.start, word.beat - 0.004))
		end
		local previous = speaker.last
		if previous and previous.IsPlaying then
			hush(previous, speaker.choke)
		end
		speaker.cursor = speaker.cursor % #speaker.sounds + 1
		local sound = speaker.sounds[speaker.cursor]
		local tween = fades[sound]
		if tween then
			tween:Cancel()
			fades[sound] = nil
		end
		sound.PlaybackRegion = NumberRange.new(word.start, word.stop)
		sound.PlaybackSpeed = pitch
		sound.Volume = volume
		if options.rollMin then
			sound.RollOffMinDistance = options.rollMin
		end
		sound.TimePosition = from
		sound:Play()
		speaker.last = sound
		plays[sound] = (plays[sound] or 0) + 1
		if options.trim then
			local token = plays[sound]
			task.delay(math.max(0, (word.beat - from) / pitch + options.trim), function()
				if plays[sound] == token and sound.IsPlaying then
					hush(sound, 0.03)
				end
			end)
		end
		if Audio.trace and options.trace ~= false then
			Audio.trace("voice", options.trace or key)
		end
		if Audio.sayLog and options.trace ~= false then
			Audio.sayLog(options.trace or key, os.clock() + math.max(0, word.beat - from) / pitch)
		end
	end
	local wait = startAt - os.clock()
	if wait > 0.004 then
		task.delay(wait, go)
	else
		go()
	end
	return true
end

-- For the sound lab: how many of a speaker's words are sounding (not counting one fading out after
-- the next began), how many are fading, and the loudest of them as heard: PlaybackLoudness (0 to
-- 1000, which measures the recording and ignores Volume) times the sound's Volume.
function Audio.speaking(key: string): (number, number, number)
	local speaker = speakers[key]
	if not speaker then
		return 0, 0, 0
	end
	local sounding, fading, loudest = 0, 0, 0
	for _, sound in speaker.sounds do
		if sound.IsPlaying then
			if fades[sound] then
				fading += 1
			else
				sounding += 1
			end
			loudest = math.max(loudest, sound.PlaybackLoudness * sound.Volume)
		end
	end
	return sounding, fading, loudest
end

-- A crowd seat stands at a guest (ShowFeel moves them each beat).
function Audio.seatAt(seat: number, position: Vector3)
	local spot = seatSpots[seat]
	if spot then
		spot.WorldPosition = position
	end
end

-- Any 3D speaker ("seat3", "join2") moves to a point.
function Audio.place(key: string, position: Vector3)
	local spot = speakerSpots[key]
	if spot then
		spot.WorldPosition = position
	end
end

-- The SoundGroup of a bus ("Music", "Effects", "Crowd"), for sounds made elsewhere (CrowdReact's bed).
function Audio.soundGroup(bus: string): SoundGroup
	return groupOf(bus)
end

-- One of the crowd's voices by name (VoiceTakes.crowd.voices, and crowd2's once it has loaded):
-- its words and how it was made. Nil for a voice whose file is not loaded.
function Audio.crowdVoice(name: string)
	return crowdVoices[name]
end

-- A shout (the big word drawn out: VoiceTakes.crowd2.shouts) by name, once crowd2 has loaded.
function Audio.crowdShout(name: string)
	if not Audio.recorded.crowd2Ready or not VoiceTakes.crowd2 then
		return nil
	end
	for _, shout in VoiceTakes.crowd2.shouts do
		if shout.name == name then
			return shout
		end
	end
	return nil
end

-- The clear mix's duck (Audio.wordDuck): the moments chant words land (os.clock), and how far
-- each frame is into one: a 33 ms attack before the vowel, held through it (90 ms), a 120 ms
-- release. (First tried holding 130 ms and releasing over 150: at 140 bpm that kept the
-- celebration down three quarters of the time, `fx mask`.)
local duckBeats = {}
function Audio.duckWord(beatClock: number)
	table.insert(duckBeats, beatClock)
end

local function duckAmount(clock: number): number
	local amount = 0
	for index = #duckBeats, 1, -1 do
		local beat = duckBeats[index]
		if clock > beat + 0.25 then
			table.remove(duckBeats, index)
		else
			local a
			if clock < beat - 0.045 then
				a = 0
			elseif clock < beat - 0.012 then
				a = (clock - (beat - 0.045)) / 0.033
			elseif clock <= beat + 0.09 then
				a = 1
			else
				a = 1 - (clock - (beat + 0.09)) / 0.12
			end
			amount = math.max(amount, math.clamp(a, 0, 1))
		end
	end
	return amount
end

-- For the sound lab: how far the duck is in right now (0..1).
Audio.duckNow = 0

-- Loads the two recordings and says what went wrong if they cannot play (moderation, permissions,
-- not uploaded yet), in the output and for the sound lab.
local function checkRecorded()
	local problems = {}
	local function load(key: string, assetId: string?, label: string): boolean
		if not assetId then
			table.insert(problems, label .. " is not uploaded yet (no id in assets/audio/voice.json)")
			return false
		end
		local sound = speakers[key].sounds[1]
		local status = "no answer"
		pcall(function()
			ContentProvider:PreloadAsync({ sound }, function(_, fetch)
				status = fetch.Name
			end)
		end)
		local deadline = os.clock() + 8
		while not sound.IsLoaded and os.clock() < deadline do
			task.wait(0.1)
		end
		if sound.IsLoaded and sound.TimeLength > 0 then
			return true
		end
		table.insert(problems, string.format("%s %s did not load (fetch %s; the output above has Roblox's reason)", label, assetId, status))
		return false
	end
	Audio.recorded.ready = load("player", VoiceTakes.player.asset, "the HUSS take")
	-- The second crowd file is the first plus more: if it is uploaded and loads, every crowd speaker
	-- plays from it; if not, they all go back to the first (eight voices, no shouts).
	local crowd2 = VoiceTakes.crowd2 and VoiceTakes.crowd2.asset
	if crowd2 then
		local before = #problems
		Audio.recorded.crowd2Ready = load("seat1", crowd2, "the second crowd file")
		if not Audio.recorded.crowd2Ready then
			warn("[Audio] " .. tostring(problems[#problems]) .. ". The chant keeps the first crowd file's eight voices.")
			while #problems > before do
				table.remove(problems)
			end
			for key, speaker in speakers do
				if key ~= "player" then
					for _, sound in speaker.sounds do
						sound.SoundId = VoiceTakes.crowd.asset
					end
				end
			end
		end
	end
	if Audio.recorded.crowd2Ready then
		Audio.recorded.crowdReady = true
		for _, voice in VoiceTakes.crowd2.voices do
			crowdVoices[voice.name] = voice
		end
	else
		Audio.recorded.crowdReady = load("seat1", VoiceTakes.crowd.asset, "the crowd's file")
	end
	if #problems > 0 then
		Audio.recorded.failed = table.concat(problems, "; ")
		warn("[Audio] recorded voice: " .. Audio.recorded.failed .. ". The HUSS stays unvoiced and the chant instrumental (no text-to-speech).")
	end
end

local function buildRecorded()
	for _, voice in VoiceTakes.crowd.voices do
		crowdVoices[voice.name] = voice
	end
	local spec = SoundBank.recorded
	if VoiceTakes.player.asset then
		newSpeaker("player", SoundService, VoiceTakes.player.asset, sfxGroup, 3, spec.player.choke)
	end
	-- Crowd speakers play from the second crowd file when it is uploaded (it begins with the first,
	-- so the first's voices are where they were); checkRecorded falls back if it does not load.
	local crowdAsset = (VoiceTakes.crowd2 and VoiceTakes.crowd2.asset) or VoiceTakes.crowd.asset
	if crowdAsset then
		-- The player's drawn-out shout when the tank fills (a moment): the take's own voice, from
		-- the second crowd file, in the middle like the player's words.
		newSpeaker("playerShout", SoundService, crowdAsset, sfxGroup, 1, spec.player.choke)
		-- Each seat is a person in the crowd: a 3D sound at a guest, so the chant is as wide as the
		-- crowd and fades with distance like the music.
		local anchor = Instance.new("Part")
		anchor.Name = "ChantVoices"
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.CanTouch = false
		anchor.Transparency = 1
		anchor.Size = Vector3.new(0.2, 0.2, 0.2)
		anchor.Parent = workspace:FindFirstChild("ClientFX") or workspace
		local function spatialSpeaker(key: string, name: string, count: number, choke: number)
			local spot = Instance.new("Attachment")
			spot.Name = name
			spot.Parent = anchor
			speakerSpots[key] = spot
			local speaker = newSpeaker(key, spot, crowdAsset, crowdGroup, count, choke)
			for _, sound in speaker.sounds do
				sound.RollOffMode = Enum.RollOffMode.InverseTapered
				sound.RollOffMinDistance = spec.crowd.rollMin
				sound.RollOffMaxDistance = spec.crowd.rollMax
			end
			return spot
		end
		-- As many seats as the bigger of the two line-ups (the eight of `seats`, the clear mix's
		-- `ensemble`); a seat is a place in the crowd, its voice is chosen each beat.
		for index = 1, math.max(#spec.crowd.seats, #(spec.crowd.ensemble or {})) do
			seatSpots[index] = spatialSpeaker("seat" .. index, "seat" .. index, 2, spec.crowd.choke)
		end
		-- Guests shouting as they turn (CrowdReact), one word each, wherever they stand.
		for index = 1, spec.joins or 0 do
			spatialSpeaker("join" .. index, "join" .. index, 1, 0.02)
		end
	end
	task.spawn(checkRecorded)
end

-- Music -----------------------------------------------------------------------------------------------
-- The venue's music steps back to `level` of itself for `seconds`. Each `source` (default "show")
-- holds its own dip, and the deepest one going wins: a crowd chanting cannot undo a show-off's.
function Audio.musicDip(venueId: string?, level: number, seconds: number, source: string?)
	local host = hostOf(venueId)
	if host then
		host.dip(venueId or "party", level, seconds, source)
		return
	end
	local entry = venueTracks[venueId or "party"]
	if entry then
		entry.dips = entry.dips or {}
		entry.dips[source or "show"] = { level = level, untilTime = os.clock() + seconds }
	end
end

local function dipOf(entry, clock: number): number
	local level = 1
	if entry.dips then
		for source, dip in entry.dips do
			if clock < dip.untilTime then
				level = math.min(level, dip.level)
			else
				entry.dips[source] = nil
			end
		end
	end
	return level
end

-- A crowd turning: the venue's music winds down like a stopped tape over `seconds` and stays off
-- until Audio.musicResume (or the lock-in track, which resumes it).
function Audio.musicStop(venueId: string?, seconds: number?)
	local host = hostOf(venueId)
	if host then
		host.stop(venueId or "party", seconds)
		return
	end
	local entry = venueTracks[venueId or "party"]
	if not entry then
		return
	end
	local token = {}
	entry.stopToken = token
	entry.stopped = true
	local sound = entry.sound
	local length = seconds or 0.8
	task.spawn(function()
		local started = os.clock()
		while entry.stopToken == token do
			local k = math.clamp((os.clock() - started) / length, 0, 1)
			sound.PlaybackSpeed = 1 - 0.7 * k * k
			sound.Volume = entry.volume * (1 - k) * (1 - k)
			if k >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
		if entry.stopToken == token then
			sound.PlaybackSpeed = 1
			sound.Volume = 0
		end
	end)
end

function Audio.musicResume(venueId: string?)
	local host = hostOf(venueId)
	if host then
		host.resume(venueId or "party")
	end
	local entry = venueTracks[venueId or "party"]
	if entry then
		entry.stopToken = nil
		entry.stopped = false
		entry.sound.PlaybackSpeed = 1
	end
end

-- Record-scratch moment: a venue's music drops out for a beat, then comes back.
-- The venue's music makes room in the voices' range (its mids) while its crowd chants or cheers: a
-- carve, not only a dip, so the voices come through and the beat stays. `dB` of cut for `seconds`
-- (the deepest asked for meanwhile wins); it eases in and out.
function Audio.carve(venueId: string?, dB: number, seconds: number)
	local host = hostOf(venueId)
	if host then
		host.carve(venueId or "party", dB, seconds)
		return
	end
	local entry = venueTracks[venueId or "party"]
	if not entry then
		return
	end
	local clock = os.clock()
	if not entry.carveUntil or clock >= entry.carveUntil or dB >= (entry.carveTo or 0) then
		entry.carveTo = dB
	end
	entry.carveUntil = math.max(entry.carveUntil or 0, clock + seconds)
end

function Audio.duck(venueId: string?, seconds: number)
	local host = hostOf(venueId)
	if host then
		host.duck(venueId or "party", seconds)
		return
	end
	local entry = venueTracks[venueId or "party"]
	if entry then
		entry.duckUntil = os.clock() + seconds
	end
end

-- While a venue is locked in, its DJ plays the lock-in track. (The new host always hears of it, so
-- it knows even for a venue it does not own yet; the Sound here follows too, silent while hosted.)
function Audio.setLockedMode(venueId: string, enabled: boolean)
	if Audio.musicHost then
		Audio.musicHost.setLocked(venueId, enabled)
	end
	local entry = venueTracks[venueId]
	if not entry or entry.locked == enabled then
		return
	end
	entry.locked = enabled
	-- A track stopped by a crowd turning starts again with the new one.
	entry.stopToken = nil
	entry.stopped = false
	entry.sound.PlaybackSpeed = 1
	entry.sound.SoundId = asset(enabled and MUSIC.locked or MUSIC[entry.track])
	entry.sound.TimePosition = 0
	entry.sound:Play()
end

-- The lock-in's banner (Notifications): a lock-in the new host holds back while a whole crowd's
-- chant has the room drops in now.
function Audio.lockInMoment(venueId: string)
	local host = Audio.musicHost
	if host and host.lockInMoment then
		host.lockInMoment(venueId)
	end
end

-- Volumes (SETTINGS): Music, Effects, Crowd, 0 to 1, all at full unless the player changes them.
-- The older on/off switches for music and effects still count (off = silent).
local function applySettings()
	local settings = State.get("settings") or {}
	musicOn = settings.music ~= false
	sfxOn = settings.sfx ~= false
	busVolume.Music = musicOn and math.clamp(tonumber(settings.musicVolume) or 1, 0, 1) or 0
	busVolume.Effects = sfxOn and math.clamp(tonumber(settings.effectsVolume) or 1, 0, 1) or 0
	busVolume.Crowd = math.clamp(tonumber(settings.crowdVolume) or 1, 0, 1)
	if musicGroup then
		musicGroup.Volume = busVolume.Music
		sfxGroup.Volume = busVolume.Effects
		crowdGroup.Volume = busVolume.Crowd
		cheerGroup.Volume = busVolume.Crowd
		ballGroup.Volume = busVolume.Effects
	end
	for bus, fader in voiceBus do
		fader.Volume = busVolume[bus] or 1
	end
end

function Audio.busVolume(bus: string): number
	return busVolume[bus] or 1
end

-- How much of a place's walls the ball sounds in: 0 dry (the court, outdoors), 1 the alley (a
-- slap back off the walls, a short room). The voice is not on this group: it stays dry.
local ballRoomNow = -1
function Audio.ballRoom(amount: number)
	amount = math.clamp(amount, 0, 1)
	if not ballGroup or math.abs(amount - ballRoomNow) < 0.01 then
		return
	end
	ballRoomNow = amount
	local slap, room = ballGroup:FindFirstChild("Walls"), ballGroup:FindFirstChild("Room")
	local on = amount > 0.02
	slap.Enabled = on
	room.Enabled = on
	slap.WetLevel = -40 + 27 * amount -- -13 dB in the alley
	room.WetLevel = -40 + 25 * amount -- -15 dB
end

-- For the UI lab: how loud the ball and the player's voice are this frame, to measure when each is
-- actually heard. The meter on the voice is made the first time this is asked.
local voiceMeter
function Audio.levels(): (number, number, number)
	if not voiceMeter and voiceBus.Effects then
		voiceMeter = Instance.new("AudioAnalyzer")
		voiceMeter.Name = "Meter"
		voiceMeter.Parent = voiceFolder
		connect(voiceBus.Effects, voiceMeter)
	end
	local ball, ballHeard = 0, 0 -- the recording's loudness, and as heard (times Volume)
	local state = cueState.ball
	if state then
		for _, sound in state.sounds do
			ball = math.max(ball, sound.PlaybackLoudness)
			ballHeard = math.max(ballHeard, sound.PlaybackLoudness * sound.Volume)
		end
	end
	-- The recorded voice is a plain Sound: its loudness (0 to 1000), scaled near the meter's range.
	local voice = voiceMeter and voiceMeter.PeakLevel or 0
	local speaker = speakers.player
	if speaker then
		for _, sound in speaker.sounds do
			voice = math.max(voice, sound.PlaybackLoudness / 500)
		end
	end
	return ball, voice, ballHeard
end

-- For the UI lab: each voice's takes as loaded (where each word starts, how long it is).
function Audio.describeVoices(): string
	local recorded = Audio.recorded
	local lines = {
		string.format(
			"recorded: take %s, crowd %s%s",
			recorded.ready and "ready" or "not ready", recorded.crowdReady and "ready" or "not ready",
			recorded.failed and (" (" .. recorded.failed .. ")") or ""
		),
	}
	for name, entry in voiceTakes do
		local takes = {}
		for _, take in entry.takes do
			table.insert(takes, string.format("%s@%.3f+%.0fms/%.2fs", take.node.ClassName == "AudioPlayer" and "rec" or "tts", take.onset, take.beat * 1000, take.node.TimeLength))
		end
		table.insert(lines, string.format("%s %d/%d [%s]", name, #entry.takes, #entry.spec.takes, table.concat(takes, " ")))
	end
	table.sort(lines)
	return table.concat(lines, "; ")
end

function Audio.init()
	sfxGroup = Instance.new("SoundGroup")
	sfxGroup.Name = "SFX"
	sfxGroup.Parent = SoundService
	musicGroup = Instance.new("SoundGroup")
	musicGroup.Name = "Music"
	musicGroup.Parent = SoundService
	crowdGroup = Instance.new("SoundGroup")
	crowdGroup.Name = "Crowd"
	crowdGroup.Parent = SoundService
	-- A sibling, not a child: its volume is set to the Crowd volume times the duck, so it does not
	-- depend on how groups nest.
	cheerGroup = Instance.new("SoundGroup")
	cheerGroup.Name = "CrowdCheer"
	cheerGroup.Parent = SoundService
	-- The ball: the Effects volume, and the alley's walls when you are in it (Audio.ballRoom).
	ballGroup = Instance.new("SoundGroup")
	ballGroup.Name = "Ball"
	ballGroup.Parent = SoundService
	local slap = Instance.new("EchoSoundEffect")
	slap.Name = "Walls"
	slap.Delay = 0.075
	slap.Feedback = 0.18
	slap.DryLevel = 0
	slap.WetLevel = -40
	slap.Enabled = false
	slap.Parent = ballGroup
	local room = Instance.new("ReverbSoundEffect")
	room.Name = "Room"
	room.DecayTime = 0.7
	room.Density = 0.7
	room.Diffusion = 0.6
	room.DryLevel = 0
	room.WetLevel = -40
	room.Enabled = false
	room.Parent = ballGroup

	-- The voice graph: takes -> a fader per bus (-> a room for the crowd) -> the speakers.
	voiceFolder = Instance.new("Folder")
	voiceFolder.Name = "Voices"
	voiceFolder.Parent = SoundService
	voiceOut = Instance.new("AudioDeviceOutput")
	voiceOut.Parent = voiceFolder
	for _, bus in { "Effects", "Crowd" } do
		local fader = Instance.new("AudioFader")
		fader.Name = bus
		fader.Parent = voiceFolder
		voiceBus[bus] = fader
		if bus == "Crowd" then
			local room = Instance.new("AudioReverb")
			room.Name = "Room"
			pcall(function()
				room.DecayTime = 0.9
				room.WetLevel = -8
				room.DryLevel = 0
			end)
			room.Parent = voiceFolder
			connect(fader, room)
			connect(room, voiceOut)
		else
			connect(fader, voiceOut)
		end
	end
	-- The recorded voice: the player's speaker and the crowd's seats, loaded and checked now.
	-- (Text-to-speech is no longer made at the start: Audio.loadTts, for the sound lab.)
	buildRecorded()
	-- The cues are loaded before they are needed.
	task.spawn(function()
		local sounds = {}
		for name in SoundBank.cues do
			for _, sound in cueOf(name).sounds do
				table.insert(sounds, sound)
			end
		end
		pcall(function()
			ContentProvider:PreloadAsync(sounds)
		end)
	end)

	courtSound = makeSound(SoundService, MUSIC.court, 0, musicGroup)
	courtSound.Name = "CourtMusic"
	courtSound.Looped = true
	courtSound:Play()

	-- Each venue's track plays from its DJ booth in 3D.
	for _, venue in Venues.list do
		local spec = VENUE_MUSIC[venue.id]
		if spec then
			local emitter = Instance.new("Part")
			emitter.Name = venue.id .. "MusicEmitter"
			emitter.Anchored = true
			emitter.CanCollide = false
			emitter.CanQuery = false
			emitter.CanTouch = false
			emitter.Transparency = 1
			emitter.Size = Vector3.new(1, 1, 1)
			emitter.CFrame = CFrame.new(venue.musicEmitter)
			emitter.Parent = workspace:FindFirstChild("ClientFX") or workspace
			local sound = makeSound(emitter, MUSIC[spec.track], spec.volume, musicGroup)
			sound.Name = "Music"
			sound.Looped = true
			sound.RollOffMode = Enum.RollOffMode.InverseTapered
			sound.RollOffMinDistance = spec.minDistance
			sound.RollOffMaxDistance = spec.maxDistance
			local eq = Instance.new("EqualizerSoundEffect")
			eq.LowGain = 2
			eq.MidGain = 0
			eq.HighGain = 0
			eq.Parent = sound
			sound:Play()
			venueTracks[venue.id] = { sound = sound, eq = eq, volume = spec.volume, track = spec.track, locked = false, duckUntil = 0 }
		end
	end

	State.observe("settings", applySettings)
	applySettings()

	-- The clear mix's duck under each word of the chant (Audio.duckWord), every frame: the crowd's
	-- celebration and the music step back around the vowel and come straight back.
	RunService.Heartbeat:Connect(function()
		local amount = duckAmount(os.clock())
		if not Audio.wordDuck.enabled then
			amount = 0
		end
		Audio.duckNow = amount
		cheerGroup.Volume = busVolume.Crowd * (1 - (1 - Audio.wordDuck.cheer) * amount)
		musicGroup.Volume = busVolume.Music * (1 - (1 - Audio.wordDuck.music) * amount)
	end)

	-- UI clicks for every Kit.button.
	local Kit = require(script.Parent.UI.Kit)
	Kit.clickSound = function()
		Audio.play("click", { pitch = 0.95 + math.random() * 0.1 })
	end

	-- Distance mix: muffled bass from outside, the full track once you are in. The lonely loop
	-- fades in wherever no party reaches.
	local timer = 0
	RunService.Heartbeat:Connect(function(dt)
		timer += dt
		if timer < 0.1 then
			return
		end
		timer = 0
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local position = camera.CFrame.Position
		local clock = os.clock()
		local alone = 1
		local anyLocked = false
		local host = Audio.musicHost
		for id, entry in venueTracks do
			local muffle = WorldSpec.musicMuffle(id, position)
			alone = math.min(alone, muffle)
			anyLocked = anyLocked or entry.locked
			local sound = entry.sound
			if hostOf(id) then
				-- The new host plays this venue: this Sound waits, silent.
				sound.Volume = 0
				if sound.IsPlaying then
					sound:Pause()
				end
				continue
			elseif sound.IsPaused then
				sound:Resume()
			end
			local carve = (entry.carveUntil and clock < entry.carveUntil) and (entry.carveTo or 0) or 0
			entry.carveNow = (entry.carveNow or 0) + (carve - (entry.carveNow or 0)) * 0.35
			entry.eq.HighGain = -36 * muffle
			entry.eq.MidGain = -16 * muffle - entry.carveNow
			if not entry.stopped then
				local targetVolume = (clock < entry.duckUntil and 0.08 or entry.volume) * dipOf(entry, clock)
				sound.Volume += (targetVolume - sound.Volume) * (targetVolume < sound.Volume and 0.6 or 0.2)
			end
		end
		-- The lonely loop at the court: the previous soundscape's; this pass leaves the court to the
		-- ball and the night (the sound lab can bring it back: VenueMusic.courtMusic).
		local courtLevel = 0.3 * alone
		if host and host.mode == "new" then
			courtLevel = host.courtMusic and courtLevel or 0
			anyLocked = anyLocked or host.anyLocked()
		end
		courtSound.Volume = anyLocked and 0 or courtLevel
	end)
end

return Audio
