-- Sound effects and music.
--
-- Every asset here comes from Roblox's licensed libraries (Pro Sound Effects, APM Music,
-- DistroKid via the Creator Store), found with AssetService:SearchAudio and filtered to those
-- official accounts. Nothing is taken from the original meme video.
--
-- Music tells the story on its own: wherever you train you hear a lonely lo-fi loop while the
-- nearest venue's track thumps, muffled, through the night (or through the club's wall); it opens
-- up as you walk in. Every venue plays its own track from its own DJ booth.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Venues = require(ReplicatedStorage.Shared.Venues)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local State = require(script.Parent.State)

local Audio = {}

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
	gasp = { id = 9114013034, volume = 0.6, voices = 1 }, -- "Crowd Reaction 2" - startled "Oh!" (Pro Sound Effects)
	cheer = { id = 9113137529, volume = 0.55, voices = 1 }, -- "Applause Nightclub 1" (Pro Sound Effects)
	roar = { id = 9120975204, volume = 0.5, voices = 1 }, -- "Wrestling Crowd 2" - cheers (Pro Sound Effects)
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
local sfxGroup, musicGroup
local courtSound
local venueTracks = {} -- [venue id] = { sound, eq, volume, track, locked, duckUntil }
local musicOn, sfxOn = true, true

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

-- options: pitch (PlaybackSpeed), volume (multiplier)
function Audio.play(name: string, options)
	if not sfxOn then
		return
	end
	local spec = SOUNDS[name]
	if not spec or spec.id == 0 then
		return
	end
	local pool = pools[name]
	if not pool then
		pool = { voices = {}, cursor = 0 }
		for _ = 1, spec.voices or 2 do
			table.insert(pool.voices, makeSound(SoundService, spec.id, spec.volume, sfxGroup))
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
	entry.sound.SoundId = asset(enabled and MUSIC.locked or MUSIC[entry.track])
	entry.sound.TimePosition = 0
	entry.sound:Play()
end

local function applySettings()
	local settings = State.get("settings") or {}
	musicOn = settings.music ~= false
	sfxOn = settings.sfx ~= false
	if musicGroup then
		musicGroup.Volume = musicOn and 1 or 0
	end
end

function Audio.init()
	sfxGroup = Instance.new("SoundGroup")
	sfxGroup.Name = "SFX"
	sfxGroup.Parent = SoundService
	musicGroup = Instance.new("SoundGroup")
	musicGroup.Name = "Music"
	musicGroup.Parent = SoundService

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
			local targetVolume = clock < entry.duckUntil and 0.08 or entry.volume
			local sound = entry.sound
			sound.Volume += (targetVolume - sound.Volume) * (targetVolume < sound.Volume and 0.9 or 0.25)
		end
		courtSound.Volume = anyLocked and 0 or 0.3 * alone
	end)
end

return Audio
