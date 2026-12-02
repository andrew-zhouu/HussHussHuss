-- The always-on HUD, organised by importance:
--   1. HUSS, the action you repeat                     } the two action buttons (Actions.luau),
--   2. SHOW OFF, the payoff, always in the same place  } a pair at the thumb's corner
--   3. UPGRADES, BALLS, MOVES: what HUSS Power buys (in the hybrid layouts larger, green, and
--      apart from the other menus)
--   4. HUSS Power and rank, HUSS Energy and the training meter
--   5. The other menus: one compact blue button each
--   6. The next goal and the boosts under it, toasts, hints, tertiary notes (a test session)
-- Where each group goes, which menu buttons show and how big things are is data (Layout.luau):
-- nine regions anchored to the safe area stack what is put in them, so nothing below has a
-- hand-set position. Popups, toasts, banners and the cinematic overlay are drawn over everything.
-- See the vault's UI Layout note.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local TrainingZones = require(ReplicatedStorage.Shared.TrainingZones)
local Venues = require(ReplicatedStorage.Shared.Venues)
local Audio = require(script.Parent.Parent.Audio)
local HussController = require(script.Parent.Parent.HussController)
local State = require(script.Parent.Parent.State)
local VFX = require(script.Parent.Parent.VFX)
local Actions = require(script.Parent.Actions)
local Icons = require(script.Parent.Icons)
local Layout = require(script.Parent.Layout)
local Motion = require(script.Parent.Motion)
local Screen = require(script.Parent.Screen)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Hud = {}

local C = Theme.colors
local P = Theme.palette
local INK = Theme.ink
local WHITE = Color3.new(1, 1, 1)
local S = Layout.space
local T = Layout.type
local G = Theme.glaze
local localPlayer = Players.LocalPlayer

Hud.onShowOffPressed = nil -- set by ShowOffController
Hud.onGuideToStage = nil -- set by VenueUI: guide the player to the best stage they may use
Hud.onCheerPressed = nil
Hud.onTitles = nil -- set by TitlesWindow: the power and title module was pressed
Hud.onMenu = nil -- function(name) set by Panels
Hud.venue = nil -- the venue whose stage you are standing on (open to you or not)
Hud.inShowZone = false -- ... and you are allowed to perform there
Hud.cinematic = false
Hud.suppressShowButton = false -- the payout card sets this while it is up
Hud.trainingZone = nil -- the training zone you are standing in (set by Training)
Hud.trainingUnlocked = false -- ... and you get its bonus
Hud.touchLayout = false
Hud.phoneLayout = false
Hud.class = "desktop" -- the device class (Layout.classify)
Hud.arrangement = Layout.DEFAULT
Hud.modals = {} -- cards that hold the centre of the screen until dismissed (the payout, a venue unlock)

-- While one of these is up, announcements and toasts wait their turn instead of landing on it.
function Hud.setModal(key: string, open: boolean)
	Hud.modals[key] = open or nil
end

function Hud.modalOpen(): boolean
	return next(Hud.modals) ~= nil
end

local gui, root, hudLayer, hudPadding, popLayer, overlayLayer, uiScale, safeProbe, parking
local aboveLayer -- over an open window (the backdrop is at 30): the Glaze look's toasts while one is open
local aboveToasts -- the toasts' column there, kept where the HUD's toast group is
Hud.windowOpen = false -- a window is open (Panels sets it): a Glaze toast then shows above it
local trainPillColor = "orange" -- the training tray's zone pill's colour (palette name or Color3)
local regions = {}
local groups = {}
local scale = 1
local energyMeter, energyBar, energyFill, energyCaption, energyLabelPadding
local focusMeter, focusLabel
local fitTray -- function: the training meter takes what the tray's other pieces leave (arrangeEnergy)
local trainStrip, trainPill, trainRow, trainHead
local trainLockedText = nil -- what the meter says in a zone that is not yours yet
local trainShownUntil = 0
local trainKey = nil
local trainHot = false
local powerHolder, powerLabel, rankLabel, rankMeter
-- The Glaze status: one button for the counter and the title plate under it (buildStatusGlaze).
local statusButton, titlePlate, titleName, titlePercent, titleNext, titleFill, titleKnob, titleTrophy
local shownTitle = nil -- the title index the plate shows (it waits for a payout to land, like the counter)
local titleFillTween = nil -- the bar's last move (a newer value cancels it, so it never lands an old one)
local energyTab -- the HUSS ENERGY tab standing on the bar (Glaze)
-- The phone designs' state and parts, in one table (the file is near Luau's 200 locals): the energy's other words
-- (readoutTab: the numbers on a tab of their own; dashName: HUSS ENERGY written in the bar), the module's form and the
-- title plate's geometry, the title bar's sizing, the counter on its own and the receipt's place beside it.
local mobile = {}
Hud.energyReadout = "inside" -- where the energy numbers are (Layout.PHONE_DESIGNS readout; "inside" elsewhere)
Hud.phoneDesign = nil -- the UI lab's choice of phone design (Layout.PHONE_DESIGNS), nil for the default
Hud.labTagHidden = false -- the UI lab's captures: no LAB tag on the screen
Hud.labNote = nil -- something else the UI lab has switched on that players do not get, said on the LAB tag
local energyGlass = nil -- "glass" while charging, "solid" when full (Glaze)
local energyFullSweep = 0
local huss, show
local hintLabel
local letterTop, letterBottom, titleSlam, titleStroke, inspireLabel, cheerButton
local menuButtons = {} -- [name] = the button on screen
local menuDots = {} -- [name] = its notification bubble
local dotState = {} -- [dot key] = { visible, text }: kept when the menu is rebuilt
local extraMenu = {} -- buttons added at run time (Hud.addMenuButton), in order
local menuKey = nil -- what the menu buttons were last built for
local navGroupFrames = {}
local navGrid
local progButtons = {} -- the core progression buttons, for their "something to buy" light
local actionRows = {}
local slots = {} -- containers inside a group that another group can be placed in ("@actions")
local tokens = Layout.tokens(Layout.DEFAULT, "desktop") -- the sizes in use (Layout.tokens)
local boostForm, boostKey = "chips", nil
local boostShape = nil -- the arrangement's form for the boosts ("badges", "badgecolumn", "chips")
local badgeScale, boostBeside = 1, false -- how the boosts fit the right edge (fitBoosts)
local queueFit -- function: measure the right edge again once the layout has settled
local powerHold = nil -- the HUSS Power counter held back until a payout lands (Hud.holdPower)
local bottomShift = 0 -- how far the bottom centre moves left to clear the thumb's row (rescale)
local selectionRect, selectionRound -- what a gamepad's selection looks like on our buttons
local lastNudge = 0
local lastPowerPop = 0
local vignette
local vignetteGradients = {}
local vignetteStrength = -1
local displayedPower = 0
local popPool = {}
local popCursor = 0

-- An emoji at the start of a line of text becomes an icon in front of it.
local function leadingIcon(text: string): (string?, string)
	local first, rest = string.match(text, "^([^%w%s%p]+)%s*(.*)$")
	local icon = first and Icons.resolve(first)
	if icon then
		return icon, rest
	end
	return nil, text
end

-- The Glaze HUD's own proportions are in Theme.glaze.hud (the material in Theme.glaze, the sizes per
-- device class in Layout.GLAZE_SIZES).
local GLAZE = G.hud

-- Status: HUSS Power, the loudest number on the screen, and the rank under it -------------------------
local function buildStatus()
	groups.status = Layout.group("Status", Enum.FillDirection.Vertical, S.m, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top)
	-- The counter on its own (a phone design's, B Rail V2): the payout's receipt, then the counter, against the right
	-- edge, at the top of a block of a set height (arrange): the room under the counter keeps it clear of the bubble
	-- standing out of the top of UPGRADES. A set height, because a group sized by what it holds counts the bolt and
	-- the shadow standing out of the counter.
	groups.power = Layout.group("PowerCounter", Enum.FillDirection.Horizontal, S.xs, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Top)
	groups.power.AutomaticSize = Enum.AutomaticSize.X
end

-- Glaze (Andrew, 2026-11-25: power and title are the game's main progression, not two tiny strips): one
-- button, the power and title module. On top the counter in a navy capsule with a thin gold ring inside its
-- face, the bolt breaking out of its left end, HUSS POWER on a gold tab across its bottom edge; under it the
-- title plate: the trophy breaking out of its left end, the title you hold in its colour and how far you are
-- to the next, the bar with the next title's name in it, and a gold knob with an arrow on its right end that
-- says it opens (TitlesWindow). The whole module lifts and grows under the pointer, squashes when pressed
-- and springs back; with REDUCE EFFECTS it only brightens.
local function textWidth(text: string, size: number, font: Enum.Font): number
	return TextService:GetTextSize(text, size, font, Vector2.new(4000, 400)).X
end

-- The module's geometry in a form (Theme.glaze.hud.forms; a phone design picks one): the desktop's, with what
-- the form changes, and how its two plates stand. `width`: the plate's width when the HUD fits it to the room.
mobile.titleSpec = GLAZE.title -- the plate's geometry in use (buildStatusGlaze), for setTitlePlate
-- mobile.statusForm, mobile.statusKey: the form the module was built in, and its key (arrange builds it again on a change)
mobile.railCount = -1 -- what the title bar (B Rail V2) was sized for: boosts x 2, plus 1 with the goal card (fitBoosts, Hud.rescale)
function mobile.geometry(form: string?, width: number?)
	local spec, ts, caption = table.clone(GLAZE.power), table.clone(GLAZE.title), table.clone(GLAZE.caption)
	local f = form and GLAZE.forms[form]
	if f then
		for key, value in f.power or {} do
			spec[key] = value
		end
		for key, value in f.title or {} do
			ts[key] = value
		end
		for key, value in f.caption or {} do
			caption[key] = value
		end
	end
	if width then
		ts.width = width
	end
	return spec, ts, caption, f and f.arrange or "stack", f and f.gap or 0
end

-- The room the module keeps over a counter that tops it: the bolt breaks out of the counter's top by more than a
-- desktop's margin, so its tip was cut by the screen's edge (Andrew, 2026-11-30: "Desktop HUSS Power placement").
-- As much as keeps the bolt GLAZE.boltClear from the edge; none where the margin is already enough (a TV).
function mobile.topRoom(spec): number
	local out = math.ceil(Kit.iconSize(spec.icon, "glaze") / 2 - spec.iconCentre.Y)
	return math.max(0, out + GLAZE.boltClear - tokens.margin)
end

-- What the module was built for: its form, its plate's width and the margin its top room answers.
function mobile.statusKeyFor(form: string?, width: number?): string
	return tostring(form) .. ":" .. tostring(width) .. ":" .. tostring(tokens.margin)
end

-- The geometry of a counter standing on its own: the phone's (B Rail V2), or the one a design names (the lab's
-- desktop `power side`: Layout.POWER_PLACES).
function mobile.counterSpec()
	local design = Layout.phoneDesign(Hud.class)
	return (design and design.counter and GLAZE[design.counter]) or GLAZE.counter
end

-- The HUSS Power counter: a navy capsule with a thin gold ring inside its face, the bolt breaking out of its left end,
-- the number in it, HUSS POWER on a gold tab across its bottom edge. In the power and title module (buildStatusGlaze)
-- or on its own (mobile.buildCounter, B Rail V2). There is one counter at a time: it is powerHolder and powerLabel.
function mobile.makeCounter(parent: Instance, spec, caption, anchor: Vector2, position: UDim2, order: number?)
	local lip = G.lip.capsule
	powerHolder = Kit.capsule({ Name = "Power", AnchorPoint = anchor, Position = position, Size = UDim2.fromOffset(spec.minWidth, spec.height), Color = "navy", Lip = lip, Radius = spec.radius, Gloss = false, RimLine = false, Ring = { Color = spec.ring, Inset = spec.ringInset }, LayoutOrder = order or 0, ZIndex = 3, Parent = parent })
	local body = Kit.frame({ Name = "Body", Size = UDim2.new(0, 0, 1, -lip), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 6, Parent = powerHolder })
	Kit.padding(body, spec.padLeft, 0, spec.padRight, 0)
	powerLabel = Kit.label({ Name = "Value", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = spec.text, Text = Format.number(math.floor(displayedPower)), ZIndex = 7, Parent = body })
	Kit.fitWidth(powerHolder, body, spec.minWidth)
	Kit.icon("power", { Name = "Glyph", Size = spec.icon, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(spec.iconCentre.X, spec.iconCentre.Y), Rotation = spec.iconTilt, ZIndex = 8, Parent = powerHolder })
	local tab = Kit.tag({ Name = "Caption", Text = "HUSS POWER", Color = "gold", Font = Theme.fontDisplay, TextSize = caption.text, Height = caption.height, PadX = 12, ZIndex = 9, Parent = powerHolder })
	tab.AnchorPoint = Vector2.new(0.5, 0.5)
	tab.Position = UDim2.new(0.5, spec.padLeft / 2 - spec.padRight / 2, 1, -lip + 2)
	return powerHolder
end

local function buildStatusGlaze(status: Frame, form: string?, plateWidth: number?)
	local spec, ts, caption, arrangeAs, rowGap = mobile.geometry(form, plateWidth)
	mobile.titleSpec = ts
	mobile.statusForm = form or "stack"
	local width = ts.width
	local row = arrangeAs == "row"
	-- plate: the title alone (the counter has a place of its own: mobile.buildCounter).
	local plateOnly = arrangeAs == "plate"
	-- Over a counter that tops the module: room for the bolt breaking out of it (mobile.topRoom).
	local topRoom = (row or plateOnly) and 0 or mobile.topRoom(spec)
	if mobile.statusForm == "plate" then
		-- The title alone at the top centre (a desktop's counter above UPGRADES): its trophy breaks out of the plate's
		-- top as the bolt does out of the counter's, and gets the same room. (A phone's title bar, in Roblox's own
		-- band, stays where Andrew approved it.)
		topRoom = mobile.topRoom({ icon = ts.trophy, iconCentre = ts.trophyCentre })
	end
	local plateTop = row and 0 or (plateOnly and topRoom or topRoom + spec.height + ts.gap)
	local height = row and math.max(spec.height, ts.height) or plateTop + ts.height
	-- Room for what breaks out of the left ends: the trophy (stack: the knob on the right, kept on both sides so the
	-- module is centred where the group centres it; left and plate: the trophy; row: the bolt, then the plate after the
	-- counter).
	local trophyOut = math.max(0, math.ceil(ts.trophy / 2 - ts.trophyCentre.X))
	local boltOut = math.max(0, math.ceil(spec.icon / 2 - spec.iconCentre.X))
	local plateX = arrangeAs == "stack" and ts.knob / 2 or ((arrangeAs == "left" or plateOnly) and trophyOut or 0)
	local holder = Kit.frame({ Name = "Status", Size = UDim2.fromOffset(arrangeAs == "stack" and width + ts.knob or plateX + width + ts.knob / 2, height + 4), LayoutOrder = 1, Parent = status })
	-- The button the size of both plates; it scales about its middle (the holder keeps the list still).
	local button = Kit.make("TextButton", {
		Name = "StatusButton",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Selectable = true,
		ZIndex = 2,
		Parent = holder,
	})
	button.SelectionImageObject = selectionRect
	statusButton = button

	-- The counter: centred over the plate (stack), over its left end (left), or first in the row (row); none in a
	-- plate (it stands on its own).
	if not plateOnly then
		local powerAnchor, powerPosition = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, topRoom)
		if arrangeAs == "left" then
			powerAnchor, powerPosition = Vector2.new(0, 0), UDim2.fromOffset(plateX, topRoom)
		elseif row then
			powerAnchor, powerPosition = Vector2.new(0, 0.5), UDim2.fromOffset(boltOut, height / 2)
		end
		mobile.makeCounter(button, spec, caption, powerAnchor, powerPosition)
	end

	-- The title plate.
	local plate, face = Kit.capsule({ Name = "Title", Position = UDim2.fromOffset(plateX, plateTop), Size = UDim2.fromOffset(width, ts.height), Color = "navy", Lip = ts.lip, Radius = ts.radius, Gloss = 0.5, ZIndex = 3, Parent = button })
	if row then
		-- The plate follows the counter, which grows with its number; so does the holder.
		local function place()
			local right = powerHolder.Position.X.Offset + powerHolder.Size.X.Offset
			plate.Position = UDim2.fromOffset(right + rowGap, math.floor((height - ts.height) / 2))
			holder.Size = UDim2.fromOffset(right + rowGap + width + ts.knob / 2, height + 4)
		end
		powerHolder:GetPropertyChangedSignal("Size"):Connect(place)
		place()
	end
	titlePlate = plate
	local bright = Kit.frame({ Name = "Bright", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 5, Parent = face })
	Kit.make("UICorner", { CornerRadius = UDim.new(0, ts.radius), Parent = bright })
	local faceHeight = ts.height - ts.lip
	local barTop = faceHeight - 6 - ts.bar
	titleName = Kit.label({ Name = "Name", Position = UDim2.fromOffset(ts.padLeft, ts.padTop), Size = UDim2.fromOffset(width - ts.padLeft - ts.padRight, barTop - ts.padTop - 2), Font = Theme.fontDisplay, Text = "", TextSize = ts.name, TextXAlignment = Enum.TextXAlignment.Left, Stroke = 3, ZIndex = 7, Parent = plate })
	if not ts.percentInBar then
		titlePercent = Kit.label({ Name = "Percent", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -ts.padRight, 0, ts.padTop + 1), Size = UDim2.fromOffset(90, barTop - ts.padTop - 2), Font = Theme.fontDisplay, Text = "", TextSize = ts.percent, TextColor3 = Theme.glazePalette.gold[2], TextXAlignment = Enum.TextXAlignment.Right, Stroke = 3, ZIndex = 7, Parent = plate })
	end
	-- The bar to the next title: a dark trough, the fill in gold with the stripes and the gloss, the next
	-- title's name written in it.
	local barWidth = width - ts.padLeft - ts.padRight
	local trough = Kit.frame({ Name = "Bar", Position = UDim2.fromOffset(ts.padLeft, barTop), Size = UDim2.fromOffset(barWidth, ts.bar), BackgroundColor3 = Theme.surface.trough, ClipsDescendants = true, ZIndex = 6, Parent = plate })
	Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = trough })
	Kit.stroke(trough, INK, G.outlineSmall)
	titleFill = Kit.frame({ Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, ZIndex = 6, Parent = trough })
	Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = titleFill })
	Kit.glazeShade(titleFill, Theme.glazePalette.gold)
	local stripes = Kit.make("ImageLabel", { Name = "Stripes", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = Icons.STRIPES, ImageTransparency = 0.75, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(28, 28), ZIndex = 6, Parent = titleFill })
	Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = stripes })
	local shine = Kit.frame({ Name = "Shine", Position = UDim2.new(0, 6, 0, 2), Size = UDim2.new(1, -12, 0.36, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.5, ZIndex = 6, Parent = titleFill })
	Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = shine })
	titleNext = Kit.label({ Name = "Next", Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), Font = Theme.fontDisplay, Text = "", TextSize = ts.barText, RichText = true, TextXAlignment = Enum.TextXAlignment.Right, Stroke = 2.5, ZIndex = 7, Parent = trough })
	if ts.percentInBar then
		-- A narrow plate: the per cent at the bar's left end, in white like the next title (over the gold fill).
		titlePercent = Kit.label({ Name = "Percent", Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0, 80, 1, 0), Font = Theme.fontDisplay, Text = "", TextSize = ts.barText, TextXAlignment = Enum.TextXAlignment.Left, Stroke = 2.5, ZIndex = 7, Parent = trough })
	end
	titleTrophy = Kit.icon("trophy", { Name = "Trophy", Size = ts.trophy, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(ts.trophyCentre.X, ts.trophyCentre.Y), Rotation = ts.trophyTilt, ZIndex = 9, Parent = plate })
	-- The knob: a gold candy circle on the plate's right end, an arrow on it.
	titleKnob = Kit.frame({ Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(width - 4, faceHeight / 2), Size = UDim2.fromOffset(ts.knob, ts.knob), BackgroundColor3 = WHITE, ZIndex = 9, Parent = plate })
	titleKnob:SetAttribute("Rest", titleKnob.Position)
	Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = titleKnob })
	Kit.stroke(titleKnob, INK, G.outline)
	Kit.glazeShade(titleKnob, Theme.glazePalette.gold)
	local knobShine = Kit.frame({ Name = "Shine", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3), Size = UDim2.new(0.7, 0, 0.36, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, ZIndex = 9, Parent = titleKnob })
	Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = knobShine })
	Kit.icon("arrow", { Name = "Arrow", Size = ts.knobIcon, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 2, 0.5, 0), ZIndex = 10, Parent = titleKnob })

	-- The button's feel: lift, grow and brighten under the pointer, squash when pressed, spring back.
	local scale = Kit.scaleOf(button)
	local hovered, pressed = false, false
	local function pose(spec, time: number?)
		local reduced = Motion.reduced()
		local rest = (hovered and not reduced) and 1.04 or 1
		local target = (pressed and not reduced) and 0.94 or rest
		scale:SetAttribute("Rest", rest)
		Motion.tween(scale, spec, { Scale = target }, time)
		Motion.tween(button, spec, { Rotation = (hovered and not pressed and not reduced) and -1 or 0 }, time)
		Motion.tween(bright, spec, { BackgroundTransparency = (hovered or pressed) and 0.88 or 1 }, time)
		local knobRest = titleKnob:GetAttribute("Rest")
		Motion.tween(titleKnob, spec, { Position = knobRest + UDim2.fromOffset((hovered and not reduced) and 5 or 0, 0) }, time)
	end
	button.MouseEnter:Connect(function()
		local last = UserInputService:GetLastInputType()
		if last ~= Enum.UserInputType.Touch and not string.find(last.Name, "Gamepad") then
			hovered = true
			pose(Motion.hover)
		end
	end)
	button.MouseLeave:Connect(function()
		hovered, pressed = false, false
		pose(Motion.hover, Motion.hover.out)
	end)
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			pressed = true
			pose(Motion.press)
		end
	end)
	button.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			pressed = false
			pose(Motion.release)
		end
	end)
	local function open()
		if Kit.clickSound then
			Kit.clickSound()
		end
		if Hud.onTitles then
			Hud.onTitles()
		end
	end
	button.Activated:Connect(open)
	Kit.registry.StatusButton = open
	shownTitle = nil
end

-- The title plate's words, fitted: the title you hold as large as it will go (never under nameMin) beside
-- how far you are; the next title's name in the bar, after a gold NEXT.
local function setTitlePlate(index: number, progress: number)
	local ts = mobile.titleSpec
	local rank = Config.Ranks[index]
	local nextRank = Config.Ranks[index + 1]
	local name = string.upper(rank.name)
	titleName.Text = name
	titleName.TextColor3 = rank.color
	titlePercent.Text = nextRank and string.format("%d%%", math.floor(progress * 100)) or "MAX!"
	-- In a narrow plate the per cent is in the bar (and gone at the top title, where the bar says it all).
	titlePercent.Visible = not ts.percentInBar or nextRank ~= nil
	local room = titleName.Size.X.Offset - 4
	if not ts.percentInBar then
		room = titleName.Size.X.Offset - math.max(56, textWidth(titlePercent.Text, ts.percent, Theme.fontDisplay)) - 10
	end
	local size = ts.name
	while size > ts.nameMin and textWidth(name, size, Theme.fontDisplay) > room do
		size -= 1
	end
	titleName.TextSize = size
	local barRoom = titleNext.Size.X.Offset + titleNext.Parent.Size.X.Offset
	if ts.percentInBar and nextRank then
		barRoom -= textWidth(titlePercent.Text, ts.barText, Theme.fontDisplay) + 12
	end
	local nextText, nextName
	if nextRank then
		nextName = string.upper(nextRank.name)
		nextText = "NEXT  "
	else
		nextName = "EVERY TITLE EARNED"
		nextText = ""
	end
	local nextSize = ts.barText
	local small = math.floor(ts.barText * 0.78 + 0.5)
	while nextSize > ts.nextMin and textWidth(nextName, nextSize, Theme.fontDisplay) + textWidth(nextText, small, Theme.fontDisplay) > barRoom - 4 do
		nextSize -= 1
		small = math.floor(nextSize * 0.78 + 0.5)
	end
	titleNext.TextSize = nextSize
	-- NEXT in white like the name, a size down (a gold NEXT disappeared into the gold fill reaching it).
	titleNext.Text = nextRank and string.format('<font size="%d">%s</font>%s', small, nextText, nextName) or nextName
	titleNext.TextXAlignment = nextRank and Enum.TextXAlignment.Right or Enum.TextXAlignment.Center
	Kit.applyIcon(titleTrophy, index == #Config.Ranks and "crown" or "trophy")
end

local function buildStatusContents(form: string?, plateWidth: number?)
	local status = groups.status
	for _, child in status:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	statusButton, titlePlate, titleName, titlePercent, titleNext, titleFill, titleKnob, titleTrophy = nil, nil, nil, nil, nil, nil, nil, nil
	Kit.registry.StatusButton = nil
	if Theme.look == "glaze" then
		buildStatusGlaze(status, form or mobile.statusForm, plateWidth)
		mobile.statusKey = mobile.statusKeyFor(mobile.statusForm, plateWidth)
		return
	end
	mobile.statusForm, mobile.statusKey = nil, nil

	powerHolder = Kit.frame({ Name = "Power", Size = UDim2.fromOffset(0, 50), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1, Parent = status })
	local body = Kit.frame({ Name = "Body", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = WHITE, ZIndex = 1, Parent = powerHolder })
	Kit.corner(body, 18)
	Kit.stroke(body, INK, Theme.stroke)
	Kit.shade(body, P.navy)
	Kit.gloss(body, 18, 2, 0.3).BackgroundTransparency = 0.86
	Kit.make("UISizeConstraint", { MinSize = Vector2.new(150, 50), Parent = body })
	Kit.padding(body, 60, 0, 22, 0)
	powerLabel = Kit.label({ Name = "Value", Size = UDim2.new(0, 0, 1, 2), AutomaticSize = Enum.AutomaticSize.X, TextSize = T.value, Text = "0", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = body })
	Kit.icon("power", { Name = "Glyph", Size = 70, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 14, 0.5, -3), ZIndex = 4, Parent = powerHolder })
	local tab = Kit.pill({ Name = "Caption", Text = "HUSS POWER", Color = "gold", TextSize = T.tag, Height = 18, ZIndex = 5, Parent = powerHolder })
	tab.AnchorPoint = Vector2.new(0, 0.5)
	tab.Position = UDim2.new(0, 56, 1, -1)

	local rank = Kit.frame({ Name = "Rank", Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = WHITE, LayoutOrder = 2, Parent = status })
	Kit.corner(rank, 13)
	Kit.stroke(rank, INK, Theme.strokeSmall)
	Kit.shade(rank, P.navy)
	local row = Kit.frame({ Name = "Row", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 2, Parent = rank })
	Kit.list(row, Enum.FillDirection.Horizontal, S.s, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	Kit.padding(row, 34, 0, 10, 0)
	rankLabel = Kit.label({ Name = "Label", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = T.small, Text = "BENCHWARMER", LayoutOrder = 1, ZIndex = 3, Parent = row })
	rankMeter = Kit.meter({ Name = "ToNext", Size = UDim2.fromOffset(84, 12), Color = "gold", LayoutOrder = 2, ZIndex = 3, Parent = row })
	Kit.icon("trophy", { Name = "Glyph", Size = 38, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 12, 0.5, -2), ZIndex = 4, Parent = rank })
end

-- B Rail V2: the counter on its own above UPGRADES (Theme.glaze.hud.counter), the payout's receipt beside it
-- (Hud.slot("receipt")). Built when a phone design places the `power` group (its module is the title alone), gone
-- otherwise; the module's own counter is powerHolder then.
-- mobile.counter, mobile.receiptSlot: the counter on its own and the receipt's place beside it
function mobile.buildCounter()
	local spec = mobile.counterSpec()
	if mobile.counter and mobile.counter.Parent and mobile.counterBuilt == spec then
		return
	end
	-- (Another geometry: a phone's counter and a desktop's are not the same size.)
	mobile.dropCounter()
	mobile.counterBuilt = spec
	-- The room the bolt takes, breaking out of the counter's left end: the boosts beside it stay clear of it.
	local boltOut = math.max(0, math.ceil(Kit.iconSize(spec.icon, "glaze") / 2 - spec.iconCentre.X))
	mobile.receiptSlot = Kit.frame({ Name = "BoltRoom", Size = UDim2.fromOffset(boltOut, 1), LayoutOrder = 1, Parent = groups.power })
	mobile.counter = mobile.makeCounter(groups.power, spec, spec.caption, Vector2.zero, UDim2.new(), 2)
end

function mobile.dropCounter()
	if mobile.counter then
		mobile.counter:Destroy()
		mobile.counter = nil
	end
	if mobile.receiptSlot then
		mobile.receiptSlot:Destroy()
		mobile.receiptSlot = nil
	end
end

-- The next goal: an empty slot VenueUI fills with its tracker card. While nothing in it shows it
-- takes no room, not even the gap under it: a new player's top right is empty, and the boosts that
-- come first stand in the corner.
local function buildGoal()
	local goal = Layout.group("Goal", Enum.FillDirection.Vertical, S.s, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top)
	groups.goal = goal
	goal.Visible = false
	local function sync()
		local any = false
		for _, child in goal:GetChildren() do
			if child:IsA("GuiObject") and child.Visible then
				any = true
				break
			end
		end
		if goal.Visible ~= any then
			goal.Visible = any
			queueFit()
		end
	end
	goal.ChildAdded:Connect(function(child)
		if child:IsA("GuiObject") then
			child:GetPropertyChangedSignal("Visible"):Connect(sync)
		end
		sync()
	end)
	goal.ChildRemoved:Connect(sync)
end

-- Boosts and multipliers, one chip or badge each (the arrangement's form); tertiary notes on their own.
local function buildBoosts()
	groups.boosts = Layout.group("Boosts", Enum.FillDirection.Vertical, S.xs, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Top)
	-- Badges wear their value on a tab across the top edge: the padding keeps it inside the group.
	Instance.new("UIPadding").Parent = groups.boosts
	groups.tag = Layout.group("Tag", Enum.FillDirection.Vertical, S.xs, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Bottom)
	groups.toasts = Layout.group("Toasts", Enum.FillDirection.Vertical, S.xs, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top)
end

-- HUSS Energy: what HUSSing fills and a show-off spends. While you are in a training zone one tray
-- sits over it: the zone's name, its meter with what to do written inside, and the multiplier.
local function buildEnergy()
	-- The tray stands a little above the bar, clear of the bar's caption tab.
	local energy = Layout.group("Energy", Enum.FillDirection.Vertical, S.l, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Bottom)
	groups.energy = energy

	trainStrip = Kit.frame({ Name = "TrainingStrip", Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = WHITE, LayoutOrder = 1, Visible = false, Parent = energy })
	trainStrip.BackgroundTransparency = 0.08
	Kit.corner(trainStrip, 20)
	Kit.stroke(trainStrip, INK, Theme.strokeSmall)
	Kit.shade(trainStrip, P.navy)
	local row = Kit.frame({ Name = "Row", Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, ZIndex = 2, Parent = trainStrip })
	trainRow = Kit.list(row, Enum.FillDirection.Horizontal, S.s, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	Kit.padding(row, 6, 6, 12, 6)
	-- On a narrow screen the zone and the multiplier make a line of their own over the meter, one at
	-- each end (arrangeEnergy).
	trainHead = Kit.frame({ Name = "Head", Size = UDim2.fromOffset(tokens.meter, 30), LayoutOrder = 1, ZIndex = 2 })
	Kit.list(trainHead, Enum.FillDirection.Horizontal, S.s, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center).HorizontalFlex = Enum.UIFlexAlignment.SpaceBetween
	trainPill = Kit.pill({ Name = "Zone", Text = "", Color = "orange", Icon = "hoop", TextSize = T.small, Height = 28, LayoutOrder = 1, ZIndex = 2, Parent = row })
	trainPill.Label.Font = Theme.fontDisplay
	-- The meter takes what the zone's pill and the multiplier leave of the tray (fitTray).
	trainPill:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		fitTray()
	end)
	focusMeter = Kit.meter({ Name = "Meter", Size = UDim2.fromOffset(tokens.meter, 24), Color = "cyan", TextSize = T.caption, LayoutOrder = 2, ZIndex = 2, Parent = row })
	-- The instruction lives in the meter: one line, never smaller than the tag size.
	local instruction = focusMeter.label
	instruction.Font = Theme.fontBodyHeavy
	instruction.TextScaled = true
	instruction.TextTruncate = Enum.TextTruncate.AtEnd
	Kit.make("UITextSizeConstraint", { MaxTextSize = T.caption, MinTextSize = T.tag, Parent = instruction })
	Kit.padding(instruction, 10, 2, 10, 2)
	-- The multiplier keeps one width whatever it says, so the tray's ends stay put while it climbs.
	focusLabel = Kit.label({ Name = "Mult", Size = UDim2.fromOffset(60, 30), Font = Theme.fontDisplay, TextSize = T.title, TextScaled = true, Text = "x1", TextColor3 = C.energy, LayoutOrder = 3, ZIndex = 2, Parent = row })
	Kit.make("UITextSizeConstraint", { MaxTextSize = T.title, MinTextSize = T.small, Parent = focusLabel })
end

-- The bar itself, in the look: the classic meter, or the Glaze tube on its lip with a striped fill.
local function buildEnergyBar()
	local energy = groups.energy
	if energyMeter then
		energyMeter.frame:Destroy()
	end
	if Theme.look == "glaze" then
		energyMeter = Kit.tube({ Name = "EnergyBar", Size = UDim2.fromOffset(440, 58), Color = "cyan", Icon = "energy", IconSize = 96, TextSize = T.body, Font = Theme.fontUI, LayoutOrder = 2, ZIndex = 2, Parent = energy })
		energyBar, energyFill = energyMeter.frame, energyMeter.fill
		energyMeter.label.RichText = true
		energyLabelPadding = Kit.padding(energyMeter.label, 30, 0, 0, 0)
		-- HUSS ENERGY on a cyan tab standing on the bar's top edge, beside the cloud (Andrew, 2026-11-25: the
		-- word must read at a glance; it was an 11 caption inside the edge). Sized in arrangeEnergy.
		local label = GLAZE.energy.label
		energyCaption = Kit.tag({ Name = "Caption", Text = "HUSS ENERGY", Color = "cyan", Font = Theme.fontDisplay, TextSize = label.text, Height = label.height, PadX = label.padX, StrokeThickness = 3, ZIndex = 4, Parent = energyBar })
		energyCaption.AnchorPoint = Vector2.new(0, 1)
		energyCaption.Position = UDim2.new(0, 60, 0, label.overlap)
		energyTab = energyCaption
		energyGlass = nil
		-- A phone design's other places for the words (arrangeEnergy shows the one it asks for): the numbers on a tab
		-- of their own on the bar's right end ("float"), or HUSS ENERGY written in the bar's left end ("dash").
		mobile.readoutTab = Kit.tag({ Name = "Readout", Text = "", Color = "cyan", Font = Theme.fontDisplay, TextSize = label.text, Height = label.height, PadX = label.padX, StrokeThickness = 3, ZIndex = 4, Parent = energyBar })
		mobile.readoutTab.AnchorPoint = Vector2.new(1, 1)
		mobile.readoutTab.Position = UDim2.new(1, -18, 0, label.overlap)
		mobile.readoutTab.Label.RichText = true
		mobile.readoutTab.Visible = false
		mobile.dashName = Kit.label({ Name = "DashName", Text = "HUSS ENERGY", Font = Theme.fontDisplay, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, Stroke = 2.5, ZIndex = 8, Parent = energyBar })
		mobile.dashName.Visible = false
		mobile.buildAuto()
		return
	end
	energyTab, mobile.readoutTab, mobile.dashName = nil, nil, nil
	energyMeter = Kit.meter({ Name = "EnergyBar", Size = UDim2.fromOffset(440, 34), Color = "cyan", Icon = "energy", IconSize = 70, TextSize = T.body, LayoutOrder = 2, ZIndex = 2, Parent = energy })
	energyBar, energyFill = energyMeter.frame, energyMeter.fill
	energyMeter.icon.Position = UDim2.new(0, 4, 0.5, -4)
	-- The amount reads first, the capacity after it, smaller (refreshEnergy).
	energyMeter.label.RichText = true
	energyLabelPadding = Kit.padding(energyMeter.label, 30, 0, 0, 0)
	energyCaption = Kit.pill({ Name = "Caption", Text = "HUSS ENERGY", Color = "cyan", TextSize = T.tag, Height = 18, ZIndex = 6, Parent = energyBar })
	energyCaption.AnchorPoint = Vector2.new(0, 0.5)
	energyCaption.Position = UDim2.new(0, 44, 0, -1)
	mobile.buildAuto()
end

-- Every menu button the HUD can show: what it opens (a panel, and a tab of it), its icon and its
-- label. Which of them an arrangement shows, in which group and form, is data (Layout.MENUS).
-- `dot` names the notification a button carries when that is not its own name. The secondary
-- buttons are blue, so colour stays with the actions and with what HUSS Power buys (green); the
-- icons carry the personality.
local MENU = {
	upgrades = { icon = "upgrades", label = "UPGRADES" },
	balls = { icon = "ball", label = "BALLS" },
	moves = { icon = "moves", label = "MOVES" },
	venues = { icon = "venues", label = "VENUES" },
	lockin = { icon = "lockin", label = "LOCK IN" },
	more = { icon = "rewards", label = "REWARDS" },
	-- The hybrid layouts give the REWARDS panel's store, settings and codes tabs their own buttons.
	-- REWARDS opens on what can be claimed first (RewardsWindow: "auto"), else GIFTS.
	rewards = { icon = "rewards", label = "REWARDS", panel = "more", tab = "auto", dot = "more", note = "more" },
	-- The Glaze look's SHOP wears a shopping bag (the classic atlas stands in with the money bag). Its note is a
	-- sale's, while a real one is on (Store.luau).
	shop = { icon = "gem", glazeIcon = "shopbag", label = "SHOP", panel = "more", tab = "store", note = "shop" },
	settings = { icon = "gear", label = "SETTINGS", panel = "more", tab = "settings" },
	codes = { icon = "key", label = "CODES", panel = "more", tab = "codes" },
}

local menuNotes = {} -- [name] = the note on a Glaze menu button: under a wide button's label, or on a tab hanging from a one-cell button
local noteState = {} -- [note key] = text, kept when the menu is rebuilt
mobile.noteShort = {} -- [note key] = the same in a word or a time, for a one-cell button's tab
mobile.noteTone = {} -- [note key] = that tab's colour (a palette name)

local function openMenu(name: string)
	local entry = MENU[name]
	if entry and Hud.onMenu then
		Hud.onMenu(entry.panel or name, entry.tab)
	end
end

local function iconOf(entry): string
	return Theme.look == "glaze" and entry.glazeIcon or entry.icon
end

-- position: where the bubble's centre sits on the button (default: the top-right corner, `inset` in).
local function attachDot(name: string, button: GuiObject, size: number, inset: number, position: UDim2?)
	local dot = Kit.dot({ Name = "Dot", Size = size, Position = position or UDim2.new(1, -inset, 0, inset), Visible = false, ZIndex = 8, Parent = button })
	menuDots[name] = dot
	local state = dotState[MENU[name].dot or name]
	if state and state.visible then
		dot.Visible = true
		Kit.setDotText(dot, state.text)
		dot:SetAttribute("Tone", state.tone)
	end
end

-- Buttons lay their insides out from their own size, so a bigger button is a better-proportioned
-- one, not the same drawing scaled up: the lip, the corners and the outline follow its height, and
-- the padding is a share of its face.
-- Icon over label (the menus, square progression buttons): a padding of a tenth of the face all
-- round, the label on the bottom line, the icon centred in what is left above it. (Icons are drawn
-- with a little air inside their square, so the square may reach into the padding.)
local function stackedInsides(size: Vector2, iconSize: number, textSize: number)
	local lip = math.max(5, math.floor(size.Y * 0.065 + 0.5))
	local face = size.Y - lip
	local pad = math.max(5, math.floor(face * 0.1 + 0.5))
	local labelHeight = textSize + 4
	local labelTop = face - pad - labelHeight
	return {
		Lip = lip,
		Radius = math.floor(size.Y * 0.2 + 0.5),
		StrokeThickness = size.Y >= 84 and 4 or 3,
		IconSize = iconSize,
		IconPosition = UDim2.new(0.5, 0, 0, (pad + labelTop - S.xxs) / 2),
		LabelPosition = UDim2.new(0.5, 0, 0, labelTop + labelHeight / 2),
		LabelSize = UDim2.new(1, -2 * pad, 0, labelHeight),
	}
end

-- Icon then label (a wide progression tile): the icon a padding in from the left, the name centred
-- in the rest, a padding in from the right.
local function wideInsides(size: Vector2, iconSize: number, textSize: number)
	local lip = math.max(6, math.floor(size.Y * 0.075 + 0.5))
	local face = size.Y - lip
	local pad = math.floor(face * 0.16 + 0.5)
	local textLeft = pad + iconSize + S.s
	return {
		Lip = lip,
		Radius = math.floor(size.Y * 0.24 + 0.5),
		StrokeThickness = 4,
		IconSize = iconSize,
		IconPosition = UDim2.new(0, pad + iconSize / 2, 0, face / 2),
		LabelPosition = UDim2.new(0, (textLeft + size.X - pad) / 2, 0, face / 2),
		LabelSize = UDim2.new(0, size.X - pad - textLeft, 0, textSize + 8),
	}
end

local function withInsides(props, insides)
	for key, value in insides do
		props[key] = value
	end
	return props
end

-- The Glaze buttons' insides (the reference board, measured): lip and corners from Theme.glaze
-- scaled with the button's height, the icon larger and breaking out of the top by the material's
-- most (G.icons.maxOverflow), tilted a little; the label in display type.
-- Icon over label (menu buttons, square progression buttons). `reference` is the height the
-- reference draws it at (a menu button 88).
local INSIDES = GLAZE.insides
local function glazeStackedInsides(size: Vector2, iconSize: number, textSize: number, lipAt: number, radiusAt: number)
	local spec = INSIDES.stacked
	local k = size.Y / spec.reference
	local lip = math.max(INSIDES.minLip, math.floor(lipAt * k + 0.5))
	local face = size.Y - lip
	local pad = math.max(spec.minPad, math.floor(spec.pad * k + 0.5))
	local labelHeight = math.max(textSize + 2, math.floor(spec.label * k + 0.5))
	local labelTop = face - pad - labelHeight
	local top = -math.floor(G.icons.maxOverflow * k + 0.5)
	local icon = math.floor(math.min(iconSize, labelTop - 1 - top) + 0.5)
	return {
		Lip = lip,
		Radius = math.floor(radiusAt * k + 0.5),
		StrokeThickness = G.outline,
		IconSize = icon,
		IconTilt = G.icons.tilt,
		IconPosition = UDim2.new(0.5, 0, 0, top + icon / 2),
		LabelPosition = UDim2.new(0.5, 0, 0, labelTop + labelHeight / 2),
		LabelSize = UDim2.new(1, -2 * pad, 0, labelHeight),
	}
end

-- Icon then label (a wide progression tile, reference 78 tall): the icon from the left edge breaking
-- out of the top, the name set against the right.
local function glazeWideInsides(size: Vector2, iconSize: number, textSize: number)
	local spec = INSIDES.wide
	local k = size.Y / spec.reference
	local lip = math.max(INSIDES.minLip, math.floor(G.lip.tile * k + 0.5))
	local face = size.Y - lip
	local left = math.floor(spec.left * k + 0.5)
	local top = -math.floor(G.icons.maxOverflow * k + 0.5)
	local textLeft = left + iconSize + math.floor(spec.gap * k + 0.5)
	local right = math.floor(spec.right * k + 0.5)
	return {
		Lip = lip,
		Radius = math.floor(G.radius.tile * k + 0.5),
		StrokeThickness = G.outline,
		IconSize = iconSize,
		IconTilt = G.icons.tilt + spec.tiltExtra,
		IconPosition = UDim2.new(0, left + iconSize / 2, 0, top + iconSize / 2),
		LabelPosition = UDim2.new(0, (textLeft + size.X - right) / 2, 0, face / 2),
		LabelSize = UDim2.new(0, size.X - right - textLeft, 0, textSize + spec.labelPad),
	}
end

-- A Glaze menu button two cells wide (SHOP since 2026-11-30; REWARDS before, and in the lab's `menu rewards`):
-- the icon on the left breaking out of the top, the label beside it and under the label a gold note
-- (Hud.setMenuNote: a sale, or what is waiting). Without a note the label takes the middle of the face,
-- at a larger size (tokens.wideAlone): the button's name is then all it says.
local REWARDS_NOTE = INSIDES.rewards
local function rewardsInsides(size: Vector2, cell: Vector2, note: boolean)
	local k = size.Y / REWARDS_NOTE.reference
	local lip = math.max(INSIDES.minLip, math.floor(G.lip.nav * k + 0.5))
	local face = size.Y - lip
	local top = -math.floor(G.icons.maxOverflow * k + 0.5)
	local icon = math.floor(math.min(tokens.rewardsIcon or cell.X * REWARDS_NOTE.iconShare, face - top - 2) + 0.5)
	local iconX = math.floor(REWARDS_NOTE.left * k + icon / 2 + 0.5)
	local left = iconX + icon / 2 + math.floor(REWARDS_NOTE.gap * k)
	local width = size.X - left - math.floor(REWARDS_NOTE.right * k)
	local labelText = (tokens.rewardsText or REWARDS_NOTE.label) * k
	if not note then
		labelText = (tokens.wideAlone or REWARDS_NOTE.alone) * k
	end
	local labelHeight = math.floor(labelText + REWARDS_NOTE.labelPad + 0.5)
	local noteText = math.max(REWARDS_NOTE.noteText, math.floor(REWARDS_NOTE.noteText * k + 0.5))
	local noteHeight = noteText + REWARDS_NOTE.notePad
	local block = labelHeight + REWARDS_NOTE.noteGap + noteHeight
	local labelY = note and math.floor((face - block) / 2 + labelHeight / 2) or math.floor(face / 2)
	return {
		Lip = lip,
		Radius = math.floor(G.radius.nav * k + 0.5),
		StrokeThickness = G.outline,
		IconSize = icon,
		IconTilt = G.icons.tilt,
		IconPosition = UDim2.new(0, iconX, 0, top + icon / 2),
		LabelPosition = UDim2.new(0, left + width / 2, 0, labelY),
		LabelSize = UDim2.new(0, width, 0, labelHeight),
		labelText = math.floor(labelText + 0.5),
		-- Where the note sits (its left end, its middle) and how big.
		notePosition = UDim2.new(0, left, 0, labelY + labelHeight / 2 + REWARDS_NOTE.noteGap + noteHeight / 2),
		noteText = noteText,
		noteHeight = noteHeight,
	}
end

-- The bubble's size and place on a Glaze button: on the top-right corner, half out of it, on every
-- device class. (A TV had it top-left for a while; it covered the tile's icon. The TV's tiles are
-- shorter instead: Layout.GLAZE_SIZES.)
local function glazeDotSpec(size: Vector2): (number, UDim2)
	local dot = math.clamp(math.floor(G.dot.size * size.Y / 88 + 0.5), G.dot.min, G.dot.size + 4)
	-- Its middle a little in from the corner: it stands half out of the button, clear of the label.
	return dot, UDim2.new(1, -3, 0, -2)
end

-- How far the bubble on the top progression tile reaches above it. The right edge's fit always counts
-- it, shown or not, so the boosts do not move when one appears.
local function dotOverhang(): number
	return G.dot.size / 2 + G.dot.ring + 2
end

local function rewardsButton(name: string, order: number, cell: Vector2)
	local entry = MENU[name]
	local size = Vector2.new(2 * cell.X + tokens.navGap, cell.Y)
	local text = noteState[entry.note or name]
	local insides = rewardsInsides(size, cell, text ~= nil)
	local button = Kit.chunky(withInsides({
		Name = "Menu_" .. name,
		Size = UDim2.fromOffset(size.X, size.Y),
		Color = "blue",
		Font = Theme.fontDisplay,
		Icon = iconOf(entry),
		IconLayout = "left",
		Text = entry.label,
		TextSize = insides.labelText,
		TextScaled = true,
		LayoutOrder = order,
	}, insides), function()
		openMenu(name)
	end)
	button.Label.TextWrapped = false
	button.Label.TextXAlignment = Enum.TextXAlignment.Left
	button.SelectionImageObject = selectionRect
	local note = Kit.tag({ Name = "Note", Text = text or "", Color = "gold", TextSize = insides.noteText, Height = insides.noteHeight, PadX = 8, ZIndex = button.ZIndex + 5, Parent = button })
	note.AnchorPoint = Vector2.new(0, 0.5)
	note.Visible = text ~= nil
	Kit.setRest(button, note, insides.notePosition)
	menuNotes[name] = { tag = note, size = size, cell = cell }
	local dotSize, dotPosition = glazeDotSpec(size)
	attachDot(name, button, dotSize, 4, dotPosition)
	menuButtons[name] = button
	return button
end

-- What waits on a one-cell Glaze menu button (REWARDS: CLAIM!, or the time to the next gift): a tab hanging from the
-- middle of its bottom edge, over its lip, as a boost's timer hangs under its badge (GLAZE.noteTab). The count is on
-- the button's bubble; the tab only says there is something to take (Andrew, 2026-11-30: "CLAIM! instead of 7 TO
-- CLAIM!"). It rides the face when the button is pressed.
function mobile.noteHang(cell: Vector2): number
	local spec = GLAZE.noteTab
	local k = cell.Y / spec.reference
	-- On a smaller button the tab keeps its readable minimum (textMin) while the button shrinks: it hangs lower, so
	-- it covers no more of the button than it does at the reference size, the lip and not the label (QA, 2026-12-01:
	-- CLAIM! over REWARDS on a tablet).
	local height = math.max(spec.textMin, math.floor(spec.text * k + 0.5)) + (spec.height - spec.text)
	return math.max(math.floor(spec.hang * k + 0.5), height - math.floor((spec.height - spec.hang) * k + 0.5))
end

function mobile.attachNote(name: string, button: GuiObject, cell: Vector2)
	local spec = GLAZE.noteTab
	local k = cell.Y / spec.reference
	local textSize = math.max(spec.textMin, math.floor(spec.text * k + 0.5))
	local height = textSize + (spec.height - spec.text)
	local key = MENU[name].note or name
	local text = mobile.noteShort[key]
	local tag = Kit.tag({ Name = "Note", Text = text or "", Color = mobile.noteTone[key] or "gold", Font = Theme.fontDisplay, TextSize = textSize, Height = height, PadX = spec.padX, ZIndex = button.ZIndex + 6, Parent = button })
	tag.AnchorPoint = Vector2.new(0.5, 0.5)
	tag.Visible = text ~= nil
	Kit.setRest(button, tag, UDim2.new(0.5, 0, 1, mobile.noteHang(cell) - height / 2))
	menuNotes[name] = { tag = tag, compact = true }
end

-- A secondary button: blue, its icon over a one-line label, one size for all of them (navCell).
local function navButton(name: string, order: number)
	local entry = MENU[name]
	local cell = tokens.navCell
	if Theme.look == "glaze" then
		local button = Kit.chunky(withInsides({
			Name = "Menu_" .. name,
			Size = UDim2.fromOffset(cell.X, cell.Y),
			Color = "blue",
			Font = Theme.fontDisplay,
			Icon = iconOf(entry),
			IconLayout = "top",
			Text = entry.label,
			TextSize = tokens.navText,
			TextScaled = true,
			LayoutOrder = order,
		}, glazeStackedInsides(cell, tokens.navIcon, tokens.navText, G.lip.nav, G.radius.nav)), function()
			openMenu(name)
		end)
		button.Label.TextWrapped = false
		button.Label:FindFirstChildOfClass("UITextSizeConstraint").MinTextSize = 9
		button.SelectionImageObject = selectionRect
		local dotSize, dotPosition = glazeDotSpec(cell)
		attachDot(name, button, dotSize, 4, dotPosition)
		if entry.note then
			mobile.attachNote(name, button, cell)
		end
		menuButtons[name] = button
		return button
	end
	local button = Kit.chunky(withInsides({
		Name = "Menu_" .. name,
		Size = UDim2.fromOffset(cell.X, cell.Y),
		Color = "blue",
		Icon = entry.icon,
		IconLayout = "top",
		Text = entry.label,
		TextSize = tokens.navText,
		TextScaled = true,
		LayoutOrder = order,
	}, stackedInsides(cell, tokens.navIcon, tokens.navText)), function()
		openMenu(name)
	end)
	-- One line, shrunk to fit if it must: a word never breaks across two.
	button.Label.TextWrapped = false
	button.Label:FindFirstChildOfClass("UITextSizeConstraint").MinTextSize = 9
	button.SelectionImageObject = selectionRect
	-- The bubble sits on the corner; the grid's gap keeps it clear of the next button.
	attachDot(name, button, math.clamp(math.floor(cell.Y * 0.26 + 0.5), 20, 26), 4)
	menuButtons[name] = button
	return button
end

-- A core progression button: green (what HUSS Power buys) and larger. In a stack it is a wide tile,
-- its icon then its name in display type; in a row or a column, a square with the icon on top.
local function progButton(name: string, order: number, form: string)
	local entry = MENU[name]
	local wide = form == "stack"
	local size = wide and tokens.tile or Vector2.new(tokens.square, tokens.square)
	if Theme.look == "glaze" then
		local insides = wide and glazeWideInsides(size, tokens.tileIcon, tokens.tileText)
			or glazeStackedInsides(size, tokens.squareIcon, tokens.squareText, G.lip.tile, G.radius.tile)
		local button = Kit.chunky(withInsides({
			Name = "Menu_" .. name,
			Size = UDim2.fromOffset(size.X, size.Y),
			Color = "green",
			Font = Theme.fontDisplay,
			Icon = iconOf(entry),
			IconLayout = wide and "left" or "top",
			Text = entry.label,
			TextSize = wide and tokens.tileText or tokens.squareText,
			TextScaled = true,
			LayoutOrder = order,
		}, insides), function()
			openMenu(name)
		end)
		button.Label.TextWrapped = false
		if wide then
			button.Label.TextXAlignment = Enum.TextXAlignment.Right
		end
		button.SelectionImageObject = selectionRect
		local dotSize, dotPosition = glazeDotSpec(size)
		attachDot(name, button, dotSize, 4, dotPosition)
		menuButtons[name] = button
		table.insert(progButtons, { name = name, sheen = Actions.sheen(button), next = os.clock() + 1 + order })
		return button
	end
	local insides = wide and wideInsides(size, tokens.tileIcon, tokens.tileText) or stackedInsides(size, tokens.squareIcon, tokens.squareText)
	local button = Kit.chunky(withInsides({
		Name = "Menu_" .. name,
		Size = UDim2.fromOffset(size.X, size.Y),
		Color = "green",
		Font = Theme.fontDisplay,
		Icon = entry.icon,
		IconLayout = wide and "left" or "top",
		Text = entry.label,
		TextSize = wide and tokens.tileText or tokens.squareText,
		TextScaled = true,
		LayoutOrder = order,
	}, insides), function()
		openMenu(name)
	end)
	button.Label.TextWrapped = false
	button.SelectionImageObject = selectionRect
	attachDot(name, button, wide and 26 or 24, 4)
	menuButtons[name] = button
	table.insert(progButtons, { name = name, sheen = Actions.sheen(button), next = os.clock() + 1 + order })
	return button
end

local function buildNav()
	groups.nav = Layout.group("Nav", Enum.FillDirection.Vertical, S.l)
	-- Core progression: filled by buildMenu when the arrangement's menu has it.
	groups.prog = Layout.group("Progression", Enum.FillDirection.Vertical, S.s, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Bottom)
end

-- The two action buttons --------------------------------------------------------------------------
-- HUSS and SHOW OFF themselves, in the look (built again when it changes).
local function buildActionButtons()
	local actions = groups.actions
	if huss then
		-- A hold on the old button ends with it: its InputEnded will never come, and the hold would
		-- go on tapping by itself.
		if huss.pressing then
			huss.pressing = false
			HussController.holdEnd()
		end
		huss.holder:Destroy()
		show.button:Destroy()
	end
	-- HUSS: the button a phone player presses thousands of times. Mouse players can click
	-- anywhere or press F; the button is still there for them.
	huss = Actions.huss({ Size = 144, LayoutOrder = 2, Parent = actions })
	local hussButton = huss.button
	hussButton.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if not huss.pressing then
				-- The HUSS first, on this frame; the button's press is only how it looks. The flag is up
				-- before the HUSS so that its feedback (Actions: no pop while pressing) sees the press.
				huss.pressing = true
				HussController.holdBegin()
				huss.press(true)
			end
		end
	end)
	hussButton.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if huss.pressing then
				HussController.holdEnd()
				huss.press(false)
			end
		end
	end)
	Kit.registry.HussButton = function()
		HussController.tap()
	end

	-- SHOW OFF: always in the same place; what it can do right now is its state.
	show = Actions.showOff({
		Size = 112,
		LayoutOrder = 1,
		Parent = actions,
		OnClick = function()
			if show.state == "away" and Hud.onGuideToStage then
				Hud.onGuideToStage()
			end
			if Hud.onShowOffPressed then
				Hud.onShowOffPressed()
			end
		end,
	})
	show.set("away", 0, nil)
	huss.button.SelectionImageObject = selectionRound
	show.button.SelectionImageObject = selectionRect
	-- HUSS full and rattling: SHOW OFF answers, so the eye goes on to what spends the energy.
	huss.onRattle = function()
		show.nudge()
	end
end

local function buildActions()
	local actions = Layout.group("Actions", Enum.FillDirection.Horizontal, S.m, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Bottom)
	groups.actions = actions
	buildActionButtons()

	-- For touch screens: the right thumb's row, the pair and then room for Roblox's jump button
	-- (as tall as the button reaches), standing on the bottom edge so that whatever is stacked on
	-- the row clears the jump button too (see arrangeActions).
	actionRows.bottom = Layout.group("ThumbRow", Enum.FillDirection.Horizontal, S.m, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Bottom)
	actionRows.bottom.LayoutOrder = 1
	actionRows.pair = Layout.group("Pair", Enum.FillDirection.Horizontal, S.m, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
	actionRows.pair.LayoutOrder = 1
	actionRows.pair.Parent = actionRows.bottom
	actionRows.jump = Layout.spacer("JumpButton", Vector2.zero, 2)
	actionRows.jump.Parent = actionRows.bottom
	-- The inset layout: a column beside HUSS in which UPGRADES, BALLS and MOVES stand on SHOW OFF.
	actionRows.inset = Layout.group("InsetColumn", Enum.FillDirection.Vertical, S.l, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Bottom)
	actionRows.inset.LayoutOrder = 1
	slots.actions = actionRows.inset
end

local function buildHint()
	local hint = Layout.group("Hint", Enum.FillDirection.Vertical, 0)
	hint.Visible = false
	groups.hint = hint
	hintLabel = Kit.pill({ Name = "Hint", Text = "", Color = "navy", TextSize = T.body, Height = 34, Visible = false, Parent = hint })
	hintLabel.Label.Font = Theme.fontDisplay
	hintLabel.Label.TextColor3 = Color3.fromRGB(255, 240, 200)
end

-- Orange glow creeping in from the screen edges while the lock-in meter is high.
local function buildVignette()
	vignette = Kit.frame({ Name = "LockInVignette", Size = UDim2.fromScale(1, 1), ZIndex = 0, Parent = root })
	for _, side in {
		{ UDim2.new(1, 0, 0, 150), UDim2.new(), Vector2.zero, 90 },
		{ UDim2.new(1, 0, 0, 150), UDim2.fromScale(0, 1), Vector2.new(0, 1), -90 },
		{ UDim2.new(0, 190, 1, 0), UDim2.new(), Vector2.zero, 0 },
		{ UDim2.new(0, 190, 1, 0), UDim2.fromScale(1, 0), Vector2.new(1, 0), 180 },
	} do
		local edge = Kit.frame({ Size = side[1], Position = side[2], AnchorPoint = side[3], BackgroundColor3 = C.orange, ZIndex = 0, Parent = vignette })
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = side[4]
		gradient.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 1) })
		gradient.Parent = edge
		table.insert(vignetteGradients, gradient)
	end
end

local function setVignette(strength: number)
	if math.abs(strength - vignetteStrength) < 0.02 then
		return
	end
	vignetteStrength = strength
	local alpha = 1 - strength * 0.55
	for _, gradient in vignetteGradients do
		gradient.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, alpha), NumberSequenceKeypoint.new(1, 1) })
	end
end

-- Display text that runs from white at the top into a colour, with its ink outline.
local function shout(props)
	local color = props.Color or C.power
	props.Color = nil
	props.Font = props.Font or Theme.fontDisplay
	props.TextColor3 = WHITE
	local label = Kit.text(props)
	local stroke = Kit.textStroke(label, INK, props.Stroke or math.clamp(props.TextSize * 0.08, 3, 7))
	local gradient = Instance.new("UIGradient")
	gradient.Name = "Fill"
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.45, WHITE:Lerp(color, 0.35)), ColorSequenceKeypoint.new(1, color) })
	gradient.Parent = label
	return label, stroke, gradient
end

local function buildOverlay()
	letterTop = Kit.frame({ Name = "LetterTop", Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), Parent = overlayLayer })
	letterBottom = Kit.frame({ Name = "LetterBottom", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), Parent = overlayLayer })
	titleSlam, titleStroke = shout({ Name = "Title", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 84), Size = UDim2.fromOffset(1000, 96), Text = "", TextSize = 84, Color = C.orange, Visible = false, Parent = overlayLayer })
	inspireLabel = shout({ Name = "Inspired", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -96), Size = UDim2.fromOffset(900, 70), Text = "", TextSize = 58, Color = C.power, Visible = false, Parent = overlayLayer })
end

-- The spectator's HYPE button, in the look (built again when it changes).
local function buildCheer()
	local wasVisible = cheerButton ~= nil and cheerButton.Visible
	if cheerButton then
		cheerButton:Destroy()
	end
	cheerButton = Kit.chunky({
		Name = "CheerButton",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -150),
		Size = UDim2.fromOffset(330, 88),
		Color = "gold",
		Font = Theme.fontDisplay,
		Text = "HYPE THEM UP!",
		TextSize = 32,
		Icon = "fire",
		IconSize = 64,
		Radius = 22,
		Lip = 8,
		StrokeThickness = 5,
		Parent = overlayLayer,
	}, function()
		if Hud.onCheerPressed then
			Hud.onCheerPressed()
		end
		cheerButton.Visible = false
	end)
	cheerButton.Visible = wasVisible
end

-- Popups ---------------------------------------------------------------------------------------------
local function getPop()
	popCursor = popCursor % 28 + 1
	local pop = popPool[popCursor]
	if not pop then
		local label = Kit.text({ Name = "Pop", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(320, 80), Font = Theme.fontDisplay, Parent = popLayer })
		local stroke = Kit.textStroke(label, INK, 4)
		pop = { label = label, stroke = stroke, token = 0 }
		popPool[popCursor] = pop
	end
	return pop
end

local function characterScreenPoint(yOffset: number): Vector2?
	local character = localPlayer.Character
	local head = character and character:FindFirstChild("Head")
	local camera = workspace.CurrentCamera
	if not head or not camera then
		return nil
	end
	local point, visible = camera:WorldToViewportPoint(head.Position + Vector3.new(0, yOffset, 0))
	if not visible then
		return nil
	end
	return (Vector2.new(point.X, point.Y) - root.AbsolutePosition) / uiScale.Scale
end

-- Floating text. position is in HUD (pre-scale) pixels.
function Hud.pop(text: string, color: Color3, size: number, position: Vector2, options)
	options = options or {}
	local pop = getPop()
	pop.token += 1
	local token = pop.token
	local label = pop.label
	label.Text = text
	label.Font = options.font or Theme.fontDisplay
	label.TextColor3 = color
	label.TextSize = size
	label.Rotation = options.rotation or 0
	label.TextTransparency = 0
	label.Position = UDim2.fromOffset(position.X, position.Y)
	label.Visible = true
	pop.stroke.Transparency = 0
	pop.stroke.Color = options.strokeColor or INK
	pop.stroke.Thickness = math.clamp(size * 0.09, 2.5, 6)
	local rise = options.rise or 70
	local life = options.life or 0.7
	local drift = options.drift or 0
	task.spawn(function()
		local start = os.clock()
		while pop.token == token do
			local k = (os.clock() - start) / life
			if k >= 1 then
				break
			end
			local ease = 1 - (1 - k) * (1 - k)
			label.Position = UDim2.fromOffset(position.X + drift * ease, position.Y - rise * ease)
			local fade = k < 0.55 and 0 or (k - 0.55) / 0.45
			label.TextTransparency = fade
			pop.stroke.Transparency = fade
			if options.punch then
				label.TextSize = size * (k < 0.15 and (0.6 + k / 0.15 * 0.6) or (1.2 - math.min(1, (k - 0.15) / 0.2) * 0.2))
			end
			RunService.RenderStepped:Wait()
		end
		if pop.token == token then
			label.Visible = false
		end
	end)
	return pop
end

-- One of the player's own HUSS words or numbers (onTapped), under the cap: no more than VFX.HUSS_POP_LIMIT of them
-- on screen at once. The new one always shows (it answers the HUSS just made); the oldest still up go at once
-- instead (taken off in the same frame: at this pace a fade would only add to the pile). mobile.hussPops: the
-- ones on screen, oldest first.
mobile.hussPops = {}
function mobile.hussPop(text: string, color: Color3, size: number, position: Vector2, options)
	local list = mobile.hussPops
	for index = #list, 1, -1 do
		local entry = list[index]
		if entry.pop.token ~= entry.token or not entry.pop.label.Visible then
			table.remove(list, index) -- gone, or its label taken for something else
		end
	end
	local pop = Hud.pop(text, color, size, position, options)
	table.insert(list, { pop = pop, token = pop.token })
	while #list > VFX.HUSS_POP_LIMIT do
		local old = table.remove(list, 1).pop
		old.token += 1 -- (its own loop ends on its next step)
		old.label.Visible = false
	end
end

local HUSS_COLORS = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 232, 140), Color3.fromRGB(255, 150, 50) }
local HUSS_SIZES = { 42, 54, 86 }
-- Held or tapped fast, the words go sooner and the first two are smaller, so a run of them is a
-- rhythm, not a pile (two on screen rather than four).
local QUICK_TAP = 0.24
local lastWordClock = 0

local function onTapped(gain: number, triple: boolean, beat: number)
	local point = characterScreenPoint(1.2)
	if not point then
		local size = root.AbsoluteSize / uiScale.Scale
		point = Vector2.new(size.X * 0.5, size.Y * 0.45)
	end
	local side = (math.random() < 0.5) and -1 or 1
	local clock = os.clock()
	local quick = clock - lastWordClock < QUICK_TAP
	lastWordClock = clock
	local size = math.floor(HUSS_SIZES[beat] * ((quick and not triple) and 0.82 or 1) + 0.5)
	-- The floating word and number: not with HUSS POP-UPS off (SETTINGS; VFX.popup).
	if VFX.popup("words") then
		mobile.hussPop(triple and "HUSS!" or "HUSS", HUSS_COLORS[beat], size, point + Vector2.new(side * math.random(70, 150), math.random(-40, 20)), {
			rotation = math.random(-16, 16),
			rise = triple and 60 or 40,
			life = (triple and 0.75 or 0.5) * (quick and 0.62 or 1),
			drift = side * 24,
			punch = true,
			strokeColor = triple and Color3.fromRGB(120, 30, 0) or INK,
		})
	end
	if gain > 0 and VFX.popup("numbers") then -- (the UI lab's rehearsed HUSSes earn nothing)
		mobile.hussPop("+" .. Format.number(gain), triple and C.power or C.energy, triple and 32 or 26, point + Vector2.new(math.random(-36, 36), -66), {
			rise = 80,
			life = 0.8,
			font = Theme.fontUI,
		})
	end
	if triple then
		VFX.fovPunch(1.6)
	end
	huss.tapped(beat)
	Kit.pop(energyBar, triple and 0.04 or 0.015, 0.15)
end

-- Auto HUSS (Andrew, 2026-11-30: "Auto HUSS feedback"; it used to fill the bar with nothing on screen saying so).
-- While it is filling the tank, AUTO and what it adds a second stand on a tab on the bar's right end, opposite HUSS
-- ENERGY (GLAZE.auto); each automatic HUSS (HussController.auto: the body HUSSes there) swells the tab, nudges the
-- bar and floats its number by the character, smaller and quieter than a HUSS of your own.
-- mobile.autoTab: the tab; mobile.autoText: what it last said.
function mobile.buildAuto()
	if energyBar:GetAttribute("Look") == "glaze" then
		local spec = GLAZE.auto
		local tab = Kit.tag({ Name = "Auto", Text = "AUTO", Color = "purple", Font = Theme.fontDisplay, TextSize = spec.text, Height = spec.height, PadX = spec.padX, StrokeThickness = 3, ZIndex = 4, Parent = energyBar })
		tab.AnchorPoint = Vector2.new(1, 1)
		tab.Position = UDim2.new(1, -spec.inset, 0, GLAZE.energy.label.overlap)
		mobile.autoTab = tab
	else
		local tab = Kit.pill({ Name = "Auto", Text = "AUTO", Color = "purple", TextSize = T.tag, Height = 18, ZIndex = 6, Parent = energyBar })
		tab.AnchorPoint = Vector2.new(1, 0.5)
		tab.Position = UDim2.new(1, -14, 0, -1)
		mobile.autoTab = tab
	end
	mobile.autoTab.Visible = false
	mobile.autoText = nil
end

-- What Auto HUSS adds a second, as the HUD words it (also for the UI lab).
function mobile.autoRate(): number
	local derived = State.derived()
	if not derived or derived.autoRate <= 0 then
		return 0
	end
	local focus = 1 + (State.get("focus") or 0) * ((State.get("focusCap") or 1) - 1)
	return derived.autoRate * derived.energyPerHuss * focus
end

function mobile.refreshAuto(full: boolean)
	local tab = mobile.autoTab
	if not tab or not tab.Parent then
		return
	end
	local rate = mobile.autoRate()
	-- Not while the tank is full (nothing is being added), in a show-off, or where a phone design's numbers stand there.
	local showing = rate > 0 and not full and not Hud.cinematic and Hud.energyReadout ~= "float"
	if showing then
		-- The room the bar's top edge leaves after HUSS ENERGY: on a short bar (a small phone) AUTO alone, or nothing.
		local label = tab.Label
		local left = 0
		if energyCaption and energyCaption.Visible then
			left = energyCaption.Position.X.Offset + energyCaption.AbsoluteSize.X / math.max(0.01, uiScale.Scale)
		end
		local room = energyBar.Size.X.Offset - GLAZE.auto.inset - left - S.m
		local text = "AUTO +" .. Format.number(rate) .. "/s"
		if textWidth(text, label.TextSize, label.Font) + 2 * GLAZE.auto.padX > room then
			text = "AUTO"
		end
		showing = textWidth(text, label.TextSize, label.Font) + 2 * GLAZE.auto.padX <= room
		if showing and text ~= mobile.autoText then
			mobile.autoText = text
			label.Text = text
		end
	end
	tab.Visible = showing
end

-- One number and one swell of the tab every GLAZE.auto.every seconds at most, carrying whatever arrived meanwhile: a
-- fast Auto HUSS (five a second late in the game) would otherwise pile its numbers over the character.
-- mobile.autoPending: energy not yet floated; mobile.autoShownAt: when the last number went; mobile.autoQueued: one waits.
function mobile.onAuto(gain: number)
	if Hud.cinematic or not energyBar then
		return
	end
	mobile.autoPending = (mobile.autoPending or 0) + gain
	local wait = GLAZE.auto.every - (os.clock() - (mobile.autoShownAt or 0))
	if wait <= 0 then
		mobile.showAuto()
	elseif not mobile.autoQueued then
		mobile.autoQueued = true
		task.delay(wait, function()
			mobile.autoQueued = false
			mobile.showAuto()
		end)
	end
end

function mobile.showAuto()
	local gain = mobile.autoPending or 0
	mobile.autoPending = 0
	if gain <= 0 or Hud.cinematic or not energyBar then
		return
	end
	mobile.autoShownAt = os.clock()
	local tab = mobile.autoTab
	if tab and tab.Visible then
		Kit.pop(tab, GLAZE.auto.pop, 0.24)
	end
	Kit.pop(energyBar, 0.01, 0.15)
	if not VFX.popup("numbers") then
		return
	end
	local point = characterScreenPoint(1.2)
	if not point then
		return -- off screen: the tab says it
	end
	Hud.pop("+" .. Format.number(gain), C.energy, 22, point + Vector2.new(math.random(-34, 34), -58), {
		rise = 56,
		life = 0.7,
		font = Theme.fontUI,
	})
end

-- For the UI lab: the tab's words, or nil while it is hidden.
function Hud.autoInfo(): (string?, number)
	local tab = mobile.autoTab
	return (tab and tab.Parent and tab.Visible) and tab.Label.Text or nil, mobile.autoRate()
end

-- Training strip ------------------------------------------------------------------------------------
local ZONE_ICONS = { court = "hoop", alley = "bricks" }

-- Called by Training when you walk into or out of a training zone (or earn the one you are in).
function Hud.setTraining(zone, unlocked: boolean)
	local key = zone and (zone.id .. (unlocked and ":open" or ":locked")) or nil
	Hud.trainingZone = zone
	Hud.trainingUnlocked = zone ~= nil and unlocked
	if key == trainKey then
		return
	end
	local entered = key ~= nil
	trainKey = key
	if not entered then
		-- The tray stays while the meter drains, then the frame loop puts it away. (Walking out of
		-- a zone that was never yours is not worth a goodbye.)
		local wasLocked = trainLockedText ~= nil
		trainLockedText = nil
		trainShownUntil = wasLocked and 0 or os.clock() + 1.1
		if wasLocked then
			trainStrip.Visible = false
		end
		return
	end
	trainHot = false
	trainPill.Label.Text = string.upper(zone.name)
	if unlocked then
		trainPillColor = zone.color
		if Theme.look == "glaze" then
			Kit.lookSurface(trainPill, trainPillColor)
		else
			trainPill.BackgroundColor3 = zone.color
		end
		Icons.apply(trainPill.Glyph, ZONE_ICONS[zone.id] or "whistle")
		trainLockedText = nil
		Kit.shade(focusMeter.fill, P.cyan)
		focusLabel.TextColor3 = C.energy
	else
		-- Not yours yet: what it takes, written in the empty meter; HUSSing here is worth x1.
		trainPillColor = C.disabled
		if Theme.look == "glaze" then
			Kit.lookSurface(trainPill, trainPillColor)
		else
			trainPill.BackgroundColor3 = C.disabled
		end
		Icons.apply(trainPill.Glyph, "locked")
		local venue = zone.requirement and zone.requirement.venue and Venues.get(zone.requirement.venue)
		trainLockedText = venue and string.format("GET ON %s'S LIST", string.upper(venue.name)) or string.upper(TrainingZones.requirementText(zone))
		focusMeter.set(0, trainLockedText)
		focusLabel.Text = "x1"
		focusLabel.TextColor3 = C.sub
	end
	trainStrip.Visible = not Hud.cinematic
	Kit.pop(trainStrip, 0.12, 0.26)
	Kit.pop(trainPill, 0.16, 0.3)
end

-- The meter just filled.
function Hud.trainingLockedIn()
	Kit.pop(focusLabel, 0.3, 0.3)
	Kit.pop(focusMeter.frame, 0.06, 0.25)
end

-- Per frame: the meter, what it says and the multiplier beside it. A short meter (a phone, a TV)
-- gets the short words rather than smaller ones.
local function updateTraining(derived)
	local focus = State.get("focus") or 0
	local zone = Hud.trainingZone
	local showing = zone ~= nil or focus > 0.02 or os.clock() < trainShownUntil
	if not showing or Hud.cinematic or Hud.quietTraining then -- quietTraining: the tutorial's first fill and walk (Reveal)
		trainStrip.Visible = false
		return Hud.quietTraining and 0 or focus -- (0: no edge glow either)
	end
	trainStrip.Visible = true
	if zone and not Hud.trainingUnlocked then
		return focus
	end
	local cap = State.get("focusCap") or 1
	if zone then
		cap = TrainingZones.mult(zone, derived.focusLevel or 0) -- no waiting for the server to say so
	end
	local mult = 1 + focus * (cap - 1)
	focusLabel.Text = Format.mult(math.floor(mult * 100 + 0.5) / 100)
	local hot = focus >= 0.99
	if hot ~= trainHot then
		trainHot = hot
		Kit.shade(focusMeter.fill, hot and P.gold or P.cyan)
		focusLabel.TextColor3 = hot and C.power or C.energy
	end
	local long = focusMeter.frame.Size.X.Offset >= 200
	local text
	if not zone then
		text = long and "LEFT THE ZONE  ·  BACK TO x1" or "BACK TO x1"
	elseif hot then
		text = long and string.format("LOCKED IN  ·  EVERY HUSS %s", Format.mult(cap)) or string.format("LOCKED IN  ·  %s", Format.mult(cap))
	else
		text = long and string.format("KEEP HUSSING  ·  UP TO %s", Format.mult(cap)) or string.format("KEEP HUSSING  ·  %s", Format.mult(cap))
	end
	focusMeter.set(focus, text)
	return focus
end

-- The plates the HUD builds once (the training tray, its zone pill, the hint), worn in the look
-- (Kit.lookSurface): Glaze's material in the Glaze look, as built in the classic one.
local function wearLook()
	if trainStrip then
		Kit.lookSurface(trainStrip, "navy")
		if Theme.look == "classic" and typeof(trainPillColor) == "Color3" then
			-- Exactly as a classic session colours it: through the pill's own recolouring.
			Kit.lookSurface(trainPill, trainPillColor)
			trainPill.BackgroundColor3 = trainPillColor
		else
			Kit.lookSurface(trainPill, trainPillColor)
		end
	end
	if hintLabel then
		Kit.lookSurface(hintLabel, "navy")
	end
end

-- Toasts and banners ---------------------------------------------------------------------------------
-- A one-line note under the status, in its tone's colour, gone after a few seconds.
function Hud.toast(text: string, tone: string?)
	if tone ~= "warn" and Hud.modalOpen() then
		-- Not on top of a card: after it. (Warnings answer something just pressed: they go now.)
		task.spawn(function()
			local deadline = os.clock() + 8
			while Hud.modalOpen() and os.clock() < deadline do
				task.wait(0.25)
			end
			Hud.toast(text, "later:" .. tostring(tone))
		end)
		return
	end
	if tone and string.sub(tone, 1, 6) == "later:" then
		tone = string.sub(tone, 7)
	end
	local icon, body = leadingIcon(text)
	local palette = tone == "warn" and "red" or (tone == "good" and "green" or "navy")
	icon = icon or (tone == "warn" and "locked" or (tone == "good" and "check" or nil))
	-- Glaze, with a window open: one light line, shown above the window where the toasts always are
	-- (a banner waits for the window instead: Notifications).
	local parent = groups.toasts
	if Theme.look == "glaze" and Hud.windowOpen and aboveToasts then
		local scale = math.max(0.01, uiScale.Scale)
		local at = (groups.toasts.AbsolutePosition - root.AbsolutePosition) / scale
		aboveToasts.Position = UDim2.fromOffset(at.X + groups.toasts.AbsoluteSize.X / scale / 2, at.Y)
		parent = aboveToasts
	end
	local toast = Kit.chip({ Name = "Toast", Icon = icon, Text = body, Color = palette, TextSize = T.label, Height = 34, Parent = parent })
	if Theme.look == "glaze" then
		Kit.lookSurface(toast, palette)
	end
	-- Glaze with REDUCE EFFECTS (Kit.still): no pop; it simply appears, and fades.
	local still = Kit.still()
	local toastScale = Kit.scaleOf(toast)
	if not still then
		toastScale.Scale = 0.5
		Kit.tween(toastScale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	task.delay(3.2, function()
		if still then
			Hud.fadeOut(toast, 0.22)
		else
			Kit.tween(toastScale, 0.22, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		end
		task.wait(0.24)
		toast:Destroy()
	end)
end

-- Fades a piece and everything in it (REDUCE EFFECTS' way of leaving: no scale).
function Hud.fadeOut(item: Instance, time: number)
	for _, d in { item, table.unpack(item:GetDescendants()) } do
		if d:IsA("GuiObject") and d.BackgroundTransparency < 1 then
			Kit.tween(d, time, { BackgroundTransparency = 1 })
		end
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			Kit.tween(d, time, { TextTransparency = 1 })
		elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
			Kit.tween(d, time, { ImageTransparency = 1 })
		elseif d:IsA("UIStroke") then
			Kit.tween(d, time, { Transparency = 1 })
		end
	end
end

-- Big centre-screen announcement: the title slams in over turning rays of its colour, the
-- subtitle in a pill under it. One at a time: a new one sends the one on screen off at once (the
-- announcement queue starts the next before the last has faded, and two titles drawn over each
-- other could not be read).
local bannerDismiss = nil
Hud.onBanner = nil -- called as a banner starts (the payout's receipt makes way)
Hud.queueBanner = nil -- set by Notifications: function(show) puts a held banner in its announcement queue
-- A card that takes the centre (a venue unlock: VenueUI.celebrate) sends the banner on screen off first.
function Hud.clearBanner()
	if bannerDismiss then
		bannerDismiss(0.12)
	end
end
function Hud.banner(title: string, subtitle: string?, color: Color3?, duration: number?)
	-- Glaze: never over an open window. (Server notices wait in Notifications' queue; this catches the
	-- client's own, such as the tutorial's last banner.) It waits in that same queue, so it takes its turn with
	-- the cards and banners that waited for the window too, instead of landing on one of them.
	if Theme.look == "glaze" and Hud.windowOpen then
		if Hud.queueBanner then
			Hud.queueBanner(function()
				Hud.banner(title, subtitle, color, duration)
			end)
			return
		end
		task.spawn(function()
			repeat
				task.wait(0.1)
			until not Hud.windowOpen
			Hud.banner(title, subtitle, color, duration)
		end)
		return
	end
	if bannerDismiss then
		bannerDismiss(0.12)
	end
	if Hud.onBanner then
		Hud.onBanner()
	end
	color = color or C.power
	local holder = Kit.frame({ Name = "Banner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.33), Size = UDim2.fromOffset(1000, 200), ZIndex = 20, Parent = overlayLayer })
	local glow = Kit.icon("fx_glow", { Name = "Glow", Size = 560, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Color = color, ZIndex = 20, Parent = holder })
	glow.ImageTransparency = 0.45
	local rays = Kit.icon("fx_rays", { Name = "Rays", Size = 520, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Color = color, ZIndex = 20, Parent = holder })
	rays.ImageTransparency = 0.55
	local main, mainStroke = shout({ Size = UDim2.new(1, 0, 0, 100), Text = title, TextSize = 90, Color = color, ZIndex = 21, Parent = holder })
	local sub
	if subtitle then
		local icon, body = leadingIcon(subtitle)
		sub = Kit.chip({ Name = "Sub", Icon = icon, Text = body, Color = "navy", TextSize = 22, Height = 42, ZIndex = 22, Parent = holder })
		sub.AnchorPoint = Vector2.new(0.5, 0)
		sub.Position = UDim2.new(0.5, 0, 0, 108)
	end
	-- Glaze with REDUCE EFFECTS (Kit.still): no slam and no turning rays: it appears, and fades.
	local still = Kit.still()
	local bannerScale = Kit.scaleOf(holder)
	local started = os.clock()
	local spin
	if still then
		bannerScale.Scale = 1
		spin = { Disconnect = function() end }
	else
		bannerScale.Scale = 2.2
		Kit.tween(bannerScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		spin = RunService.RenderStepped:Connect(function()
			rays.Rotation = (os.clock() - started) * 24
		end)
	end
	local gone = false
	local function dismiss(fade: number)
		if gone then
			return
		end
		gone = true
		if bannerDismiss == dismiss then
			bannerDismiss = nil
		end
		Kit.tween(main, fade, { TextTransparency = 1 })
		Kit.tween(mainStroke, fade, { Transparency = 1 })
		Kit.tween(rays, fade, { ImageTransparency = 1 })
		Kit.tween(glow, fade, { ImageTransparency = 1 })
		if still then
			if sub then
				Hud.fadeOut(sub, fade)
			end
		else
			Kit.tween(bannerScale, fade, { Scale = sub and 1.08 or 1.2 })
			if sub then
				Kit.tween(Kit.scaleOf(sub), math.min(0.22, fade), { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			end
		end
		task.delay(fade + 0.02, function()
			spin:Disconnect()
			holder:Destroy()
		end)
	end
	bannerDismiss = dismiss
	task.delay(duration or 2.6, function()
		dismiss(0.3)
	end)
end

-- Cinematic overlay ----------------------------------------------------------------------------------
-- Hud.cinematic: the player's own show-off is being PERFORMED (what waits for it, the announcements, the
-- panels, the HUSS feel, reads this). Hud.cinematicOverlay: its CAMERA PRESENTATION is on screen (the
-- letterbox, the title under the top bar, the HUD hidden). A skip, or SHOW-OFF CINEMATICS off, takes the
-- presentation away and leaves the performance: Hud.cinematic stays true until the move ends.
Hud.cinematicOverlay = false
Hud.LETTERBOX = 64 -- design pixels, each bar (CinematicSkip sits in the lower one)

-- Where the title and the INSPIRED counter go: under the top bar in the presentation; over the HUD
-- without it (three tenths of the way down, the middle of the screen, where nothing of the HUD stands).
-- (A field, not a local: this file is at Luau's limit of 200 locals.)
function Hud.placeCinematicText()
	if Hud.cinematicOverlay then
		titleSlam.Position = UDim2.new(0.5, 0, 0, 84)
		titleSlam.TextSize = 84
		-- The counter is out of the picture: centred in the top letterbox bar, between Roblox's own top
		-- bar buttons at the corners. (The title sits under the bar, so the two never overlap.)
		inspireLabel.AnchorPoint = Vector2.new(0.5, 0.5)
		inspireLabel.Position = UDim2.new(0.5, 0, 0, Hud.LETTERBOX / 2)
		inspireLabel.TextSize = 40
	else
		-- (Lower than a fifth: the Glaze desktop's status module stands at the top centre.)
		titleSlam.Position = UDim2.new(0.5, 0, 0.3, 0)
		titleSlam.TextSize = 72
		inspireLabel.AnchorPoint = Vector2.new(0.5, 0)
		inspireLabel.Position = UDim2.new(0.5, 0, 0.3, 6)
		inspireLabel.TextSize = 44
	end
end

-- overlay: false for a show-off without its camera presentation (SHOW-OFF CINEMATICS off): the HUD stays
-- and the move's name shows over it for a moment.
function Hud.setCinematic(enabled: boolean, title: string?, overlay: boolean?)
	Hud.cinematic = enabled
	Hud.cinematicOverlay = enabled and overlay ~= false
	local bars = Hud.cinematicOverlay
	hudLayer.Visible = not bars
	Kit.tween(letterTop, 0.3, { Size = UDim2.new(1, 0, 0, bars and Hud.LETTERBOX or 0) })
	Kit.tween(letterBottom, 0.3, { Size = UDim2.new(1, 0, 0, bars and Hud.LETTERBOX or 0) })
	Hud.placeCinematicText()
	if enabled and title then
		titleSlam.Text = title
		titleSlam.Visible = true
		titleSlam.TextTransparency = 0
		titleStroke.Transparency = 0
		local titleScale = Kit.scaleOf(titleSlam)
		titleScale.Scale = 2.6
		Kit.tween(titleScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		task.delay(1.5, function()
			Kit.tween(titleSlam, 0.3, { TextTransparency = 1 })
			Kit.tween(titleStroke, 0.3, { Transparency = 1 })
		end)
	else
		titleSlam.Visible = false
	end
	if not enabled then
		inspireLabel.Visible = false
	end
end

-- A skip: the camera presentation goes (the letterbox closes, the HUD comes back, the title goes) and
-- the performance carries on (Hud.cinematic stays true until the move ends; ShowOffController).
function Hud.releaseCinematic()
	Hud.cinematicOverlay = false
	hudLayer.Visible = true
	Kit.tween(letterTop, 0.3, { Size = UDim2.new(1, 0, 0, 0) })
	Kit.tween(letterBottom, 0.3, { Size = UDim2.new(1, 0, 0, 0) })
	titleSlam.Visible = false
	Hud.placeCinematicText()
end

function Hud.setInspireCounter(count: number?, total: number?)
	if not count then
		inspireLabel.Visible = false
		return
	end
	inspireLabel.Visible = true
	inspireLabel.Text = string.format("INSPIRED  %d / %d", count, total or 0)
	Kit.pop(inspireLabel, 0.22, 0.16)
end

function Hud.showCheer(seconds: number)
	cheerButton.Visible = true
	Kit.pop(cheerButton, 0.3, 0.3)
	task.delay(seconds, function()
		cheerButton.Visible = false
	end)
end

-- Onboarding helpers ---------------------------------------------------------------------------------
function Hud.setHint(text: string?)
	hintLabel.Label.Text = text or ""
	hintLabel.Visible = text ~= nil
	groups.hint.Visible = text ~= nil
end

function Hud.menuButton(name: string)
	return menuButtons[name]
end

-- A notification on a menu button: something to buy, to claim, or ready. text: a count, or "!".
-- name is the notification's key (a button shows the one named by its `dot`, or its own name).
-- tone: "claim" for something waiting to be taken (a reward, LOCK IN, a new venue): its bubble pings now
-- and then (Kit.dotPing); anything else ("buy": what HUSS Power could buy) keeps still. Every bubble pops
-- in when it appears.
local dotPings = {} -- [button name] = when its bubble last pinged
function Hud.setMenuDot(name: string, visible: boolean, text: string?, tone: string?)
	local was = dotState[name] ~= nil and dotState[name].visible
	dotState[name] = { visible = visible, text = text, tone = tone }
	for buttonName, dot in menuDots do
		local entry = MENU[buttonName]
		if entry and (entry.dot or buttonName) == name then
			Kit.setDotText(dot, text)
			dot:SetAttribute("Tone", tone)
			if dot.Visible ~= visible then
				dot.Visible = visible
				if visible and not was then
					Kit.pop(menuButtons[buttonName], 0.15, 0.3)
					Kit.pop(dot, 0.6, 0.45)
					dotPings[buttonName] = os.clock()
				end
			end
		end
	end
end

-- Every claim bubble on show pings in turn, one every so often (the slow loop calls this).
local function pingDots(now: number)
	local spec = G.dot
	local order = 0
	for buttonName, dot in menuDots do
		if dot.Visible and dot.Parent and dot:GetAttribute("Tone") == "claim" then
			order += 1
			local last = dotPings[buttonName] or 0
			if now - last >= spec.pulseEvery + order * 0.37 then
				dotPings[buttonName] = now
				Kit.dotPing(dot)
			end
		end
	end
end

-- The gold note under a wide menu button's label (Glaze REWARDS: a gift ready, the next gift's
-- countdown, the streak day), or nil for none. key: the note's key (a button shows the one named by
-- its `note`). What it says comes from what the client already knows (Rewards.luau).
-- short: the same in a word or a time, for a one-cell button's hanging tab (nil: that button shows no note).
-- tone: that tab's colour (a palette name; gold when nil).
function Hud.setMenuNote(key: string, text: string?, short: string?, tone: string?)
	if noteState[key] == text and mobile.noteShort[key] == short and mobile.noteTone[key] == tone then
		return
	end
	noteState[key] = text
	mobile.noteShort[key] = short
	mobile.noteTone[key] = tone
	for buttonName, entry in menuNotes do
		local menu = MENU[buttonName]
		if menu and (menu.note or buttonName) == key and entry.tag.Parent then
			local button = menuButtons[buttonName]
			if entry.compact then
				entry.tag.Label.Text = short or ""
				entry.tag.Visible = short ~= nil
				Kit.setTag(entry.tag, tone or "gold")
			else
				-- The label is larger while it stands alone: its box and its size follow the note.
				local insides = rewardsInsides(entry.size, entry.cell, text ~= nil)
				entry.tag.Label.Text = text or ""
				entry.tag.Visible = text ~= nil
				button.Label.Size = insides.LabelSize
				local limit = button.Label:FindFirstChildOfClass("UITextSizeConstraint")
				if limit then
					limit.MaxTextSize = insides.labelText
				end
				Kit.setRest(button, button.Label, insides.LabelPosition)
				Kit.setRest(button, entry.tag, insides.notePosition)
			end
		end
	end
end

-- Where the tutorial's hand goes to point at HUSS ("huss") or SHOW OFF: over it, or on it when the
-- progression buttons stand on the actions and the space over them is taken.
function Hud.actionPointer(which: string): (Vector2, string)
	local button = which == "huss" and huss.button or show.button
	local h = button.Size.Y.Offset
	local region = Layout.placement(Hud.arrangement, Hud.class, "prog")
	if region == "BottomRight" or region == "@actions" then
		return Vector2.new(8, h * 0.22), "👆"
	end
	return Vector2.new(0, -(h / 2 + 34)), "👇"
end

-- Where the tutorial's hand goes to point at a menu button: beside it on the side its group leaves
-- free, or on it in a grid. Returns the offset from the button's centre (design pixels) and the hand.
function Hud.menuPointer(name: string): (Vector2, string)
	local button = menuButtons[name]
	local size = button and button.Size or UDim2.fromOffset(60, 60)
	local w, h = size.X.Offset, size.Y.Offset
	local inProg = button ~= nil and button:IsDescendantOf(groups.prog)
	local form = inProg and Hud.progForm or Hud.navForm
	if form == "column" and not inProg then
		return Vector2.new(w / 2 + 40, 0), "👈"
	elseif form == "grid2" or form == "grid3" then
		return Vector2.new(4, 30), "👆"
	elseif inProg and form == "row" then
		return Vector2.new(0, -(h / 2 + 40)), "👇"
	elseif inProg then
		-- A stack or a column at the right edge: the hand comes from the left.
		return Vector2.new(-(w / 2 + 40), 0), "👉"
	end
	return Vector2.new(0, h / 2 + 40), "👆"
end

function Hud.elements()
	return { hussButton = huss.button, showButton = show.button, energyBar = energyBar, root = root, hud = hudLayer, overlay = overlayLayer, pops = popLayer, power = powerHolder, gui = gui }
end

-- The container a HUD group lives in, for modules that add to the HUD (VenueUI's goal card).
function Hud.slot(name: string): Frame?
	return groups[name]
end

-- Whether the HUSS Power counter stands on its own off to the side (B Rail V2, above UPGRADES): Payout shows a payout's
-- amount clear of it and flies it in from there.
function Hud.counterOnTheSide(): boolean
	return mobile.counter ~= nil and mobile.counter.Parent ~= nil
end

-- Where the payout's receipt goes when the counter stands on its own (B Rail V2): under the counter's row, against the
-- left side of UPGRADES, clear of the boosts' timers; a place over the HUD, set from where things are drawn at that
-- moment, so nothing moves to make room. nil otherwise: the receipt then joins the toasts under the counter.
function Hud.receiptPlace(): Frame?
	if not (mobile.counter and mobile.counter.Parent) then
		return nil
	end
	local place = mobile.receiptPlace
	if not place or not place.Parent then
		place = Kit.frame({ Name = "ReceiptPlace", AnchorPoint = Vector2.new(1, 0), Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, ZIndex = 30, Parent = popLayer })
		Kit.list(place, Enum.FillDirection.Horizontal, S.xs, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
		mobile.receiptPlace = place
	end
	local k = uiScale.Scale
	local base = root.AbsolutePosition
	local function bottom(gui: GuiObject): number
		return (gui.AbsolutePosition.Y + gui.AbsoluteSize.Y - base.Y) / k
	end
	local top = bottom(mobile.counter)
	if groups.boosts.Parent == groups.power then
		for _, item in groups.boosts:GetDescendants() do
			if item:IsA("GuiObject") and item.Visible and item.AbsoluteSize.Y > 2 and not item:FindFirstAncestor("Tip") and item.Name ~= "Tip" then
				top = math.max(top, bottom(item))
			end
		end
	end
	local right = (groups.prog.AbsolutePosition.X - base.X) / k - S.m
	place.Position = UDim2.fromOffset(math.floor(right), math.floor(top + S.s))
	return place
end

-- Points in the HUD's design pixels (the space Hud.pop and the pops layer use): a little over
-- the player's head (nil when it is off screen), a GUI object's centre, the whole screen.
function Hud.characterPoint(yOffset: number): Vector2?
	return characterScreenPoint(yOffset)
end

function Hud.pointOf(gui: GuiObject): Vector2
	return (gui.AbsolutePosition + gui.AbsoluteSize / 2 - root.AbsolutePosition) / uiScale.Scale
end

function Hud.designSize(): Vector2
	return root.AbsoluteSize / uiScale.Scale
end

-- The server pays for a show-off as the move starts; the reward is shown as it ends. holdPower
-- keeps the HUSS Power counter at what it shows (or at `base`) until releasePower counts it up to
-- the real amount, as the payout lands. A hold never outlives HOLD_LIMIT seconds.
local HOLD_LIMIT = 25
function Hud.holdPower(base: number?)
	powerHold = { value = math.max(0, base or displayedPower), expires = os.clock() + HOLD_LIMIT }
	displayedPower = powerHold.value
	powerLabel.Text = Format.number(math.floor(displayedPower))
end

-- Returns whether there was a hold to let go of.
function Hud.releasePower(duration: number?): boolean
	if powerHold and not powerHold.release then
		powerHold.release = os.clock()
		powerHold.duration = math.max(0.05, duration or 0.8)
		return true
	end
	return false
end

-- The counter takes a payout: a ring of light behind it, a punch, its number gold for a moment.
function Hud.powerBurst(color: Color3?)
	color = color or C.power
	local ring = Kit.icon("fx_glow", { Name = "Burst", Size = 120, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Color = color, ZIndex = 0, Parent = powerHolder })
	ring.ImageTransparency = 0.05
	Kit.tween(ring, 0.5, { Size = UDim2.fromOffset(360, 360), ImageTransparency = 1 })
	local rays = Kit.icon("fx_rays", { Name = "Rays", Size = 120, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Color = color, ZIndex = 0, Parent = powerHolder })
	rays.ImageTransparency = 0.2
	Kit.tween(rays, 0.6, { Size = UDim2.fromOffset(320, 320), ImageTransparency = 1, Rotation = 45 })
	Kit.pop(powerHolder, 0.22, 0.4)
	powerLabel.TextColor3 = color
	Kit.tween(powerLabel, 1.1, { TextColor3 = WHITE })
	task.delay(0.7, function()
		ring:Destroy()
		rays:Destroy()
	end)
end

-- A rank-up told where the rank is shown (Notifications: the early ranks): the rank pill under the
-- counter (already showing the new rank's name) punches and glows in its colour, and a tag beside
-- it says what came with it. Nothing over the game, nothing to wait for.
function Hud.rankUp(name: string, color: Color3?, detail: string?, quiet: boolean?)
	color = color or C.power
	if titlePlate and titlePlate.Parent then
		-- Glaze: the title plate (already showing the new title) glows in its colour and punches, the light
		-- crosses it, and NEW TITLE! with what came with it hangs from its bottom edge for a moment (not
		-- when `quiet`: a major title's banner says it at the centre of the screen).
		local plate = titlePlate
		if not Kit.still() then
			local glow = Kit.icon("fx_glow", { Name = "TitleGlow", Size = 80, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Color = color, ZIndex = 2, Parent = plate })
			glow.ImageTransparency = 0.05
			Kit.tween(glow, 0.9, { Size = UDim2.fromOffset(640, 260), ImageTransparency = 1 })
			task.delay(0.95, function()
				glow:Destroy()
			end)
			Kit.pop(statusButton, 0.14, 0.5)
			Actions.sheen(plate)(0.6)
		end
		if quiet then
			return
		end
		local tag = Kit.tag({ Name = "TitleUp", Text = detail and ("NEW TITLE!   " .. string.upper(detail)) or "NEW TITLE!", Color = "gold", Font = Theme.fontDisplay, TextSize = 18, Height = 30, PadX = 14, ZIndex = 12, Parent = plate })
		tag.AnchorPoint = Vector2.new(0.5, 0.5)
		tag.Position = UDim2.new(0.5, 0, 1, 0)
		local tagScale = Kit.scaleOf(tag)
		if not Kit.still() then
			tagScale.Scale = 0.3
			Kit.tween(tagScale, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
		end
		task.delay(3.4, function()
			if Kit.still() then
				tag:Destroy()
				return
			end
			Kit.tween(tagScale, 0.2, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			task.wait(0.22)
			tag:Destroy()
		end)
		return
	end
	local rank = rankLabel.Parent.Parent
	local glow = Kit.icon("fx_glow", { Name = "RankGlow", Size = 60, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Color = color, ZIndex = 0, Parent = rank })
	glow.ImageTransparency = 0.15
	Kit.tween(glow, 0.8, { Size = UDim2.fromOffset(320, 150), ImageTransparency = 1 })
	Kit.pop(rank, 0.3, 0.45)
	local tag = Kit.pill({ Name = "RankUp", Text = detail and ("RANK UP!   " .. detail) or "RANK UP!", Color = "gold", TextSize = T.small, Height = 24, ZIndex = 6, Parent = rank })
	tag.Label.Font = Theme.fontDisplay
	tag.AnchorPoint = Vector2.new(0, 0.5)
	tag.Position = UDim2.new(1, S.s, 0.5, 0)
	local tagScale = Kit.scaleOf(tag)
	tagScale.Scale = 0.3
	Kit.tween(tagScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(3, function()
		Kit.tween(tagScale, 0.2, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.22)
		tag:Destroy()
		glow:Destroy()
	end)
end

-- State -> HUD ---------------------------------------------------------------------------------------
local chips = {}

-- Each boost or multiplier: its icon, the colour of its value, and its place in a row (the lasting
-- LOCK IN multiplier on the outside, timed boosts inwards, in the order they matter).
local BOOSTS = {
	hype = { icon = "megaphone", tone = "pink", order = 1 },
	town = { icon = "fire", tone = "orange", order = 2 },
	energy = { icon = "energy", tone = "cyan", order = 3 },
	power = { icon = "power", tone = "gold", order = 4 },
	rebirth = { icon = "lockin", tone = "red", order = 5 },
}

-- A boost as a badge: its icon, its value on a tab across the top edge, the time left under the
-- icon. The whole line ("x2 ENERGY  ·  4:10") shows beside it while the pointer is on it, or after
-- a tap.
-- Glaze: a small navy plate on its lip, the value on a tab in the boost's colour across the top
-- edge, the time left on a navy tab hanging under it (the right edge's fit counts that: fitBoosts).
local BADGE_HANG = GLAZE.badge.hang
local function makeGlazeBadge(key: string, info)
	local badge = Kit.boostBadge({ Name = "Chip_" .. key, Size = math.floor(tokens.badge * badgeScale), Icon = info.icon, Color = info.tone, TipTextSize = T.small, LayoutOrder = info.order, Parent = groups.boosts })
	local tip = badge.Tip
	tip.AnchorPoint = Vector2.new(1, 0.5)
	tip.Position = UDim2.new(0, -S.s, 0.5, 0)
	badge.MouseEnter:Connect(function()
		tip.Visible = true
	end)
	badge.MouseLeave:Connect(function()
		tip.Visible = false
	end)
	badge.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			tip.Visible = not tip.Visible
		end
	end)
	return badge
end

local function makeBadge(key: string, info)
	if Theme.look == "glaze" then
		return makeGlazeBadge(key, info)
	end
	local size = math.floor(tokens.badge * badgeScale)
	local badge = Kit.frame({ Name = "Chip_" .. key, Size = UDim2.fromOffset(size, size), BackgroundColor3 = WHITE, LayoutOrder = info.order, Parent = groups.boosts })
	Kit.corner(badge, 12)
	Kit.stroke(badge, INK, Theme.strokeSmall)
	Kit.shade(badge, P.navy)
	Kit.icon(info.icon, { Name = "Glyph", Size = math.floor(size * 0.66), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), ZIndex = 3, Parent = badge })
	local value = Kit.pill({ Name = "Value", Text = "", Color = info.tone, TextSize = T.caption, Height = 18, ZIndex = 5, Parent = badge })
	value.AnchorPoint = Vector2.new(0.5, 0.5)
	value.Position = UDim2.new(0.5, 0, 0, 0)
	value.Label.Font = Theme.fontDisplay
	Kit.label({ Name = "Timer", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(1, 6, 0, 15), Font = Theme.fontBodyHeavy, TextSize = T.caption, Text = "", TextColor3 = Color3.fromRGB(255, 244, 200), ZIndex = 5, Parent = badge })
	local tip = Kit.pill({ Name = "Tip", Text = "", Color = "navy", TextSize = T.small, Height = 26, ZIndex = 9, Parent = badge })
	tip.Visible = false
	tip.AnchorPoint = Vector2.new(1, 0.5)
	tip.Position = UDim2.new(0, -S.s, 0.5, 0)
	badge.MouseEnter:Connect(function()
		tip.Visible = true
	end)
	badge.MouseLeave:Connect(function()
		tip.Visible = false
	end)
	badge.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			tip.Visible = not tip.Visible
		end
	end)
	return badge
end

-- One chip or badge per boost (the arrangement's form). text nil removes it. value: the short
-- form for a badge ("x2"). note: the time left, or a word; timed: whether the note is a time.
local function setChip(key: string, text: string?, value: string?, note: string?, timed: boolean?)
	local info = BOOSTS[key]
	local chip = chips[key]
	if not text then
		if chip then
			chip:Destroy()
			chips[key] = nil
			queueFit()
		end
		return
	end
	if boostForm == "chips" then
		if not chip then
			chip = Kit.chip({ Name = "Chip_" .. key, Icon = info.icon, Text = text, Note = note, Color = "navy", TextSize = T.small, Height = 28, LayoutOrder = info.order, Parent = groups.boosts })
			chips[key] = chip
			Kit.pop(chip, 0.2, 0.3)
			queueFit()
		end
		local row = chip.Row
		row.Label.Text = text
		row.Note.Text = note or ""
		row.Note.Visible = note ~= nil
		return
	end
	if not chip then
		chip = makeBadge(key, info)
		chips[key] = chip
		Kit.pop(chip, 0.2, 0.3)
		queueFit()
	end
	local timer = timed and note or nil
	chip.Value.Label.Text = value or text
	chip.Tip.Label.Text = note and (text .. "  ·  " .. note) or text
	if chip:GetAttribute("Look") == "glaze" then
		-- The timer hangs under the badge; the icon keeps the middle of the face.
		chip.Timer.Label.Text = timer or ""
		chip.Timer.Visible = timer ~= nil
		return
	end
	chip.Timer.Text = timer or ""
	chip.Timer.Visible = timer ~= nil
	-- Without a timer the icon takes the middle.
	chip.Glyph.Position = UDim2.fromScale(0.5, timer and 0.4 or 0.52)
end


-- The tank just filled: a sweep of light along the bar, a chime, SHOW OFF answering (its tab says
-- where to go, or what a show-off would pay). That is the whole cue: no message over the game.
-- (The tutorial says what to do the first time: Onboarding.)
local wasFull = nil
local energyPulsing = false
-- sweepOnly: only the light along the bar (Glaze, now and then while the tank stays full).
local function fullCue(sweepOnly: boolean?)
	if not sweepOnly then
		Audio.play("shimmer", { volume = 0.35 })
		Audio.play("chime", { pitch = 1.25, volume = 0.3 })
		Kit.pop(energyBar, 0.08, 0.35)
		Kit.pop(show.button, 0.14, 0.4)
	end
	if Kit.still() then
		return -- reduced motion (Glaze): the bar turning gold and the sounds are the cue
	end
	energyFill.ClipsDescendants = true
	local sweep = Kit.frame({ Name = "Sweep", Size = UDim2.fromScale(0.3, 1), Position = UDim2.fromScale(-0.35, 0), BackgroundColor3 = WHITE, ZIndex = energyFill.ZIndex + 2, Parent = energyFill })
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(1, 1) })
	gradient.Parent = sweep
	Kit.tween(sweep, 0.55, { Position = UDim2.fromScale(1.05, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
	task.delay(0.6, function()
		sweep:Destroy()
	end)
end

-- Glaze: charging, the bar's body is a little see-through and its fill a touch lighter; full, both are
-- solid (Andrew, 2026-11-25: building up to something solid). The cloud, the words, the numbers and the
-- outline never change. Only on the change, and smoothly.
local function setEnergyGlass(full: boolean, instant: boolean?)
	local want = full and "solid" or "glass"
	if energyGlass == want or not energyMeter.setGlass then
		return
	end
	energyGlass = want
	local spec = GLAZE.energy
	local time = (instant or Kit.still()) and 0 or spec.solidTime
	if full then
		energyMeter.setGlass(0, 0, time)
	else
		energyMeter.setGlass(spec.glass, spec.fillGlass, time)
	end
end

-- Where the bar's words stand (Glaze): in its middle; or, for a phone design's readout "end", the numbers at its
-- right end beside SHOW OFF while it charges and FULL! in its middle when full (the whole bar is the news then, and
-- HUSS wears its own FULL! beside that end); "dash", always the right end (HUSS ENERGY is written at the left).
-- Off the middle, the words grow out of where they stand when FULL! lands (refreshEnergy's pop).
function mobile.placeEnergyWords(full: boolean)
	if not energyMeter or energyBar:GetAttribute("Look") ~= "glaze" then
		return
	end
	local readout = Hud.energyReadout
	local atEnd = readout == "dash" or (readout == "end" and not full)
	local h = energyBar.Size.Y.Offset
	local tube = h - energyMeter.lip
	local label = energyMeter.label
	label.TextXAlignment = atEnd and Enum.TextXAlignment.Right or Enum.TextXAlignment.Center
	energyLabelPadding.PaddingRight = UDim.new(0, atEnd and math.floor(h * 0.45 + 0.5) or 0)
	if readout == "end" or readout == "dash" then
		label.AnchorPoint = atEnd and Vector2.new(1, 0.5) or Vector2.new(0.5, 0.5)
		label.Position = UDim2.new(atEnd and 1 or 0.5, 0, 0, math.floor(tube / 2))
	else
		label.AnchorPoint = Vector2.zero
		label.Position = UDim2.new()
	end
end

local function refreshEnergy()
	local derived = State.derived()
	if not derived then
		return
	end
	local energy = State.get("energy")
	local ratio = math.clamp(energy / derived.capacity, 0, 1)
	local full = ratio >= 0.999
	local becameFull = full and wasFull == false
	if becameFull and not Hud.cinematic then
		fullCue()
	end
	wasFull = full
	local glaze = energyBar:GetAttribute("Look") == "glaze"
	if glaze then
		mobile.placeEnergyWords(full)
		-- Glaze: FULL! in display type, larger than the numbers; the numbers in the UI face.
		energyMeter.label.Font = full and Theme.fontDisplay or Theme.fontUI
		energyMeter.label.TextSize = full and math.floor(tokens.energyText * 1.2 + 0.5) or tokens.energyText
		Kit.glazeShade(energyFill, Theme.paletteIn(full and "gold" or "cyan", "glaze"))
		setEnergyGlass(full, energyGlass == nil)
		if becameFull and not Kit.still() then
			-- The word lands: in big and settling, as the bar turns solid.
			local wordScale = Kit.scaleOf(energyMeter.label)
			wordScale.Scale = 1.45
			Kit.tween(wordScale, 0.42, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end
	end
	-- A phone design may put the numbers on a tab of their own (Hud.energyReadout "float"): the bar then says nothing.
	local float = glaze and Hud.energyReadout == "float" and mobile.readoutTab ~= nil
	-- What you have first and full size; the capacity after it, smaller and paler.
	local textSize = float and GLAZE.energy.label.text or tokens.energyText
	local small = math.floor(textSize * 0.72 + 0.5)
	local numbers = string.format('%s<font size="%d" color="#D2F4FF"> / %s</font>', Format.number(energy), small, Format.number(derived.capacity))
	if full then
		if not glaze then
			Kit.shade(energyFill, P.gold)
		end
		energyMeter.set(ratio, float and "" or "FULL!")
	else
		if not glaze then
			Kit.shade(energyFill, P.cyan)
		end
		energyMeter.set(ratio, float and "" or numbers)
	end
	if float then
		mobile.readoutTab.Label.Text = full and "FULL!" or numbers
		Kit.setTag(mobile.readoutTab, full and "gold" or "cyan")
		if becameFull then
			Kit.pop(mobile.readoutTab, 0.3, 0.42)
		end
	end
	-- HUSS changes with the tank: its ready state while full, the celebration the moment it fills.
	huss.full(full, becameFull and not Hud.cinematic)
	mobile.refreshAuto(full)
end

local function refreshRank()
	local derived = State.derived()
	if not derived then
		return
	end
	if titleName and titleName.Parent then
		-- Glaze: the title plate. Titles come from all-time HUSS Power (Formulas.rankIndex); while a payout
		-- is held back (Hud.holdPower) the plate waits with the counter, so a show-off's title lands with it.
		if powerHold then
			return
		end
		local total = State.get("totalPower") or 0
		local index = Formulas.rankIndex(total)
		local rank = Config.Ranks[index]
		local nextRank = Config.Ranks[index + 1]
		local progress = nextRank and math.clamp((total - rank.need) / (nextRank.need - rank.need), 0, 1) or 1
		setTitlePlate(index, progress)
		local goal = UDim2.fromScale(math.max(progress, progress > 0 and 0.05 or 0), 1)
		if titleFillTween then
			titleFillTween:Cancel()
			titleFillTween = nil
		end
		if shownTitle == index and not Kit.still() then
			titleFillTween = Kit.tween(titleFill, 0.35, { Size = goal })
		else
			titleFill.Size = goal
		end
		titleFill.Visible = progress > 0
		shownTitle = index
		return
	end
	local index = derived.rankIndex
	local rank = Config.Ranks[index]
	local nextRank = Config.Ranks[index + 1]
	rankLabel.Text = string.upper(rank.name)
	rankLabel.TextColor3 = rank.color
	local progress = 1
	if nextRank then
		progress = math.clamp((State.get("totalPower") - rank.need) / (nextRank.need - rank.need), 0, 1)
	end
	rankMeter.set(progress)
	rankMeter.frame.Visible = nextRank ~= nil
end

-- SHOW OFF's state, from the game's own rules: where you stand (Venues.at), whether the stage is
-- yours (Venues.unlocked) and whether you have the energy (the server's derived.showMin).
local function refreshShowButton()
	local derived = State.derived()
	if not derived or Hud.cinematic or Hud.suppressShowButton then
		show.set("hidden", 0)
		return
	end
	local venue = Hud.venue
	local energy = State.get("energy")
	local need = derived.showMin
	local level = need > 0 and math.clamp(energy / need, 0, 1) or 1
	local enough = energy >= need
	if venue and not Venues.unlocked(venue, State.data) then
		show.set("closed", 0, "GUEST LIST", "red")
	elseif not venue then
		-- (Hud.quietAwayTab: the tutorial's chip says where to go, so the tab says nothing then.)
		show.set("away", level, not (enough and Hud.quietAwayTab) and (enough and "GO TO A STAGE" or string.format("%d%%", math.floor(level * 100))) or nil, enough and "pink" or "navy")
	elseif enough then
		local preview = Formulas.previewShow(derived, energy, venue)
		local previous = show.state
		show.set("ready", 1, "+" .. Format.number(preview.payout), preview.full and "gold" or "green")
		if previous == "charging" then
			Audio.play("ding", { pitch = 1.35, volume = 0.45 })
		end
	else
		show.set("charging", level, string.format("%d%%", math.floor(level * 100)), "navy")
	end
end

-- Pressing SHOW OFF on a stage you are not allowed on yet.
function Hud.lockedNudge(venue)
	local clock = os.clock()
	if clock - lastNudge < 1.2 then
		return
	end
	lastNudge = clock
	local counter = Venues.requirementCounter(venue, State.data)
	Hud.toast(string.format("%s is guest list only. %s%s.", venue.name, Venues.requirementText(venue), counter and (" (" .. counter .. ")") or ""), "warn")
	Kit.pop(show.button, 0.06, 0.2)
	Audio.play("ding", { pitch = 0.6, volume = 0.6 })
end

local function refreshChips()
	local derived = State.derived()
	if not derived then
		return
	end
	local now = os.time()
	local boosts = State.get("boosts") or {}
	local energyLeft = (boosts.energy or 0) - now
	local powerLeft = (boosts.power or 0) - now
	setChip("energy", energyLeft > 0 and "x2 ENERGY" or nil, "x2", energyLeft > 0 and Format.duration(energyLeft) or nil, true)
	setChip("power", powerLeft > 0 and "x2 POWER" or nil, "x2", powerLeft > 0 and Format.duration(powerLeft) or nil, true)
	local server = State.get("server") or {}
	local serverNow = workspace:GetServerTimeNow()
	local hypeLeft = (server.hypeUntil or 0) - serverNow
	-- Locked-in venues boost the whole server: show the one that counts (or the whole town).
	local eventText, eventValue, eventLeft
	if server.wholeTown and (server.townUntil or 0) > serverNow then
		eventValue = "x" .. tostring(Config.WHOLE_TOWN_MULT)
		eventText, eventLeft = "TOWN " .. eventValue, server.townUntil - serverNow
	else
		local bestVenue
		for id, untilTime in server.events or {} do
			local venue = Venues.get(id)
			local left = untilTime - serverNow
			if venue and left > 0 and (not bestVenue or venue.eventMult > bestVenue.eventMult) then
				bestVenue, eventLeft = venue, left
			end
		end
		if bestVenue then
			eventValue = "x" .. tostring(bestVenue.eventMult)
			eventText = string.format("%s %s", string.upper(bestVenue.name), eventValue)
		end
	end
	setChip("town", eventText, eventValue, eventText and Format.duration(eventLeft) or nil, true)
	setChip("hype", hypeLeft > 0 and ("HYPE x" .. Config.SERVER_HYPE_MULT) or nil, "x" .. tostring(Config.SERVER_HYPE_MULT), hypeLeft > 0 and Format.duration(hypeLeft) or nil, true)
	local rebirths = State.get("rebirths") or 0
	local rebirthValue = "x" .. Format.number(Formulas.rebirthMult(rebirths))
	setChip("rebirth", rebirths > 0 and rebirthValue or nil, rebirthValue, rebirths > 0 and "LOCK IN" or nil, false)
	-- Tertiary: a quiet tag in a corner, not a chip among the boosts.
	local volatile = State.get("volatile")
	local tag = groups.tag:FindFirstChild("TestSession")
	if volatile and not tag then
		tag = Kit.pill({ Name = "TestSession", Text = "TEST SESSION · NOT SAVED", Color = "grey", TextSize = T.tag, Height = 20, Parent = groups.tag })
		tag.Label.Font = Theme.fontBodyHeavy
	elseif not volatile and tag then
		tag:Destroy()
	end
	-- The UI lab can switch the layout or try other sizes; while it has, the screen says so, so a
	-- candidate is never taken for what players get.
	local lab = nil
	if Hud.arrangement ~= Layout.DEFAULT then
		lab = "LAB LAYOUT · " .. string.upper(string.gsub(Layout.ARRANGEMENTS[Hud.arrangement].label, "%s+", " "))
	end
	if Hud.sizeOverrides or Hud.gapOverrides then
		lab = (lab and (lab .. " · ") or "") .. "LAB SIZES"
	end
	if Hud.phoneDesign and Hud.phoneDesign ~= Layout.PHONE_DEFAULT and Layout.phone then
		lab = (lab and (lab .. " · ") or "") .. "LAB PHONE · " .. string.upper(Layout.PHONE_DESIGNS[Hud.phoneDesign].label)
	end
	if Hud.powerPlace and Hud.powerPlace ~= Layout.POWER_DEFAULT and Hud.class ~= "phone" and Theme.look == "glaze" then
		lab = (lab and (lab .. " · ") or "") .. "LAB POWER · " .. string.upper(Layout.POWER_PLACES[Hud.powerPlace].label)
	end
	if Layout.glazeMenu and Layout.glazeMenu ~= Layout.GLAZE_MENU_DEFAULT and Theme.look == "glaze" then
		lab = (lab and (lab .. " · ") or "") .. "LAB MENU · " .. string.upper(Layout.GLAZE_MENUS[Layout.glazeMenu].label)
	end
	if Hud.labNote then
		lab = (lab and (lab .. " · ") or "") .. Hud.labNote -- (the UI lab's stand-in sale: `sale test on`)
	end
	if Hud.labTagHidden then
		lab = nil -- a UI lab capture that labels its pictures itself
	end
	local labTag = groups.tag:FindFirstChild("LabLayout")
	if lab and not labTag then
		labTag = Kit.pill({ Name = "LabLayout", Text = lab, Color = "orange", TextSize = T.tag, Height = 20, Parent = groups.tag })
		labTag.Label.Font = Theme.fontBodyHeavy
	elseif labTag and not lab then
		labTag:Destroy()
	elseif labTag then
		labTag.Label.Text = lab
	end
end

-- Arrangement ----------------------------------------------------------------------------------------
-- Puts each group in its region for the current arrangement and device class, in its form.

local function clearMenu()
	for _, button in menuButtons do
		-- The lab's `click` should not reach a button that is gone (CODES, in the Glaze look).
		Kit.registry[button.Name] = nil
		button:Destroy()
	end
	table.clear(menuButtons)
	table.clear(menuDots)
	table.clear(menuNotes)
	table.clear(progButtons)
	for _, frame in navGroupFrames do
		frame:Destroy()
	end
	table.clear(navGroupFrames)
	if navGrid then
		navGrid:Destroy()
		navGrid = nil
	end
end

-- The menu buttons, built for the arrangement's menu, its forms and the sizes in use. They are
-- built again only when one of those changes (a device or an arrangement switch, a button added).
local function buildMenu(navForm: string?, progForm: string?)
	local spec = Layout.menu(Hud.arrangement, Theme.look)
	local key = table.concat({
		Theme.look,
		tostring(Icons.hasGlaze()), -- the Glaze icons arriving (the Studio preview) build it again
		tostring(Layout.glazeMenu), -- the UI lab's choice of Glaze menu
		tostring(tokens.wideAlone),
		Hud.arrangement,
		Hud.class,
		tostring(navForm),
		tostring(progForm),
		tostring(tokens.navCell),
		tostring(tokens.navIcon),
		tostring(tokens.navText),
		tostring(tokens.navGap),
		tostring(tokens.tile),
		tostring(tokens.tileIcon),
		tostring(tokens.tileText),
		tostring(tokens.square),
		tostring(tokens.squareIcon),
		tostring(tokens.squareText),
		tostring(tokens.progGap),
		table.concat(extraMenu, ","),
	}, "|")
	if key == menuKey then
		return
	end
	menuKey = key
	clearMenu()
	Hud.navForm = navForm
	Hud.progForm = progForm
	-- Secondary navigation: in its groups for a column or a row, in one grid otherwise. Buttons
	-- added at run time join the last group.
	local lists = {}
	for index, names in spec.nav do
		lists[index] = table.clone(names)
	end
	for _, name in extraMenu do
		table.insert(lists[#lists], name)
	end
	local order = 0
	if spec.rows and spec.rows[navForm] then
		-- Glaze: rows with a wide REWARDS, so each button is placed by hand (Layout.cellGrid).
		local rows = {}
		for index, names in spec.rows[navForm] do
			rows[index] = {}
			for _, name in names do
				order += 1
				local span = spec.wide[name] or 1
				local button = span > 1 and rewardsButton(name, order, tokens.navCell) or navButton(name, order)
				table.insert(rows[index], { button, span })
			end
		end
		for _, name in extraMenu do
			order += 1
			table.insert(rows[#rows], { navButton(name, order), 1 })
		end
		local columns = navForm == "grid2" and 2 or 3
		if navForm == "row" then
			columns = 0
			for _, item in rows[1] or {} do
				columns += item[2]
			end
		end
		navGrid = Layout.cellGrid("NavGrid", tokens.navCell, columns, tokens.navGap, rows)
		-- A one-cell button in the last row may wear a tab hanging under it (mobile.attachNote): the grid always
		-- counts that room, shown or not, so nothing under it moves when the tab appears.
		local lastRow = spec.rows[navForm][#spec.rows[navForm]]
		for _, name in lastRow do
			if (spec.wide[name] or 1) == 1 and MENU[name].note then
				navGrid.Size += UDim2.fromOffset(0, mobile.noteHang(tokens.navCell) + G.outlineSmall)
				break
			end
		end
		navGrid.Parent = groups.nav
	elseif navForm == "grid2" or navForm == "grid3" then
		navGrid = Layout.grid("NavGrid", tokens.navCell, navForm == "grid2" and 2 or 3, tokens.navGap)
		navGrid.Parent = groups.nav
		for _, names in lists do
			for _, name in names do
				order += 1
				navButton(name, order).Parent = navGrid
			end
		end
	else
		local direction = navForm == "column" and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal
		groups.nav.List.FillDirection = direction
		for index, names in lists do
			local frame = Layout.group("NavGroup" .. index, direction, S.s)
			frame.LayoutOrder = index
			frame.Parent = groups.nav
			navGroupFrames[index] = frame
			for _, name in names do
				order += 1
				navButton(name, order).Parent = frame
			end
		end
	end
	-- Core progression, when the arrangement keeps it apart: a stack or a column at the edge, or
	-- a row standing on the actions.
	if spec.prog and progForm then
		local list = groups.prog.List
		list.FillDirection = progForm == "row" and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
		list.HorizontalAlignment = progForm == "column" and Enum.HorizontalAlignment.Center or Enum.HorizontalAlignment.Right
		list.Padding = UDim.new(0, tokens.progGap)
		local index = 0
		for _, names in spec.prog do
			for _, name in names do
				index += 1
				progButton(name, index, progForm).Parent = groups.prog
			end
		end
	end
end

-- The jump button's room, in design pixels from the actions' corner (touch screens only): how
-- wide and how tall a block it takes out of that corner.
local function jumpRoom(size: Vector2, insets, margin: number): (number, number)
	local left, top = Layout.jumpRect(size)
	-- Distances from the region's bottom-right corner (inside the safe area and the margin).
	local edgeRight = insets[3] + margin * scale
	local edgeBottom = insets[4] + margin * scale
	local width = math.max(0, (size.X - left) - edgeRight) / scale
	local height = math.max(0, (size.Y - top) - edgeBottom) / scale
	return width, height
end

local function arrangeActions(form: string?, screenSize: Vector2, insets)
	local actions = groups.actions
	huss.touch = Hud.touchLayout -- its full size is a little smaller beside a touch screen's SHOW OFF
	huss.resize(tokens.huss)
	show.resize(tokens.show)
	local list = actions.List
	actionRows.bottom.Parent = nil
	actionRows.inset.Parent = nil
	if form == "thumb" then
		-- Touch: the same pair as on a desktop, beside Roblox's jump button. HUSS next to the
		-- jump, SHOW OFF to its left: the right thumb's three buttons in one row.
		local width, height = jumpRoom(screenSize, insets, tokens.margin)
		list.FillDirection = Enum.FillDirection.Vertical
		list.HorizontalAlignment = Enum.HorizontalAlignment.Right
		list.Padding = UDim.new(0, S.m)
		actionRows.jump.Size = UDim2.fromOffset(width, height)
		actionRows.bottom.List.Padding = UDim.new(0, tokens.pair)
		actionRows.pair.List.Padding = UDim.new(0, tokens.pair)
		show.button.LayoutOrder = 1
		show.button.Parent = actionRows.pair
		huss.holder.LayoutOrder = 2
		huss.holder.Parent = actionRows.pair
		actionRows.bottom.Parent = actions
		return
	end
	if form == "inset" then
		-- Two columns: [what you buy, standing on SHOW OFF] [HUSS], on one baseline.
		list.FillDirection = Enum.FillDirection.Horizontal
		list.VerticalAlignment = Enum.VerticalAlignment.Bottom
		list.Padding = UDim.new(0, tokens.pair)
		actionRows.inset.Parent = actions
		show.button.LayoutOrder = 2
		show.button.Parent = actionRows.inset
		huss.holder.LayoutOrder = 2
		huss.holder.Parent = actions
		return
	end
	show.button.Parent = actions
	huss.holder.Parent = actions
	show.button.LayoutOrder = 1
	huss.holder.LayoutOrder = 2
	if form == "stack" then
		list.FillDirection = Enum.FillDirection.Vertical
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.Padding = UDim.new(0, S.l)
	else
		-- Side by side, SHOW OFF centred on HUSS, a little room between them.
		list.FillDirection = Enum.FillDirection.Horizontal
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.Padding = UDim.new(0, tokens.pair)
	end
end

-- The training tray is as wide as the energy bar under it, so the two read as one piece with the
-- same ends (wider only where the bar is too short to leave the meter `meter` wide): the zone's pill
-- and the multiplier keep their size, the meter takes the rest. The pill's width is its name's, so
-- this runs again whenever it changes.
local TRAY_PADDING = 6 + 12 -- the tray's own left and right padding
fitTray = function()
	if not trainPill or not uiScale then
		return
	end
	local width = energyBar.Size.X.Offset
	local meterHeight = tokens.trayHeight - 6
	if tokens.train == "stacked" then
		local inner = math.max(tokens.meter, width - TRAY_PADDING)
		trainHead.Size = UDim2.fromOffset(inner, tokens.trayHeight + 2)
		focusMeter.resize(Vector2.new(inner, meterHeight))
		return
	end
	local pill = trainPill.AbsoluteSize.X / uiScale.Scale
	if pill < 1 then
		return -- not laid out yet: its size change brings us back
	end
	local rest = width - TRAY_PADDING - pill - focusLabel.Size.X.Offset - 2 * S.s
	focusMeter.resize(Vector2.new(math.max(tokens.meter, math.floor(rest)), meterHeight))
end

local function arrangeEnergy(form: string?)
	local size = tokens.energy
	if form == "dock" then
		-- As wide as the two buttons under it.
		size = Vector2.new(tokens.huss + tokens.show + tokens.pair, size.Y)
		groups.energy.List.HorizontalAlignment = Enum.HorizontalAlignment.Right
	else
		groups.energy.List.HorizontalAlignment = Enum.HorizontalAlignment.Center
	end
	-- The bar, and what rides on it in proportion to its thickness: the energy icon breaking out of
	-- its left end, the numbers clear of the icon, the caption tab on its top edge.
	energyMeter.resize(size)
	local h = size.Y
	local glazeBar = energyBar:GetAttribute("Look") == "glaze"
	if glazeBar then
		-- Glaze: the cloud bigger than the bar and out of its left end, centred on the tube (the bar less
		-- its lip); HUSS ENERGY on its tab standing on the top edge just right of the cloud.
		local spec = GLAZE.energy
		local k = h / 44
		local drawn = math.min(spec.iconMax, math.floor(h * spec.icon + 0.5))
		local iconSize = Kit.iconSize(drawn, "glaze")
		local iconX = -math.floor(6 * k + 0.5)
		energyMeter.icon.Size = UDim2.fromOffset(iconSize, iconSize)
		energyMeter.icon.Position = UDim2.fromOffset(iconX, math.floor((h - energyMeter.lip) / 2 + 0.5))
		Kit.resizeTag(energyCaption, spec.label.height, spec.label.text)
		energyCaption.Position = UDim2.new(0, iconX + math.floor(drawn * 0.42 + 0.5), 0, spec.label.overlap)
		-- Where the words are (a phone design's readout): the numbers in the bar beside the tab, on a tab of their own
		-- on the right end, or the bar saying both (HUSS ENERGY after the cloud, the numbers at the right end).
		local readout = Hud.energyReadout
		energyCaption.Visible = readout ~= "dash"
		mobile.readoutTab.Visible = readout == "float"
		mobile.dashName.Visible = readout == "dash"
		mobile.placeEnergyWords(wasFull == true)
		if readout == "float" then
			Kit.resizeTag(mobile.readoutTab, spec.label.height, spec.label.text)
			mobile.readoutTab.Position = UDim2.new(1, -math.floor(h * 0.35 + 0.5), 0, spec.label.overlap)
		elseif readout == "dash" then
			mobile.dashName.TextSize = math.floor(tokens.energyText * 0.8 + 0.5)
			mobile.dashName.Position = UDim2.fromOffset(math.floor(h * 0.85 + 0.5), 0)
			mobile.dashName.Size = UDim2.new(0.5, 0, 0, h - energyMeter.lip)
		end
	else
		local icon = math.floor(h * 2.15 + 0.5)
		energyMeter.icon.Size = UDim2.fromOffset(icon, icon)
		energyMeter.icon.Position = UDim2.new(0, math.floor(h * 0.12 + 0.5), 0.5, -math.floor(h * 0.12 + 0.5))
		Kit.resizePill(energyCaption, math.max(18, math.floor(h * 0.52 + 0.5)), math.max(T.tag, math.floor(h * 0.33 + 0.5)))
		energyCaption.Position = UDim2.new(0, math.floor(h * 1.375 + 0.5), 0, -1)
	end
	energyMeter.label.TextSize = tokens.energyText
	energyLabelPadding.PaddingLeft = UDim.new(0, math.floor(h * (glazeBar and 0.8 or 0.95) + 0.5))
	-- The group's gap: the tray stands clear of the caption tab (in Glaze, of the tab standing on the bar).
	local standing = (glazeBar and Hud.energyReadout ~= "dash") and (GLAZE.energy.label.height - GLAZE.energy.label.overlap + S.m) or 0
	groups.energy.List.Padding = UDim.new(0, math.max(S.l, math.floor(h * 0.45 + 0.5), standing))
	-- The training tray: one line (zone, meter, multiplier), or on a narrow screen two (the zone and
	-- the multiplier over the meter), in the tray's sizes.
	local row = trainRow.Parent
	Kit.resizePill(trainPill, tokens.trayHeight, tokens.trayText)
	local multText = math.floor(tokens.trayHeight * 0.75 + 0.5)
	focusLabel.Size = UDim2.fromOffset(math.floor(multText * 2.9 + 0.5), tokens.trayHeight + 2)
	focusLabel:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = multText
	focusMeter.label:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = math.max(T.caption, tokens.trayText - 2)
	if tokens.train == "stacked" then
		trainRow.FillDirection = Enum.FillDirection.Vertical
		trainRow.Padding = UDim.new(0, S.xs)
		trainHead.Parent = row
		trainPill.Parent = trainHead
		focusLabel.Parent = trainHead
		focusLabel.LayoutOrder = 2
	else
		trainRow.FillDirection = Enum.FillDirection.Horizontal
		trainRow.Padding = UDim.new(0, S.s)
		trainPill.Parent = row
		focusLabel.Parent = row
		focusLabel.LayoutOrder = 3
		trainHead.Parent = nil
	end
	fitTray()
end

-- Chips in a column, badges in a row (one row holds every boost there is), or badges in a column.
local function arrangeBoosts(form: string?, region: string?)
	form = form or "chips"
	boostShape = form
	local frame = groups.boosts
	local list = frame.List
	local right = region == nil or string.find(region, "Right") ~= nil
	local centre = region ~= nil and string.find(region, "Center") ~= nil
	list.HorizontalAlignment = right and Enum.HorizontalAlignment.Right or (centre and Enum.HorizontalAlignment.Center or Enum.HorizontalAlignment.Left)
	local key = form .. ":" .. math.floor(tokens.badge * badgeScale) .. ":" .. Theme.look
	if key ~= boostKey then
		boostKey = key
		boostForm = form == "chips" and "chips" or "badges"
		for _, chip in chips do
			chip:Destroy()
		end
		table.clear(chips)
	end
	local padding = frame:FindFirstChildOfClass("UIPadding")
	if form == "badges" then
		list.FillDirection = Enum.FillDirection.Horizontal
		list.VerticalAlignment = Enum.VerticalAlignment.Top
		list.Padding = UDim.new(0, S.xs)
		padding.PaddingTop = UDim.new(0, 10) -- the value tabs stand out of the top edge
	elseif form == "badgecolumn" then
		list.FillDirection = Enum.FillDirection.Vertical
		list.Padding = UDim.new(0, S.l)
		padding.PaddingTop = UDim.new(0, 10)
	else
		list.FillDirection = Enum.FillDirection.Vertical
		list.Padding = UDim.new(0, S.xs)
		padding.PaddingTop = UDim.new(0, 0)
	end
end

-- The right edge, read top to bottom: the goal and the boosts under it, then what stands at the
-- bottom right. They are separate regions, so nothing in the layout itself stops the top one
-- growing into the bottom one. Once the layout has settled this measures the room between them
-- and gives the boosts the first of Layout.BOOST_FIT that leaves Layout.CLEARANCE free. What it
-- measures (the goal, the bottom right) does not depend on the boosts' form, so it settles.
local function fitBoosts()
	local top, bottom = regions.TopRight, regions.BottomRight
	local boosts, goal = groups.boosts, groups.goal
	local count = 0
	for _ in chips do
		count += 1
	end
	-- A phone design may try its own fits (B Rail V2: beside the goal card first, in the top bar band).
	local design = Layout.phoneDesign(Hud.class)
	local steps = design and design.boostFit or Layout.BOOST_FIT
	if design and design.boostFit and (goal.Visible and 1 or 0) ~= mobile.railCount and mobile.statusForm == "titlebar" then
		-- The title bar takes the band's room up to the goal card, which comes and goes: sized again (Hud.rescale).
		if Hud.refreshInputHints then
			task.defer(Hud.refreshInputHints)
		end
		return
	end
	local choice = steps[1]
	local fitted = boosts.Parent == top and (boostShape == "badges" or boostShape == "badgecolumn")
	if fitted and count > 0 then
		local k = uiScale.Scale -- screen pixels per design pixel
		local gap = top.UIListLayout.Padding.Offset
		local goalShown = goal.Visible and goal.Parent == top
		local goalBottom = goalShown and (goal.AbsolutePosition.Y + goal.AbsoluteSize.Y) / k + gap
			or top.AbsolutePosition.Y / k + top.UIPadding.PaddingTop.Offset
		-- What the boosts must clear: the whole bottom right under a row (the progression stack is
		-- under it), or HUSS under a column at the edge (Inset: the stack is beside the column).
		local below = boostShape == "badgecolumn" and huss.holder or bottom
		local floor = below.AbsoluteSize.Y > 1 and below.AbsolutePosition.Y / k or math.huge
		-- Glaze: a progression tile's bubble stands out of the stack's top, and each badge's timer
		-- hangs under it; the room counts both.
		local glaze = Theme.look == "glaze"
		local hang = glaze and BADGE_HANG or 0
		local counterOnTop = mobile.counter ~= nil and groups.power.Parent == bottom
		if glaze and below == bottom and groups.prog.Parent == bottom and not counterOnTop then
			floor -= dotOverhang()
		elseif counterOnTop then
			-- The counter on its own tops the bottom right: its bolt stands out of its top.
			local spec = mobile.counterSpec()
			floor -= math.max(0, Kit.iconSize(spec.icon, "glaze") / 2 - spec.iconCentre.Y)
		end
		local room = floor - goalBottom - Layout.CLEARANCE
		local status = groups.status
		local besideStatus = status.Parent == regions.TopCenter or status.Parent == regions.TopBar
		local statusRight = besideStatus and (status.AbsolutePosition.X + status.AbsoluteSize.X) / k or -math.huge
		local right = (top.AbsolutePosition.X + top.AbsoluteSize.X) / k
		local function fits(step)
			local size = math.floor(tokens.badge * step.badge)
			if step.beside then
				-- Beside the goal: no taller than it, and clear of the status in the top centre.
				if not goalShown or boostShape ~= "badges" then
					return false
				end
				local width = count * size + (count - 1) * S.xs
				local goalHeight = goal.AbsoluteSize.Y / k
				return right - goal.AbsoluteSize.X / k - gap - width - Layout.CLEARANCE >= statusRight and size + 10 + hang - goalHeight <= room + gap
			end
			local height = boostShape == "badgecolumn" and (10 + count * (size + hang) + (count - 1) * S.l) or (10 + size + hang)
			return height <= room
		end
		choice = nil
		for _, step in steps do
			if fits(step) then
				choice = step
				break
			end
		end
		-- Nothing fits (a screen far shorter than any we design for): the smallest badges, beside the goal where a
		-- design tries that first (the right edge under it is spoken for), else under it.
		if not choice then
			for _, step in steps do
				if (step.beside == true) == (goalShown and steps[1].beside == true) and (not choice or step.badge < choice.badge) then
					choice = step
				end
			end
			choice = choice or steps[2] or steps[1]
		end
	end
	local beside = choice.beside == true
	local list = top.UIListLayout
	list.FillDirection = beside and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
	if beside then
		boosts.LayoutOrder = -1
	else
		local _, order = Layout.placement(Hud.arrangement, Hud.class, "boosts")
		boosts.LayoutOrder = order
	end
	if choice.badge ~= badgeScale or beside ~= boostBeside then
		badgeScale, boostBeside = choice.badge, beside
		-- Badges are built at their size: build them again.
		local region = Layout.placement(Hud.arrangement, Hud.class, "boosts")
		arrangeBoosts(boostShape, region)
		refreshChips()
	end
end

local fitQueued = false
queueFit = function()
	if fitQueued or not regions.TopRight then
		return
	end
	fitQueued = true
	task.spawn(function()
		-- After the layout has run on what changed.
		RunService.RenderStepped:Wait()
		RunService.RenderStepped:Wait()
		fitQueued = false
		fitBoosts()
	end)
end

-- For the UI lab: gaps to try in a region instead of the arrangement's ({ BottomRight = 40 }), or nil.
Hud.gapOverrides = nil

local function arrange(screenSize: Vector2, insets)
	local name = Hud.arrangement
	local class = Hud.class
	for regionName, region in regions do
		local gap = Hud.gapOverrides and Hud.gapOverrides[regionName] or Layout.gap(name, regionName, class)
		region.UIListLayout.Padding = UDim.new(0, gap)
	end
	-- Padding on its right moves a centred region's contents left by half of it (see rescale).
	regions.BottomCenter.UIPadding.PaddingRight = UDim.new(0, 2 * bottomShift)
	-- The menu first: its buttons are built for the forms the arrangement asks for.
	local _, _, navForm = Layout.placement(name, class, "nav")
	local progRegion, _, progForm = Layout.placement(name, class, "prog")
	buildMenu(navForm, progRegion and progForm or nil)
	for _, groupName in Layout.GROUPS do
		local frame = groups[groupName]
		local region, order, form = Layout.placement(name, class, groupName)
		frame.LayoutOrder = order
		local parent = parking
		if region and string.sub(region, 1, 1) == "@" then
			-- Inside another group (a slot it keeps for this, or the group itself).
			local host = string.sub(region, 2)
			parent = slots[host] or groups[host] or parking
		elseif region then
			parent = regions[region]
		end
		frame.Parent = parent
		if groupName == "status" then
			frame.List.FillDirection = form == "bar" and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
			frame.List.VerticalAlignment = form == "bar" and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Top
			-- Glaze: the module in the form this place asks for (a phone design's), built again when that changes.
			if Theme.look == "glaze" then
				local want = (form and GLAZE.forms[form]) and form or "stack"
				local width = (want == "rail" or want == "titlebar") and Hud.railWidth or nil
				if mobile.statusKeyFor(want, width) ~= mobile.statusKey then
					buildStatusContents(want, width)
					powerLabel.Text = Format.number(math.floor(displayedPower))
					refreshRank()
				end
			end
		elseif groupName == "power" then
			-- The counter on its own (a phone design places it; its module is then the title alone): above UPGRADES,
			-- its bottom clear of the bubble standing out of UPGRADES' top by the region's gap and a little more.
			if region and Theme.look == "glaze" then
				mobile.buildCounter()
				-- Under the counter: the bubble on UPGRADES (it stands out of the button's top by about dotOverhang
				-- less 4), the HUSS POWER tab hanging a little under the counter, and a clear gap; the region's gap
				-- is part of it.
				local under = (dotOverhang() - 4) + 10 - Layout.gap(name, region, class)
				frame.Size = UDim2.fromOffset(0, mobile.counterSpec().height + math.max(0, under))
			else
				mobile.dropCounter()
			end
		elseif groupName == "actions" then
			arrangeActions(form, screenSize, insets)
		elseif groupName == "energy" then
			arrangeEnergy(form)
		elseif groupName == "boosts" then
			arrangeBoosts(form, region)
		end
	end
	refreshChips()
	queueFit()
end

-- Key caps on the action buttons, for the input in use.
local function refreshKeys()
	local last = UserInputService:GetLastInputType()
	local gamepad = Hud.class == "console" or string.find(last.Name, "Gamepad") ~= nil
	if Hud.touchLayout and not gamepad then
		huss.setKey(nil)
		show.setKey(nil)
	elseif gamepad then
		huss.setKey("RT")
		show.setKey("Y")
	else
		huss.setKey("F")
		show.setKey("E")
	end
end

function Hud.setArrangement(name: string)
	if Layout.ARRANGEMENTS[name] then
		Hud.arrangement = name
		if Hud.refreshInputHints then
			Hud.refreshInputHints()
		end
	end
	return Hud.arrangement
end

-- For the UI lab: sizes to try instead of the arrangement's (huss, show, pair, tile, ...), or nil.
Hud.sizeOverrides = nil
function Hud.setSizes(overrides)
	Hud.sizeOverrides = overrides
	if Hud.refreshInputHints then
		Hud.refreshInputHints()
	end
	return tokens
end

-- For the UI lab: the phone design to use on a phone (Layout.PHONE_DESIGNS), or nil for the default.
function Hud.setPhoneDesign(name: string?): boolean
	if name ~= nil and not Layout.PHONE_DESIGNS[name] then
		return false
	end
	Hud.phoneDesign = name
	if Hud.refreshInputHints then
		Hud.refreshInputHints()
	end
	refreshChips()
	return true
end

-- For the UI lab: the LAB tag written again (after Hud.labNote changes).
function Hud.refreshTags()
	refreshChips()
end

-- For the UI lab: where the HUSS Power counter stands off a phone (Layout.POWER_PLACES), or nil for the default.
Hud.powerPlace = nil
function Hud.setPowerPlace(name: string?): boolean
	if name ~= nil and not Layout.POWER_PLACES[name] then
		return false
	end
	Hud.powerPlace = name
	if Hud.refreshInputHints then
		Hud.refreshInputHints()
	end
	refreshChips()
	return true
end

-- For the UI lab: which Glaze menu the HUD shows (Layout.GLAZE_MENUS), or nil for the default.
function Hud.setGlazeMenu(name: string?): boolean
	if name ~= nil and not Layout.GLAZE_MENUS[name] then
		return false
	end
	Layout.glazeMenu = name
	if Hud.refreshInputHints then
		Hud.refreshInputHints()
	end
	refreshChips()
	return true
end

-- For the UI lab: the regions, the groups, the device class and the sizes in use.
function Hud.layoutInfo()
	return { regions = regions, groups = groups, class = Hud.class, arrangement = Hud.arrangement, scale = scale, tokens = tokens, phone = Layout.phone, power = Layout.power, menu = Layout.glazeMenu or Layout.GLAZE_MENU_DEFAULT, readout = Hud.energyReadout, railWidth = Hud.railWidth, statusForm = mobile.statusForm }
end

-- A new menu button (a new panel): it joins the end of the secondary menu, which makes room.
-- entry: name, icon, label, and the panel (and tab) it opens if that is not its name.
function Hud.addMenuButton(entry)
	MENU[entry.name] = { icon = entry.icon, label = entry.label, panel = entry.panel, tab = entry.tab, dot = entry.dot }
	if not table.find(extraMenu, entry.name) then
		table.insert(extraMenu, entry.name)
	end
	if Hud.refreshInputHints then
		Hud.refreshInputHints()
	end
	return menuButtons[entry.name]
end

function Hud.removeMenuButton(name: string)
	local index = table.find(extraMenu, name)
	if not index then
		return
	end
	table.remove(extraMenu, index)
	if Hud.refreshInputHints then
		Hud.refreshInputHints()
	end
	MENU[name] = nil
end


function Hud.init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	gui = Kit.make("ScreenGui", {
		Name = "HussHud",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 5,
	})
	root = Kit.frame({ Name = "Root", Size = UDim2.fromScale(1, 1), Parent = gui })
	uiScale = Instance.new("UIScale")
	uiScale.Name = "UIScale"
	uiScale.Parent = root
	buildVignette()
	-- The HUD's controls stay inside the device's safe area (notches, rounded corners), less a
	-- margin; popups, banners and the letterbox use the whole screen.
	hudLayer = Kit.frame({ Name = "Hud", Size = UDim2.fromScale(1, 1), Parent = root })
	hudPadding = Instance.new("UIPadding")
	hudPadding.Parent = hudLayer
	regions = Layout.regions(hudLayer)
	-- Groups an arrangement leaves out wait here, unseen.
	parking = Kit.frame({ Name = "Unplaced", Visible = false, Parent = hudLayer })
	popLayer = Kit.frame({ Name = "Pops", Size = UDim2.fromScale(1, 1), ZIndex = 8, Parent = root })
	overlayLayer = Kit.frame({ Name = "Overlay", Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = root })
	-- In the Glaze look a banner is drawn over an open window, not behind it (UI Overhaul 2.0: every
	-- window is now Glaze or Foil; the lead's choice of the two the brief allowed is in the Decision Log).
	aboveLayer = Kit.frame({ Name = "AboveWindows", Size = UDim2.fromScale(1, 1), ZIndex = 40, Parent = root })
	aboveToasts = Kit.frame({ Name = "Toasts", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, Parent = aboveLayer })
	Kit.list(aboveToasts, Enum.FillDirection.Vertical, S.xs, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top)

	-- With a gamepad the selected button wears a gold outline that follows its shape.
	selectionRect = Kit.make("Frame", { Name = "Selection", BackgroundTransparency = 1, Size = UDim2.new(1, 10, 1, 10), Position = UDim2.fromOffset(-5, -5) })
	Kit.make("UICorner", { CornerRadius = UDim.new(0, 20), Parent = selectionRect })
	Kit.make("UIStroke", { Color = Theme.palette.gold[1], Thickness = 4, Parent = selectionRect })
	selectionRound = selectionRect:Clone()
	selectionRound:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)

	buildStatus()
	buildStatusContents()
	buildGoal()
	buildBoosts()
	buildEnergy()
	buildEnergyBar()
	buildNav()
	buildActions()
	buildHint()
	buildOverlay()
	buildCheer()
	gui.Parent = playerGui

	-- Measures the device's safe area: a ScreenGui that keeps to it, set beside ours.
	safeProbe = Instance.new("ScreenGui")
	safeProbe.Name = "HussSafeProbe"
	safeProbe.ResetOnSpawn = false
	safeProbe.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	safeProbe.Parent = playerGui

	-- A gamepad's selection on a HUD button survives the button being built again (a new look, device,
	-- layout or sizes): the new button of the same name is selected.
	local function selectedName(): string?
		local selected = GuiService.SelectedObject
		return selected and selected:IsDescendantOf(gui) and selected.Name or nil
	end
	local function reselect(name: string?)
		-- Glaze only: the classic look keeps its behaviour from before the overhaul, exactly.
		if Theme.look ~= "glaze" or not name or (GuiService.SelectedObject and GuiService.SelectedObject.Parent) then
			return
		end
		for _, item in gui:GetDescendants() do
			if item.Name == name and item:IsA("GuiButton") and item.Visible then
				GuiService.SelectedObject = item
				return
			end
		end
	end
	local layOut
	local function rescale()
		local selected = selectedName()
		layOut()
		reselect(selected)
	end
	function layOut()
		-- The screen is the viewport, or a device the UI lab is emulating inside it (Screen.luau).
		local position, pixels, k = Screen.rect()
		if not Screen.device and gui.AbsoluteSize.X > 0 then
			-- The real screen, as much of it as Roblox gives this ScreenGui.
			position, pixels = Vector2.zero, gui.AbsoluteSize
		end
		local size = pixels / k
		local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
		if Screen.touch() ~= nil then
			touch = Screen.touch() :: boolean
		end
		if Hud.forceTouch ~= nil then
			touch = Hud.forceTouch -- Studio tests: lay the HUD out as a phone would
		end
		local tenFoot = GuiService:IsTenFootInterface() or (Screen.device ~= nil and Screen.device.tenFoot == true)
		local class = Layout.classify(size, touch and "touch" or "keyboard", tenFoot)
		Hud.class = class
		Hud.touchLayout = touch
		Hud.phoneLayout = class == "phone"
		-- A phone in the Glaze look uses a phone design (Layout.PHONE_DESIGNS: the UI lab's choice, else the default).
		Layout.phone = (class == "phone" and Theme.look == "glaze") and (Hud.phoneDesign or Layout.PHONE_DEFAULT) or nil
		-- Elsewhere in the Glaze look, the HUSS Power counter's place (Layout.POWER_PLACES: the lab's choice, else the
		-- default), on the device classes that place applies to.
		local placeName = Hud.powerPlace or Layout.POWER_DEFAULT
		local place = Layout.POWER_PLACES[placeName]
		Layout.power = (class ~= "phone" and Theme.look == "glaze" and place ~= nil and place.place ~= nil and (place.classes == nil or place.classes[class] == true)) and placeName or nil
		local design = Layout.phone and Layout.PHONE_DESIGNS[Layout.phone]
		Hud.energyReadout = design and design.readout or "inside"
		-- The sizes this arrangement uses on this class (and any the UI lab is trying).
		tokens = Layout.tokens(Hud.arrangement, class, Hud.sizeOverrides, Theme.look)
		-- 1280 x 720 fitted to the screen, times the class's reading-distance factor.
		scale = math.clamp(math.min(size.X / 1280, size.Y / 720), 0.5, 1.5) * tokens.scale
		uiScale.Scale = scale * k
		-- UIScale shrinks the root too, so grow it back to cover the whole screen.
		root.Position = UDim2.fromOffset(position.X, position.Y)
		root.Size = UDim2.fromOffset(pixels.X / (scale * k), pixels.Y / (scale * k))
		-- Safe area, in points: emulated, or measured from the probe.
		local insets = Screen.insets()
		if not Screen.device and safeProbe.AbsoluteSize.X > 0 then
			local a = safeProbe.AbsolutePosition - gui.AbsolutePosition
			local b = a + safeProbe.AbsoluteSize
			insets = { math.max(0, a.X), math.max(0, a.Y), math.max(0, pixels.X - b.X), math.max(0, pixels.Y - b.Y) }
		end
		hudLayer.Position = UDim2.fromOffset(insets[1] / scale, insets[2] / scale)
		hudLayer.Size = UDim2.new(1, -(insets[1] + insets[3]) / scale, 1, -(insets[2] + insets[4]) / scale)
		-- On a touch screen the bottom centre (hint, training tray, energy) must clear the thumb's
		-- row (SHOW OFF, HUSS, the jump button). Where it would not (a 16:9 phone) it takes the
		-- narrow sizes, then moves left as far as it still must; the thumbstick is further left.
		bottomShift = 0
		local _, _, actionsForm = Layout.placement(Hud.arrangement, class, "actions")
		local _, _, energyForm = Layout.placement(Hud.arrangement, class, "energy")
		if actionsForm == "thumb" and energyForm == "span" and Theme.look == "glaze" then
			-- A phone design's long bar: from the left thumb's reach (Layout.ROBLOX.thumb; the cloud breaking out of the
			-- bar's left end stays clear of it) to SHOW OFF, both by Layout.CLEARANCE, and centred on that run.
			local hudWidth = (size.X - insets[1] - insets[3]) / scale - 2 * tokens.margin
			local jumpWidth = jumpRoom(size, insets, tokens.margin)
			local showLeft = hudWidth - (jumpWidth + 2 * tokens.pair + tokens.huss + tokens.show) - G.outline
			local h = tokens.energy.Y
			local spec = GLAZE.energy
			local drawn = math.min(spec.iconMax, math.floor(h * spec.icon + 0.5))
			local cloudOut = math.floor(6 * h / 44 + 0.5) + drawn / 2
			local left = Layout.ROBLOX.thumb.reach / scale - tokens.margin + Layout.CLEARANCE + cloudOut
			local right = showLeft - Layout.CLEARANCE - G.outline
			tokens.energy = Vector2.new(math.max(200, math.floor(right - left)), h)
			-- The training tray is as wide as the bar, on two lines (the zone and the multiplier over the meter): on
			-- one line beside a phone's long bar the meter cut its instruction short.
			tokens.train = "stacked"
			tokens.meter = math.min(tokens.meter, tokens.energy.X - TRAY_PADDING)
			bottomShift = hudWidth / 2 - (left + right) / 2
		elseif actionsForm == "thumb" then
			local hudWidth = (size.X - insets[1] - insets[3]) / scale - 2 * tokens.margin
			local function overhang()
				local jumpWidth = jumpRoom(size, insets, tokens.margin)
				local actionsLeft = hudWidth - (jumpWidth + 2 * tokens.pair + tokens.huss + tokens.show)
				-- One line: the zone's name (about 150), the least meter, the multiplier, the paddings.
				local mult = math.floor(math.floor(tokens.trayHeight * 0.75 + 0.5) * 2.9 + 0.5)
				local tray = tokens.train == "stacked" and tokens.energy.X or tokens.meter + 150 + mult + 2 * S.s + TRAY_PADDING
				return hudWidth / 2 + math.max(tray, tokens.energy.X) / 2 + S.l - actionsLeft
			end
			if overhang() > 0 then
				local thickness = tokens.energy.Y
				for key, value in Layout.NARROW do
					tokens[key] = value
				end
				if Theme.look == "glaze" then
					-- Glaze keeps its thicker bar: only the length gives way.
					tokens.energy = Vector2.new(tokens.energy.X, thickness)
				end
			end
			bottomShift = math.max(0, overhang())
			if Theme.look == "glaze" then
				-- Glaze, every touch screen (it is the small phone where it shows): the bar gives up
				-- length until what is drawn of it (outline included) clears what is drawn of SHOW
				-- OFF by Layout.CLEARANCE. The bar is centred, so its right end moves half as far.
				local jumpWidth = jumpRoom(size, insets, tokens.margin)
				local showLeft = hudWidth - (jumpWidth + 2 * tokens.pair + tokens.huss + tokens.show) - G.outline
				local barRight = hudWidth / 2 - bottomShift + tokens.energy.X / 2 + G.outline
				local short = barRight + Layout.CLEARANCE - showLeft
				if short > 0 then
					tokens.energy = Vector2.new(math.max(200, math.floor(tokens.energy.X - 2 * short)), tokens.energy.Y)
					-- The training tray is as wide as the bar: its meter gives way with it.
					tokens.meter = math.min(tokens.meter, tokens.energy.X - TRAY_PADDING)
				end
			end
		elseif Layout.placement(Hud.arrangement, class, "energy") == "BottomCenter" then
			-- A desktop or a TV: the energy bar (and the tray as wide as it) is centred and ends where
			-- the actions begin, less the clearance. A TV is where it gives way first, then 16:9.
			local hudWidth = (size.X - insets[1] - insets[3]) / scale - 2 * tokens.margin
			local actionsWidth = math.max(tokens.huss, tokens.show)
			if actionsForm == "pair" then
				actionsWidth = tokens.huss + tokens.pair + tokens.show
			elseif actionsForm == "inset" then
				actionsWidth = tokens.huss + tokens.pair + math.max(tokens.show, tokens.square)
			end
			-- Glaze counts what is drawn: both outlines stand outside their rectangles.
			local outlines = Theme.look == "glaze" and 2 * G.outline or 0
			local room = math.floor(2 * (hudWidth / 2 - actionsWidth - Layout.CLEARANCE - outlines))
			if room < tokens.energy.X then
				tokens.energy = Vector2.new(math.max(240, room), tokens.energy.Y)
			end
		end
		local margin = tokens.margin
		hudPadding.PaddingLeft = UDim.new(0, margin)
		hudPadding.PaddingRight = UDim.new(0, margin)
		hudPadding.PaddingTop = UDim.new(0, margin)
		hudPadding.PaddingBottom = UDim.new(0, margin)
		-- Roblox's top bar owns the top-left corner on every device: that region starts under it.
		-- On a real screen Roblox says where the bar ends (GuiService.TopbarInset).
		local topbar = Layout.ROBLOX.topbar
		local barBottom = topbar.band or (topbar.top + topbar.height)
		local barRight = insets[1] + topbar.left + topbar.width
		if not Screen.device and GuiService.TopbarInset.Height > 0 then
			barBottom = GuiService.TopbarInset.Max.Y
			barRight = GuiService.TopbarInset.Min.X
		end
		regions.TopLeft.UIPadding.PaddingTop = UDim.new(0, math.max(0, (barBottom + 8 - insets[2]) / scale - margin))
		-- The rest of the band is the game's (TopBar, a phone design's): it starts where Roblox's buttons end. What
		-- stands at the top centre (the toasts) then starts under the band.
		local barX = math.max(0, (barRight - insets[1]) / scale - margin + S.m)
		-- A phone design may set the band's pieces higher than the margin (B Rail V2: level with Roblox's buttons, which
		-- gives the right edge room): the band region and the top right move up together.
		local bandShift = (design and design.bandTop) and math.min(0, design.bandTop - margin) or 0
		regions.TopBar.Position = UDim2.fromOffset(barX, bandShift)
		regions.TopRight.Position = UDim2.new(1, 0, 0, bandShift)
		local barUsed = Layout.placement(Hud.arrangement, class, "status") == "TopBar" or Layout.placement(Hud.arrangement, class, "nav") == "TopBar"
		regions.TopCenter.UIPadding.PaddingTop = UDim.new(0, barUsed and math.max(0, (barBottom - insets[2]) / scale - margin + S.s) or 0)
		-- The rail (a phone design's module in the band) takes the band's room up to the goal card, at most its own.
		Hud.railWidth = nil
		local bandForm = select(3, Layout.placement(Hud.arrangement, class, "status"))
		if bandForm == "titlebar" then
			-- B Rail V2's title bar: the band's room up to the goal card, at most its own width, never under 280.
			local tb = GLAZE.forms.titlebar.title
			local contentWidth = (size.X - insets[1] - insets[3]) / scale - 2 * margin
			local trophyOut = math.max(0, math.ceil(tb.trophy / 2 - tb.trophyCentre.X))
			local goalWidth = groups.goal.Visible and 240 or 0 -- the venue tracker's card (VenueUI)
			local room = contentWidth - barX - goalWidth - Layout.CLEARANCE - trophyOut - tb.knob / 2
			Hud.railWidth = math.clamp(math.floor(room), 280, tb.width)
			-- What it was sized for (fitBoosts lays out again when it changes): the goal card shown or not.
			mobile.railCount = groups.goal.Visible and 1 or 0
		elseif bandForm == "rail" then
			local rail = GLAZE.forms.rail
			local contentWidth = (size.X - insets[1] - insets[3]) / scale - 2 * margin
			local goalWidth = 240 -- the venue tracker's card (VenueUI)
			local boltOut = math.max(0, math.ceil(rail.power.icon / 2 - rail.power.iconCentre.X))
			local counter = rail.power.minWidth + 24 -- a counter with a few digits more than its least
			local room = contentWidth - barX - goalWidth - Layout.CLEARANCE - boltOut - counter - rail.gap - rail.title.knob / 2
			Hud.railWidth = math.clamp(math.floor(room), 250, rail.title.width)
		end
		-- The player list (the game has leaderstats) owns the top right where it is open while you
		-- play: that region starts under it.
		local list = Layout.ROBLOX.playerList
		regions.TopRight.UIPadding.PaddingTop = UDim.new(0, list.classes[class] and list.height / scale or 0)
		arrange(size, insets)
		refreshKeys()
		-- The energy's words may have moved (a phone design's readout): write them where they are now.
		refreshEnergy()
	end
	rescale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end
	safeProbe:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)
	Screen.changed:Connect(rescale)
	-- The right edge is fitted again whenever its bottom half or the goal changes size.
	regions.BottomRight:GetPropertyChangedSignal("AbsoluteSize"):Connect(queueFit)
	groups.goal:GetPropertyChangedSignal("AbsoluteSize"):Connect(queueFit)
	Hud.refreshInputHints = rescale
	UserInputService.LastInputTypeChanged:Connect(refreshKeys)

	State.changed("energy"):Connect(function()
		refreshEnergy()
	end)
	State.changed("derived"):Connect(function()
		refreshEnergy()
		refreshRank()
		refreshChips()
	end)
	State.changed("totalPower"):Connect(refreshRank)
	State.changed("boosts"):Connect(refreshChips)
	State.changed("server"):Connect(refreshChips)
	State.changed("rebirths"):Connect(refreshChips)
	State.changed("volatile"):Connect(refreshChips)
	State.changed("power"):Connect(function(new, old)
		-- The counter answers a gain, at most a few times a second.
		if old and new > old and os.clock() - lastPowerPop > 0.18 then
			lastPowerPop = os.clock()
			Kit.pop(powerHolder, 0.07, 0.25)
		end
	end)
	State.onReady(function()
		displayedPower = State.get("power")
		refreshEnergy()
		refreshRank()
		refreshChips()
	end)

	-- The look changed (Theme.setLook; the UI lab's `look`): what the HUD draws in a look is built
	-- again in the new one (the menu and the badges notice it themselves), laid out, and filled in.
	if Theme.look ~= "classic" then
		wearLook()
	end
	Theme.lookChanged:Connect(function()
		local selected = selectedName()
		wearLook()
		buildStatusContents()
		buildEnergyBar()
		buildActionButtons()
		buildCheer()
		rescale()
		powerLabel.Text = Format.number(math.floor(displayedPower))
		refreshEnergy()
		refreshRank()
		refreshChips()
		refreshShowButton()
		reselect(selected)
	end)

	HussController.tapped:Connect(onTapped)
	HussController.auto:Connect(mobile.onAuto)
	HussController.blocked:Connect(function(reason)
		if reason == "full" then
			huss.blocked()
			Kit.pop(energyBar, 0.06, 0.2)
			-- The tank is full: point the eye at what spends it.
			Kit.pop(show.button, 0.1, 0.3)
			Audio.play("ding", { pitch = 0.7, volume = 0.6 })
		end
	end)

	local slowTimer = 0
	RunService.RenderStepped:Connect(function(dt)
		-- Smooth HUSS Power counter, unless a payout is holding it back (Hud.holdPower): then it
		-- waits, and counts up to the real amount once the payout lands.
		local power = State.get("power") or 0
		if powerHold then
			if powerHold.release then
				local k = math.clamp((os.clock() - powerHold.release) / powerHold.duration, 0, 1)
				displayedPower = powerHold.value + (power - powerHold.value) * (1 - (1 - k) ^ 3)
				powerLabel.Text = Format.number(math.floor(displayedPower))
				if k >= 1 then
					powerHold = nil
					displayedPower = power
					refreshRank() -- the title plate catches up with the payout
				end
			elseif os.clock() > powerHold.expires then
				Hud.releasePower(0.6)
			end
		elseif displayedPower ~= power then
			local delta = power - displayedPower
			if math.abs(delta) < 0.5 then
				displayedPower = power
			else
				displayedPower += delta * math.min(1, dt * 9)
			end
			powerLabel.Text = Format.number(displayedPower)
		end

		local derived = State.derived()
		if derived then
			local focus = updateTraining(derived)
			setVignette(math.clamp((focus - 0.45) / 0.55, 0, 1) * (0.8 + 0.2 * math.sin(os.clock() * 5)))
			local full = State.get("energy") >= derived.capacity
			-- Pulse the tank when full (in the Glaze look, not with REDUCE EFFECTS).
			if full then
				local barScale = Kit.scaleOf(energyBar)
				if Theme.look == "glaze" then
					-- Glaze: it swells and settles about once a second, never under its size, and the
					-- light runs along it now and then (the thicker bar's breath; 2026-11-25).
					if Motion.reduced() then
						barScale.Scale = 1
					else
						local phase = (os.clock() % 1.05) / 1.05
						barScale.Scale = 1 + 0.026 * ((0.5 - 0.5 * math.cos(phase * 2 * math.pi)) ^ 1.6)
						if os.clock() - energyFullSweep > 1.9 then
							energyFullSweep = os.clock()
							fullCue(true)
						end
					end
				else
					barScale.Scale = 1 + math.sin(os.clock() * 7) * 0.02
				end
				energyPulsing = true
			elseif energyPulsing then
				energyPulsing = false
				Kit.tween(Kit.scaleOf(energyBar), 0.2, { Scale = 1 })
			end
			huss.update(dt, not full and not Hud.cinematic, full and not Hud.cinematic)
		end
		show.update(dt)

		slowTimer += dt
		if slowTimer > 0.2 then
			slowTimer = 0
			local character = localPlayer.Character
			local hrp = character and character:FindFirstChild("HumanoidRootPart")
			local venue = hrp and Venues.at(hrp.Position, 1) or nil
			Hud.venue = venue
			Hud.inShowZone = venue ~= nil and Venues.unlocked(venue, State.data)
			refreshShowButton()
			if next(chips) ~= nil then
				refreshChips()
			end
			-- Something to buy: now and then the light crosses that button (one at a time).
			local now = os.clock()
			local still = Theme.look == "glaze" and Motion.reduced() -- Glaze: REDUCE EFFECTS stops the sweeps
			if Theme.look == "glaze" and not Hud.cinematic then
				pingDots(now)
			end
			for _, entry in progButtons do
				local dot = menuDots[entry.name]
				if dot and dot.Visible and not still and now >= entry.next then
					entry.next = now + 5
					entry.sheen(0.6)
					break
				end
			end
			if derived and State.get("energy") >= derived.capacity then
				refreshEnergy()
			end
		end
	end)
end

return Hud
