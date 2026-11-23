-- Modal panels: UPGRADES, BALLS, MOVES, LOCK IN and REWARDS. One window, content swapped per panel.
-- Other modules can add whole panels with Panels.register (VENUES does) and tabs to the REWARDS
-- panel with Panels.registerRewardsTab.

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
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Panels = {}

Panels.opened = Signal.new() -- (name)
Panels.closed = Signal.new()
Panels.current = nil

local C = Theme.colors
local actionRemote = Net.func("Action")

local gui, backdrop, window, titleLabel, content
local builders = {}
local refreshers = {} -- functions to call when state changes while a panel is open
local buyAmount = 1
local rewardsTabs = {}

local TITLES = {
	upgrades = "⬆️  UPGRADES",
	balls = "🏀  BASKETBALLS",
	moves = "🌀  SHOW-OFF MOVES",
	lockin = "🔒  LOCK IN",
	more = "🎁  REWARDS",
}

-- Adds a panel. build(content, refreshers) fills the window; functions put in `refreshers` run
-- whenever the panel should redraw.
function Panels.register(name: string, title: string, build)
	TITLES[name] = title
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

local function scroller()
	local frame = Kit.make("ScrollingFrame", {
		Name = "List",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = C.panelLighter,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = content,
	})
	Kit.list(frame, Enum.FillDirection.Vertical, 10)
	Kit.padding(frame, 4, 4, 14, 8)
	return frame
end

-- Generic row: icon | title + subtitle + detail | button
local function row(parent, order: number, height: number?)
	local frame = Kit.frame({
		Name = "Row",
		Size = UDim2.new(1, 0, 0, height or 88),
		BackgroundColor3 = C.panelLight,
		LayoutOrder = order,
		Parent = parent,
	})
	Kit.corner(frame, 14)
	Kit.stroke(frame, C.stroke, 2.5)
	local icon = Kit.text({ Name = "Icon", Position = UDim2.fromOffset(8, 0), Size = UDim2.new(0, 64, 1, 0), TextSize = 38, Parent = frame })
	local title = Kit.text({
		Name = "Title",
		Position = UDim2.fromOffset(80, 8),
		Size = UDim2.new(1, -270, 0, 26),
		TextSize = 23,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})
	Kit.textStroke(title, C.stroke, 2)
	local subtitle = Kit.text({
		Name = "Subtitle",
		Position = UDim2.fromOffset(80, 34),
		Size = UDim2.new(1, -270, 0, 20),
		Font = Theme.fontBody,
		TextSize = 14,
		TextColor3 = C.sub,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = frame,
	})
	local detail = Kit.text({
		Name = "Detail",
		Position = UDim2.fromOffset(80, 56),
		Size = UDim2.new(1, -270, 0, 22),
		Font = Theme.fontNumber,
		TextSize = 16,
		TextColor3 = C.energy,
		TextXAlignment = Enum.TextXAlignment.Left,
		RichText = true,
		Parent = frame,
	})
	return frame, icon, title, subtitle, detail
end

local function rowButton(frame, name: string, onClick)
	return Kit.button({
		Name = name,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(168, 60),
		Color = C.green,
		Text = "",
		TextSize = 20,
		RichText = true,
		Parent = frame,
	}, onClick)
end

-- UPGRADES -------------------------------------------------------------------------------------------
local function upgradeDetail(id: string, level: number, derived): string
	local now = Formulas.upgradeEffect(id, level)
	local after = Formulas.upgradeEffect(id, level + 1)
	local function span(a: string, b: string): string
		return string.format('%s  <font color="#7CFFA0">»  %s</font>', a, b)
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

builders.upgrades = function()
	local header = Kit.frame({ Name = "Header", Size = UDim2.new(1, 0, 0, 40), Parent = content })
	local hint = Kit.text({
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.new(1, -260, 1, 0),
		Font = Theme.fontBody,
		Text = "Spend HUSS Power. Earn more by showing off at the party.",
		TextSize = 15,
		TextColor3 = C.sub,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = header,
	})
	hint.TextWrapped = true
	local amountButtons = {}
	local function refreshAmounts()
		for value, button in amountButtons do
			button.BackgroundColor3 = (value == buyAmount) and C.orange or C.panelLighter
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
			entry.title.Text = string.format("%s   <font color=\"#A8B2D2\" size=\"17\">Lv %d</font>", upgrade.name, level)
			if level >= upgrade.max then
				entry.detail.Text = "MAXED OUT"
				Kit.setButtonText(entry.button, "MAX")
				Kit.setButtonEnabled(entry.button, false)
			else
				entry.detail.Text = upgradeDetail(upgrade.id, level, derived)
				local cost, count = upgradeQuote(upgrade.id, level, upgrade.max, power)
				local affordable = power >= cost
				Kit.setButtonText(entry.button, string.format("%s⚡ %s", count > 1 and ("+" .. count .. "  ") or "", Format.number(cost)))
				Kit.setButtonEnabled(entry.button, affordable, C.green)
			end
		end
	end
	for index, value in { 1, 10, "max" } do
		local button = Kit.button({
			Name = "Amount_" .. tostring(value),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8 - (3 - index) * 78, 0.5, 0),
			Size = UDim2.fromOffset(70, 34),
			Color = C.panelLighter,
			Text = value == "max" and "MAX" or ("x" .. value),
			TextSize = 17,
			Radius = 10,
			Parent = header,
		}, function()
			buyAmount = value
			refreshAmounts()
			refresh()
		end)
		amountButtons[value] = button
	end
	refreshAmounts()

	local holder = Kit.frame({ Name = "Holder", Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 1, -46), Parent = content })
	list = Kit.make("ScrollingFrame", {
		Name = "List",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = C.panelLighter,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = holder,
	})
	Kit.list(list, Enum.FillDirection.Vertical, 10)
	Kit.padding(list, 4, 4, 14, 8)

	for index, upgrade in Config.Upgrades do
		local frame, icon, title, subtitle, detail = row(list, index)
		icon.Text = upgrade.icon
		title.RichText = true
		subtitle.Text = upgrade.desc
		local entry = { upgrade = upgrade, title = title, detail = detail, frame = frame }
		entry.button = rowButton(frame, "Buy_" .. upgrade.id, function()
			local amount = buyAmount == "max" and 200 or buyAmount
			if Panels.action("buyUpgrade", upgrade.id, amount) then
				Audio.play("buy")
				Audio.play("chime", { pitch = 1 + math.random() * 0.15 })
				Kit.pop(frame, 0.03, 0.2)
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
	local list = scroller()
	local rows = {}
	for index, ball in Config.Balls do
		local frame, icon, title, subtitle, detail = row(list, index)
		icon.Text = ""
		local swatch = Kit.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(50, 50), BackgroundColor3 = BALL_SWATCH[index], Parent = icon })
		Kit.round(swatch)
		Kit.stroke(swatch, C.stroke, 3)
		Kit.gradient(swatch, Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150), 60)
		title.Text = ball.name
		subtitle.Text = ball.desc
		detail.Text = Format.mult(ball.mult) .. " HUSS (energy + capacity)"
		detail.TextColor3 = C.power
		local entry = { ball = ball, frame = frame, title = title, subtitle = subtitle }
		entry.button = rowButton(frame, "BuyBall_" .. index, function()
			if Panels.action("buyBall") then
				Audio.play("shimmer")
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
				Kit.setButtonText(entry.button, id == owned and "EQUIPPED" or "OWNED")
				Kit.setButtonEnabled(entry.button, false)
				entry.button.BackgroundColor3 = id == owned and C.energyDark or C.disabled
				entry.frame.BackgroundTransparency = 0
			elseif id == owned + 1 then
				Kit.setButtonText(entry.button, "⚡ " .. Format.number(entry.ball.cost))
				Kit.setButtonEnabled(entry.button, power >= entry.ball.cost, C.green)
				entry.frame.BackgroundTransparency = 0
			else
				Kit.setButtonText(entry.button, "🔒 " .. Format.number(entry.ball.cost))
				Kit.setButtonEnabled(entry.button, false)
				entry.frame.BackgroundTransparency = 0.45
			end
		end
	end
	table.insert(refreshers, refresh)
	refresh()
end

-- MOVES ----------------------------------------------------------------------------------------------
builders.moves = function()
	local list = scroller()
	local rows = {}
	for index, move in Config.Moves do
		local frame, icon, title, subtitle, detail = row(list, index)
		icon.Text = tostring(index)
		icon.Font = Theme.fontComic
		icon.TextSize = 44
		icon.TextColor3 = C.purple
		title.Text = move.name
		subtitle.Text = move.desc
		detail.Text = string.format("%s power   ·   %s crowd reach", Format.mult(move.power), Format.mult(move.wow))
		detail.TextColor3 = C.pink
		local entry = { move = move, frame = frame }
		entry.button = rowButton(frame, "Move_" .. index, function()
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
				Kit.setButtonText(entry.button, "EQUIPPED")
				Kit.setButtonEnabled(entry.button, false)
				entry.button.BackgroundColor3 = C.energyDark
				entry.frame.BackgroundTransparency = 0
			elseif id <= max then
				Kit.setButtonText(entry.button, "EQUIP")
				Kit.setButtonEnabled(entry.button, true, C.purple)
				entry.frame.BackgroundTransparency = 0
			elseif id == max + 1 then
				Kit.setButtonText(entry.button, "⚡ " .. Format.number(entry.move.cost))
				Kit.setButtonEnabled(entry.button, power >= entry.move.cost, C.green)
				entry.frame.BackgroundTransparency = 0
			else
				Kit.setButtonText(entry.button, "🔒 " .. Format.number(entry.move.cost))
				Kit.setButtonEnabled(entry.button, false)
				entry.frame.BackgroundTransparency = 0.45
			end
		end
	end
	table.insert(refreshers, refresh)
	refresh()
end

-- LOCK IN (rebirth) ----------------------------------------------------------------------------------
builders.lockin = function()
	local holder = Kit.frame({ Name = "LockIn", Size = UDim2.fromScale(1, 1), Parent = content })
	local headline = Kit.text({ Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 44), Font = Theme.fontComic, Text = "", TextSize = 40, TextColor3 = C.orange, Parent = holder })
	Kit.textStroke(headline, C.stroke, 3)
	local body = Kit.text({
		Position = UDim2.fromOffset(30, 56),
		Size = UDim2.new(1, -60, 0, 110),
		Font = Theme.fontBody,
		TextSize = 18,
		TextWrapped = true,
		RichText = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = C.sub,
		Parent = holder,
	})
	local bar = Kit.frame({ Position = UDim2.new(0.5, 0, 0, 190), AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.new(1, -80, 0, 38), BackgroundColor3 = C.bg, Parent = holder })
	Kit.corner(bar, 12)
	Kit.stroke(bar, C.stroke, 3)
	local fill = Kit.frame({ Position = UDim2.fromOffset(4, 4), Size = UDim2.new(0, 0, 1, -8), BackgroundColor3 = Color3.new(1, 1, 1), Parent = bar })
	Kit.corner(fill, 9)
	Kit.gradient(fill, C.power, C.red, 0)
	local barLabel = Kit.text({ Size = UDim2.fromScale(1, 1), Font = Theme.fontNumber, TextSize = 18, ZIndex = 2, Parent = bar })
	Kit.textStroke(barLabel, C.stroke, 2.5)
	local confirm = false
	local button
	button = Kit.button({
		Name = "LockInButton",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 256),
		Size = UDim2.fromOffset(380, 84),
		Color = C.red,
		Font = Theme.fontComic,
		Text = "🔒 LOCK IN",
		TextSize = 42,
		Radius = 20,
		StrokeThickness = 5,
		Parent = holder,
	}, function()
		if not confirm then
			confirm = true
			Kit.setButtonText(button, "TAP AGAIN TO CONFIRM")
			task.delay(4, function()
				if confirm then
					confirm = false
					Kit.setButtonText(button, "🔒 LOCK IN")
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
			"Start your training arc over and come back <font color=\"#FFCD50\">permanently stronger</font>.\n"
				.. "• HUSS multiplier  <font color=\"#FFFFFF\">%s  »  %s</font>\n"
				.. "• Transformation: <font color=\"#FF8228\">%s</font> (you also get bigger)\n"
				.. "• Resets: HUSS Power, upgrades, basketball and moves.\n"
					.. "• <font color=\"#7CFFA0\">Keeps: your venues and training zones</font>, rank and stats.",
			Format.mult(Formulas.rebirthMult(rebirths)),
			Format.mult(Formulas.rebirthMult(rebirths + 1)),
			nextForm.name
		)
		local ratio = math.clamp(run / requirement, 0, 1)
		fill.Size = UDim2.new(ratio, -8 * ratio, 1, -8)
		barLabel.Text = string.format("%s / %s HUSS Power earned this run", Format.number(run), Format.number(requirement))
		if not confirm then
			Kit.setButtonEnabled(button, ratio >= 1, C.red)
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
	Kit.list(list, Enum.FillDirection.Vertical, 12)
	for index, key in { "music", "sfx" } do
		local frame, icon, title, subtitle, detail = row(list, index, 72)
		icon.Text = key == "music" and "🎵" or "🔊"
		title.Text = key == "music" and "Music" or "Sound effects"
		subtitle.Text = key == "music" and "The party, the lonely court, the lock-in." or "HUSSes, dribbles and booms."
		detail.Text = ""
		local button
		local function refresh()
			local on = (State.get("settings") or {})[key] ~= false
			Kit.setButtonText(button, on and "ON" or "OFF")
			button.BackgroundColor3 = on and C.green or C.disabled
		end
		button = rowButton(frame, "Setting_" .. key, function()
			local on = (State.get("settings") or {})[key] ~= false
			Panels.action("setSetting", key, not on)
		end)
		table.insert(refreshers, refresh)
		refresh()
	end
	local credit = Kit.text({
		Size = UDim2.new(1, 0, 0, 60),
		LayoutOrder = 10,
		Font = Theme.fontBody,
		Text = Config.GAME_NAME .. "\nby " .. Config.STUDIO_NAME,
		TextSize = 16,
		TextColor3 = C.sub,
		Parent = list,
	})
	credit.TextWrapped = true
end

builders.more = function()
	local tabs = table.clone(rewardsTabs)
	table.insert(tabs, { name = "settings", label = "⚙️ SETTINGS", order = 99, build = buildSettings })
	local tabBar = Kit.frame({ Name = "Tabs", Size = UDim2.new(1, 0, 0, 44), Parent = content })
	Kit.list(tabBar, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local body = Kit.frame({ Name = "Body", Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -52), Parent = content })
	local buttons = {}
	local function select(name: string)
		currentRewardsTab = name
		table.clear(refreshers)
		for _, child in body:GetChildren() do
			child:Destroy()
		end
		for tabName, button in buttons do
			button.BackgroundColor3 = tabName == name and C.orange or C.panelLighter
		end
		for _, tab in tabs do
			if tab.name == name then
				tab.build(body, refreshers)
			end
		end
	end
	for index, tab in tabs do
		buttons[tab.name] = Kit.button({
			Name = "Tab_" .. tab.name,
			Size = UDim2.new(1 / #tabs, -8, 0, 38),
			Color = C.panelLighter,
			Text = tab.label,
			TextSize = 15,
			Radius = 10,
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
function Panels.close()
	if not Panels.current then
		return
	end
	Panels.current = nil
	backdrop.Visible = false
	clearContent()
	Panels.closed:Fire()
end

function Panels.open(name: string, tab: string?)
	if not builders[name] or Hud.cinematic then
		return
	end
	if tab then
		currentRewardsTab = tab
	end
	clearContent()
	Panels.current = name
	titleLabel.Text = TITLES[name] or name
	backdrop.Visible = true
	builders[name]()
	Audio.play("open")
	local scale = Kit.scaleOf(window)
	scale.Scale = 0.86
	Kit.tween(scale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
	Panels.opened:Fire(name)
end

function Panels.toggle(name: string)
	if Panels.current == name then
		Panels.close()
	else
		Panels.open(name)
	end
end

function Panels.refresh()
	for _, refresh in refreshers do
		refresh()
	end
end

function Panels.init()
	local elements = Hud.elements()
	gui = elements.gui
	backdrop = Kit.make("TextButton", {
		Name = "PanelBackdrop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 30,
		Parent = elements.root,
	})
	backdrop.Activated:Connect(Panels.close)
	window = Kit.make("TextButton", { -- a button so clicks inside don't fall through to the backdrop
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(760, 540),
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 31,
		Parent = backdrop,
	})
	Kit.corner(window, 22)
	Kit.stroke(window, C.stroke, 5)
	local header = Kit.frame({ Name = "Header", Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = C.panelLight, ZIndex = 32, Parent = window })
	Kit.corner(header, 22)
	Kit.frame({ Name = "Square", Position = UDim2.new(0, 0, 1, -22), Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = C.panelLight, ZIndex = 32, Parent = header })
	titleLabel = Kit.text({ Name = "Title", Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -110, 1, 0), Font = Theme.fontComic, TextSize = 38, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 33, Parent = header })
	Kit.textStroke(titleLabel, C.stroke, 3)
	Kit.button({
		Name = "PanelClose",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(48, 44),
		Color = C.red,
		Text = "X",
		TextSize = 24,
		Font = Theme.fontNumber,
		ZIndex = 33,
		Parent = header,
	}, Panels.close)
	content = Kit.frame({ Name = "Content", Position = UDim2.fromOffset(18, 78), Size = UDim2.new(1, -36, 1, -94), ZIndex = 32, Parent = window })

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
		local canUpgrade = false
		for _, upgrade in Config.Upgrades do
			local level = upgrades[upgrade.id] or 0
			if level < upgrade.max and power >= Formulas.upgradeCost(upgrade.id, level) then
				canUpgrade = true
				break
			end
		end
		Hud.setMenuDot("upgrades", canUpgrade)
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
