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
local LockInConfirm = require(script.Parent.LockInConfirm)
local Motion = require(script.Parent.Motion)
local Theme = require(script.Parent.Theme)

local Panels = {}

local DIM = 0.4 -- the backdrop behind an open window
-- LOCK IN asks twice, in both looks, through LockInConfirm: after the first press (and its arming moment)
-- the button waits this long for the second.
Panels.LOCKIN_CONFIRM = LockInConfirm.WINDOW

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

-- A window of its own for a panel, in some looks (the Glaze look's Foil collection for BALLS): the
-- panel opens it instead of filling the shared window. controller: looks ({ glaze = true }),
-- open(parent) (parent: the backdrop), close() -> seconds until it is gone, refresh().
-- Open, close, the dim, B and the announcement queue stay this module's.
local windows = {}
local customOpen = nil -- the controller showing now
function Panels.registerWindow(name: string, controller)
	windows[name] = controller
end

local function customFor(name: string)
	local controller = windows[name]
	if controller and (controller.looks == nil or controller.looks[Theme.look]) then
		return controller
	end
	return nil
end

-- Calls the server and returns what it said, showing nothing: (ok, the server's reason when not ok).
-- For a screen that answers in place (the Glaze look's codes card). The reason is the server's own
-- words, or the same "couldn't reach" line Panels.action gives.
Panels.UNREACHABLE = "Couldn't reach the server. Try again."
function Panels.request(name: string, ...): (boolean, string?)
	local ok, success, message = pcall(function(...)
		return actionRemote:InvokeServer(name, ...)
	end, ...)
	if not ok then
		return false, Panels.UNREACHABLE
	end
	if not success then
		Audio.play("ding", { pitch = 0.6, volume = 0.6 })
		return false, message
	end
	return true, nil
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
local function upgradeQuote(id: string, level: number, max: number, power: number, amount: (number | string)?)
	amount = amount or buyAmount
	local want = amount == "max" and 200 or amount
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

-- For the Glaze UPGRADES window: the same quote (amount: 1, 10 or "max") and each upgrade's look.
Panels.upgradeQuote = upgradeQuote
Panels.UPGRADE_LOOK = UPGRADE_LOOK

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
local BALL_SWATCH = Theme.ballSwatch -- each ball's icon tint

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
		local rebirths = State.get("rebirths") or 0
		for _, entry in rows do
			local id = entry.ball.id
			-- Behind a LOCK IN level not reached yet (its tier; ShopService refuses it): locked, saying which.
			local tier = Formulas.tierLocked(entry.ball, rebirths) and Config.tierOf(entry.ball) or nil
			if id <= owned then
				Kit.setItemTone(entry.frame, id == owned and "equipped" or "owned")
				Kit.setChunky(entry.button, { Text = id == owned and "IN HAND" or "OWNED", Icon = "check", Color = id == owned and "blue" or "grey", Enabled = true })
				entry.button.Active = false
			elseif id == owned + 1 and not tier then
				Kit.setItemTone(entry.frame, "cream")
				Kit.setChunky(entry.button, { Text = Format.number(entry.ball.cost), Icon = "power", Color = "green", Enabled = power >= entry.ball.cost })
			else
				Kit.setItemTone(entry.frame, "locked")
				Kit.setChunky(entry.button, { Text = tier and ("LOCK IN " .. tier) or Format.number(entry.ball.cost), Icon = "locked", Enabled = false })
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
		local rebirths = State.get("rebirths") or 0
		for _, entry in rows do
			local id = entry.move.id
			local tier = Formulas.tierLocked(entry.move, rebirths) and Config.tierOf(entry.move) or nil
			if id == equipped then
				Kit.setItemTone(entry.frame, "equipped")
				Kit.setChunky(entry.button, { Text = "EQUIPPED", Icon = "check", Color = "blue", Enabled = true })
				entry.button.Active = false
			elseif id <= max then
				Kit.setItemTone(entry.frame, "owned")
				Kit.setChunky(entry.button, { Text = "EQUIP", Icon = "moves", Color = "purple", Enabled = true })
			elseif id == max + 1 and not tier then
				Kit.setItemTone(entry.frame, "cream")
				Kit.setChunky(entry.button, { Text = Format.number(entry.move.cost), Icon = "power", Color = "green", Enabled = power >= entry.move.cost })
			else
				Kit.setItemTone(entry.frame, "locked")
				Kit.setChunky(entry.button, { Text = tier and ("LOCK IN " .. tier) or Format.number(entry.move.cost), Icon = "locked", Enabled = false })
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
	local button
	-- Two presses, as in the Foil window, through the same confirmation (LockInConfirm; Andrew, 2026-11-25:
	-- a fast double click here used to reset a run): the first says TAP AGAIN!, a press in the arming
	-- moment right after it does nothing, the second sends once and says LOCKING IN... until the answer.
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
		local rebirths = State.get("rebirths") or 0
		if (State.get("runPower") or 0) < Formulas.rebirthRequirement(rebirths) then
			return
		end
		local result = LockInConfirm.press(function()
			return Panels.action("rebirth"), nil
		end)
		if result == "sent" then
			Panels.close()
		end
	end)
	local function showStage(stage: string)
		if not button.Parent then
			return
		end
		if stage == "arming" or stage == "armed" then
			Kit.setChunky(button, { Text = "TAP AGAIN!", Color = "red" })
			if stage == "armed" then
				Kit.pop(button, 0.06, 0.25)
			end
		elseif stage == "sending" then
			Kit.setChunky(button, { Text = "LOCKING IN...", Color = "red" })
		else
			Kit.setChunky(button, { Text = "LOCK IN" })
		end
	end
	local stageConnection
	stageConnection = LockInConfirm.changed:Connect(function(stage)
		if not button.Parent then
			stageConnection:Disconnect()
			return
		end
		showStage(stage)
	end)
	LockInConfirm.reset()
	local function refresh()
		local rebirths = State.get("rebirths") or 0
		local requirement = Formulas.rebirthRequirement(rebirths)
		local run = State.get("runPower") or 0
		local nextForm = Formulas.transformation(rebirths + 1)
		-- It asks only what can be done: short of the requirement, the first LOCK IN is named instead (LockInWindow's).
		headline.Text = rebirths > 0 and ("LOCK-IN LEVEL " .. rebirths) or (run >= requirement and "READY TO REALLY LOCK IN?" or "YOUR FIRST LOCK IN")
		-- What resets and what stays, as ShopService's `rebirth` does it (the Foil window's lists, in words).
		body.Text = string.format(
			"Start your training arc over and come back <font color=\"#C4122E\">permanently stronger</font>.\n"
				.. "• HUSS multiplier  <font color=\"#1B1035\">%s  »  %s</font>\n"
				.. "• Transformation: <font color=\"#D9530B\">%s</font> (you also get bigger)\n"
				.. "• Resets: HUSS Power and Energy, every upgrade (Lock-In Focus too), basketball, moves, the training meter.\n"
				.. "• <font color=\"#0B6B1E\">Keeps: your title, venues, unlocked training zones</font>, stats, passes and boosts.",
			Format.mult(Formulas.rebirthMult(rebirths)),
			Format.mult(Formulas.rebirthMult(rebirths + 1)),
			nextForm.name
		)
		local ratio = math.clamp(run / requirement, 0, 1)
		meter.set(ratio, string.format("%s / %s earned this run", Format.number(run), Format.number(requirement)))
		local stage = LockInConfirm.stage()
		if stage == "idle" then
			Kit.setChunky(button, { Enabled = ratio >= 1, Color = "red" })
		elseif ratio < 1 and stage ~= "sending" then
			LockInConfirm.reset()
		end
	end
	table.insert(refreshers, refresh)
	refresh()
end

-- REWARDS (tabs registered by other modules: daily, drills, store, codes) + settings ------------------
-- looks: the looks the tab shows in ({ classic = true }), or nil for every look.
function Panels.registerRewardsTab(name: string, label: string, order: number, build, looks: { [string]: boolean }?)
	table.insert(rewardsTabs, { name = name, label = label, order = order, build = build, looks = looks })
	table.sort(rewardsTabs, function(a, b)
		return a.order < b.order
	end)
end

-- A card in the SETTINGS tab, added by another module (Rewards: the code field, in the Glaze look,
-- where CODES has no button of its own). spec: name, title, sub, icon, color, looks (as above), and
-- build(face, refreshers), which fills the card's face beside its badge and title.
local settingsSections = {}
function Panels.registerSettingsSection(spec)
	table.insert(settingsSections, spec)
end

local function inLook(looks): boolean
	return looks == nil or looks[Theme.look] == true
end

local currentRewardsTab

-- The Glaze SETTINGS body: the four cards two by two in taller cells (each card's line fits beside or
-- over its control), then full-width cards other modules add (CODES, with room for its answer), then
-- the credit line; it scrolls on a short screen. The cards themselves are the classic ones.
-- (Sized so that the four cards, CODES and the credit fit the desktop window without scrolling.)
local GLAZE_SETTINGS = { cell = 114, gap = 12 }

-- A card's one line under its title: shrinks to fit rather than being cut (never under 11).
local function fitLine(subtitle: TextLabel, size: UDim2)
	subtitle.Size = size
	subtitle.TextWrapped = false
	subtitle.TextTruncate = Enum.TextTruncate.None
	subtitle.TextScaled = true
	Kit.make("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 11, Parent = subtitle })
end

local function buildSettings(parent)
	local glaze = Theme.look == "glaze"
	local list, outer
	if glaze then
		outer = Kit.make("ScrollingFrame", {
			Name = "Settings",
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
		Kit.list(outer, Enum.FillDirection.Vertical, GLAZE_SETTINGS.gap)
		Kit.padding(outer, 6, 6, 18, 6)
		list = Kit.frame({ Name = "Cards", Size = UDim2.new(1, 0, 0, 2 * GLAZE_SETTINGS.cell + GLAZE_SETTINGS.gap), LayoutOrder = 1, Parent = outer })
	else
		list = Kit.frame({ Size = UDim2.fromScale(1, 1), Parent = parent })
	end
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.5, -10, 0, glaze and GLAZE_SETTINGS.cell or 110)
	grid.CellPadding = glaze and UDim2.fromOffset(14, GLAZE_SETTINGS.gap) or UDim2.fromOffset(14, 14)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list
	if not glaze then
		Kit.padding(list, 6, 6, 6, 6)
	end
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
		if glaze then
			fitLine(subtitle, UDim2.new(1, -122, 0, 16))
		end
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
		if glaze then
			-- The whole line, on two lines if it must, over the switch, which stands under it (classic:
			-- beside it, and cut off).
			subtitle.Position = UDim2.fromOffset(110, 34)
			subtitle.Size = UDim2.new(1, -122, 0, 28)
			subtitle.TextWrapped = true
		end
		local button
		local function refresh()
			local on = (State.get("settings") or {}).reduceEffects == true
			Kit.setChunky(button, { Text = on and "ON" or "OFF", Icon = on and "check" or "close", Color = on and "green" or "grey", Enabled = true })
		end
		button = Kit.chunky({ Name = "Setting_reduceEffects", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, glaze and -6 or -10), Size = UDim2.fromOffset(120, glaze and 40 or 46), Color = "grey", Icon = "close", IconSize = 28, Text = "OFF", TextSize = 20, Radius = 14, ZIndex = 4, Parent = face }, function()
			local on = (State.get("settings") or {}).reduceEffects == true
			Panels.action("setSetting", "reduceEffects", not on)
		end)
		table.insert(refreshers, refresh)
		refresh()
	end
	-- SHOW-OFF CINEMATICS: the camera presentation of your own show-off (CinematicSkip, ShowOffController), and
	-- HUSS POP-UPS: the floating words, numbers and sparks of a HUSS (VFX.hussPopups; Andrew, 2026-11-30).
	do
		-- Classic: the two share the third row, the wider card for the longer line, each line over its switch,
		-- with the credit line under them; Glaze (this body's old Glaze form): a cell of the grid each.
		local SettingsWindow = require(script.Parent.SettingsWindow)
		local row = nil
		if not glaze then
			row = Kit.frame({ Name = "SwitchRow", Position = UDim2.fromOffset(6, 6 + 2 * (110 + 14)), Size = UDim2.new(1, -12, 0, 110), Parent = parent })
		end
		local function switchCard(order: number, key: string, name: string, line: string, color: string, icon: string, position: UDim2?, size: UDim2?)
			local holder = list
			if row then
				holder = Kit.frame({ Name = name, Position = position, Size = size, Parent = row })
			end
			local face, _, _, title, subtitle = itemCard(holder, order, "wide", color, icon)
			title.Text = name
			subtitle.Text = line
			if row then
				-- The line over the switch, on two lines if it must (the switch stands under its end).
				title.TextSize = 21
				subtitle.Position = UDim2.fromOffset(110, 36)
				subtitle.Size = UDim2.new(1, -122, 0, 28)
			else
				subtitle.Size = UDim2.new(1, -250, 0, 30)
			end
			local button
			local function isOn(): boolean
				return (State.get("settings") or {})[key] ~= false
			end
			local function refresh()
				local on = isOn()
				Kit.setChunky(button, { Text = on and "ON" or "OFF", Icon = on and "check" or "close", Color = on and "green" or "grey", Enabled = true })
			end
			button = Kit.chunky({ Name = "Setting_" .. key, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -6), Size = UDim2.fromOffset(120, 40), Color = "green", Icon = "check", IconSize = 28, Text = "ON", TextSize = 20, Radius = 14, ZIndex = 4, Parent = face }, function()
				Panels.action("setSetting", key, not isOn())
			end)
			table.insert(refreshers, refresh)
			refresh()
		end
		switchCard(5, "cinematics", "SHOW-OFF CINEMATICS", SettingsWindow.CINEMATICS_LINE, "purple", "moves", UDim2.new(), UDim2.new(0.6, -7, 1, 0))
		switchCard(6, "popups", "HUSS POP-UPS", row and "Floating words, numbers, sparks." or SettingsWindow.POPUPS_LINE, "orange", "plus", UDim2.new(0.6, 7, 0, 0), UDim2.new(0.4, -7, 1, 0))
	end
	if glaze then
		-- Six cards: three rows.
		list.Size = UDim2.new(1, 0, 0, 3 * GLAZE_SETTINGS.cell + 2 * GLAZE_SETTINGS.gap)
	end
	-- Cards other modules add (the Glaze look's code field): full width under the grid in the Glaze
	-- look, as tall as the section asks; in the grid otherwise.
	local order = 6
	for _, spec in settingsSections do
		if inLook(spec.looks) then
			order += 1
			local holderParent = list
			local slot
			if glaze then
				slot = Kit.frame({ Name = "Section_" .. spec.name, Size = UDim2.new(1, 0, 0, spec.height or 120), LayoutOrder = order, Parent = outer })
				holderParent = slot
			end
			local face, holder, _, title, subtitle = itemCard(holderParent, order, "wide", spec.color, spec.icon)
			if slot then
				holder.Size = UDim2.fromScale(1, 1)
			end
			title.Text = spec.title
			subtitle.Text = spec.sub or ""
			subtitle.Size = UDim2.new(1, -122, 0, 16)
			subtitle.TextTruncate = Enum.TextTruncate.AtEnd
			if glaze then
				fitLine(subtitle, UDim2.new(1, -122, 0, 16))
			end
			spec.build(face, refreshers)
		end
	end
	Kit.label({
		-- (Classic: under the SHOW-OFF CINEMATICS row, which takes the grid's third row.)
		Position = glaze and UDim2.new() or UDim2.fromOffset(0, 6 + 3 * (110 + 14) - 8),
		Size = UDim2.new(1, 0, 0, glaze and 30 or 24),
		LayoutOrder = 10,
		Font = Theme.fontBody,
		Text = Config.GAME_NAME .. "  ·  by " .. Config.STUDIO_NAME,
		TextSize = 15,
		TextColor3 = Color3.fromRGB(220, 232, 255),
		Parent = glaze and outer or parent,
	})
end

-- The Glaze look gives each HUD entry its own window (the lead, 2026-11-25): REWARDS with its three
-- tabs, SHOP with only the store, SETTINGS with only the settings (and CODES). They are the REWARDS
-- panel's contents, shown by entry; the classic look keeps the one window with every tab.
local GLAZE_VIEWS = {
	rewards = { title = "REWARDS", icon = "rewards", color = "gold", tabs = { "daily", "drills", "gifts" } },
	shop = { title = "SHOP", icon = "shopbag", color = "orange", only = "store" },
	settings = { title = "SETTINGS", icon = "gear", color = "orange", only = "settings" },
}

-- Which Glaze window shows a tab of the REWARDS panel.
local function glazeView(tab: string?): string
	if tab == "settings" or tab == "codes" then
		return "settings"
	elseif tab == "store" then
		return "shop"
	end
	return "rewards"
end

local function buildGlazeMore()
	local key = glazeView(currentRewardsTab)
	local view = GLAZE_VIEWS[key]
	if view.only then
		-- One content, no tab bar.
		currentRewardsTab = view.only
		if view.only == "settings" then
			buildSettings(content)
			return
		end
		for _, tab in rewardsTabs do
			if tab.name == view.only then
				tab.build(content, refreshers)
			end
		end
		return
	end
	local tabs = {}
	for _, name in view.tabs do
		for _, tab in rewardsTabs do
			if tab.name == name and inLook(tab.looks) then
				table.insert(tabs, tab)
			end
		end
	end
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
			Size = UDim2.fromOffset(200, 48),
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

builders.more = function()
	if Theme.look == "glaze" then
		buildGlazeMore()
		return
	end
	local tabs = {}
	for _, tab in rewardsTabs do
		if inLook(tab.looks) then
			table.insert(tabs, tab)
		end
	end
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
	if Panels.current == "lockin" then
		LockInConfirm.reset() -- a confirmation never outlives its window (either look)
	end
	Panels.current = nil
	Hud.windowOpen = false
	closeToken += 1
	local token = closeToken
	local gone = 0.11
	if customOpen then
		-- A window of its own: it closes itself; the dim fades with it.
		gone = customOpen.close()
		customOpen = nil
		Motion.tween(backdrop, Motion.reducedChange, { BackgroundTransparency = 1 }, math.max(gone, 0.01))
	elseif Theme.look == "glaze" then
		-- Glaze (Motion): to 94% and gone; with REDUCE EFFECTS only the dim fades.
		local spec = Motion.windowClose
		gone = Motion.reduced() and Motion.reducedChange.time or spec.time
		if not Motion.reduced() then
			Motion.tween(Kit.scaleOf(frame.holder), spec, { Scale = spec.to })
		end
		Motion.tween(backdrop, Motion.reducedChange, { BackgroundTransparency = 1 }, gone)
	else
		Kit.tween(Kit.scaleOf(frame.holder), 0.11, { Scale = 0.9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	Panels.closed:Fire()
	task.delay(gone, function()
		if token == closeToken and not Panels.current then
			backdrop.Visible = false
			clearContent()
		end
	end)
end

function Panels.open(name: string, tab: string?)
	-- A panel the classic look does not have (TITLES) opens only in the look that has its window.
	if not (builders[name] or customFor(name)) or Hud.cinematic then
		return
	end
	closeToken += 1
	if tab then
		currentRewardsTab = tab
	end
	clearContent()
	if customOpen then
		customOpen.close()
		customOpen = nil
	end
	Panels.current = name
	Hud.windowOpen = true
	local custom = customFor(name)
	frame.holder.Visible = custom == nil
	backdrop.BackgroundColor3 = Theme.surface.dim
	if custom then
		customOpen = custom
		backdrop.Visible = true
		-- A window of its own may dim the room more (a Foil window: Theme.foil.backdrop).
		local dim = custom.backdrop
		backdrop.BackgroundColor3 = dim and dim.color or Theme.surface.dim
		backdrop.BackgroundTransparency = 1
		Motion.tween(backdrop, Motion.reducedChange, { BackgroundTransparency = dim and dim.transparency or DIM }, Motion.windowOpen.dim)
		custom.open(backdrop, currentRewardsTab)
		table.insert(refreshers, custom.refresh)
		Audio.play("open")
		Panels.opened:Fire(name)
		return
	end
	local title = TITLES[name] or { name }
	local iconLook = nil
	if name == "more" and Theme.look == "glaze" then
		-- REWARDS, SHOP or SETTINGS: the window this entry has of its own.
		local view = GLAZE_VIEWS[glazeView(currentRewardsTab)]
		title = { view.title, view.icon, view.color }
		iconLook = "glaze"
	end
	frame.title.Text = title[1]
	Icons.apply(frame.icon, title[2] or "star", iconLook)
	Kit.shade(frame.titleTab, Theme.paletteOf(title[3] or "orange"))
	backdrop.Visible = true
	builders[name]()
	Audio.play("open")
	local scale = Kit.scaleOf(frame.holder)
	if Theme.look == "glaze" then
		-- Glaze (Motion): from 90% with a spring, the dim fading in under it; with REDUCE EFFECTS the
		-- window is simply there and only the dim fades. (A cross-fade of the whole window would need
		-- a CanvasGroup, which would clip the title tab and the close button standing out of it.)
		local spec = Motion.windowOpen
		backdrop.BackgroundTransparency = 1
		Motion.tween(backdrop, Motion.reducedChange, { BackgroundTransparency = DIM }, spec.dim)
		if Motion.reduced() then
			scale.Scale = 1
		else
			scale.Scale = spec.from
			Motion.tween(scale, spec, { Scale = 1 })
		end
	else
		backdrop.BackgroundTransparency = DIM
		scale.Scale = 0.86
		Kit.tween(scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	end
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
	if name == "more" and Panels.current == "more" and Theme.look == "glaze" then
		-- Glaze: the entry's own window closes it, whichever of its tabs is showing.
		if glazeView(tab or currentRewardsTab) == glazeView(currentRewardsTab) then
			Panels.close()
		else
			Panels.open(name, tab)
		end
		return
	end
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
			Panels.padClosedAt = os.clock() -- this B closed a panel: CinematicSkip does not also skip with it
			Panels.close()
			game:GetService("GuiService").SelectedObject = nil
		end
	end)
	-- On a short screen (a phone) the window keeps a margin above and below.
	local function fit()
		local available = elements.root.AbsoluteSize.Y / math.max(0.01, elements.root.UIScale.Scale)
		frame.holder.Size = UDim2.fromOffset(800, math.clamp(available - 96, 380, 530))
	end
	-- The window, in the look (built again when it changes: its close button is a Kit button).
	local function buildWindow()
		if frame then
			frame.holder:Destroy()
		end
		frame = Kit.window({ Name = "Window", Size = UDim2.fromOffset(800, 540), Position = UDim2.new(0.5, 0, 0.5, 24), Title = "", Icon = "star", ZIndex = 31, Parent = backdrop, OnClose = Panels.close })
		-- A button under the window so clicks inside it don't fall through to the backdrop.
		Kit.make("TextButton", { Name = "Catch", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 31, Parent = frame.holder })
		content = frame.content
		content.Position = UDim2.fromOffset(24, 52)
		content.Size = UDim2.new(1, -48, 1, -70)
		fit()
	end
	buildWindow()
	elements.root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	-- A new look: the window and whatever it shows are built again, on the same panel and tab.
	Theme.lookChanged:Connect(function()
		local open, tab = Panels.current, currentRewardsTab
		table.clear(refreshers)
		buildWindow()
		if open and not (builders[open] or customFor(open)) then
			-- Nothing to show it in this look (TITLES under classic): it closes.
			Panels.close()
		elseif open then
			Panels.current = nil
			Panels.open(open, open == "more" and tab or nil)
		end
	end)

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
		-- What HUSS Power could buy keeps still ("buy"); LOCK IN ready is a moment to take, its bubble pings.
		Hud.setMenuDot("upgrades", affordable > 0, tostring(affordable), "buy")
		local rebirths = State.get("rebirths") or 0
		local nextBall = Config.Balls[State.get("ball") + 1]
		Hud.setMenuDot("balls", nextBall ~= nil and not Formulas.tierLocked(nextBall, rebirths) and power >= nextBall.cost, nil, "buy")
		local nextMove = Config.Moves[State.get("moveMax") + 1]
		Hud.setMenuDot("moves", nextMove ~= nil and not Formulas.tierLocked(nextMove, rebirths) and power >= nextMove.cost, nil, "buy")
		Hud.setMenuDot("lockin", (State.get("runPower") or 0) >= Formulas.rebirthRequirement(State.get("rebirths") or 0), nil, "claim")
	end
	for _, key in { "power", "upgrades", "ball", "moveMax", "rebirths", "runPower" } do
		State.changed(key):Connect(refreshDots)
	end
	State.onReady(refreshDots)
end

return Panels
