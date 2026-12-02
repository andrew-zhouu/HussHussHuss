-- SHOW-OFF MOVES in the Foil mode (UI Overhaul 2.0, Stage 3A): what MOVES opens under the `glaze`
-- look (Panels.registerWindow; under `classic` the panel is unchanged). A marquee: the move you are
-- looking at on a stage lit in its own colour (Moves.COLORS), its picture, MOVE n OF 8, its name, its
-- line and its two numbers as loud chips; one action button under it; the programme of all eight as
-- compact cards, the staged one in the gold ring; the MOVES n/8 meter (tokens.json `moves`).
--
-- The rules are the game's (ShopService): only the next move can be bought, and buying it equips it;
-- any learned move can be equipped. Buying and equipping are the existing actions and sounds, sent
-- through Windows.request (one request at a time). Names, numbers and lines come from Config.Moves
-- through the game's formatters. The layout is the boards' (foilmenus.css): design pixels from the
-- window's inside. Nothing runs while the window is closed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Audio = require(script.Parent.Parent.Audio)
local Moves = require(script.Parent.Parent.Moves)
local State = require(script.Parent.Parent.State)
local Art = require(script.Parent.Art)
local Foil = require(script.Parent.Foil)
local Windows = require(script.Parent.Windows)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Panels = require(script.Parent.Panels)
local Theme = require(script.Parent.Theme)

local MovesWindow = {}

local COUNT = #Config.Moves
local F = Theme.foil
local HINT = "Bigger moves pay more and reach further into the crowd."

-- The two layouts (foilmenus.css `.mv.dk` and `.mv.ph`).
local LAYOUTS = {
	wide = {
		window = Vector2.new(1148, 564),
		drop = 26,
		-- completeShift: COMPLETE is wider than the count; the meter steps left so it clears the wallet's bolt (as
		-- BallCollection's; QA, 2026-12-01: the bolt covered COMPLETE; measured 46 of overlap, and a gap)
		meter = { x = 598, y = 24, slot = 16, gap = 6, padX = 9, padY = 5, label = 11, labelY = -15, countText = 22, countSmall = 14, countHeight = 32, completeText = 16, completeShift = 56 },
		wallet = { right = 70, top = 20, height = 38, padLeft = 46, padRight = 16, text = 22, icon = 56, iconAt = Vector2.new(-10, -12), note = "HUSS POWER", noteSize = 11 },
		stage = {
			x = 22, y = 70, size = Vector2.new(556, 386),
			beam = { left = 6, width = 330, top = 7, height = 300 },
			window = { left = 18, top = 34, width = 300, height = 256 },
			disc = { left = 28, top = 244, width = 280, height = 60 },
			art = { left = 4, top = -34, size = 328 },
			tag = { left = 340, top = 30, text = 18 },
			chip = { left = 356, width = 172, height = 96, power = 80, crowd = 192, text = 46, caption = 13, crowdCaption = 12 },
			name = { left = 22, top = 302, text = 50, right = 22 },
			line = { left = 24, top = 350, right = 20, text = 18 },
		},
		cta = { x = 110, y = 474, size = Vector2.new(380, 68), lip = 11, radius = 22, price = 34, waitPrice = 28, small = 15, icon = 50, more = 11, info = 30, lockInfo = 19, infoIcon = 40, label = 34 },
		programme = { x = 600, y = 80, columns = 2, rows = 4, column = 248, row = 100, gapX = 22, gapY = 18 },
		card = {
			size = Vector2.new(248, 100), radius = 18,
			well = { left = 5, width = 84, border = 3, radius = 13 },
			art = { left = -8, top = -22, size = 110 },
			number = { x = -8, y = -8, height = 24, text = 13 },
			name = { left = 104, right = 10, top = 6, height = 50, text = 20 },
			strip = { left = 100, right = 6, bottom = 6, height = 32, border = 3, radius = 11, text = 15, icon = 21 },
			lock = { left = 62, top = 58, size = 28 },
		},
	},
	compact = {
		window = Vector2.new(1109, 536),
		drop = 2,
		-- No room to step left here (the title tab): at a complete collection, with nothing left to buy, the wallet
		-- makes way for COMPLETE instead (hideComplete).
		meter = { x = 462, y = 24, slot = 21, gap = 6, padX = 9, padY = 6, label = 15, labelY = -19, countText = 26, countSmall = 17, countHeight = 36, completeText = 19, completeShift = 0 },
		wallet = { right = 94, top = 18, height = 46, padLeft = 50, padRight = 18, text = 26, icon = 56, iconAt = Vector2.new(-10, -12), note = "HUSS POWER", noteSize = 15, hideComplete = true },
		stage = {
			x = 18, y = 76, size = Vector2.new(520, 404),
			beam = { left = 4, width = 310, top = 7, height = 300 },
			window = { left = 16, top = 34, width = 282, height = 250 },
			disc = { left = 26, top = 238, width = 262, height = 56 },
			art = { left = -2, top = -30, size = 318 },
			tag = { left = 314, top = 30, text = 19 },
			chip = { left = 334, width = 160, height = 98, power = 80, crowd = 190, text = 46, caption = 15, crowdCaption = 15 },
			name = { left = 20, top = 298, text = 48, right = 16 },
			line = { left = 22, top = 350, right = 16, text = 19 },
		},
		cta = { x = 784, y = 418, size = Vector2.new(300, 84), lip = 12, radius = 22, price = 38, waitPrice = 30, small = 17, icon = 50, more = 15, info = 30, lockInfo = 17, infoIcon = 40, label = 38 },
		programme = { x = 560, y = 84, columns = 2, rows = 4, column = 254, row = 68, gapX = 20, gapY = 16 },
		card = {
			size = Vector2.new(254, 68), radius = 16,
			well = { left = 5, width = 62, border = 3, radius = 11 },
			art = { left = -8, top = -18, size = 86 },
			number = { x = -9, y = -9, height = 26, text = 15 },
			name = { left = 78, right = 6, top = 3, height = 26, text = 17, min = 15 },
			strip = { left = 76, right = 6, bottom = 5, height = 30, border = 3, radius = 11, text = 16, icon = 22 },
			lock = { left = 42, top = 36, size = 24 },
		},
		hint = { x = 562, y = 428, width = 200, text = 15 },
		glyph = 15,
	},
}
MovesWindow.LAYOUTS = LAYOUTS

-- ---- state ---------------------------------------------------------------------------------------------
local ui = nil
local selected = 1
local busy = false -- the buy sequence is playing in this window
local focus = 1 -- the gamepad's card in the programme (0: the action button)
local refusal = nil
local connections = {}
local idleTweens = {}
local unbind = nil
local parentFrame = nil
local lastRender = nil

MovesWindow.isOpen = false

local function learned(): number
	return State.get("moveMax") or 1
end

local function equipped(): number
	return State.get("move") or 1
end

local function power(): number
	return State.get("power") or 0
end

-- The LOCK IN level a move needs before it can be bought, when this player has not reached it (its tier,
-- Config.tierOf; ShopService refuses it below), or nil.
local function tierNeeded(index: number): number?
	local move = Config.Moves[index]
	if move and Formulas.tierLocked(move, State.get("rebirths") or 0) then
		return Config.tierOf(move)
	end
	return nil
end

local function stateOf(index: number): string
	if index == equipped() then
		return "equipped"
	elseif index <= learned() then
		return "owned"
	elseif index == learned() + 1 and not tierNeeded(index) then
		return "next"
	end
	return "locked"
end

local function canBuy(index: number): boolean
	local move = Config.Moves[index]
	return stateOf(index) == "next" and move ~= nil and power() >= move.cost
end

-- Opens on the next move to buy; when all are learned, the equipped move.
function MovesWindow.opensOn(): number
	return learned() < COUNT and learned() + 1 or equipped()
end

local function frameOf(index: number)
	return F.moves[index] or F.moves[1]
end

local function stopIdle()
	if ui then
		ui.action.sweepEvery(nil) -- the BUY sweep loops: it stops with the rest
	end
	for _, tween in idleTweens do
		tween:Cancel()
	end
	table.clear(idleTweens)
end

-- ---- building ------------------------------------------------------------------------------------------

local render
local press

local function select(index: number, animate: boolean?)
	index = math.clamp(index, 1, COUNT)
	if index ~= selected then
		refusal = nil
	end
	local moved = index ~= selected
	selected = index
	focus = index
	if ui then
		render()
		if moved and animate ~= false and not Motion.reduced() then
			-- The new act's picture drops in with a squash (Motion.featuredArrives).
			local arrive = Motion.featuredArrives
			local art = ui.stage.float
			art.Position = ui.stageArtRest - UDim2.fromOffset(0, arrive.drop)
			TweenService:Create(art, TweenInfo.new(arrive.time, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = ui.stageArtRest }):Play()
		end
	end
end

local function build(parent: GuiObject)
	local place = Windows.place(LAYOUTS)
	local layout = place.layout
	local z = 31
	local win, fitFrame, inside = Windows.shell(parent, place, {
		Name = "MovesWindow",
		Title = "SHOW-OFF MOVES",
		Icon = "moves",
		TitleColor = "purple",
		OnClose = function()
			Panels.close()
		end,
	})
	local face = win.face
	local built = { win = win, fit = fitFrame, fitting = place, layout = layout, inside = inside, cards = {} }

	local m = layout.meter
	local meter = Foil.meter({ Count = COUNT, Caption = "M O V E S", Slot = m.slot, Gap = m.gap, PadX = m.padX, PadY = m.padY, Label = m.label, LabelY = m.labelY, CountText = m.countText, CountSmall = m.countSmall, CountHeight = m.countHeight, CompleteText = m.completeText, ZIndex = z + 20, Parent = face, OnSlot = function(index)
		select(index)
	end })
	meter.frame.Position = UDim2.fromOffset(m.x, m.y)
	built.meter = meter
	local wl = layout.wallet
	local wallet, walletValue = Foil.wallet({ Height = wl.height, Text = Format.number(power()), Note = wl.note, NoteSize = wl.noteSize, TextSize = wl.text, IconSize = wl.icon, IconAt = wl.iconAt, PadLeft = wl.padLeft, PadRight = wl.padRight, ZIndex = z + 20, Parent = face })
	wallet.AnchorPoint = Vector2.new(1, 0)
	wallet.Position = UDim2.new(1, -wl.right - Foil.WALLET.border, 0, wl.top + Foil.WALLET.border)
	built.walletValue = walletValue
	built.wallet = wallet
	built.closeGlyph = Foil.glyph(win.close, "B", UDim2.new(0, 2, 0, 2), z + 30, layout.glyph)

	-- The stage.
	local st = layout.stage
	local stage = Foil.moveStage({ Position = UDim2.fromOffset(st.x, st.y), Size = st.size, Spec = st, ZIndex = z + 4, Parent = face })
	built.stage = stage
	built.stageArtRest = stage.float.Position
	local sf = stage.face
	local tag = Kit.frame({ Name = "Tag", Position = UDim2.fromOffset(st.tag.left, st.tag.top), Size = UDim2.fromOffset(0, st.tag.text + 10), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Theme.ink, ZIndex = z + 8, Parent = sf })
	Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = tag })
	Kit.stroke(tag, Color3.new(1, 1, 1), 2, 0.15)
	built.tagText = Kit.text({ Name = "Text", Size = UDim2.new(0, 0, 1, 0), Position = UDim2.fromOffset(0, 2), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontDisplay, Text = "", TextSize = st.tag.text, ZIndex = z + 9, Parent = tag })
	Kit.padding(built.tagText, 14, 0, 14, 0)
	local ch = st.chip
	built.powerChip = Foil.statChip({ Name = "Power", Position = UDim2.fromOffset(st.x + ch.left + 5, st.y + ch.power + 5), Size = Vector2.new(ch.width, ch.height), Icon = "power", Caption = "POWER", TextSize = ch.text, CaptionSize = ch.caption, ZIndex = z + 12, Parent = face })
	built.crowdChip = Foil.statChip({ Name = "CrowdReach", Position = UDim2.fromOffset(st.x + ch.left + 5, st.y + ch.crowd + 5), Size = Vector2.new(ch.width, ch.height), Icon = "megaphone", Caption = "CROWD REACH", TextSize = ch.text, CaptionSize = ch.crowdCaption, ZIndex = z + 12, Parent = face })
	built.name = Kit.label({ Name = "MoveName", Position = UDim2.fromOffset(st.name.left, st.name.top), Size = UDim2.new(1, -st.name.left - st.name.right, 0, st.name.text + 4), Font = Theme.fontDisplay, Text = "", TextSize = st.name.text, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, Stroke = 4, ZIndex = z + 9, Parent = sf })
	Kit.make("UITextSizeConstraint", { MaxTextSize = st.name.text, MinTextSize = 20, Parent = built.name })
	built.line = Kit.text({ Name = "Line", Position = UDim2.fromOffset(st.line.left, st.line.top), Size = UDim2.new(1, -st.line.left - st.line.right, 0, st.line.text * 2.6), Font = Theme.fontUI, Text = "", TextSize = st.line.text, TextColor3 = F.stage.line, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = z + 9, Parent = sf })

	-- The action button.
	local ct = layout.cta
	built.action = Windows.action(face, ct, Vector2.new(ct.x, ct.y), z + 14, "MovesAction", function()
		press()
	end, layout.glyph)

	-- The programme: two columns of four (columns first, as the boards: 1-4, then 5-8).
	local pg = layout.programme
	for index, move in Config.Moves do
		local column, row = (index - 1) // pg.rows, (index - 1) % pg.rows
		local card = Foil.rowCard({
			Spec = layout.card,
			Frame = frameOf(index),
			Number = index,
			Name = move.name,
			Art = function(image)
				return Art.apply(image, "move", index)
			end,
			Fallback = "moves",
			ZIndex = z + 6,
			Parent = face,
			OnClick = function()
				select(index)
			end,
		})
		card.group.Position = UDim2.fromOffset(pg.x + column * (pg.column + pg.gapX), pg.y + row * (pg.row + pg.gapY))
		card.rest = card.group.Position
		card.button.MouseEnter:Connect(function()
			if not Motion.reduced() then
				card.sweep(Motion.cardHover.sweep)
			end
		end)
		built.cards[index] = card
	end
	if layout.hint then
		local h = layout.hint
		Kit.text({ Name = "Hint", Position = UDim2.fromOffset(h.x, h.y), Size = UDim2.fromOffset(h.width, h.text * 4), Font = Theme.fontUI, Text = HINT, TextSize = h.text, TextColor3 = F.hint, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = z + 6, Parent = face })
	end
	built.overlay = Kit.frame({ Name = "Moments", Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = z + 40, Parent = face })
	return built
end

-- ---- what everything says ------------------------------------------------------------------------------

function render()
	if not ui then
		return
	end
	local wallet = power()
	local move = Config.Moves[selected]
	local signature = table.concat({ tostring(ui), selected, learned(), equipped(), State.get("rebirths") or 0, focus, tostring(Windows.gamepad()), tostring(Motion.reduced()), tostring(canBuy(learned() + 1)), tostring(refusal and os.clock() < refusal.untilClock), Format.number(math.max(0, move.cost - wallet)) }, "|")
	ui.walletValue.Text = Format.number(wallet)
	if signature == lastRender then
		return
	end
	lastRender = signature
	ui.meter.set(learned(), canBuy(learned() + 1), selected)
	local m, complete = ui.layout.meter, learned() >= COUNT
	ui.meter.frame.Position = UDim2.fromOffset(m.x - (complete and m.completeShift or 0), m.y)
	ui.wallet.Visible = not (complete and ui.layout.wallet.hideComplete)
	local state = stateOf(selected)
	local frame = frameOf(selected)
	ui.stage.set(frame, Moves.COLORS[selected] or Color3.new(1, 1, 1), state == "locked")
	local shown = Art.apply(ui.stage.art, "move", selected)
	ui.stage.art.Visible = shown
	ui.stage.fallback.Visible = not shown
	ui.tagText.Text = string.format("MOVE %d OF %d", selected, COUNT)
	ui.powerChip.set(Foil.mult(move.power), frame)
	ui.crowdChip.set(Foil.mult(move.wow), frame)
	ui.name.Text = string.upper(move.name)
	ui.line.Text = (refusal and os.clock() < refusal.untilClock) and refusal.text or move.desc
	ui.line.RichText = true
	for index, card in ui.cards do
		local cardState = stateOf(index)
		local tier = cardState == "locked" and tierNeeded(index)
		card.setState(cardState, { can = canBuy(index), price = tier and ("LOCK IN " .. tier) or Format.number(Config.Moves[index].cost) })
		card.setPicked(index == selected)
		card.setFocus(Windows.gamepad() and index == focus)
	end
	if state == "next" and canBuy(selected) then
		ui.action.set("buy", { price = Format.number(move.cost) })
	elseif state == "next" then
		ui.action.set("wait", { price = Format.number(move.cost), more = Format.number(move.cost - wallet) .. " MORE HUSS POWER TO GO" })
	elseif state == "owned" then
		ui.action.set("button", { color = "purple", icon = "moves", text = "EQUIP" })
	elseif state == "equipped" then
		ui.action.set("plate", { tint = "blue", icon = "check", text = "EQUIPPED" })
	elseif tierNeeded(selected) then
		ui.action.set("plate", { tint = "dark", icon = "locked", font = "ui", text = "LOCK IN " .. tierNeeded(selected) })
	else
		ui.action.set("plate", { tint = "dark", icon = "locked", font = "ui", text = "BUY " .. string.upper(Config.Moves[selected - 1].name) .. " FIRST" })
	end
	local pad = Windows.gamepad()
	ui.action.glyph.Visible = pad and ui.action.isButton == true
	ui.closeGlyph.Visible = pad
	-- What moves by itself: only the move you can buy, while it is on the stage (Motion.idle).
	stopIdle()
	ui.stage.float.Position = ui.stageArtRest
	if not Motion.reduced() and state == "next" and canBuy(selected) then
		local idle = Motion.idle
		local t1 = TweenService:Create(ui.stage.float, TweenInfo.new(idle.bobPeriod / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = ui.stageArtRest - UDim2.fromOffset(0, idle.bobDistance) })
		local t2 = TweenService:Create(ui.stage.rays, TweenInfo.new(idle.raysTurn, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = ui.stage.rays.Rotation + 360 })
		t1:Play()
		t2:Play()
		table.insert(idleTweens, t1)
		table.insert(idleTweens, t2)
		local card = ui.cards[selected]
		for _, stroke in card.halo or {} do
			local t = TweenService:Create(stroke, TweenInfo.new(idle.ringBreath / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = Foil.HALO.breath })
			t:Play()
			table.insert(idleTweens, t)
		end
		ui.action.sweepEvery(idle.sweepEvery, idle.sweepDelay)
		table.insert(idleTweens, { Cancel = function()
			for _, stroke in card.halo or {} do
				stroke.Transparency = Foil.HALO.transparency
			end
		end })
	end
end

-- ---- buying and equipping ------------------------------------------------------------------------------

local function refused(message: string?)
	if not ui or not message then
		return
	end
	refusal = { text = string.format('<font color="#%s">%s</font>', F.refusal:ToHex(), message), untilClock = os.clock() + Motion.refusal.hold }
	lastRender = nil
	render()
	local window = ui
	task.delay(Motion.refusal.hold, function()
		if ui == window then
			lastRender = nil
			render()
		end
	end)
	Windows.refuse(ui.action)
end

-- The big button: buy the staged move if it is the next one, equip it if it is learned.
function press()
	if not ui or busy or Windows.busy() then
		return false
	end
	local index = selected
	local state = stateOf(index)
	local window = ui
	if state == "owned" then
		local ok, message = Windows.request("equipMove", { index }, function()
			return equipped() == index
		end)
		if ok then
			Audio.play("ding")
			if ui == window then
				lastRender = nil
				render()
				if ui.cards[index] then
					Windows.popCard(ui.cards[index])
				end
			end
		elseif ui == window then
			refused(message)
		end
		return ok
	elseif state ~= "next" then
		return false
	end
	local before = learned()
	busy = true
	local ok, message = Windows.request("buyMove", {}, function()
		return learned() > before
	end)
	if ui ~= window then
		-- Closed, reopened or built again meanwhile: draw what is true, leave no lock behind.
		busy = false
		lastRender = nil
		render()
		return ok
	end
	if not ok then
		busy = false
		refused(message)
		return false
	end
	Audio.play("shimmer")
	busy = false
	lastRender = nil
	render()
	if learned() <= before then
		return true
	end
	busy = true
	local move = Config.Moves[index]
	Windows.popCard(ui.cards[index])
	ui.meter.tick()
	Windows.flyUp(ui.overlay, ui.action.holder, Foil.mult(move.power) .. "!")
	if learned() >= COUNT then
		ui.win.setHairline(true, Motion.complete.hairline)
		busy = false
	else
		task.delay(Motion.buy.advanceAfter, function()
			if ui ~= window then
				return
			end
			busy = false
			if selected == index then
				select(learned() + 1)
			else
				render()
			end
		end)
	end
	return true
end
MovesWindow.press = press

-- ---- input ---------------------------------------------------------------------------------------------

local function bindInput()
	unbind = Windows.bind({
		browse = function(dx, dy)
			-- The programme is two columns of four: left and right browse in order, up and down too.
			select(selected + dx + dy)
		end,
		primary = function()
			if ui and ui.action.button.Visible then
				Windows.pressButton(ui.action.button, press)
			end
		end,
		area = function()
			return ui and ui.stage.face or nil
		end,
		swipe = function(direction)
			select(selected + direction)
		end,
		swipeScale = function()
			return Windows.swipeScale(ui and ui.fitting.fit or 1)
		end,
		changed = function()
			lastRender = nil
			render()
		end,
	})
end

-- ---- open and close ------------------------------------------------------------------------------------

local function rebuild()
	if not MovesWindow.isOpen or not parentFrame then
		return
	end
	stopIdle()
	if ui then
		ui.meter.stop()
		ui.fit:Destroy()
	end
	ui = build(parentFrame)
	lastRender = nil
	render()
end

local function registerLabNames()
	for index = 1, COUNT do
		Kit.registry["Move_" .. index] = function()
			if not ui then
				return
			end
			select(index, false)
			task.spawn(press)
		end
	end
end

function MovesWindow.open(parent: GuiObject)
	parentFrame = parent
	MovesWindow.isOpen = true
	game:GetService("GuiService").SelectedObject = nil -- the HUD button that opened it must not keep A
	selected = MovesWindow.opensOn()
	focus = selected
	refusal = nil
	ui = build(parent)
	lastRender = nil
	render()
	Windows.openMotion(ui.win)
	if not Motion.reduced() then
		-- The programme deals in, card by card (Motion.dealIn).
		local deal = Motion.dealIn
		local stagger = math.min(deal.stagger, (deal.within - deal.time) / (COUNT - 1))
		for index, card in ui.cards do
			card.group.Position = card.rest + UDim2.fromOffset(0, deal.rise)
			TweenService:Create(card.group, TweenInfo.new(deal.time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, (index - 1) * stagger), { Position = card.rest }):Play()
		end
	end
	bindInput()
	registerLabNames()
	table.insert(connections, require(script.Parent.Hud).elements().root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		task.defer(rebuild)
	end))
	if learned() >= COUNT then
		ui.win.setHairline(true)
	end
end

function MovesWindow.close(): number
	MovesWindow.isOpen = false
	if unbind then
		unbind()
		unbind = nil
	end
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	stopIdle()
	if not ui then
		return 0
	end
	local closing = ui
	ui = nil
	busy = false
	return Windows.closeMotion(closing.win, closing.fit, function()
		closing.meter.stop()
	end)
end

-- ---- for the UI lab ------------------------------------------------------------------------------------

function MovesWindow.select(index: number)
	select(index)
	return selected
end

function MovesWindow.refreshArt()
	if ui then
		for _, card in ui.cards do
			card.refreshArt()
		end
		lastRender = nil
		render()
	end
end

function MovesWindow.info(): string
	if not ui then
		return "closed"
	end
	return string.format("open | %s layout | fit %.3f | move %d (%s) | learned %d | equipped %d | power %s | action %s", ui.fitting.kind, ui.fitting.fit, selected, stateOf(selected), learned(), equipped(), Format.number(power()), tostring(ui.action.form))
end

function MovesWindow.init()
	Panels.registerWindow("moves", {
		looks = { glaze = true },
		backdrop = Theme.foil.backdrop,
		open = MovesWindow.open,
		close = MovesWindow.close,
		refresh = function()
			if not busy then
				render()
			end
		end,
	})
end

return MovesWindow
