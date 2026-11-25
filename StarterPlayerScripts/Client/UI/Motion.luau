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
