-- VenueMusic: the venues' DJs (the venue audio pass, 2026-11-25). Replaces the venue music in
-- Audio.luau, which stays as the previous soundscape one switch away (`VenueMusic.setMode`), and
-- takes over by itself for a venue whose new track cannot load.
--
-- Each venue plays one track at a time from MusicBank on its decks (a change of track crossfades)
-- through the DJ's chain (an echo, a high-pass, a low-pass), a cut in the voices' range while its
-- crowd chants (Audio.carve), and then two ways out, crossfaded by where you are (smoothed, so a
-- camera on a threshold never flickers between them):
--   in the room   plain stereo, the track as it was made, with more low end on the dance floor
--   outside       a 3D sound from where the venue is, through a low-pass: through the club's walls
--                 only the bass, more of it at the entrance or the stage door; across the night
--                 from the party, the highs fading with distance
--
-- Every client plays the same bar at the same moment: a track's position is the server's clock
-- round its loop. At OVERTIME a track within 3 % of the chant's tempo plays at the chant's tempo,
-- its beat on the chant's words (`tempoLock`), so the chant becomes part of the track; the HUSS
-- and the chant keep their own tempo (Andrew, 2026-11-25). The dancers and the lights move to the
-- music's beat (Crowd.danceBeatOf, WorldFX.beatOf).
--
-- What the DJs do:
--   the party   a show-off: the music dips for the move (ShowFeel) and loses its highs; the impact:
--               the DJ grabs the record; a crowd's reaction holds the music down for 3.5 s, the
--               voices' range cut; then the chant
--   OVERTIME    the move: the DJ thins the track out (a high-pass rising under it); the impact:
--               the beat drops out (one of four breakdowns, never the same twice running) and the
--               chant has the room; two to four bars later, on the bar, he brings it back and the
--               floor cheers. The whole crowd: the record stops dead (ShowFeel) until the lock-in
--               drops in. Now and then between show-offs, a filter build into a new phrase.
--   both        the lock-in: AURA = ∞ dropped in on its drop. The DJ reacts (Crowd.setDjGesture):
--               a hand up on a build, both hands to the decks on a cut, a cup to his ear through a
--               breakdown, hands up on a drop, a fist with the crowd's big HUSS.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Venues = require(ReplicatedStorage.Shared.Venues)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local Audio = require(script.Parent.Audio)
local Crowd = require(script.Parent.Crowd)
local Moments = require(script.Parent.Moments)
local MusicBank = require(script.Parent.MusicBank)
local ShowFeel = require(script.Parent.ShowFeel)
local ShowOffController = require(script.Parent.ShowOffController)
local WorldFX = require(script.Parent.WorldFX)

local VenueMusic = {}

VenueMusic.mode = "new" -- "new" | "previous" (Audio's venue music, the lonely loop at the court)
VenueMusic.choice = {} -- [venue id] = the track key playing (the sound lab switches it)
for venueId, list in MusicBank.playlists do
	VenueMusic.choice[venueId] = list[1]
end
VenueMusic.rotation = false -- the playlist turns over every MusicBank.ROTATE s (off until approved)
VenueMusic.tempoLock = true -- OVERTIME's track at the chant's tempo when within LOCK_RANGE
VenueMusic.courtMusic = false -- the lonely loop at the court (the previous soundscape's)
VenueMusic.djMoves = true -- the DJ's own filter builds between show-offs
VenueMusic.forceStyle = nil -- the sound lab: this breakdown every time ("filter", "cut", "echo", "lowpass")
VenueMusic.log = {} -- the DJs' last decisions, newest last (the sound lab shows them)
VenueMusic.failed = {} -- [track key] = why it did not load
VenueMusic.spent = 0 -- seconds of CPU, all told (the sound lab's perf)
-- A Sound's PlaybackLoudness against an AudioAnalyzer's RmsLevel for the same audio, to compare the
-- music with the chant in `fx mask` and `fx watch` (measured in Studio, see the Playtest Log).
VenueMusic.LOUDNESS_PER_RMS = 1000

local LOCK_RANGE = 0.03
local XFADE = 1.2 -- seconds, a change of track
local IDLE_AFTER = 3 -- seconds out of earshot before a venue's decks stop

local venues = {} -- [venue id] = state
local deviceOut, listener, listenerMeter
local folder

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

local function note(text: string)
	table.insert(VenueMusic.log, text)
	while #VenueMusic.log > 8 do
		table.remove(VenueMusic.log, 1)
	end
end

local function wire(source: Instance, target: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance = source
	w.TargetInstance = target
	w.Parent = target
	return w
end

local function node(class: string, name: string, parent: Instance, props)
	local n = Instance.new(class)
	n.Name = name
	for key, value in props or {} do
		n[key] = value
	end
	n.Parent = parent
	return n
end

local function expLerp(a: number, b: number, k: number): number
	return math.exp(math.log(a) + (math.log(b) - math.log(a)) * k)
end

-- The clock ----------------------------------------------------------------------------------------
-- A track's clock at a venue: { key, track, beat (track seconds per beat), speed, period (real
-- seconds per beat), epoch (server time of a bar line), from, to, beats (the loop), bar0 }.
local function timingOf(venueId: string, key: string)
	local track = MusicBank.tracks[key]
	if not track then
		return nil
	end
	local beat = 60 / track.bpm
	local t = { key = key, track = track, beat = beat, speed = 1, epoch = 0 }
	if track.checked and track.loop then
		t.bar0 = track.loop[1]
		t.from = track.first + (track.loop[1] - 1) * 4 * beat
		t.to = track.first + (track.loop[2] - 1) * 4 * beat
		t.beats = (track.loop[2] - track.loop[1]) * 4
	end
	if VenueMusic.tempoLock and venueId == "overtime" and t.beats and key ~= MusicBank.lockIn then
		local speed = Crowd.bpm(venueId) / track.bpm
		if math.abs(speed - 1) <= LOCK_RANGE then
			t.speed = speed
		end
	end
	t.period = beat / t.speed
	t.locked = t.speed ~= 1
	if t.locked then
		-- Its beat where the chant's words land (ShowFeel: this far into each of the chant's beats).
		t.epoch = (0.3 - Crowd.HUSS_LOOSENESS * 0.5) * t.period
	end
	return t
end

local function beatsAt(t, now: number): number
	return (now - t.epoch) / t.period
end

local function positionAt(t, now: number, length: number?): number
	if not t.beats then
		return now % math.max(length or 1, 1)
	end
	return t.from + (beatsAt(t, now) % t.beats) * t.beat
end

-- The server time of the first bar line at or after `time`.
local function barAfter(t, time: number): number
	if not t or not t.beats then
		return time
	end
	return t.epoch + math.ceil(beatsAt(t, time) / 4 - 1e-6) * 4 * t.period
end

local function barOf(t, now: number): number?
	if not t or not t.beats then
		return nil
	end
	return t.bar0 + math.floor((beatsAt(t, now) % t.beats) / 4)
end

-- Decks ---------------------------------------------------------------------------------------------
local function newDeck(v, name: string)
	local player = node("AudioPlayer", name, v.folder, { Looping = true, Volume = 1 })
	local fader = node("AudioFader", name .. "Fader", v.folder, { Volume = 0 })
	wire(player, fader)
	wire(fader, v.pre)
	return { player = player, fader = fader, key = nil, timing = nil, level = 0, target = 0, ready = false }
end

-- Puts track `key` on a deck, with the clock `timing`, and starts it where every client has it.
-- `done(ok)`, if given, is called the moment the track is ready (or failed), in the same frame,
-- unless a later load on this deck has replaced it.
local function load(v, deck, key: string, timing, done: ((boolean) -> ())?)
	local track = MusicBank.tracks[key]
	deck.key = key
	deck.timing = timing
	deck.ready = false
	deck.drift = nil
	local token = {}
	deck.token = token
	local player = deck.player
	player:Stop()
	local asset = "rbxassetid://" .. tostring(track.id)
	if player.Asset ~= asset then
		player.Asset = asset
	end
	player.PlaybackSpeed = timing.speed
	player.LoopRegion = timing.beats and NumberRange.new(timing.from, timing.to) or NumberRange.new(0, 60000)
	task.spawn(function()
		local started = os.clock()
		while not player.IsReady and os.clock() - started < 12 do
			task.wait(0.1)
		end
		if deck.token ~= token then
			return
		end
		if not player.IsReady then
			VenueMusic.failed[key] = string.format("%s (%d) did not load in 12 s: moderation, permission or the network", track.title, track.id)
			warn("[VenueMusic] " .. VenueMusic.failed[key])
			if done then
				done(false)
			end
			return
		end
		VenueMusic.failed[key] = nil
		deck.length = player.TimeLength
		deck.ready = true
		deck.lastSync = os.clock()
		-- A venue out of earshot (its decks resting) loads, but plays only when it is heard again
		-- (startVenue): before, a track chosen then played on at no volume, never stopped.
		if not v.idle and VenueMusic.mode == "new" then
			player.TimePosition = positionAt(timing, serverNow() + 0.02, deck.length)
			player:Play()
		end
		-- The venue is this module's from the moment its track is ready (Audio's goes quiet).
		if v.decks[v.live] == deck then
			v.started = true
		end
		if done then
			done(true)
		end
	end)
end

local function liveDeck(v)
	return v.decks[v.live]
end

local function liveTiming(v)
	local deck = liveDeck(v)
	return deck and deck.timing
end

-- The DJ's chain: gliding its settings ------------------------------------------------------------
local LOG_PARAMS = { hp = true, lp = true }
local NEUTRAL = { hp = 20, lp = 20000, pre = 1, echoWet = -80, level = 1 }

local function ramp(v, param: string, to: number, seconds: number?)
	v.ramps[param] = { from = v.fx[param], to = to, start = os.clock(), length = math.max(seconds or 0, 0.001) }
end

local function neutral(v, seconds: number)
	for param, value in NEUTRAL do
		ramp(v, param, value, seconds)
	end
end

local function gesture(v, name: string?, seconds: number?)
	Crowd.setDjGesture(v.id, name, seconds)
end

-- A plan is a show-off's (or a DJ move's) scheduled steps; a new one cancels the last.
local function newPlan(v)
	local token = {}
	v.plan = token
	return token
end

local function at(v, token, time: number, fn)
	task.delay(math.max(0, time - serverNow()), function()
		if v.plan == token then
			fn()
		end
	end)
end

local function cancelPlan(v, seconds: number?)
	v.plan = nil
	v.breakdown = nil
	neutral(v, seconds or 0.25)
end

-- The dance floor cheering (a drop, the beat coming back).
local function floorCheer(v, level: number)
	local venue = v.venue
	local center = venue.floorCenter
	local function spot()
		return center + Vector3.new((math.random() - 0.5) * 40, 3, (math.random() - 0.5) * 26)
	end
	Audio.cueAt("cheer", spot(), { volume = 0.55 * level })
	if math.random() < 0.7 then
		Audio.cueAt("whoop", spot(), { volume = 0.5 * level, delay = 0.12 + math.random() * 0.2 })
	end
end

-- Breakdowns: which, and how long --------------------------------------------------------------------
local function barsFor(fraction: number): number
	for _, step in MusicBank.breakdownBars do
		if fraction < step[1] then
			return step[2]
		end
	end
	return 4
end

local BREAKDOWN_MOMENT = { chance = 1, cooldown = 0, priority = 0, length = 0.1, variants = {} }
for _, style in MusicBank.breakdowns do
	table.insert(BREAKDOWN_MOMENT.variants, {
		name = style.name,
		weight = style.weight,
		when = style.min and function(ctx)
			return ctx.fraction >= style.min
		end or nil,
	})
end

local function pickStyle(fraction: number): string
	if VenueMusic.forceStyle then
		return VenueMusic.forceStyle
	end
	return Moments.rollWith("breakdown", BREAKDOWN_MOMENT, { fraction = fraction }, { quiet = true, scale = 1 }) or "filter"
end

-- The beat drops out at `startAt` and (unless `comeBack` is false: the whole crowd, whose record
-- stops) comes back on the bar `bars` later.
local function breakdown(v, token, startAt: number, fraction: number, style: string, comeBack: boolean)
	local t = liveTiming(v)
	local period = t and t.period or 60 / Crowd.bpm(v.id)
	local barLength = 4 * period
	local bars = barsFor(fraction)
	v.breakdown = { style = style, since = startAt }
	note(string.format("%s: breakdown %s, %d bars", v.id, style, comeBack and bars or 0))
	gesture(v, "reach", 1.0)
	if style == "filter" then
		ramp(v, "hp", 600 + math.random() * 250, 0.3)
	elseif style == "cut" then
		ramp(v, "pre", 0, 0.03)
		at(v, token, startAt + barLength, function()
			v.ramps.hp = nil
			v.fx.hp = 650
			ramp(v, "pre", 0.85, 0.5)
		end)
	elseif style == "echo" then
		v.echo.DelayTime = period
		v.echo.Feedback = 0.5
		ramp(v, "echoWet", 0, 0.02)
		ramp(v, "pre", 0, 0.12)
		at(v, token, startAt + barLength * 1.5, function()
			ramp(v, "echoWet", -80, 0.6)
			v.ramps.hp = nil
			v.fx.hp = 650
			ramp(v, "pre", 0.85, 0.6)
		end)
	else -- lowpass
		ramp(v, "lp", 300, 0.5)
	end
	at(v, token, startAt + 1.0, function()
		gesture(v, "headphones", comeBack and (bars * barLength) or 30)
	end)
	if not comeBack then
		return
	end
	local backAt = t and barAfter(t, startAt + bars * barLength - 0.1) or startAt + bars * barLength
	local buildAt = backAt - barLength
	at(v, token, buildAt, function()
		gesture(v, "raise", barLength + 0.3)
		ramp(v, "echoWet", -80, 0.2)
		if style == "lowpass" then
			ramp(v, "lp", 9000, barLength * 0.95)
		else
			ramp(v, "hp", 1500, barLength * 0.95)
			ramp(v, "pre", 1, barLength * 0.5)
		end
		if v.insideNow > 0.5 then
			Audio.play("rise", { volume = 0.3, pitch = 3 / barLength })
		end
	end)
	at(v, token, backAt, function()
		neutral(v, 0.02)
		gesture(v, "hype", barLength * 1.2)
		floorCheer(v, 0.6 + 0.4 * fraction)
		v.breakdown = nil
		v.plan = nil
		note(v.id .. ": the beat back")
	end)
end

-- Show-offs --------------------------------------------------------------------------------------------
local function partyShow(v, show, fraction: number)
	local info = show.info
	local token = newPlan(v)
	-- The move: the highs pull back too, so the move has the room.
	ramp(v, "lp", 3000, 0.5)
	at(v, token, show.impactAt, function()
		ramp(v, "lp", 20000, 0.35)
		if info.inspired > 0 then
			gesture(v, "reach", 1.1) -- the DJ grabs the record as it scratches
		end
		-- The crowd's moment: the music stays back while they react (ShowFeel did this before the
		-- clear mix; the clear mix lost it, so it is here now for both).
		if info.inspired >= 3 and ShowFeel.reactions ~= "previous" then
			VenueMusic.dip(v.id, 0.5, 3.5, "reaction")
			VenueMusic.carve(v.id, 8, 4)
			at(v, token, show.impactAt + 1.2, function()
				gesture(v, "point", 2.4)
			end)
		end
		note(string.format("party: show-off, %d%% turned", math.floor(fraction * 100 + 0.5)))
	end)
end

local function clubShow(v, show, fraction: number)
	local info = show.info
	local token = newPlan(v)
	local lead = math.max(0.3, show.impactAt - serverNow())
	-- The move: the DJ thins the track out as it builds.
	ramp(v, "hp", 240, lead * 0.9)
	at(v, token, show.impactAt - math.min(1.6, lead * 0.5), function()
		gesture(v, "raise", 1.8)
	end)
	at(v, token, show.impactAt, function()
		if info.inspired <= 0 then
			ramp(v, "hp", 20, 0.3) -- nobody turned: straight back in
			gesture(v, nil)
			v.plan = nil
			return
		end
		local whole = show.total > 0 and info.inspired >= show.total
		breakdown(v, token, show.impactAt, fraction, whole and "filter" or pickStyle(fraction), not whole)
	end)
end

local function onShow(show)
	local v = venues[show.venue.id]
	if not v or not VenueMusic.owns(v.id) or show.loudness <= 0.05 or v.lockedIn then
		return
	end
	local fraction = show.info.inspired / math.max(1, show.total)
	if show.total > 0 and show.info.inspired >= show.total then
		-- The whole crowd: the lock-in that follows waits for the chant to have had the room.
		v.wholeUntil = show.info.t0 + show.info.duration + 4.5
	end
	cancelPlan(v, 0.15)
	if v.id == "overtime" then
		clubShow(v, show, fraction)
	else
		partyShow(v, show, fraction)
	end
end

-- The DJ's own moves -----------------------------------------------------------------------------------
local DJ_MOVE = { chance = 0.14, cooldown = 75, priority = 0, length = 0.1, variants = { { name = "build" } } }

local function onBar(v, bar: number, t)
	local track = t.track
	local free = not v.plan and not v.stopped and not v.lockedIn
	local barLength = 4 * t.period
	if v.pendingKey and free then
		VenueMusic.choice[v.id] = v.pendingKey
		switchTo(v, v.pendingKey, "rotation")
		v.pendingKey = nil
		return
	end
	if table.find(track.builds or {}, bar) then
		gesture(v, "raise", barLength * 2)
	elseif table.find(track.drops or {}, bar) then
		gesture(v, "hype", barLength * 1.5)
		if free then
			floorCheer(v, 0.55)
		end
	elseif free and VenueMusic.djMoves and v.id == "overtime" and v.insideNow > 0.3 then
		-- The last bar of a phrase, with no drop coming: now and then a filter build into the next.
		local nextBar = bar + 1
		local phraseEnd = (bar - t.bar0) % 8 == 7
		if phraseEnd and not table.find(track.drops or {}, nextBar) and not table.find(track.builds or {}, nextBar) then
			if Moments.rollWith("djMove", DJ_MOVE, {}, { quiet = true, scale = 1 }) then
				local token = newPlan(v)
				local backAt = barAfter(t, serverNow() + 0.05)
				gesture(v, "raise", barLength)
				ramp(v, "hp", 900, math.max(0.2, backAt - serverNow() - 0.05))
				note(v.id .. ": DJ build into the next phrase")
				at(v, token, backAt, function()
					neutral(v, 0.02)
					gesture(v, "hype", barLength)
					if math.random() < 0.6 then
						Audio.cueAt("whoop", v.venue.floorCenter + Vector3.new((math.random() - 0.5) * 30, 3, (math.random() - 0.5) * 20), { volume = 0.45 })
					end
					v.plan = nil
				end)
			end
		end
	end
end

-- The crowd chanting: a fist with the big HUSS, now and then.
local function onChant(venueId: string, word: number, at: number, _period: number, _level: number, fraction: number)
	local v = venues[venueId]
	if not v or word ~= 3 or not VenueMusic.owns(venueId) then
		return
	end
	local g = Crowd.djGestures[venueId]
	if g and os.clock() < g.to then
		return
	end
	if math.random() < 0.3 + 0.4 * fraction then
		task.delay(math.max(0, at - 0.12), function()
			gesture(v, "pump", 0.45)
		end)
	end
end

-- Where you are ----------------------------------------------------------------------------------------
local club = WorldSpec.Club
local OUTER_X = club.halfX + club.wall
local OUTER_DEPTH = club.depth + club.wall
-- The club's openings, in its own frame: the entrance and the stage door to the alley.
local OPENINGS = {
	{ at = Vector3.new(0, club.floorY + 8, 0.5), half = club.portalHalfX, reach = 48, cutoff = 2400, weight = 1 },
	{ at = Vector3.new(OUTER_X + 0.5, club.floorY + 5, club.stageDoorZ), half = 4, reach = 26, cutoff = 1100, weight = 0.75 },
}

local function placeClub(v, position: Vector3)
	local p = club.cframe:PointToObjectSpace(position)
	local inside = 0
	if math.abs(p.X) <= club.halfX and p.Z <= -club.wall and p.Z >= -club.depth then
		inside = 1
	elseif math.abs(p.X) < club.portalHalfX and p.Z > -club.wall and p.Z < 8 then
		inside = math.clamp((8 - p.Z) / (8 + club.wall), 0, 1) * 0.85 -- in the entrance
	elseif p.X > club.halfX and p.X < OUTER_X + 6 and math.abs(p.Z - club.stageDoorZ) < 4 then
		inside = math.clamp((OUTER_X + 6 - p.X) / (6 + club.wall), 0, 1) * 0.7 -- in the stage door
	end
	-- Outside: the sound comes from the nearest wall, or from an opening when one is close.
	local nearest = Vector3.new(
		math.clamp(p.X, -OUTER_X, OUTER_X),
		math.clamp(p.Y, club.floorY + 2, club.height),
		math.clamp(p.Z, -OUTER_DEPTH, 0)
	)
	local open, source, cutoff = 0, nearest, v.spec.wall
	for _, opening in OPENINGS do
		local d = (p - opening.at).Magnitude
		local k = math.clamp(1 - (d - opening.half * 0.5) / opening.reach, 0, 1) * opening.weight
		if k > open then
			open, source = k, opening.at
			cutoff = expLerp(v.spec.wall, opening.cutoff, k)
		end
	end
	v.raw.inside = inside
	v.raw.cutoff = cutoff
	v.raw.outGain = 0.55 + 0.45 * open
	v.raw.anchor = club.cframe:PointToWorldSpace(nearest:Lerp(source, open))
	local dFloor = (position - club.floorCenter).Magnitude
	v.raw.bass = v.spec.bassNear * (1 - math.clamp((dFloor - 15) / (v.spec.bassRange - 15), 0, 1))
	v.raw.open = open
end

local function placeParty(v, position: Vector3)
	local party = v.venue
	local spec = v.spec
	local d = (position - party.floorCenter).Magnitude
	v.raw.inside = 1 - math.clamp((d - spec.near) / 35, 0, 1)
	v.raw.cutoff = expLerp(18000, spec.low, math.clamp((d - spec.near) / spec.fade, 0, 1))
	v.raw.outGain = 1
	v.raw.anchor = party.musicEmitter
	v.raw.bass = spec.bassNear * (1 - math.clamp((d - 15) / 50, 0, 1))
	v.raw.open = 1
end

-- Building a venue's chain -------------------------------------------------------------------------
local ATTENUATION = {
	party = { [0] = 1, [50] = 1, [100] = 0.55, [180] = 0.28, [280] = 0.12, [420] = 0.04, [520] = 0 },
	overtime = { [0] = 1, [12] = 1, [40] = 0.7, [90] = 0.4, [160] = 0.18, [260] = 0.06, [360] = 0 },
}
local RANGE = { party = 520, overtime = 360 }

local function build(venue)
	local v = {
		id = venue.id,
		venue = WorldSpec.Venues[venue.id],
		spec = MusicBank.venues[venue.id],
		fx = table.clone(NEUTRAL),
		ramps = {},
		dips = {},
		duckUntil = 0,
		duckNow = 1,
		carveTo = 0,
		carveUntil = 0,
		carveNow = 0,
		stopK = 0,
		stopped = false,
		lockedIn = false,
		insideNow = 0,
		cutoffNow = 18000,
		outGainNow = 1,
		bassNow = 0,
		raw = { inside = 0, cutoff = 18000, outGain = 1, bass = 0, open = 0 },
		idleFor = 0,
		idle = false,
		levelNow = 0,
		pulseNow = 1,
		written = {}, -- the values last written to its nodes (`write`)
	}
	v.folder = node("Folder", "Music_" .. venue.id, folder)
	-- decks -> pre (an echo's input) -> echo -> high-pass -> low-pass -> carve -> level
	v.pre = node("AudioFader", "Pre", v.folder, { Volume = 1 })
	v.echo = node("AudioEcho", "Echo", v.folder, { DelayTime = 0.47, Feedback = 0, DryLevel = 0, WetLevel = -80, Bypass = true })
	v.hp = node("AudioFilter", "HighPass", v.folder, { FilterType = Enum.AudioFilterType.Highpass24dB, Frequency = 20, Q = 0.707, Bypass = true })
	v.lp = node("AudioFilter", "LowPass", v.folder, { FilterType = Enum.AudioFilterType.Lowpass24dB, Frequency = 20000, Q = 0.707, Bypass = true })
	v.carveEq = node("AudioEqualizer", "Carve", v.folder, { MidRange = NumberRange.new(350, 3200) })
	v.level = node("AudioFader", "Level", v.folder, { Volume = 0 })
	wire(v.pre, v.echo)
	wire(v.echo, v.hp)
	wire(v.hp, v.lp)
	wire(v.lp, v.carveEq)
	wire(v.carveEq, v.level)
	-- In the room: stereo, more low end on the floor.
	v.bassEq = node("AudioEqualizer", "Floor", v.folder, { MidRange = NumberRange.new(180, 6000) })
	v.room = node("AudioFader", "Room", v.folder, { Volume = 0 })
	wire(v.level, v.bassEq)
	wire(v.bassEq, v.room)
	wire(v.room, deviceOut)
	-- Outside: through the wall, from where the venue is.
	-- (A wall takes the highs off steeply; the open air across a street, gently.)
	v.wall = node("AudioFilter", "Wall", v.folder, {
		FilterType = MusicBank.venues[venue.id].outdoor and Enum.AudioFilterType.Lowpass12dB or Enum.AudioFilterType.Lowpass24dB,
		Frequency = 1000,
		Q = 0.707,
	})
	v.wallEq = node("AudioEqualizer", "WallLow", v.folder, { LowGain = venue.id == "overtime" and 3 or 1, MidRange = NumberRange.new(200, 4000) })
	v.outside = node("AudioFader", "Outside", v.folder, { Volume = 0 })
	wire(v.level, v.wall)
	wire(v.wall, v.wallEq)
	wire(v.wallEq, v.outside)
	v.anchor = Instance.new("Part")
	v.anchor.Name = venue.id .. "VenueMusic"
	v.anchor.Anchored = true
	v.anchor.CanCollide = false
	v.anchor.CanQuery = false
	v.anchor.CanTouch = false
	v.anchor.Transparency = 1
	v.anchor.Size = Vector3.new(0.5, 0.5, 0.5)
	v.anchor.CFrame = CFrame.new(v.venue.musicEmitter or v.venue.floorCenter)
	v.anchor.Parent = workspace:FindFirstChild("ClientFX") or workspace
	v.raw.anchor = v.anchor.Position
	v.emitter = node("AudioEmitter", "Emitter", v.anchor)
	pcall(function()
		v.emitter:SetDistanceAttenuation(ATTENUATION[venue.id] or ATTENUATION.party)
	end)
	wire(v.outside, v.emitter)
	-- Meters (the sound lab, `fx venue meter`).
	v.roomMeter = node("AudioAnalyzer", "RoomMeter", v.folder, { SpectrumEnabled = true })
	wire(v.room, v.roomMeter)
	v.sendMeter = node("AudioAnalyzer", "OutsideMeter", v.folder, { SpectrumEnabled = true })
	wire(v.outside, v.sendMeter)
	v.decks = { newDeck(v, "DeckA"), newDeck(v, "DeckB"), newDeck(v, "LockDeck") }
	v.live = 1
	return v
end

-- Starts (or restarts) a venue's chosen track on its live deck.
local function startVenue(v)
	local key = VenueMusic.choice[v.id]
	local deck = liveDeck(v)
	if v.lockedIn then
		key = MusicBank.lockIn
	end
	if deck.key ~= key or not deck.ready then
		load(v, deck, key, deck.key == key and deck.timing or timingOf(v.id, key))
	elseif not deck.player.IsPlaying then
		deck.player.TimePosition = positionAt(deck.timing, serverNow() + 0.02, deck.length)
		deck.player:Play()
		deck.drift = nil
	end
	deck.target = 1
	deck.level = math.max(deck.level, 0.001)
	v.key = key
end

local function stopDecks(v)
	for _, deck in v.decks do
		deck.player:Stop()
		deck.level, deck.target = 0, 0
		deck.fader.Volume = 0
	end
	table.clear(v.written) -- written behind `write`'s back: write everything afresh
end

-- Changes a venue's track: the deck not being heard loads it, and the two crossfade (over `fade`
-- seconds, XFADE by default) once it plays; every other deck fades out and stops. A second choice
-- while the first is still loading takes the same quiet deck, so the music never drops out.
local function switchTo(v, key: string, why: string, fade: number?)
	local live = liveDeck(v)
	local rate = 1 / (fade or XFADE)
	if live.key == key and v.live ~= 3 then
		if not live.ready then
			return -- already on its way (the switch that is loading it will fade it in)
		end
		-- Already this track: make sure it is the one heard, alone.
		if not live.player.IsPlaying and not v.idle then
			live.player.TimePosition = positionAt(live.timing, serverNow() + 0.02, live.length)
			live.player:Play()
			live.drift = nil
		end
		v.fadeRate = rate
		live.target = 1
		live.level = math.max(live.level, 0.001)
		for _, deck in v.decks do
			if deck ~= live then
				deck.target = 0
			end
		end
		return
	end
	local a, b = v.decks[1], v.decks[2]
	local index = a.level <= b.level and 1 or 2
	local deck = v.decks[index]
	v.live = index
	v.key = key
	deck.level, deck.target = 0, 0
	note(string.format("%s: %s (%s)", v.id, MusicBank.tracks[key].title, why))
	load(v, deck, key, timingOf(v.id, key), function(ok: boolean)
		if v.decks[v.live] ~= deck then
			return -- replaced by a later choice
		end
		if not ok then
			-- It did not load: keep what was playing (the reason is in VenueMusic.failed).
			local other = v.decks[index == 1 and 2 or 1]
			if other.key and other.ready then
				v.live = index == 1 and 2 or 1
				v.key = other.key
			end
			note(v.id .. ": " .. key .. " failed to load, kept " .. tostring(v.key))
			return
		end
		-- In the same frame as it starts: the fade-in is set before anything can stop it.
		v.fadeRate = rate
		deck.target = 1
		for _, other in v.decks do
			if other ~= deck then
				other.target = 0
			end
		end
	end)
end

-- The API Audio forwards to (Audio.musicHost) ----------------------------------------------------------
function VenueMusic.owns(venueId: string): boolean
	local v = venues[venueId]
	if not v or VenueMusic.mode ~= "new" then
		return false
	end
	local deck = liveDeck(v)
	return v.started == true and deck ~= nil
end

function VenueMusic.dip(venueId: string, level: number, seconds: number, source: string?)
	local v = venues[venueId]
	if v then
		v.dips[source or "show"] = { level = level, untilTime = os.clock() + seconds }
	end
end

function VenueMusic.carve(venueId: string, dB: number, seconds: number)
	local v = venues[venueId]
	if not v then
		return
	end
	local clock = os.clock()
	if clock >= v.carveUntil or dB >= v.carveTo then
		v.carveTo = dB
	end
	v.carveUntil = math.max(v.carveUntil, clock + seconds)
end

function VenueMusic.duck(venueId: string, seconds: number)
	local v = venues[venueId]
	if v then
		v.duckUntil = os.clock() + seconds
	end
end

-- A crowd turning: the record winds down like a stopped tape and stays off until resumed.
function VenueMusic.stop(venueId: string, seconds: number?)
	local v = venues[venueId]
	if not v or v.stopped then
		return
	end
	v.stopped = true
	v.stopFrom = os.clock()
	v.stopLength = seconds or 0.8
	gesture(v, "reach", 1.2)
	note(venueId .. ": the record stops")
end

local dropLock

function VenueMusic.resume(venueId: string)
	local v = venues[venueId]
	if v and v.lockPending then
		dropLock(v) -- after a whole crowd, the record comes back as the lock-in track
		return
	end
	if not v or not v.stopped then
		return
	end
	v.stopped = false
	v.stopK = 0
	cancelPlan(v, 0.02)
	for _, deck in v.decks do
		if deck.ready and deck.timing then
			deck.player.PlaybackSpeed = deck.timing.speed
			deck.player.TimePosition = positionAt(deck.timing, serverNow() + 0.02, deck.length)
			deck.drift = nil
		end
	end
	gesture(v, "hype", 2)
	floorCheer(v, 0.5)
	note(venueId .. ": the record back on")
end

-- The lock-in track: AURA = ∞ dropped in on its drop (the venue's track comes back after).
dropLock = function(v)
	v.lockPending = false
	if VenueMusic.mode ~= "new" or not v.lockedIn then
		return
	end
	local venueId = v.id
	local lockDeck = v.decks[3]
	do
		local key = MusicBank.lockIn
		local t = timingOf(venueId, key)
		local entry = t.track.entry or t.bar0
		t.epoch = serverNow() - (entry - t.bar0) * 4 * t.period
		v.beforeLock = v.live == 3 and v.beforeLock or v.live
		load(v, lockDeck, key, t)
		v.live = 3
		v.key = key
		lockDeck.level, lockDeck.target = 1, 1
		for index, deck in v.decks do
			if index ~= 3 then
				deck.target = 0
			end
		end
		v.fadeRate = 6
		v.stopped = false
		v.stopK = 0
		cancelPlan(v, 0.02)
		gesture(v, "hype", 3)
		floorCheer(v, 1)
		note(venueId .. ": LOCK-IN, " .. t.track.title)
	end
end

function VenueMusic.setLocked(venueId: string, enabled: boolean)
	local v = venues[venueId]
	if not v or v.lockedIn == enabled then
		return
	end
	v.lockedIn = enabled
	if VenueMusic.mode ~= "new" then
		return
	end
	local lockDeck = v.decks[3]
	if enabled then
		-- Straight after a whole crowd turned, the record has stopped and the chant has the room:
		-- the lock-in drops in after it (the lock-in's banner, or the show's end), not over it.
		local wait = (v.wholeUntil or 0) - serverNow()
		if wait > 0 then
			v.lockPending = true
			note(venueId .. ": lock-in, after the chant")
			task.delay(wait + 8, function()
				if v.lockPending then
					dropLock(v)
				end
			end)
			return
		end
		dropLock(v)
	else
		v.lockPending = false
		local index = v.beforeLock or 1
		local deck = v.decks[index]
		v.live = index
		v.key = VenueMusic.choice[venueId]
		startVenue(v)
		deck.level = 0
		v.fadeRate = 1 / 1.5
		lockDeck.target = 0
		gesture(v, "reach", 1.2)
		note(venueId .. ": lock-in over, back to " .. tostring(v.key))
	end
end

-- The lock-in's banner and boom (Notifications): the moment a waiting lock-in drops in.
function VenueMusic.lockInMoment(venueId: string)
	local v = venues[venueId]
	if v and v.lockPending then
		dropLock(v)
	end
end

function VenueMusic.anyLocked(): boolean
	for _, v in venues do
		if v.lockedIn then
			return true
		end
	end
	return false
end

-- For the dancers and the lights: the music's beat count at a venue (nil: no beat to follow).
function VenueMusic.beat(venueId: string, now: number): number?
	local v = venues[venueId]
	if not v or not VenueMusic.owns(venueId) or v.stopped then
		return nil
	end
	local t = liveTiming(v)
	if not t or not t.beats then
		return nil
	end
	return beatsAt(t, now)
end

-- How present the beat is (0..1): low through a breakdown, none with the record stopped.
function VenueMusic.pulse(venueId: string): number
	local v = venues[venueId]
	return v and v.pulseNow or 1
end

-- What reaches the camera from a venue's music, on the scale of a Sound's PlaybackLoudness x
-- Volume (`fx mask`, `fx watch`): the room's stereo and what the listener hears from outside.
function VenueMusic.heard(venueId: string): number
	local v = venues[venueId]
	if not v then
		return 0
	end
	local room = v.roomMeter.RmsLevel
	local outside = listenerMeter and listenerMeter.RmsLevel or 0
	return math.sqrt(room * room + outside * outside) * VenueMusic.LOUDNESS_PER_RMS
end

-- For the sound lab: a venue's state in a line.
function VenueMusic.describe(venueId: string): string
	local v = venues[venueId]
	if not v then
		return venueId .. ": none"
	end
	local deck = liveDeck(v)
	local t = deck and deck.timing
	local track = t and t.track
	local now = serverNow()
	return string.format(
		"%s %s%s | %s | in %.2f cut %.0f Hz out %.2f bass %+.1f | bar %s%s | lvl %.2f | drift %+.0f ms, resyncs %d%s%s",
		venueId, track and track.title or "?", deck and deck.ready and "" or " (loading)",
		t and (t.locked and string.format("%.1f bpm locked x%.3f", 60 / t.period, t.speed) or string.format("%.1f bpm", 60 / t.period)) or "-",
		v.insideNow, v.cutoffNow, (1 - v.insideNow) * v.outGainNow, v.bassNow,
		tostring(t and barOf(t, now) or "-"), v.breakdown and (" BREAK " .. v.breakdown.style) or "",
		v.levelNow, (v.driftNow or 0) * 1000, v.resyncs or 0, v.stopped and " STOPPED" or "", v.idle and " idle" or ""
	)
end

-- Meters for `fx venue meter`: RMS and three bands of the room's sound, what is sent outside and
-- what the listener hears (low < 250 Hz, mid to 2.5 kHz, high above).
function VenueMusic.meter(venueId: string): string
	local v = venues[venueId]
	if not v then
		return "none"
	end
	local function bands(analyzer)
		local ok, spectrum = pcall(function()
			return analyzer:GetSpectrum()
		end)
		if not ok or not spectrum or #spectrum == 0 then
			return "-"
		end
		local binHz = 24000 / #spectrum
		local low, mid, high = 0, 0, 0
		for index, magnitude in spectrum do
			local hz = (index - 0.5) * binHz
			local power = magnitude * magnitude
			if hz < 250 then
				low += power
			elseif hz < 2500 then
				mid += power
			else
				high += power
			end
		end
		local function db(x)
			return 10 * math.log10(math.max(x, 1e-12))
		end
		return string.format("low %.0f mid %.0f high %.0f dB", db(low), db(mid), db(high))
	end
	return string.format(
		"room rms %.3f (%s) | sent outside %.3f (%s) | heard from outside %.3f (%s)",
		v.roomMeter.RmsLevel, bands(v.roomMeter), v.sendMeter.RmsLevel, bands(v.sendMeter),
		listenerMeter and listenerMeter.RmsLevel or 0, listenerMeter and bands(listenerMeter) or "-"
	)
end

-- The sound lab (`fx venue trace`): what a venue's chain does for `seconds`, a row every 0.4 s:
-- the DJ's settings, the level, the loudest the room's sound and what the listener heard from
-- outside got (RmsLevel), the DJ's gesture, * through a breakdown. Blocks while it measures.
function VenueMusic.trace(venueId: string, seconds: number): string
	local v = venues[venueId]
	if not v then
		return "none"
	end
	local rows = {}
	local start = os.clock()
	local nextRow = 0
	local room, heard = 0, 0
	while os.clock() - start < seconds do
		room = math.max(room, v.roomMeter.RmsLevel)
		heard = math.max(heard, listenerMeter.RmsLevel)
		local t = os.clock() - start
		if t >= nextRow then
			nextRow += 0.4
			local g = Crowd.djGestures[venueId]
			table.insert(rows, string.format(
				"%.1f hp%.0f lp%.0f pre%.2f lvl%.2f echo%.0f room%.3f heard%.3f %s%s",
				t, v.fx.hp, v.fx.lp, v.fx.pre, v.levelNow, v.fx.echoWet, room, heard,
				(g and os.clock() < g.to + 0.35) and g.name or "-", v.breakdown and "*" or ""
			))
			room, heard = 0, 0
		end
		RunService.Heartbeat:Wait()
	end
	return table.concat(rows, " | ")
end

-- Switches between this pass ("new") and the previous soundscape ("previous").
function VenueMusic.setMode(mode: string)
	if mode ~= "new" and mode ~= "previous" then
		return
	end
	VenueMusic.mode = mode
	VenueMusic.audition = nil
	for _, v in venues do
		cancelPlan(v, 0.02)
		if mode == "previous" then
			stopDecks(v)
			v.idle = true
		else
			v.idle = false
			v.idleFor = 0
			startVenue(v)
		end
	end
	note("soundscape: " .. mode)
end

-- The sound lab: a venue's track, now (crossfaded).
function VenueMusic.setTrack(venueId: string, key: string)
	local v = venues[venueId]
	if not v or not MusicBank.tracks[key] then
		return
	end
	VenueMusic.choice[venueId] = key
	if VenueMusic.mode == "new" and not v.lockedIn then
		switchTo(v, key, "chosen")
	end
end

-- The sound lab's preview -------------------------------------------------------------------------------
-- A candidate clicked in the lab is heard at once, wherever you are: its venue as if you stood on
-- its dance floor, the other venue silent, nothing holding it down (a DJ's move, a stopped record,
-- the lock-in track: a lock-in's lights and crowd stay locked in), the new track replacing the old
-- in a quarter of a second. Until END PREVIEW (or GO TO, WALK, the A/B row) gives the music back to
-- where you stand. Studio only: the game's own changes of track are not touched by it.
VenueMusic.audition = nil -- the venue being previewed
local PREVIEW_FADE = 0.25

function VenueMusic.auditionTrack(venueId: string, key: string): string
	local v = venues[venueId]
	local track = MusicBank.tracks[key]
	if not v or not track then
		return "no such venue or track"
	end
	if VenueMusic.mode ~= "new" then
		VenueMusic.setMode("new")
	end
	VenueMusic.audition = venueId
	VenueMusic.choice[venueId] = key
	cancelPlan(v, 0.05)
	v.stopped, v.stopK = false, 0
	v.lockPending = false
	v.lockedIn = false -- the music only
	table.clear(v.dips)
	v.duckUntil, v.carveUntil = 0, 0
	v.raw.inside, v.raw.outGain = 1, 1
	v.insideNow = 1
	v.idleFor = 0
	if v.idle then
		-- Its decks were resting: the chosen track goes straight onto the live deck.
		v.idle = false
		startVenue(v)
	end
	switchTo(v, key, "preview", PREVIEW_FADE)
	return string.format("previewing %s (%d) at %s", track.title, track.id, venueId)
end

function VenueMusic.endAudition()
	VenueMusic.audition = nil
end

-- What a venue is playing, for the lab and its tests: the live deck's track and state, its
-- effective volume (the deck's fader x the venue's level x the room's way out), and how many decks
-- are sounding at all (more than one only during a crossfade).
function VenueMusic.nowPlaying(venueId: string)
	local v = venues[venueId]
	if not v then
		return nil
	end
	local deck = liveDeck(v)
	local track = deck.key and MusicBank.tracks[deck.key]
	local sounding, decksPlaying = 0, 0
	for _, d in v.decks do
		if d.player.IsPlaying then
			decksPlaying += 1
			if d.fader.Volume > 0.01 then
				sounding += 1
			end
		end
	end
	return {
		key = deck.key,
		title = track and track.title or "-",
		id = track and track.id or 0,
		asset = deck.player.Asset,
		ready = deck.ready,
		playing = deck.player.IsPlaying,
		position = deck.player.TimePosition,
		fader = deck.fader.Volume,
		level = v.levelNow,
		room = v.insideNow,
		effective = deck.fader.Volume * v.levelNow * math.max(v.insideNow, (1 - v.insideNow) * v.outGainNow),
		sounding = sounding,
		decksPlaying = decksPlaying,
		rms = v.roomMeter.RmsLevel,
		idle = v.idle,
		failed = deck.key and VenueMusic.failed[deck.key] or nil,
	}
end

-- The sound lab: every candidate track loaded ahead (when its VENUE AUDIO page opens), so
-- switching between them is quick. Studio only: players never load the tracks they will not hear.
-- Returns how many of them are ready.
local candidates = nil
function VenueMusic.preloadCandidates(): (number, number)
	if not candidates then
		candidates = {}
		local holder = node("Folder", "Candidates", folder)
		for _, list in MusicBank.playlists do
			for _, key in list do
				local track = MusicBank.tracks[key]
				table.insert(candidates, node("AudioPlayer", key, holder, { Asset = "rbxassetid://" .. tostring(track.id) }))
			end
		end
	end
	local ready = 0
	for _, player in candidates do
		if player.IsReady then
			ready += 1
		end
	end
	return ready, #candidates
end

-- The sound lab: the clocks again after `tempoLock` changed (a jump, not a transition).
function VenueMusic.retime()
	for _, v in venues do
		local deck = liveDeck(v)
		if deck.key and deck.ready and not v.lockedIn then
			deck.timing = timingOf(v.id, deck.key)
			deck.player.PlaybackSpeed = deck.timing.speed
			deck.player.TimePosition = positionAt(deck.timing, serverNow() + 0.02, deck.length)
			deck.drift = nil
		end
	end
end

-- The sound lab: a breakdown without a show-off (fraction of the crowd, as if turned).
function VenueMusic.labBreakdown(venueId: string, fraction: number)
	local v = venues[venueId]
	if not v or not VenueMusic.owns(venueId) then
		return "not playing"
	end
	cancelPlan(v, 0.02)
	local token = newPlan(v)
	local now = serverNow()
	if venueId == "overtime" then
		breakdown(v, token, now, fraction, pickStyle(fraction), fraction < 1)
	else
		partyShow(v, { info = { inspired = math.max(3, math.floor(fraction * 40)) }, impactAt = now }, fraction)
	end
	return "ok"
end

-- Every frame -------------------------------------------------------------------------------------------
local function dipOf(v, clock: number): number
	local level = 1
	for source, dip in v.dips do
		if clock < dip.untilTime then
			level = math.min(level, dip.level)
		else
			v.dips[source] = nil
		end
	end
	return level
end

local placeTimer = 0
local rotateTimer = 0

-- Writes a number to an audio node only when it has moved by more than `epsilon` (property writes
-- are what cost here; most frames nothing has changed).
local function write(v, key: string, instance: Instance, property: string, value: number, epsilon: number)
	local last = v.written[key]
	if last == nil or math.abs(last - value) > epsilon then
		v.written[key] = value
		instance[property] = value
	end
end

local function writeFlag(v, key: string, instance: Instance, property: string, value: boolean)
	if v.written[key] ~= value then
		v.written[key] = value
		instance[property] = value
	end
end

local function update(dt: number)
	local began = os.clock()
	local clock = os.clock()
	local now = serverNow()
	local camera = workspace.CurrentCamera
	if listener and camera and listener.Parent ~= camera then
		listener.Parent = camera
	end
	placeTimer += dt
	local place = placeTimer >= 0.1
	if place then
		placeTimer = 0
	end
	rotateTimer += dt
	local rotate = rotateTimer >= 1
	if rotate then
		rotateTimer = 0
	end
	local position = camera and camera.CFrame.Position or Vector3.zero
	local wordDuck = Audio.wordDuck.enabled and (1 - (1 - Audio.wordDuck.music) * Audio.duckNow) or 1
	local busVolume = Audio.busVolume("Music")
	-- Inside one venue's room, the other's music is out of earshot (its decks may rest).
	local inRoom = nil
	for _, v in venues do
		if v.raw.inside > 0.9 then
			inRoom = v.id
		end
	end

	for _, v in venues do
		if VenueMusic.mode ~= "new" then
			continue
		end
		-- Where you are, ten times a second.
		if place then
			if v.id == "overtime" then
				placeClub(v, position)
			else
				placeParty(v, position)
			end
			local distance = (position - v.anchor.Position).Magnitude
			local audible = (v.raw.inside > 0.001 or distance < (RANGE[v.id] or 400)) and (inRoom == nil or inRoom == v.id)
			if VenueMusic.audition then
				-- The lab's preview: this venue as if you stood in its room; any other, silent.
				audible = VenueMusic.audition == v.id
				if audible then
					v.raw.inside, v.raw.outGain = 1, 1
				end
			end
			if audible then
				v.idleFor = 0
				if v.idle then
					v.idle = false
					startVenue(v)
				end
			else
				v.idleFor += 0.1
				if not v.idle and v.idleFor > IDLE_AFTER then
					v.idle = true
					cancelPlan(v, 0.02)
					stopDecks(v)
				end
			end
		end
		if v.idle then
			continue
		end
		-- Smoothed: a camera on a threshold glides, it does not flicker.
		local k = math.min(1, dt * 3)
		v.insideNow += (v.raw.inside - v.insideNow) * k
		v.cutoffNow = expLerp(v.cutoffNow, v.raw.cutoff, math.min(1, dt * 2.5))
		v.outGainNow += (v.raw.outGain - v.outGainNow) * k
		v.bassNow += (v.raw.bass - v.bassNow) * math.min(1, dt * 1.5)
		local anchorAt = v.anchor.Position:Lerp(v.raw.anchor, math.min(1, dt * 4))
		if (anchorAt - v.anchor.Position).Magnitude > 0.05 then
			v.anchor.CFrame = CFrame.new(anchorAt)
		end
		write(v, "room", v.room, "Volume", v.insideNow, 0.002)
		write(v, "outside", v.outside, "Volume", (1 - v.insideNow) * v.outGainNow, 0.002)
		local cutoff = math.clamp(v.cutoffNow, 60, 20000)
		write(v, "wall", v.wall, "Frequency", cutoff, cutoff * 0.01)
		write(v, "bass", v.bassEq, "LowGain", v.bassNow, 0.05)

		-- The DJ's chain.
		for param, r in v.ramps do
			local t = math.clamp((clock - r.start) / r.length, 0, 1)
			if LOG_PARAMS[param] then
				v.fx[param] = expLerp(math.max(r.from, 1), math.max(r.to, 1), t)
			else
				v.fx[param] = r.from + (r.to - r.from) * t
			end
			if t >= 1 then
				v.ramps[param] = nil
			end
		end
		local fx = v.fx
		writeFlag(v, "hpOff", v.hp, "Bypass", fx.hp <= 22)
		if fx.hp > 22 then
			local hz = math.min(fx.hp, 18000)
			write(v, "hp", v.hp, "Frequency", hz, hz * 0.005)
		end
		writeFlag(v, "lpOff", v.lp, "Bypass", fx.lp >= 19000)
		if fx.lp < 19000 then
			local hz = math.max(fx.lp, 40)
			write(v, "lp", v.lp, "Frequency", hz, hz * 0.005)
		end
		write(v, "pre", v.pre, "Volume", fx.pre, 0.002)
		writeFlag(v, "echoOff", v.echo, "Bypass", fx.echoWet <= -79)
		if fx.echoWet > -79 then
			write(v, "echo", v.echo, "WetLevel", fx.echoWet, 0.1)
		end

		-- The record stopping: the speed and the level wind down together.
		if v.stopped then
			v.stopK = math.clamp((clock - v.stopFrom) / v.stopLength, 0, 1)
		end
		local stopLevel = (1 - v.stopK) * (1 - v.stopK)
		for _, deck in v.decks do
			if deck.ready and deck.timing then
				local speed = deck.timing.speed * (1 - 0.7 * v.stopK * v.stopK)
				if math.abs(deck.player.PlaybackSpeed - speed) > 1e-4 then
					deck.player.PlaybackSpeed = speed
				end
			end
		end

		-- The decks' crossfade (equal power), and each track's gain.
		local fade = math.min(1, dt * (v.fadeRate or 1))
		for index, deck in v.decks do
			if deck.level ~= deck.target then
				local step = (deck.target - deck.level)
				deck.level = math.abs(step) <= fade and deck.target or deck.level + fade * (step > 0 and 1 or -1)
			end
			-- A deck faded out stops (checked every frame: one left at no volume used to play on).
			if deck.level <= 0 and deck.target <= 0 and deck.player.IsPlaying then
				deck.player:Stop()
			end
			local gain = deck.key and MusicBank.tracks[deck.key].gain or 1
			write(v, "deck" .. index, deck.fader, "Volume", math.sin(deck.level * math.pi / 2) * gain, 0.001)
		end

		-- Keeping time with the server: put right a deck that has slipped. A player's TimePosition
		-- reads a steady few tens of milliseconds behind (measured: about -60 ms, jittering by the
		-- 21 ms it moves in), so the drift is averaged and only a real slip is corrected: each
		-- correction is an audible skip.
		local live = liveDeck(v)
		if live.ready and live.timing and not v.stopped and clock - (live.lastSync or 0) > 0.5 then
			live.lastSync = clock
			local expected = positionAt(live.timing, now, live.length)
			local drift = live.player.TimePosition - expected
			local loopLength = live.timing.beats and (live.timing.to - live.timing.from) or (live.length or 0)
			if loopLength > 0 then
				drift = (drift + loopLength / 2) % loopLength - loopLength / 2
			end
			live.drift = live.drift and (live.drift * 0.8 + drift * 0.2) or drift
			v.driftNow = live.drift
			if math.abs(live.drift) > 0.25 then
				live.player.TimePosition = expected
				live.drift = nil
				v.resyncs = (v.resyncs or 0) + 1
			end
		end

		-- The level: Music volume, the dips, the impact's duck, the duck under the chant's words.
		local duckTarget = (clock < v.duckUntil and 0.08 or 1) * dipOf(v, clock)
		v.duckNow += (duckTarget - v.duckNow) * math.min(1, dt * (duckTarget < v.duckNow and 12 or 4))
		local carve = clock < v.carveUntil and v.carveTo or 0
		v.carveNow += (carve - v.carveNow) * math.min(1, dt * 4)
		write(v, "carve", v.carveEq, "MidGain", -v.carveNow, 0.05)
		local previewMute = (VenueMusic.audition and VenueMusic.audition ~= v.id) and 0 or 1
		v.levelNow = busVolume * v.duckNow * wordDuck * fx.level * stopLevel * previewMute
		write(v, "level", v.level, "Volume", v.levelNow, 0.001)

		-- How much beat there is, for the lights.
		local pulse = (fx.hp < 120 and fx.lp > 3000 and fx.pre > 0.5) and 1 or 0.2
		v.pulseNow += (pulse * stopLevel - v.pulseNow) * math.min(1, dt * 6)

		-- The track's own drops and builds, and the DJ's moves.
		local t = live.timing
		if live.ready and t and t.beats and not v.stopped then
			local bar = barOf(t, now)
			if bar ~= v.lastBar then
				v.lastBar = bar
				onBar(v, bar, t)
			end
		end

		-- The playlist turning over (once approved): the next track comes in on a bar line.
		if rotate and VenueMusic.rotation and not v.lockedIn then
			local list = MusicBank.playlists[v.id]
			local key = list[math.floor(now / MusicBank.ROTATE) % #list + 1]
			v.pendingKey = key ~= v.key and key or nil
			if v.pendingKey and not (t and t.beats) then
				-- A track with no measured beat has no bar line to wait for.
				VenueMusic.choice[v.id] = key
				switchTo(v, key, "rotation")
				v.pendingKey = nil
			end
		end
	end
	VenueMusic.spent += os.clock() - began
end

function VenueMusic.init()
	folder = node("Folder", "VenueMusic", SoundService)
	deviceOut = node("AudioDeviceOutput", "Out", folder)
	listener = node("AudioListener", "VenueMusicListener", workspace.CurrentCamera or workspace)
	wire(listener, deviceOut)
	listenerMeter = node("AudioAnalyzer", "HeardMeter", folder, { SpectrumEnabled = true })
	wire(listener, listenerMeter)
	for _, venue in Venues.list do
		if MusicBank.venues[venue.id] and WorldSpec.Venues[venue.id] then
			local v = build(venue)
			venues[venue.id] = v
			-- It owns the venue once its track plays (`load`); until then Audio's plays on.
			startVenue(v)
			task.delay(13, function()
				if not v.started then
					note(venue.id .. ": its track did not load; the previous music plays")
				end
			end)
		end
	end
	-- The lock-in track, loaded before it is needed.
	for _, v in venues do
		local lockDeck = v.decks[3]
		local track = MusicBank.tracks[MusicBank.lockIn]
		lockDeck.player.Asset = "rbxassetid://" .. tostring(track.id)
	end
	Crowd.danceBeatOf = VenueMusic.beat
	WorldFX.beatOf = VenueMusic.beat
	WorldFX.pulseOf = VenueMusic.pulse
	ShowOffController.started:Connect(onShow)
	local chained = ShowFeel.onChantBeat
	ShowFeel.onChantBeat = function(...)
		if chained then
			chained(...)
		end
		onChant(...)
	end
	Audio.musicHost = VenueMusic
	RunService.Heartbeat:Connect(update)
end

return VenueMusic
