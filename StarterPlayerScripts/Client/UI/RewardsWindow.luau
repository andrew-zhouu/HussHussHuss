-- REWARDS in the Glaze mode (UI Overhaul 2.0, Stage 3B; boards `rewards`, `rewards-drills`,
-- `rewards-gifts`): three tabs, GIFTS, DRILLS, DAILY (in that order since 2026-11-25), the selected one a
-- white plate with ink text (the lead's call), each tab a window of its own height and a red bubble with
-- its count while something in it can be claimed. GIFTS: the five gifts on a timeline and the time to the
-- next; DRILLS: the three rows with their meters, rewards and CLAIM; DAILY: the seven days, today's raised
-- with its CLAIM. The REWARDS button opens the first tab with something to claim, else GIFTS.
-- Every claim is the existing action (claimDaily, claimQuest, claimGift) through Windows.request, with
-- the classic panel's sound. States the boards do not draw follow the nearest drawn one: today already
-- claimed is today's tile in the claimed form (still raised); a gift that is ready has the gift's card
-- in the ready colour with OPEN where its timer was.
--
-- This module also registers the HUD entry `more` in the Glaze look: REWARDS (here), SHOP
-- (ShopWindow) and SETTINGS (SettingsWindow), one window per entry, as the lead decided.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Audio = require(script.Parent.Parent.Audio)
local State = require(script.Parent.Parent.State)
local Glaze = require(script.Parent.Glaze)
local GlazeScreen = require(script.Parent.GlazeScreen)
local Kit = require(script.Parent.Kit)
local Rewards = require(script.Parent.Rewards)
local SettingsWindow = require(script.Parent.SettingsWindow)
local ShopWindow = require(script.Parent.ShopWindow)
local Theme = require(script.Parent.Theme)
local Windows = require(script.Parent.Windows)

local RewardsWindow = {}

local GW = Theme.glazeWindow
local INK = Theme.ink
local WHITE = Color3.new(1, 1, 1)

-- GIFTS, DRILLS, DAILY (Andrew, 2026-11-25: the quick reason first, the long-term return reason last; a
-- hypothesis, so no reward or rule changes with it). Each tab wears a red bubble with its count while
-- something in it can be claimed (Rewards.claims), whichever tab is open.
local TABS = { { "gifts", "GIFTS", "rewards" }, { "drills", "DRILLS", "whistle" }, { "daily", "DAILY", "calendar" } }

-- The boards' geometry (menus.css `.tabs`, `.dy`, `.dr`, `.gl`, `.gf`, `.nx`), design pixels inside the
-- window. Each tab's window height and drop are its board's.
local STYLE = {
	tabs = { x = 330, y = 18, width = 160, height = 48, lip = 7, text = 22, icon = 50, gap = 12, badge = 34 },
	headline = { y = 92, text = 30 },
	rule = { y = 92, text = 14 },
	daily = {
		top = 160, width = 132, todayWidth = 150, compactWidths = { width = 140, todayWidth = 158, gap = 10 }, height = 216, todayHeight = 262, raise = 16, gap = 14,
		day = 21, icon = 72, todayIcon = 78, amount = 24, todayAmount = 27, boost = 24, boostText = 12.5,
		seal = 64, tag = 13, claim = { side = 10, bottom = 18, height = 46, lip = 7, text = 22 },
		streak = { y = 424, height = 30, text = 15, note = 13 },
	},
	drills = { top = 132, step = 120, height = 104, tile = 70, name = 24, meter = 26, meterText = 15, reward = 11, chip = 44, chipText = 26, control = Vector2.new(200, 56), controlText = 26, plateText = 19 },
	gifts = { top = 178, width = 176, height = 252, gap = 34, line = 296, lineHeight = 14, minutes = 30, minutesText = 15, icon = 96, seal = 68, amount = 26, boost = 24, status = 38, statusText = 18, next = { y = 462, height = 52, small = 14, value = 28 } },
}

local function layouts(height: number, drop: number)
	return { wide = { window = Vector2.new(1120, height), drop = drop }, compact = { window = Vector2.new(1120, height + 20), drop = 0 } }
end
local VIEWS = {}
local tab = "gifts" -- the tab showing (kept while the window is closed, like the classic panel's)

-- Which tab REWARDS opens on (its HUD button asks for "auto"): the first, in the tabs' order, with
-- something to claim; with nothing to claim, GIFTS.
local function autoTab(): string
	local now = Rewards.claims()
	for _, entry in TABS do
		if (now[entry[1]] or 0) > 0 then
			return entry[1]
		end
	end
	return TABS[1][1]
end

-- ---- shared pieces -------------------------------------------------------------------------------------

local function boostChip(boost, parent, y: number, z: number, size)
	if not boost then
		return nil
	end
	local power = boost.kind == "power"
	local chip = Glaze.chip({ Name = "Boost", Color = power and "gold" or "cyan", Icon = power and "power" or "energy", IconSize = 18, Text = string.format("2x %s %dm", power and "POWER" or "ENERGY", boost.minutes), TextSize = size(STYLE.daily.boostText), Height = STYLE.daily.boost, PadX = 8, ZIndex = z, Parent = parent })
	chip.AnchorPoint = Vector2.new(0.5, 0)
	chip.Position = UDim2.new(0.5, 0, 0, y)
	return chip
end

-- The white ring and ink outline round a raised card (today, the next gift), and its glow.
local function raised(holder: GuiObject, radius: number, glow: Color3, z: number)
	local ring = Kit.frame({ Name = "Ring", Position = UDim2.fromOffset(-8, -8), Size = UDim2.new(1, 16, 1, 16), BackgroundColor3 = INK, ZIndex = z, Parent = holder })
	Kit.corner(ring, radius + 8)
	local white = Kit.frame({ Name = "White", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundColor3 = WHITE, ZIndex = z, Parent = ring })
	Kit.corner(white, radius + 5)
	local halo = Kit.icon("fx_glow", { Name = "Glow", Size = 10, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Color = glow, ZIndex = z - 1, Parent = holder })
	halo.Size = UDim2.new(1.6, 0, 1.45, 0)
	halo.ImageTransparency = 0.1
	return ring
end

-- A refused claim: the server's own words, shown in the window's line for a moment (as Upgrades does).
RewardsWindow.REFUSAL_HOLD = 2.5
local REFUSAL_COLOR = Color3.fromHex("#FFC2CC")
local refusal = nil -- { text, untilClock }
local function refusalText(): string?
	if refusal and os.clock() < refusal.untilClock then
		return refusal.text
	end
	return nil
end
local function showLine(label: TextLabel, normal: string, normalColor: Color3)
	local refused = refusalText()
	label.Text = refused or normal
	label.TextColor3 = refused and REFUSAL_COLOR or normalColor
end

local function rule(ctx, text: string)
	return Kit.label({ Name = "Rule", Position = UDim2.fromOffset(0, STYLE.rule.y), Size = UDim2.new(1, 0, 0, ctx.size(STYLE.rule.text) + 4), Font = Theme.fontBody, Text = text, TextSize = ctx.size(STYLE.rule.text), TextColor3 = GW.rule, Stroke = 1.5, ZIndex = ctx.z + 2, Parent = ctx.face })
end

-- ---- DAILY ---------------------------------------------------------------------------------------------

local function dailyState()
	local daily = State.get("daily") or {}
	local claimable = Rewards.dailyClaimable()
	local streak = daily.streak or 0
	local nextStreak = ((daily.lastDay or 0) == Rewards.today() - 1) and streak + 1 or 1
	local position = claimable and nextStreak or streak
	local active = (math.max(position, 1) - 1) % #Config.DailyRewards + 1
	return claimable, active, claimable and (nextStreak - 1) or streak
end

local function buildDaily(ctx)
	local S = STYLE.daily
	-- The compact layout's larger type needs a little more width per day (the boost chip at 15).
	local W = ctx.compact and S.compactWidths or S
	local z, size = ctx.z, ctx.size
	local headline = Kit.label({ Name = "Headline", Position = UDim2.fromOffset(0, STYLE.headline.y), Size = UDim2.new(1, 0, 0, 36), Font = Theme.fontDisplay, Text = "", TextSize = STYLE.headline.text, TextColor3 = GW.headline, Stroke = 3, ZIndex = z + 2, Parent = ctx.face })
	local row = Kit.frame({ Name = "Days", Position = UDim2.fromOffset(0, S.top), Size = UDim2.new(1, 0, 0, S.height), ZIndex = z + 2, Parent = ctx.face })
	local streakRow = Kit.frame({ Name = "Streak", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, S.streak.y), Size = UDim2.new(0, 0, 0, S.streak.height), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z + 2, Parent = ctx.face })
	Kit.list(streakRow, Enum.FillDirection.Horizontal, 12, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local _, streakLabel = Glaze.chip({ Name = "Count", Color = "navy", Icon = "fire", IconSize = 26, Text = "", TextSize = S.streak.text, Height = S.streak.height, ZIndex = z + 2, Parent = streakRow })
	Kit.text({ Name = "Note", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontBody, Text = "Rewards grow with your best show-off. Miss a day and the streak restarts.", TextSize = size(S.streak.note), TextColor3 = GW.rule, LayoutOrder = 2, ZIndex = z + 2, Parent = streakRow })

	local shownKey = nil
	local amounts = {}
	local claimTile = nil
	local function drawTiles(claimable: boolean, active: number)
		row:ClearAllChildren()
		table.clear(amounts)
		local count = #Config.DailyRewards
		local total = (count - 1) * W.width + W.todayWidth + (count - 1) * W.gap
		local x = math.floor((ctx.inside.X - total) / 2)
		for index, reward in Config.DailyRewards do
			local today = index == active
			local done = index < active or (today and not claimable)
			local width = today and W.todayWidth or W.width
			local height = today and S.todayHeight or S.height
			local y = today and -S.raise or 0
			local holderFrame = Kit.frame({ Name = "Day" .. index, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, height), ZIndex = z + 3, Parent = row })
			if today then
				raised(holderFrame, 22, Theme.glazePalette.gold[2], z + 3)
			end
			local face, setTint = Glaze.plate({ Name = "Card", Size = Vector2.new(width, height), ZIndex = z + 4, Parent = holderFrame })
			setTint(done and "done" or (today and "ready" or nil))
			local inner = width - 8
			if today and not done then
				local rays = Kit.icon("fx_rays", { Name = "Rays", Size = 170, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(inner / 2, 70), Color = WHITE, ZIndex = z + 5, Parent = face })
				rays.ImageTransparency = 0.6
			end
			local dayLabel = Kit.text({ Name = "Day", Position = UDim2.fromOffset(0, today and 14 or 8), Size = UDim2.new(1, 0, 0, S.day + 2), Font = Theme.fontDisplay, Text = "DAY " .. index, TextSize = S.day, TextColor3 = INK, ZIndex = z + 6, Parent = face })
			local iconSize = today and S.todayIcon or S.icon
			local big = Kit.icon(index == count and "crown" or "power", { Name = "Big", Size = iconSize, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(inner / 2, (today and 44 or 38) - 4), ZIndex = z + 6, Parent = face })
			big.Visible = not done
			local amount = Kit.text({ Name = "Amount", Position = UDim2.fromOffset(0, (today and 126 or 116) - 4), Size = UDim2.new(1, 0, 0, (today and S.todayAmount or S.amount) + 2), Font = Theme.fontUI, Text = "", TextSize = today and S.todayAmount or S.amount, TextColor3 = GW.good, ZIndex = z + 6, Parent = face })
			amounts[index] = { label = amount, reward = reward }
			boostChip(reward.boost, face, (today and 162 or 148) - 4, z + 6, size)
			if done then
				dayLabel.TextTransparency = 0.5
				amount.TextTransparency = 0.5
				Kit.icon("check", { Name = "Seal", Size = S.seal, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(inner / 2, 38), ZIndex = z + 7, Parent = face })
			end
			if today then
				local chip = Glaze.chip({ Name = "Today", Color = "pink", Text = "TODAY", TextSize = size(14), Height = 26, ZIndex = z + 8, Parent = holderFrame })
				chip.AnchorPoint = Vector2.new(0.5, 0)
				chip.Position = UDim2.new(0.5, 0, 0, -16)
			end
			if today and not done then
				local c = S.claim
				local button = Kit.chunky({ Name = "ClaimDaily", Position = UDim2.new(0, c.side + 4, 1, -c.bottom - c.height + 4), Size = UDim2.new(1, -2 * c.side - 8, 0, c.height - 8 + c.lip), Color = "green", Font = Theme.fontDisplay, Text = "CLAIM", TextSize = c.text, Radius = 12, Lip = c.lip, ZIndex = z + 8, Parent = face }, function()
					RewardsWindow.claimDaily()
				end)
				claimTile = { holder = holderFrame, button = button }
			else
				local tag
				if done then
					tag = "CLAIMED"
				elseif index == active + 1 then
					tag = "TOMORROW"
				else
					tag = string.format("IN %d DAYS", index - active)
				end
				Kit.text({ Name = "Tag", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10 + 4), Size = UDim2.new(1, -4, 0, size(S.tag) + 2), Font = Theme.fontBodyHeavy, Text = tag, TextSize = size(S.tag), TextColor3 = done and Color3.fromHex("#1D7A2C") or GW.waiting, ZIndex = z + 6, Parent = face })
			end
			x += width + W.gap
		end
	end

	local content = {}
	function content.refresh()
		local claimable, active, streak = dailyState()
		local key = tostring(claimable) .. active
		if key ~= shownKey then
			shownKey = key
			claimTile = nil
			drawTiles(claimable, active)
		end
		for _, entry in amounts do
			entry.label.Text = "+" .. Format.number(Rewards.scaled(entry.reward.mult))
		end
		showLine(headline, claimable and "YOUR DAILY REWARD IS READY!" or "CLAIMED TODAY  ·  BACK TOMORROW", GW.headline)
		streakLabel.Text = string.format("STREAK %d DAY%s", streak, streak == 1 and "" or "S")
	end
	function content.info(): string
		local claimable, active, streak = dailyState()
		return string.format("daily: day %d, %s, streak %d", active, claimable and "to claim" or "claimed", streak)
	end
	function content.claimed()
		if claimTile and claimTile.holder.Parent then
			Kit.pop(claimTile.holder, 0.06, 0.26)
		end
	end
	return content
end

-- ---- DRILLS --------------------------------------------------------------------------------------------

local function buildDrills(ctx)
	local S = STYLE.drills
	local z, size = ctx.z, ctx.size
	local RULE = "Three new drills every day. Finish them for a pile of HUSS Power."
	local ruleLabel = rule(ctx, RULE)
	local rows = {}
	local width = ctx.inside.X - 48
	local faceWidth = width - 8
	for index = 1, Config.QUESTS_PER_DAY do
		local face, setTint, holder = Glaze.plate({ Name = "Drill" .. index, Position = UDim2.fromOffset(24, S.top + (index - 1) * S.step), Size = Vector2.new(width, S.height), ZIndex = z + 2, Parent = ctx.face })
		Glaze.tile({ Position = UDim2.fromOffset(10, 9), Size = S.tile, Color = "orange", Icon = "whistle", ZIndex = z + 4, Parent = face })
		local title = Kit.text({ Name = "Name", Position = UDim2.fromOffset(98, 14), Size = UDim2.fromOffset(520, S.name + 2), Font = Theme.fontDisplay, Text = "", TextSize = S.name, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 4, Parent = face })
		local meterWidth = faceWidth - 98 - 440
		local setMeter = Glaze.bar({ Name = "Meter", Position = UDim2.fromOffset(98, 46), Size = Vector2.new(meterWidth, S.meter), Color = "green", TextSize = S.meterText, ZIndex = z + 4, Parent = face })
		local column = Kit.frame({ Name = "Reward", Position = UDim2.fromOffset(faceWidth - 232 - 186, 8), Size = UDim2.fromOffset(186, 80), ZIndex = z + 4, Parent = face })
		Kit.list(column, Enum.FillDirection.Vertical, 6, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top)
		Kit.text({ Name = "Caption", Size = UDim2.fromOffset(186, size(S.reward) + 2), Font = Theme.fontBodyHeavy, Text = "REWARD", TextSize = size(S.reward), TextColor3 = GW.soft, LayoutOrder = 1, ZIndex = z + 4, Parent = column })
		local chip, chipLabel = Glaze.chip({ Name = "Amount", Color = "gold", Icon = "power", IconSize = 34, Text = "", TextSize = S.chipText, Height = S.chip, Radius = 15, ZIndex = z + 4, Parent = column })
		chip.LayoutOrder = 2
		local control = S.control
		local controlPosition = UDim2.fromOffset(faceWidth - 12 - control.X, 16)
		local claim = Kit.chunky({ Name = "ClaimDrill_" .. index, Position = controlPosition + UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(control.X - 8, control.Y - 8 + 8), Color = "green", Font = Theme.fontDisplay, Icon = "rewards", IconSize = 56, Text = "CLAIM", TextSize = S.controlText, Radius = 14, Lip = 8, ZIndex = z + 5, Parent = face }, function()
			RewardsWindow.claimDrill(index)
		end)
		local plate, _, setPlate = Glaze.statePlate({ Name = "State", Position = controlPosition + UDim2.fromOffset(0, 2), Size = UDim2.fromOffset(control.X, control.Y), Kind = "navy", Text = "", TextSize = S.plateText, ZIndex = z + 5, Parent = face })
		rows[index] = { holder = holder, setTint = setTint, title = title, setMeter = setMeter, chip = chip, chipLabel = chipLabel, claim = claim, plate = plate, setPlate = setPlate }
	end
	local content = {}
	function content.refresh()
		showLine(ruleLabel, RULE, GW.rule)
		local quests = (State.get("quests") or {}).list or {}
		for index, row in rows do
			local quest = quests[index]
			row.holder.Visible = quest ~= nil
			if quest then
				row.title.Text = string.upper(string.format(quest.text, quest.goal))
				local ratio = math.clamp(quest.progress / quest.goal, 0, 1)
				row.setMeter(ratio, string.format("%s / %s", Format.number(math.min(quest.progress, quest.goal)), Format.number(quest.goal)))
				row.chipLabel.Text = "+" .. Format.number(Rewards.scaled(quest.reward))
				local ready = not quest.claimed and ratio >= 1
				row.setTint(quest.claimed and "done" or (ready and "ready" or nil))
				row.chip.BackgroundTransparency = quest.claimed and 0.45 or 0
				row.claim.Visible = ready
				row.plate.Visible = not ready
				if quest.claimed then
					row.setPlate("list", "DONE", "check")
				elseif not ready then
					row.setPlate("navy", Format.number(quest.goal - quest.progress) .. " MORE TO GO", nil)
				end
			end
		end
	end
	function content.info(): string
		local parts = {}
		for _, quest in (State.get("quests") or {}).list or {} do
			table.insert(parts, string.format("%s/%s%s", tostring(quest.progress), tostring(quest.goal), quest.claimed and " done" or ""))
		end
		return "drills: " .. table.concat(parts, ", ")
	end
	return content
end

-- ---- GIFTS ---------------------------------------------------------------------------------------------

local function minutesLabel(minutes: number): string
	if minutes >= 60 then
		local hours = minutes / 60
		return string.format("%s HOUR%s", tostring(hours), hours == 1 and "" or "S")
	end
	return string.format("%d MIN", minutes)
end

local function buildGifts(ctx)
	local S = STYLE.gifts
	local z, size = ctx.z, ctx.size
	local RULE = "Keep playing to open them. They start again every day."
	local ruleLabel = rule(ctx, RULE)
	local gifts = Config.PlaytimeGifts
	local count = #gifts
	local total = count * S.width + (count - 1) * S.gap
	local x0 = math.floor((ctx.inside.X - total) / 2)
	local function centre(i: number): number
		return x0 + (i - 1) * (S.width + S.gap) + S.width / 2
	end
	-- The timeline under the cards, filled as far as today's playtime has come.
	local setLine, lineHolder = Glaze.bar({ Name = "Timeline", Position = UDim2.fromOffset(centre(1), S.line), Size = Vector2.new(centre(count) - centre(1), S.lineHeight), Color = "pink", ZIndex = z + 2, Parent = ctx.face })
	lineHolder.Trough.BackgroundColor3 = GW.tray[2]
	local next = S.next
	local nextPlate = Kit.frame({ Name = "Next", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, next.y), Size = UDim2.new(0, 0, 0, next.height - 8), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = WHITE, ZIndex = z + 2, Parent = ctx.face })
	Kit.corner(nextPlate, 14)
	Kit.stroke(nextPlate, INK, 4)
	local ng = Instance.new("UIGradient")
	ng.Rotation = 90
	ng.Color = ColorSequence.new(GW.chips.navy[1], GW.chips.navy[2])
	ng.Parent = nextPlate
	local pinkRing = Kit.frame({ Name = "Ring", Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), ZIndex = z + 2, Parent = nextPlate })
	Kit.corner(pinkRing, 13)
	Kit.stroke(pinkRing, GW.giftNext, 2)
	local nextRow = Kit.frame({ Name = "Row", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z + 3, Parent = nextPlate })
	Kit.list(nextRow, Enum.FillDirection.Horizontal, 12, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	Kit.padding(nextRow, 68, 0, 22, 0) -- clear of the timer that breaks out of its left end
	Kit.icon("timer", { Name = "Timer", Size = 68, Look = "glaze", Position = UDim2.fromOffset(-8, -18), Rotation = -8, ZIndex = z + 4, Parent = nextPlate })
	local nextSmall = Kit.text({ Name = "Small", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontBodyHeavy, Text = "NEXT GIFT IN", TextSize = size(next.small), TextColor3 = Color3.fromHex("#D8DCFF"), LayoutOrder = 1, ZIndex = z + 3, Parent = nextRow })
	local nextValue = Kit.label({ Name = "Value", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontUI, Text = "", TextSize = next.value, Stroke = 2.5, LayoutOrder = 2, ZIndex = z + 3, Parent = nextRow })

	local cards = {}
	local shownKey = nil
	local row = Kit.frame({ Name = "Gifts", Size = UDim2.fromScale(1, 1), ZIndex = z + 3, Parent = ctx.face })
	-- readyCount: how many gifts from the next one have their playtime reached (Rewards.claims). The next
	-- one has OPEN; the others are ready too and open one after another, so they say READY (2026-11-25:
	-- they showed a 0:00 timer).
	local function drawCards(claimed: number, readyCount: number)
		row:ClearAllChildren()
		table.clear(cards)
		local readyIndex = readyCount > 0 and claimed + 1 or nil
		for index, gift in gifts do
			local done = index <= claimed
			local isNext = index == claimed + 1
			local ready = index == readyIndex
			local waitingTurn = index > claimed + 1 and index <= claimed + readyCount
			local holderFrame = Kit.frame({ Name = "Gift" .. index, Position = UDim2.fromOffset(x0 + (index - 1) * (S.width + S.gap), S.top), Size = UDim2.fromOffset(S.width, S.height), ZIndex = z + 3, Parent = row })
			if isNext then
				raised(holderFrame, 22, GW.giftNext, z + 3)
			end
			local face, setTint = Glaze.plate({ Name = "Card", Size = Vector2.new(S.width, S.height), ZIndex = z + 4, Parent = holderFrame })
			setTint(done and "done" or ((ready or waitingTurn) and "ready" or nil))
			local inner = S.width - 8
			local chip = Glaze.chip({ Name = "Minutes", Color = isNext and "pink" or (done and "green" or "white"), Text = minutesLabel(gift.minutes), TextSize = size(S.minutesText), Height = S.minutes, PadX = 12, ZIndex = z + 8, Parent = holderFrame })
			chip.AnchorPoint = Vector2.new(0.5, 0)
			chip.Position = UDim2.new(0.5, 0, 0, -20)
			local big = Kit.icon("rewards", { Name = "Big", Size = S.icon, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(inner / 2, 20), ZIndex = z + 6, Parent = face })
			big.Visible = not done
			if done then
				Kit.icon("check", { Name = "Seal", Size = S.seal, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(inner / 2, 34), ZIndex = z + 7, Parent = face })
			end
			local amount = Kit.text({ Name = "Amount", Position = UDim2.fromOffset(0, 120), Size = UDim2.new(1, 0, 0, S.amount + 2), Font = Theme.fontUI, Text = "", TextSize = S.amount, TextColor3 = GW.good, TextTransparency = done and 0.5 or 0, ZIndex = z + 6, Parent = face })
			boostChip(gift.boost, face, 156, z + 6, size)
			local status, statusLabel, setStatus = Glaze.statePlate({ Name = "Status", Position = UDim2.new(0, 8 + 3, 1, -10 - S.status + 3), Size = UDim2.new(1, -16 - 6, 0, S.status - 6), Kind = done and "list" or (waitingTurn and "gold" or "navy"), Icon = done and "check" or (waitingTurn and "rewards" or "timer"), IconSize = 24, Radius = 12, Text = done and "OPENED" or (waitingTurn and "READY" or ""), TextSize = S.statusText, ZIndex = z + 6, Parent = face })
			local open
			if ready then
				status.Visible = false
				open = Kit.chunky({ Name = "ClaimGift", Position = UDim2.new(0, 8 + 4, 1, -10 - S.status - 4 + 4), Size = UDim2.new(1, -16 - 8, 0, S.status - 8 + 6), Color = "green", Font = Theme.fontDisplay, Icon = "rewards", IconSize = 40, Text = "OPEN", TextSize = 22, Radius = 12, Lip = 6, ZIndex = z + 8, Parent = face }, function()
					RewardsWindow.claimGift()
				end)
			end
			cards[index] = { gift = gift, amount = amount, statusLabel = statusLabel, setStatus = setStatus, done = done, ready = ready or waitingTurn, holder = holderFrame, open = open }
		end
	end

	local content = {}
	function content.refresh()
		showLine(ruleLabel, RULE, GW.rule)
		local state = State.get("gifts") or {}
		local claimed = state.claimed or 0
		local seconds = Rewards.giftSeconds()
		local nextGift = gifts[claimed + 1]
		local readyCount = Rewards.claims().gifts
		local readyIndex = readyCount > 0 and claimed + 1 or nil
		local key = claimed .. ":" .. readyCount
		if key ~= shownKey then
			shownKey = key
			drawCards(claimed, readyCount)
		end
		for _, card in cards do
			card.amount.Text = "+" .. Format.number(Rewards.scaled(card.gift.mult))
			if not card.done and not card.ready then
				card.statusLabel.Text = Format.duration(math.max(0, math.ceil(card.gift.minutes * 60 - seconds)))
			end
		end
		-- The timeline: from the first gift's card to the last, as far as the playtime has come.
		local fill = 0
		local previous = 0
		for index, gift in gifts do
			local at = gift.minutes * 60
			if seconds >= at then
				fill = centre(index) - centre(1)
			elseif index > 1 then
				local k = math.clamp((seconds - previous) / math.max(1, at - previous), 0, 1)
				fill = (centre(index - 1) - centre(1)) + k * (S.width + S.gap)
				break
			else
				break
			end
			previous = at
		end
		setLine(fill / math.max(1, centre(count) - centre(1)))
		if not nextGift then
			nextSmall.Text = "ALL OPENED TODAY"
			nextValue.Text = "BACK TOMORROW"
		elseif readyIndex then
			nextSmall.Text = readyCount > 1 and "GIFTS" or "NEXT GIFT"
			nextValue.Text = readyCount > 1 and string.format("%d READY TO OPEN", readyCount) or "READY TO OPEN"
		else
			nextSmall.Text = "NEXT GIFT IN"
			nextValue.Text = Format.duration(math.max(0, math.ceil(nextGift.minutes * 60 - seconds)))
		end
	end
	-- The countdowns, once a second while this tab is open (stopped with it).
	ctx.every(1, function()
		content.refresh()
	end)
	function content.info(): string
		local state = State.get("gifts") or {}
		return string.format("gifts: %d opened, %d s played", state.claimed or 0, math.floor(Rewards.giftSeconds()))
	end
	function content.claimed()
		local claimed = (State.get("gifts") or {}).claimed or 0
		local card = cards[claimed]
		if card and card.holder.Parent then
			Kit.pop(card.holder, 0.06, 0.26)
		end
	end
	return content
end

-- ---- the window ----------------------------------------------------------------------------------------

local BUILDERS = { daily = buildDaily, drills = buildDrills, gifts = buildGifts }
local current = nil -- the open tab's content

local function viewOf(name: string)
	return VIEWS[name]
end

local function select(name: string)
	if name == tab and GlazeScreen.current == VIEWS[name] then
		return
	end
	tab = name
	GlazeScreen.swap(VIEWS[name], "Tab_" .. name)
end

local function build(ctx, name: string)
	local T = STYLE.tabs
	local _, selectTab, tabButtons = Glaze.tabs({
		Tabs = TABS,
		Height = T.height + T.lip,
		MinWidth = T.width,
		TextSize = T.text,
		IconSize = T.icon,
		Gap = T.gap,
		Position = UDim2.fromOffset(T.x, T.y),
		ZIndex = ctx.z + 4,
		Parent = ctx.face,
		OnSelect = select,
	})
	selectTab(name)
	-- Each tab's bubble: its count of claims (DAILY: "!"), shown while there is one, whichever tab is
	-- open; it pops in when it appears and pings now and then (the HUD's claim bubble, a size down).
	local badges = {}
	for key, button in tabButtons do
		badges[key] = Kit.dot({ Name = "Badge", Look = "glaze", Size = T.badge, Position = UDim2.new(1, -4, 0, -1), Visible = false, ZIndex = button.ZIndex + 12, Parent = button })
	end
	local function showBadges(now)
		for key, dot in badges do
			local count = now[key] or 0
			local visible = count > 0
			if visible then
				Kit.setDotText(dot, key == "daily" and "!" or tostring(count))
			end
			if dot.Visible ~= visible then
				dot.Visible = visible
				if visible then
					Kit.pop(dot, 0.6, 0.45)
				end
			end
		end
	end
	showBadges(Rewards.claims())
	ctx.connect(Rewards.claimsChanged, showBadges)
	ctx.every(Theme.glaze.dot.pulseEvery, function()
		local order = 0
		for _, entry in TABS do
			local dot = badges[entry[1]]
			if dot and dot.Visible then
				task.delay(order * 0.3, Kit.dotPing, dot)
				order += 1
			end
		end
	end)
	local content = BUILDERS[name](ctx)
	current = content
	-- The bumpers step through the tabs.
	function content.bumper(direction: number)
		local index = 1
		for i, entry in TABS do
			if entry[1] == name then
				index = i
			end
		end
		select(TABS[(index - 1 + direction) % #TABS + 1][1])
	end
	return content
end

for _, entry in TABS do
	local name = entry[1]
	local drops = { daily = 0, drills = 2, gifts = 6 }
	local heights = { daily = 482, drills = 516, gifts = 548 }
	VIEWS[name] = {
		name = "RewardsWindow",
		title = "REWARDS",
		icon = "rewards",
		color = "orange",
		focus = "Tab_" .. name,
		layouts = layouts(heights[name], drops[name]),
		build = function(ctx)
			return build(ctx, name)
		end,
	}
end

-- ---- the claims ----------------------------------------------------------------------------------------

local function refused(message: string?)
	if not message then
		return -- another request was out: nothing was sent
	end
	refusal = { text = message, untilClock = os.clock() + RewardsWindow.REFUSAL_HOLD }
	GlazeScreen.refresh()
	task.delay(RewardsWindow.REFUSAL_HOLD + 0.05, GlazeScreen.refresh)
end

function RewardsWindow.claimDaily()
	local before = (State.get("daily") or {}).lastDay or 0
	local ok, message = Windows.request("claimDaily", {}, function()
		return ((State.get("daily") or {}).lastDay or 0) ~= before
	end)
	if not ok then
		refused(message)
	end
	if ok then
		Audio.play("shimmer")
		GlazeScreen.refresh()
		if current and current.claimed then
			current.claimed()
		end
	end
end

function RewardsWindow.claimDrill(index: number)
	local ok, message = Windows.request("claimQuest", { index }, function()
		local quest = ((State.get("quests") or {}).list or {})[index]
		return quest ~= nil and quest.claimed == true
	end)
	if not ok then
		refused(message)
	end
	if ok then
		Audio.play("shimmer")
		GlazeScreen.refresh()
	end
end

function RewardsWindow.claimGift()
	local before = (State.get("gifts") or {}).claimed or 0
	local ok, message = Windows.request("claimGift", {}, function()
		return ((State.get("gifts") or {}).claimed or 0) > before
	end)
	if not ok then
		refused(message)
	end
	if ok then
		Audio.play("shimmer")
		GlazeScreen.refresh()
		if current and current.claimed then
			current.claimed()
		end
	end
end

-- The lab: switch tabs on the open window.
function RewardsWindow.select(name: string)
	if VIEWS[name] then
		select(name)
	end
end

-- Which Glaze window the `more` entry shows for a tab (Panels' glazeView, the same mapping).
function RewardsWindow.viewFor(name: string?)
	if name == "settings" or name == "codes" then
		return SettingsWindow.view
	elseif name == "store" then
		return ShopWindow.view
	end
	if name == "auto" then
		-- The REWARDS button: what can be claimed first, else GIFTS (autoTab).
		tab = autoTab()
	elseif name and VIEWS[name] then
		tab = name
	end
	return viewOf(tab)
end

function RewardsWindow.init()
	GlazeScreen.register("more", RewardsWindow.viewFor)
end

return RewardsWindow
