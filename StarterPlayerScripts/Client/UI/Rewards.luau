-- REWARDS panel tabs: daily streak, daily drills, playtime gifts, codes and the Robux store.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Audio = require(script.Parent.Parent.Audio)
local State = require(script.Parent.Parent.State)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Panels = require(script.Parent.Panels)
local Theme = require(script.Parent.Theme)

local Rewards = {}

local C = Theme.colors
local localPlayer = Players.LocalPlayer
local giftsSyncClock = os.clock()

local function today(): number
	return math.floor(os.time() / 86400)
end

local function scaled(mult: number): number
	local best = (State.get("counters") or {}).bestShow or 0
	return math.floor(mult * math.max(Config.DAILY_MIN_REWARD, best))
end

local function boostText(boost): string
	if not boost then
		return ""
	end
	return string.format("\n2x %s %dm", boost.kind == "power" and "⚡" or "💨", boost.minutes)
end

-- Helpers shared with the menu dot ------------------------------------------------------------------
local function dailyClaimable(): boolean
	local daily = State.get("daily") or {}
	return (daily.lastDay or 0) < today()
end

local function giftSeconds(): number
	local gifts = State.get("gifts") or {}
	return (gifts.seconds or 0) + (os.clock() - giftsSyncClock)
end

local function giftReady(): boolean
	local gifts = State.get("gifts") or {}
	local gift = Config.PlaytimeGifts[(gifts.claimed or 0) + 1]
	return gift ~= nil and giftSeconds() >= gift.minutes * 60
end

local function questReady(): boolean
	local quests = State.get("quests") or {}
	for _, quest in quests.list or {} do
		if not quest.claimed and quest.progress >= quest.goal then
			return true
		end
	end
	return false
end

-- DAILY ----------------------------------------------------------------------------------------------
local function buildDaily(parent, refreshers)
	local holder = Kit.frame({ Size = UDim2.fromScale(1, 1), Parent = parent })
	local headline = Kit.text({ Size = UDim2.new(1, 0, 0, 34), Font = Theme.fontComic, TextSize = 30, TextColor3 = C.power, Parent = holder })
	Kit.textStroke(headline, C.stroke, 3)
	local row = Kit.frame({ Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 170), Parent = holder })
	Kit.list(row, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local tiles = {}
	for index, reward in Config.DailyRewards do
		local tile = Kit.frame({ Size = UDim2.fromOffset(94, 150), BackgroundColor3 = C.panelLight, LayoutOrder = index, Parent = row })
		Kit.corner(tile, 14)
		local stroke = Kit.stroke(tile, C.stroke, 3)
		local day = Kit.text({ Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 22), Text = "DAY " .. index, TextSize = 17, Parent = tile })
		Kit.textStroke(day, C.stroke, 2)
		Kit.text({ Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 44), Text = index == #Config.DailyRewards and "👑" or "⚡", TextSize = 36, Parent = tile })
		local amount = Kit.text({ Position = UDim2.fromOffset(2, 78), Size = UDim2.new(1, -4, 0, 62), Font = Theme.fontNumber, TextSize = 15, TextColor3 = C.power, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = tile })
		local check = Kit.text({ Size = UDim2.fromScale(1, 1), Text = "✅", TextSize = 44, Visible = false, ZIndex = 3, Parent = tile })
		tiles[index] = { tile = tile, stroke = stroke, amount = amount, check = check, reward = reward }
	end
	local button
	button = Kit.button({
		Name = "ClaimDaily",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 236),
		Size = UDim2.fromOffset(320, 70),
		Color = C.green,
		Font = Theme.fontComic,
		Text = "CLAIM",
		TextSize = 38,
		Radius = 18,
		Parent = holder,
	}, function()
		if Panels.action("claimDaily") then
			Audio.play("shimmer")
		end
	end)
	local note = Kit.text({ Position = UDim2.fromOffset(0, 316), Size = UDim2.new(1, 0, 0, 22), Font = Theme.fontBody, TextSize = 15, TextColor3 = C.sub, Text = "Rewards grow with your best show-off. Miss a day and the streak restarts.", Parent = holder })
	note.TextWrapped = true

	local function refresh()
		local daily = State.get("daily") or {}
		local claimable = dailyClaimable()
		local streak = daily.streak or 0
		local nextStreak = ((daily.lastDay or 0) == today() - 1) and streak + 1 or 1
		local position = claimable and nextStreak or streak
		local active = (math.max(position, 1) - 1) % #Config.DailyRewards + 1
		headline.Text = claimable and "YOUR DAILY REWARD IS READY!" or string.format("STREAK: %d DAY%s  ·  BACK TOMORROW", streak, streak == 1 and "" or "S")
		for index, entry in tiles do
			local done = index < active or (index == active and not claimable)
			entry.check.Visible = done
			entry.tile.BackgroundColor3 = (index == active and claimable) and C.orangeDark or C.panelLight
			entry.tile.BackgroundTransparency = done and 0.5 or 0
			entry.stroke.Color = (index == active and claimable) and C.power or C.stroke
			entry.amount.Text = "+" .. Format.number(scaled(entry.reward.mult)) .. boostText(entry.reward.boost)
		end
		Kit.setButtonText(button, claimable and "CLAIM DAY " .. active or "CLAIMED")
		Kit.setButtonEnabled(button, claimable, C.green)
	end
	table.insert(refreshers, refresh)
	refresh()
end

-- DRILLS ---------------------------------------------------------------------------------------------
local function buildDrills(parent, refreshers)
	local holder = Kit.frame({ Size = UDim2.fromScale(1, 1), Parent = parent })
	Kit.list(holder, Enum.FillDirection.Vertical, 10)
	local intro = Kit.text({ Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 0, Font = Theme.fontBody, TextSize = 15, TextColor3 = C.sub, Text = "Three new drills every day. Finish them for a pile of HUSS Power.", Parent = holder })
	intro.TextWrapped = true
	local rows = {}
	for index = 1, Config.QUESTS_PER_DAY do
		local frame = Kit.frame({ Size = UDim2.new(1, -8, 0, 92), BackgroundColor3 = C.panelLight, LayoutOrder = index, Parent = holder })
		Kit.corner(frame, 14)
		Kit.stroke(frame, C.stroke, 2.5)
		Kit.text({ Position = UDim2.fromOffset(8, 0), Size = UDim2.new(0, 60, 1, 0), Text = "🎯", TextSize = 36, Parent = frame })
		local title = Kit.text({ Position = UDim2.fromOffset(76, 10), Size = UDim2.new(1, -270, 0, 26), TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left, Parent = frame })
		Kit.textStroke(title, C.stroke, 2)
		local bar = Kit.frame({ Position = UDim2.fromOffset(76, 44), Size = UDim2.new(1, -270, 0, 22), BackgroundColor3 = C.bg, Parent = frame })
		Kit.corner(bar, 8)
		local fill = Kit.frame({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.green, Parent = bar })
		Kit.corner(fill, 8)
		local progress = Kit.text({ Size = UDim2.fromScale(1, 1), Font = Theme.fontNumber, TextSize = 14, ZIndex = 2, Parent = bar })
		local reward = Kit.text({ Position = UDim2.fromOffset(76, 68), Size = UDim2.new(1, -270, 0, 18), Font = Theme.fontBody, TextSize = 14, TextColor3 = C.power, TextXAlignment = Enum.TextXAlignment.Left, Parent = frame })
		local button = Kit.button({
			Name = "ClaimDrill_" .. index,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(160, 58),
			Color = C.green,
			Text = "CLAIM",
			TextSize = 22,
			Parent = frame,
		}, function()
			if Panels.action("claimQuest", index) then
				Audio.play("shimmer")
			end
		end)
		rows[index] = { frame = frame, title = title, fill = fill, progress = progress, reward = reward, button = button }
	end
	local function refresh()
		local quests = (State.get("quests") or {}).list or {}
		for index, entry in rows do
			local quest = quests[index]
			entry.frame.Visible = quest ~= nil
			if quest then
				entry.title.Text = string.format(quest.text, quest.goal)
				local ratio = math.clamp(quest.progress / quest.goal, 0, 1)
				entry.fill.Size = UDim2.fromScale(ratio, 1)
				entry.progress.Text = string.format("%s / %s", Format.number(quest.progress), Format.number(quest.goal))
				entry.reward.Text = "Reward: +" .. Format.number(scaled(quest.reward)) .. " ⚡"
				if quest.claimed then
					Kit.setButtonText(entry.button, "DONE ✓")
					Kit.setButtonEnabled(entry.button, false)
				else
					Kit.setButtonText(entry.button, ratio >= 1 and "CLAIM" or "IN PROGRESS")
					Kit.setButtonEnabled(entry.button, ratio >= 1, C.green)
				end
			end
		end
	end
	table.insert(refreshers, refresh)
	refresh()
end

-- GIFTS ----------------------------------------------------------------------------------------------
local function buildGifts(parent, refreshers)
	local holder = Kit.frame({ Size = UDim2.fromScale(1, 1), Parent = parent })
	local headline = Kit.text({ Size = UDim2.new(1, 0, 0, 34), Font = Theme.fontComic, TextSize = 28, TextColor3 = C.pink, Text = "PLAYTIME GIFTS", Parent = holder })
	Kit.textStroke(headline, C.stroke, 3)
	local row = Kit.frame({ Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 180), Parent = holder })
	Kit.list(row, Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local tiles = {}
	for index, gift in Config.PlaytimeGifts do
		local tile = Kit.frame({ Size = UDim2.fromOffset(128, 164), BackgroundColor3 = C.panelLight, LayoutOrder = index, Parent = row })
		Kit.corner(tile, 14)
		local stroke = Kit.stroke(tile, C.stroke, 3)
		local icon = Kit.text({ Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 56), Text = "🎁", TextSize = 46, Parent = tile })
		local amount = Kit.text({ Position = UDim2.fromOffset(2, 66), Size = UDim2.new(1, -4, 0, 46), Font = Theme.fontNumber, TextSize = 15, TextColor3 = C.power, TextWrapped = true, Parent = tile })
		local status = Kit.text({ Position = UDim2.fromOffset(0, 118), Size = UDim2.new(1, 0, 0, 36), Font = Theme.fontComic, TextSize = 24, Parent = tile })
		Kit.textStroke(status, C.stroke, 2)
		tiles[index] = { tile = tile, stroke = stroke, icon = icon, amount = amount, status = status, gift = gift }
	end
	local button = Kit.button({
		Name = "ClaimGift",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 246),
		Size = UDim2.fromOffset(320, 70),
		Color = C.green,
		Font = Theme.fontComic,
		Text = "OPEN GIFT",
		TextSize = 36,
		Radius = 18,
		Parent = holder,
	}, function()
		if Panels.action("claimGift") then
			Audio.play("shimmer")
		end
	end)
	local function refresh()
		local gifts = State.get("gifts") or {}
		local claimed = gifts.claimed or 0
		local seconds = giftSeconds()
		for index, entry in tiles do
			local need = entry.gift.minutes * 60
			entry.amount.Text = "+" .. Format.number(scaled(entry.gift.mult)) .. boostText(entry.gift.boost)
			if index <= claimed then
				entry.status.Text = "OPENED"
				entry.status.TextColor3 = C.sub
				entry.tile.BackgroundTransparency = 0.5
				entry.stroke.Color = C.stroke
				entry.icon.Text = "✅"
			elseif index == claimed + 1 and seconds >= need then
				entry.status.Text = "READY!"
				entry.status.TextColor3 = C.green
				entry.tile.BackgroundTransparency = 0
				entry.stroke.Color = C.power
				entry.icon.Text = "🎁"
			else
				entry.status.Text = Format.duration(math.max(0, need - seconds))
				entry.status.TextColor3 = C.text
				entry.tile.BackgroundTransparency = 0
				entry.stroke.Color = C.stroke
				entry.icon.Text = "🎁"
			end
		end
		local nextGift = Config.PlaytimeGifts[claimed + 1]
		local ready = nextGift ~= nil and seconds >= nextGift.minutes * 60
		Kit.setButtonText(button, nextGift and (ready and "OPEN GIFT" or "KEEP PLAYING") or "ALL OPENED TODAY")
		Kit.setButtonEnabled(button, ready, C.green)
	end
	table.insert(refreshers, refresh)
	refresh()
	-- Tick the countdowns while this tab is open.
	local connection
	local timer = 0
	connection = RunService.Heartbeat:Connect(function(dt)
		if holder.Parent == nil then
			connection:Disconnect()
			return
		end
		timer += dt
		if timer >= 1 then
			timer = 0
			refresh()
		end
	end)
end

-- CODES ----------------------------------------------------------------------------------------------
local function buildCodes(parent)
	local holder = Kit.frame({ Size = UDim2.fromScale(1, 1), Parent = parent })
	local headline = Kit.text({ Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 34), Font = Theme.fontComic, TextSize = 28, TextColor3 = C.energy, Text = "GOT A CODE?", Parent = holder })
	Kit.textStroke(headline, C.stroke, 3)
	local box = Kit.make("TextBox", {
		Name = "CodeBox",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 76),
		Size = UDim2.fromOffset(420, 60),
		BackgroundColor3 = C.bg,
		BorderSizePixel = 0,
		Font = Theme.fontNumber,
		PlaceholderText = "ENTER CODE",
		PlaceholderColor3 = C.disabled,
		Text = "",
		TextColor3 = C.text,
		TextSize = 26,
		ClearTextOnFocus = false,
		Parent = holder,
	})
	Kit.corner(box, 14)
	Kit.stroke(box, C.stroke, 3)
	Kit.button({
		Name = "RedeemCode",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 156),
		Size = UDim2.fromOffset(260, 64),
		Color = C.green,
		Font = Theme.fontComic,
		Text = "REDEEM",
		TextSize = 34,
		Radius = 16,
		Parent = holder,
	}, function()
		if box.Text ~= "" and Panels.action("redeemCode", box.Text) then
			box.Text = ""
			Audio.play("shimmer")
		end
	end)
	local note = Kit.text({ Position = UDim2.fromOffset(0, 240), Size = UDim2.new(1, 0, 0, 40), Font = Theme.fontBody, TextSize = 15, TextColor3 = C.sub, Text = "Codes are posted with game updates by " .. Config.STUDIO_NAME .. ".", Parent = holder })
	note.TextWrapped = true
end

-- STORE ----------------------------------------------------------------------------------------------
local function buildStore(parent, refreshers)
	local list = Kit.make("ScrollingFrame", {
		Name = "Store",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = C.panelLighter,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = parent,
	})
	Kit.list(list, Enum.FillDirection.Vertical, 10)
	Kit.padding(list, 4, 4, 14, 8)
	local passRows = {}
	local order = 0
	local function section(text: string)
		order += 1
		local label = Kit.text({ Size = UDim2.new(1, 0, 0, 28), LayoutOrder = order, Font = Theme.fontComic, TextSize = 24, TextColor3 = C.robux, TextXAlignment = Enum.TextXAlignment.Left, Text = text, Parent = list })
		Kit.textStroke(label, C.stroke, 2.5)
	end
	local function item(entry, isPass: boolean)
		order += 1
		local frame = Kit.frame({ Size = UDim2.new(1, 0, 0, 78), BackgroundColor3 = C.panelLight, LayoutOrder = order, Parent = list })
		Kit.corner(frame, 14)
		Kit.stroke(frame, C.stroke, 2.5)
		Kit.text({ Position = UDim2.fromOffset(8, 0), Size = UDim2.new(0, 60, 1, 0), Text = entry.icon, TextSize = 36, Parent = frame })
		local title = Kit.text({ Position = UDim2.fromOffset(76, 12), Size = UDim2.new(1, -260, 0, 26), Text = entry.name, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left, Parent = frame })
		Kit.textStroke(title, C.stroke, 2)
		local desc = Kit.text({ Position = UDim2.fromOffset(76, 40), Size = UDim2.new(1, -260, 0, 30), Font = Theme.fontBody, Text = entry.desc, TextSize = 14, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = frame })
		desc.TextWrapped = true
		local available = entry.id ~= nil and entry.id > 0
		local button = Kit.button({
			Name = "Store_" .. entry.key,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(156, 54),
			Color = C.robux,
			Text = available and ("R$ " .. entry.price) or "COMING SOON",
			TextSize = available and 22 or 16,
			Parent = frame,
		}, function()
			if not available then
				Hud.toast("This will be available when the game launches.", "info")
				return
			end
			if isPass then
				if (State.get("passes") or {})[entry.key] then
					return
				end
				MarketplaceService:PromptGamePassPurchase(localPlayer, entry.id)
			else
				MarketplaceService:PromptProductPurchase(localPlayer, entry.id)
			end
		end)
		if not available then
			button.BackgroundColor3 = C.disabled
		end
		if isPass then
			table.insert(passRows, { entry = entry, button = button, available = available })
		end
	end
	section("GAME PASSES  ·  forever")
	for _, pass in Config.Passes do
		item(pass, true)
	end
	section("BOOSTS  ·  one-time")
	for _, product in Config.Products do
		item(product, false)
	end
	local function refresh()
		local passes = State.get("passes") or {}
		for _, row in passRows do
			if passes[row.entry.key] then
				Kit.setButtonText(row.button, "OWNED ✓")
				row.button.BackgroundColor3 = C.energyDark
			end
		end
	end
	table.insert(refreshers, refresh)
	refresh()
end

function Rewards.init()
	Panels.registerRewardsTab("daily", "📅 DAILY", 1, buildDaily)
	Panels.registerRewardsTab("drills", "🎯 DRILLS", 2, buildDrills)
	Panels.registerRewardsTab("gifts", "🎁 GIFTS", 3, buildGifts)
	Panels.registerRewardsTab("store", "💎 STORE", 4, buildStore)
	Panels.registerRewardsTab("codes", "⌨️ CODES", 5, buildCodes)

	State.changed("gifts"):Connect(function()
		giftsSyncClock = os.clock()
	end)

	-- Menu dot when something is waiting, and one polite nudge after joining.
	local function refreshDot()
		local tutorialDone = (State.get("tutorial") or 1) >= Config.Tutorial.DONE
		Hud.setMenuDot("more", tutorialDone and (dailyClaimable() or questReady() or giftReady()))
	end
	for _, key in { "daily", "quests", "gifts", "tutorial" } do
		State.changed(key):Connect(refreshDot)
	end
	task.spawn(function()
		while true do
			task.wait(5)
			if State.ready then
				refreshDot()
			end
		end
	end)
	State.onReady(function()
		refreshDot()
		task.wait(5)
		if dailyClaimable() and (State.get("tutorial") or 1) >= Config.Tutorial.DONE and not Panels.current and not Hud.cinematic then
			Panels.open("more", "daily")
		end
	end)
end

return Rewards
