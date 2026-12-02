-- HUSS HUSS HUSS Simulator — balance and content tables.
-- Everything a designer would tune lives here; Formulas.luau turns it into derived stats.

local Config = {}

Config.GAME_NAME = "HUSS HUSS HUSS Simulator"
Config.STUDIO_NAME = "Genko Studios"

-- Data ------------------------------------------------------------------------------------------
Config.DATA_VERSION = 1
Config.DATASTORE_NAME = "HussProfiles_v1"
Config.LEADERBOARD_POWER = "HussTopPower_v1"
Config.LEADERBOARD_INSPIRED = "HussTopInspired_v1"
Config.AUTOSAVE_SECONDS = 75
Config.SESSION_LOCK_SECONDS = 150

-- HUSS ------------------------------------------------------------------------------------------
Config.BASE_ENERGY_PER_HUSS = 1
Config.BASE_CAPACITY = 30
Config.TRIPLE_EVERY = 3 -- every third HUSS in a row is the big one: HUSS HUSS **HUSS**
Config.TRIPLE_MULT = 2
Config.STREAK_TIMEOUT = 1.25 -- seconds without a HUSS before the HUSS-HUSS-HUSS rhythm resets
Config.MAX_HUSS_PER_SECOND = 12 -- server-side token bucket refill
Config.HUSS_BURST = 16 -- token bucket size
Config.HOLD_REPEAT_RATE = 5.5 -- husses per second while the button is held
-- The lock-in meter (0..1) is how warmed up you are in a training zone. It fills as you HUSS by
-- hand inside a zone, and scales your HUSS Energy from x1 up to that zone's multiplier (see
-- Config.TrainingZones). Auto-HUSS rides along with it but never fills it.
Config.FOCUS_GAIN_PER_HUSS = 1 / 15 -- five HUSS-HUSS-HUSSes and you are locked in
Config.FOCUS_DECAY_DELAY = 1.75 -- seconds without a manual HUSS before it starts to fade
Config.FOCUS_DECAY_PER_SECOND = 0.22
Config.FOCUS_LEAVE_DECAY_PER_SECOND = 0.9 -- outside a zone it is gone in about a second
Config.FOCUS_BOOST_PER_LEVEL = 0.2 -- each Lock-In Focus level adds this much of a zone's bonus again
-- A HUSS outside every training zone (on a stage, in the street) is worth this much, Auto-HUSS's too
-- (HussService.apply; the client predicts it, HussController.placeMult). The economy of 2026-12-01 proposed 0.25,
-- so that standing on the stage and never leaving it is not the fastest way to play. OFF (1) for the launch:
-- nothing on screen explains it yet, so a new player HUSSing on the stage would see the bar fill four times
-- slower for no visible reason. Players who train in a zone are not affected either way (balance_sim.py).
Config.TOWN_HUSS_MULT = 1
Config.AUTO_TICK = 0.5 -- seconds between auto-HUSS ticks

-- SHOW OFF --------------------------------------------------------------------------------------
-- A show-off needs at least this share of your driven tank: your tank, or the tank Lung Capacity
-- would give at your Lung Power level if that is smaller (Formulas.derive: showMin). Keep it above
-- CHEER_ENERGY_FRACTION, so that one cheer alone never pays for a show-off.
-- The recorded HUSS voice (Client/VoiceTakes.luau) plays outside Studio only when this is true. Set it only
-- once the take and the crowd files are recordings we have the rights to (Known Issues: release blocker).
Config.RECORDED_VOICE_CLEARED = false
Config.SHOWOFF_MIN_FRACTION = 0.2
Config.SHOWOFF_COOLDOWN = 2.5 -- seconds after a show-off ends
Config.FULL_SEND_FRACTION = 0.995
Config.FULL_SEND_BONUS = 1.25 -- payout and wow bonus for arriving with a full tank
Config.NPC_INSPIRED_SECONDS = 50 -- how long they keep HUSSing after the show
Config.REHYPE_BONUS = 0.5 -- extra crowd bonus for partygoers who were already HUSSing
Config.TOWN_BONUS = 2 -- payout multiplier when one show locks in a venue's ENTIRE crowd
Config.TOWN_EVENT_SECONDS = 60 -- how long a locked-in venue boosts the whole server
Config.TOWN_EVENT_COOLDOWN = 240 -- per venue
Config.WHOLE_TOWN_MULT = 3 -- server-wide HUSS Power boost while EVERY venue is locked in at once

-- Venues ----------------------------------------------------------------------------------------
-- Where you can SHOW OFF, in order of prestige. Everyone can walk into every venue and watch;
-- performing needs the venue's `requirement`, once: after that you are on the list for good,
-- through every LOCK IN (profile.venues.unlocked). Geometry lives in WorldSpec.Venues[id]; use
-- the Venues module for the merged records and the helpers.
--
--   requirement      nil = open to everyone, otherwise any of (see the Requirements module):
--                      totalPower all-time HUSS Power
--                      runPower   HUSS Power earned in one run (since the last LOCK IN)
--                      rank       index into Config.Ranks
--                      rebirths   LOCK IN level
--                      venue      id of a venue you must already be on the list of
--   powerMult        multiplies every payout at this venue
--   thresholdBase    wow needed to impress the easiest person in the crowd
--   thresholdGrowth  each next person is this much harder to impress
--   eventMult        server-wide HUSS Power boost while this venue's whole crowd is locked in
--   bpm              tempo of the venue's music (crowd and lights follow it)
Config.Venues = {
	{
		id = "party",
		name = "THE PARTY",
		kind = "House party",
		icon = "🏠",
		crowdNoun = "partygoers",
		blurb = "Everyone in town is here. You weren't invited.",
		color = Color3.fromRGB(255, 70, 170),
		requirement = nil,
		powerMult = 1,
		thresholdBase = 3,
		thresholdGrowth = 1.118,
		eventMult = 1.5,
		bpm = 140,
	},
	{
		id = "overtime",
		name = "OVERTIME",
		kind = "Nightclub",
		icon = "🎧",
		crowdNoun = "clubbers",
		blurb = "The club at the end of Main Street. Performers are by guest list only.",
		color = Color3.fromRGB(255, 196, 70),
		requirement = { totalPower = 11000 },
		powerMult = 3,
		thresholdBase = 2.4,
		thresholdGrowth = 1.528,
		eventMult = 2,
		bpm = 128,
	},
}
Config.VENUE_DISCOVERY_SHOWS = 3 -- first visit to a new venue pays this many of your best show-offs
Config.VENUE_DISCOVERY_MIN = 150

-- Training zones --------------------------------------------------------------------------------
-- Where HUSSing pays extra HUSS Energy. Venues multiply the HUSS Power a show-off pays; training
-- zones multiply the HUSS Energy you bring to it. Geometry lives in WorldSpec.TrainingZones[id];
-- use the TrainingZones module for the merged records and the helpers.
--
-- A zone is not a second multiplier on top of the lock-in meter: it IS the meter's strength.
-- HUSS by hand inside a zone you have earned and the meter fills; at full you get the zone's
-- `energyMult`, with the Lock-In Focus upgrade stretching the bonus part of it
-- (Formulas.trainingMult). Anywhere else the meter drains and HUSSing is x1.
--
--   energyMult    HUSS Energy multiplier at a full meter, before the upgrade
--   requirement   nil = open to everyone, otherwise the same kinds as a venue's requirement.
--                 Earned once and kept through LOCK INs (profile.zones.unlocked). Anyone can
--                 walk in; without it HUSSing there is plain x1.
--   venue         the venue this zone serves: its performers train here (UI and guidance)
Config.TrainingZones = {
	{
		id = "court",
		name = "LONELY COURT",
		icon = "🏀",
		blurb = "Where it all started. Nobody else ever comes here.",
		color = Color3.fromRGB(255, 150, 60),
		energyMult = 1.5,
		requirement = nil,
		venue = "party",
	},
	{
		id = "alley",
		name = "ALLEY COURT",
		icon = "🏀",
		blurb = "Behind OVERTIME, through the stage door. Performers only.",
		color = Color3.fromRGB(255, 196, 70),
		energyMult = 2,
		requirement = { venue = "overtime" },
		venue = "overtime",
	},
}

-- Multiplayer amplification ---------------------------------------------------------------------
Config.CHAIN_WINDOW = 25 -- seconds after someone else's show-off ends to keep the chain alive
Config.CHAIN_STEP = 0.15
Config.CHAIN_MAX_LINKS = 5
Config.CHAIN_MIN_RELATIVE = 0.05 -- previous performer must be at least 5% as strong as you
Config.CHEER_BONUS = 0.04 -- performer payout bonus per unique cheering player
Config.CHEER_MAX = 5
Config.CHEER_RANGE = 110
Config.CHEER_ENERGY_FRACTION = 0.15 -- cheering refills this much of the cheerer's driven tank (as SHOWOFF_MIN_FRACTION)
-- Cheers that refill the cheerer between two of their own show-offs (PartyService.onCheer); later cheers still
-- pay the performer's bonus. Since 2026-12-01, so that no group can keep showing off without HUSSing; 0 = no
-- limit, the rule before.
Config.CHEER_REFILLS_PER_SHOW = 1
Config.CHEER_COOLDOWN = 6

-- Upgrades --------------------------------------------------------------------------------------
-- cost(level) = baseCost * growth ^ level
-- Lung Power's HUSS Energy a level grows by this factor (Formulas.lungs). 1.10 since 2026-12-01 (1.08 before),
-- so that a full tank does not take minutes to fill late in the game; REBIRTH_REQUIREMENTS are fitted to it.
Config.LUNG_POWER_GROWTH = 1.1
Config.Upgrades = {
	{
		id = "lungs",
		name = "Lung Power",
		icon = "💨",
		desc = "More HUSS Energy from every HUSS.",
		baseCost = 12,
		growth = 1.5,
		max = 250,
	},
	{
		id = "capacity",
		name = "Lung Capacity",
		icon = "🔋",
		desc = "Hold more HUSS Energy for bigger show-offs.",
		baseCost = 16,
		growth = 1.5,
		max = 250,
	},
	{
		id = "auto",
		name = "Auto-HUSS",
		icon = "⏱",
		desc = "HUSS on your own, even while walking.",
		baseCost = 300,
		growth = 2,
		max = 20,
	},
	{
		id = "presence",
		name = "Aura",
		icon = "✨",
		desc = "Inspire more partygoers and earn more per head.",
		baseCost = 150,
		growth = 1.8,
		max = 100,
	},
	{
		id = "showmanship",
		name = "Showmanship",
		icon = "🎤",
		desc = "Turn HUSS Energy into more HUSS Power.",
		baseCost = 200,
		growth = 1.8,
		max = 100,
	},
	{
		id = "focus",
		name = "Lock-In Focus",
		icon = "🎯",
		desc = "A bigger HUSS Energy bonus in every training zone.",
		baseCost = 600,
		growth = 2.2,
		max = 25,
	},
}

-- Basketballs: a global HUSS multiplier (energy per HUSS and capacity) plus a new look.
-- Prices (here and for the moves) and the LOCK IN requirements are the economy of 2026-12-01, fitted with
-- tools/balance_sim.py (`economy`): the first LOCK IN in eight to ten minutes for an ordinary player.
-- `lockIn` is the item's tier: the LOCK IN level it needs before it can be bought (none = from the start).
-- The server refuses the purchase below it (ShopService); BALLS and MOVES show it locked ("LOCK IN 1").
Config.Balls = {
	{ id = 1, name = "Worn Rubber", mult = 1, cost = 0, desc = "Found in a bush. It's flat on one side." },
	{ id = 2, name = "Street Ball", mult = 2, cost = 86, desc = "Still has grip. Mostly." },
	{ id = 3, name = "Indoor Leather", mult = 4, cost = 440, desc = "Never touched asphalt." },
	{ id = 4, name = "Chrome", mult = 8, cost = 1.8e5, desc = "You can see the party in it." },
	{ id = 5, name = "Solid Gold", mult = 16, cost = 5.5e6, desc = "Weighs 400 pounds. Great for the lungs." },
	{ id = 6, name = "Inferno", mult = 35, cost = 3.9e9, lockIn = 1, desc = "Do not dribble indoors." },
	{ id = 7, name = "Frostbite", mult = 80, cost = 1e11, lockIn = 1, desc = "Ice in the veins. And the hands." },
	{ id = 8, name = "Plasma", mult = 180, cost = 4e12, lockIn = 2, desc = "Technically not a solid." },
	{ id = 9, name = "Galaxy", mult = 420, cost = 2.9e13, lockIn = 3, desc = "Contains several small leagues." },
	{ id = 10, name = "Black Hole", mult = 1000, cost = 8.1e14, lockIn = 5, desc = "The rim fears it." },
	{ id = 11, name = "The Sun", mult = 2500, cost = 5.3e15, lockIn = 6, desc = "Outshines every party in town." },
	{ id = 12, name = "Pure HUSS", mult = 7000, cost = 2.4e16, lockIn = 7, desc = "The ball is breathing." },
}

-- Show-off moves: `power` multiplies the payout, `wow` multiplies how many partygoers you reach.
-- `lockIn` as for the balls.
Config.Moves = {
	{ id = 1, name = "Basic Crossover", power = 1, wow = 1, cost = 0, duration = 3.4, desc = "Left. Right. That's it." },
	{ id = 2, name = "Spin Cycle", power = 1.5, wow = 2.5, cost = 170, duration = 3.8, desc = "Spin until someone notices." },
	{ id = 3, name = "Ankle Breaker", power = 2.1, wow = 6, cost = 6.8e4, duration = 4.0, desc = "The floor moves. Not you." },
	{ id = 4, name = "Windmill Dunk", power = 3, wow = 15, cost = 1.3e6, duration = 4.4, desc = "There is no hoop here. Doesn't matter." },
	{ id = 5, name = "Tornado Handles", power = 4.2, wow = 40, cost = 1.4e7, lockIn = 1, duration = 4.8, desc = "Weather warning issued." },
	{ id = 6, name = "Meteor Dunk", power = 6, wow = 110, cost = 6.8e8, lockIn = 1, duration = 5.2, desc = "Re-entry from low orbit." },
	{ id = 7, name = "Galaxy Dribble", power = 8.5, wow = 300, cost = 9.6e11, lockIn = 2, duration = 5.4, desc = "Each bounce is a star being born." },
	{ id = 8, name = "ASCENSION", power = 12, wow = 900, cost = 1.6e14, lockIn = 4, duration = 6.2, desc = "You are no longer at the party. You ARE the party." },
}

-- The LOCK IN level a ball or a move needs before it can be bought (its `lockIn`; 0 = none).
function Config.tierOf(item): number
	return item and item.lockIn or 0
end

-- Ranks: earned from all-time HUSS Power. Each rank adds a permanent power bonus and a bigger aura.
Config.RANK_POWER_BONUS = 0.1
Config.Ranks = {
	{ name = "Benchwarmer", need = 0, color = Color3.fromRGB(170, 176, 190) },
	{ name = "Rookie", need = 150, color = Color3.fromRGB(120, 220, 140) },
	{ name = "Hooper", need = 3000, color = Color3.fromRGB(90, 200, 255) },
	{ name = "Locked In", need = 60000, color = Color3.fromRGB(255, 150, 50) },
	{ name = "Dialed", need = 3e6, color = Color3.fromRGB(255, 90, 90) },
	{ name = "Certified Bucket", need = 9.3e9, color = Color3.fromRGB(255, 70, 190) },
	{ name = "HIM", need = 2.2e12, color = Color3.fromRGB(190, 110, 255) },
	{ name = "Unguardable", need = 9.7e13, color = Color3.fromRGB(110, 255, 230) },
	{ name = "Mythic Husser", need = 8.5e14, color = Color3.fromRGB(255, 225, 90) },
	{ name = "Ascended", need = 2.2e15, color = Color3.fromRGB(255, 255, 255) },
	{ name = "HUSS GOD", need = 4.2e17, color = Color3.fromRGB(255, 60, 60) },
}

-- LOCK IN (rebirth): reset the run for a permanent multiplier and a transformation.
-- HUSS Power to earn in the run after 0, 1, 2 ... LOCK INs before the next one (Formulas.rebirthRequirement);
-- after the table, the last one x REBIRTH_REQUIREMENT_GROWTH a level.
Config.REBIRTH_REQUIREMENTS = { 6e7, 8.3e12, 3.1e14, 3.9e15, 2.4e16, 1.5e17, 1e18, 8.4e18 }
Config.REBIRTH_REQUIREMENT_GROWTH = 3
Config.REBIRTH_MULT_PER_LEVEL = 1 -- multiplier = 1 + level * this
Config.REBIRTH_SCALE_PER_LEVEL = 0.04 -- you get physically bigger
Config.REBIRTH_SCALE_MAX = 0.6
Config.Transformations = {
	{ level = 0, name = "Just A Guy" },
	{ level = 1, name = "Sweatband Mode" },
	{ level = 2, name = "Steam Lungs" },
	{ level = 3, name = "Flame On" },
	{ level = 5, name = "Thunder Chest" },
	{ level = 8, name = "Halo Hooper" },
	{ level = 12, name = "Final Form" },
}

-- Rewards (daily, drills, gifts, codes, welcome back, Power packs) are N times a best show-off: since
-- 2026-12-01 the best of THIS run (before its first show-off: what a full tank would pay; Formulas.rewardBasis),
-- never less than DAILY_MIN_REWARD, and they do not count towards LOCK IN (DevFlags.rewardsLegacy: the rule before,
-- the best show-off ever, counted, the codes' flat amounts paid and a floor of DAILY_MIN_REWARD_LEGACY).
-- Daily login streak (7 day cycle). Rewards scale with your best show-off so they always matter.
Config.DailyRewards = {
	{ mult = 1.5 },
	{ mult = 2 },
	{ mult = 3 },
	{ mult = 4, boost = { kind = "energy", minutes = 10 } },
	{ mult = 6 },
	{ mult = 8 },
	{ mult = 15, boost = { kind = "power", minutes = 20 } },
}
Config.DAILY_MIN_REWARD = 20
Config.DAILY_MIN_REWARD_LEGACY = 60

-- Daily drills (quests). `goal` scales a little with rebirth level on the server.
Config.QUESTS_PER_DAY = 3
Config.QuestPool = {
	{ id = "huss", text = "HUSS %d times", stat = "husses", goal = 400, reward = 4 },
	{ id = "huss_big", text = "HUSS %d times", stat = "husses", goal = 1500, reward = 10 },
	{ id = "show", text = "Show off %d times", stat = "showOffs", goal = 8, reward = 5 },
	{ id = "show_big", text = "Show off %d times", stat = "showOffs", goal = 25, reward = 12 },
	{ id = "inspire", text = "Inspire %d partygoers", stat = "inspired", goal = 120, reward = 6 },
	{ id = "full", text = "Do %d FULL SEND show-offs", stat = "fullSends", goal = 6, reward = 6 },
	{ id = "upgrade", text = "Buy %d upgrades", stat = "upgradesBought", goal = 15, reward = 5 },
	{ id = "triple", text = "Land %d triple HUSSes", stat = "triples", goal = 250, reward = 5 },
}

-- Playtime gifts (minutes played this session).
Config.PlaytimeGifts = {
	{ minutes = 3, mult = 1 },
	{ minutes = 8, mult = 2 },
	{ minutes = 15, mult = 3, boost = { kind = "energy", minutes = 5 } },
	{ minutes = 30, mult = 6 },
	{ minutes = 60, mult = 12, boost = { kind = "power", minutes = 10 } },
}

-- Promo codes (case-insensitive). mult is "times your best show-off"; `flat` is paid only under
-- DevFlags.rewardsLegacy (since 2026-12-01 a code is worth its multiple alone).
Config.Codes = {
	RELEASE = { mult = 5, flat = 500 },
	LOCKEDIN = { mult = 3, flat = 250, boost = { kind = "power", minutes = 10 } },
	GENKO = { mult = 3, flat = 250, boost = { kind = "energy", minutes = 10 } },
}

-- Monetization ----------------------------------------------------------------------------------
-- IDs are 0 until the passes/products are created on the Creator Dashboard. With id = 0 the shop
-- shows the item as "Coming soon" and never opens a purchase prompt.
Config.Passes = {
	{ key = "doubleEnergy", id = 0, name = "2x HUSS Energy", icon = "💨", price = 249, desc = "Every HUSS counts double. Forever." },
	{ key = "doublePower", id = 0, name = "2x HUSS Power", icon = "⚡", price = 349, desc = "Double HUSS Power from every show-off. Forever." },
	{ key = "turboAuto", id = 0, name = "Turbo Auto-HUSS", icon = "⏱", price = 199, desc = "+4 automatic HUSSes every second." },
	{ key = "bigLungs", id = 0, name = "Giant Lungs", icon = "🔋", price = 149, desc = "2x Lung Capacity for massive show-offs." },
	{ key = "vip", id = 0, name = "VIP Hooper", icon = "👑", price = 399, desc = "+25% HUSS Power, golden VIP aura and a VIP name tag." },
}
Config.Products = {
	{ key = "refill", id = 0, name = "Energy Drink", icon = "🥤", price = 19, desc = "Instantly fill your HUSS Energy." },
	{ key = "boostPower", id = 0, name = "2x Power (15 min)", icon = "⚡", price = 49, desc = "Double HUSS Power for 15 minutes.", boost = { kind = "power", minutes = 15 } },
	{ key = "boostEnergy", id = 0, name = "2x Energy (15 min)", icon = "💨", price = 39, desc = "Double HUSS Energy for 15 minutes.", boost = { kind = "energy", minutes = 15 } },
	{ key = "powerSmall", id = 0, name = "Pocket of Power", icon = "💰", price = 29, desc = "HUSS Power worth 10 of your best show-offs.", showMult = 10 },
	{ key = "powerBig", id = 0, name = "Vault of Power", icon = "🏦", price = 129, desc = "HUSS Power worth 60 of your best show-offs.", showMult = 60 },
	{ key = "serverHype", id = 0, name = "Hype The Server", icon = "📣", price = 99, desc = "EVERYONE in the server gets 2x HUSS Power for 10 minutes.", serverMinutes = 10 },
}
-- A sale: a real lower price for a limited time, presented in the shop and on the SHOP button (Sale.luau, the
-- client's Store.luau). OFF, and empty, until Andrew fills it in: the prices, the dates and the wording are his.
-- Nothing here changes what anything costs: a pass's or a product's price is whatever the Creator Dashboard says.
-- An item is presented as on sale only while ALL of this holds, so that a discount can never be invented:
--   `enabled` is true; `ends` is set and has not passed (and `starts`, if set, has); the sale runs no longer than
--   `maxDays`; the item can be bought (its id is not 0) and has a `regular` price here; and the price Roblox itself
--   reports for it at that moment is lower than that regular price.
-- The percentage shown is worked out from those two prices (rounded down); it cannot be typed in. When the sale
-- ends, set each price on the Creator Dashboard back to its regular price: that is what makes it a sale.
Config.Sale = {
	enabled = false,
	name = "LAUNCH SALE", -- on the shop's sign, and under SHOP on the HUD while it is on
	note = "SALE!", -- the same in a word, for a one-cell SHOP button's tab
	starts = nil, -- os.time({ year = 2027, month = 1, day = 15, hour = 17 }) (UTC); nil: as soon as this ships
	ends = nil, -- os.time({ ... }) (UTC). Required: a sale with no end is not shown
	maxDays = 30, -- a sale longer than this is a price, not a sale: it is not shown
	-- [a pass's or a product's key] = its regular price in Robux: what it costs when the sale is over.
	regular = {},
}
Config.BOOST_MULT = 2
Config.VIP_POWER_BONUS = 1.25
Config.TURBO_AUTO_RATE = 4
Config.SERVER_HYPE_MULT = 2

-- Onboarding steps (profile.tutorial holds the index of the next step to complete).
Config.Tutorial = {
	HUSS = 1, -- fill the bar
	WALK = 2, -- go to the party
	SHOW = 3, -- press SHOW OFF
	UPGRADE = 4, -- buy the first upgrade
	DONE = 5,
}

function Config.getUpgrade(id)
	for _, u in Config.Upgrades do
		if u.id == id then
			return u
		end
	end
	return nil
end

function Config.getVenue(id)
	for _, v in Config.Venues do
		if v.id == id then
			return v
		end
	end
	return nil
end

function Config.getTrainingZone(id)
	for _, z in Config.TrainingZones do
		if z.id == id then
			return z
		end
	end
	return nil
end

function Config.getPass(key)
	for _, p in Config.Passes do
		if p.key == key then
			return p
		end
	end
	return nil
end

function Config.getProduct(key)
	for _, p in Config.Products do
		if p.key == key then
			return p
		end
	end
	return nil
end

return Config
