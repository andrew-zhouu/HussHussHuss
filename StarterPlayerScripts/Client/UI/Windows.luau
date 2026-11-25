-- Windows: the machinery every large window shares (UI Overhaul 2.0), the Foil ones (Basketballs, Moves,
-- LOCK IN) and the Glaze ones (Upgrades, Shop, Settings, Rewards, Venues), so that every window fits a
-- screen and takes input the same way: how a window fits the screen and which layout it gets
-- (tokens.json `windows`), its shell and its open and close, the big action button in all its forms, the
-- round arrows, one server request at a time (Windows.request), the gamepad, keyboard and touch bindings
-- (bound only while a window is open, with Roblox's reduced-motion setting), and the moments (a number
-- flying up, a card's pop, the head-shake of a refusal). A window's parts are its mode's: Foil.luau or
-- Glaze.luau (each has `window` and `WINDOW`).

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Foil = require(script.Parent.Foil)
local Hud = require(script.Parent.Hud)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Theme = require(script.Parent.Theme)

local Windows = {}

local F = Theme.foil
local G = Theme.glaze
local INK = Theme.ink
local WHITE = Color3.new(1, 1, 1)

-- How a window fits the screen (tokens.json `windows`): the wide layout from a canvas of 1180 x 640,
-- a margin all round (more on a TV), never scaled up; touch controls keep their size.
Windows.FIT = { wideFrom = Vector2.new(1180, 640), margin = 12, marginTV = 36, touch = 66, touchKey = Vector2.new(66, 54), touchMax = 1.15 }
local FIT = Windows.FIT
Windows.SWIPE = 36 -- design pixels a finger must travel to browse
Windows.DRAG = 14 -- design pixels a touch must move to be a drag, not a press

Windows.DRAG_LIFETIME = 1.5 -- seconds a drag counts after its last movement if its end never arrives

function Windows.gamepad(): boolean
	local last = UserInputService:GetLastInputType()
	return Hud.class == "console" or string.find(last.Name, "Gamepad") ~= nil
end

-- The HUD's design canvas less the safe area, in the backdrop's design pixels (Hud's root).
local function canvas(): (Vector2, Vector2)
	local elements = Hud.elements()
	local scale = math.max(0.01, elements.root.UIScale.Scale)
	local rootPosition = elements.root.AbsolutePosition
	return (elements.hud.AbsolutePosition - rootPosition) / scale, elements.hud.AbsoluteSize / scale
end

-- Which layout (layouts.wide or layouts.compact: each with `window` (Vector2) and `drop`), how far it is
-- scaled down, where the window's middle goes, and how big the touch controls are. The window's
-- measured box includes what stands out of it (the title tab and its icon above, the close button on
-- the corner, the lip below), so that nothing leaves the canvas.
-- part: the mode's module (Foil by default). scroll: the window may be cut down in height to fit and
-- scroll its body (a Glaze window on a short screen): it is then fitted by its width alone.
function Windows.place(layouts, part, scroll: boolean?)
	local origin, size = canvas()
	local kind = (size.X >= FIT.wideFrom.X and size.Y >= FIT.wideFrom.Y) and "wide" or "compact"
	local layout = layouts[kind]
	local spec = (part or Foil).WINDOW
	local windowSpec = spec[kind]
	local b, lip = spec.border, spec.lip
	local w, h = layout.window.X, layout.window.Y
	local touch = Hud.touchLayout == true
	local t, c = windowSpec.title, windowSpec.close
	local margin = Hud.class == "console" and FIT.marginTV or FIT.margin
	local closeSize = touch and math.max(c.size, FIT.touch) or c.size
	local top = math.min(0, b + t.y + G.outline + t.iconAt.Y, b + c.top + G.outline - (closeSize - c.size) / 2)
	local right = math.max(w, w - b - c.right - c.size / 2 + closeSize / 2)
	local bottom = h + lip
	local fit = math.min(1, (size.X - 2 * margin) / right, (size.Y - 2 * margin) / (bottom - top))
	local visibleHeight = h
	if scroll then
		-- Fitted by width; a window taller than the screen allows is cut down and its body scrolls.
		fit = math.min(1, (size.X - 2 * margin) / right)
		local room = (size.Y - 2 * margin) / fit + top - lip
		if room < h then
			visibleHeight = math.floor(room)
			h = visibleHeight
			bottom = h + lip
		end
	end
	local touchK = touch and math.min(FIT.touchMax, 1 / fit) or 1
	local centre = origin + size / 2 + Vector2.new(0, (layout.drop or 0) * fit)
	local boxTop = centre.Y - h / 2 * fit
	local minTop = origin.Y + margin - top * fit
	local maxTop = origin.Y + size.Y - margin - bottom * fit
	boxTop = math.clamp(boxTop, minTop, math.max(minTop, maxTop))
	local boxLeft = centre.X - w / 2 * fit
	local overRight = boxLeft + right * fit - (origin.X + size.X - margin)
	if overRight > 0 then
		boxLeft -= overRight
	end
	return {
		kind = kind,
		layout = layout,
		fit = fit,
		touch = touch,
		touchK = touchK,
		closeSize = touch and math.floor(FIT.touch * touchK + 0.5) or nil,
		boxCentre = Vector2.new(boxLeft + w / 2 * fit, boxTop + h / 2 * fit),
		height = visibleHeight, -- the window's height as drawn (less than the layout's when it scrolls)
	}
end

-- The window in its fit (one UIScale about its middle), in `parent` (Panels' backdrop).
-- props: Name, Title, Icon, TitleColor, OnClose. Returns win (Foil.window's), the fit frame and the
-- window's inside size.
function Windows.shell(parent: GuiObject, place, props)
	local z = 31
	local size: Vector2 = Vector2.new(place.layout.window.X, place.height or place.layout.window.Y)
	local win = (props.Part or Foil).window({
		ContentHeight = place.layout.window.Y,
		Name = props.Name,
		Size = size,
		Layout = place.kind,
		Title = props.Title,
		Icon = props.Icon,
		TitleColor = props.TitleColor,
		CloseSize = place.closeSize,
		OnClose = props.OnClose,
		ZIndex = z,
	})
	local fitFrame = Kit.frame({ Name = (props.Name or "Foil") .. "Fit", AnchorPoint = Vector2.new(0.5, 0.5), Size = win.holder.Size, ZIndex = z, Parent = parent })
	fitFrame.Position = UDim2.fromOffset(place.boxCentre.X, place.boxCentre.Y + (props.Part or Foil).WINDOW.lip / 2 * place.fit)
	Kit.make("UIScale", { Name = "Fit", Scale = place.fit, Parent = fitFrame })
	win.holder.Position = UDim2.fromScale(0.5, 0.5)
	win.holder.Parent = fitFrame
	local border = (props.Part or Foil).WINDOW.border
	local inside = Vector2.new(size.X - 2 * border, place.layout.window.Y - 2 * border)
	return win, fitFrame, inside
end

-- The window opening from 90% with a spring (Motion.windowOpen); reduced, it is simply there.
function Windows.openMotion(win)
	local scale = Kit.scaleOf(win.holder)
	if Motion.reduced() then
		scale.Scale = 1
	else
		scale.Scale = Motion.windowOpen.from
		Motion.tween(scale, Motion.windowOpen, { Scale = 1 })
	end
end

-- Closing: to 94% and gone, or at once when reduced; `fitFrame` is destroyed when it is gone. Returns
-- how long it takes.
function Windows.closeMotion(win, fitFrame, after: (() -> ())?): number
	local time = Motion.reduced() and Motion.reducedChange.time or Motion.windowClose.time
	if not Motion.reduced() then
		Motion.tween(Kit.scaleOf(win.holder), Motion.windowClose, { Scale = Motion.windowClose.to })
	end
	task.delay(time, function()
		if after then
			after()
		end
		fitFrame:Destroy()
	end)
	return time
end

-- ---- the big action button ---------------------------------------------------------------------------
-- One place under or beside a window's subject for what you can do with it. Its forms:
--   "buy"     a green candy button: the bolt, the price, a small BUY (the light sweep while idle)
--   "wait"    the same on grey, with how much more is needed under it (still a button: the server says
--             what is missing)
--   "button"  any candy button: info.color, info.icon, info.text (EQUIP, LOCK IN, TAP AGAIN!), and
--             info.timer: a bar running down over that many seconds (info.timerLeft: the share left;
--             info.charge: seconds the bar first takes to fill, in gold, before it runs down)
--   "plate"   not a button: info.tint ("white" | "blue" | "dark" | "grey"), info.icon (nil for none),
--             info.text, info.font ("display" | "ui"), info.sub (a second line)
-- spec (a layout's `cta`): size, lip, radius, price, waitPrice, small, more, icon, info, lockInfo,
-- infoIcon, label (a "button" form's text size), plateSub.
Windows.PLATE = { border = 3, ring = 1.5, ringTransparency = 0.7, timer = { side = 22, bottom = 7, height = 6, transparency = 0.15, charge = Theme.glazePalette.gold[2] } }
function Windows.action(parent: GuiObject, spec, origin: Vector2, z: number, name: string, onPress, glyphSize: number?)
	local size: Vector2 = spec.size
	local lip = spec.lip
	local holder = Kit.frame({ Name = "Action", Position = UDim2.fromOffset(origin.X, origin.Y), Size = UDim2.fromOffset(size.X, size.Y + lip), ZIndex = z, Parent = parent })
	local button = Kit.chunky({
		Name = name,
		Position = UDim2.fromOffset(G.outline, G.outline),
		Size = UDim2.fromOffset(size.X - 2 * G.outline, size.Y - 2 * G.outline + lip),
		Color = "green",
		Text = "",
		Radius = spec.radius - G.outline,
		Lip = lip,
		ZIndex = z + 1,
		Parent = holder,
	}, onPress)
	button.Label.Visible = false
	button.Selectable = false -- a gamepad's A is the window's binding, never the selection
	local row = Kit.frame({ Name = "Row", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 0, 0, spec.icon), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z + 6, Parent = button })
	Kit.list(row, Enum.FillDirection.Horizontal, 9, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local icon = Kit.icon("power", { Name = "Glyph", Size = spec.icon, Look = "glaze", LayoutOrder = 1, ZIndex = z + 6, Parent = row })
	local price = Kit.label({ Name = "Price", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontDisplay, Text = "", TextSize = spec.price, Stroke = 3, LayoutOrder = 2, ZIndex = z + 6, Parent = row })
	local buy = Kit.frame({ Name = "Buy", Size = UDim2.fromOffset(0, spec.small + 6), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromRGB(10, 60, 15), BackgroundTransparency = 0.45, LayoutOrder = 3, ZIndex = z + 6, Parent = row })
	Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = buy })
	local buyText = Kit.text({ Name = "Text", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontUI, Text = "BUY", TextSize = spec.small, ZIndex = z + 6, Parent = buy })
	Kit.padding(buyText, 11, 0, 11, 0)
	local more = Kit.text({ Name = "More", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.new(1, -16, 0, spec.more + 2), Font = Theme.fontBodyHeavy, Text = "", TextSize = spec.more, TextColor3 = Color3.fromHex("#E9ECFF"), Visible = false, ZIndex = z + 6, Parent = button })
	local faceHeight = size.Y - 2 * G.outline
	Kit.setRest(button, row, UDim2.new(0.5, 0, 0, faceHeight / 2))
	Kit.setRest(button, more, UDim2.new(0.5, 0, 0, faceHeight - 4))
	local sweep, sweepEvery = Foil.sweep(button.Face, z + 4, 0.7)
	-- The timer (TAP AGAIN!): a white bar along the face's bottom, running down, behind the icon (the
	-- icon reaches the face's bottom; drawn over it, the bar cut across the sticker).
	local t = Windows.PLATE.timer
	local timer = Kit.frame({ Name = "Timer", Position = UDim2.new(0, t.side, 0, faceHeight - t.bottom - t.height), Size = UDim2.new(1, -2 * t.side, 0, t.height), BackgroundColor3 = WHITE, BackgroundTransparency = t.transparency, Visible = false, ZIndex = z + 5, Parent = button })
	Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = timer })
	local timerTween
	-- The plates (not buttons): a flat box the board's size, a faint gold ring, no lip.
	local pb = Windows.PLATE.border
	local plate = Kit.frame({ Name = "Plate", Position = UDim2.fromOffset(pb, pb), Size = UDim2.fromOffset(size.X - 2 * pb, size.Y - 2 * pb), BackgroundColor3 = WHITE, Visible = false, ZIndex = z + 1, Parent = holder })
	Kit.make("UICorner", { CornerRadius = UDim.new(0, spec.radius - pb), Parent = plate })
	Kit.stroke(plate, INK, pb)
	local plateRing = Kit.frame({ Name = "Ring", Position = UDim2.fromOffset(-pb, -pb), Size = UDim2.new(1, 2 * pb, 1, 2 * pb), ZIndex = z + 1, Parent = plate })
	Kit.make("UICorner", { CornerRadius = UDim.new(0, spec.radius), Parent = plateRing })
	Kit.stroke(plateRing, F.hairline, Windows.PLATE.ring, Windows.PLATE.ringTransparency)
	local plateTint = Instance.new("UIGradient")
	plateTint.Rotation = 90
	plateTint.Parent = plate
	local plateBody = Kit.frame({ Name = "Body", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = z + 2, Parent = plate })
	Kit.list(plateBody, Enum.FillDirection.Vertical, 1, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local plateRow = Kit.frame({ Name = "Row", Size = UDim2.new(0, 0, 0, spec.infoIcon), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1, ZIndex = z + 2, Parent = plateBody })
	Kit.list(plateRow, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local plateIcon = Kit.icon("check", { Name = "Glyph", Size = spec.infoIcon, LayoutOrder = 1, ZIndex = z + 2, Parent = plateRow })
	local plateText = Kit.label({ Name = "Text", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontDisplay, Text = "", TextSize = spec.info, Stroke = 2.5, LayoutOrder = 2, ZIndex = z + 2, Parent = plateRow })
	local plateStroke = plateText:FindFirstChildOfClass("UIStroke")
	local plateSub = Kit.text({ Name = "Sub", Size = UDim2.new(1, -16, 0, (spec.plateSub or spec.more) + 3), Font = Theme.fontBodyHeavy, Text = "", TextSize = spec.plateSub or spec.more, TextColor3 = WHITE, Visible = false, LayoutOrder = 2, ZIndex = z + 2, Parent = plateBody })
	local glyph = Foil.glyph(holder, "A", UDim2.fromOffset(6, 6), z + 8, glyphSize)

	local action = { holder = holder, rest = holder.Position, button = button, glyph = glyph, form = nil, sweep = sweep, sweepEvery = sweepEvery }
	local function stopTimer()
		if timerTween then
			timerTween:Cancel()
			timerTween = nil
		end
		timer.Visible = false
	end
	function action.set(form: string, info)
		action.form = form
		local isButton = form ~= "plate"
		action.isButton = isButton
		button.Visible = isButton
		plate.Visible = not isButton
		if form ~= "buy" then
			sweepEvery(nil)
		end
		if form ~= "button" or not info.timer then
			stopTimer()
		end
		if form == "buy" then
			Kit.setChunky(button, { Color = info.color or "green", Enabled = true })
			Icons.apply(icon, "power", "glaze")
			icon.Visible = true
			price.Text = info.price
			price.TextSize = spec.price
			buy.Visible = true
			more.Visible = false
			icon.ImageTransparency = 0
			Kit.setRest(button, row, UDim2.new(0.5, 0, 0, faceHeight / 2))
		elseif form == "wait" then
			Kit.setChunky(button, { Color = "grey", Enabled = true })
			Icons.apply(icon, "power", "glaze")
			icon.Visible = true
			price.Text = info.price
			price.TextSize = spec.waitPrice
			buy.Visible = false
			more.Visible = true
			more.Text = info.more
			icon.ImageTransparency = 0.3
			Kit.setRest(button, row, UDim2.new(0.5, 0, 0, faceHeight / 2 - spec.more + 1))
		elseif form == "button" then
			Kit.setChunky(button, { Color = info.color or "green", Enabled = true })
			icon.Visible = info.icon ~= nil
			if info.icon then
				Icons.apply(icon, info.icon, "glaze")
			end
			icon.ImageTransparency = 0
			price.Text = info.text
			price.TextSize = info.textSize or spec.label or spec.price
			buy.Visible = false
			more.Visible = false
			Kit.setRest(button, row, UDim2.new(0.5, 0, 0, faceHeight / 2 - (info.timer and 3 or 0)))
			if info.timer and not timerTween then
				timer.Visible = true
				local seconds = info.timer
				-- From `left` (the share still left: a window built again partway through) down to nothing.
				local function runDown(left: number)
					timer.BackgroundColor3 = WHITE
					timer.Size = UDim2.new(left, -2 * t.side * left, 0, t.height)
					timerTween = TweenService:Create(timer, TweenInfo.new(seconds * left, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, t.height) })
					timerTween:Play()
				end
				if info.charge and info.charge > 0 then
					-- Charging (LOCK IN's arming moment: a second press counts once the bar is full).
					timer.BackgroundColor3 = t.charge
					timer.Size = UDim2.new(0, 0, 0, t.height)
					local filling = TweenService:Create(timer, TweenInfo.new(info.charge, Enum.EasingStyle.Linear), { Size = UDim2.new(1, -2 * t.side, 0, t.height) })
					timerTween = filling
					filling.Completed:Connect(function(state)
						if state == Enum.PlaybackState.Completed and timerTween == filling then
							runDown(1)
						end
					end)
					filling:Play()
				else
					runDown(info.timerLeft or 1)
				end
			end
		else
			local tint = info.tint or "white"
			if tint == "white" then
				plateTint.Color = ColorSequence.new(WHITE, WHITE)
			elseif tint == "blue" then
				local palette = Theme.paletteIn("blue", "glaze")
				plateTint.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, palette[1]), ColorSequenceKeypoint.new(0.55, palette[2]), ColorSequenceKeypoint.new(1, palette[3]) })
			elseif tint == "grey" then
				plateTint.Color = ColorSequence.new(F.greyPlate[1], F.greyPlate[2])
			else
				plateTint.Color = ColorSequence.new(F.plate, F.plate)
			end
			plateIcon.Visible = info.icon ~= nil
			if info.icon then
				Kit.applyIcon(plateIcon, info.icon)
			end
			plateText.Text = info.text
			plateText.Font = info.font == "ui" and Theme.fontUI or Theme.fontDisplay
			plateText.TextSize = info.textSize or (info.font == "ui" and spec.lockInfo or spec.info)
			plateText.TextColor3 = info.textColor or (tint == "white" and F.strips.owned.text or (tint == "blue" and WHITE or F.strips.locked.text))
			plateStroke.Enabled = info.outlined == true or tint == "blue"
			plateSub.Visible = info.sub ~= nil
			plateSub.Text = info.sub or ""
		end
	end
	return action
end

-- A round blue arrow (browse), with its bumper glyph under it.
function Windows.arrow(parent: GuiObject, name: string, centre: Vector2, size: number, lip: number, iconSize: number, left: boolean, z: number, onClick, glyphSize: number?)
	local button = Kit.chunky({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(centre.X, centre.Y + lip / 2),
		Size = UDim2.fromOffset(size - 2 * G.outline, size - 2 * G.outline + lip),
		Color = "blue",
		Icon = "arrow",
		IconLayout = "only",
		IconSize = iconSize,
		Radius = "full",
		Lip = lip,
		ZIndex = z,
		Parent = parent,
	}, onClick)
	if left then
		button.Glyph.Rotation = 180
	end
	local glyph = Foil.glyph(button, left and "LB" or "RB", UDim2.new(0.5, 0, 1, 6), z + 6, glyphSize)
	return button, glyph
end

-- ---- moments -----------------------------------------------------------------------------------------

-- A number flying up from `holder` (a buy), inside `overlay`.
function Windows.flyUp(overlay: GuiObject, holder: GuiObject, text: string)
	if Kit.still() then
		return
	end
	local spec = Motion.buy
	local start = holder.Position + UDim2.fromOffset(holder.Size.X.Offset / 2, -40)
	local label = Kit.label({ Name = "Fly", AnchorPoint = Vector2.new(0.5, 0.5), Position = start, Size = UDim2.fromOffset(240, 44), Font = Theme.fontDisplay, Text = text, TextSize = 34, TextColor3 = F.better, Stroke = 3, ZIndex = 80, Parent = overlay })
	local scale = Kit.scaleOf(label)
	scale.Scale = 0.6
	Kit.tween(scale, spec.flyUp * 0.2, { Scale = 1.2 })
	Kit.tween(label, spec.flyUp, { Position = start - UDim2.fromOffset(0, spec.flyRise) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	task.delay(spec.flyUp * 0.4, function()
		Kit.tween(label, spec.flyUp * 0.6, { TextTransparency = 1 })
		local stroke = label:FindFirstChildOfClass("UIStroke")
		if stroke then
			Kit.tween(stroke, spec.flyUp * 0.6, { Transparency = 1 })
		end
	end)
	task.delay(spec.flyUp + 0.05, function()
		label:Destroy()
	end)
end

-- A card's pop (a buy): a flash, a lift and a grow, back to rest. card: { face, body, scale? }.
function Windows.popCard(card)
	if Kit.still() then
		return
	end
	local spec = Motion.buy
	local flash = Kit.frame({ Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.25, ZIndex = card.face.ZIndex + 20, Parent = card.face })
	local corner = card.face:FindFirstChildOfClass("UICorner")
	if corner then
		Kit.make("UICorner", { CornerRadius = corner.CornerRadius, Parent = flash })
	end
	Kit.tween(flash, spec.cardPop, { BackgroundTransparency = 1 })
	task.delay(spec.cardPop, function()
		flash:Destroy()
	end)
	local up = TweenService:Create(card.body, TweenInfo.new(spec.cardPop * 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(0, -spec.popLift) })
	up.Completed:Connect(function()
		TweenService:Create(card.body, TweenInfo.new(spec.cardPop * 0.75, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new() }):Play()
	end)
	up:Play()
	local scale = card.scale
	if scale then
		local rest = scale.Scale
		scale.Scale = rest * spec.popScale
		Kit.tween(scale, spec.cardPop, { Scale = rest }, Enum.EasingStyle.Back)
	end
end

-- The action button shaking its head (a refused request). Yields for the shake.
function Windows.refuse(action)
	if Kit.still() then
		return
	end
	local holder, rest = action.holder, action.rest
	local shake = Motion.refusal
	for i = 1, shake.shakes do
		holder.Position = rest + UDim2.fromOffset((i % 2 == 0 and -1 or 1) * shake.distance * (1 - (i - 1) / shake.shakes), 0)
		task.wait(shake.step)
	end
	holder.Position = rest
end

-- ---- requests (buying, equipping, LOCK IN) ----------------------------------------------------------
-- One request to the server at a time, across every Foil window and every opening of one: a second
-- press while one is out (or its result has not reached the client yet) does nothing. The server's
-- actions take no index (they buy "the next one"), so a stale screen must never send one.
--   name, args: the action (Panels.request)
--   landed(): true once the client's state shows the result (the owned count has risen...)
--   window: the window object at press time; `after` runs only if it is still the one open
-- Returns ok, the server's message. While it waits, Windows.busy() is true.
local inFlight = nil -- the token of the request being waited on
Windows.REQUEST = { landWait = 5 }
Windows.testDelay = 0 -- seconds a request waits before it goes (the UI lab's `foil delay`) -- seconds to wait for the state after a yes, then re-read it
function Windows.busy(): boolean
	return inFlight ~= nil
end
-- opts.parallel: for an action that names exactly what it acts on (buyUpgrade's id): it does not wait
-- for, or hold, the one-at-a-time lock, so fast presses stay as quick as the classic panel's; it still
-- takes the lab's delay and waits for its result to land.
function Windows.request(name: string, args: { any }, landed: () -> boolean, opts: { parallel: boolean? }?): (boolean, string?, number?)
	local parallel = opts ~= nil and opts.parallel == true
	if inFlight and not parallel then
		return false, nil, nil
	end
	if parallel then
		local Panels = require(script.Parent.Panels)
		if Windows.testDelay > 0 then
			task.wait(Windows.testDelay)
		end
		local ok, message = Panels.request(name, table.unpack(args))
		if ok then
			local deadline = os.clock() + Windows.REQUEST.landWait
			while not landed() and os.clock() < deadline do
				task.wait()
			end
		end
		return ok, message
	end
	local token = {}
	inFlight = token
	local Panels = require(script.Parent.Panels)
	if Windows.testDelay > 0 then
		task.wait(Windows.testDelay) -- the UI lab's slow server (`foil delay`): Studio only
	end
	local ok, message = Panels.request(name, table.unpack(args))
	if ok then
		-- Hold the lock until the client's state shows it (or a generous wait has passed: then the state
		-- is simply what it is, and the screen redraws from it).
		local deadline = os.clock() + Windows.REQUEST.landWait
		while not landed() and os.clock() < deadline do
			task.wait()
		end
	end
	if inFlight == token then
		inFlight = nil
	end
	return ok, message
end

-- ---- input -------------------------------------------------------------------------------------------
-- Binds a window's gamepad and keyboard controls (above the game's, sinking them) and its touch swipe,
-- while it is open. handlers: browse(dx, dy) (arrows, D-pad, bumpers, the left stick), primary() (A),
-- view() (Y, optional), swipe(dir) (optional), swipeScale() -> design pixels per screen pixel, changed()
-- (the last input type changed). Returns unbind().
local SINK = Enum.ContextActionResult.Sink
local swipedAt = -math.huge
local dragging = false -- the tracked touch has moved far enough to be a drag

-- True just after a swipe ended: a card's activation that ends a swipe is not a pick.
-- True while the tracked touch is a drag, and for a moment after it ends: a control's activation that
-- ends a drag is not a press (whichever of TouchEnded and Activated the engine runs first). Every Kit
-- button inside a window asks this (Kit.blockActivation) while a window is bound.
local draggedAt = -math.huge -- the tracked touch's last movement while dragging
function Windows.swiped(): boolean
	return (dragging and os.clock() - draggedAt < Windows.DRAG_LIFETIME) or os.clock() - swipedAt < 0.15
end
function Windows.bind(handlers)
	local priority = Enum.ContextActionPriority.High.Value + 50
	local connections = {}
	local stickHeld = 0
	if handlers.browse then
	ContextActionService:BindActionAtPriority("FoilBrowse", function(_, inputState, input)
		if inputState ~= Enum.UserInputState.Begin then
			return SINK
		end
		local key = input.KeyCode
		if key == Enum.KeyCode.Left or key == Enum.KeyCode.DPadLeft or key == Enum.KeyCode.ButtonL1 then
			handlers.browse(-1, 0)
		elseif key == Enum.KeyCode.Right or key == Enum.KeyCode.DPadRight or key == Enum.KeyCode.ButtonR1 then
			handlers.browse(1, 0)
		elseif key == Enum.KeyCode.DPadUp then
			handlers.browse(0, -1)
		elseif key == Enum.KeyCode.DPadDown then
			handlers.browse(0, 1)
		end
		return SINK
	end, false, priority, Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight, Enum.KeyCode.DPadUp, Enum.KeyCode.DPadDown, Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1)
	ContextActionService:BindActionAtPriority("FoilStick", function(_, _, input)
		local x = input.Position.X
		local direction = x > 0.6 and 1 or (x < -0.6 and -1 or 0)
		if direction ~= 0 and stickHeld == 0 then
			handlers.browse(direction, 0)
		end
		stickHeld = direction
		return SINK
	end, false, priority, Enum.KeyCode.Thumbstick1)
	end
	-- A Glaze window: the gamepad's selection drives its buttons; the bumpers switch its tabs and the
	-- D-pad's left and right step a selected slider (handlers.bumper, handlers.nudge -> handled?).
	if handlers.bumper then
		ContextActionService:BindActionAtPriority("FoilBumper", function(_, inputState, input)
			if inputState == Enum.UserInputState.Begin then
				handlers.bumper(input.KeyCode == Enum.KeyCode.ButtonL1 and -1 or 1)
			end
			return SINK
		end, false, priority, Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1)
	end
	if handlers.nudge then
		ContextActionService:BindActionAtPriority("FoilNudge", function(_, inputState, input)
			if inputState ~= Enum.UserInputState.Begin then
				return Enum.ContextActionResult.Pass
			end
			local handled = handlers.nudge((input.KeyCode == Enum.KeyCode.DPadLeft or input.KeyCode == Enum.KeyCode.Left) and -1 or 1)
			return handled and SINK or Enum.ContextActionResult.Pass
		end, false, priority, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight)
	end
	if handlers.primary then
	ContextActionService:BindActionAtPriority("FoilPrimary", function(_, inputState)
		-- One press is one action: a held or repeating A does nothing more.
		if inputState == Enum.UserInputState.Begin then
			handlers.primary()
		end
		return SINK
	end, false, priority, Enum.KeyCode.ButtonA)
	end
	if handlers.view then
		ContextActionService:BindActionAtPriority("FoilView", function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				handlers.view()
			end
			return SINK
		end, false, priority, Enum.KeyCode.ButtonY)
	end
	Hud.gamepadCaptured = true
	if handlers.area then
		-- Only a touch that begins on the swipe area (handlers.area(): the stage, or the window), and only
		-- that same touch's movement and end. Which touches begin there the engine says itself: an invisible,
		-- inactive frame over the area (it never takes a press from what is under it) hears InputBegan, so
		-- no position has to be compared across the top-bar inset. A drag that ends on a button also
		-- activates it: Windows.swiped() lets every Kit button ignore that.
		local tracked, touchStart = nil, nil
		local function drop()
			tracked, touchStart = nil, nil
			dragging = false
		end
		local catcherOf = nil
		local catcherConnection = nil
		local function ensureCatcher()
			local area = handlers.area and handlers.area()
			if not area or area == catcherOf and area:FindFirstChild("TouchCatcher") then
				return
			end
			if catcherConnection then
				catcherConnection:Disconnect()
			end
			catcherOf = area
			local catcher = area:FindFirstChild("TouchCatcher") or Kit.make("Frame", { Name = "TouchCatcher", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = false, ZIndex = 10000, Parent = area })
			catcherConnection = catcher.InputBegan:Connect(function(input)
				if input.UserInputType ~= Enum.UserInputType.Touch then
					return
				end
				-- A tracked touch that will never end (the system took it) gives way to the new one.
				if tracked and tracked.UserInputState ~= Enum.UserInputState.Begin and tracked.UserInputState ~= Enum.UserInputState.Change then
					drop()
				end
				if not tracked then
					tracked, touchStart = input, Vector2.new(input.Position.X, input.Position.Y)
				end
			end)
		end
		ensureCatcher()
		-- The area is built again with its window (a resize, a tab): give the new one its catcher.
		local alive = true
		task.spawn(function()
			while alive do
				task.wait(0.25)
				if alive then
					ensureCatcher()
				end
			end
		end)
		table.insert(connections, { Disconnect = function()
			alive = false
			if catcherConnection then
				catcherConnection:Disconnect()
			end
		end })
		table.insert(connections, UserInputService.WindowFocusReleased:Connect(drop))
		table.insert(connections, UserInputService.TouchMoved:Connect(function(touch)
			if touch == tracked then
				local d = (Vector2.new(touch.Position.X, touch.Position.Y) - touchStart).Magnitude / math.max(0.01, handlers.swipeScale())
				if dragging or d > Windows.DRAG then
					dragging = true
					draggedAt = os.clock()
				end
			end
		end))
		table.insert(connections, UserInputService.TouchEnded:Connect(function(touch)
			if touch ~= tracked then
				return
			end
			local dx = (touch.Position.X - touchStart.X) / math.max(0.01, handlers.swipeScale())
			local wasDrag = dragging
			tracked, touchStart = nil, nil
			if wasDrag or math.abs(dx) > Windows.SWIPE then
				swipedAt = os.clock()
			end
			task.defer(function()
				dragging = false
			end)
			if math.abs(dx) > Windows.SWIPE and handlers.swipe then
				handlers.swipe(dx < 0 and 1 or -1)
			end
		end))
		Kit.blockActivation = Windows.swiped
	end
	-- Roblox's reduced-motion setting switched while the window is open: what moves is redone.
	if handlers.changed then
		local ok, signal = pcall(function()
			return GuiService:GetPropertyChangedSignal("ReducedMotionEnabled")
		end)
		if ok then
			table.insert(connections, signal:Connect(handlers.changed))
		end
	end
	if handlers.changed then
		table.insert(connections, UserInputService.LastInputTypeChanged:Connect(handlers.changed))
	end
	return function()
		dragging = false
		if Kit.blockActivation == Windows.swiped then
			Kit.blockActivation = nil
		end
		for _, name in { "FoilBrowse", "FoilStick", "FoilPrimary", "FoilView", "FoilBumper", "FoilNudge" } do
			ContextActionService:UnbindAction(name)
		end
		Hud.gamepadCaptured = false
		for _, connection in connections do
			connection:Disconnect()
		end
	end
end

-- Presses a candy button from code (a gamepad's A): the press and release, then the action.
function Windows.pressButton(button: GuiButton, action: () -> ())
	Kit.press(button, true)
	task.delay(Motion.press.time, function()
		Kit.press(button, false)
	end)
	task.spawn(action)
end

-- The design pixels per screen pixel of a fitted window (for a swipe's distance).
function Windows.swipeScale(fit: number): number
	return Hud.elements().root.UIScale.Scale * fit
end

return Windows
