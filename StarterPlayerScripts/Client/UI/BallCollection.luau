-- The Basketballs collection in the Foil mode (UI Overhaul 2.0, Stage 2): what the BALLS button opens
-- under the `glaze` look (Panels.registerWindow; under `classic` the BALLS panel is unchanged).
--
-- Two views of the twelve balls, sharing one window (Foil.window):
--   showcase  the ball being looked at on a big card in the gold ring, two neighbours each side (one on
--             the compact layout), arrows, what it would do for you, and the one big button
--   grid      all twelve at once, behind the key at the top right; picking one shows it in the showcase
-- A meter of twelve slots over both (Foil.meter) jumps to any ball.
--
-- The rules are the game's own (ShopService): only the next ball can be bought, the best ball you own
-- is the one in your hands, there is no equip. Names, multipliers, prices and lines come from
-- Config.Balls through the game's formatters (Format). Buying is the existing action (Panels.action
-- "buyBall") and the existing sound; a refusal shows the server's own message and changes nothing.
--
-- The layout follows the boards (assets/ui/reference/ui2/boards/basketballs-*.jpg, from
-- src/round3/foil2.css): every number below is the board's, in design pixels from the window's inside.
-- How the window fits a screen: tokens.json `windows` (BallCollection.place).
-- Nothing here runs while the window is closed: its tweens, bindings and connections are made when it
-- opens and dropped when it closes.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Audio = require(script.Parent.Parent.Audio)
local State = require(script.Parent.Parent.State)
local Art = require(script.Parent.Art)
local Foil = require(script.Parent.Foil)
local Windows = require(script.Parent.Windows)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Icons = require(script.Parent.Icons)
local Motion = require(script.Parent.Motion)
local Panels = require(script.Parent.Panels)
local Theme = require(script.Parent.Theme)

local BallCollection = {}

local COUNT = #Config.Balls
local F = Theme.foil
local G = Theme.glaze
local INK = Theme.ink
local WHITE = Color3.new(1, 1, 1)

-- ---- the layouts (the boards) ----------------------------------------------------------------------
-- `wide`: the desktop boards (basketballs-showcase, basketballs-grid); `compact`: the phone boards.
-- Positions from the window's inside (inside its border), as foil2.css writes them.
local LAYOUTS = {
	wide = {
		window = Vector2.new(1148, 564),
		drop = 26, -- the board's window sits this far below the canvas's middle
		-- completeShift: COMPLETE is wider than the count; the meter steps left so it clears the wallet
		meter = { x = 516, y = 24, slot = 16, gap = 5, padX = 9, padY = 5, label = 11, labelY = -14, countText = 22, countSmall = 14, countHeight = 32, completeText = 16, completeShift = 36 },
		wallet = { right = 132, top = 20, height = 38, padLeft = 44, padRight = 14, text = 22, icon = 56, iconAt = Vector2.new(-10, -12) },
		key = { right = 66, top = 16, size = Vector2.new(44, 44), radius = 13 },
		separator = { right = 54, top = 20, height = 36 },
		cards = { top = 78, neighbours = { { offset = 222, scale = 0.74, bright = 0.88 }, { offset = 388, scale = 0.58, bright = 0.8 } }, away = { offset = 520, scale = 0.44 } },
		floor = { top = 420, size = Vector2.new(520, 70) },
		ledge = { left = 74, right = 74, top = 456, height = 12 },
		arrows = { top = 238, size = 52, lip = 8, inset = 14, icon = 30 },
		cta = { top = 478, size = Vector2.new(284, 66), lip = 11, radius = 22, price = 32, waitPrice = 26, small = 14, icon = 48, more = 11, info = 24, lockInfo = 18, infoIcon = 36 },
		compare = { right = 172, top = 488, size = Vector2.new(240, 38), text = 14, big = 18 },
		hint = { left = 176, top = 486, width = 250, height = 36, text = 12, align = Enum.TextXAlignment.Left },
		grid = { left = 26, top = 86, gapX = 15, gapY = 26, hint = { left = 30, bottom = 14, text = 12 } },
	},
	compact = {
		window = Vector2.new(1109, 506),
		drop = 4,
		meter = { x = 404, y = 20, slot = 21, gap = 5, padX = 9, padY = 6, label = 12, labelY = -16, countText = 26, countSmall = 17, countHeight = 36, completeText = 19, completeShift = 0 },
		wallet = { right = 22, top = 84, height = 46, padLeft = 50, padRight = 18, text = 26, icon = 56, iconAt = Vector2.new(-10, -12), note = "HUSS POWER", noteSize = 15, hideInGrid = true },
		key = { right = 76, top = 6, size = Vector2.new(66, 54), radius = 16 },
		cards = { top = 62, right = 270, neighbours = { { offset = 214, scale = 0.72, bright = 0.88 } }, away = { offset = 330, scale = 0.5 } },
		floor = { top = 404, size = Vector2.new(520, 70) },
		ledge = { left = 96, right = 366, top = 440, height = 12 },
		arrows = { top = 206, size = 66, lip = 8, left = 14, right = 286, icon = 38 },
		cta = { right = 18, top = 338, size = Vector2.new(242, 92), lip = 12, radius = 22, price = 36, waitPrice = 28, small = 17, icon = 48, more = 15, info = 25, lockInfo = 18, infoIcon = 36 },
		compare = { right = 22, top = 156, size = Vector2.new(234, 74), radius = 20, text = 17, big = 22, min = 15 },
		hint = { right = 22, top = 246, width = 234, height = 60, text = 15, align = Enum.TextXAlignment.Center },
		glyph = 15, -- the gamepad's key caps
		-- The board has top 74 and rows 22 apart, which puts the second row's lip 9 past the window's
		-- inside edge: rows 13 apart keep it in.
		grid = { left = 22, top = 74, gapX = 11, gapY = 13 },
	},
}
BallCollection.LAYOUTS = LAYOUTS

local FIT = Windows.FIT

-- The lines the screen writes (its own copy; the numbers in them are the game's).
local HINT = "Every ball multiplies every HUSS. Your best one is always in your hands."
local GRID_HINT = "Pick any ball to see it up close."

-- ---- state -----------------------------------------------------------------------------------------
local ui = nil -- what is built while the window is open
local selected = 1 -- the ball shown in the showcase
local view = "show" -- "show" | "grid"
local gridFocus = 1 -- the gamepad's card in the grid
local busy = false -- the buy sequence is playing in this window (Windows.busy(): a request is out)
local refusalToken = 0 -- the latest refusal shown on the comparison line
local refusal = nil -- { text, untilClock } while the server's answer is showing
local connections = {}
local idleTweens = {}
local idleKey = nil -- what the idle motion is running for
local parentFrame = nil
local registerLabNames -- the classic panel's lab names, for this window (below)

BallCollection.isOpen = false

local function owned(): number
	return State.get("ball") or 1
end

local function power(): number
	return State.get("power") or 0
end

-- The LOCK IN level a ball needs before it can be bought, when this player has not reached it (its tier,
-- Config.tierOf; ShopService refuses it below), or nil.
local function tierNeeded(index: number): number?
	local ball = Config.Balls[index]
	if ball and Formulas.tierLocked(ball, State.get("rebirths") or 0) then
		return Config.tierOf(ball)
	end
	return nil
end

local function stateOf(index: number): string
	local best = owned()
	if index < best then
		return "owned"
	elseif index == best then
		return "inHand"
	elseif index == best + 1 and not tierNeeded(index) then
		return "next"
	end
	return "locked"
end

-- What a locked card's strip says: its tier ("LOCK IN 1") while that is what holds it back, else its price.
local function lockedPrice(index: number): string
	local tier = tierNeeded(index)
	return tier and ("LOCK IN " .. tier) or Format.number(Config.Balls[index].cost)
end

local function canBuy(index: number): boolean
	local ball = Config.Balls[index]
	return stateOf(index) == "next" and ball ~= nil and power() >= ball.cost
end

-- Where the collection opens: the next ball to buy, or the ball in hand when everything is owned.
function BallCollection.opensOn(): number
	return math.min(owned() + 1, COUNT)
end

local function stopIdle()
	idleKey = nil
	for _, tween in idleTweens do
		tween:Cancel()
	end
	table.clear(idleTweens)
end

local function loop(instance, info: TweenInfo, goal)
	local tween = TweenService:Create(instance, info, goal)
	tween:Play()
	table.insert(idleTweens, tween)
	return tween
end

function BallCollection.place()
	return Windows.place(LAYOUTS)
end

-- ---- building ---------------------------------------------------------------------------------------

local function ballFrame(index: number)
	return F.balls[index] or F.balls[1]
end

local function artOf(index: number)
	return function(image)
		return Art.apply(image, "ball", index)
	end
end

-- The big button: BUY with the price, the price on grey with how much more is needed, and three plates
-- that are not buttons: OWNED (white), IN YOUR HANDS (blue), BUY <the ball before it> FIRST (dark)
-- (tokens.json `collection.states`; Windows.action).
local function buildAction(parent: GuiObject, layout, origin: Vector2, z: number, onPress)
	return Windows.action(parent, layout.cta, origin, z, "BallsAction", onPress, layout.glyph)
end
local arrowButton = Windows.arrow

-- ---- the views --------------------------------------------------------------------------------------

local render -- below

local function select(index: number, how: string?)
	index = math.clamp(index, 1, COUNT)
	if index ~= selected then
		refusal = nil
	end
	local moved = index ~= selected
	selected = index
	if ui then
		ui.place(moved and (how or "step") or nil)
		render()
	end
end

local function setView(kind: string, animate: boolean?)
	if view == kind and not animate then
		return
	end
	view = kind
	if not ui then
		return
	end
	ui.showView(animate ~= false)
	render()
end

-- Builds the window for the current layout inside `parent` (the Panels backdrop).
local function build(parent: GuiObject)
	local place = BallCollection.place()
	local layout = place.layout
	local compact = place.kind == "compact"
	local z = 31
	local windowSize: Vector2 = layout.window
	local win, fitFrame, inside = Windows.shell(parent, place, {
		Name = "BallCollection",
		Title = "BASKETBALLS",
		Icon = "ball",
		TitleColor = "orange",
		OnClose = function()
			Panels.close()
		end,
	})
	local face = win.face
	local touchK = place.touchK

	local built = { win = win, fit = fitFrame, inside = inside, fitting = place, layout = layout, compact = compact, cards = {}, grid = {} }

	-- Header: the meter, the wallet, the grid key (and its hairline).
	local m = layout.meter
	local meter = Foil.meter({
		Count = COUNT,
		Slot = m.slot,
		Gap = m.gap,
		PadX = m.padX,
		PadY = m.padY,
		Label = m.label,
		LabelY = m.labelY,
		CountText = m.countText,
		CountSmall = m.countSmall,
		CountHeight = m.countHeight,
		CompleteText = m.completeText,
		ZIndex = z + 20,
		Parent = face,
		OnSlot = function(index)
			select(index, "jump")
			setView("show")
		end,
	})
	meter.frame.Position = UDim2.fromOffset(m.x, m.y)
	built.meter = meter
	local wl = layout.wallet
	local wallet, walletValue = Foil.wallet({ Height = wl.height, Text = Format.number(power()), Note = wl.note, NoteSize = wl.noteSize, TextSize = wl.text, IconSize = wl.icon, IconAt = wl.iconAt, PadLeft = wl.padLeft, PadRight = wl.padRight, ZIndex = z + 20, Parent = face })
	wallet.AnchorPoint = Vector2.new(1, 0)
	wallet.Position = UDim2.new(1, -wl.right - Foil.WALLET.border, 0, wl.top + Foil.WALLET.border)
	built.wallet, built.walletValue = wallet, walletValue
	local k = layout.key
	local keySize = place.touch and Vector2.new(math.max(k.size.X, FIT.touchKey.X), math.max(k.size.Y, FIT.touchKey.Y)) * touchK or k.size
	local keyCentre = Vector2.new(inside.X - k.right - k.size.X / 2, k.top + k.size.Y / 2)
	local key, setKeyGlyph = Foil.key({ Name = "BallsView", Size = keySize, Radius = k.radius, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(keyCentre.X, keyCentre.Y + Foil.KEY.lip / 2), ZIndex = z + 20, Parent = face }, function()
		setView(view == "grid" and "show" or "grid", true)
	end)
	built.key, built.setKeyGlyph = key, setKeyGlyph
	built.keyGlyph = Foil.glyph(key, "Y", UDim2.new(0, 0, 0, 0), z + 26, layout.glyph)
	if layout.separator and not place.touch then
		local s = layout.separator
		Foil.separator(face, UDim2.fromOffset(inside.X - s.right - 2, s.top), s.height, z + 20)
	end
	built.closeGlyph = Foil.glyph(win.close, "B", UDim2.new(0, 2, 0, 2), z + 30, layout.glyph)

	-- The showcase: the stage (floor, ledge, arrows, the line, the button, the hint) in one group so
	-- the view can fade, and each card in its own (its brightness and fade).
	local showcase = Kit.frame({ Name = "Showcase", Size = UDim2.fromScale(1, 1), ZIndex = z + 2, Parent = face })
	local stage = Kit.make("CanvasGroup", { Name = "Stage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = z + 2, Parent = showcase })
	local cardsArea = layout.cards
	local stageWidth = inside.X - (cardsArea.right or 0)
	local centreX = stageWidth / 2
	Foil.floorGlow(stage, UDim2.fromOffset(centreX, layout.floor.top + layout.floor.size.Y / 2), layout.floor.size, z + 2)
	local ledge = layout.ledge
	Foil.ledge({ Position = UDim2.fromOffset(ledge.left, ledge.top), Size = Vector2.new(inside.X - ledge.left - ledge.right, ledge.height), ZIndex = z + 3, Parent = stage })
	local cardsFrame = Kit.frame({ Name = "Cards", Size = UDim2.fromScale(1, 1), ZIndex = z + 4, Parent = showcase })
	-- The showcase's cards are built when they come into view and dropped when they leave it
	-- (only the middle one and its neighbours are ever seen).
	local function makeCard(index: number)
		local ball = Config.Balls[index]
		local card = Foil.card({
			Kind = "featured",
			Compact = compact,
			Canvas = true,
			Frame = ballFrame(index),
			Number = index,
			Of = COUNT,
			Name = ball.name,
			Multiplier = Foil.mult(ball.mult),
			Flavour = ball.desc,
			Art = artOf(index),
			Fallback = Theme.ballSwatch[index],
			ZIndex = z + 4,
			Parent = cardsFrame,
			OnClick = function()
				if index ~= selected and not Windows.swiped() then
					select(index, "step")
				end
			end,
		})
		card.group.Name = "Card_" .. index
		card.refreshArt()
		local scale = Kit.scaleOf(card.group)
		card.scale = scale
		-- The pointer on a card that is not the middle one: it lifts, tilts, and the light crosses it.
		card.button.MouseEnter:Connect(function()
			if index == selected or Motion.reduced() then
				return
			end
			local hover = Motion.cardHover
			card.hover = {
				Kit.tween(card.body, hover.time, { Position = UDim2.fromOffset(0, -hover.lift) }, Enum.EasingStyle.Back),
				Kit.tween(card.group, hover.time, { Rotation = hover.tilt }, Enum.EasingStyle.Back),
			}
			card.sweep(hover.sweep)
		end)
		card.button.MouseLeave:Connect(function()
			if index == selected then
				return -- the middle card stands still (place() put it straight)
			end
			card.hover = {
				Kit.tween(card.body, Motion.hover.out, { Position = UDim2.new() }),
				Kit.tween(card.group, Motion.hover.out, { Rotation = 0 }),
			}
		end)
		built.cards[index] = card
		return card
	end
	local cardBottom = cardsArea.top + Foil.CARD.featured.size.Y
	-- Where card `index` stands when `around` (default: the selected ball) is in the middle.
	local range = #cardsArea.neighbours
	local function slotOf(index: number, around: number?)
		local d = index - (around or selected)
		local spec = cardsArea.neighbours[math.abs(d)]
		if d == 0 then
			return { x = centreX, scale = 1, bright = 1, alpha = 0, z = 6 }
		elseif spec then
			return { x = centreX + (d < 0 and -spec.offset or spec.offset), scale = spec.scale, bright = spec.bright, alpha = 0, z = 6 - math.abs(d) }
		end
		local away = cardsArea.away
		return { x = centreX + (d < 0 and -away.offset or away.offset), scale = away.scale, bright = 0.8, alpha = 1, z = 1 }
	end
	built.viewAlpha = { show = 0, grid = 1 }
	local function applyAlpha(card, alpha)
		card.alpha = alpha
		local viewAlpha = built.viewAlpha.show
		card.group.GroupTransparency = 1 - (1 - alpha) * (1 - viewAlpha)
		card.group.Visible = card.group.GroupTransparency < 0.995
	end
	built.applyAlpha = applyAlpha
	-- Places every card (how: nil = at once, "step" = the carousel spring, "jump" = the same).
	-- Drops the cards that stand nowhere visible (after a step has finished moving them away).
	local function dropHidden()
		if built ~= ui then
			return
		end
		for index, card in built.cards do
			if math.abs(index - selected) > range then
				card.group:Destroy()
				built.cards[index] = nil
			end
		end
	end
	function built.place(how: string?)
		local reduced = Motion.reduced()
		local spec = Motion.carouselStep
		local time = reduced and spec.reduced or spec.time
		local previous = built.shownAt
		for index = math.max(1, selected - range), math.min(COUNT, selected + range) do
			if not built.cards[index] then
				local card = makeCard(index)
				-- A card arriving comes from where it stood out of sight beside the old middle one.
				local from = slotOf(index, how and previous or selected)
				card.group.Position = UDim2.fromOffset(from.x, cardBottom)
				card.group.GroupColor3 = Color3.new(from.bright, from.bright, from.bright)
				card.scale.Scale = from.scale
				applyAlpha(card, how and previous and from.alpha or 0)
			end
		end
		built.shownAt = selected
		built.dropAt = os.clock() + (how and time or 0)
		if how then
			task.delay(time + 0.05, function()
				if os.clock() >= built.dropAt then
					dropHidden()
				end
			end)
		end
		for index, card in built.cards do
			local slot = slotOf(index)
			card.group.ZIndex = z + 4 + slot.z
			local goal = { Position = UDim2.fromOffset(slot.x, cardBottom), GroupColor3 = Color3.new(slot.bright, slot.bright, slot.bright) }
			if how then
				card.group.Visible = true
				local info = TweenInfo.new(time, reduced and Enum.EasingStyle.Quad or spec.style, Enum.EasingDirection.Out)
				TweenService:Create(card.group, info, goal):Play()
				TweenService:Create(card.scale, info, { Scale = slot.scale }):Play()
				local from = card.alpha or 0
				local target = slot.alpha
				card.alpha = target
				if from ~= target then
					local value = Instance.new("NumberValue")
					value.Value = from
					value.Changed:Connect(function(v)
						applyAlpha(card, v)
					end)
					local fade = TweenService:Create(value, TweenInfo.new(time * 0.6), { Value = target })
					fade.Completed:Connect(function()
						value:Destroy()
					end)
					fade:Play()
				else
					applyAlpha(card, target)
				end
			else
				card.group.Position = goal.Position
				card.group.GroupColor3 = goal.GroupColor3
				card.scale.Scale = slot.scale
				applyAlpha(card, slot.alpha)
			end
			-- A hover's tweens would fight the step: stop them, then stand the card straight.
			for _, tween in card.hover or {} do
				tween:Cancel()
			end
			card.hover = nil
			card.body.Position = UDim2.new()
			card.group.Rotation = 0
		end
		if not how then
			dropHidden()
		end
		if how and not reduced then
			-- The new middle card's picture drops in with a squash, and the light crosses it.
			local card = built.cards[selected]
			local arrive = Motion.featuredArrives
			local holder = card.artHolder
			local rest = card.artRest
			local size = card.artSize
			holder.Position = rest - UDim2.fromOffset(0, arrive.drop)
			holder.Size = UDim2.fromOffset(size.X.Offset * arrive.from.X, size.Y.Offset * arrive.from.Y)
			local first = TweenService:Create(holder, TweenInfo.new(arrive.time * arrive.landAt, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = rest + UDim2.fromOffset(0, 4), Size = UDim2.fromOffset(size.X.Offset * arrive.land.X, size.Y.Offset * arrive.land.Y) })
			first.Completed:Connect(function()
				TweenService:Create(holder, TweenInfo.new(arrive.time * (1 - arrive.landAt), Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = rest, Size = size }):Play()
			end)
			first:Play()
			card.sweep(Motion.cardHover.sweep)
		end
	end

	-- Arrows.
	local ar = layout.arrows
	local arrowSize = place.touch and math.floor(math.max(ar.size, FIT.touch) * touchK + 0.5) or ar.size
	local leftX = (ar.left or ar.inset) + ar.size / 2
	local rightX = inside.X - (ar.right or ar.inset) - ar.size / 2
	local arrowY = ar.top + ar.size / 2
	built.prev, built.prevGlyph = arrowButton(stage, "BallsPrev", Vector2.new(leftX, arrowY), arrowSize, ar.lip, math.floor(ar.icon * arrowSize / ar.size), true, z + 30, function()
		select(selected - 1, "step")
	end, layout.glyph)
	built.next, built.nextGlyph = arrowButton(stage, "BallsNext", Vector2.new(rightX, arrowY), arrowSize, ar.lip, math.floor(ar.icon * arrowSize / ar.size), false, z + 30, function()
		select(selected + 1, "step")
	end, layout.glyph)
	-- The comparison line and the hint.
	local cp = layout.compare
	local comparePosition = compact and UDim2.new(1, -cp.right - cp.size.X, 0, cp.top) or UDim2.fromOffset(centreX - cp.right - cp.size.X, cp.top)
	local plate, compareText = Foil.plate({ Name = "Compare", Position = comparePosition + UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(cp.size.X - 6, cp.size.Y - 6), Radius = cp.radius and cp.radius - 3 or nil, TextSize = cp.text, MinTextSize = cp.min, ZIndex = z + 6, Parent = stage })
	built.compare, built.compareText = plate, compareText
	local hn = layout.hint
	local hintPosition = compact and UDim2.new(1, -hn.right - hn.width, 0, hn.top) or UDim2.fromOffset(centreX + hn.left, hn.top)
	Kit.text({ Name = "Hint", Position = hintPosition, Size = UDim2.fromOffset(hn.width, hn.height), Font = Theme.fontBody, Text = HINT, TextSize = hn.text, TextColor3 = F.hint, TextWrapped = true, TextXAlignment = hn.align, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = z + 6, Parent = stage })
	-- The big button.
	local ct = layout.cta
	local ctaOrigin = compact and Vector2.new(inside.X - ct.right - ct.size.X, ct.top) or Vector2.new(centreX - ct.size.X / 2 - 4, ct.top)
	built.action = buildAction(stage, layout, ctaOrigin, z + 8, function()
		BallCollection.press()
	end)
	built.showcase, built.stage = showcase, stage

	-- The grid: all twelve, no scrolling.
	local gridView = Kit.make("CanvasGroup", { Name = "Grid", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, GroupTransparency = 1, Visible = false, ZIndex = z + 3, Parent = face })
	local gl = layout.grid
	local gridSpec = Foil.cardSpec("grid", compact)
	-- The grid's cards exist only while the grid is in view (built when it opens, dropped when the
	-- showcase is back).
	function built.makeGrid()
		if next(built.grid) then
			return
		end
		for index, ball in Config.Balls do
			local col, row = (index - 1) % 6, math.floor((index - 1) / 6)
			local card = Foil.card({
				Kind = "grid",
				Compact = compact,
				Frame = ballFrame(index),
				Number = index,
				Of = COUNT,
				Name = ball.name,
				Multiplier = Foil.mult(ball.mult),
				Art = artOf(index),
				Fallback = Theme.ballSwatch[index],
				ZIndex = z + 4,
				Parent = gridView,
				OnClick = function()
					gridFocus = index
					select(index, nil)
					setView("show", true)
				end,
			})
			card.group.Name = "Grid_" .. index
			card.group.Position = UDim2.fromOffset(gl.left + col * (gridSpec.size.X + gl.gapX) + gridSpec.size.X / 2, gl.top + row * (gridSpec.size.Y + gl.gapY) + gridSpec.size.Y)
			card.rest = card.group.Position
			card.refreshArt()
			card.button.MouseEnter:Connect(function()
				if Motion.reduced() then
					return
				end
				local hover = Motion.cardHover
				card.group.ZIndex = z + 8
				Kit.tween(card.body, hover.time, { Position = UDim2.fromOffset(0, -hover.gridLift) }, Enum.EasingStyle.Back)
				Kit.tween(card.group, hover.time, { Rotation = hover.gridTilt }, Enum.EasingStyle.Back)
				card.sweep(hover.sweep)
			end)
			card.button.MouseLeave:Connect(function()
				card.group.ZIndex = z + 4
				Kit.tween(card.body, Motion.hover.out, { Position = UDim2.new() })
				Kit.tween(card.group, Motion.hover.out, { Rotation = 0 })
			end)
			built.grid[index] = card
		end
	end
	function built.dropGrid()
		for index, card in built.grid do
			card.group:Destroy()
			built.grid[index] = nil
		end
	end
	if gl.hint then
		Kit.text({ Name = "Hint", Position = UDim2.new(0, gl.hint.left, 1, -gl.hint.bottom - gl.hint.text - 2), Size = UDim2.fromOffset(400, gl.hint.text + 2), Font = Theme.fontBody, Text = GRID_HINT, TextSize = gl.hint.text, TextColor3 = F.hint, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 4, Parent = gridView })
	end
	built.gridView = gridView

	-- The fly-up (a buy) and the confetti (the set complete) go here: inside the window, clipped by it.
	built.overlay = Kit.frame({ Name = "Moments", Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = z + 40, Parent = face })

	-- Showcase <-> grid: a short cross-fade (reduced: the shorter plain one).
	function built.showView(animate: boolean)
		local time = Motion.reduced() and Motion.reducedChange.time or Motion.viewSwitch.time
		if not animate then
			time = 0
		end
		local toGrid = view == "grid"
		if toGrid then
			built.makeGrid()
			render()
		elseif not next(built.cards) then
			built.shownAt = nil
			built.place(nil)
			render()
		end
		gridView.Visible = true
		showcase.Visible = true
		local from = built.viewAlpha.show
		local target = toGrid and 1 or 0
		local function apply(alpha)
			built.viewAlpha.show = alpha
			stage.GroupTransparency = alpha
			gridView.GroupTransparency = 1 - alpha
			for _, card in built.cards do
				applyAlpha(card, card.alpha or 0)
			end
		end
		win.setSpotlight(toGrid and 0.35 or 1, time)
		local wallet = layout.wallet
		if wallet.hideInGrid then
			built.wallet.Visible = not toGrid
		end
		-- The view that has gone is dropped, not kept laid out behind the other.
		local function settle()
			if built ~= ui then
				return
			end
			showcase.Visible = view ~= "grid"
			gridView.Visible = view == "grid"
			if view == "grid" then
				for index, card in built.cards do
					card.group:Destroy()
					built.cards[index] = nil
				end
				built.shownAt = nil
			else
				built.dropGrid()
			end
		end
		if time <= 0 then
			apply(target)
			settle()
			return
		end
		local value = Instance.new("NumberValue")
		value.Value = from
		value.Changed:Connect(apply)
		local tween = TweenService:Create(value, TweenInfo.new(time), { Value = target })
		tween.Completed:Connect(function()
			value:Destroy()
			settle()
		end)
		tween:Play()
		if toGrid and not Motion.reduced() then
			-- The grid's cards deal in, left to right, rising.
			local deal = Motion.dealIn
			local stagger = math.min(deal.stagger, (deal.within - deal.time) / (COUNT - 1))
			for index, card in built.grid do
				card.group.Position = card.rest + UDim2.fromOffset(0, deal.rise)
				TweenService:Create(card.group, TweenInfo.new(deal.time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, (index - 1) * stagger), { Position = card.rest }):Play()
			end
		end
	end

	built.setKeyGlyph(view == "grid" and "cards" or "grid")
	return built
end

-- ---- what everything says --------------------------------------------------------------------------

local function compareLine(index: number): string
	local ball = Config.Balls[index]
	local hand = Config.Balls[owned()]
	local state = stateOf(index)
	local better = F.better:ToHex()
	local big = ui and ui.layout.compare.big or 18
	if state == "inHand" then
		return string.format('In your hands now: <font color="#%s" size="%d">%s</font>', better, big, Foil.mult(ball.mult))
	elseif state == "owned" then
		return string.format('%s <font transparency="0.4">·</font> you carry %s now', Foil.mult(ball.mult), Foil.mult(hand.mult))
	end
	return string.format('%s in hand <font transparency="0.4">»</font> <font color="#%s" size="%d">%s</font> %sx the HUSS', Foil.mult(hand.mult), better, big, Foil.mult(ball.mult), Format.number(ball.mult / hand.mult))
end

local lastRender = nil
function render()
	if not ui then
		return
	end
	local best = owned()
	local wallet = power()
	-- Nothing visible changed (a power tick that crosses no price): only the wallet.
	local signature = table.concat({ tostring(ui), best, State.get("rebirths") or 0, selected, view, gridFocus, tostring(Windows.gamepad()), tostring(Motion.reduced()), tostring(canBuy(best + 1)), tostring(refusal and os.clock() < refusal.untilClock), next(ui.cards) and "c" or "-", next(ui.grid) and "g" or "-", Format.number(math.max(0, (Config.Balls[selected] and Config.Balls[selected].cost or 0) - wallet)) }, "|")
	if signature == lastRender then
		ui.walletValue.Text = Format.number(wallet)
		return
	end
	lastRender = signature
	ui.walletValue.Text = Format.number(wallet)
	ui.meter.set(best, canBuy(best + 1), selected)
	local m = ui.layout.meter
	ui.meter.frame.Position = UDim2.fromOffset(m.x - (best >= COUNT and m.completeShift or 0), m.y)
	for index, card in ui.cards do
		local state = stateOf(index)
		card.setState(state, { can = canBuy(index), price = state == "locked" and lockedPrice(index) or Format.number(Config.Balls[index].cost), featured = index == selected })
		card.setPicked(index == selected)
		card.setFocus(index == selected and view == "show" and Windows.gamepad())
	end
	for index, card in ui.grid do
		local state = stateOf(index)
		card.setState(state, { can = canBuy(index), price = state == "locked" and lockedPrice(index) or Format.number(Config.Balls[index].cost) })
		card.setPicked(index == selected)
		card.setFocus(index == gridFocus and view == "grid" and Windows.gamepad())
	end
	ui.setKeyGlyph(view == "grid" and "cards" or "grid")
	Kit.setChunky(ui.prev, { Enabled = selected > 1, Color = "blue" })
	Kit.setChunky(ui.next, { Enabled = selected < COUNT, Color = "blue" })
	ui.compareText.Text = (refusal and os.clock() < refusal.untilClock) and refusal.text or compareLine(selected)
	local ball = Config.Balls[selected]
	local state = stateOf(selected)
	if state == "next" and canBuy(selected) then
		ui.action.set("buy", { price = Format.number(ball.cost) })
	elseif state == "next" then
		ui.action.set("wait", { price = Format.number(ball.cost), more = Format.number(ball.cost - wallet) .. " MORE HUSS POWER TO GO" })
	elseif state == "owned" then
		ui.action.set("plate", { tint = "white", icon = "check", text = "OWNED" })
	elseif state == "inHand" then
		ui.action.set("plate", { tint = "blue", text = "IN YOUR HANDS" })
	elseif tierNeeded(selected) then
		ui.action.set("plate", { tint = "dark", icon = "locked", font = "ui", text = "LOCK IN " .. tierNeeded(selected) })
	else
		ui.action.set("plate", { tint = "dark", icon = "locked", font = "ui", text = "BUY " .. string.upper(Config.Balls[selected - 1].name) .. " FIRST" })
	end
	-- Gamepad glyphs.
	local pad = Windows.gamepad()
	ui.action.glyph.Visible = pad and ui.action.isButton == true
	ui.keyGlyph.Visible = pad
	ui.closeGlyph.Visible = pad
	ui.prevGlyph.Visible = pad
	ui.nextGlyph.Visible = pad
	-- What moves by itself: only the ball you can buy, while it is in the middle (Motion.idle).
	-- (Started again only when what moves changes: a refresh must not restart a bob or a turn.)
	local idleOn = not Motion.reduced() and view == "show" and state == "next" and canBuy(selected)
	local key = idleOn and (selected .. ":" .. tostring(ui)) or nil
	if key == idleKey then
		return
	end
	stopIdle()
	idleKey = key
	if idleOn then
		local idle = Motion.idle
		local card = ui.cards[selected]
		loop(card.rays, TweenInfo.new(idle.raysTurn, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = card.rays.Rotation + 360 })
		loop(card.float, TweenInfo.new(idle.bobPeriod / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromOffset(0, -idle.bobDistance) })
		for _, stroke in card.halo do
			loop(stroke, TweenInfo.new(idle.ringBreath / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = Foil.HALO.breath })
		end
		ui.action.sweepEvery(idle.sweepEvery, idle.sweepDelay)
		table.insert(idleTweens, { Cancel = function()
			card.float.Position = UDim2.new()
			for _, stroke in card.halo do
				stroke.Transparency = Foil.HALO.transparency
			end
			if ui then
				ui.action.sweepEvery(nil)
			end
		end })
	end
end

-- ---- buying -----------------------------------------------------------------------------------------

-- Presses the big button: buys the ball in the middle if it is the next one (and asks the server even
-- when it looks unaffordable: the server's own message says why not). Plates do nothing.
function BallCollection.press()
	if not ui or busy or Windows.busy() then
		return false
	end
	local index = selected
	if stateOf(index) ~= "next" then
		return false
	end
	local window = ui -- the window this press belongs to
	local before = owned()
	busy = true
	local ok, message = Windows.request("buyBall", {}, function()
		return owned() > before
	end)
	if ui ~= window then
		-- Closed, reopened or built again meanwhile: the window now open draws what is true and plays
		-- nothing of this press; no lock is left behind for a window that is gone.
		busy = false
		lastRender = nil
		render()
		return ok
	end
	if not ok then
		busy = false
		if message then
			-- The server's answer is shown in the window, where the eye is (a toast would be under it).
			refusal = { text = string.format('<font color="#%s">%s</font>', F.refusal:ToHex(), message), untilClock = os.clock() + Motion.refusal.hold }
			lastRender = nil
			render()
			refusalToken += 1
			local token = refusalToken
			task.delay(Motion.refusal.hold, function()
				if token == refusalToken and ui then
					lastRender = nil
					render()
				end
			end)
			Windows.refuse(ui.action)
		end
		return false
	end
	Audio.play("shimmer")
	if owned() <= before then
		-- The answer was yes but the state has not arrived: draw what is true and play nothing.
		busy = false
		render()
		return true
	end
	local ball = Config.Balls[index]
	busy = false
	render()
	busy = true
	if ui.cards[index] then
		Windows.popCard(ui.cards[index])
	end
	if ui.cards[index - 1] then
		Foil.stampSeal(ui.cards[index - 1])
	end
	ui.meter.tick()
	Windows.flyUp(ui.overlay, ui.action.holder, Foil.mult(ball.mult) .. "!")
	if owned() >= COUNT then
		-- The set is complete: the hairline brightens, one burst of gold, no popup.
		ui.win.setHairline(true, Motion.complete.hairline)
		Foil.confetti(ui.overlay, 90, ui.inside)
		busy = false
	else
		task.delay(Motion.buy.advanceAfter, function()
			if ui ~= window then
				return
			end
			busy = false
			if selected == index then
				select(owned() + 1, "step")
			else
				render()
			end
		end)
	end
	return true
end

-- ---- input ------------------------------------------------------------------------------------------

local unbind = nil

local function step(dx: number, dy: number)
	if view == "grid" then
		gridFocus = math.clamp(gridFocus + dx + 6 * dy, 1, COUNT)
		render()
	elseif dx ~= 0 then
		select(selected + dx, "step")
	end
end

local function bindInput()
	unbind = Windows.bind({
		browse = step,
		primary = function()
			if view == "grid" then
				select(gridFocus, nil)
				setView("show", true)
			elseif ui and ui.action.button.Visible then
				Windows.pressButton(ui.action.button, BallCollection.press)
			end
		end,
		view = function()
			if view == "show" then
				gridFocus = selected
			end
			setView(view == "grid" and "show" or "grid", true)
		end,
		area = function()
			return ui and view == "show" and ui.win.face or nil
		end,
		swipe = function(direction)
			if ui and view == "show" then
				select(selected + direction, "step")
			end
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

local function unbindInput()
	if unbind then
		unbind()
		unbind = nil
	end
end

-- ---- open and close (Panels) ------------------------------------------------------------------------

local function destroy()
	stopIdle()
	if ui then
		ui.meter.stop()
		ui.fit:Destroy()
		ui = nil
	end
end

local function rebuild()
	if not BallCollection.isOpen or not parentFrame then
		return
	end
	destroy()
	ui = build(parentFrame)
	ui.place(nil)
	ui.showView(false)
	render()
end

-- Opens the window in `parent` (Panels' backdrop). Panels dims the screen and keeps the queue.
function BallCollection.open(parent: GuiObject)
	parentFrame = parent
	BallCollection.isOpen = true
	lastRender = nil
	selected = BallCollection.opensOn()
	gridFocus = selected
	view = "show"
	destroy()
	ui = build(parent)
	ui.place(nil)
	ui.showView(false)
	render()
	Windows.openMotion(ui.win)
	if not Motion.reduced() then
		-- The cards deal in, left to right, rising.
		local deal = Motion.dealIn
		local order = 0
		local first = math.max(1, selected - 2)
		for index = first, math.min(COUNT, selected + 2) do
			local card = ui.cards[index]
			if card and card.group.Visible then
				local rest = card.group.Position
				card.group.Position = rest + UDim2.fromOffset(0, deal.rise)
				local alpha = card.alpha or 0
				ui.applyAlpha(card, 1)
				local delay = order * deal.stagger
				TweenService:Create(card.group, TweenInfo.new(deal.time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay), { Position = rest }):Play()
				local value = Instance.new("NumberValue")
				value.Value = 1
				value.Changed:Connect(function(v)
					if ui then
						ui.applyAlpha(card, v)
					end
				end)
				local fade = TweenService:Create(value, TweenInfo.new(deal.time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay), { Value = alpha })
				fade.Completed:Connect(function()
					value:Destroy()
				end)
				fade:Play()
				order += 1
			end
		end
	end
	bindInput()
	registerLabNames()
	-- A new screen size (a device in the lab, a rotated tablet): built again for it.
	table.insert(connections, Hud.elements().root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		task.defer(rebuild)
	end))
	if owned() >= COUNT then
		ui.win.setHairline(true)
	end
	GuiService.SelectedObject = nil
end

-- Closes: to 94% and gone (Motion.windowClose), or at once when reduced. Returns how long it takes.
function BallCollection.close(): number
	BallCollection.isOpen = false
	unbindInput()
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
	busy = false -- the sequence belonged to that window (a request still out keeps Windows.busy())
	return Windows.closeMotion(closing.win, closing.fit, function()
		closing.meter.stop()
	end)
end

-- ---- for the UI lab ---------------------------------------------------------------------------------

function BallCollection.setView(kind: string)
	setView(kind == "grid" and "grid" or "show", true)
	return view
end

function BallCollection.select(index: number)
	select(index, "step")
	return selected
end

-- Shows the art again (a dev preview arrived through Art.override).
function BallCollection.refreshArt()
	if not ui then
		return
	end
	for _, card in ui.cards do
		card.refreshArt()
	end
	for _, card in ui.grid do
		card.refreshArt()
	end
end

-- The complete moment, for the lab's captures (no purchase).
function BallCollection.celebrate()
	if not ui then
		return false
	end
	ui.win.setHairline(true, Motion.complete.hairline)
	Foil.confetti(ui.overlay, 90, ui.inside)
	return true
end

function BallCollection.info(): string
	if not ui then
		return "closed"
	end
	local place = ui.fitting
	return string.format("open | %s layout | fit %.3f | touch %s (controls x%.2f) | view %s | ball %d (%s) | owned %d | power %s | action %s", place.kind, place.fit, tostring(place.touch), place.touchK, view, selected, stateOf(selected), owned(), Format.number(power()), tostring(ui.action.form))
end

function BallCollection.window()
	return ui
end

-- The classic panel's lab names (BuyBall_<n>): the showcase goes to ball n and presses its button.
function registerLabNames()
	for index = 1, COUNT do
		Kit.registry["BuyBall_" .. index] = function()
			if not ui then
				return
			end
			if selected ~= index then
				select(index, nil)
			end
			task.spawn(BallCollection.press)
		end
	end
end

-- Under the Glaze look the BALLS button opens this window; under classic, the BALLS panel as before.
function BallCollection.init()
	Panels.registerWindow("balls", {
		looks = { glaze = true },
		backdrop = Theme.foil.backdrop,
		open = BallCollection.open,
		close = BallCollection.close,
		refresh = function()
			if not busy then
				render()
			end
		end,
	})
end

return BallCollection
