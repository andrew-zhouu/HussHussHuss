-- HUSS input: tap / click / hold anywhere (or the big button), predicted locally and sent to
-- the server in small batches.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Signal = require(ReplicatedStorage.Shared.Signal)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local Audio = require(script.Parent.Audio)
local CharacterFX = require(script.Parent.CharacterFX)
local State = require(script.Parent.State)

local HussController = {}

HussController.tapped = Signal.new() -- (gain, triple, beatInTriple 1..3)
HussController.blocked = Signal.new() -- ("full" | "busy")
HussController.auto = Signal.new() -- (gain, count): Auto HUSS landed (the server's own; this client only shows it)
HussController.enabled = true -- false during show-offs

-- Auto HUSS is the server's (HussService): what reaches this client is its energy, in the state's patches. A
-- rise in one, while you are not HUSSing yourself and of no more than Auto HUSS makes in AUTO_WINDOW seconds, is
-- Auto HUSS landing; anything larger is something else (a refill, a cheer). Nothing here changes what is earned.
local AUTO_QUIET = 0.6 -- seconds after a HUSS of your own in which a rise is taken to be yours
local AUTO_WINDOW = 1 -- the most Auto HUSS can have made since the last patch (the server steps five times a second)

local localPlayer = Players.LocalPlayer
local hussEvent = Net.event("Huss")

local pending = 0
local streak = 0
local lastTap = 0
local tokens = Config.HUSS_BURST
local tokenClock = os.clock()
local holds = 0 -- number of inputs currently holding HUSS
local holdTimer = 0
local lastFullNotice = 0

-- Outside every training zone a HUSS is worth Config.TOWN_HUSS_MULT (since 2026-12-01): the server's rule
-- (HussService.apply), with the same test of where you stand, so the bar predicts what the server will say.
function HussController.placeMult(): number
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") and WorldSpec.trainingZoneAt(root.Position) then
		return 1
	end
	return Config.TOWN_HUSS_MULT
end

-- The rhythm: every third HUSS in a row is the big one.
local function nextBeat(clock: number): (boolean, number)
	if clock - lastTap > Config.STREAK_TIMEOUT then
		streak = 0
	end
	lastTap = clock
	streak += 1
	return streak % Config.TRIPLE_EVERY == 0, (streak - 1) % Config.TRIPLE_EVERY + 1
end

-- The HUSS itself: the body, the sound, and the signal everything else listens to.
local function perform(gain: number, triple: boolean, beat: number)
	CharacterFX.huss(localPlayer, triple)
	if Audio.classic then -- (HussFeel plays the HUSS otherwise)
		Audio.play(triple and "hussBig" or "huss", { pitch = 0.92 + beat * 0.06 + math.random() * 0.04 })
	end
	HussController.tapped:Fire(gain, triple, beat)
end

function HussController.tap(): boolean
	if not State.ready or not HussController.enabled then
		return false
	end
	local derived = State.derived()
	local clock = os.clock()
	tokens = math.min(Config.HUSS_BURST, tokens + (clock - tokenClock) * Config.MAX_HUSS_PER_SECOND)
	tokenClock = clock
	if tokens < 1 then
		return false
	end
	if State.get("energy") >= derived.capacity then
		if clock - lastFullNotice > 0.35 then
			lastFullNotice = clock
			HussController.blocked:Fire("full")
		end
		return false
	end
	tokens -= 1
	local triple, beat = nextBeat(clock)
	local focusMult = 1 + (State.get("focus") or 0) * ((State.get("focusCap") or 1) - 1)
	local gain = derived.energyPerHuss * (triple and Config.TRIPLE_MULT or 1) * focusMult * HussController.placeMult()
	State.predictEnergy(gain)
	pending += 1
	perform(gain, triple, beat)
	return true
end

-- A HUSS that earns nothing and is never sent: the UI lab's, to see and hear HUSSing for as long
-- as it likes, past a full tank. Same rhythm, body and sound as a real one.
function HussController.rehearse(): boolean
	if not State.ready or not HussController.enabled then
		return false
	end
	local triple, beat = nextBeat(os.clock())
	perform(0, triple, beat)
	return true
end

-- The on-screen button and held keys/mouse call these.
function HussController.holdBegin()
	holds += 1
	holdTimer = 0
	HussController.tap()
end

function HussController.holdEnd()
	holds = math.max(0, holds - 1)
end

-- The energy just changed. An Auto HUSS (see AUTO_QUIET) is shown as one: the body HUSSes, as other players
-- already see it do (the server's HussBeat), and whoever listens to HussController.auto answers (the HUD).
-- Before this the local player's own Auto HUSS had no picture or sound at all (Andrew, 2026-11-30).
local function onEnergy(new: number, old: number?, predicted: boolean?)
	if predicted or type(old) ~= "number" or new <= old or not HussController.enabled then
		return
	end
	local derived = State.derived()
	if not derived or derived.autoRate <= 0 then
		return
	end
	if os.clock() - lastTap < AUTO_QUIET or pending > 0 or holds > 0 then
		return
	end
	local focusMult = 1 + (State.get("focus") or 0) * ((State.get("focusCap") or 1) - 1)
	local each = derived.energyPerHuss * focusMult * HussController.placeMult()
	local gain = new - old
	local count = math.floor(gain / each + 0.5)
	if count < 1 and new >= derived.capacity then
		count = 1 -- the last one, cut short by a full tank
	end
	if count < 1 or count > math.ceil(derived.autoRate * AUTO_WINDOW) + 1 then
		return
	end
	CharacterFX.huss(localPlayer, false)
	HussController.auto:Fire(gain, count)
end

function HussController.init()
	State.changed("energy"):Connect(onEnergy)
	local held = {}
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local isHuss = input.UserInputType == Enum.UserInputType.MouseButton1
			or input.KeyCode == Enum.KeyCode.F
			or input.KeyCode == Enum.KeyCode.ButtonR2
			or input.KeyCode == Enum.KeyCode.ButtonX
		if isHuss then
			held[input] = true
			HussController.holdBegin()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if held[input] then
			held[input] = nil
			HussController.holdEnd()
		end
	end)
	-- Touch: taps on the world HUSS (drags still move the camera).
	UserInputService.TouchTap:Connect(function(_, processed)
		if not processed then
			HussController.tap()
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		table.clear(held)
		holds = 0
	end)

	local sendTimer = 0
	RunService.Heartbeat:Connect(function(dt)
		if holds > 0 then
			holdTimer += dt
			local interval = 1 / Config.HOLD_REPEAT_RATE
			while holdTimer >= interval do
				holdTimer -= interval
				HussController.tap()
			end
		end
		sendTimer += dt
		if sendTimer >= 0.12 and pending > 0 then
			sendTimer = 0
			hussEvent:FireServer(pending)
			pending = 0
		end
	end)
end

return HussController
