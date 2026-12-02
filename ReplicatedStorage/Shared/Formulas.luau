-- Pure game math. The server is authoritative; the client uses the same functions for previews.

local Config = require(script.Parent.Config)
local DevFlags = require(script.Parent.DevFlags)

local Formulas = {}

function Formulas.upgradeCost(id: string, level: number): number
	local u = Config.getUpgrade(id)
	return math.floor(u.baseCost * u.growth ^ level + 0.5)
end

-- Individual upgrade tracks -----------------------------------------------------------------------
function Formulas.lungs(level: number): number
	return (1 + 0.25 * level) * Config.LUNG_POWER_GROWTH ^ level
end

function Formulas.capacity(level: number): number
	return Config.BASE_CAPACITY * (1 + 0.25 * level) * 1.15 ^ level
end

function Formulas.autoRate(level: number): number
	if level <= 0 then
		return 0
	end
	return 0.5 + 0.25 * (level - 1)
end

function Formulas.npcBonus(level: number): number
	return 0.03 + 0.003 * level
end

function Formulas.wowFromPresence(level: number): number
	return 1 + 0.12 * level
end

function Formulas.conversion(level: number): number
	return 1 + 0.08 * level
end

-- How far the Lock-In Focus upgrade stretches a training zone's bonus.
function Formulas.focusBoost(level: number): number
	return 1 + Config.FOCUS_BOOST_PER_LEVEL * level
end

-- HUSS Energy multiplier at a full lock-in meter in a training zone whose own multiplier is
-- `zoneMult` (Config.TrainingZones[...].energyMult). A x1.5 zone is x1.5, x1.6, x1.7... as the
-- upgrade levels; a x2 zone is x2, x2.2, x2.4...: better zones get more out of every level.
function Formulas.trainingMult(zoneMult: number, focusLevel: number): number
	return 1 + (zoneMult - 1) * Formulas.focusBoost(focusLevel)
end

-- Human readable effect of an upgrade at a level (used by the shop UI).
function Formulas.upgradeEffect(id: string, level: number): number
	if id == "lungs" then
		return Formulas.lungs(level)
	elseif id == "capacity" then
		return Formulas.capacity(level)
	elseif id == "auto" then
		return Formulas.autoRate(level)
	elseif id == "presence" then
		return Formulas.npcBonus(level)
	elseif id == "showmanship" then
		return Formulas.conversion(level)
	elseif id == "focus" then
		return Formulas.focusBoost(level)
	end
	return 0
end

-- Rebirth / rank --------------------------------------------------------------------------------
function Formulas.rebirthMult(rebirths: number): number
	return 1 + rebirths * Config.REBIRTH_MULT_PER_LEVEL
end

-- HUSS Power to earn in the run after `rebirths` LOCK INs: Config.REBIRTH_REQUIREMENTS, then its last one x
-- REBIRTH_REQUIREMENT_GROWTH a level.
function Formulas.rebirthRequirement(rebirths: number): number
	local list = Config.REBIRTH_REQUIREMENTS
	if rebirths < #list then
		return list[math.max(0, rebirths) + 1]
	end
	return list[#list] * Config.REBIRTH_REQUIREMENT_GROWTH ^ (rebirths - #list + 1)
end

-- Whether a ball or move (a Config.Balls / Config.Moves record) is behind a LOCK IN level this player has not
-- reached (its tier, Config.tierOf).
function Formulas.tierLocked(item, rebirths: number): boolean
	return Config.tierOf(item) > (rebirths or 0)
end

function Formulas.rankIndex(totalPower: number): number
	local index = 1
	for i, rank in Config.Ranks do
		if totalPower >= rank.need then
			index = i
		else
			break
		end
	end
	return index
end

function Formulas.transformation(rebirths: number)
	local best = Config.Transformations[1]
	for _, t in Config.Transformations do
		if rebirths >= t.level then
			best = t
		end
	end
	return best
end

function Formulas.characterScale(rebirths: number): number
	return 1 + math.min(Config.REBIRTH_SCALE_MAX, rebirths * Config.REBIRTH_SCALE_PER_LEVEL)
end

-- Crowd -----------------------------------------------------------------------------------------
-- `venue` is a record from the Venues module (thresholdBase, thresholdGrowth, npcCount, powerMult).
function Formulas.npcThreshold(venue, index: number): number
	return venue.thresholdBase * venue.thresholdGrowth ^ (index - 1)
end

-- How many of the venue's crowd (in toughness order) a show-off with this much wow converts.
function Formulas.inspiredCount(wow: number, venue): number
	if wow < venue.thresholdBase then
		return 0
	end
	local n = math.floor(math.log(wow / venue.thresholdBase) / math.log(venue.thresholdGrowth) + 1e-9) + 1
	return math.clamp(n, 0, venue.npcCount)
end

-- Derived stats ---------------------------------------------------------------------------------
-- ctx: { passes = {key = true}, now = os.time(), serverPowerMult = number }
function Formulas.derive(profile, ctx)
	local up = profile.upgrades
	local ball = Config.Balls[profile.ball] or Config.Balls[1]
	local move = Config.Moves[profile.move] or Config.Moves[1]
	local passes = ctx.passes or {}
	local now = ctx.now or os.time()
	local boosts = profile.boosts or {}
	local energyBoost = ((boosts.energy or 0) > now) and Config.BOOST_MULT or 1
	local powerBoost = ((boosts.power or 0) > now) and Config.BOOST_MULT or 1
	local rank = Formulas.rankIndex(profile.totalPower)

	local s = {}
	s.globalMult = ball.mult * Formulas.rebirthMult(profile.rebirths)
	s.energyPerHuss = Config.BASE_ENERGY_PER_HUSS
		* Formulas.lungs(up.lungs)
		* s.globalMult
		* (passes.doubleEnergy and 2 or 1)
		* energyBoost
	s.capacity = math.floor(Formulas.capacity(up.capacity) * s.globalMult * (passes.bigLungs and 2 or 1))
	-- The driven tank: as much of the tank as your Lung Power keeps up with. It is the tank itself
	-- until Lung Capacity is bought past your Lung Power level (or doubled by Giant Lungs); from
	-- there it is the tank you would have with Lung Capacity level with Lung Power. SHOW OFF's
	-- minimum and a cheer's refill are shares of it (Config.SHOWOFF_MIN_FRACTION,
	-- CHEER_ENERGY_FRACTION), so a bigger tank makes show-offs bigger and never puts the next one
	-- further away. Before 2026-11-30 both were shares of the whole tank, and one press of MAX on
	-- Lung Capacity could put SHOW OFF hours of HUSSing away (DevFlags.showMinLegacy: that rule).
	s.drivenCapacity = s.capacity
	if not DevFlags.showMinLegacy then
		s.drivenCapacity = math.min(s.capacity, math.floor(Formulas.capacity(math.min(up.capacity, up.lungs)) * s.globalMult))
	end
	s.showMin = s.drivenCapacity * Config.SHOWOFF_MIN_FRACTION -- HUSS Energy a show-off needs
	s.autoRate = Formulas.autoRate(up.auto) + (passes.turboAuto and Config.TURBO_AUTO_RATE or 0)
	s.npcBonus = Formulas.npcBonus(up.presence)
	s.wowMult = Formulas.wowFromPresence(up.presence) * move.wow
	s.conversion = Formulas.conversion(up.showmanship)
	s.focusLevel = up.focus
	s.focusBoost = Formulas.focusBoost(up.focus)
	s.movePower = move.power
	s.rankIndex = rank
	s.rankMult = 1 + (rank - 1) * Config.RANK_POWER_BONUS
	s.powerMult = s.rankMult
		* (passes.doublePower and 2 or 1)
		* (passes.vip and Config.VIP_POWER_BONUS or 1)
		* powerBoost
		* (ctx.serverPowerMult or 1)
	s.energyBoosted = energyBoost > 1
	s.powerBoosted = powerBoost > 1
	return s
end

-- SHOW OFF's minimum as a share of the energy bar, in whole percent, for messages: 20 unless the
-- tank has outgrown what Lung Power drives (then less, and never 0).
function Formulas.showMinPercent(stats): number
	return math.max(1, math.ceil(stats.showMin / math.max(stats.capacity, 1) * 100 - 1e-6))
end

-- Solo preview of a show-off at a venue (no chain / cheers / re-hype), also the base of the server
-- payout.
function Formulas.previewShow(stats, spent: number, venue)
	local full = spent >= stats.capacity * Config.FULL_SEND_FRACTION
	local fullMult = full and Config.FULL_SEND_BONUS or 1
	local wow = spent * stats.wowMult * fullMult
	local inspired = Formulas.inspiredCount(wow, venue)
	local crowdMult = 1 + inspired * stats.npcBonus
	local town = inspired >= venue.npcCount
	local base = spent * stats.conversion * stats.movePower
	local venueMult = venue.powerMult or 1
	local payout = base * crowdMult * fullMult * stats.powerMult * venueMult * (town and Config.TOWN_BONUS or 1)
	return {
		full = full,
		fullMult = fullMult,
		wow = wow,
		inspired = inspired,
		crowdMult = crowdMult,
		town = town,
		base = base,
		venueMult = venueMult,
		payout = math.floor(payout),
	}
end

-- What a reward is a multiple of (RetentionService, Monetization; the REWARDS window shows the same): the best
-- show-off of this run (counters.runBest, the profile's stats), or before the run's first one what a full tank
-- would pay at the best of `venues` (the venues this player may perform at), never less than
-- Config.DAILY_MIN_REWARD. Since 2026-12-01: a reward sized by the best show-off ever replaced most of a run
-- after a LOCK IN. DevFlags.rewardsLegacy: that rule (the best show-off ever, at least DAILY_MIN_REWARD_LEGACY).
function Formulas.rewardBasis(counters, stats, venues): number
	counters = counters or {}
	if DevFlags.rewardsLegacy then
		return math.max(Config.DAILY_MIN_REWARD_LEGACY, counters.bestShow or 0)
	end
	local basis = counters.runBest or 0
	if basis <= 0 and stats then
		for _, venue in venues or {} do
			basis = math.max(basis, Formulas.previewShow(stats, stats.capacity, venue).payout)
		end
	end
	return math.max(Config.DAILY_MIN_REWARD, basis)
end

return Formulas
