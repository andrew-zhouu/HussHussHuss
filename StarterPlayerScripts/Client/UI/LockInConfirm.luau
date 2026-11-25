-- LockInConfirm: the one two-step confirmation LOCK IN asks for, in either look (Andrew, 2026-11-25: the
-- classic panel's fast double click could reset a run; a player must confirm on purpose whichever look is
-- on). The Foil window (LockInWindow) and the classic panel (Panels' `lockin`) both press through it.
--
--   idle     nothing asked yet
--   arming   the first press was just made; for Motion.lockInArming seconds a press is the rest of a
--            double tap and is ignored (the Foil button's bar fills in gold through it)
--   armed    a press now is the second one; after WINDOW seconds unanswered it goes back to idle
--   sending  the second press sent the request; nothing else is sent until the server answers
--
-- Only the second press sends, and only once: `send` runs a single time and its answer ends the round.
-- What each look draws for a stage is its own; `changed` fires on every change of stage.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Shared.Signal)
local Motion = require(script.Parent.Motion)

local LockInConfirm = {}

LockInConfirm.WINDOW = 4 -- seconds the second press is waited for, once armed
LockInConfirm.changed = Signal.new() -- (stage)

local stage = "idle"
local armedAt = 0 -- os.clock() from which a press is the second one
local token = 0 -- a new round, a reset or a send makes the timers of the one before do nothing

local function set(newStage: string)
	if stage == newStage then
		return
	end
	stage = newStage
	LockInConfirm.changed:Fire(stage)
end

function LockInConfirm.stage(): string
	return stage
end

-- When the arming moment ends (os.clock()), for a bar that fills through it.
function LockInConfirm.armedAt(): number
	return armedAt
end

-- The share of the confirmation window left (1 at its start, 0 at its end).
function LockInConfirm.left(): number
	return math.clamp((armedAt + LockInConfirm.WINDOW - os.clock()) / LockInConfirm.WINDOW, 0, 1)
end

-- Back to the first step (the window opened or closed, the run is no longer ready). A request already
-- out is not taken back: it ends its round itself.
function LockInConfirm.reset()
	token += 1
	if stage ~= "sending" then
		set("idle")
	end
end

-- A press. send() -> (ok, message?) makes the request; it is called on the second press only.
-- Returns what the press did: "asked" (the first press), "ignored" (arming, or a request already out),
-- "sent" (the second press, and the server said yes) or "refused" (the second press, and it said no, or
-- could not be reached), with the server's message.
function LockInConfirm.press(send: () -> (boolean, string?)): (string, string?)
	if stage == "sending" or stage == "arming" then
		return "ignored", nil
	end
	if stage == "idle" then
		token += 1
		local round = token
		local arming = Motion.lockInArming
		armedAt = os.clock() + arming
		set(arming > 0 and "arming" or "armed")
		if arming > 0 then
			task.delay(arming, function()
				if token == round and stage == "arming" then
					set("armed")
				end
			end)
		end
		task.delay(arming + LockInConfirm.WINDOW, function()
			if token == round and (stage == "armed" or stage == "arming") then
				set("idle")
			end
		end)
		return "asked", nil
	end
	-- Armed: this is the second press.
	token += 1
	set("sending")
	local ok, message = send()
	set("idle")
	return ok and "sent" or "refused", message
end

-- For the UI lab.
function LockInConfirm.info(): string
	if stage == "armed" then
		return string.format("armed (%.1f s left)", LockInConfirm.left() * LockInConfirm.WINDOW)
	end
	return stage
end

return LockInConfirm
