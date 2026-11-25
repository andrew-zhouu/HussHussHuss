-- UPGRADES in the Glaze mode (UI Overhaul 2.0, Stage 3B; board `upgrades`, tokens.json
-- `glazeWindows.upgrades`): all six in a 3 x 2 grid, each card with its tile, name, level and bar, its
-- one line, the change the purchase makes with the NEW value loud, and BUY with the price (grey with
-- how much more is needed; a dashed MAXED plate at the cap); the wallet and the x1 / x10 / MAX switch.
-- Buying is the existing action and sounds (buyUpgrade with the amount, the server buys as many as you
-- can afford, as in the classic panel), sent through Windows.request in parallel so fast presses stay as
-- quick as the classic panel's. The card pops, the bar fills with a bounce and the levels rise off BUY.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local TrainingZones = require(ReplicatedStorage.Shared.TrainingZones)
local Audio = require(script.Parent.Parent.Audio)
local State = require(script.Parent.Parent.State)
local Foil = require(script.Parent.Foil)
local Glaze = require(script.Parent.Glaze)
local Kit = require(script.Parent.Kit)
local Panels = require(script.Parent.Panels)
local Theme = require(script.Parent.Theme)
local Windows = require(script.Parent.Windows)

local UpgradesWindow = {}

local GW = Theme.glazeWindow
local INK = Theme.ink

-- The board's geometry (menus.css `.ug`, `.up`), design pixels from the window's inside. `compact` is
-- the phone's (the lead, 2026-11-25): all six cards and their BUY buttons on screen without scrolling,
-- still 3 x 2; the one-line description goes (a refusal takes the change's place for a moment), the
-- tile is a little smaller, BUY is 56 tall and as wide as the card, no type under 15.
local LAYOUTS = {
	wide = {
		window = Vector2.new(1184, 80 + 2 * 244 + 20 + 24),
		drop = 22,
		wallet = { x = 436, y = 16, height = 42, text = 23, note = 11 },
		switch = { right = 56, y = 18 },
		grid = { x = 24, y = 80, column = 362, row = 244, gapX = 20, gapY = 20 },
		card = {
			tile = { x = 14, y = 14, size = 74 },
			name = { x = 106, y = 17, text = 25 },
			level = { x = 106, right = 16, y = 50, chip = 26, chipText = 14, bar = 16, maxText = 13 },
			line = { x = 16, right = 12, y = 96, height = 16, text = 12 },
			change = { x = 14, right = 14, y = 118, height = 40, was = 18, new = 25, newHeight = 34, unit = 11 },
			buy = { side = 12, bottom = 18, height = 50, lip = 8, radius = 16, icon = 56, price = 25, tag = 14 },
		},
	},
	compact = {
		window = Vector2.new(1184, 70 + 2 * 202 + 16 + 14),
		drop = 0,
		noLine = true,
		wallet = { x = 436, y = 12, height = 42, text = 23, note = 11 },
		switch = { right = 56, y = 14 },
		grid = { x = 24, y = 70, column = 362, row = 202, gapX = 20, gapY = 16 },
		card = {
			tile = { x = 10, y = 8, size = 64 },
			name = { x = 90, y = 12, text = 25 },
			level = { x = 90, right = 14, y = 44, chip = 26, chipText = 15, bar = 16, maxText = 15 },
			line = { x = 14, right = 14, y = 82, height = 40, text = 15 },
			change = { x = 10, right = 10, y = 82, height = 42, was = 18, new = 25, newHeight = 34, unit = 15, unitWidth = 136 },
			buy = { side = 6, bottom = 10, height = 56, lip = 8, radius = 16, icon = 60, price = 27, tag = 15 },
		},
	},
}

local amount: number | string = 1 -- the switch: 1, 10 or "max"

-- What an upgrade's next levels change: the value now, the value after `count` more, and its unit
-- (two lines). The game's own formulas, as the classic panel's line (Panels.luau `upgradeDetail`).
local function values(id: string, level: number, count: number, derived)
	local now = Formulas.upgradeEffect(id, level)
	local after = Formulas.upgradeEffect(id, level + count)
	if id == "lungs" then
		local ratio = derived.energyPerHuss / Formulas.lungs(level)
		return "+" .. Format.number(now * ratio), "+" .. Format.number(after * ratio), "HUSS ENERGY\nPER HUSS"
	elseif id == "capacity" then
		local ratio = derived.capacity / Formulas.capacity(level)
		return Format.number(now * ratio), Format.number(after * ratio), "MAX\nENERGY"
	elseif id == "auto" then
		return Format.number(now) .. "/s", Format.number(after) .. "/s", "HUSSES\nA SECOND"
	elseif id == "presence" then
		return "+" .. Format.percent(now), "+" .. Format.percent(after), "PER\nPARTYGOER"
	elseif id == "showmanship" then
		return Foil.mult(now), Foil.mult(after), "HUSS\nPOWER"
	end
	local zone = TrainingZones.best(State.data)
	return Foil.mult(Formulas.trainingMult(zone.energyMult, level)), Foil.mult(Formulas.trainingMult(zone.energyMult, level + count)), "IN THE\n" .. string.upper(zone.name)
end

local function build(ctx)
	local L = ctx.compact and LAYOUTS.compact or LAYOUTS.wide
	local face, z, size = ctx.face, ctx.z, ctx.size
	local cards = {}

	local w = L.wallet
	local wallet, walletValue = Foil.wallet({ Height = w.height, Text = "", Note = "HUSS POWER", NoteSize = size(w.note), TextSize = w.text, IconSize = 58, PadLeft = 50, PadRight = 18, ZIndex = z + 4, Parent = face })
	wallet.Position = UDim2.fromOffset(w.x + Foil.WALLET.border, w.y + Foil.WALLET.border)
	local _, setAmount = Glaze.segment({
		Options = { { 1, "x1" }, { 10, "x10" }, { "max", "MAX" } },
		Selected = amount,
		Caption = "BUY",
		CaptionSize = size(11),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -L.switch.right, 0, L.switch.y),
		ZIndex = z + 4,
		Parent = face,
		OnSelect = function(value)
			amount = value
			UpgradesWindow.refresh()
		end,
	})

	local c = L.card
	local g = L.grid
	for index, upgrade in Config.Upgrades do
		local look = Panels.UPGRADE_LOOK[upgrade.id] or { upgrade.icon, "blue" }
		local column, row = (index - 1) % 3, (index - 1) // 3
		local cardFace, setTint, holder = Glaze.plate({ Name = "Upgrade_" .. upgrade.id, Position = UDim2.fromOffset(g.x + column * (g.column + g.gapX), g.y + row * (g.row + g.gapY)), Size = Vector2.new(g.column, g.row), ZIndex = z + 2, Parent = face })
		Glaze.tile({ Position = UDim2.fromOffset(c.tile.x, c.tile.y), Size = c.tile.size, Color = look[2], Icon = look[1], ZIndex = z + 4, Parent = cardFace })
		Kit.text({ Name = "Name", Position = UDim2.fromOffset(c.name.x, c.name.y), Size = UDim2.new(1, -c.name.x - 8, 0, c.name.text + 2), Font = Theme.fontDisplay, Text = string.upper(upgrade.name), TextSize = c.name.text, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 4, Parent = cardFace })
		local lv = c.level
		local levelRow = Kit.frame({ Name = "Level", Position = UDim2.fromOffset(lv.x, lv.y), Size = UDim2.new(1, -lv.x - lv.right, 0, lv.chip), ZIndex = z + 4, Parent = cardFace })
		local levelChip, levelText = Glaze.chip({ Color = "navy", Text = "", TextSize = size(lv.chipText), Height = lv.chip, Font = Theme.fontUI, ZIndex = z + 4, Parent = levelRow })
		levelChip.AnchorPoint = Vector2.new(0, 0.5)
		levelChip.Position = UDim2.fromScale(0, 0.5)
		local maxLabel = Kit.text({ Name = "Max", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(34, lv.chip), Font = Theme.fontUI, Text = tostring(upgrade.max), TextSize = size(lv.maxText), TextColor3 = GW.soft, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = z + 4, Parent = levelRow })
		local setBar, barHolder, _, setBarColor = Glaze.bar({ Position = UDim2.new(0, 70, 0.5, -lv.bar / 2), Size = Vector2.new(150, lv.bar), ZIndex = z + 4, Parent = levelRow })
		barHolder.Size = UDim2.new(1, -70 - 40, 0, lv.bar)
		barHolder:FindFirstChild("Trough").Size = UDim2.new(1, -6, 1, -6)
		local ln = c.line
		local line = Kit.text({ Name = "Line", Visible = not L.noLine, Position = UDim2.fromOffset(ln.x, ln.y), Size = UDim2.new(1, -ln.x - ln.right, 0, ln.height), Font = Theme.fontBody, Text = upgrade.desc, TextSize = size(ln.text), TextColor3 = GW.soft, RichText = true, TextWrapped = ctx.compact, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = z + 4, Parent = cardFace })
		local ch = c.change
		local change = Kit.frame({ Name = "Change", Position = UDim2.fromOffset(ch.x, ch.y), Size = UDim2.new(1, -ch.x - ch.right, 0, ch.height), BackgroundColor3 = GW.creamShade, BackgroundTransparency = 0.8, ZIndex = z + 4, Parent = cardFace })
		Kit.corner(change, 14)
		Kit.stroke(change, INK, 2, 0.88)
		local changeRow = Kit.frame({ Name = "Row", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z + 5, Parent = change })
		Kit.list(changeRow, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
		Kit.padding(changeRow, 12, 0, 6, 0)
		local was = Kit.text({ Name = "Was", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontUI, Text = "", TextSize = ch.was, TextColor3 = Color3.fromHex("#7D72A0"), LayoutOrder = 1, ZIndex = z + 5, Parent = changeRow })
		local arrow = Kit.text({ Name = "Arrow", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontUI, Text = "»", TextSize = ch.was, TextColor3 = Theme.palette.green[3], LayoutOrder = 2, ZIndex = z + 5, Parent = changeRow })
		local newHolder, newValue, setNewColor = Glaze.readout({ Color = "green", Text = "", TextSize = ch.new, Height = ch.newHeight, ZIndex = z + 5, Parent = changeRow })
		newHolder.LayoutOrder = 3
		local unit = Kit.text({ Name = "Unit", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(ch.unitWidth or 120, ch.height - 4), Font = Theme.fontBodyHeavy, Text = "", TextSize = size(ch.unit), TextColor3 = GW.soft, TextXAlignment = Enum.TextXAlignment.Right, TextScaled = ctx.compact, ZIndex = z + 5, Parent = change })
		if ctx.compact then
			Kit.make("UITextSizeConstraint", { MaxTextSize = size(ch.unit), MinTextSize = Glaze.COMPACT_MIN, Parent = unit })
		end

		-- BUY: the bolt, the price, a small tag (BUY, or how much more is needed).
		local b = c.buy
		local buyBox = Vector2.new(g.column - 8 - 2 * b.side, b.height)
		local buy
		buy = Kit.chunky({
			Name = "Buy_" .. upgrade.id,
			Position = UDim2.new(0, b.side + 4, 1, -b.bottom - b.height + 4),
			Size = UDim2.fromOffset(buyBox.X - 8, buyBox.Y - 8 + b.lip),
			Color = "green",
			Text = "",
			Radius = b.radius - 4,
			Lip = b.lip,
			ZIndex = z + 5,
			Parent = cardFace,
		}, function()
			UpgradesWindow.buy(upgrade, index)
		end)
		buy.Label.Visible = false
		local faceHeight = buyBox.Y - 8
		local bolt = Kit.icon("power", { Name = "Bolt", Size = b.icon, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Rotation = -8, ZIndex = z + 9, Parent = buy })
		Kit.setRest(buy, bolt, UDim2.fromOffset(2 + b.icon / 2, faceHeight / 2 - 4))
		local price = Kit.label({ Name = "Price", AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(150, faceHeight), Font = Theme.fontUI, Text = "", TextSize = b.price, TextXAlignment = Enum.TextXAlignment.Left, Stroke = 2.5, ZIndex = z + 9, Parent = buy })
		Kit.setRest(buy, price, UDim2.fromOffset(62, faceHeight / 2))
		local tag = Kit.frame({ Name = "Tag", AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(0, b.tag + 7), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = z + 9, Parent = buy })
		Kit.corner(tag, 99)
		Kit.stroke(tag, INK, 2.5)
		local tagText = Kit.text({ Name = "Text", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontUI, Text = "BUY", TextSize = size(b.tag), TextColor3 = GW.good, ZIndex = z + 9, Parent = tag })
		Kit.padding(tagText, 10, 0, 10, 0)
		Kit.setRest(buy, tag, UDim2.new(1, -12, 0, faceHeight / 2))
		local maxed = Glaze.statePlate({ Name = "Maxed", Position = UDim2.new(0, b.side, 1, -14 - b.height), Size = UDim2.new(1, -2 * b.side, 0, b.height), Kind = "maxed", Dashed = true, Icon = "star", IconSize = 40, Text = "MAXED", TextSize = 24, Font = Theme.fontDisplay, ZIndex = z + 5, Parent = cardFace })
		cards[index] = { noLine = L.noLine, change = change, upgrade = upgrade, holder = holder, face = cardFace, setTint = setTint, levelText = levelText, setBar = setBar, setBarColor = setBarColor, line = line, was = was, arrow = arrow, newValue = newValue, setNewColor = setNewColor, unit = unit, buy = buy, price = price, tag = tag, tagText = tagText, maxed = maxed, level = -1 }
	end

	local content = {}
	function content.refresh()
		local derived = State.derived()
		if not derived then
			return
		end
		local wallet = State.get("power") or 0
		walletValue.Text = Format.number(wallet)
		setAmount(amount)
		local upgrades = State.get("upgrades") or {}
		for _, card in cards do
			local upgrade = card.upgrade
			local level = upgrades[upgrade.id] or 0
			local isMax = level >= upgrade.max
			card.levelText.Text = "LV " .. level
			card.setBar(math.max(0.04, level / upgrade.max), nil, card.level >= 0 and level > card.level)
			card.setBarColor(isMax and "gold" or "green")
			card.level = level
			card.setTint(isMax and "max" or nil)
			local refusing = card.refusal ~= nil and os.clock() < card.refusal.untilClock
			card.line.Text = refusing and card.refusal.text or upgrade.desc
			if card.noLine then
				-- Compact: no description line; a refusal shows where the change is, for a moment.
				card.line.Visible = refusing
				card.change.Visible = not refusing
			end
			card.buy.Visible = not isMax
			card.maxed.Visible = isMax
			card.was.Visible = not isMax
			card.arrow.Visible = not isMax
			if isMax then
				local value, _, unitText = values(upgrade.id, level, 0, derived)
				card.newValue.Text = value
				card.setNewColor("gold")
				card.unit.Text = "MAXED OUT\n" .. string.gsub(unitText, "\n", " ")
			else
				local cost, count = Panels.upgradeQuote(upgrade.id, level, upgrade.max, wallet, amount)
				local was, now, unitText = values(upgrade.id, level, count, derived)
				card.was.Text = was
				card.newValue.Text = now
				card.setNewColor("green")
				card.unit.Text = unitText
				local can = wallet >= cost
				card.price.Text = (count > 1 and ("+" .. count .. "  ") or "") .. Format.number(cost)
				Kit.setChunky(card.buy, { Color = can and "green" or "grey", Enabled = true })
				card.tagText.Text = can and "BUY" or (Format.number(cost - wallet) .. " TO GO")
				card.tagText.TextColor3 = can and GW.good or Color3.fromHex("#4A4F6E")
				card.tag.BackgroundColor3 = can and Color3.new(1, 1, 1) or Color3.fromHex("#EEF0FA")
				card.can = can
				card.count = count
			end
		end
	end
	function content.info(): string
		return "amount " .. tostring(amount)
	end
	function content.closed() end
	UpgradesWindow.cards = cards
	return content
end

-- Buying: the existing action with the amount (the server buys as many as you can afford), the classic
-- panel's sounds; then the card's feedback. A refusal is shown on the card's own line.
UpgradesWindow.REFUSAL_HOLD = 2.5
function UpgradesWindow.buy(upgrade, index: number)
	local before = ((State.get("upgrades") or {})[upgrade.id]) or 0
	local want = amount == "max" and 200 or amount
	local ok, message = Windows.request("buyUpgrade", { upgrade.id, want }, function()
		return (((State.get("upgrades") or {})[upgrade.id]) or 0) > before
	end, { parallel = true })
	local card = UpgradesWindow.cards and UpgradesWindow.cards[index]
	if not ok then
		if card and card.holder.Parent and message then
			card.refusal = { text = string.format('<font color="#C4122E">%s</font>', message), untilClock = os.clock() + UpgradesWindow.REFUSAL_HOLD }
			UpgradesWindow.refresh()
			task.delay(UpgradesWindow.REFUSAL_HOLD, UpgradesWindow.refresh)
		end
		return false
	end
	Audio.play("buy")
	Audio.play("chime", { pitch = 1 + math.random() * 0.15 })
	if card and card.holder.Parent then
		local after = ((State.get("upgrades") or {})[upgrade.id]) or before
		Kit.pop(card.holder, 0.04, 0.22)
		UpgradesWindow.refresh()
		local position = card.buy.Position + UDim2.fromOffset(card.buy.Size.X.Offset / 2, -6)
		Glaze.rise(card.face, position, "+" .. math.max(1, after - before), card.buy.ZIndex + 10)
	end
	return true
end

function UpgradesWindow.refresh()
	require(script.Parent.GlazeScreen).refresh()
end

UpgradesWindow.view = { name = "UpgradesWindow", title = "UPGRADES", icon = "upgrades", color = "orange", layouts = LAYOUTS, build = build }

function UpgradesWindow.init()
	require(script.Parent.GlazeScreen).register("upgrades", function()
		return UpgradesWindow.view
	end)
end

return UpgradesWindow
