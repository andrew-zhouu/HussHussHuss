-- Modal panels: UPGRADES, BALLS, MOVES, LOCK IN and REWARDS. One window (Kit.window), its title,
-- colour and icon changing with the panel, content swapped per panel. Things to buy are cards in
-- a grid (Kit.item), each with an illustrated badge and a chunky price button. Other modules can
-- add whole panels with Panels.register (VENUES does) and tabs to the REWARDS panel with
-- Panels.registerRewardsTab.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Net = require(ReplicatedStorage.Shared.Net)
local Signal = require(ReplicatedStorage.Shared.Signal)
local TrainingZones = require(ReplicatedStorage.Shared.TrainingZones)
local Audio = require(script.Parent.Parent.Audio)
local State = require(script.Parent.Parent.State)
local Hud = require(script.Parent.Hud)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Panels = {}

Panels.opened = Signal.new() -- (name)
Panels.closed = Signal.new()
Panels.current = nil

local C = Theme.colors
local INK = Theme.ink
local actionRemote = Net.func("Action")

local backdrop, frame, content
local builders = {}
local refreshers = {} -- functions to call when state changes while a panel is open
local buyAmount = 1
local rewardsTabs = {}

-- Each panel's title, icon and colour (the colour of its menu button).
local TITLES = {
	upgrades = { "UPGRADES", "upgrades", "green" },
	balls = { "BASKETBALLS", "ball", "orange" },
	moves = { "SHOW-OFF MOVES", "moves", "purple" },
	lockin = { "LOCK IN", "lockin", "red" },
	more = { "REWARDS", "rewards", "gold" },
}

-- "🗺️  VENUES" -> "VENUES" and the icon the emoji stands for.
local function splitTitle(title: string): (string, string?)
	local first, rest = string.match(title, "^([^%w%s%p]+)%s*(.*)$")
	if first and Icons.resolve(first) then
		return rest, Icons.resolve(first)
	end
	return title, nil
end

-- Adds a panel. build(content, refreshers) fills the window; functions put in `refreshers` run
-- whenever the panel should redraw. title may start with an emoji: it becomes the panel's icon.
function Panels.register(name: string, title: string, build, color: string?)
	local text, icon = splitTitle(title)
	TITLES[name] = { text, icon, color or "pink" }
	builders[name] = function()
		build(content, refreshers)
	end
end

-- Calls the server; shows the reason on failure. Returns ok.
function Panels.action(name: string, ...): boolean
	local ok, success, message = pcall(function(...)
		return actionRemote:InvokeServer(name, ...)
	end, ...)
	if not ok then
		Hud.toast("Couldn't reach the server. Try again.", "warn")
		return false
	end
	if not success then
		if message then
			Hud.toast(message, "warn")
		end
		Audio.play("ding", { pitch = 0.6, volume = 0.6 })
		return false
	end
	return true
end

local function clearContent()
	table.clear(refreshers)
	for _, child in content:GetChildren() do
		child:Destroy()
	end
end

-- A scrolling area for a panel's cards, laid out as a list (cell nil) or a grid of `columns`.
local function scroller(parent, columns: number?, cellHeight: number?)
	local list = Kit.make("ScrollingFrame", {
		Name = "List",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 10,
		ScrollBarImageColor3 = Color3.fromRGB(190, 220, 255),
		ScrollBarImageTransparency = 0.15,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = parent or content,
	})
	if columns then
		local grid = Instance.new("UIGridLayout")
		grid.CellSize = UDim2.new(1 / columns, -12, 0, cellHeight or 156)
		grid.CellPadding = UDim2.fromOffset(12, 14)
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.HorizontalAlignment = Enum.HorizontalAlignment.Left
		grid.Parent = list
	else
		Kit.list(list, Enum.FillDirection.Vertical, 12)
	end
	Kit.padding(list, 4, 6, 18, 12)
	return list
end

-- An item card: a badge (an icon on a coloured tile) on the left, a title, a line of description,
-- a detail line (green: what it does), and a chunky button. Returns the parts.
-- layout "wide": badge left, button along the bottom (two to a row). "tall": badge on top,
-- everything centred (three or four to a row).
local function itemCard(parent, order: number, layout: string?, badgeColor, icon: string?)
	local face, holder = Kit.item({ Name = "Card", Size = UDim2.fromScale(1, 1), LayoutOrder = order, Parent = parent })
	local tall = layout == "tall"
	local badge = Kit.tile({ Name = "Badge", Size = tall and 92 or 84, Color = badgeColor or "blue", Icon = icon or "", ZIndex = 3, Parent = face })
	local title = Kit.text({ Name = "Title", Font = Theme.fontDisplay, TextSize = tall and 21 or 23, TextColor3 = INK, TextXAlignment = tall and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, RichText = true, ZIndex = 3, Parent = face })
	local subtitle = Kit.text({ Name = "Subtitle", Font = Theme.fontBody, TextSize = 13, TextColor3 = Theme.textSoft, TextWrapped = true, TextXAlignment = tall and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3, Parent = face })
	local detail = Kit.text({ Name = "Detail", Font = Theme.fontUI, TextSize = 16, TextColor3 = Theme.good, RichText = true, TextXAlignment = tall and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left, ZIndex = 3, Parent = face })
	if tall then
		badge.AnchorPoint = Vector2.new(0.5, 0)
		badge.Position = UDim2.new(0.5, 0, 0, 10)
		title.Position = UDim2.fromOffset(8, 106)
		title.Size = UDim2.new(1, -16, 0, 24)
		subtitle.Position = UDim2.fromOffset(10, 130)
		subtitle.Size = UDim2.new(1, -20, 0, 30)
		detail.Position = UDim2.fromOffset(8, 162)
		detail.Size = UDim2.new(1, -16, 0, 20)
	else
		badge.Position = UDim2.fromOffset(12, 12)
		title.Position = UDim2.fromOffset(110, 12)
		title.Size = UDim2.new(1, -122, 0, 26)
		subtitle.Position = UDim2.fromOffset(110, 38)
		subtitle.Size = UDim2.new(1, -122, 0, 30)
		detail.Position = UDim2.fromOffset(110, 68)
		detail.Size = UDim2.new(1, -122, 0, 20)
	end
	return face, holder, badge, title, subtitle, detail
end

-- The card's button, along its bottom.
local function cardButton(face, name: string, layout: string?, onClick)
	local tall = layout == "tall"
	return Kit.chunky({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, tall and 0 or 49, 1, -10),
		Size = tall and UDim2.new(1, -20, 0, 50) or UDim2.new(1, -122, 0, 50),
		Color = "green",
		Icon = "power",
		IconSize = 32,
		Text = "",
		TextSize = 21,
		Radius = 15,
		ZIndex = 4,
		Parent = face,
	}, onClick)
end

-- A level tag under a card's badge ("Lv 40").
local function levelTag(face)
	local tag = Kit.pill({ Name = "Level", Text = "", Color = "navy", TextSize = 14, Height = 22, ZIndex = 5, Parent = face })
	tag.AnchorPoint = Vector2.new(0.5, 0.5)
	tag.Position = UDim2.fromOffset(54, 96)
	return tag
end

-- UPGRADES -------------------------------------------------------------------------------------------
local function upgradeDetail(id: string, level: number, derived): string
	local now = Formulas.upgradeEffect(id, level)
	local after = Formulas.upgradeEffect(id, level + 1)
	local function span(a: string, b: string): string
		return string.format('%s  <font color="#0B6B1E">»  %s</font>', a, b)
	end
	if id == "lungs" then
		local ratio = derived.energyPerHuss / Formulas.lungs(level)
		return span("+" .. Format.number(now * ratio), "+" .. Format.number(after * ratio)) .. " per HUSS"
	elseif id == "capacity" then
		local ratio = derived.capacity / Formulas.capacity(level)
		return span(Format.number(now * ratio), Format.number(after * ratio)) .. " max energy"
	elseif id == "auto" then
		return span(Format.number(now) .. "/s", Format.number(after) .. "/s")
	elseif id == "presence" then
		return span("+" .. Format.percent(now), "+" .. Format.percent(after)) .. " per partygoer"
	elseif id == "showmanship" then
		return span(Format.mult(now), Format.mult(after)) .. " power"
	else
		-- Shown for the best training zone you have: that is where it pays most.
		local zone = TrainingZones.best(State.data)
		return span(Format.mult(Formulas.trainingMult(zone.energyMult, level)), Format.mult(Formulas.trainingMult(zone.energyMult, level + 1)))
			.. " in the " .. string.lower(zone.name)
	end
end

-- How many levels `amount` (1, 10 or "max") actually buys and what it costs.
local function upgradeQuote(id: string, level: number, max: number, power: number)
	local want = buyAmount == "max" and 200 or buyAmount
	local total, count = 0, 0
	while count < want and level + count < max do
		local cost = Formulas.upgradeCost(id, level + count)
		if count >= 1 and total + cost > power then
			break -- the server buys as many as you can afford, so quote exactly that
		end
		total += cost
		count += 1
	end
	return total, count
end

-- What you have to spend, top left of a shop panel.
local function wallet(parent)
	local chip, label = Kit.chip({ Name = "Wallet", Icon = "power", Text = Format.number(State.get("power") or 0), Note = "HUSS POWER", Color = "navy", TextSize = 20, Height = 36, ZIndex = 3, Parent = parent })
	chip.AnchorPoint = Vector2.new(0, 0.5)
	chip.Position = UDim2.new(0, 14, 0.5, 0)
	table.insert(refreshers, function()
		label.Text = Format.number(State.get("power") or 0)
	end)
	return chip
end

local UPGRADE_LOOK = {
	lungs = { "lungs", "pink" },
	capacity = { "battery", "blue" },
	auto = { "auto", "purple" },
	presence = { "aura", "gold" },
	showmanship = { "mic", "orange" },
	focus = { "focus", "red" },
}

builders.upgrades = function()
	local header = Kit.frame({ Name = "Header", Size = UDim2.new(1, 0, 0, 44), Parent = content })
	wallet(header)
	local amountButtons = {}
	local function refreshAmounts()
		for value, button in amountButtons do
			Kit.setChunky(button, { Color = (value == buyAmount) and "orange" or "navy" })
		end
	end
	local list
	local rows = {}
	local function refresh()
		local derived = State.derived()
		if not derived then
			return
		end
		local power = State.get("power")
		local upgrades = State.get("upgrades")
		for _, entry in rows do
			local upgrade = entry.upgrade
			local level = upgrades[upgrade.id] or 0
			entry.title.Text = string.upper(upgrade.name)
			entry.level.Label.Text = "Lv " .. level
			if level >= upgrade.max then
				entry.detail.Text = "MAXED OUT"
				Kit.setChunky(entry.button, { Text = "MAXED", Icon = "star", Color = "gold", Enabled = true })
				entry.button.Active = false
			else
				entry.detail.Text = upgradeDetail(upgrade.id, level, derived)
				local cost, count = upgradeQuote(upgrade.id, level, upgrade.max, power)
				local affordable = power >= cost
				Kit.setChunky(entry.button, { Text = string.format("%s%s", count > 1 and ("+" .. count .. "  ") or "", Format.number(cost)), Icon = "power", Color = "green", Enabled = affordable })
			end
		end
	end
	for index, value in { 1, 10, "max" } do
		local button = Kit.chunky({
			Name = "Amount_" .. tostring(value),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -20 - (3 - index) * 80, 0.5, 0),
			Size = UDim2.fromOffset(72, 40),
			Color = "navy",
			Text = value == "max" and "MAX" or ("x" .. value),
			TextSize = 18,
			Radius = 12,
			Lip = 5,
			StrokeThickness = 3,
			Parent = header,
		}, function()
			buyAmount = value
			refreshAmounts()
			refresh()
		end)
		amountButtons[value] = button
	end
	refreshAmounts()

	local holder = Kit.frame({ Name = "Holder", Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -54), Parent = content })
	list = scroller(holder, 2, 160)

	for index, upgrade in Config.Upgrades do
		local look = UPGRADE_LOOK[upgrade.id] or { upgrade.icon, "blue" }
		local face, card, _, title, subtitle, detail = itemCard(list, index, "wide", look[2], look[1])
		subtitle.Text = upgrade.desc
		local entry = { upgrade = upgrade, title = title, detail = detail, frame = card, level = levelTag(face) }
		entry.button = cardButton(face, "Buy_" .. upgrade.id, "wide", function()
			local amount = buyAmount == "max" and 200 or buyAmount
			if Panels.action("buyUpgrade", upgrade.id, amount) then
				Audio.play("buy")
				Audio.play("chime", { pitch = 1 + math.random() * 0.15 })
				Kit.pop(card, 0.04, 0.22)
			end
		end)
		table.insert(rows, entry)
	end
	table.insert(refreshers, refresh)
	refresh()
end

-- BALLS ----------------------------------------------------------------------------------------------
local BALL_SWATCH = {
	Color3.fromRGB(176, 92, 44), Color3.fromRGB(236, 122, 40), Color3.fromRGB(198, 104, 56), Color3.fromRGB(205, 210, 222),
	Color3.fromRGB(255, 200, 60), Color3.fromRGB(255, 96, 24), Color3.fromRGB(150, 228, 255), Color3.fromRGB(205, 90, 255),
	Color3.fromRGB(90, 60, 190), Color3.fromRGB(30, 26, 40), Color3.fromRGB(255, 232, 130), Color3.fromRGB(255, 255, 255),
}

builders.balls = function()
	local header = Kit.frame({ Name = "Header", Size = UDim2.new(1, 0, 0, 44), Parent = content })
	wallet(header)
	Kit.label({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -20, 0.5, 0), Size = UDim2.fromOffset(380, 30), Font = Theme.fontBody, Text = "Every ball multiplies every HUSS. Your best one is always in your hands.", TextSize = 13, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Right, Parent = header })
	local holder = Kit.frame({ Name = "Holder", Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -54), Parent = content })
	local list = scroller(holder, 3, 256)
	local rows = {}
	for index, ball in Config.Balls do
		local face, card, badge, title, subtitle, detail = itemCard(list, index, "tall", "navy", "ballwhite")
		badge.Glyph.ImageColor3 = BALL_SWATCH[index] or Color3.new(1, 1, 1)
		title.Text = string.upper(ball.name)
		subtitle.Text = ball.desc
		detail.Text = Format.mult(ball.mult) .. " HUSS"
		local entry = { ball = ball, frame = card, title = title, subtitle = subtitle }
		entry.button = cardButton(face, "BuyBall_" .. index, "tall", function()
			if Panels.action("buyBall") then
				Audio.play("shimmer")
				Kit.pop(card, 0.05, 0.25)
			end
		end)
		table.insert(rows, entry)
	end
	local function refresh()
		local owned = State.get("ball")
		local power = State.get("power")
		for _, entry in rows do
			local id = entry.ball.id
			if id <= owned then
				Kit.setItemTone(entry.frame, id == owned and "equipped" or "owned")
				Kit.setChunky(entry.button, { Text = id == owned and "IN HAND" or "OWNED", Icon = "check", Color = id == owned and "blue" or "grey", Enabled = true })
				entry.button.Active = false
			elseif id == owned + 1 then
				Kit.setItemTone(entry.frame, "cream")
				Kit.setChunky(entry.button, { Text = Format.number(entry.ball.cost), Icon = "power", Color = "green", Enabled = power >= entry.ball.cost })
			else
				Kit.setItemTone(entry.frame, "locked")
				Kit.setChunky(entry.button, { Text = Format.number(entry.ball.cost), Icon = "locked", Enabled = false })
			end
		end
	end
	table.insert(refreshers, refresh)
	refresh()
end

-- MOVES ----------------------------------------------------------------------------------------------
builders.moves = function()
	local header = Kit.frame({ Name = "Header", Size = UDim2.new(1, 0, 0, 44), Parent = content })
	wallet(header)
	Kit.label({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -20, 0.5, 0), Size = UDim2.fromOffset(380, 30), Font = Theme.fontBody, Text = "Bigger moves pay more and reach further into the crowd.", TextSize = 13, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Right, Parent = header })
	local holder = Kit.frame({ Name = "Holder", Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -54), Parent = content })
	local list = scroller(holder, 2, 160)
	local rows = {}
	for index, move in Config.Moves do
		local face, frame, badge, title, subtitle, detail = itemCard(list, index, "wide", "purple", "moves")
		Kit.dot({ Name = "Number", Text = tostring(index), Size = 30, Position = UDim2.new(1, -2, 1, -2), ZIndex = 6, Parent = badge })
		badge.Number.BackgroundColor3 = Color3.new(1, 1, 1)
		title.Text = string.upper(move.name)
		subtitle.Text = move.desc
		detail.Text = string.format("%s power  ·  %s crowd reach", Format.mult(move.power), Format.mult(move.wow))
		local entry = { move = move, frame = frame }
		entry.button = cardButton(face, "Move_" .. index, "wide", function()
			local max = State.get("moveMax")
			if index <= max then
				if Panels.action("equipMove", index) then
					Audio.play("ding")
				end
			elseif Panels.action("buyMove") then
				Audio.play("shimmer")
			end
		end)
		table.insert(rows, entry)
	end
	local function refresh()
		local max = State.get("moveMax")
		local equipped = State.get("move")
		local power = State.get("power")
		for _, entry in rows do
			local id = entry.move.id
			if id == equipped then
				Kit.setItemTone(entry.frame, "equipped")
				Kit.setChunky(entry.button, { Text = "EQUIPPED", Icon = "check", Color = "blue", Enabled = true })
				entry.button.Active = false
			elseif id <= max then
				Kit.setItemTone(entry.frame, "owned")
				Kit.setChunky(entry.button, { Text = "EQUIP", Icon = "moves", Color = "purple", Enabled = true })
			elseif id == max + 1 then
				Kit.setItemTone(entry.frame, "cream")
				Kit.setChunky(entry.button, { Text = Format.number(entry.move.cost), Icon = "power", Color = "green", Enabled = power >= entry.move.cost })
			else
				Kit.setItemTone(entry.frame, "locked")
				Kit.setChunky(entry.button, { Text = Format.number(entry.move.cost), Icon = "locked", Enabled = false })
			end
		end
	end
	table.insert(refreshers, refresh)
	refresh()
end

-- LOCK IN (rebirth) ----------------------------------------------------------------------------------
builders.lockin = function()
	local holder = Kit.frame({ Name = "LockIn", Size = UDim2.fromScale(1, 1), Parent = content })
	local face = Kit.item({ Name = "Card", Position = UDim2.fromOffset(6, 8), Size = UDim2.new(1, -12, 0, 250), Parent = holder })
	Kit.icon("lockin", { Size = 120, Position = UDim2.fromOffset(18, 16), ZIndex = 3, Parent = face })
	local headline = Kit.text({ Position = UDim2.fromOffset(150, 14), Size = UDim2.new(1, -170, 0, 40), Font = Theme.fontDisplay, Text = "", TextSize = 34, TextColor3 = Color3.fromRGB(200, 20, 50), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = face })
	local body = Kit.text({
		Position = UDim2.fromOffset(150, 56),
		Size = UDim2.new(1, -170, 0, 120),
		Font = Theme.fontBody,
		TextSize = 15,
		TextWrapped = true,
		RichText = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Theme.textDark,
		ZIndex = 3,
		Parent = face,
	})
	local meter = Kit.meter({ Name = "Run", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.new(1, -60, 0, 36), Color = "red", Icon = "power", IconSize = 58, TextSize = 17, ZIndex = 3, Parent = face })
	local barLabel = meter.label
	local confirm = false
	local button
	button = Kit.chunky({
		Name = "LockInButton",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 282),
		Size = UDim2.fromOffset(400, 92),
		Color = "red",
		Font = Theme.fontDisplay,
		Icon = "lockin",
		IconSize = 66,
		Text = "LOCK IN",
		TextSize = 42,
		Radius = 24,
		Lip = 8,
		StrokeThickness = 5,
		Parent = holder,
	}, function()
		if not confirm then
			confirm = true
			Kit.setChunky(button, { Text = "TAP AGAIN!" })
			task.delay(4, function()
				if confirm then
					confirm = false
					Kit.setChunky(button, { Text = "LOCK IN" })
				end
			end)
			return
		end
		confirm = false
		if Panels.action("rebirth") then
			Panels.close()
		end
	end)
	local function refresh()
		local rebirths = State.get("rebirths") or 0
		local requirement = Formulas.rebirthRequirement(rebirths)
		local run = State.get("runPower") or 0
		local nextForm = Formulas.transformation(rebirths + 1)
		headline.Text = rebirths == 0 and "READY TO REALLY LOCK IN?" or ("LOCK-IN LEVEL " .. rebirths)
		body.Text = string.format(
			"Start your training arc over and come back <font color=\"#C4122E\">permanently stronger</font>.\n"
				.. "• HUSS multiplier  <font color=\"#1B1035\">%s  »  %s</font>\n"
				.. "• Transformation: <font color=\"#D9530B\">%s</font> (you also get bigger)\n"
				.. "• Resets: HUSS Power, upgrades, basketball and moves.\n"
					.. "• <font color=\"#0B6B1E\">Keeps: your venues and training zones</font>, rank and stats.",
			Format.mult(Formulas.rebirthMult(rebirths)),
			Format.mult(Formulas.rebirthMult(rebirths + 1)),
			nextForm.name
		)
		local ratio = math.clamp(run / requirement, 0, 1)
		meter.set(ratio, string.format("%s / %s earned this run", Format.number(run), Format.number(requirement)))
		if not confirm then
			Kit.setChunky(button, { Enabled = ratio >= 1, Color = "red" })
		end
	end
	table.insert(refreshers, refresh)
	refresh()
end

-- REWARDS (tabs registered by other modules: daily, drills, store, codes) + settings ------------------
function Panels.registerRewardsTab(name: string, label: string, order: number, build)
	table.insert(rewardsTabs, { name = name, label = label, order = order, build = build })
	table.sort(rewardsTabs, function(a, b)
		return a.order < b.order
	end)
end

local currentRewardsTab

local function buildSettings(parent)
	local list = Kit.frame({ Size = UDim2.fromScale(1, 1), Parent = parent })
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.5, -10, 0, 110)
	grid.CellPadding = UDim2.fromOffset(14, 14)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list
	Kit.padding(list, 6, 6, 6, 6)
	-- Volumes, in tenths, one per sound bus (Audio.luau). The older on/off switches for music and
	-- effects still count: an "off" bus shows as OFF, and turning it up turns it back on.
	local volumes = {
		{ key = "musicVolume", switch = "music", title = "MUSIC", sub = "The party, the court, the lock-in.", color = "purple", icon = "music" },
		{ key = "effectsVolume", switch = "sfx", title = "EFFECTS", sub = "Your HUSSes, the ball, the moves.", color = "blue", icon = "speaker", preview = "ball" },
		{ key = "crowdVolume", title = "CROWD", sub = "The chant, the stomps, the roar.", color = "orange", icon = "megaphone", preview = "stomp" },
	}
	for index, spec in volumes do
		local face, _, _, title, subtitle = itemCard(list, index, "wide", spec.color, spec.icon)
		title.Text = spec.title
		subtitle.Text = spec.sub
		subtitle.Size = UDim2.new(1, -122, 0, 16) -- one line: the volume row is under it
		subtitle.TextTruncate = Enum.TextTruncate.AtEnd
		local row = Kit.frame({ Name = "Volume_" .. spec.key, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -6), Size = UDim2.new(1, -122, 0, 46), ZIndex = 4, Parent = face })
		local function level(): number
			local settings = State.get("settings") or {}
			if spec.switch and settings[spec.switch] == false then
				return 0
			end
			return math.clamp(tonumber(settings[spec.key]) or 1, 0, 1)
		end
		local function step(direction: number)
			local settings = State.get("settings") or {}
			local new = math.clamp(math.floor(level() * 10 + 0.5 + direction) / 10, 0, 1)
			if spec.switch and settings[spec.switch] == false and new > 0 then
				Panels.action("setSetting", spec.switch, true)
			end
			Panels.action("setSetting", spec.key, new)
			if spec.preview then
				-- A sample at the new level, once the bus has it.
				task.delay(0.25, Audio.cue, spec.preview)
			end
		end
		local minus = Kit.chunky({ Name = "Setting_" .. spec.key .. "_down", Size = UDim2.fromOffset(46, 46), Color = "navy", Text = "-", TextSize = 28, Radius = 14, ZIndex = 4, Parent = row }, function()
			step(-1)
		end)
		local plus = Kit.chunky({ Name = "Setting_" .. spec.key .. "_up", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(46, 46), Color = "navy", Text = "+", TextSize = 28, Radius = 14, ZIndex = 4, Parent = row }, function()
			step(1)
		end)
		local meter = Kit.meter({ Name = "Level", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.new(1, -112, 0, 30), Color = spec.color, TextSize = 15, ZIndex = 4, Parent = row })
		local function refresh()
			local value = level()
			meter.set(value, value <= 0 and "OFF" or string.format("%d%%", math.floor(value * 100 + 0.5)))
			Kit.setChunky(minus, { Enabled = value > 0 })
			Kit.setChunky(plus, { Enabled = value < 1 })
		end
		table.insert(refreshers, refresh)
		refresh()
	end
	-- Comfort. Roblox's own Reduce Motion is always followed as well (VFX.luau).
	do
		local face, _, _, title, subtitle = itemCard(list, 4, "wide", "green", "aura")
		title.Text = "REDUCE EFFECTS"
		subtitle.Text = "Fewer particles, no flashes, no shake."
		subtitle.Size = UDim2.new(1, -250, 0, 30)
		local button
		local function refresh()
			local on = (State.get("settings") or {}).reduceEffects == true
			Kit.setChunky(button, { Text = on and "ON" or "OFF", Icon = on and "check" or "close", Color = on and "green" or "grey", Enabled = true })
		end
		button = Kit.chunky({ Name = "Setting_reduceEffects", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -10), Size = UDim2.fromOffset(120, 46), Color = "grey", Icon = "close", IconSize = 28, Text = "OFF", TextSize = 20, Radius = 14, ZIndex = 4, Parent = face }, function()
			local on = (State.get("settings") or {}).reduceEffects == true
			Panels.action("setSetting", "reduceEffects", not on)
		end)
		table.insert(refreshers, refresh)
		refresh()
	end
	Kit.label({
		Size = UDim2.new(1, 0, 0, 60),
		LayoutOrder = 10,
		Font = Theme.fontBody,
		Text = Config.GAME_NAME .. "  ·  by " .. Config.STUDIO_NAME,
		TextSize = 15,
		TextColor3 = Color3.fromRGB(220, 232, 255),
		Parent = list,
	})
end

builders.more = function()
	local tabs = table.clone(rewardsTabs)
	table.insert(tabs, { name = "settings", label = "⚙️ SETTINGS", order = 99, build = buildSettings })
	local tabBar = Kit.frame({ Name = "Tabs", Size = UDim2.new(1, 0, 0, 52), Parent = content })
	Kit.list(tabBar, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local body = Kit.frame({ Name = "Body", Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 1, -62), Parent = content })
	local buttons = {}
	local function select(name: string)
		currentRewardsTab = name
		table.clear(refreshers)
		for _, child in body:GetChildren() do
			child:Destroy()
		end
		for tabName, button in buttons do
			Kit.setChunky(button, { Color = tabName == name and "orange" or "navy" })
		end
		for _, tab in tabs do
			if tab.name == name then
				tab.build(body, refreshers)
			end
		end
	end
	for index, tab in tabs do
		local text, icon = splitTitle(tab.label)
		buttons[tab.name] = Kit.chunky({
			Name = "Tab_" .. tab.name,
			Size = UDim2.new(1 / #tabs, -8, 0, 48),
			Color = "navy",
			Icon = icon,
			IconSize = 34,
			Text = text,
			TextSize = 15,
			TextScaled = true,
			Radius = 14,
			Lip = 5,
			StrokeThickness = 3,
			LayoutOrder = index,
			Parent = tabBar,
		}, function()
			select(tab.name)
		end)
	end
	local initial = tabs[1].name
	for _, tab in tabs do
		if tab.name == currentRewardsTab then
			initial = tab.name
		end
	end
	select(initial)
end

-- Window ---------------------------------------------------------------------------------------------
-- Closing is quick: the window shrinks a little as it goes. (A panel opened in the meantime wins.)
local closeToken = 0
function Panels.close()
	if not Panels.current then
		return
	end
	Panels.current = nil
	closeToken += 1
	local token = closeToken
	Kit.tween(Kit.scaleOf(frame.holder), 0.11, { Scale = 0.9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Panels.closed:Fire()
	task.delay(0.11, function()
		if token == closeToken and not Panels.current then
			backdrop.Visible = false
			clearContent()
		end
	end)
end

function Panels.open(name: string, tab: string?)
	if not builders[name] or Hud.cinematic then
		return
	end
	closeToken += 1
	if tab then
		currentRewardsTab = tab
	end
	clearContent()
	Panels.current = name
	local title = TITLES[name] or { name }
	frame.title.Text = title[1]
	Icons.apply(frame.icon, title[2] or "star")
	Kit.shade(frame.titleTab, Theme.paletteOf(title[3] or "orange"))
	backdrop.Visible = true
	builders[name]()
	Audio.play("open")
	local scale = Kit.scaleOf(frame.holder)
	scale.Scale = 0.86
	Kit.tween(scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	-- With a gamepad, the selection starts on the panel's first button (B closes it again).
	local UserInputService = game:GetService("UserInputService")
	if string.find(UserInputService:GetLastInputType().Name, "Gamepad") then
		for _, item in content:GetDescendants() do
			if item:IsA("GuiButton") and item.Selectable and item.Active and item.Visible then
				game:GetService("GuiService").SelectedObject = item
				break
			end
		end
	end
	Panels.opened:Fire(name)
end

-- A menu button: opens its panel (at a tab, for the buttons that open one of REWARDS' tabs), or
-- closes it if that is what is showing.
function Panels.toggle(name: string, tab: string?)
	if Panels.current == name and (tab == nil or tab == currentRewardsTab) then
		Panels.close()
	else
		Panels.open(name, tab)
	end
end

function Panels.refresh()
	for _, refresh in refreshers do
		refresh()
	end
end

function Panels.init()
	local elements = Hud.elements()
	backdrop = Kit.make("TextButton", {
		Name = "PanelBackdrop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.surface.dim,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 30,
		Parent = elements.root,
	})
	backdrop.Activated:Connect(Panels.close)
	game:GetService("UserInputService").InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB and Panels.current then
			Panels.close()
			game:GetService("GuiService").SelectedObject = nil
		end
	end)
	frame = Kit.window({ Name = "Window", Size = UDim2.fromOffset(800, 540), Position = UDim2.new(0.5, 0, 0.5, 24), Title = "", Icon = "star", ZIndex = 31, Parent = backdrop, OnClose = Panels.close })
	-- A button under the window so clicks inside it don't fall through to the backdrop.
	Kit.make("TextButton", { Name = "Catch", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 31, Parent = frame.holder })
	content = frame.content
	content.Position = UDim2.fromOffset(24, 52)
	content.Size = UDim2.new(1, -48, 1, -70)
	-- On a short screen (a phone) the window keeps a margin above and below.
	local function fit()
		local available = elements.root.AbsoluteSize.Y / math.max(0.01, elements.root.UIScale.Scale)
		frame.holder.Size = UDim2.fromOffset(800, math.clamp(available - 96, 380, 530))
	end
	elements.root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	Hud.onMenu = Panels.toggle

	for _, key in { "power", "upgrades", "ball", "move", "moveMax", "rebirths", "runPower", "derived", "settings", "daily", "quests", "gifts", "counters", "boosts", "passes" } do
		State.changed(key):Connect(function()
			if Panels.current then
				Panels.refresh()
			end
		end)
	end

	-- Menu dots: something affordable is waiting.
	local function refreshDots()
		local derived = State.derived()
		if not derived then
			return
		end
		local power = State.get("power")
		local upgrades = State.get("upgrades")
		-- How many upgrades you could buy right now: the bubble's count.
		local affordable = 0
		for _, upgrade in Config.Upgrades do
			local level = upgrades[upgrade.id] or 0
			if level < upgrade.max and power >= Formulas.upgradeCost(upgrade.id, level) then
				affordable += 1
			end
		end
		Hud.setMenuDot("upgrades", affordable > 0, tostring(affordable))
		local nextBall = Config.Balls[State.get("ball") + 1]
		Hud.setMenuDot("balls", nextBall ~= nil and power >= nextBall.cost)
		local nextMove = Config.Moves[State.get("moveMax") + 1]
		Hud.setMenuDot("moves", nextMove ~= nil and power >= nextMove.cost)
		Hud.setMenuDot("lockin", (State.get("runPower") or 0) >= Formulas.rebirthRequirement(State.get("rebirths") or 0))
	end
	for _, key in { "power", "upgrades", "ball", "moveMax", "rebirths", "runPower" } do
		State.changed(key):Connect(refreshDots)
	end
	State.onReady(refreshDots)
end

return Panels
