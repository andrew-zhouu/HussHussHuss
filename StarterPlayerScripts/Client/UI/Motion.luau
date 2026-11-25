-- Motion: the timings of the Glaze look's interface motion (UI Overhaul 2.0), in one place.
--
-- Copied from the design's token file (assets/ui/reference/ui2/tokens.json, `motion`), which stays
-- as the record of what was asked for; from here on this file is the authority. Seconds.
--
-- Every piece of it is cosmetic and runs after what the input does: nothing here may sit in front of
-- HUSS (HussController answers on the frame of the input; the HUD calls the press after it).
--
-- REDUCE EFFECTS (the game's setting, VFX.reduceEffects) and Roblox's own Reduce Motion
-- (GuiService.ReducedMotionEnabled) both give the reduced variant: no squash, no overshoot, no hover
-- lift or tilt, no scale on windows; a short plain ease instead (tokens.json, `motion.reduced`).

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local VFX = require(script.Parent.Parent.VFX)

local Motion = {}

local QUAD = Enum.EasingStyle.Quad
local BACK = Enum.EasingStyle.Back
local OUT = Enum.EasingDirection.Out
local IN = Enum.EasingDirection.In

-- A button pressed: the face drops onto its lip (lip - 1) and the button squashes.
Motion.press = { time = 0.07, style = QUAD, direction = OUT, squash = Vector2.new(1.05, 0.88) }
-- Let go: back to rest with one bounce. (The design asks for an overshoot of about 1.9; the engine's
-- Back ease has one fixed overshoot, about 1.7, which is the closest it offers.)
Motion.release = { time = 0.38, style = BACK, direction = OUT }
-- The pointer over a button (mouse only): it lifts, grows, tilts and brightens.
Motion.hover = { time = 0.12, out = 0.2, style = QUAD, direction = OUT, lift = 3, grow = 1.07, tilt = -2, brighten = 0.07 }
-- A window opening from 90% with a spring, the dim behind it fading in; closing to 94% and gone.
Motion.windowOpen = { time = 0.24, style = BACK, direction = OUT, from = 0.9, dim = 0.12 }
Motion.windowClose = { time = 0.1, style = QUAD, direction = IN, to = 0.94 }
-- The reduced variant: one plain, short change for everything that would have moved.
Motion.reducedChange = { time = 0.12, style = QUAD, direction = OUT }

-- The Foil collection (tokens.json `motion`). A deal: cards arrive left to right when the window opens,
-- each rising from `rise` below, the whole deal over within `within`.
Motion.dealIn = { time = 0.18, stagger = 0.025, rise = 12, within = 0.35, style = BACK, direction = OUT }
-- A step of the carousel: a spring with one overshoot (the design asks about 1.4: Back's is fixed);
-- reduced, a plain 0.15 with none.
Motion.carouselStep = { time = 0.44, style = BACK, direction = OUT, reduced = 0.15 }
-- The featured picture arriving: it drops from `drop` above, squashed, lands a little low and wide.
Motion.featuredArrives = { time = 0.44, drop = 30, from = Vector2.new(0.8, 1.2), land = Vector2.new(1.08, 0.9), landAt = 0.6 }
-- The pointer on a card (mouse only): it lifts and tilts, and the light crosses it once.
Motion.cardHover = { time = 0.3, lift = 10, tilt = -1.5, sweep = 0.75, gridLift = 7, gridTilt = -1.2, style = BACK, direction = OUT }
-- What moves by itself: only the thing you can buy (the next ball when you can afford it).
Motion.idle = { ringBreath = 1.8, sweepEvery = 4.2, sweepDelay = 1.2, bobPeriod = 3, bobDistance = 6, raysTurn = 22, slotBreath = 1.4 }
-- Buying: the button's press, the new card's pop, the seal stamped on the ball it replaces, the
-- meter's slot and count, the multiplier flying up, then the showcase moving on to the next ball.
Motion.buy = { cardPop = 0.6, popLift = 14, popScale = 1.08, sealStamp = 0.5, sealFrom = 2.6, sealSpin = -40, meterTick = 0.45, tickScale = 1.35, tickTilt = -6, flyUp = 0.9, flyRise = 80, advanceAfter = 0.95 }
-- A refused buy: the server's words stay on the comparison line this long; the button shakes its head.
Motion.refusal = { hold = 2.5, shakes = 6, distance = 6, step = 0.035 }
-- LOCK IN (Glaze): after the first press the button is arming this long; presses in it are ignored, so
-- a double tap cannot reset a run (the lead, 2026-11-25). The confirmation window starts after it. 0 turns it off.
-- It shows: the button's bar fills in gold over it, then the button flashes (lockInArmed: how white,
-- how long) and the bar runs down through the confirmation window.
Motion.lockInArming = 0.45
Motion.lockInArmed = { flash = 0.35, time = 0.3 }
-- Showcase and grid cross-fade.
Motion.viewSwitch = { time = 0.22 }
-- Finishing the set: one short burst of gold confetti inside the window.
Motion.complete = { pieces = 36, time = 1.3, hairline = 0.4 }

-- For the UI lab: true / false to force the reduced variant; nil follows the settings.
Motion.forceReduced = nil :: boolean?

function Motion.reduced(): boolean
	if Motion.forceReduced ~= nil then
		return Motion.forceReduced
	end
	if VFX.reduceEffects or VFX.reducedMotion == true then
		return true
	end
	if VFX.reducedMotion == false then
		return false
	end
	local ok, value = pcall(function()
		return GuiService.ReducedMotionEnabled
	end)
	return ok and value == true
end

-- TweenInfo for one of the specs above (a press is plain Quad either way; a release loses its
-- overshoot when reduced).
function Motion.info(spec, duration: number?): TweenInfo
	local style, direction = spec.style, spec.direction
	if Motion.reduced() and style == BACK then
		style, direction = QUAD, OUT
	end
	return TweenInfo.new(duration or spec.time, style, direction)
end

function Motion.tween(instance: Instance, spec, goal, duration: number?): Tween
	local tween = TweenService:Create(instance, Motion.info(spec, duration), goal)
	tween:Play()
	return tween
end

return Motion
