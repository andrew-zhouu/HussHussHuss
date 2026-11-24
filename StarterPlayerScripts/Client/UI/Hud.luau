-- The always-on HUD: HUSS Power and rank at the top, boosts top right, the menu on the left, the
-- HUSS Energy tank at the bottom with the training strip over it, the HUSS and SHOW OFF buttons
-- bottom right, floating popups, toasts, banners and the cinematic overlay used during show-offs.
-- Built from Kit's components (see the vault's UI Design System note) in a 1280 x 720 design space
-- that is scaled to the screen; on phones a little larger, and laid out to keep clear of Roblox's
-- own controls.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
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
local Icons = require(script.Parent.Icons)
local Screen = require(script.Parent.Screen)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Hud = {}

local C = Theme.colors
local P = Theme.palette
local INK = Theme.ink
local WHITE = Color3.new(1, 1, 1)
local localPlayer = Players.LocalPlayer

Hud.onShowOffPressed = nil -- set by ShowOffController
Hud.onCheerPressed = nil
Hud.onMenu = nil -- function(name) set by Panels
Hud.venue = nil -- the venue whose stage you are standing on (open to you or not)
Hud.inShowZone = false -- ... and you are allowed to perform there
Hud.cinematic = false
Hud.suppressShowButton = false -- the payout card sets this while it is up
Hud.trainingZone = nil -- the training zone you are standing in (set by Training)
Hud.trainingUnlocked = false -- ... and you get its bonus
Hud.touchLayout = false
Hud.phoneLayout = false
Hud.modals = {} -- cards that hold the centre of the screen until dismissed (the payout, a venue unlock)

-- While one of these is up, announcements and toasts wait their turn instead of landing on it.
function Hud.setModal(key: string, open: boolean)
	Hud.modals[key] = open or nil
end

function Hud.modalOpen(): boolean
	return next(Hud.modals) ~= nil
end

local gui, root, hudLayer, popLayer, toastLayer, overlayLayer, uiScale, safeProbe
local energyMeter, energyBar, energyFill, energyLabel
local focusMeter, focusLabel
local trainStrip, trainPill, trainCaption, trainLocked
local trainShownUntil = 0
local trainKey = nil
local trainHot = false
local powerHolder, powerLabel, rankLabel, rankMeter, chipHolder
local hussButton, showButton, showSub, hintLabel
local letterTop, letterBottom, titleSlam, titleStroke, inspireLabel, cheerButton
local menuButtons = {}
local menuDots = {}
local menuHolder, menuGrid
local lastNudge = 0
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

-- Layout ---------------------------------------------------------------------------------------------
-- HUSS Power, the currency: the loudest number on the screen. The rank, with the way to the next
-- one, hangs under it.
local function buildPower()
	powerHolder = Kit.frame({ Name = "Power", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(0, 62), AutomaticSize = Enum.AutomaticSize.X, Parent = hudLayer })
	local body = Kit.frame({ Name = "Body", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = WHITE, ZIndex = 1, Parent = powerHolder })
	Kit.corner(body, 20)
	Kit.stroke(body, INK, Theme.stroke)
	Kit.shade(body, P.navy)
	Kit.gloss(body, 20, 2, 0.3).BackgroundTransparency = 0.86
	Kit.make("UISizeConstraint", { MinSize = Vector2.new(170, 62), Parent = body })
	Kit.padding(body, 70, 0, 26, 0)
	powerLabel = Kit.label({ Name = "Value", Size = UDim2.new(0, 0, 1, 2), AutomaticSize = Enum.AutomaticSize.X, TextSize = 42, Text = "0", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = body })
	Kit.icon("power", { Name = "Glyph", Size = 88, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 14, 0.5, -4), ZIndex = 4, Parent = powerHolder })
	local tab = Kit.pill({ Name = "Caption", Text = "HUSS POWER", Color = "gold", TextSize = 12, Height = 20, ZIndex = 5, Parent = powerHolder })
	tab.AnchorPoint = Vector2.new(0, 0.5)
	tab.Position = UDim2.new(0, 66, 1, 0)

	local rank = Kit.frame({ Name = "Rank", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 92), Size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = WHITE, Parent = hudLayer })
	Kit.corner(rank, 16)
	Kit.stroke(rank, INK, Theme.strokeSmall)
	Kit.shade(rank, P.navy)
	local row = Kit.frame({ Name = "Row", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 2, Parent = rank })
	Kit.list(row, Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	Kit.padding(row, 40, 0, 12, 0)
	rankLabel = Kit.label({ Name = "Label", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = 17, Text = "BENCHWARMER", LayoutOrder = 1, ZIndex = 3, Parent = row })
	rankMeter = Kit.meter({ Name = "ToNext", Size = UDim2.fromOffset(110, 14), Color = "gold", LayoutOrder = 2, ZIndex = 3, Parent = row })
	Kit.icon("trophy", { Name = "Glyph", Size = 46, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 14, 0.5, -3), ZIndex = 4, Parent = rank })

	-- Boosts and multipliers, top right, one chip each.
	chipHolder = Kit.frame({ Name = "Chips", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 156), Size = UDim2.fromOffset(360, 300), Parent = hudLayer })
	Kit.list(chipHolder, Enum.FillDirection.Vertical, 10, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Top)
end

-- The HUSS Energy tank: what HUSSing fills and a show-off spends, bottom centre. The training
-- strip (the zone, the lock-in meter, the multiplier) sits on top of it while you are in a zone.
local function buildBars()
	energyMeter = Kit.meter({ Name = "EnergyBar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.fromOffset(560, 50), Color = "cyan", Icon = "energy", IconSize = 104, TextSize = 26, ZIndex = 2, Parent = hudLayer })
	energyBar, energyFill, energyLabel = energyMeter.frame, energyMeter.fill, energyMeter.label
	energyMeter.icon.Position = UDim2.new(0, 6, 0.5, -6)
	local tab = Kit.pill({ Name = "Caption", Text = "HUSS ENERGY", Color = "cyan", TextSize = 12, Height = 20, ZIndex = 6, Parent = energyBar })
	tab.AnchorPoint = Vector2.new(0, 0.5)
	tab.Position = UDim2.new(0, 64, 0, -1)

	trainStrip = Kit.frame({ Name = "TrainingStrip", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -88), Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, Visible = false, Parent = hudLayer })
	Kit.list(trainStrip, Enum.FillDirection.Horizontal, 12, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	trainPill = Kit.pill({ Name = "Zone", Text = "", Color = "orange", Icon = "hoop", TextSize = 18, Height = 34, LayoutOrder = 1, Parent = trainStrip })
	trainPill.Label.Font = Theme.fontDisplay
	focusMeter = Kit.meter({ Name = "Meter", Size = UDim2.fromOffset(170, 22), Color = "cyan", LayoutOrder = 2, Parent = trainStrip })
	focusLabel = Kit.label({ Name = "Mult", Size = UDim2.fromOffset(84, 36), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontDisplay, TextSize = 32, Text = "x1", TextColor3 = C.energy, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 3, Parent = trainStrip })
	trainLocked = Kit.label({ Name = "Locked", Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontBody, TextSize = 15, Text = "", LayoutOrder = 4, Visible = false, Parent = trainStrip })
	-- The caption rides over the strip (a sibling: the strip lays its children out in a row).
	trainCaption = Kit.label({ Name = "TrainingCaption", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -128), Size = UDim2.fromOffset(640, 18), Font = Theme.fontBody, TextSize = 14, Text = "", TextColor3 = Color3.fromRGB(220, 232, 255), Visible = false, Parent = hudLayer })
end

-- The menu: one chunky button per panel, with an illustrated icon breaking out of its top.
local MENU = {
	{ name = "upgrades", icon = "upgrades", label = "UPGRADES", color = "green" },
	{ name = "balls", icon = "ball", label = "BALLS", color = "orange" },
	{ name = "moves", icon = "moves", label = "MOVES", color = "purple" },
	{ name = "venues", icon = "venues", label = "VENUES", color = "pink" },
	{ name = "lockin", icon = "lockin", label = "LOCK IN", color = "red" },
	{ name = "more", icon = "rewards", label = "REWARDS", color = "gold" },
}

local function buildMenu()
	menuHolder = Kit.frame({ Name = "Menu", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 18, 0.5, 0), Size = UDim2.fromOffset(196, 324), Parent = hudLayer })
	menuGrid = Instance.new("UIGridLayout")
	menuGrid.CellSize = UDim2.fromOffset(88, 96)
	menuGrid.CellPadding = UDim2.fromOffset(12, 14)
	menuGrid.FillDirection = Enum.FillDirection.Horizontal
	menuGrid.FillDirectionMaxCells = 2
	menuGrid.HorizontalAlignment = Enum.HorizontalAlignment.Left
	menuGrid.VerticalAlignment = Enum.VerticalAlignment.Top
	menuGrid.SortOrder = Enum.SortOrder.LayoutOrder
	menuGrid.Parent = menuHolder
	for index, entry in MENU do
		local button = Kit.chunky({
			Name = "Menu_" .. entry.name,
			Size = UDim2.fromOffset(88, 96),
			Color = entry.color,
			Icon = entry.icon,
			IconLayout = "top",
			IconSize = 64,
			Text = entry.label,
			TextSize = 14,
			Radius = 20,
			Lip = 7,
			LayoutOrder = index,
			Parent = menuHolder,
		}, function()
			if Hud.onMenu then
				Hud.onMenu(entry.name)
			end
		end)
		button.Label.Size = UDim2.new(1, 10, 0, 22)
		menuButtons[entry.name] = button
		menuDots[entry.name] = Kit.dot({ Name = "Dot", Size = 26, Position = UDim2.new(1, -4, 0, 4), Visible = false, ZIndex = 8, Parent = button })
	end
end

local function buildActionButtons()
	-- HUSS: the button a phone player presses thousands of times. Mouse players can click
	-- anywhere or press F; the button is still there for them.
	hussButton = Kit.chunky({
		Name = "HussButton",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -28, 1, -24),
		Size = UDim2.fromOffset(160, 168),
		Color = "orange",
		Font = Theme.fontDisplay,
		Text = "HUSS!",
		TextSize = 50,
		Sub = "CLICK / HOLD  [F]",
		SubSize = 11,
		SubOffset = 16,
		Radius = 80,
		Lip = 8,
		StrokeThickness = 5,
		Silent = true,
		Parent = hudLayer,
	})
	local scale = Kit.scaleOf(hussButton)
	local pressing = false
	hussButton.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if not pressing then
				pressing = true
				HussController.holdBegin()
				Kit.tween(scale, 0.06, { Scale = 0.93 })
			end
		end
	end)
	local function release(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if pressing then
				pressing = false
				HussController.holdEnd()
				Kit.tween(scale, 0.16, { Scale = 1 }, Enum.EasingStyle.Back)
			end
		end
	end
	hussButton.InputEnded:Connect(release)
	Kit.registry.HussButton = function()
		HussController.tap()
	end

	-- SHOW OFF: only on a stage. Pink, the ticket icon, and what the show would pay.
	showButton = Kit.chunky({
		Name = "ShowOffButton",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -28, 1, -206),
		Size = UDim2.fromOffset(268, 96),
		Color = "pink",
		Font = Theme.fontDisplay,
		Text = "SHOW OFF!",
		TextSize = 34,
		TextScaled = true,
		Icon = "venues",
		IconSize = 70,
		Sub = "",
		SubSize = 12,
		Radius = 24,
		Lip = 8,
		StrokeThickness = 5,
		Parent = hudLayer,
	}, function()
		if Hud.onShowOffPressed then
			Hud.onShowOffPressed()
		end
	end)
	showSub = showButton.Sub
	showSub.TextScaled = true
	Kit.make("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 9, Parent = showSub })
	showButton.Visible = false

	hintLabel = Kit.label({
		Name = "Hint",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -150),
		Size = UDim2.fromOffset(760, 44),
		Font = Theme.fontDisplay,
		Text = "",
		TextSize = 34,
		TextColor3 = Color3.fromRGB(255, 240, 200),
		Visible = false,
		Parent = hudLayer,
	})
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
	cheerButton.Visible = false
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
	local scale = uiScale.Scale
	return (Vector2.new(point.X, point.Y) - root.AbsolutePosition) / scale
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
end

local HUSS_COLORS = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 232, 140), Color3.fromRGB(255, 150, 50) }
local HUSS_SIZES = { 42, 54, 86 }

local function onTapped(gain: number, triple: boolean, beat: number)
	local point = characterScreenPoint(1.2)
	if not point then
		local size = root.AbsoluteSize / uiScale.Scale
		point = Vector2.new(size.X * 0.5, size.Y * 0.45)
	end
	local side = (math.random() < 0.5) and -1 or 1
	Hud.pop(triple and "HUSS!" or "HUSS", HUSS_COLORS[beat], HUSS_SIZES[beat], point + Vector2.new(side * math.random(70, 150), math.random(-40, 20)), {
		rotation = math.random(-16, 16),
		rise = triple and 60 or 40,
		life = triple and 0.75 or 0.5,
		drift = side * 24,
		punch = true,
		strokeColor = triple and Color3.fromRGB(120, 30, 0) or INK,
	})
	Hud.pop("+" .. Format.number(gain), triple and C.power or C.energy, triple and 32 or 26, point + Vector2.new(math.random(-36, 36), -66), {
		rise = 80,
		life = 0.8,
		font = Theme.fontUI,
	})
	if triple then
		VFX.fovPunch(1.6)
		Kit.pop(hussButton, 0.1, 0.2)
	end
	Kit.pop(energyBar, triple and 0.04 or 0.015, 0.15)
end

-- Training strip ------------------------------------------------------------------------------------
local function titleCase(text: string): string
	return (string.gsub(string.lower(text), "(%a)([%w']*)", function(first, rest)
		return string.upper(first) .. rest
	end))
end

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
		-- The strip stays while the meter drains, then the frame loop puts it away. (Walking out
		-- of a zone that was never yours is not worth a goodbye.)
		trainShownUntil = trainLocked.Visible and 0 or os.clock() + 1.1
		if trainLocked.Visible then
			trainLocked.Visible = false
			trainStrip.Visible = false
		end
		return
	end
	trainHot = false
	if unlocked then
		trainPill.BackgroundColor3 = zone.color
		Icons.apply(trainPill.Glyph, ZONE_ICONS[zone.id] or "whistle")
		trainPill.Label.Text = string.upper(zone.name)
	else
		trainPill.BackgroundColor3 = C.disabled
		Icons.apply(trainPill.Glyph, "locked")
		trainPill.Label.Text = string.upper(zone.name)
		trainLocked.Text = string.format("x%s HUSS Energy here once you %s", tostring(zone.energyMult), string.lower(string.sub(TrainingZones.requirementText(zone), 1, 1)) .. string.sub(TrainingZones.requirementText(zone), 2))
		trainCaption.Text = "You can still HUSS here, at x1"
	end
	focusMeter.frame.Visible = unlocked
	focusLabel.Visible = unlocked
	trainLocked.Visible = not unlocked
	trainStrip.Visible = not Hud.cinematic
	-- Rise up out of the tank.
	trainStrip.Position = UDim2.new(0.5, 0, 1, -60)
	Kit.tween(trainStrip, 0.26, { Position = UDim2.new(0.5, 0, 1, -88) }, Enum.EasingStyle.Back)
	Kit.pop(trainPill, 0.16, 0.3)
end

-- The meter just filled.
function Hud.trainingLockedIn()
	Kit.pop(focusLabel, 0.3, 0.3)
	Kit.pop(focusMeter.frame, 0.06, 0.25)
end

-- Per frame: the meter, the multiplier and the caption over them.
local function updateTraining(derived)
	local focus = State.get("focus") or 0
	local zone = Hud.trainingZone
	local showing = zone ~= nil or focus > 0.02 or os.clock() < trainShownUntil
	if not showing or Hud.cinematic then
		trainStrip.Visible = false
		trainCaption.Visible = false
		return focus
	end
	trainStrip.Visible = true
	trainCaption.Visible = true
	if zone and not Hud.trainingUnlocked then
		return focus
	end
	local cap = State.get("focusCap") or 1
	if zone then
		cap = TrainingZones.mult(zone, derived.focusLevel or 0) -- no waiting for the server to say so
	end
	local mult = 1 + focus * (cap - 1)
	focusMeter.set(focus)
	focusLabel.Text = Format.mult(math.floor(mult * 100 + 0.5) / 100)
	local hot = focus >= 0.99
	if hot ~= trainHot then
		trainHot = hot
		Kit.shade(focusMeter.fill, hot and P.gold or P.cyan)
		focusLabel.TextColor3 = hot and C.power or C.energy
	end
	if not zone then
		trainCaption.Text = "Left the training zone  ·  back to x1"
	elseif hot then
		trainCaption.Text = string.format("LOCKED IN  ·  every HUSS is worth %s", Format.mult(cap))
	else
		trainCaption.Text = string.format("HUSS to lock in  ·  up to %s HUSS Energy in the %s", Format.mult(cap), titleCase(zone.name))
	end
	return focus
end

-- Toasts and banners ---------------------------------------------------------------------------------
-- A one-line note under the rank, in its tone's colour, gone after a few seconds.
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
	local toast = Kit.chip({ Name = "Toast", Icon = icon, Text = body, Color = palette, TextSize = 18, Height = 40, Parent = toastLayer })
	local scale = Kit.scaleOf(toast)
	scale.Scale = 0.5
	Kit.tween(scale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(3.2, function()
		Kit.tween(scale, 0.22, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.24)
		toast:Destroy()
	end)
end

-- Big centre-screen announcement: the title slams in over turning rays of its colour, the
-- subtitle in a pill under it.
function Hud.banner(title: string, subtitle: string?, color: Color3?, duration: number?)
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
	local scale = Kit.scaleOf(holder)
	scale.Scale = 2.2
	Kit.tween(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	local started = os.clock()
	local spin = RunService.RenderStepped:Connect(function()
		rays.Rotation = (os.clock() - started) * 24
	end)
	task.delay(duration or 2.6, function()
		Kit.tween(main, 0.3, { TextTransparency = 1 })
		Kit.tween(mainStroke, 0.3, { Transparency = 1 })
		Kit.tween(rays, 0.3, { ImageTransparency = 1 })
		Kit.tween(glow, 0.3, { ImageTransparency = 1 })
		Kit.tween(scale, 0.3, { Scale = sub and 1.08 or 1.2 })
		if sub then
			Kit.tween(Kit.scaleOf(sub), 0.22, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		end
		task.wait(0.32)
		spin:Disconnect()
		holder:Destroy()
	end)
end

-- Cinematic overlay ----------------------------------------------------------------------------------
function Hud.setCinematic(enabled: boolean, title: string?)
	Hud.cinematic = enabled
	hudLayer.Visible = not enabled
	Kit.tween(letterTop, 0.3, { Size = UDim2.new(1, 0, 0, enabled and 64 or 0) })
	Kit.tween(letterBottom, 0.3, { Size = UDim2.new(1, 0, 0, enabled and 64 or 0) })
	if enabled and title then
		titleSlam.Text = title
		titleSlam.Visible = true
		titleSlam.TextTransparency = 0
		titleStroke.Transparency = 0
		local scale = Kit.scaleOf(titleSlam)
		scale.Scale = 2.6
		Kit.tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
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
	hintLabel.Text = text or ""
	hintLabel.Visible = text ~= nil
end

function Hud.menuButton(name: string)
	return menuButtons[name]
end

function Hud.setMenuDot(name: string, visible: boolean)
	local dot = menuDots[name]
	if dot and dot.Visible ~= visible then
		dot.Visible = visible
		if visible then
			Kit.pop(menuButtons[name], 0.15, 0.3)
		end
	end
end

function Hud.elements()
	return { hussButton = hussButton, showButton = showButton, energyBar = energyBar, root = root, hud = hudLayer, overlay = overlayLayer, gui = gui }
end

-- State -> HUD ---------------------------------------------------------------------------------------
local chips = {}

-- One chip per boost or multiplier. text nil removes it.
local function setChip(key: string, text: string?, palette: string?, icon: string?, note: string?)
	local chip = chips[key]
	if not text then
		if chip then
			chip:Destroy()
			chips[key] = nil
		end
		return
	end
	if not chip then
		chip = Kit.chip({ Name = "Chip_" .. key, Icon = icon, Text = text, Note = note, Color = palette or "navy", TextSize = 16, Height = 32, Parent = chipHolder })
		chips[key] = chip
		Kit.pop(chip, 0.2, 0.3)
	end
	local row = chip.Row
	row.Label.Text = text
	row.Note.Text = note or ""
	row.Note.Visible = note ~= nil
end

local function refreshEnergy()
	local derived = State.derived()
	if not derived then
		return
	end
	local energy = State.get("energy")
	local ratio = math.clamp(energy / derived.capacity, 0, 1)
	local full = ratio >= 0.999
	if full then
		Kit.shade(energyFill, P.gold)
		energyMeter.set(ratio, Hud.inShowZone and "FULL!  SHOW OFF NOW!" or "FULL!  GO SHOW OFF  >>")
	else
		Kit.shade(energyFill, P.cyan)
		energyMeter.set(ratio, Format.number(energy) .. " / " .. Format.number(derived.capacity))
	end
end

local function refreshRank()
	local derived = State.derived()
	if not derived then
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

local function refreshShowButton()
	local derived = State.derived()
	local venue = Hud.venue
	if not derived or Hud.cinematic or Hud.suppressShowButton or not venue then
		showButton.Visible = false
		return
	end
	showButton.Visible = true
	if not Venues.unlocked(venue, State.data) then
		-- Closed to you for now: say what gets you on the list. (Still pressable, for the nudge.)
		local counter = Venues.requirementCounter(venue, State.data)
		Kit.setChunky(showButton, { Enabled = true, Color = "grey", Text = "GUEST LIST", Icon = "locked" })
		showSub.Text = string.format("%s%s", Venues.requirementText(venue), counter and ("  ·  " .. counter) or "")
		return
	end
	local energy = State.get("energy")
	local enough = energy >= derived.capacity * Config.SHOWOFF_MIN_FRACTION
	if enough then
		local preview = Formulas.previewShow(derived, energy, venue)
		Kit.setChunky(showButton, { Enabled = true, Color = "pink", Text = "SHOW OFF!", Icon = "venues" })
		showSub.Text = string.format("+%s POWER  ·  %d %s%s", Format.number(preview.payout), preview.inspired, string.upper(venue.crowdNoun), preview.full and "  ·  FULL SEND!" or "")
	else
		Kit.setChunky(showButton, { Enabled = false, Text = "NEED ENERGY", Icon = "energy" })
		showSub.Text = string.format("FILL %d%% FIRST: GO HUSS", math.floor(Config.SHOWOFF_MIN_FRACTION * 100))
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
	Hud.toast(string.format("🔒 %s is guest list only. %s to perform here%s.", venue.name, Venues.requirementText(venue), counter and (" (" .. counter .. ")") or ""), "warn")
	Kit.pop(showButton, 0.06, 0.2)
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
	setChip("energy", energyLeft > 0 and "x2 ENERGY" or nil, "cyan", "energy", energyLeft > 0 and Format.duration(energyLeft) or nil)
	setChip("power", powerLeft > 0 and "x2 POWER" or nil, "gold", "power", powerLeft > 0 and Format.duration(powerLeft) or nil)
	local server = State.get("server") or {}
	local serverNow = workspace:GetServerTimeNow()
	local hypeLeft = (server.hypeUntil or 0) - serverNow
	-- Locked-in venues boost the whole server: show the one that counts (or the whole town).
	local eventText, eventLeft
	if server.wholeTown and (server.townUntil or 0) > serverNow then
		eventText, eventLeft = string.format("WHOLE TOWN x%s", tostring(Config.WHOLE_TOWN_MULT)), server.townUntil - serverNow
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
			eventText = string.format("%s x%s", bestVenue.name, tostring(bestVenue.eventMult))
		end
	end
	setChip("town", eventText, "orange", "fire", eventText and Format.duration(eventLeft) or nil)
	setChip("hype", hypeLeft > 0 and ("SERVER HYPE x" .. Config.SERVER_HYPE_MULT) or nil, "pink", "megaphone", hypeLeft > 0 and Format.duration(hypeLeft) or nil)
	local rebirths = State.get("rebirths") or 0
	setChip("rebirth", rebirths > 0 and ("x" .. Format.number(Formulas.rebirthMult(rebirths))) or nil, "red", "lockin", rebirths > 0 and "LOCK IN" or nil)
	setChip("volatile", State.get("volatile") and "TEST SESSION" or nil, "grey", nil, State.get("volatile") and "NOT SAVED" or nil)
end

-- Where everything goes for the kind of screen: a mouse and a big screen, or a thumb. On touch
-- screens Roblox's jump button owns the bottom-right corner, so the HUSS button sits above it
-- with SHOW OFF to its left; on phones the menu moves to the top left, out of the thumbstick's way.
local function layout()
	local touch = Hud.touchLayout
	local phone = Hud.phoneLayout
	hussButton.Sub.Text = touch and "TAP / HOLD" or "CLICK / HOLD  [F]"
	if touch then
		hussButton.Position = UDim2.new(1, -30, 1, -150)
		showButton.Position = UDim2.new(1, -206, 1, -166)
	else
		hussButton.Position = UDim2.new(1, -28, 1, -24)
		showButton.Position = UDim2.new(1, -28, 1, -206)
	end
	if phone then
		menuGrid.FillDirectionMaxCells = 3
		menuHolder.AnchorPoint = Vector2.new(0, 0)
		menuHolder.Position = UDim2.new(0, 16, 0, 84)
		menuHolder.Size = UDim2.fromOffset(300, 210)
	else
		menuGrid.FillDirectionMaxCells = 2
		menuHolder.AnchorPoint = Vector2.new(0, 0.5)
		menuHolder.Position = UDim2.new(0, 18, 0.5, 0)
		menuHolder.Size = UDim2.fromOffset(196, 324)
	end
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
	-- The HUD's controls stay inside the device's safe area (notches, rounded corners); popups,
	-- banners and the letterbox use the whole screen.
	hudLayer = Kit.frame({ Name = "Hud", Size = UDim2.fromScale(1, 1), Parent = root })
	popLayer = Kit.frame({ Name = "Pops", Size = UDim2.fromScale(1, 1), ZIndex = 8, Parent = root })
	toastLayer = Kit.frame({ Name = "Toasts", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 136), Size = UDim2.fromOffset(800, 300), ZIndex = 40, Parent = root })
	Kit.list(toastLayer, Enum.FillDirection.Vertical, 8)
	overlayLayer = Kit.frame({ Name = "Overlay", Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = root })

	buildBars()
	buildPower()
	buildMenu()
	buildActionButtons()
	buildOverlay()
	gui.Parent = playerGui

	-- Measures the device's safe area: a ScreenGui that keeps to it, set beside ours.
	safeProbe = Instance.new("ScreenGui")
	safeProbe.Name = "HussSafeProbe"
	safeProbe.ResetOnSpawn = false
	safeProbe.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	safeProbe.Parent = playerGui

	local function rescale()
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
		local phone = touch and math.min(size.X, size.Y) < 500
		Hud.touchLayout, Hud.phoneLayout = touch, phone
		-- 1280 x 720 fitted to the screen; a phone shows it a fifth bigger, for thumbs and eyes,
		-- which leaves the layout about 1280 x 590 to work in.
		local scale = math.clamp(math.min(size.X / 1280, size.Y / 720), 0.5, 1.5) * (phone and 1.22 or 1)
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
		layout()
	end
	rescale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end
	safeProbe:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)
	Screen.changed:Connect(rescale)
	Hud.refreshInputHints = rescale
	UserInputService.LastInputTypeChanged:Connect(rescale)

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
		if old and new > old then
			Kit.pop(powerHolder, 0.08, 0.25)
		end
	end)
	State.onReady(function()
		displayedPower = State.get("power")
		refreshEnergy()
		refreshRank()
		refreshChips()
	end)

	HussController.tapped:Connect(onTapped)
	HussController.blocked:Connect(function(reason)
		if reason == "full" then
			Kit.pop(energyBar, 0.06, 0.2)
			Audio.play("ding", { pitch = 0.7, volume = 0.6 })
		end
	end)

	local slowTimer = 0
	RunService.RenderStepped:Connect(function(dt)
		-- Smooth HUSS Power counter.
		local power = State.get("power") or 0
		if displayedPower ~= power then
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
			-- Pulse the tank when full.
			if State.get("energy") >= derived.capacity then
				Kit.scaleOf(energyBar).Scale = 1 + math.sin(os.clock() * 7) * 0.02
			end
		end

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
			if derived and State.get("energy") >= derived.capacity then
				refreshEnergy()
			end
		end
	end)
end

return Hud
