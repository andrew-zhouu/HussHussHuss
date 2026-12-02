-- Reasons to come back: daily login streak, daily drills (quests), playtime gifts, promo codes
-- and a welcome-back bonus. Rewards scale with the player's best show-off so they stay relevant
-- at every stage of the game.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local DevFlags = require(ReplicatedStorage.Shared.DevFlags)
local Format = require(ReplicatedStorage.Shared.Format)
local Actions = require(script.Parent.Actions)
local HussService = require(script.Parent.HussService)
local PartyService = require(script.Parent.PartyService)
local Profiles = require(script.Parent.Profiles)
local ShopService = require(script.Parent.ShopService)

local RetentionService = {}

local SECONDS_PER_DAY = 86400
local WELCOME_BACK_MIN_AWAY = 10 * 60
local WELCOME_BACK_MAX_MINUTES = 8 * 60
local WELCOME_BACK_PER_MINUTE = 0.05 -- best show-offs per minute away

local function today(): number
	return math.floor(os.time() / SECONDS_PER_DAY)
end

-- "N times your best show-off" (since 2026-12-01 the best of this run: Profiles.rewardBasis), with a floor
-- so brand-new players still get something.
local function scaled(session, mult: number): number
	return math.floor(mult * Profiles.rewardBasis(session))
end
RetentionService.scaled = scaled

local function grant(session, mult: number, boost, flat: number?)
	-- A code's flat amount only under the rule before 2026-12-01 (DevFlags.rewardsLegacy).
	local amount = scaled(session, mult) + (DevFlags.rewardsLegacy and flat or 0)
	Profiles.addReward(session, amount)
	if boost then
		Profiles.addBoost(session, boost.kind, boost.minutes)
	end
	return amount
end

local function describeBoost(boost): string
	if not boost then
		return ""
	end
	return string.format("  +  2x %s for %d min", boost.kind == "power" and "HUSS Power" or "HUSS Energy", boost.minutes)
end

-- Daily login --------------------------------------------------------------------------------------
local function claimDaily(session)
	local daily = session.profile.daily
	local day = today()
	if daily.lastDay >= day then
		return false, "Come back tomorrow for the next reward!"
	end
	if daily.lastDay == day - 1 then
		daily.streak += 1
	else
		daily.streak = 1
	end
	daily.lastDay = day
	local reward = Config.DailyRewards[(daily.streak - 1) % #Config.DailyRewards + 1]
	local amount = grant(session, reward.mult, reward.boost)
	Profiles.dirty(session, "daily")
	Profiles.notify(session.player, "reward", {
		title = "DAY " .. daily.streak .. " REWARD",
		text = "+" .. Format.number(amount) .. " HUSS Power" .. describeBoost(reward.boost),
	})
	return true, nil
end

-- Daily drills ---------------------------------------------------------------------------------------
local function rollQuests(session)
	local profile = session.profile
	local day = today()
	if profile.quests.day == day and #profile.quests.list > 0 then
		return
	end
	local rng = Random.new(session.player.UserId % 100000 + day * 7)
	local pool = table.clone(Config.QuestPool)
	local list = {}
	local usedStats = {}
	while #list < Config.QUESTS_PER_DAY and #pool > 0 do
		local quest = table.remove(pool, rng:NextInteger(1, #pool))
		if not usedStats[quest.stat] then -- one drill per kind of activity
			usedStats[quest.stat] = true
			table.insert(list, { id = quest.id, stat = quest.stat, text = quest.text, goal = quest.goal, reward = quest.reward, progress = 0, claimed = false })
		end
	end
	profile.quests = { day = day, list = list }
	Profiles.dirty(session, "quests")
end

local function addQuestProgress(session, stat: string, amount: number)
	if amount <= 0 then
		return
	end
	local quests = session.profile.quests
	local changed = false
	for _, quest in quests.list do
		if quest.stat == stat and quest.progress < quest.goal then
			local before = quest.progress
			quest.progress = math.min(quest.goal, quest.progress + amount)
			changed = true
			if before < quest.goal and quest.progress >= quest.goal then
				Profiles.toast(session.player, "🎯 Drill complete! Claim it in REWARDS.", "good")
				session.dirty.quests = true -- completion shows up immediately
			end
		end
	end
	if changed then
		session.questsDirty = true
	end
end

local function claimQuest(session, index)
	if type(index) ~= "number" then
		return false, "Bad request"
	end
	local quest = session.profile.quests.list[math.floor(index)]
	if not quest then
		return false, "No such drill"
	end
	if quest.claimed then
		return false, "Already claimed"
	end
	if quest.progress < quest.goal then
		return false, "Not finished yet - keep going!"
	end
	quest.claimed = true
	local amount = grant(session, quest.reward)
	Profiles.dirty(session, "quests")
	Profiles.notify(session.player, "reward", { title = "DRILL COMPLETE", text = "+" .. Format.number(amount) .. " HUSS Power" })
	return true, nil
end

-- Playtime gifts -------------------------------------------------------------------------------------
local function resetGiftsIfNewDay(session)
	local gifts = session.profile.gifts
	local day = today()
	if gifts.day ~= day then
		gifts.day = day
		gifts.claimed = 0
		gifts.seconds = 0
		Profiles.dirty(session, "gifts")
	end
	gifts.seconds = gifts.seconds or 0
end

local function claimGift(session)
	resetGiftsIfNewDay(session)
	local gifts = session.profile.gifts
	local gift = Config.PlaytimeGifts[gifts.claimed + 1]
	if not gift then
		return false, "You opened every gift today. More tomorrow!"
	end
	if gifts.seconds < gift.minutes * 60 then
		return false, string.format("Keep playing: %s to go", Format.duration(gift.minutes * 60 - gifts.seconds))
	end
	gifts.claimed += 1
	local amount = grant(session, gift.mult, gift.boost)
	Profiles.dirty(session, "gifts")
	Profiles.notify(session.player, "reward", { title = "PLAYTIME GIFT", text = "+" .. Format.number(amount) .. " HUSS Power" .. describeBoost(gift.boost) })
	return true, nil
end

-- Codes ----------------------------------------------------------------------------------------------
local function redeemCode(session, text)
	if type(text) ~= "string" or #text > 32 then
		return false, "That code doesn't exist."
	end
	local code = string.upper((string.gsub(text, "%s+", "")))
	local reward = Config.Codes[code]
	if not reward then
		return false, "That code doesn't exist."
	end
	local profile = session.profile
	if profile.codes[code] then
		return false, "You already used that code."
	end
	profile.codes[code] = true
	local amount = grant(session, reward.mult or 0, reward.boost, reward.flat)
	Profiles.notify(session.player, "reward", { title = "CODE REDEEMED", text = "+" .. Format.number(amount) .. " HUSS Power" .. describeBoost(reward.boost) })
	return true, nil
end

-- Welcome back ---------------------------------------------------------------------------------------
local function welcomeBack(session)
	local profile = session.profile
	local away = os.time() - (profile.lastSeen or os.time())
	if away < WELCOME_BACK_MIN_AWAY or profile.stats.showOffs <= 0 then
		return
	end
	local minutes = math.min(away / 60, WELCOME_BACK_MAX_MINUTES)
	local amount = scaled(session, minutes * WELCOME_BACK_PER_MINUTE)
	if amount <= 0 then
		return
	end
	Profiles.addReward(session, amount)
	task.delay(4, function()
		if Profiles.sessions[session.player] == session then
			Profiles.notify(session.player, "reward", {
				title = "WELCOME BACK",
				text = string.format("The party talked about you for %s:  +%s HUSS Power", Format.duration(minutes * 60), Format.number(amount)),
			})
		end
	end)
end

function RetentionService.init()
	Actions.register("claimDaily", claimDaily)
	Actions.register("claimQuest", claimQuest)
	Actions.register("claimGift", claimGift)
	Actions.register("redeemCode", redeemCode)

	Profiles.onLoaded(function(session)
		welcomeBack(session)
		rollQuests(session)
		resetGiftsIfNewDay(session)
		Profiles.dirty(session, "daily", "quests", "gifts")
	end)

	table.insert(HussService.onHuss, function(session, count, triples)
		addQuestProgress(session, "husses", count)
		addQuestProgress(session, "triples", triples)
	end)
	table.insert(PartyService.onShowOff, function(session, result)
		addQuestProgress(session, "showOffs", 1)
		addQuestProgress(session, "inspired", result.inspired)
		if result.fullMult > 1 then
			addQuestProgress(session, "fullSends", 1)
		end
	end)
	table.insert(ShopService.onUpgrade, function(session, count)
		addQuestProgress(session, "upgradesBought", count)
	end)

	-- Once a second: playtime, day rollover, throttled quest sync.
	local timer = 0
	RunService.Heartbeat:Connect(function(dt)
		timer += dt
		if timer < 1 then
			return
		end
		local elapsed = timer
		timer = 0
		for _, session in Profiles.sessions do
			local profile = session.profile
			resetGiftsIfNewDay(session)
			local gifts = profile.gifts
			local nextGift = Config.PlaytimeGifts[gifts.claimed + 1]
			local before = gifts.seconds
			gifts.seconds += elapsed
			if nextGift then
				local threshold = nextGift.minutes * 60
				-- Sync at whole-minute marks and the moment a gift unlocks (the client counts between).
				if (before < threshold and gifts.seconds >= threshold) or math.floor(before / 60) ~= math.floor(gifts.seconds / 60) then
					Profiles.dirty(session, "gifts")
					if before < threshold and gifts.seconds >= threshold then
						Profiles.toast(session.player, "🎁 A playtime gift is ready in REWARDS!", "good")
					end
				end
			end
			if profile.quests.day ~= today() then
				rollQuests(session)
			end
			if session.questsDirty then
				session.questsDirty = false
				session.dirty.quests = true
			end
		end
	end)
end

return RetentionService
