-- HussFeel: how a HUSS sounds and looks, the most repeated thing in the game.
--
-- One HUSS, in time (the body's timing is HussAnim's; nothing here moves it):
--   the tap      the button, the floating word and the push start at once (Hud, HussAnim)
--   the push     the breath out; or, voiced, a word of the take, started so its vowel lands on the floor
--   the floor    the ball (a different dribble take each time), a ring and a puff where it hit
--   third beat   the hard bounce, the body's weight, a gold ring, and, as momentum builds, sparks
--
-- The voice is a recording of one person saying HUSS HUSS HUSS (VoiceTakes, measured): its beats are
-- 212 and 190 ms apart, and held, the HUSSes come every 182 ms, so each word goes on its own ball
-- contact, first word on the first beat, the big one on the third, and three together sound like
-- the take. Which cycles of three say it (`sayRecorded`):
--   tapped deliberately (SLOW apart, or a fresh streak)   every word: HUSS. HUSS. HUSS!
--   held, or tapped fast                                   a whole HUSS HUSS HUSS!, then a breath:
--                                                          two cycles of rest while grounded, one
--                                                          once charging (the build)
--   mashed (under WORD_GAP apart)                          the big HUSS! only: words would overlap
--   the tap that fills the tank                            the big HUSS!, whatever the beat
-- Unvoiced beats keep the breath. A word still sounding when the next starts fades out (Audio.say).
--
-- Momentum (`drive`, 0 to 1) is how into it the player is: in a training zone it is the zone's
-- meter, elsewhere a gentler build from a steady streak. The feel grows with it in three steps and
-- then holds, so ten seconds of HUSSing build to something and stay there:
--   grounded (under 0.35)   ball and breath; the phrase with long rests
--   charging (0.35 to 0.7)  a glow builds around the player, the third beat throws sparks, shorter rests
--   locked in (0.7 and up)  a kick under the third, a star where it lands, the voice a little louder
-- Momentum never adds sounds faster than the taps: every layer belongs to a beat.
--
-- Everything here is pooled: a handful of emitters that move to where the ball lands, one light.
-- `Audio.classic` gives back the sounds the game had before (HussController, ShowOffController).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Audio = require(script.Parent.Audio)
local CharacterFX = require(script.Parent.CharacterFX)
local HussController = require(script.Parent.HussController)
local SoundBank = require(script.Parent.SoundBank)
local State = require(script.Parent.State)
local VFX = require(script.Parent.VFX)
local Hud = require(script.Parent.UI.Hud)

local HussFeel = {}

HussFeel.mode = "new" -- "new" | "classic": mirrors Audio.classic (setMode)
HussFeel.voice = "recorded" -- "recorded" | "off" (the breath) | "tts" (the old text-to-speech, lab only)
HussFeel.voiceMode = "build" -- "build" | "every" | "big": which HUSSes say their word
HussFeel.syncOffset = 0 -- seconds the word lands after the ball (the sound lab's SYNC, to judge by ear)
-- The HUSS that fills the tank says the big word; CrowdReact may say it bigger instead (a drawn-out
-- shout, by chance): function(atSeconds) -> true when it did.
HussFeel.onFill = nil
HussFeel.driveOverride = nil :: number? -- the UI lab can pin momentum to try a stage
HussFeel.drive = 0
HussFeel.spent = 0 -- seconds of CPU this module has used, all told (the UI lab's `fx perf`)

local localPlayer = Players.LocalPlayer

-- Colours: the game's code. Cyan is energy, gold is the third beat and HUSS Power, orange is lock-in.
local WHITE = Color3.new(1, 1, 1)
local CYAN = Color3.fromRGB(110, 230, 255)
local GOLD = Color3.fromRGB(255, 205, 70)
local ORANGE = Color3.fromRGB(255, 140, 40)

local GROUNDED, LOCKED = 0.35, 0.7

local lastTap = 0
local streak = 0
local pulse = 0 -- the light's kick on a beat, decaying
local wasFull = nil
local fx = nil -- the pooled emitters

-- The body's timing (HussAnim, HussStyle): a rep lasts this much of the gap between taps, within
-- these bounds, and the ball meets the floor this far into it.
local REP_OF_INTERVAL, REP_MIN, REP_MAX, FLOOR_AT = 0.94, 0.17, 0.34, 0.30

local function emitter(parent: Instance, props)
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.LightInfluence = 0
	for key, value in props do
		e[key] = value
	end
	e.Parent = parent
	return e
end

local function buildPool()
	local anchor = Instance.new("Part")
	anchor.Name = "HussFeelFX"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Parent = VFX.folder()
	local spot = Instance.new("Attachment")
	spot.Parent = anchor
	local pool = { anchor = anchor, spot = spot }
	-- A ring of light flat on the floor where the ball hits.
	pool.ring = emitter(spot, {
		Texture = "rbxasset://textures/particles/explosion01_shockwave_main.dds",
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(0.01),
		Lifetime = NumberRange.new(0.26),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.4, 2.1), NumberSequenceKeypoint.new(1, 2.8) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.6, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		LightEmission = 1,
		Brightness = 2,
	})
	-- The third beat's ring: wider, gold, a little slower.
	pool.bigRing = emitter(spot, {
		Texture = "rbxasset://textures/particles/explosion01_shockwave_main.dds",
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(0.01),
		Lifetime = NumberRange.new(0.34),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(0.35, 4.2), NumberSequenceKeypoint.new(1, 5.6) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.55, 0.4), NumberSequenceKeypoint.new(1, 1) }),
		LightEmission = 1,
		Brightness = 3,
	})
	-- A puff of floor dust, low and quick.
	pool.dust = emitter(spot, {
		Texture = VFX.TEXTURES.smoke,
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(75, 75),
		Speed = NumberRange.new(3, 7),
		Drag = 6,
		Acceleration = Vector3.new(0, 1.5, 0),
		Lifetime = NumberRange.new(0.3, 0.45),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1.3) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		Rotation = NumberRange.new(0, 360),
		Color = ColorSequence.new(Color3.fromRGB(225, 230, 240)),
		LightInfluence = 0.6,
	})
	-- Sparks off the floor on the third beat: short streaks flying out low.
	pool.sparks = emitter(spot, {
		Texture = VFX.TEXTURES.spark,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(70, 70),
		Speed = NumberRange.new(16, 26),
		Drag = 5,
		Acceleration = Vector3.new(0, -20, 0),
		Lifetime = NumberRange.new(0.18, 0.3),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.32), NumberSequenceKeypoint.new(1, 0.05) }),
		LightEmission = 1,
		Brightness = 2,
	})
	-- A star where the locked-in third beat lands, for a blink.
	pool.star = emitter(spot, {
		Texture = VFX.TEXTURES.spark,
		Speed = NumberRange.new(0),
		Lifetime = NumberRange.new(0.12),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3.2), NumberSequenceKeypoint.new(1, 0.4) }),
		Rotation = NumberRange.new(0, 90),
		LightEmission = 1,
		Brightness = 4,
	})
	return pool
end

-- The player's light: energy gathering on them as momentum builds.
local glow = nil
local function ensureGlow()
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	if glow and glow.Parent == root then
		return glow
	end
	glow = Instance.new("PointLight")
	glow.Name = "HussMomentum"
	glow.Brightness = 0
	glow.Range = 10
	glow.Shadows = false
	glow.Color = CYAN
	glow.Parent = root
	return glow
end

local function inZone(): boolean
	return Hud.trainingZone ~= nil and Hud.trainingUnlocked == true
end

local function targetDrive(clock: number): number
	if HussFeel.driveOverride then
		return HussFeel.driveOverride
	end
	if clock - lastTap > Config.STREAK_TIMEOUT then
		return 0
	end
	if inZone() then
		return math.clamp(State.get("focus") or 0, 0, 1)
	end
	-- Outside a zone a steady streak builds a little, never past charging.
	return math.clamp((streak - 6) / 30, 0, 0.45)
end

-- The recorded voice: which word of the take this HUSS says (1, 2 or 3), or nil for the breath.
-- The cycle is decided on its first beat (see the top of this file).
local SLOW, WORD_GAP = 0.3, 0.13
local phrase = { voiced = false, rests = 0, pitch = 1 }

local function wordFor(beat: number, interval: number, drive: number, filled: boolean): number?
	local mode = HussFeel.voiceMode
	if beat == 1 then
		if mode == "every" or interval >= SLOW then
			phrase.voiced = true
		elseif mode == "big" then
			phrase.voiced = false
		else
			phrase.voiced = phrase.rests >= (drive >= GROUNDED and 1 or 2)
		end
		phrase.rests = phrase.voiced and 0 or phrase.rests + 1
		-- The same person, never quite the same twice: one small drift for the whole phrase.
		phrase.pitch = 0.99 + math.random() * 0.02
	end
	if filled or (beat == 3 and mode == "big") then
		return 3
	end
	if not phrase.voiced then
		return nil
	end
	if interval < WORD_GAP then
		return beat == 3 and 3 or nil
	end
	return beat
end

-- The voice before the recording, kept for the sound lab: Roblox's text-to-speech on the third beat
-- (and, locked in and tapped slowly, more). "every" says every beat, "big" the third.
local QUICK = 0.24
local function ttsVoiced(beat: number, interval: number): boolean
	local mode = HussFeel.voiceMode
	if not Audio.voicesReady then
		return false
	elseif mode == "every" then
		return true
	elseif mode == "big" or beat == 3 then
		return beat == 3
	end
	if interval < QUICK then
		return false
	end
	local drive = HussFeel.drive
	return drive >= LOCKED or (beat == 1 and drive >= GROUNDED)
end

local function onTapped(gain: number, triple: boolean, beat: number)
	if Audio.classic then
		return
	end
	local clock = os.clock()
	local interval = clock - lastTap
	if interval > Config.STREAK_TIMEOUT then
		streak = 0
	end
	streak += 1
	lastTap = clock
	local drive = HussFeel.drive
	-- When the ball will meet the floor: the body's own answer (it knows its smoothed tempo, and that
	-- a tap during a crossing waits for the catch); failing that, the push takes FLOOR_AT of a rep.
	local rep = math.clamp(interval * REP_OF_INTERVAL, REP_MIN, REP_MAX)
	local contact = CharacterFX.untilFloor(localPlayer) or FLOOR_AT * rep
	local voice = HussFeel.voice
	if voice == "recorded" and Audio.recorded.ready then
		-- A real HUSS that filled the tank is the last for a while: it says the big one.
		local derived = State.derived()
		local filled = gain > 0 and derived ~= nil and (State.get("energy") or 0) >= derived.capacity
		local word = wordFor(beat, interval, drive, filled)
		if filled and HussFeel.onFill and HussFeel.onFill(contact + HussFeel.syncOffset) then
			return
		end
		if word then
			-- The word lands with the ball: its vowel on the floor (Audio starts it that much early).
			Audio.say("player", Audio.recorded.player.words[word], {
				at = contact + HussFeel.syncOffset,
				volume = SoundBank.recorded.player.volume * (0.88 + 0.2 * drive),
				pitch = phrase.pitch,
				trace = "huss" .. word,
			})
			return
		end
	elseif voice == "tts" and ttsVoiced(beat, interval) then
		local pitch = beat == 3 and 1 or (0.98 + beat * 0.02)
		local volume = beat == 3 and 1 or (0.7 + 0.3 * drive)
		Audio.voice(triple and "hussBig" or "huss", { at = contact + HussFeel.syncOffset, pitch = pitch, volume = volume })
		if triple then
			-- Under the big one, a breath for body.
			Audio.cue("breathBig", { volume = 0.35, delay = 0.01 })
		end
		return
	end
	Audio.cue(triple and "breathBig" or "breath", { volume = 0.85 + 0.25 * drive, pitch = 0.96 + beat * 0.03, delay = 0.01 })
end

-- The ball meets the floor (any player's: HUSSes and show-off dribbles alike).
local function onBounced(player: Player, position: Vector3, big: boolean?)
	if Audio.classic then
		return
	end
	if player ~= localPlayer then
		-- Other players: their ball, softer with distance, and nothing to look at.
		local camera = workspace.CurrentCamera
		local distance = camera and (camera.CFrame.Position - position).Magnitude or 0
		local volume = math.clamp(1 - distance / 70, 0, 1) * 0.6
		if volume > 0.05 then
			Audio.cue("ball", { volume = volume })
		end
		return
	end
	local drive = HussFeel.drive
	Audio.cue("ball", { volume = 0.85 + 0.2 * drive })
	if big then
		Audio.cue("ballBig", { volume = 0.7 + 0.4 * drive })
		Audio.cue("body", { volume = 0.5 + 0.5 * drive })
		if drive >= LOCKED then
			Audio.cue("kick", { volume = 0.8 })
		end
	end
	pulse = big and 1 or 0.45
	if VFX.quiet or not fx then
		return
	end
	-- In a show-off the move owns the picture: the ball's sound, a little dust, no more.
	fx.anchor.CFrame = CFrame.new(position + Vector3.new(0, 0.15, 0))
	fx.dust:Emit(VFX.count(big and 4 or 2))
	if Hud.cinematic then
		return
	end
	if not VFX.popup("floor") then
		return -- HUSS POP-UPS off (SETTINGS): the ball's sound and its dust, no rings or sparks
	end
	local hot = drive >= LOCKED
	local ringColor = big and (hot and ORANGE or GOLD) or WHITE:Lerp(CYAN, math.clamp(drive * 1.5, 0, 1))
	fx.ring.Color = ColorSequence.new(WHITE:Lerp(ringColor, 0.5), ringColor)
	fx.ring:Emit(1)
	if big then
		fx.bigRing.Color = ColorSequence.new(WHITE:Lerp(ringColor, 0.35), ringColor)
		fx.bigRing:Emit(1)
		if drive >= GROUNDED then
			fx.sparks.Color = ColorSequence.new(WHITE, hot and ORANGE or GOLD)
			fx.sparks:Emit(VFX.count(hot and 9 or 6))
		end
		if hot and not VFX.reduceEffects then
			fx.star.Color = ColorSequence.new(WHITE:Lerp(ORANGE, 0.3))
			fx.star:Emit(1)
		end
	end
end

-- Show-offs that end in HUSSes: those beats are the performer's own taps, said aloud: the take's
-- words in order, the big one on the big beat.
local finisher = { count = 0, last = 0 }
local function onHussBeat(player: Player, big: boolean, isFinisher: boolean)
	if Audio.classic or not isFinisher or player ~= localPlayer then
		return
	end
	local clock = os.clock()
	if clock - finisher.last > 0.9 then
		finisher.count = 0
	end
	finisher.last = clock
	finisher.count += 1
	-- The show's own push reaches the floor about as fast as a quick HUSS does (the body says exactly).
	if HussFeel.voice == "recorded" and Audio.recorded.ready then
		local word = big and 3 or math.min(finisher.count, 2)
		Audio.say("player", Audio.recorded.player.words[word], {
			at = (CharacterFX.untilFloor(localPlayer) or 0.075) + HussFeel.syncOffset,
			volume = SoundBank.recorded.player.volume * 1.05,
			trace = "huss" .. word,
		})
	elseif HussFeel.voice == "tts" and Audio.voicesReady then
		Audio.voice(big and "hussBig" or "huss", { at = 0.075, volume = 1.1 })
	else
		Audio.cue(big and "breathBig" or "breath", { volume = 1.2 })
	end
end

-- Energy: nearly full, the third beat rises in pitch with it; full, a ring of gold at the feet and a
-- flare of the light (the sound and the SHOW OFF button are the HUD's: Hud fullCue).
local function onEnergy()
	local derived = State.derived()
	if not derived or Audio.classic then
		return
	end
	local fraction = (State.get("energy") or 0) / math.max(derived.capacity, 1)
	local full = fraction >= 0.999
	if full and wasFull == false and not Hud.cinematic and not VFX.quiet then
		local character = localPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			VFX.ring(root.Position - Vector3.new(0, 2.8, 0), GOLD, 2, 12, 0.5)
			pulse = 1.6
		end
	end
	wasFull = full
end

function HussFeel.setMode(mode: string)
	if mode == "new" or mode == "classic" then
		HussFeel.mode = mode
		Audio.classic = mode == "classic"
	end
	return HussFeel.mode
end

-- Counts the time a handler takes into HussFeel.spent.
local function timed(handler)
	return function(...)
		local began = os.clock()
		handler(...)
		HussFeel.spent += os.clock() - began
	end
end

function HussFeel.init()
	fx = buildPool()
	Audio.classic = false
	HussController.tapped:Connect(timed(onTapped))
	CharacterFX.bounced:Connect(timed(onBounced))
	CharacterFX.hussBeat:Connect(timed(onHussBeat))
	State.changed("energy"):Connect(timed(onEnergy))

	-- Momentum and the light, every frame.
	RunService.RenderStepped:Connect(timed(function(dt)
		local clock = os.clock()
		local target = targetDrive(clock)
		local drive = HussFeel.drive
		local rate = target > drive and 0.9 or 0.5
		drive += math.clamp(target - drive, -rate * dt, rate * dt)
		HussFeel.drive = drive
		pulse = math.max(0, pulse - dt * 4)
		local light = ensureGlow()
		if light then
			if Audio.classic or VFX.quiet then
				light.Brightness = 0
				return
			end
			local hot = drive >= LOCKED
			light.Color = hot and ORANGE or CYAN:Lerp(GOLD, math.max(0, drive - 0.5))
			light.Range = 8 + drive * 8
			light.Brightness = math.max(0, drive - 0.2) * 1.4 + pulse * (0.3 + drive * 0.9)
		end
	end))
end

return HussFeel
