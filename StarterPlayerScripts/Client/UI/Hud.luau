-- The always-on HUD: energy bar, training strip, HUSS Power, rank, menu, the HUSS and SHOW OFF
-- buttons, floating popups, toasts, banners and the cinematic overlay used during show-offs.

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
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Hud = {}

local C = Theme.colors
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

local gui, root, hudLayer, popLayer, toastLayer, overlayLayer
local energyFill, energyLabel, energyBar, focusBar, focusFill, focusLabel, focusGradient
local trainStrip, trainPill, trainTint, trainName, trainCaption, trainLocked
local trainShownUntil = 0
local trainKey = nil
local trainHot = false
local powerLabel, rankLabel, rankFill, chipHolder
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
local hintText = nil

-- Layout ---------------------------------------------------------------------------------------------
local function buildBars()
	energyBar = Kit.frame({
		Name = "EnergyBar",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 16),
		Size = UDim2.fromOffset(470, 46),
		BackgroundColor3 = C.panel,
		Parent = hudLayer,
	})
	Kit.corner(energyBar, 14)
	Kit.stroke(energyBar, C.stroke, 3)
	local track = Kit.frame({
		Name = "Track",
		Position = UDim2.fromOffset(5, 5),
		Size = UDim2.new(1, -10, 1, -10),
		BackgroundColor3 = C.bg,
		ClipsDescendants = true,
		Parent = energyBar,
	})
	Kit.corner(track, 10)
	energyFill = Kit.frame({
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = track,
	})
	Kit.corner(energyFill, 10)
	Kit.gradient(energyFill, C.energy, C.energyDark, 0)
	energyLabel = Kit.text({
		Name = "Label",
		Size = UDim2.fromScale(1, 1),
		Font = Theme.fontNumber,
		TextSize = 20,
		Text = "0 / 30",
		ZIndex = 3,
		Parent = energyBar,
	})
	Kit.textStroke(energyLabel, C.stroke, 2.5)
	local caption = Kit.text({
		Name = "Caption",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 10, 0, 2),
		Size = UDim2.fromOffset(160, 16),
		Text = "💨 HUSS ENERGY",
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.energy,
		Parent = energyBar,
	})
	Kit.textStroke(caption, C.stroke, 2)

	-- Training strip: the zone you are in, the lock-in meter, and what a HUSS is worth right now.
	trainStrip = Kit.frame({
		Name = "TrainingStrip",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 68),
		Size = UDim2.fromOffset(470, 30),
		Visible = false,
		Parent = hudLayer,
	})
	trainPill = Kit.frame({ Name = "Zone", Size = UDim2.fromOffset(180, 30), BackgroundColor3 = Color3.new(1, 1, 1), Parent = trainStrip })
	Kit.corner(trainPill, 10)
	Kit.stroke(trainPill, C.stroke, 2.5)
	trainTint = Kit.gradient(trainPill, C.orange, C.orangeDark, 90)
	trainName = Kit.text({
		Name = "Label",
		Position = UDim2.fromOffset(8, 0),
		Size = UDim2.new(1, -16, 1, 0),
		Font = Theme.fontComic,
		Text = "",
		TextSize = 21,
		TextScaled = true,
		Parent = trainPill,
	})
	Kit.make("UITextSizeConstraint", { MaxTextSize = 21, MinTextSize = 11, Parent = trainName })
	Kit.textStroke(trainName, C.stroke, 2.5)
	focusBar = Kit.frame({
		Name = "Meter",
		Position = UDim2.fromOffset(190, 5),
		Size = UDim2.fromOffset(196, 20),
		BackgroundColor3 = C.bg,
		Parent = trainStrip,
	})
	Kit.corner(focusBar, 9)
	Kit.stroke(focusBar, C.stroke, 2.5)
	focusFill = Kit.frame({
		Name = "Fill",
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.new(0, 0, 1, -6),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = focusBar,
	})
	Kit.corner(focusFill, 6)
	focusGradient = Kit.gradient(focusFill, Color3.fromRGB(255, 255, 255), C.energy, 0)
	focusLabel = Kit.text({
		Name = "Mult",
		Position = UDim2.fromOffset(394, 0),
		Size = UDim2.fromOffset(76, 30),
		Font = Theme.fontComic,
		TextSize = 30,
		Text = "x1",
		TextColor3 = C.energy,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = trainStrip,
	})
	Kit.textStroke(focusLabel, C.stroke, 2.5)
	trainLocked = Kit.text({
		Name = "Locked",
		Position = UDim2.fromOffset(190, 0),
		Size = UDim2.fromOffset(280, 30),
		Font = Theme.fontBody,
		TextSize = 14,
		Text = "",
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Visible = false,
		Parent = trainStrip,
	})
	Kit.textStroke(trainLocked, C.stroke, 2)
	local captionPill = Kit.pill({ Name = "Caption", Text = "", Color = C.bg, TextColor = Color3.fromRGB(214, 222, 246), TextSize = 13, Height = 20, Parent = trainStrip })
	captionPill.AnchorPoint = Vector2.new(0.5, 0)
	captionPill.Position = UDim2.new(0.5, 0, 1, 4)
	captionPill.BackgroundTransparency = 0.12
	captionPill.Label.Font = Theme.fontBody
	trainCaption = captionPill.Label
end

local function buildPower()
	local pill = Kit.frame({
		Name = "PowerPill",
		Position = UDim2.fromOffset(16, 16),
		Size = UDim2.fromOffset(214, 46),
		BackgroundColor3 = C.panel,
		Parent = hudLayer,
	})
	Kit.corner(pill, 14)
	Kit.stroke(pill, C.stroke, 3)
	Kit.text({
		Name = "Icon",
		Position = UDim2.fromOffset(8, 0),
		Size = UDim2.fromOffset(34, 46),
		Text = "⚡",
		TextSize = 26,
		Parent = pill,
	})
	powerLabel = Kit.text({
		Name = "Value",
		Position = UDim2.fromOffset(44, 0),
		Size = UDim2.new(1, -54, 1, 0),
		Font = Theme.fontNumber,
		TextSize = 24,
		Text = "0",
		TextColor3 = C.power,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = pill,
	})
	Kit.textStroke(powerLabel, C.stroke, 2.5)
	local caption = Kit.text({
		Name = "Caption",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 10, 0, 2),
		Size = UDim2.fromOffset(160, 16),
		Text = "HUSS POWER",
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.power,
		Parent = pill,
	})
	Kit.textStroke(caption, C.stroke, 2)

	local rank = Kit.frame({
		Name = "Rank",
		Position = UDim2.fromOffset(16, 68),
		Size = UDim2.fromOffset(214, 30),
		BackgroundColor3 = C.panel,
		Parent = hudLayer,
	})
	Kit.corner(rank, 10)
	Kit.stroke(rank, C.stroke, 2.5)
	rankFill = Kit.frame({
		Name = "Fill",
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.new(0, 0, 1, -6),
		BackgroundColor3 = C.panelLighter,
		Parent = rank,
	})
	Kit.corner(rankFill, 7)
	rankLabel = Kit.text({
		Name = "Label",
		Size = UDim2.fromScale(1, 1),
		Font = Theme.fontComic,
		TextSize = 19,
		Text = "BENCHWARMER",
		ZIndex = 2,
		Parent = rank,
	})
	Kit.textStroke(rankLabel, C.stroke, 2)

	chipHolder = Kit.frame({
		Name = "Chips",
		Position = UDim2.fromOffset(16, 104),
		Size = UDim2.fromOffset(300, 26),
		Parent = hudLayer,
	})
	Kit.list(chipHolder, Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
end

local MENU = {
	{ name = "upgrades", icon = "⬆️", label = "UPGRADES", color = C.green },
	{ name = "balls", icon = "🏀", label = "BALLS", color = C.orange },
	{ name = "moves", icon = "🌀", label = "MOVES", color = C.purple },
	{ name = "venues", icon = "🗺️", label = "VENUES", color = C.power },
	{ name = "lockin", icon = "🔒", label = "LOCK IN", color = C.red },
	{ name = "more", icon = "🎁", label = "REWARDS", color = C.pink },
}

local function buildMenu()
	local holder = Kit.frame({
		Name = "Menu",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, -44),
		Size = UDim2.fromOffset(156, math.ceil(#MENU / 2) * 82),
		Parent = hudLayer,
	})
	menuHolder = holder
	-- Two columns: short enough to clear the top-right corner and the HUSS button. On touch
	-- screens it moves up, because the right edge is shared with the HUSS and jump buttons.
	menuGrid = Instance.new("UIGridLayout")
	menuGrid.CellSize = UDim2.fromOffset(74, 74)
	menuGrid.CellPadding = UDim2.fromOffset(8, 8)
	menuGrid.FillDirection = Enum.FillDirection.Horizontal
	menuGrid.FillDirectionMaxCells = 2
	menuGrid.HorizontalAlignment = Enum.HorizontalAlignment.Right
	menuGrid.VerticalAlignment = Enum.VerticalAlignment.Top
	menuGrid.SortOrder = Enum.SortOrder.LayoutOrder
	menuGrid.Parent = holder
	for index, entry in MENU do
		local button = Kit.button({
			Name = "Menu_" .. entry.name,
			Size = UDim2.fromOffset(74, 74),
			Color = C.panelLight,
			Text = entry.icon,
			TextSize = 32,
			TextStroke = false,
			Radius = 18,
			LayoutOrder = index,
			Parent = holder,
		}, function()
			if Hud.onMenu then
				Hud.onMenu(entry.name)
			end
		end)
		button.Label.Position = UDim2.fromScale(0.5, 0.42)
		local caption = Kit.text({
			Name = "Caption",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -4),
			Size = UDim2.new(1, 8, 0, 14),
			Text = entry.label,
			TextSize = 12,
			TextColor3 = entry.color,
			ZIndex = 3,
			Parent = button,
		})
		Kit.textStroke(caption, C.stroke, 2)
		local dot = Kit.frame({
			Name = "Dot",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 6, 0, -6),
			Size = UDim2.fromOffset(22, 22),
			BackgroundColor3 = C.red,
			Visible = false,
			ZIndex = 4,
			Parent = button,
		})
		Kit.round(dot)
		Kit.stroke(dot, C.stroke, 2.5)
		Kit.text({ Size = UDim2.fromScale(1, 1), Text = "!", TextSize = 16, Font = Theme.fontNumber, ZIndex = 5, Parent = dot })
		menuButtons[entry.name] = button
		menuDots[entry.name] = dot
	end
end

local function buildActionButtons()
	hussButton = Kit.make("TextButton", {
		Name = "HussButton",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -30, 1, -30),
		Size = UDim2.fromOffset(156, 156),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Parent = hudLayer,
	})
	Kit.round(hussButton)
	Kit.stroke(hussButton, C.stroke, 5)
	Kit.gradient(hussButton, C.orange, C.orangeDark, 90)
	local hussText = Kit.text({
		Name = "Label",
		Size = UDim2.fromScale(1, 0.62),
		Position = UDim2.fromScale(0, 0.16),
		Font = Theme.fontComic,
		Text = "HUSS",
		TextSize = 60,
		Parent = hussButton,
	})
	Kit.textStroke(hussText, C.stroke, 4)
	Kit.text({
		Name = "Sub",
		Size = UDim2.fromScale(1, 0.2),
		Position = UDim2.fromScale(0, 0.68),
		Text = "TAP / HOLD",
		TextSize = 14,
		TextTransparency = 0.15,
		Parent = hussButton,
	})
	local scale = Kit.scaleOf(hussButton)
	local pressing = false
	hussButton.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if not pressing then
				pressing = true
				HussController.holdBegin()
				Kit.tween(scale, 0.06, { Scale = 0.9 })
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

	showButton = Kit.button({
		Name = "ShowOffButton",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -34),
		Size = UDim2.fromOffset(380, 96),
		Color = C.pink,
		Font = Theme.fontComic,
		Text = "🏀 SHOW OFF!",
		TextSize = 46,
		Radius = 22,
		StrokeThickness = 5,
		Parent = hudLayer,
	}, function()
		if Hud.onShowOffPressed then
			Hud.onShowOffPressed()
		end
	end)
	Kit.gradient(showButton, Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 190, 150), 90)
	showButton.Label.Size = UDim2.new(1, -8, 0.62, 0)
	showButton.Label.Position = UDim2.fromScale(0.5, 0.38)
	showSub = Kit.text({
		Name = "Sub",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(1, -16, 0, 22),
		Font = Theme.fontBody,
		Text = "",
		TextSize = 16,
		ZIndex = 3,
		Parent = showButton,
	})
	Kit.textStroke(showSub, C.stroke, 2)
	showSub.TextScaled = true
	Kit.make("UITextSizeConstraint", { MaxTextSize = 16, MinTextSize = 10, Parent = showSub })
	showButton.Visible = false

	hintLabel = Kit.text({
		Name = "Hint",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -150),
		Size = UDim2.fromOffset(760, 44),
		Font = Theme.fontComic,
		Text = "",
		TextSize = 34,
		TextColor3 = Color3.fromRGB(255, 240, 200),
		Visible = false,
		Parent = hudLayer,
	})
	Kit.textStroke(hintLabel, C.stroke, 3.5)
end

-- Orange glow creeping in from the screen edges while the lock-in meter is high.
local function buildVignette()
	vignette = Kit.frame({ Name = "LockInVignette", Size = UDim2.fromScale(1, 1), ZIndex = 0, Parent = hudLayer })
	for _, side in {
		{ UDim2.new(1, 0, 0, 150), UDim2.new(), Vector2.zero, 90 },
		{ UDim2.new(1, 0, 0, 150), UDim2.fromScale(0, 1), Vector2.new(0, 1), -90 },
		{ UDim2.new(0, 190, 1, 0), UDim2.new(), Vector2.zero, 0 },
		{ UDim2.new(0, 190, 1, 0), UDim2.fromScale(1, 0), Vector2.new(1, 0), 180 },
	} do
		local edge = Kit.frame({ Size = side[1], Position = side[2], AnchorPoint = side[3], BackgroundColor3 = C.orange, BackgroundTransparency = 1, ZIndex = 0, Parent = vignette })
		edge.BackgroundTransparency = 0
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

local function buildOverlay()
	letterTop = Kit.frame({ Name = "LetterTop", Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), Parent = overlayLayer })
	letterBottom = Kit.frame({ Name = "LetterBottom", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), Parent = overlayLayer })
	titleSlam = Kit.text({
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 84),
		Size = UDim2.fromOffset(900, 90),
		Font = Theme.fontComic,
		Text = "",
		TextSize = 84,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		Visible = false,
		Parent = overlayLayer,
	})
	titleStroke = Kit.textStroke(titleSlam, C.orangeDark, 6)
	inspireLabel = Kit.text({
		Name = "Inspired",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -96),
		Size = UDim2.fromOffset(900, 70),
		Font = Theme.fontComic,
		Text = "",
		TextSize = 60,
		TextColor3 = C.power,
		Visible = false,
		Parent = overlayLayer,
	})
	Kit.textStroke(inspireLabel, C.stroke, 5)
	cheerButton = Kit.button({
		Name = "CheerButton",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -150),
		Size = UDim2.fromOffset(300, 84),
		Color = C.power,
		Font = Theme.fontComic,
		Text = "🔥 HYPE THEM UP!",
		TextSize = 34,
		Radius = 20,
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
		local label = Kit.text({ Name = "Pop", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(320, 80), Font = Theme.fontComic, Parent = popLayer })
		local stroke = Kit.textStroke(label, C.stroke, 3)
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
	local scale = root.UIScale.Scale
	return Vector2.new(point.X / scale, point.Y / scale)
end

-- Floating text. position is in HUD (pre-scale) pixels.
function Hud.pop(text: string, color: Color3, size: number, position: Vector2, options)
	options = options or {}
	local pop = getPop()
	pop.token += 1
	local token = pop.token
	local label = pop.label
	label.Text = text
	label.TextColor3 = color
	label.TextSize = size
	label.Rotation = options.rotation or 0
	label.TextTransparency = 0
	label.Position = UDim2.fromOffset(position.X, position.Y)
	label.Visible = true
	pop.stroke.Transparency = 0
	pop.stroke.Color = options.strokeColor or C.stroke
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
local HUSS_SIZES = { 40, 52, 84 }

local function onTapped(gain: number, triple: boolean, beat: number)
	local point = characterScreenPoint(1.2)
	if not point then
		local size = root.AbsoluteSize / root.UIScale.Scale
		point = Vector2.new(size.X * 0.5, size.Y * 0.45)
	end
	local side = (math.random() < 0.5) and -1 or 1
	Hud.pop(triple and "HUSS!" or "HUSS", HUSS_COLORS[beat], HUSS_SIZES[beat], point + Vector2.new(side * math.random(70, 150), math.random(-40, 20)), {
		rotation = math.random(-16, 16),
		rise = triple and 60 or 40,
		life = triple and 0.75 or 0.5,
		drift = side * 24,
		punch = true,
		strokeColor = triple and C.orangeDark or C.stroke,
	})
	Hud.pop("+" .. Format.number(gain), triple and C.power or C.energy, triple and 30 or 24, point + Vector2.new(math.random(-36, 36), -66), {
		rise = 80,
		life = 0.8,
	})
	if triple then
		VFX.fovPunch(1.6)
		Kit.pop(hussButton, 0.1, 0.2)
	end
	Kit.pop(energyBar, triple and 0.05 or 0.02, 0.15)
end

-- Training strip ------------------------------------------------------------------------------------
local function titleCase(text: string): string
	return (string.gsub(string.lower(text), "(%a)([%w']*)", function(first, rest)
		return string.upper(first) .. rest
	end))
end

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
		trainTint.Color = ColorSequence.new(Kit.lighter(zone.color, 0.12), Kit.darker(zone.color, 0.3))
		trainName.Text = zone.icon .. " " .. zone.name
	else
		trainTint.Color = ColorSequence.new(C.disabled, Kit.darker(C.disabled, 0.25))
		trainName.Text = "🔒 " .. zone.name
		trainLocked.Text = string.format("x%s HUSS Energy here once you %s", tostring(zone.energyMult), string.lower(string.sub(TrainingZones.requirementText(zone), 1, 1)) .. string.sub(TrainingZones.requirementText(zone), 2))
		trainCaption.Text = "You can still HUSS here, at x1"
	end
	focusBar.Visible = unlocked
	focusLabel.Visible = unlocked
	trainLocked.Visible = not unlocked
	trainStrip.Visible = not Hud.cinematic
	-- Drop in from behind the energy bar.
	trainStrip.Position = UDim2.new(0.5, 0, 0, 46)
	Kit.tween(trainStrip, 0.26, { Position = UDim2.new(0.5, 0, 0, 68) }, Enum.EasingStyle.Back)
	Kit.pop(trainPill, 0.16, 0.3)
end

-- The meter just filled.
function Hud.trainingLockedIn()
	Kit.pop(focusLabel, 0.3, 0.3)
	Kit.pop(focusBar, 0.06, 0.25)
end

-- Per frame: the meter, the multiplier and the caption under them.
local function updateTraining(derived)
	local focus = State.get("focus") or 0
	local zone = Hud.trainingZone
	local showing = zone ~= nil or focus > 0.02 or os.clock() < trainShownUntil
	if not showing or Hud.cinematic then
		trainStrip.Visible = false
		return focus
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
	focusFill.Size = UDim2.new(focus, -6 * focus, 1, -6)
	focusFill.Visible = focus > 0.01
	focusLabel.Text = Format.mult(math.floor(mult * 100 + 0.5) / 100)
	local hot = focus >= 0.99
	if hot ~= trainHot then
		trainHot = hot
		focusGradient.Color = hot and ColorSequence.new(C.power, C.orange) or ColorSequence.new(Color3.fromRGB(255, 255, 255), C.energy)
		focusLabel.TextColor3 = hot and C.power or C.energy
	end
	if not zone then
		trainCaption.Text = "Left the training zone  ·  back to x1"
	elseif hot then
		trainCaption.Text = string.format("🔥 LOCKED IN  ·  every HUSS is worth %s", Format.mult(cap))
	else
		trainCaption.Text = string.format("HUSS to lock in  ·  up to %s HUSS Energy in the %s", Format.mult(cap), titleCase(zone.name))
	end
	return focus
end

-- Toasts and banners ---------------------------------------------------------------------------------
function Hud.toast(text: string, tone: string?)
	local color = tone == "warn" and C.red or (tone == "good" and C.green or C.panelLight)
	local toast = Kit.frame({
		Name = "Toast",
		Size = UDim2.fromOffset(560, 40),
		BackgroundColor3 = color,
		Parent = toastLayer,
	})
	Kit.corner(toast, 12)
	Kit.stroke(toast, C.stroke, 3)
	local label = Kit.text({ Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(10, 0), Text = text, TextSize = 19, TextWrapped = true, Parent = toast })
	Kit.textStroke(label, C.stroke, 2)
	Kit.pop(toast, 0.12, 0.25)
	task.delay(3.2, function()
		Kit.tween(toast, 0.25, { BackgroundTransparency = 1 })
		Kit.tween(label, 0.25, { TextTransparency = 1 })
		task.wait(0.26)
		toast:Destroy()
	end)
end

-- Big centre-screen announcement.
function Hud.banner(title: string, subtitle: string?, color: Color3?, duration: number?)
	local holder = Kit.frame({
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.fromOffset(1000, 150),
		ZIndex = 20,
		Parent = overlayLayer,
	})
	local main = Kit.text({ Size = UDim2.new(1, 0, 0, 96), Font = Theme.fontComic, Text = title, TextSize = 88, TextColor3 = color or C.power, ZIndex = 20, Parent = holder })
	Kit.textStroke(main, C.stroke, 6)
	local sub
	if subtitle then
		sub = Kit.text({ Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 100), Font = Theme.font, Text = subtitle, TextSize = 28, ZIndex = 20, Parent = holder })
		Kit.textStroke(sub, C.stroke, 3)
	end
	local scale = Kit.scaleOf(holder)
	scale.Scale = 2.4
	Kit.tween(scale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(duration or 2.6, function()
		Kit.tween(main, 0.35, { TextTransparency = 1 })
		if sub then
			Kit.tween(sub, 0.35, { TextTransparency = 1 })
		end
		Kit.tween(scale, 0.35, { Scale = 1.25 })
		task.wait(0.4)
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
	hintText = text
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

local function setChip(key: string, text: string?, color: Color3?)
	local chip = chips[key]
	if not text then
		if chip then
			chip:Destroy()
			chips[key] = nil
		end
		return
	end
	if not chip then
		chip = Kit.frame({ Name = "Chip", Size = UDim2.fromOffset(120, 26), BackgroundColor3 = color or C.panelLight, AutomaticSize = Enum.AutomaticSize.X, Parent = chipHolder })
		Kit.corner(chip, 9)
		Kit.stroke(chip, C.stroke, 2.5)
		local label = Kit.text({ Name = "Label", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = 15, Parent = chip })
		Kit.padding(label, 9, 0, 9, 0)
		Kit.textStroke(label, C.stroke, 2)
		chips[key] = chip
	end
	chip.Label.Text = text
end

local function refreshEnergy()
	local derived = State.derived()
	if not derived then
		return
	end
	local energy = State.get("energy")
	local ratio = math.clamp(energy / derived.capacity, 0, 1)
	energyFill.Size = UDim2.fromScale(ratio, 1)
	local full = ratio >= 0.999
	local gradient = energyFill:FindFirstChildOfClass("UIGradient")
	if full then
		gradient.Color = ColorSequence.new(C.power, C.orange)
		energyLabel.Text = Hud.inShowZone and "FULL!  SHOW OFF NOW!" or "FULL!  GO SHOW OFF  >>"
	else
		gradient.Color = ColorSequence.new(C.energy, C.energyDark)
		energyLabel.Text = Format.number(energy) .. " / " .. Format.number(derived.capacity)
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
	rankFill.Size = UDim2.new(progress, -6 * progress, 1, -6)
	rankFill.BackgroundColor3 = rank.color:Lerp(C.panel, 0.55)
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
		Kit.setButtonEnabled(showButton, true, C.disabled)
		Kit.setButtonText(showButton, "🔒 GUEST LIST ONLY")
		showSub.Text = string.format("%s to perform at %s%s", Venues.requirementText(venue), venue.name, counter and ("   ·   " .. counter) or "")
		return
	end
	local energy = State.get("energy")
	local enough = energy >= derived.capacity * Config.SHOWOFF_MIN_FRACTION
	if enough then
		local preview = Formulas.previewShow(derived, energy, venue)
		local best = Venues.best(State.data)
		Kit.setButtonEnabled(showButton, true, C.pink)
		Kit.setButtonText(showButton, "🏀 SHOW OFF!")
		showSub.Text = string.format(
			"+%s ⚡   ·   inspire %d %s%s%s%s",
			Format.number(preview.payout),
			preview.inspired,
			venue.crowdNoun,
			venue.powerMult > 1 and string.format("   ·   %s x%s", venue.name, tostring(venue.powerMult)) or "",
			preview.full and "   ·   FULL SEND!" or "",
			best.order > venue.order and string.format("   ·   %s pays x%s", best.name, tostring(best.powerMult)) or ""
		)
	else
		Kit.setButtonEnabled(showButton, false)
		Kit.setButtonText(showButton, "NOT ENOUGH ENERGY")
		showSub.Text = string.format("Fill at least %d%% - go HUSS in a training zone", math.floor(Config.SHOWOFF_MIN_FRACTION * 100))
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
	setChip("energy", energyLeft > 0 and ("💨 x2  " .. Format.duration(energyLeft)) or nil, C.energyDark)
	setChip("power", powerLeft > 0 and ("⚡ x2  " .. Format.duration(powerLeft)) or nil, C.orangeDark)
	local server = State.get("server") or {}
	local serverNow = workspace:GetServerTimeNow()
	local hypeLeft = (server.hypeUntil or 0) - serverNow
	-- Locked-in venues boost the whole server: show the one that counts (or the whole town).
	local eventText
	if server.wholeTown and (server.townUntil or 0) > serverNow then
		eventText = string.format("🔥 WHOLE TOWN LOCKED IN x%s  %s", tostring(Config.WHOLE_TOWN_MULT), Format.duration(server.townUntil - serverNow))
	else
		local bestVenue, bestLeft
		for id, untilTime in server.events or {} do
			local venue = Venues.get(id)
			local left = untilTime - serverNow
			if venue and left > 0 and (not bestVenue or venue.eventMult > bestVenue.eventMult) then
				bestVenue, bestLeft = venue, left
			end
		end
		if bestVenue then
			eventText = string.format("🔥 %s LOCKED IN x%s  %s", bestVenue.name, tostring(bestVenue.eventMult), Format.duration(bestLeft))
		end
	end
	setChip("town", eventText, C.orange)
	setChip("hype", hypeLeft > 0 and ("📣 SERVER HYPE x" .. Config.SERVER_HYPE_MULT .. "  " .. Format.duration(hypeLeft)) or nil, C.pink)
	local rebirths = State.get("rebirths") or 0
	setChip("rebirth", rebirths > 0 and ("🔒 x" .. Format.number(Formulas.rebirthMult(rebirths))) or nil, C.red)
	setChip("volatile", State.get("volatile") and "TEST SESSION - NOT SAVED" or nil, C.disabled)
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
	local uiScale = Instance.new("UIScale")
	uiScale.Name = "UIScale"
	uiScale.Parent = root
	hudLayer = Kit.frame({ Name = "Hud", Size = UDim2.fromScale(1, 1), Parent = root })
	popLayer = Kit.frame({ Name = "Pops", Size = UDim2.fromScale(1, 1), ZIndex = 8, Parent = root })
	toastLayer = Kit.frame({ Name = "Toasts", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 128), Size = UDim2.fromOffset(600, 300), ZIndex = 40, Parent = root })
	Kit.list(toastLayer, Enum.FillDirection.Vertical, 8)
	overlayLayer = Kit.frame({ Name = "Overlay", Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = root })

	buildVignette()
	buildBars()
	buildPower()
	buildMenu()
	buildActionButtons()
	buildOverlay()
	gui.Parent = playerGui

	local function rescale()
		local camera = workspace.CurrentCamera
		local size = camera and camera.ViewportSize or Vector2.new(1280, 720)
		local scale = math.clamp(math.min(size.X / 1280, size.Y / 720), 0.5, 1.5)
		uiScale.Scale = scale
		-- UIScale shrinks the root too, so grow it back to cover the whole screen.
		root.Size = UDim2.fromScale(1 / scale, 1 / scale)
	end
	rescale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end
	-- Touch devices get the big thumb button; mouse users can click anywhere (or press F).
	local function refreshInputHints()
		local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
		if Hud.forceTouch ~= nil then
			touch = Hud.forceTouch -- Studio tests: lay the HUD out as a phone would
		end
		hussButton.Sub.Text = touch and "TAP / HOLD" or "CLICK / HOLD  [F]"
		-- On touch screens Roblox's jump button owns the bottom-right corner: the HUSS button sits
		-- just above it and the menu folds into two columns above that.
		hussButton.Position = touch and UDim2.new(1, -40, 1, -258) or UDim2.new(1, -30, 1, -30)
		menuHolder.AnchorPoint = touch and Vector2.new(1, 0) or Vector2.new(1, 0.5)
		menuHolder.Position = touch and UDim2.new(1, -14, 0, 58) or UDim2.new(1, -14, 0.5, -44)
		Hud.touchLayout = touch
	end
	refreshInputHints()
	Hud.refreshInputHints = refreshInputHints
	UserInputService.LastInputTypeChanged:Connect(refreshInputHints)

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
			Kit.pop(powerLabel, 0.14, 0.25)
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
			Kit.pop(energyBar, 0.08, 0.2)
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
			-- Pulse the bar when full.
			if State.get("energy") >= derived.capacity then
				local pulse = 1 + math.sin(os.clock() * 7) * 0.025
				Kit.scaleOf(energyBar).Scale = pulse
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
