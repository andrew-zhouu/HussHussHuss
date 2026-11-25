-- ShowFeel: what a show-off and a converted crowd sound and look like around the move itself.
-- (The move's own sounds are its signature, in Moves.luau; the HUSS is HussFeel's.)
--
-- A show-off, in time:
--   start        the venue's music steps back, so the move has the room (Audio.musicDip)
--   the move     its signature (Moves), then the impact (ShowOffController: the hit, the record
--                scratch, the crowd's gasp)
--   the wave     each guest it reaches turns: a spark where they stand, and for the performer a run
--                of rising ticks keeping pace with the INSPIRED counter (never one sound per guest)
--   whole crowd  the music winds down like a stopped tape and the crowd's chant carries the room
--                until the lock-in track comes in (Notifications, venueLocked)
--
-- The chant: HUSS HUSS HUSS! on the venue's beat, one word of the take per beat, the big one on the
-- third. Each voice is the take said by a different person (the crowd voices rendered from it:
-- deeper and higher, other throats), standing at a guest, with a habit of its own against the beat,
-- so the crowd lands together but never on one millisecond. It fills in as the crowd converts:
--   a few        three voices of very different ranges, feet on every beat
--   about half   five voices, hands between the big beats
--   most         seven voices, a kick under the third
--   everyone     all eight; locked in, tighter and louder, on the lock-in track
-- Loudness grows as the square root of the voices, never in proportion. A crowd voice is a 3D
-- sound at its guest, so the chant is as wide as the crowd and fades with distance. With no recorded
-- voices (not loaded, or `chantVoice` "off") it is the same rhythm on feet, hands and the kick: the
-- instrumental fallback. The sound lab also has "single" (the take alone, one voice), "speed" (the
-- voices made the plain way, by playback speed) and "tts" (the chant before the recording).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Venues = require(game:GetService("ReplicatedStorage").Shared.Venues)

local Audio = require(script.Parent.Audio)
local Crowd = require(script.Parent.Crowd)
local ShowOffController = require(script.Parent.ShowOffController)
local SoundBank = require(script.Parent.SoundBank)
local VFX = require(script.Parent.VFX)

local ShowFeel = {}

ShowFeel.chantVoice = "ensemble" -- "ensemble" | "single" | "speed" | "tts" | "off" (the instrumental)
-- Which version of the crowd's sound (the sound lab compares them):
--   "clear"     (2026-11-25) the chant made recognizable: a core of three voices close to the take,
--               tight and leading, the rest of the ensemble around them; the celebration and the
--               music stepping back around each word (Audio.duckWord); the reactions' extras by
--               chance (Moments)
--   "new"       (2026-11-24, later) the audience pass: the chant made to be heard (`MIX`) and the
--               crowd's reactions (CrowdReact), every voice alike
--   "previous"  the chant exactly as it was before that, no reactions
ShowFeel.reactions = "clear"
-- The clear mix's ensemble: how many voices at most (6, 8, 10 or 12; above 8 needs the second
-- crowd file, VoiceTakes.crowd2, and falls back to 8 without it).
ShowFeel.ensembleSize = SoundBank.recorded.crowd.ensembleSize
-- How excited a venue's crowd is, 0..1 (CrowdReact sets this; the chant lifts with it).
ShowFeel.hypeOf = function(_venueId: string): number
	return 0
end
-- Told of every chant beat (CrowdReact): function(venueId, word, at, period, level, fraction, locked).
ShowFeel.onChantBeat = nil

-- Why the chant was not heard (measured in Studio, 2026-11-24): its voices waited for each guest's
-- second of shock to end; by then the venue's music was back at full level, and the chant dipped it
-- by under 2 dB for a small crowd; a small crowd's voices were scaled down twice (by its size and
-- by the distance to the camera, full volume only within 28 studs); and the words land on the
-- music's own kick. A five-guest chant sat about 13 dB under the music. The new mix answers each.
--
-- Why it was still not recognizable (Andrew, 2026-11-25; measured with `fx mask`, the chant against
-- everything else at the moment each word lands, a whole crowd chanting under two big reactions):
-- the celebration that pass added (cheers, call-outs, the bed) was only about 6 dB under the
-- words, and at worst over them; the music only 2 dB under. By reasoning, too: eight copies of one
-- contour moving in lockstep a few semitones apart blur into a chord, their hisses into one. The
-- clear mix (`ShowFeel.reactions` "clear") answers both; the duck under each word did most of it.
local MIX = {
	clear = { base = 0.75, grow = 0.25, rollMin = 55, turning = true, dip = 0.55, lockedDip = 0.25, carve = 9, lockedCarve = 6, clear = true },
	new = { base = 0.75, grow = 0.25, rollMin = 55, turning = true, dip = 0.55, lockedDip = 0.25, carve = 9, lockedCarve = 6 },
	previous = { base = 0.5, grow = 0.5, rollMin = nil, turning = false, dip = 0.4, lockedDip = 0.15, carve = 0, lockedCarve = 0 },
}
local function mix()
	return MIX[ShowFeel.reactions] or MIX.clear
end
ShowFeel.CHANT_RANGE = 240 -- studs: how far a chanting crowd carries
ShowFeel.lastChant = "" -- what the last chant beat played (the UI lab reads it)
ShowFeel.spent = 0 -- seconds of CPU this module has used, all told (the UI lab's `fx perf`)

local localPlayer = Players.LocalPlayer
local GOLD = Color3.fromRGB(255, 205, 70)

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

-- Sparks where a guest turns: one emitter, moved to each of them.
local spark = nil
local function buildSpark()
	local anchor = Instance.new("Part")
	anchor.Name = "ShowFeelFX"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Parent = VFX.folder()
	local spot = Instance.new("Attachment")
	spot.Parent = anchor
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Texture = VFX.TEXTURES.spark
	e.LightInfluence = 0
	e.LightEmission = 1
	e.Brightness = 2
	e.EmissionDirection = Enum.NormalId.Top
	e.SpreadAngle = Vector2.new(60, 60)
	e.Speed = NumberRange.new(9, 15)
	e.Drag = 4
	e.Acceleration = Vector3.new(0, -14, 0)
	e.Lifetime = NumberRange.new(0.3, 0.5)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 0.05) })
	e.Parent = spot
	return { anchor = anchor, spot = spot, emitter = e }
end

-- The performer's own show: whose ticks these are, and how many have turned so far.
local current = nil -- { venueId, untilTime, count, total, lastTick }

local function onNpcInspired(npc)
	local crowd = npc.crowd
	local venueId = crowd and crowd.venue and crowd.venue.id
	if spark and not VFX.quiet and npc.torso then
		local camera = workspace.CurrentCamera
		local near = not camera or (camera.CFrame.Position - npc.torso.Position).Magnitude < 160
		if near then
			spark.anchor.CFrame = CFrame.new(npc.torso.Position + Vector3.new(0, 1.2, 0))
			spark.emitter.Color = ColorSequence.new(Color3.new(1, 1, 1), crowd.venue and crowd.venue.color or GOLD)
			spark.emitter:Emit(VFX.count(5))
		end
	end
	if Audio.classic or not current or current.venueId ~= venueId or serverNow() > current.untilTime then
		return
	end
	-- Rising ticks: as fast as guests turn, but never closer than a sixteenth note apart.
	current.count += 1
	local clock = os.clock()
	if clock - current.lastTick >= 0.065 then
		current.lastTick = clock
		local k = math.min(current.count, 40)
		Audio.play("ding", { pitch = 0.85 + k * 0.03, volume = 0.55 })
	end
end

-- A show-off starts playing here.
local function onStarted(show)
	if Audio.classic then
		return
	end
	local info, venue = show.info, show.venue
	local now = serverNow()
	if show.loudness > 0.05 then
		-- The music steps back for the move, and comes up again with the crowd's reaction.
		Audio.musicDip(venue.id, show.isLocal and 0.4 or 0.6, math.max(0.3, show.impactAt - now + 0.15))
	end
	if show.isLocal then
		current = { venueId = venue.id, untilTime = info.t0 + info.duration + 1, count = 0, total = show.total, lastTick = 0 }
	end
	-- The crowd's moment: after an impact that turns a few or more, the music stays back while
	-- they cheer and the chant starts (it was coming straight back up, over them).
	if ShowFeel.reactions == "new" and info.inspired >= 3 and show.loudness > 0.05 then
		task.delay(math.max(0, show.impactAt - now), function()
			Audio.musicDip(venue.id, 0.45, 3.5, "reaction")
			Audio.carve(venue.id, 8, 4)
		end)
	end
	-- The whole crowd: the music gives out as the last of them turns.
	local schedule = show.schedule
	if show.total > 0 and info.inspired >= show.total and #schedule > 0 and show.loudness > 0.05 then
		local last = schedule[#schedule].time
		task.delay(math.max(0, last - now - 0.2), function()
			Audio.musicStop(venue.id, 0.9)
			Audio.cue("powerDown", { volume = show.loudness })
		end)
		-- The lock-in track brings it back (Notifications); if it never comes, the venue's own does.
		task.delay(math.max(0, info.t0 + info.duration - now) + 4, function()
			Audio.musicResume(venue.id)
		end)
	end
end

-- The chant ----------------------------------------------------------------------------------------
local lastBeat = {} -- [venue id] = the last beat index chanted

-- How many of the crowd's voices chant, by how much of the crowd has turned (SoundBank sizes).
local function seatsFor(fraction: number, locked: boolean): number
	local spec = SoundBank.recorded.crowd
	if not locked then
		for _, step in spec.sizes do
			if fraction < step[1] then
				return step[2]
			end
		end
	end
	return #spec.seats
end

-- The clear mix's line-up as it stands: the ensemble in order, those whose file has loaded, up to
-- the chosen size.
local function lineUp(): { any }
	local list = {}
	for _, person in SoundBank.recorded.crowd.ensemble do
		if #list >= ShowFeel.ensembleSize then
			break
		end
		if Audio.crowdVoice(person.voice) then
			table.insert(list, person)
		end
	end
	return list
end
ShowFeel.lineUp = lineUp

-- The clear mix's voices for one beat. The core (the take and two voices close to it) say the
-- beat's own word, tight together and leading; the rest of the ensemble say it around them, looser
-- and softer, some of them with another of the take's words (the same word said a little
-- differently, so no two contours move in lockstep), their hiss cut short so it does not wash. The
-- word's moment goes to Audio.duckWord: the celebration and the music step back around it.
local function clearVoices(venueId: string, word: number, at: number, fraction: number, locked: boolean): number
	local spec = SoundBank.recorded.crowd
	local mode = ShowFeel.chantVoice
	local m = mix()
	local people = lineUp()
	local count = #people
	if mode == "single" then
		count = 1
	elseif not locked then
		for _, step in spec.ensembleShare do
			if fraction < step[1] then
				count = math.max(math.min(3, #people), math.min(#people, math.floor(#people * step[2] + 0.5)))
				break
			end
		end
	end
	local spots = Crowd.chantSpots(venueId, count, true)
	if #spots == 0 or count == 0 then
		return 0
	end
	local loud = spec.volume * (m.base + m.grow * fraction) * (locked and 1.15 or 1) * (1 + 0.3 * ShowFeel.hypeOf(venueId))
	-- Shares of the loudness: the core weighs more, and the total stays `loud` however many chant.
	local weights, power = {}, 0
	for k = 1, count do
		local person = people[k]
		weights[k] = person.gain * (person.core and spec.core.weight or spec.extras.weight)
		power += weights[k] * weights[k]
	end
	local norm = 1 / math.sqrt(math.max(power, 1e-6))
	local lead = Audio.crowdVoice("lead")
	local said = 0
	for k = 1, count do
		local person = people[k]
		local voice = Audio.crowdVoice(person.voice)
		local pitch = 1
		if mode == "speed" or mode == "single" then
			-- The take itself, made higher or lower by playback speed alone (the plain way).
			pitch = mode == "speed" and 2 ^ ((voice and voice.pitch or 0) / 12) or 1
			voice = lead
		end
		if voice then
			Audio.seatAt(k, spots[(k - 1) % #spots + 1])
			local looseness = person.core and spec.core.tight or spec.extras.loose
			local habit = (person.late + (math.random() * 2 - 1) * spec.jitter) * looseness * (locked and 0.6 or 1)
			local saying = word
			if not person.core and math.random() < spec.extras.otherWord then
				saying = word == 3 and 1 or (word == 1 and 2 or 1)
			end
			if Audio.say("seat" .. k, voice.words[saying], {
				at = math.max(0, at + habit),
				volume = loud * weights[k] * norm * (word == 3 and person.stress or 1),
				pitch = pitch * (1 + (math.random() - 0.5) * 0.012),
				rollMin = m.rollMin,
				trim = not person.core and spec.extras.trim or nil,
				trace = false,
			}) then
				said += 1
			end
		end
	end
	if said > 0 then
		Audio.duckWord(os.clock() + at)
	end
	return said
end

-- The crowd's voices for one beat: word `word` of the take (1, 2, 3), its beat landing `at`
-- seconds from now. Returns how many said it.
local function chantVoices(venueId: string, word: number, at: number, fraction: number, locked: boolean): number
	local spec = SoundBank.recorded.crowd
	local mode = ShowFeel.chantVoice
	local m = mix()
	if m.clear then
		return clearVoices(venueId, word, at, fraction, locked)
	end
	local count = mode == "single" and 1 or seatsFor(fraction, locked)
	local spots = Crowd.chantSpots(venueId, count, m.turning)
	if #spots == 0 then
		return 0
	end
	-- Louder as the crowd grows, but as the square root of its voices: never a wall. An excited
	-- crowd (hype) lifts it a little more.
	local lift = m.turning and (1 + 0.3 * ShowFeel.hypeOf(venueId)) or 1
	local loud = spec.volume * (m.base + m.grow * fraction) * (locked and 1.15 or 1) * lift / math.sqrt(count)
	local lead = Audio.crowdVoice("lead")
	local said = 0
	for seat = 1, count do
		local person = spec.seats[seat]
		local voice = Audio.crowdVoice(person.voice)
		local pitch = 1
		if mode == "speed" or mode == "single" then
			-- The take itself, made higher or lower by playback speed alone (the plain way).
			pitch = mode == "speed" and 2 ^ ((voice and voice.pitch or 0) / 12) or 1
			voice = lead
		end
		if voice then
			Audio.seatAt(seat, spots[(seat - 1) % #spots + 1])
			local habit = (person.late + (math.random() * 2 - 1) * spec.jitter) * (locked and 0.6 or 1)
			if Audio.say("seat" .. seat, voice.words[word], {
				at = math.max(0, at + habit),
				volume = loud * person.gain * (word == 3 and person.stress or 1),
				pitch = pitch * (1 + (math.random() - 0.5) * 0.012),
				rollMin = m.rollMin or spec.rollMin,
				trace = false,
			}) then
				said += 1
			end
		end
	end
	return said
end

local function chantBeat(venueId: string, beatIndex: number, period: number, beatStart: number, level: number, fraction: number, locked: boolean)
	local big = beatIndex % 3 == 2
	local word = beatIndex % 3 + 1 -- HUSS, HUSS, HUSS!: the big word on the big beat
	-- Each guest's ball hits the floor a third of a pump into their beat (Crowd hussPose), give or
	-- take their own looseness: the chant lands there.
	local contact = beatStart + period * (locked and 0.3 or 0.3 - Crowd.HUSS_LOOSENESS * 0.5)
	local at = math.max(0, contact - serverNow())
	local played = {}
	local function cue(name: string, volume: number)
		if Audio.cue(name, { volume = volume * level, delay = at }) then
			table.insert(played, name)
		end
	end
	cue("stomp", (big and 1 or 0.7) * (0.55 + 0.45 * fraction))
	if fraction >= 0.25 and not big then
		cue("clap", 0.45 + 0.55 * fraction)
	end
	local mode = ShowFeel.chantVoice
	local recorded = (mode == "ensemble" or mode == "single" or mode == "speed") and Audio.recorded.crowdReady
	local tts = mode == "tts" and Audio.voicesReady
	if big and (fraction >= 0.6 or locked or not (recorded or tts)) then
		cue("crowdKick", 0.8 + 0.2 * fraction)
	end
	if recorded then
		local said = chantVoices(venueId, word, at, fraction, locked)
		if said > 0 then
			table.insert(played, string.format("%s x%d", mode, said))
		end
	elseif tts and (big or locked) then
		-- The chant before the recording: text-to-speech on the third beat (every beat locked in).
		local people = math.clamp(math.ceil(fraction * 5), 1, 5)
		if locked and not big then
			people = 3
		end
		if Audio.voice("chant", { at = at, count = people, spread = 0.025, volume = (big and 1 or 0.7) * (0.55 + 0.45 * fraction) * level }) then
			table.insert(played, "tts x" .. people)
		end
	elseif big then
		-- Instrumental: the hands carry the third beat.
		cue("clap", 0.6 + 0.4 * fraction)
	end
	ShowFeel.lastChant = string.format("%s beat %d%s: %s", venueId, word, locked and " locked" or "", table.concat(played, " + "))
	-- The venue's music makes room for its crowd (less for the lock-in track, which is theirs): a
	-- dip, and (new mix) a cut in the voices' range, so they come through without being louder.
	local m = mix()
	local presence = math.min(1, level * ((m.turning and 0.5 or 0.3) + fraction))
	Audio.musicDip(venueId, 1 - (locked and m.lockedDip or m.dip) * presence, period * 1.5, "chant")
	local carve = (locked and m.lockedCarve or m.carve) * presence
	if carve > 0 and (recorded or tts) then
		Audio.carve(venueId, carve, period * 1.5)
	end
	if ShowFeel.onChantBeat then
		ShowFeel.onChantBeat(venueId, word, at, period, level, fraction, locked)
	end
end

local function updateChant()
	if Audio.classic then
		return
	end
	local now = serverNow()
	-- Only the nearest chanting crowd: two at once would be two rhythms.
	local best, bestDistance = nil, ShowFeel.CHANT_RANGE
	for _, venue in Venues.list do
		local distance = Crowd.distance(venue.id)
		if Crowd.inspiredCount(venue.id) >= 3 and distance < bestDistance then
			best, bestDistance = venue, distance
		end
	end
	if not best then
		return
	end
	local period = 60 / Crowd.bpm(best.id)
	local beatIndex = math.floor(now / period)
	if lastBeat[best.id] == beatIndex then
		return
	end
	local first = lastBeat[best.id] == nil or beatIndex - lastBeat[best.id] > 1
	lastBeat[best.id] = beatIndex
	if first and now - beatIndex * period > period * 0.25 then
		return -- joined late in a beat: start on the next one
	end
	local level = math.clamp(1 - bestDistance / ShowFeel.CHANT_RANGE, 0, 1)
	if level < 0.04 then
		return
	end
	local locked = Crowd.isTownSync(best.id)
	chantBeat(best.id, beatIndex, period, beatIndex * period, level, Crowd.inspiredFraction(best.id), locked)
end

-- Counts the time a handler takes into ShowFeel.spent.
local function timed(handler)
	return function(...)
		local began = os.clock()
		handler(...)
		ShowFeel.spent += os.clock() - began
	end
end

function ShowFeel.init()
	spark = buildSpark()
	Crowd.npcInspired:Connect(timed(onNpcInspired))
	ShowOffController.started:Connect(timed(onStarted))
	RunService.Heartbeat:Connect(timed(updateChant))
end

return ShowFeel
