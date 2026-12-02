-- REWARDS panel tabs: daily streak, daily drills, playtime gifts, codes and the Robux store.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Net = require(ReplicatedStorage.Shared.Net)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Venues = require(ReplicatedStorage.Shared.Venues)
local Audio = require(script.Parent.Parent.Audio)
local State = require(script.Parent.Parent.State)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Panels = require(script.Parent.Panels)
local Icons = require(script.Parent.Icons)
local Theme = require(script.Parent.Theme)

local Rewards = {}

local C = Theme.colors
local INK = Theme.ink
local localPlayer = Players.LocalPlayer
local giftsSyncClock = os.clock()

local function today(): number
	return math.floor(os.time() / 86400)
end

-- What a reward pays: the server's rule (Formulas.rewardBasis: this run's best show-off since 2026-12-01, or
-- before its first what a full tank would pay at the best venue you may perform at).
local function scaled(mult: number): number
	local open = {}
	for _, venue in Venues.list do
		if Venues.unlocked(venue, State.data) then
			table.insert(open, venue)
		end
	end
	return math.floor(mult * Formulas.rewardBasis(State.get("counters"), State.derived(), open))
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

-- What can be claimed right now, from the state the server sent (the same rules as RetentionService's
-- claims): gifts, how many in a row from the next one whose playtime has been reached (they open one at
-- a time, each right after the last); drills, how many are done and not claimed; daily, 1 when today's
-- reward has not been taken. Nothing for what is only coming up.
local function claims()
	local gifts = State.get("gifts") or {}
	local seconds = giftSeconds()
	local giftCount = 0
	local index = (gifts.claimed or 0) + 1
	while Config.PlaytimeGifts[index] and seconds >= Config.PlaytimeGifts[index].minutes * 60 do
		giftCount += 1
		index += 1
	end
	local drillCount = 0
	for _, quest in (State.get("quests") or {}).list or {} do
		if not quest.claimed and quest.progress >= quest.goal then
			drillCount += 1
		end
	end
	local daily = dailyClaimable() and 1 or 0
	return { gifts = giftCount, drills = drillCount, daily = daily, total = giftCount + drillCount + daily }
end
Rewards.claims = claims
-- Fired (with the new claims) when any of the counts changes: a claim, a gift's time reached, a drill
-- finished, a new day. Rewards.init keeps it current.
Rewards.claimsChanged = Signal.new()

-- DAILY ----------------------------------------------------------------------------------------------
local function buildDaily(parent, refreshers)
	local holder = Kit.frame({ Size = UDim2.fromScale(1, 1), Parent = parent })
	local headline = Kit.label({ Size = UDim2.new(1, 0, 0, 36), Font = Theme.fontDisplay, TextSize = 30, TextColor3 = C.power, Parent = holder })
	local row = Kit.frame({ Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 0, 170), Parent = holder })
	Kit.list(row, Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local tiles = {}
	for index, reward in Config.DailyRewards do
		local face, card = Kit.item({ Name = "Day" .. index, Size = UDim2.fromOffset(96, 158), Radius = 16, LayoutOrder = index, Parent = row })
		Kit.text({ Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 22), Font = Theme.fontDisplay, Text = "DAY " .. index, TextSize = 19, TextColor3 = INK, ZIndex = 3, Parent = face })
		local glyph = Kit.icon(index == #Config.DailyRewards and "crown" or "power", { Size = 58, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 30), ZIndex = 3, Parent = face })
		local amount = Kit.text({ Position = UDim2.fromOffset(2, 92), Size = UDim2.new(1, -4, 0, 54), Font = Theme.fontUI, TextSize = 15, TextColor3 = Theme.good, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3, Parent = face })
		local check = Kit.icon("check", { Size = 54, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), ZIndex = 5, Parent = face })
		tiles[index] = { card = card, glyph = glyph, amount = amount, check = check, reward = reward }
	end
	local button
	button = Kit.chunky({
		Name = "ClaimDaily",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 236),
		Size = UDim2.fromOffset(340, 80),
		Color = "green",
		Font = Theme.fontDisplay,
		Icon = "rewards",
		IconSize = 58,
		Text = "CLAIM",
		TextSize = 36,
		Radius = 22,
		Lip = 8,
		Parent = holder,
	}, function()
		if Panels.action("claimDaily") then
			Audio.play("shimmer")
		end
	end)
	Kit.label({ Position = UDim2.fromOffset(0, 330), Size = UDim2.new(1, 0, 0, 22), Font = Theme.fontBody, TextSize = 14, TextColor3 = Color3.fromRGB(220, 232, 255), Text = "Rewards grow with your best show-off. Miss a day and the streak restarts.", TextWrapped = true, Parent = holder })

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
			entry.glyph.ImageTransparency = done and 0.6 or 0
			Kit.setItemTone(entry.card, done and "owned" or ((index == active and claimable) and "equipped" or "cream"))
			entry.amount.Text = "+" .. Format.number(scaled(entry.reward.mult)) .. boostText(entry.reward.boost)
		end
		Kit.setChunky(button, { Text = claimable and ("CLAIM DAY " .. active) or "CLAIMED", Enabled = claimable, Color = "green" })
	end
	table.insert(refreshers, refresh)
	refresh()
end

-- DRILLS ---------------------------------------------------------------------------------------------
local function buildDrills(parent, refreshers)
	local holder = Kit.frame({ Size = UDim2.fromScale(1, 1), Parent = parent })
	Kit.list(holder, Enum.FillDirection.Vertical, 12)
	Kit.label({ Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 0, Font = Theme.fontBody, TextSize = 14, TextColor3 = Color3.fromRGB(220, 232, 255), Text = "Three new drills every day. Finish them for a pile of HUSS Power.", TextWrapped = true, Parent = holder })
	local rows = {}
	for index = 1, Config.QUESTS_PER_DAY do
		local face, card = Kit.item({ Name = "Drill" .. index, Size = UDim2.new(1, -8, 0, 100), LayoutOrder = index, Parent = holder })
		Kit.tile({ Size = 76, Position = UDim2.fromOffset(12, 10), Color = "red", Icon = "whistle", ZIndex = 3, Parent = face })
		local title = Kit.text({ Position = UDim2.fromOffset(102, 10), Size = UDim2.new(1, -300, 0, 26), Font = Theme.fontDisplay, TextSize = 21, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = face })
		local meter = Kit.meter({ Position = UDim2.fromOffset(102, 40), Size = UDim2.new(1, -300, 0, 24), Color = "green", TextSize = 13, ZIndex = 3, Parent = face })
		local reward = Kit.text({ Position = UDim2.fromOffset(102, 68), Size = UDim2.new(1, -300, 0, 18), Font = Theme.fontUI, TextSize = 15, TextColor3 = Theme.good, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = face })
		local button = Kit.chunky({
			Name = "ClaimDrill_" .. index,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(170, 60),
			Color = "green",
			Icon = "check",
			IconSize = 34,
			Text = "CLAIM",
			TextSize = 20,
			ZIndex = 4,
			Parent = face,
		}, function()
			if Panels.action("claimQuest", index) then
				Audio.play("shimmer")
			end
		end)
		rows[index] = { frame = card, title = title, meter = meter, reward = reward, button = button }
	end
	local function refresh()
		local quests = (State.get("quests") or {}).list or {}
		for index, entry in rows do
			local quest = quests[index]
			entry.frame.Visible = quest ~= nil
			if quest then
				entry.title.Text = string.upper(string.format(quest.text, quest.goal))
				local ratio = math.clamp(quest.progress / quest.goal, 0, 1)
				entry.meter.set(ratio, string.format("%s / %s", Format.number(quest.progress), Format.number(quest.goal)))
				entry.reward.Text = "Reward  +" .. Format.number(scaled(quest.reward)) .. " HUSS Power"
				if quest.claimed then
					Kit.setItemTone(entry.frame, "owned")
					Kit.setChunky(entry.button, { Text = "DONE", Icon = "check", Color = "grey", Enabled = true })
					entry.button.Active = false
				else
					Kit.setItemTone(entry.frame, ratio >= 1 and "equipped" or "cream")
					Kit.setChunky(entry.button, { Text = ratio >= 1 and "CLAIM" or "KEEP GOING", Icon = ratio >= 1 and "rewards" or "whistle", Color = "green", Enabled = ratio >= 1 })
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
	Kit.label({ Size = UDim2.new(1, 0, 0, 36), Font = Theme.fontDisplay, TextSize = 30, TextColor3 = C.pink, Text = "PLAYTIME GIFTS", Parent = holder })
	local row = Kit.frame({ Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 0, 180), Parent = holder })
	Kit.list(row, Enum.FillDirection.Horizontal, 12, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local tiles = {}
	for index, gift in Config.PlaytimeGifts do
		local face, card = Kit.item({ Name = "Gift" .. index, Size = UDim2.fromOffset(130, 170), Radius = 18, LayoutOrder = index, Parent = row })
		local icon = Kit.icon("rewards", { Size = 70, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), ZIndex = 3, Parent = face })
		local amount = Kit.text({ Position = UDim2.fromOffset(2, 80), Size = UDim2.new(1, -4, 0, 40), Font = Theme.fontUI, TextSize = 15, TextColor3 = Theme.good, TextWrapped = true, ZIndex = 3, Parent = face })
		local status = Kit.text({ Position = UDim2.fromOffset(0, 122), Size = UDim2.new(1, 0, 0, 32), Font = Theme.fontDisplay, TextSize = 22, TextColor3 = INK, ZIndex = 3, Parent = face })
		tiles[index] = { card = card, icon = icon, amount = amount, status = status, gift = gift }
	end
	local button = Kit.chunky({
		Name = "ClaimGift",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 246),
		Size = UDim2.fromOffset(340, 80),
		Color = "green",
		Font = Theme.fontDisplay,
		Icon = "rewards",
		IconSize = 58,
		Text = "OPEN GIFT",
		TextSize = 34,
		Radius = 22,
		Lip = 8,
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
				Kit.setItemTone(entry.card, "owned")
				Icons.apply(entry.icon, "check")
			elseif index == claimed + 1 and seconds >= need then
				entry.status.Text = "READY!"
				Kit.setItemTone(entry.card, "equipped")
				Icons.apply(entry.icon, "rewards")
			else
				entry.status.Text = Format.duration(math.max(0, need - seconds))
				Kit.setItemTone(entry.card, "cream")
				Icons.apply(entry.icon, "rewards")
			end
		end
		local nextGift = Config.PlaytimeGifts[claimed + 1]
		local ready = nextGift ~= nil and seconds >= nextGift.minutes * 60
		Kit.setChunky(button, { Text = nextGift and (ready and "OPEN GIFT" or "KEEP PLAYING") or "ALL OPENED", Enabled = ready, Color = "green" })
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
-- Redeeming: the server checks the code and answers (CODE REDEEMED, or why not, as a toast).
local function redeem(box: TextBox)
	if box.Text ~= "" and Panels.action("redeemCode", box.Text) then
		box.Text = ""
		Audio.play("shimmer")
	end
end

local function buildCodes(parent)
	local holder = Kit.frame({ Size = UDim2.fromScale(1, 1), Parent = parent })
	Kit.icon("key", { Size = 96, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Parent = holder })
	Kit.label({ Position = UDim2.fromOffset(0, 100), Size = UDim2.new(1, 0, 0, 36), Font = Theme.fontDisplay, TextSize = 30, TextColor3 = C.energy, Text = "GOT A CODE?", Parent = holder })
	local box = Kit.make("TextBox", {
		Name = "CodeBox",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 146),
		Size = UDim2.fromOffset(440, 64),
		BackgroundColor3 = Color3.fromRGB(255, 250, 238),
		BorderSizePixel = 0,
		Font = Theme.fontUI,
		PlaceholderText = "ENTER CODE",
		PlaceholderColor3 = Color3.fromRGB(170, 160, 190),
		Text = "",
		TextColor3 = INK,
		TextSize = 28,
		ClearTextOnFocus = false,
		Parent = holder,
	})
	Kit.corner(box, 18)
	Kit.stroke(box, INK, Theme.stroke)
	Kit.chunky({
		Name = "RedeemCode",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 226),
		Size = UDim2.fromOffset(280, 72),
		Color = "green",
		Font = Theme.fontDisplay,
		Icon = "check",
		IconSize = 44,
		Text = "REDEEM",
		TextSize = 32,
		Radius = 20,
		Lip = 7,
		Parent = holder,
	}, function()
		redeem(box)
	end)
	Kit.label({ Position = UDim2.fromOffset(0, 312), Size = UDim2.new(1, 0, 0, 40), Font = Theme.fontBody, TextSize = 14, TextColor3 = Color3.fromRGB(220, 232, 255), Text = "Codes are posted with game updates by " .. Config.STUDIO_NAME .. ".", TextWrapped = true, Parent = holder })
end

-- The same redemption on a SETTINGS card (the Glaze look: CODES is a section of Settings, not a
-- button of its own): the field and REDEEM beside the card's badge, and under them the answer, in
-- place. A banner would be drawn under the open window, so the card says it itself (the lead,
-- 2026-11-25): what the code gave (the server's CODE REDEEMED notice, which the client already
-- receives), "already used", or "not a code". The banner and the server are unchanged.
local CODE_CARD = { height = 150, row = 60, answer = 110, answerHeight = 32 }
local CODE_ANSWERS = {
	ok = { title = "CODE REDEEMED", icon = "check", fill = Color3.fromRGB(226, 255, 214), ink = Color3.fromRGB(19, 110, 30) },
	used = { title = "ALREADY USED", icon = "timer", fill = Color3.fromRGB(255, 242, 196), ink = Color3.fromRGB(122, 78, 0) },
	bad = { title = "NOT A CODE", icon = "close", fill = Color3.fromRGB(255, 220, 226), ink = Color3.fromRGB(170, 18, 40) },
}
local USED_MESSAGE = "You already used that code."
local lastCodeNotice = { text = nil, clock = -math.huge } -- the latest CODE REDEEMED notice's line
local onCodeNotice = nil -- the open card's function(text), while it waits for that line

local codeBusy = nil -- the token of a redemption out to the server (module-level: a card built again
-- while one is out, after a close and reopen, must not send a second)
local function buildCodeCard(face)
	local answer = Kit.frame({ Name = "Answer", Position = UDim2.fromOffset(110, CODE_CARD.answer), Size = UDim2.new(1, -122, 0, CODE_CARD.answerHeight), BackgroundColor3 = CODE_ANSWERS.ok.fill, BackgroundTransparency = 1, ZIndex = 4, Parent = face })
	Kit.corner(answer, 10)
	local answerStroke = Kit.stroke(answer, INK, 2)
	answerStroke.Enabled = false
	local answerIcon = Kit.icon("check", { Name = "Glyph", Size = 26, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), ZIndex = 5, Parent = answer })
	answerIcon.Visible = false
	local answerText = Kit.text({ Name = "Text", Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -44, 1, 0), Font = Theme.fontBody, Text = "Codes are posted with game updates by " .. Config.STUDIO_NAME .. ".", TextSize = 13, TextColor3 = Theme.textSoft, RichText = true, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5, Parent = answer })
	local function show(kind: string, line: string?)
		local spec = CODE_ANSWERS[kind]
		answer.BackgroundColor3 = spec.fill
		answer.BackgroundTransparency = 0
		answerStroke.Enabled = true
		answerIcon.Visible = true
		Icons.apply(answerIcon, spec.icon)
		answerText.TextColor3 = spec.ink
		answerText.Text = string.format('<font face="GothamBlack">%s</font>  %s', spec.title, line or "")
	end

	local row = Kit.frame({ Name = "Code", Position = UDim2.fromOffset(110, CODE_CARD.row), Size = UDim2.new(1, -122, 0, 46), ZIndex = 4, Parent = face })
	local box = Kit.make("TextBox", {
		Name = "CodeBox",
		Size = UDim2.new(1, -122, 1, -6),
		BackgroundColor3 = Color3.fromRGB(255, 250, 238),
		BorderSizePixel = 0,
		Font = Theme.fontUI,
		PlaceholderText = "ENTER CODE",
		PlaceholderColor3 = Color3.fromRGB(170, 160, 190),
		Text = "",
		TextColor3 = INK,
		TextSize = 20,
		TextScaled = false,
		ClearTextOnFocus = false,
		ZIndex = 5,
		Parent = row,
	})
	Kit.corner(box, 12)
	Kit.stroke(box, INK, Theme.strokeSmall)
	Kit.chunky({
		Name = "RedeemCode",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 112, 1, 0),
		Color = "green",
		Font = Theme.fontDisplay,
		Text = "REDEEM",
		TextSize = 20,
		Radius = 14,
		ZIndex = 5,
		Parent = row,
	}, function()
		-- One request at a time: a second tap while the first is out would be answered "already used"
		-- and overwrite what the first one gave.
		if box.Text == "" or codeBusy then
			return
		end
		local token = {}
		codeBusy = token
		local asked = os.clock()
		local ok, message = Panels.request("redeemCode", box.Text)
		if codeBusy == token then
			codeBusy = nil
		end
		if not answer.Parent then
			return -- the card was closed meanwhile
		end
		if not ok then
			-- The server's own words, under the title that says which answer it is.
			show(message == USED_MESSAGE and "used" or "bad", message)
			return
		end
		box.Text = ""
		Audio.play("shimmer")
		-- What it gave arrives as the server's CODE REDEEMED notice, just before or just after this.
		if lastCodeNotice.clock >= asked - 0.5 then
			show("ok", lastCodeNotice.text)
		else
			show("ok", nil)
			local waiting
			waiting = function(text)
				if answer.Parent then
					show("ok", text)
				end
			end
			onCodeNotice = waiting
			task.delay(5, function()
				-- Only this redemption's: a later one may be waiting by now.
				if onCodeNotice == waiting then
					onCodeNotice = nil
				end
			end)
		end
	end)
end

-- Redeeming from the Glaze SETTINGS window: the existing action through the one request at a time
-- (Windows.request), and the answer as the codes card gives it: show(kind, line), kind "ok" | "used" |
-- "bad"; for "ok" the line is what the code gave (the server's CODE REDEEMED notice, which may arrive
-- just after the answer: show is then called again with it). Returns false when a request was out.
function Rewards.redeem(code: string, show: (string, string?) -> ())
	if code == "" then
		return false
	end
	local Windows = require(script.Parent.Windows)
	if Windows.busy() then
		return false
	end
	local asked = os.clock()
	local ok, message = Windows.request("redeemCode", { code }, function()
		return true
	end)
	if not ok then
		-- (Panels.request already played the refusal's ding.)
		if message then
			show(message == Panels.UNREACHABLE and "offline" or (message == USED_MESSAGE and "used" or "bad"), message)
		end
		return true
	end
	Audio.play("shimmer")
	if lastCodeNotice.clock >= asked - 0.5 then
		show("ok", lastCodeNotice.text)
	else
		show("ok", nil)
		local waiting
		waiting = function(text)
			show("ok", text)
		end
		onCodeNotice = waiting
		task.delay(5, function()
			if onCodeNotice == waiting then
				onCodeNotice = nil
			end
		end)
	end
	return true
end
Rewards.giftSeconds = function()
	return giftSeconds()
end
Rewards.today = today
Rewards.scaled = scaled
Rewards.dailyClaimable = dailyClaimable

-- STORE ----------------------------------------------------------------------------------------------
local function buildStore(parent, refreshers)
	local list = Kit.make("ScrollingFrame", {
		Name = "Store",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 10,
		ScrollBarImageColor3 = Color3.fromRGB(190, 220, 255),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = parent,
	})
	Kit.list(list, Enum.FillDirection.Vertical, 12)
	Kit.padding(list, 4, 4, 18, 10)
	local passRows = {}
	local order = 0
	local function section(text: string)
		order += 1
		Kit.label({ Size = UDim2.new(1, 0, 0, 32), LayoutOrder = order, Font = Theme.fontDisplay, TextSize = 26, TextColor3 = C.power, TextXAlignment = Enum.TextXAlignment.Left, Text = text, Parent = list })
	end
	local function item(entry, isPass: boolean)
		order += 1
		local face, card = Kit.item({ Name = "Store_" .. entry.key, Size = UDim2.new(1, 0, 0, 96), Tone = isPass and "equipped" or "cream", LayoutOrder = order, Parent = list })
		Kit.tile({ Size = 74, Position = UDim2.fromOffset(12, 10), Color = isPass and "gold" or "cyan", Icon = entry.icon, ZIndex = 3, Parent = face })
		Kit.text({ Position = UDim2.fromOffset(100, 12), Size = UDim2.new(1, -290, 0, 26), Font = Theme.fontDisplay, Text = string.upper(entry.name), TextSize = 21, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = face })
		Kit.text({ Position = UDim2.fromOffset(100, 40), Size = UDim2.new(1, -290, 0, 34), Font = Theme.fontBody, Text = entry.desc, TextSize = 13, TextColor3 = Theme.textSoft, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3, Parent = face })
		-- (Store: the price Roblox reports when it is known, and a real sale's offer: Config.Sale.)
		local Store = require(script.Parent.Store)
		-- (Store.idOf: the item's id, or the UI lab's stand-in for it, so the lab's sale shows here as well.)
		local id = Store.idOf(entry)
		local available = id > 0
		local offer = available and Store.offer(entry, isPass) or nil
		local priceLine = available and ("R$ " .. tostring(Store.price(entry, isPass))) or "SOON"
		if offer then
			priceLine = string.format('<font size="15" color="#DFF7C8"><s>R$ %d</s></font>  R$ %d', offer.regular, offer.price)
			-- The percentage off, on a red pill on the card's corner.
			local flag = Kit.pill({ Name = "Off", Text = string.format("-%d%%", offer.percent), Color = "red", TextSize = 14, Height = 22, ZIndex = 6, Parent = face })
			flag.AnchorPoint = Vector2.new(1, 0)
			flag.Position = UDim2.new(1, 4, 0, -6)
		end
		local button = Kit.chunky({
			Name = "Store_" .. entry.key,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, -2),
			Size = UDim2.fromOffset(offer and 200 or 170, 58),
			Color = "green",
			Text = priceLine,
			RichText = true,
			TextSize = available and 22 or 18,
			ZIndex = 4,
			Parent = face,
		}, function()
			if not available then
				Hud.toast("This will be available when the game launches.", "info")
				return
			end
			if Store.testIds[entry.key] then
				-- The UI lab's stand-in id: nothing to buy, and no prompt.
				print(string.format("[Lab] store: %s (stand-in id %d) pressed: the Robux prompt would open here", entry.key, id))
				return
			end
			if isPass then
				if (State.get("passes") or {})[entry.key] then
					return
				end
				MarketplaceService:PromptGamePassPurchase(localPlayer, id)
			else
				MarketplaceService:PromptProductPurchase(localPlayer, id)
			end
		end)
		if not available then
			Kit.setChunky(button, { Color = "grey" })
		end
		if isPass then
			table.insert(passRows, { entry = entry, button = button, available = available })
		end
	end
	-- A sale that is truly on (Store.sale): its name and the time left, over everything.
	do
		local Store = require(script.Parent.Store)
		local Sale = require(ReplicatedStorage.Shared.Sale)
		local sale = Store.sale()
		if sale then
			order += 1
			local line = Kit.label({ Name = "Sale", Size = UDim2.new(1, 0, 0, 32), LayoutOrder = order, Font = Theme.fontDisplay, TextSize = 26, TextColor3 = Color3.fromRGB(255, 120, 190), TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = list })
			local function say()
				if line.Parent then
					line.Text = string.format("%s  ·  UP TO %d%% OFF  ·  ENDS IN %s", sale.name, sale.best, string.upper(Sale.leftText(math.max(0, sale.ends - workspace:GetServerTimeNow()))))
				end
			end
			table.insert(refreshers, say)
			say()
		end
	end
	section("GAME PASSES  ·  FOREVER")
	for _, pass in Config.Passes do
		item(pass, true)
	end
	section("BOOSTS  ·  ONE-TIME")
	for _, product in Config.Products do
		item(product, false)
	end
	local function refresh()
		local passes = State.get("passes") or {}
		for _, row in passRows do
			if passes[row.entry.key] then
				Kit.setChunky(row.button, { Text = "OWNED", Color = "blue" })
			end
		end
	end
	table.insert(refreshers, refresh)
	refresh()
end

function Rewards.init()
	-- GIFTS, DRILLS, DAILY (Andrew, 2026-11-25: the quick reason to come in first, the long-term return
	-- reason last; a hypothesis about what brings players back, not a measured one; no reward changes).
	Panels.registerRewardsTab("gifts", "🎁 GIFTS", 1, buildGifts)
	Panels.registerRewardsTab("drills", "🎯 DRILLS", 2, buildDrills)
	Panels.registerRewardsTab("daily", "📅 DAILY", 3, buildDaily)
	Panels.registerRewardsTab("store", "💎 STORE", 4, buildStore)
	-- CODES: a tab of its own in the classic look; in the Glaze look a card in SETTINGS.
	Panels.registerRewardsTab("codes", "⌨️ CODES", 5, buildCodes, { classic = true })
	Panels.registerSettingsSection({ name = "codes", title = "GOT A CODE?", sub = "Type it in exactly. Big or small letters both work.", height = CODE_CARD.height, icon = "key", color = "cyan", looks = { glaze = true }, build = buildCodeCard })

	State.changed("gifts"):Connect(function()
		giftsSyncClock = os.clock()
	end)

	-- The server's CODE REDEEMED notice (the banner is Notifications'): its line is what the codes
	-- card says a code gave.
	Net.event("Notify").OnClientEvent:Connect(function(kind, payload)
		if kind == "reward" and type(payload) == "table" and payload.title == "CODE REDEEMED" then
			lastCodeNotice.text = payload.text
			lastCodeNotice.clock = os.clock()
			if onCodeNotice then
				onCodeNotice(payload.text)
				onCodeNotice = nil
			end
		end
	end)

	-- The note on the Glaze REWARDS button, from what the client already knows: something to claim,
	-- else the next playtime gift's countdown, else the streak, else nothing. Not during the tutorial
	-- (the menu dot waits for it too).
	-- Returns the note for a wide REWARDS button, the same in a word or a time for a one-cell button's hanging
	-- tab (what players get since 2026-11-30), and that tab's colour. Something to claim is CLAIM! whatever and
	-- however much it is (Andrew, 2026-11-30: "CLAIM! instead of 7 TO CLAIM!"): the count is on the bubble. The
	-- wide note still names a single kind (GIFT READY!); the streak has no short form.
	local function note(): (string?, string?, string?)
		if not require(script.Parent.Reveal).menuShown() then -- arrives with the menu (the tutorial's Reveal)
			return nil, nil, nil
		end
		local now = claims()
		local kinds = (now.gifts > 0 and 1 or 0) + (now.drills > 0 and 1 or 0) + now.daily
		if kinds > 1 then
			return "CLAIM!", "CLAIM!", "gold"
		elseif now.gifts > 0 then
			return now.gifts > 1 and string.format("%d GIFTS READY!", now.gifts) or "GIFT READY!", "CLAIM!", "gold"
		elseif now.daily > 0 then
			return "DAILY READY!", "CLAIM!", "gold"
		elseif now.drills > 0 then
			return now.drills > 1 and string.format("%d DRILLS DONE!", now.drills) or "DRILL DONE!", "CLAIM!", "gold"
		end
		local gifts = State.get("gifts") or {}
		local gift = Config.PlaytimeGifts[(gifts.claimed or 0) + 1]
		if gift then
			local left = Format.duration(math.max(0, math.ceil(gift.minutes * 60 - giftSeconds())))
			return "GIFT IN " .. left, left, "navy"
		end
		local streak = (State.get("daily") or {}).streak or 0
		if streak > 0 then
			return string.format("DAY %d STREAK", streak), nil, nil
		end
		return nil, nil, nil
	end

	-- The claims (Rewards.claims): the REWARDS button's bubble counts them all (a claim's bubble, which
	-- pings), the window's tabs each show their own; both follow claimsChanged. Checked when the state
	-- changes and once a second (a gift's time, a new day); the signal fires only when a count changes.
	local shownClaims = ""
	local function refreshDot()
		local tutorialDone = require(script.Parent.Reveal).menuShown() -- (the tutorial's Reveal)
		local now = claims()
		Hud.setMenuDot("more", tutorialDone and now.total > 0, tostring(now.total), "claim")
		Hud.setMenuNote("more", note())
		local key = string.format("%d:%d:%d:%s", now.gifts, now.drills, now.daily, tostring(tutorialDone))
		if key ~= shownClaims then
			shownClaims = key
			Rewards.claimsChanged:Fire(now)
		end
	end
	Rewards.refreshClaims = refreshDot
	for _, key in { "daily", "quests", "gifts", "tutorial" } do
		State.changed(key):Connect(refreshDot)
	end
	task.spawn(function()
		while true do
			-- Every second: the note's countdown, and a gift's time or a new day reached.
			task.wait(1)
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
