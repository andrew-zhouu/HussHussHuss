-- Spending HUSS Power: upgrades, basketballs, moves and LOCK IN (rebirth).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Actions = require(script.Parent.Actions)
local Cosmetics = require(script.Parent.Cosmetics)
local Profiles = require(script.Parent.Profiles)

local ShopService = {}

ShopService.onUpgrade = {} -- callbacks(session, count)

local T = Config.Tutorial

local function buyUpgrade(session, id, amount)
	if type(id) ~= "string" then
		return false, "Bad request"
	end
	local upgrade = Config.getUpgrade(id)
	if not upgrade then
		return false, "Unknown upgrade"
	end
	amount = (type(amount) == "number" and amount == amount) and math.clamp(math.floor(amount), 1, 200) or 1
	local profile = session.profile
	local level = profile.upgrades[id]
	local bought = 0
	while bought < amount and level < upgrade.max do
		local cost = Formulas.upgradeCost(id, level)
		if profile.power < cost then
			break
		end
		profile.power -= cost
		level += 1
		bought += 1
	end
	if bought == 0 then
		if level >= upgrade.max then
			return false, "Already maxed!"
		end
		return false, "Not enough HUSS Power - go show off!"
	end
	profile.upgrades[id] = level
	profile.stats.upgradesBought += bought
	session.countersDirty = true
	if profile.tutorial == T.UPGRADE then
		profile.tutorial = T.DONE
		Profiles.dirty(session, "tutorial")
	end
	Profiles.dirty(session, "power", "upgrades")
	Profiles.recompute(session)
	for _, callback in ShopService.onUpgrade do
		callback(session, bought)
	end
	return true, nil
end

local function buyBall(session)
	local profile = session.profile
	local nextBall = Config.Balls[profile.ball + 1]
	if not nextBall then
		return false, "You already have the best ball in existence."
	end
	-- Its tier: a LOCK IN level to reach first (Config.tierOf). Decided here, never only in the windows.
	if Formulas.tierLocked(nextBall, profile.rebirths) then
		return false, string.format("%s opens at LOCK IN %d.", nextBall.name, Config.tierOf(nextBall))
	end
	if profile.power < nextBall.cost then
		return false, "Not enough HUSS Power - go show off!"
	end
	profile.power -= nextBall.cost
	profile.ball = nextBall.id
	Profiles.dirty(session, "power", "ball")
	Profiles.recompute(session)
	Profiles.notify(session.player, "unlock", { kind = "ball", id = nextBall.id, name = nextBall.name })
	return true, nil
end

local function buyMove(session)
	local profile = session.profile
	local nextMove = Config.Moves[profile.moveMax + 1]
	if not nextMove then
		return false, "You know every move there is."
	end
	if Formulas.tierLocked(nextMove, profile.rebirths) then
		return false, string.format("%s opens at LOCK IN %d.", nextMove.name, Config.tierOf(nextMove))
	end
	if profile.power < nextMove.cost then
		return false, "Not enough HUSS Power - go show off!"
	end
	profile.power -= nextMove.cost
	profile.moveMax = nextMove.id
	profile.move = nextMove.id
	Profiles.dirty(session, "power", "move", "moveMax")
	Profiles.recompute(session)
	Profiles.notify(session.player, "unlock", { kind = "move", id = nextMove.id, name = nextMove.name })
	return true, nil
end

local function equipMove(session, id)
	if type(id) ~= "number" or id ~= id then -- (id ~= id: NaN, which would pass every comparison below)
		return false, "Bad request"
	end
	id = math.floor(id)
	local profile = session.profile
	if id < 1 or id > profile.moveMax then
		return false, "You haven't learned that move yet."
	end
	profile.move = id
	Profiles.dirty(session, "move")
	Profiles.recompute(session)
	return true, nil
end

local function rebirth(session)
	local profile = session.profile
	local requirement = Formulas.rebirthRequirement(profile.rebirths)
	if profile.runPower < requirement then
		return false, "Not locked in enough yet."
	end
	if session.busyUntil > workspace:GetServerTimeNow() then
		return false, "Finish showing off first."
	end
	profile.rebirths += 1
	profile.power = 0
	profile.runPower = 0
	profile.energy = 0
	for _, upgrade in Config.Upgrades do
		profile.upgrades[upgrade.id] = 0
	end
	profile.ball = 1
	profile.move = 1
	profile.moveMax = 1
	profile.stats.runBest = 0 -- a new run: rewards are sized by its show-offs (Formulas.rewardBasis)
	session.countersDirty = true
	session.focus = 0
	Profiles.dirty(session, "power", "runPower", "energy", "upgrades", "ball", "move", "moveMax", "rebirths", "focus")
	Profiles.recompute(session)
	-- Venues and training zones are not touched: what you unlocked stays unlocked. (A new LOCK IN
	-- level can open something that asks for one.)
	Profiles.refreshUnlocks(session, true)

	local character = session.player.Character
	if character then
		Cosmetics.refresh(character, profile.rebirths)
	end
	Profiles.notifyAll("rebirth", {
		uid = session.player.UserId,
		name = session.player.DisplayName,
		level = profile.rebirths,
		form = Formulas.transformation(profile.rebirths).name,
	})
	return true, nil
end

-- (popups: HUSS POP-UPS, the floating words, numbers and sparks of a HUSS; client only, like the others.)
local SWITCH_SETTINGS = { music = true, sfx = true, reduceEffects = true, cinematics = true, popups = true }
local VOLUME_SETTINGS = { musicVolume = true, effectsVolume = true, crowdVolume = true }

local function setSetting(session, key, value)
	if SWITCH_SETTINGS[key] and type(value) == "boolean" then
		session.profile.settings[key] = value
	elseif VOLUME_SETTINGS[key] and type(value) == "number" and value == value then
		session.profile.settings[key] = math.clamp(math.floor(value * 10 + 0.5) / 10, 0, 1) -- tenths
	else
		return false, "Bad request"
	end
	Profiles.dirty(session, "settings")
	return true, nil
end

function ShopService.init()
	Actions.register("buyUpgrade", buyUpgrade)
	Actions.register("buyBall", buyBall)
	Actions.register("buyMove", buyMove)
	Actions.register("equipMove", equipMove)
	Actions.register("rebirth", rebirth)
	Actions.register("setSetting", setSetting)
end

return ShopService
