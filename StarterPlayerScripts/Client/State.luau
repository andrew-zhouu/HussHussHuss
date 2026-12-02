-- Client-side replica of the player's state. The server sends shallow patches over the Sync
-- remote; anything can listen for a key changing. Energy is predicted locally between patches
-- so the bar responds to taps instantly.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Signal = require(ReplicatedStorage.Shared.Signal)

local State = {}

State.data = {
	power = 0,
	totalPower = 0,
	runPower = 0,
	energy = 0,
	focus = 0, -- the lock-in meter, 0..1
	focusCap = 1, -- HUSS Energy multiplier at a full meter (set by the training zone you are in)
	upgrades = { lungs = 0, capacity = 0, auto = 0, presence = 0, showmanship = 0, focus = 0 },
	ball = 1,
	move = 1,
	moveMax = 1,
	rebirths = 0,
	tutorial = Config.Tutorial.HUSS,
	counters = {},
	daily = {},
	quests = {},
	gifts = {},
	boosts = {},
	settings = { music = true, sfx = true, musicVolume = 1, effectsVolume = 1, crowdVolume = 1, reduceEffects = false, cinematics = true, popups = true },
	venues = { seen = {}, shows = {}, unlocked = {} },
	zones = { unlocked = {}, seen = {} },
	passes = {},
	server = {},
	derived = nil,
	volatile = false,
}
State.ready = false
State.anyChanged = Signal.new() -- (patch)
State.readySignal = Signal.new()

local signals = {}
local lastTapClock = 0
local pendingEnergy: number? = nil

function State.changed(key: string)
	local signal = signals[key]
	if not signal then
		signal = Signal.new()
		signals[key] = signal
	end
	return signal
end

function State.get(key: string)
	return State.data[key]
end

function State.derived()
	return State.data.derived
end

-- Runs callback now (if ready) and whenever the key changes.
function State.observe(key: string, callback)
	if State.ready then
		task.spawn(callback, State.data[key], nil)
	end
	return State.changed(key):Connect(callback)
end

function State.onReady(callback)
	if State.ready then
		task.spawn(callback)
	else
		State.readySignal:Connect(callback)
	end
end

-- Optimistic energy gain from a local tap; the next patch corrects it.
function State.predictEnergy(gain: number)
	local derived = State.data.derived
	if not derived then
		return
	end
	local old = State.data.energy
	local new = math.min(derived.capacity, old + gain)
	lastTapClock = os.clock()
	if new ~= old then
		State.data.energy = new
		State.changed("energy"):Fire(new, old, true)
	end
end

local function applyPatch(patch)
	local data = State.data
	for key, value in patch do
		local old = data[key]
		if key == "energy" then
			-- While the player is tapping, in-flight taps make the server value lag slightly behind
			-- the prediction. Ignore small backwards corrections; accept everything else.
			local derived = patch.derived or data.derived
			local slack = derived and derived.energyPerHuss * math.max(1, data.focusCap or 1) * Config.TRIPLE_MULT * 14 or 0
			local tapping = os.clock() - lastTapClock < 0.5
			if tapping and value < old and value > old - slack then
				-- Remember it, and settle on the server's number once the tapping stops.
				pendingEnergy = value
				task.delay(0.65, function()
					if pendingEnergy and os.clock() - lastTapClock >= 0.5 then
						local settled = pendingEnergy
						pendingEnergy = nil
						local before = data.energy
						data.energy = settled
						State.changed("energy"):Fire(settled, before, false)
					end
				end)
				continue
			end
			pendingEnergy = nil
		end
		data[key] = value
		local signal = signals[key]
		if signal then
			signal:Fire(value, old, false)
		end
	end
	if not State.ready and data.derived then
		State.ready = true
		State.readySignal:Fire()
	end
	State.anyChanged:Fire(patch)
end

function State.init()
	Net.event("Sync").OnClientEvent:Connect(applyPatch)
end

return State
