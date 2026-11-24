-- Sound effects, voices and music: one mixer.
--
-- Every asset here comes from Roblox's licensed libraries (Pro Sound Effects, APM Music,
-- DistroKid via the Creator Store), found with AssetService:SearchAudio and filtered to those
-- official accounts. Nothing is taken from the original meme video. The palette of designed cues
-- and voices is data, in SoundBank.luau.
--
-- Three buses, one volume control each in SETTINGS: Music, Effects (the player's own sounds and the
-- interface) and Crowd. Cues (Audio.cue) are sounds made of variants played without repeating;
-- voices (Audio.voice) run through Roblox's audio graph, because text-to-speech only plays there.
--
-- Music tells the story on its own: wherever you train you hear a lonely lo-fi loop while the
-- nearest venue's track thumps, muffled, through the night (or through the club's wall); it opens
-- up as you walk in. Every venue plays its own track from its own DJ booth. A show-off dips it; a
-- crowd turning stops it like a tape (Audio.musicDip, Audio.musicStop).

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Venues = require(ReplicatedStorage.Shared.Venues)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local SoundBank = require(script.Parent.SoundBank)
local State = require(script.Parent.State)

local Audio = {}

-- The sounds the game had before the sound pass of 2026-11-24 (the HUSS's exhale, the crowd's
-- chant, a ding for every guest a show-off converts). They stay one switch away: true until
-- HussFeel and ShowFeel start (so if either fails, the game still sounds as it did), and the UI
-- lab flips it to compare (`fx mode classic`).
Audio.classic = true
Audio.voicesReady = false -- the voice takes have loaded (text-to-speech is made when the game starts)
Audio.voiceFailed = false -- ... or could not be made: the voice layer stays silent, the breath plays
Audio.trace = nil -- for the UI lab: function(kind, name) called for every cue and voice played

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
local sfxGroup, musicGroup, crowdGroup
local courtSound
local venueTracks = {} -- [venue id] = { sound, eq, volume, track, locked, duckUntil, dips, stopped, stopToken }
local musicOn, sfxOn = true, true
local busVolume = { Music = 1, Effects = 1, Crowd = 1 }
local function groupOf(bus: string?)
	return bus == "Crowd" and crowdGroup or (bus == "Music" and musicGroup or sfxGroup)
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

-- Music -----------------------------------------------------------------------------------------------
-- The venue's music steps back to `level` of itself for `seconds`. Each `source` (default "show")
-- holds its own dip, and the deepest one going wins: a crowd chanting cannot undo a show-off's.
function Audio.musicDip(venueId: string?, level: number, seconds: number, source: string?)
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
	local entry = venueTracks[venueId or "party"]
	if entry then
		entry.stopToken = nil
		entry.stopped = false
		entry.sound.PlaybackSpeed = 1
	end
end

-- Record-scratch moment: a venue's music drops out for a beat, then comes back.
function Audio.duck(venueId: string?, seconds: number)
	local entry = venueTracks[venueId or "party"]
	if entry then
		entry.duckUntil = os.clock() + seconds
	end
end

-- While a venue is locked in, its DJ plays the lock-in track.
function Audio.setLockedMode(venueId: string, enabled: boolean)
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
	end
	for bus, fader in voiceBus do
		fader.Volume = busVolume[bus] or 1
	end
end

function Audio.busVolume(bus: string): number
	return busVolume[bus] or 1
end

-- For the UI lab: how loud the ball and the player's voice are this frame, to measure when each is
-- actually heard. The meter on the voice is made the first time this is asked.
local voiceMeter
function Audio.levels(): (number, number)
	if not voiceMeter and voiceBus.Effects then
		voiceMeter = Instance.new("AudioAnalyzer")
		voiceMeter.Name = "Meter"
		voiceMeter.Parent = voiceFolder
		connect(voiceBus.Effects, voiceMeter)
	end
	local ball = 0
	local state = cueState.ball
	if state then
		for _, sound in state.sounds do
			ball = math.max(ball, sound.PlaybackLoudness)
		end
	end
	return ball, voiceMeter and voiceMeter.PeakLevel or 0
end

-- For the UI lab: each voice's takes as loaded (where each word starts, how long it is).
function Audio.describeVoices(): string
	local lines = {}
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
	-- The voices are made in the background, the player's first, one at a time.
	task.spawn(function()
		local loaded = 0
		for _, name in { "huss", "hussBig", "chant" } do
			loaded += loadVoice(name) or 0
		end
		Audio.voicesReady = loaded > 0
		Audio.voiceFailed = loaded == 0
	end)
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
		for id, entry in venueTracks do
			local muffle = WorldSpec.musicMuffle(id, position)
			entry.eq.HighGain = -36 * muffle
			entry.eq.MidGain = -16 * muffle
			alone = math.min(alone, muffle)
			anyLocked = anyLocked or entry.locked
			if not entry.stopped then
				local targetVolume = (clock < entry.duckUntil and 0.08 or entry.volume) * dipOf(entry, clock)
				local sound = entry.sound
				sound.Volume += (targetVolume - sound.Volume) * (targetVolume < sound.Volume and 0.6 or 0.2)
			end
		end
		courtSound.Volume = anyLocked and 0 or 0.3 * alone
	end)
end

return Audio
