-- ASCENSION, move 8 (the Ascension clip, a pilot: Moves.luau), its effects and sound, in the shape of MeteorFX:
-- begin(ctx) as the clip starts, events (handlers by the clip's event names), wave(clip) (the
-- shockwave the crowd reacts to, or nil). A stub so far: no effects of its own.
-- DevFlags.ascensionCameraOnly: every shared effect is off for the move (VFX.quiet: the shared impact, the
-- crowd's confetti, the CO2 jets, the ball's trail), as MeteorFX does it. Sound stays. VFX.quiet is
-- put back as it was when the last such move ends.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DevFlags = require(ReplicatedStorage.Shared.DevFlags)
local VFX = require(script.Parent.VFX)

local AscensionFX = {}

local quieting, quietBefore = 0, false

function AscensionFX.begin(ctx)
	if not DevFlags.ascensionCameraOnly then
		return
	end
	if quieting == 0 then
		quietBefore = VFX.quiet
	end
	quieting += 1
	VFX.quiet = true
	while ctx.progress() do
		task.wait(0.1)
	end
	quieting -= 1
	if quieting == 0 then
		VFX.quiet = quietBefore
	end
end

AscensionFX.events = {}

function AscensionFX.wave(_clip)
	return nil
end

return AscensionFX
