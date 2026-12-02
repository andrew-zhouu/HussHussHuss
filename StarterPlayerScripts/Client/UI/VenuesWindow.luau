-- VENUES in the Glaze mode (UI Overhaul 2.0, Stage 3B; boards `venues`, `venues-early`): one card per
-- venue with a banner built from the venue's colour (gradients, a ray burst, lights, two buildings, the
-- floor) and its icon, the HUSS Power multiplier loud, the lock-it-in chip, and its state: OPEN TO
-- EVERYONE or ON THE LIST, YOU ARE HERE or GUIDE ME (GUIDING while it guides), or what it takes to get on
-- the list with its progress; the MORE ON THE WAY card; the training zones as the smaller row. GUIDE ME
-- does what it does today (VenueUI.track, then the window closes; pressed again while guiding, it
-- stops). It calls no server action.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Shared.Format)
local TrainingZones = require(ReplicatedStorage.Shared.TrainingZones)
local Venues = require(ReplicatedStorage.Shared.Venues)
local State = require(script.Parent.Parent.State)
local Glaze = require(script.Parent.Glaze)
local GlazeScreen = require(script.Parent.GlazeScreen)
local Kit = require(script.Parent.Kit)
local Panels = require(script.Parent.Panels)
local Theme = require(script.Parent.Theme)
local VenueUI = require(script.Parent.VenueUI)

local VenuesWindow = {}

local GW = Theme.glazeWindow
local INK = Theme.ink
local WHITE = Color3.new(1, 1, 1)

-- The board's geometry (menus.css `.vn`, `.zn`), design pixels inside the window.
local STYLE = {
	rule = { x = 430, y = 30, text = 13 },
	venue = { top = 84, width = 360, height = 316, step = 380, banner = 124, icon = 112, name = 30, kind = 13, chip = 28, chipText = 13.5, row = 246, rowHeight = 44, guide = 146, guideText = 21, mult = 44, multNote = 11, req = 11, bar = 22, barText = 13 },
	zonesHead = { y = 416 },
	zone = { top = 454, width = 551, height = 120, step = 571, tile = 80, name = 25, line = 12, energy = 34, energyText = 22, rowY = 70, rowHeight = 38, plateText = 13, guide = 138, guideText = 18 },
	-- The buildings on each banner (left or right, width share, height, lit windows): the boards'.
	buildings = {
		party = { { "left", 0.08, 0.24, 46, { { 10, 10 }, { 30, 10 }, { 50, 10 }, { 10, 28 }, { 50, 28 } } }, { "right", 0.07, 0.26, 58, { { 14, 26 }, { 36, 26 }, { 58, 26 }, { 14, 42 }, { 58, 42 } } } },
		default = { { "left", 0.05, 0.22, 74, { { 10, 10 }, { 30, 10 }, { 50, 10 }, { 10, 28 }, { 30, 28 }, { 50, 46 }, { 10, 46 } } }, { "right", 0.05, 0.24, 60, { { 12, 10 }, { 34, 10 }, { 56, 10 }, { 12, 28 }, { 56, 28 }, { 34, 44 } } } },
	},
	lights = { { 0.14, 0.22, 7 }, { 0.78, 0.14, 5 }, { 0.30, 0.10, 4 }, { 0.64, 0.30, 6 }, { 0.88, 0.40, 4 }, { 0.08, 0.44, 4 }, { 0.48, 0.08, 5 } },
	zoneTile = { court = "orange", alley = "gold" },
}

local function layout(compact: boolean)
	return { window = Vector2.new(1184, compact and 624 or 604), drop = compact and 0 or 20 }
end
local LAYOUTS = { wide = layout(false), compact = layout(true) }

-- The banner: the venue's colour in three stops, a ray burst behind its icon, lights in the sky, two
-- buildings and the floor. (The board's radial masks are not in the engine: the rays are the kit's
-- ray image, faint, clipped by the banner's rounded box.)
local function banner(parent: GuiObject, venue, width: number, z: number)
	local holder = Kit.frame({ Name = "Banner", Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(width, STYLE.venue.banner), ZIndex = z, Parent = parent })
	local group = Kit.make("CanvasGroup", { Name = "Scene", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z, Parent = holder })
	Kit.corner(group, 12)
	local sky = Instance.new("UIGradient")
	sky.Rotation = 90
	sky.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Kit.lighter(venue.color, 0.55)), ColorSequenceKeypoint.new(0.6, venue.color), ColorSequenceKeypoint.new(1, Kit.darker(venue.color, 0.4)) })
	sky.Parent = group
	local rays = Kit.icon("fx_rays", { Name = "Rays", Size = 300, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Color = WHITE, ZIndex = z, Parent = group })
	rays.ImageTransparency = 0.5
	for _, light in STYLE.lights do
		local dot = Kit.frame({ Name = "Light", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(light[1], light[2]), Size = UDim2.fromOffset(light[3], light[3]), BackgroundColor3 = WHITE, BackgroundTransparency = 0.3, ZIndex = z, Parent = group })
		Kit.corner(dot, UDim.new(0.5, 0))
	end
	for _, b in STYLE.buildings[venue.id] or STYLE.buildings.default do
		local left = b[1] == "left"
		local building = Kit.frame({ Name = "Building", AnchorPoint = Vector2.new(left and 0 or 1, 1), Position = UDim2.new(left and b[2] or 1 - b[2], 0, 1, -14), Size = UDim2.new(b[3], 0, 0, b[4]), BackgroundColor3 = INK, BackgroundTransparency = 0.66, ZIndex = z, Parent = group })
		Kit.stroke(building, INK, 3, 0.45)
		for _, spot in b[5] do
			local window = Kit.frame({ Name = "Window", Position = UDim2.fromOffset(spot[1], spot[2]), Size = UDim2.fromOffset(9, 9), BackgroundColor3 = Color3.fromRGB(255, 248, 200), BackgroundTransparency = 0.15, ZIndex = z, Parent = building })
			Kit.corner(window, 2)
		end
	end
	local floor = Kit.frame({ Name = "Floor", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -26), Size = UDim2.new(1, 20, 0, 52), BackgroundColor3 = WHITE, ZIndex = z, Parent = group })
	Kit.corner(floor, UDim.new(0.5, 0))
	Kit.stroke(floor, INK, 4)
	local fg = Instance.new("UIGradient")
	fg.Rotation = 90
	fg.Color = ColorSequence.new(Kit.lighter(venue.color, 0.3), Kit.darker(venue.color, 0.12))
	fg.Parent = floor
	-- A locked venue's banner is duller (the board's desaturation, as a grey veil).
	local veil = Kit.frame({ Name = "Veil", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(150, 150, 170), BackgroundTransparency = 1, ZIndex = z, Parent = group })
	local outline = Kit.frame({ Name = "Outline", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), ZIndex = z + 1, Parent = holder })
	Kit.corner(outline, 12)
	Kit.stroke(outline, INK, 4)
	Kit.icon(venue.icon, { Name = "Big", Size = STYLE.venue.icon, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6 - 2), ZIndex = z + 2, Parent = holder })
	return holder, veil
end

local function guideButton(name: string, parent: GuiObject, width: number, height: number, lip: number, text: number, z: number, target)
	-- The ticket leans out of the left end (the board's), the words take the rest of the face.
	local icon = height - 6
	return Kit.chunky({ Name = name, Size = UDim2.fromOffset(width - 8, height - 8 + lip), Color = "blue", Font = Theme.fontDisplay, Icon = "venues", IconSize = icon, IconPosition = UDim2.new(0, icon / 2 - 8, 0.5, -lip / 2 - 2), LabelPosition = UDim2.new(0.5, icon / 2 - 8, 0.5, -lip / 2 + 2), LabelSize = UDim2.new(1, -icon + 8, 1, -lip), Text = "GUIDE ME", TextSize = text, Radius = 12, Lip = lip, ZIndex = z, Parent = parent }, function()
		VenuesWindow.guide(target)
	end)
end

-- A venue's state plate shares its row with YOU ARE HERE or GUIDE ME: its words at their size, or smaller until they
-- fit beside its icon (QA, 2026-12-01: a phone's OPEN TO EVERYONE ran past the plate's edge). Measured from what is
-- drawn (the words' width on screen against the plate's), a step at a time: one smaller while they overflow, one
-- larger, up to their own size, only while that clearly fits (so it never swings between two sizes).
local PLATE_PAD = 3 -- design pixels kept clear inside each end (the outline)
local PLATE_GAP = 7 -- between the icon and the words (Glaze.statePlate)
local PLATE_MIN = 10
local function plateFitter(plate: GuiObject, label: TextLabel, base: number): () -> ()
	local pending = false -- a new size is set and not drawn yet: its width is not known
	local glyph = label.Parent and label.Parent:FindFirstChild("Glyph") :: GuiObject?
	local function fit()
		local k = plate.AbsoluteSize.Y / STYLE.venue.rowHeight
		local width = label.AbsoluteSize.X
		if pending or k <= 0 or width <= 0 or label.Text == "" then
			return
		end
		local icon = (glyph and glyph.Visible) and glyph.AbsoluteSize.X or 0
		local room = plate.AbsoluteSize.X - icon - (PLATE_GAP + 2 * PLATE_PAD) * k
		local size = label.TextSize
		if width > room and size > PLATE_MIN then
			size = math.max(PLATE_MIN, math.min(size - 1, math.floor(size * room / width)))
		elseif size < base and width * (size + 1) / size < room * 0.98 then
			size += 1
		end
		if size ~= label.TextSize then
			pending = true
			label.TextSize = size
			task.delay(0.3, function()
				pending = false
			end)
		end
	end
	label:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		pending = false
		fit()
	end)
	plate:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	return fit
end

local function setGuide(button, guiding: boolean)
	Kit.setChunky(button, { Text = guiding and "GUIDING" or "GUIDE ME", Color = guiding and "orange" or "blue" })
end

local function venueCard(ctx, venue, index: number, slot)
	local S = STYLE.venue
	local z, size = ctx.z, ctx.size
	local face, setTint = Glaze.plate({ Name = "Venue_" .. venue.id, Position = UDim2.fromOffset(24 + (index - 1) * S.step, slot.top), Size = Vector2.new(S.width, S.height), ZIndex = z + 2, Parent = slot.parent })
	local inner = S.width - 8
	local _, veil = banner(face, venue, inner - 8, z + 4)
	local number = Glaze.chip({ Name = "Number", Color = "navy", Text = "VENUE " .. venue.order, TextSize = size(12), Height = 22, Border = 2, PadX = 10, ZIndex = z + 8, Parent = face })
	number.Position = UDim2.fromOffset(14, 14)
	number:FindFirstChildOfClass("UIStroke").Color = WHITE
	-- The multiplier: the loud number (a flat candy read-out: it is not a button).
	local mult = Kit.frame({ Name = "Mult", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 8, 0, 92), Size = UDim2.new(0, 0, 0, 64), AutomaticSize = Enum.AutomaticSize.X, Rotation = 5, BackgroundColor3 = WHITE, ZIndex = z + 9, Parent = face })
	Kit.corner(mult, 18)
	Kit.stroke(mult, INK, 4)
	Kit.glazeShade(mult, Theme.paletteIn("gold", "glaze"))
	local multRow = Kit.frame({ Name = "Row", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z + 9, Parent = mult })
	Kit.list(multRow, Enum.FillDirection.Vertical, -2, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	Kit.padding(multRow, 14, 2, 14, 2)
	Kit.label({ Name = "Value", Size = UDim2.new(0, 0, 0, S.mult), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontDisplay, Text = "x" .. tostring(venue.powerMult), TextSize = S.mult, Stroke = 3, LayoutOrder = 1, ZIndex = z + 9, Parent = multRow })
	Kit.text({ Name = "Note", Size = UDim2.new(0, 0, 0, S.multNote + 2), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontBodyHeavy, Text = "HUSS POWER", TextSize = size(S.multNote), TextColor3 = INK, LayoutOrder = 2, ZIndex = z + 9, Parent = multRow })
	local drop = Kit.frame({ Name = "MultShadow", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 8, 0, 92 + 6), Size = UDim2.new(0, 0, 0, 64), Rotation = 5, BackgroundColor3 = INK, BackgroundTransparency = 0.6, ZIndex = z + 8, Parent = face })
	Kit.corner(drop, 18)
	mult:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		drop.Size = UDim2.new(0, mult.AbsoluteSize.X / math.max(0.01, mult.AbsoluteSize.Y) * 64, 0, 64)
	end)
	Kit.text({ Name = "Name", Position = UDim2.fromOffset(14, 140), Size = UDim2.new(1, -28, 0, S.name + 2), Font = Theme.fontDisplay, Text = venue.name, TextSize = S.name, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 6, Parent = face })
	Kit.text({ Name = "Kind", Position = UDim2.fromOffset(14, 174), Size = UDim2.new(1, -28, 0, size(S.kind) + 2), Font = Theme.fontBody, RichText = true, Text = string.format('%s  ·  <font color="#1B1035">%d %s</font> to convert', venue.kind, venue.npcCount, venue.crowdNoun), TextSize = size(S.kind), TextColor3 = GW.soft, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 6, Parent = face })
	local chip = Glaze.chip({ Name = "LockItIn", Color = "red", Icon = "lockin", IconSize = 22, Text = string.format("LOCK IT IN: x%s FOR EVERYONE", tostring(venue.eventMult)), TextSize = size(S.chipText), Height = S.chip, ZIndex = z + 6, Parent = face })
	chip.Position = UDim2.fromOffset(12, 200)
	-- The state row.
	local row = Kit.frame({ Name = "State", Position = UDim2.fromOffset(12, S.row - 4), Size = UDim2.new(1, -24, 0, S.rowHeight + 6), ZIndex = z + 6, Parent = face })
	local list = Kit.list(row, Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Top)
	list.HorizontalFlex = Enum.UIFlexAlignment.Fill
	local listPlate, listLabel, setListPlate = Glaze.statePlate({ Name = "List", Size = UDim2.new(0, 100, 0, S.rowHeight), Kind = "list", Icon = "check", IconSize = 24, Text = "", TextSize = size(14), ZIndex = z + 6, Parent = row })
	listPlate.LayoutOrder = 1
	local fitList = plateFitter(listPlate, listLabel, size(14))
	local herePlate = Glaze.statePlate({ Name = "Here", Size = UDim2.new(0, 100, 0, S.rowHeight), Kind = "here", Icon = "star", IconSize = 24, Text = "YOU ARE HERE", TextSize = size(14), ZIndex = z + 6, Parent = row })
	herePlate.LayoutOrder = 2
	local req = Kit.frame({ Name = "Requirement", Size = UDim2.new(0, 100, 0, S.rowHeight), LayoutOrder = 1, ZIndex = z + 6, Parent = row })
	local reqText = Kit.text({ Name = "Text", Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 0, size(S.req) + 2), Font = Theme.fontBodyHeavy, Text = "", TextSize = size(S.req), TextColor3 = GW.soft, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 6, Parent = req })
	local setBar, barHolder = Glaze.bar({ Name = "Progress", Position = UDim2.new(0, 0, 0, size(S.req) + 6), Size = Vector2.new(100, S.bar), Color = "gold", TextSize = S.barText, ZIndex = z + 6, Parent = req })
	barHolder.Size = UDim2.new(1, 0, 0, S.bar)
	local guideHolder = Kit.frame({ Name = "GuideSlot", Size = UDim2.fromOffset(S.guide, S.rowHeight + 6), LayoutOrder = 3, ZIndex = z + 6, Parent = row })
	Kit.make("UIFlexItem", { FlexMode = Enum.UIFlexMode.None, Parent = guideHolder })
	local guide = guideButton("Venue_" .. venue.id .. "_Guide", guideHolder, S.guide, S.rowHeight, 7, S.guideText, z + 7, venue)
	guide.Position = UDim2.fromOffset(4, 4)

	local card = {}
	function card.refresh()
		local data = State.data
		local open = Venues.unlocked(venue, data)
		local here = VenueUI.currentVenueId() == venue.id
		setTint(open and nil or "locked")
		veil.BackgroundTransparency = open and 1 or 0.55
		listPlate.Visible = open
		req.Visible = not open
		herePlate.Visible = open and here
		guideHolder.Visible = not (open and here)
		if open then
			setListPlate("list", venue.requirement and "ON THE LIST" or "OPEN TO EVERYONE", "check")
			fitList()
		else
			reqText.Text = string.upper(Venues.requirementText(venue))
			setBar(Venues.requirementProgress(venue, data), Venues.requirementCounter(venue, data) or "")
		end
		setGuide(guide, VenueUI.tracked == venue)
	end
	return card
end

local function soonCard(ctx, index: number, slot)
	local S = STYLE.venue
	local z, size = ctx.z, ctx.size
	local card = Kit.frame({ Name = "ComingSoon", Position = UDim2.fromOffset(24 + (index - 1) * S.step + 4, slot.top + 4), Size = UDim2.fromOffset(S.width - 8, S.height - 8), BackgroundColor3 = Color3.fromRGB(10, 20, 90), BackgroundTransparency = 0.72, ZIndex = z + 2, Parent = slot.parent })
	Kit.corner(card, 18)
	-- The board's dashed white outline: the engine has none, so short dashes (Glaze.statePlate's way).
	local dash = Kit.stroke(card, WHITE, 4)
	local g = Instance.new("UIGradient")
	local keys = {}
	for i = 0, 18 do
		table.insert(keys, NumberSequenceKeypoint.new(i / 18, i % 2 == 0 and 0.45 or 1))
	end
	g.Transparency = NumberSequence.new(keys)
	g.Parent = dash
	Kit.icon("bricks", { Name = "Cone", Size = 100, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 40), ZIndex = z + 3, Parent = card })
	Kit.label({ Name = "Title", Position = UDim2.fromOffset(16, 156), Size = UDim2.new(1, -32, 0, 28), Font = Theme.fontDisplay, Text = "MORE ON THE WAY", TextSize = 24, Stroke = 2.5, ZIndex = z + 3, Parent = card })
	Kit.text({ Name = "Line", Position = UDim2.fromOffset(24, 192), Size = UDim2.new(1, -48, 0, 60), Font = Theme.fontBody, Text = "More venues and training zones are being built past the roadworks on Buzzer Boulevard.", TextSize = size(13), TextWrapped = true, TextColor3 = Color3.fromHex("#E4ECFF"), TextYAlignment = Enum.TextYAlignment.Top, ZIndex = z + 3, Parent = card })
end

local function zoneCard(ctx, zone, index: number, slot)
	local S = STYLE.zone
	local z, size = ctx.z, ctx.size
	local face, setTint = Glaze.plate({ Name = "Zone_" .. zone.id, Position = UDim2.fromOffset(24 + (index - 1) * S.step, slot.top), Size = Vector2.new(S.width, S.height), ZIndex = z + 2, Parent = slot.parent })
	local inner = S.width - 8
	Glaze.tile({ Position = UDim2.fromOffset(8, 10), Size = S.tile, Color = STYLE.zoneTile[zone.id] or "blue", Icon = "ball", ZIndex = z + 4, Parent = face })
	Kit.text({ Name = "Name", Position = UDim2.fromOffset(104, 12), Size = UDim2.fromOffset(280, S.name + 2), Font = Theme.fontDisplay, Text = zone.name, TextSize = S.name, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 4, Parent = face })
	Kit.text({ Name = "Line", Position = UDim2.fromOffset(104, 44), Size = UDim2.new(1, -104 - 10, 0, size(S.line) + 2), Font = Theme.fontBody, Text = zone.blurb, TextSize = size(S.line), TextScaled = ctx.compact, TextColor3 = GW.soft, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 4, Parent = face })
	-- The energy multiplier, top right: the caption, then the cyan read-out.
	local energy = Kit.frame({ Name = "Energy", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 6), Size = UDim2.new(0, 0, 0, S.energy), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z + 4, Parent = face })
	Kit.list(energy, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
	Kit.text({ Name = "Caption", Size = UDim2.fromOffset(54, 28), Font = Theme.fontBodyHeavy, Text = "HUSS\nENERGY", TextSize = size(11), TextColor3 = GW.soft, TextXAlignment = Enum.TextXAlignment.Right, LayoutOrder = 1, ZIndex = z + 4, Parent = energy })
	local readout, value = Glaze.readout({ Color = "cyan", Icon = "energy", IconSize = 28, Text = "", TextSize = S.energyText, Height = S.energy, ZIndex = z + 4, Parent = energy })
	readout.LayoutOrder = 2
	-- The state row: the plate on the left, GUIDE ME (or YOU ARE HERE) on the right.
	local plate, plateLabel, setPlate = Glaze.statePlate({ Name = "State", Position = UDim2.fromOffset(104 + 3, S.rowY - 4 + 3), Size = UDim2.fromOffset(inner - 104 - 10 - S.guide - 10 - 6, S.rowHeight - 6), Kind = "list", Icon = "check", IconSize = 20, Radius = 12, Text = "", TextSize = size(S.plateText), ZIndex = z + 4, Parent = face })
	plateLabel.TextWrapped = true
	local herePlate = Glaze.statePlate({ Name = "Here", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10 - 3, 0, S.rowY - 4 + 3), Size = UDim2.fromOffset(S.guide - 6, S.rowHeight - 6), Kind = "here", Icon = "star", IconSize = 20, Radius = 12, Text = "YOU ARE HERE", TextSize = size(S.plateText), ZIndex = z + 4, Parent = face })
	local guide = guideButton("Zone_" .. zone.id .. "_Guide", face, S.guide, S.rowHeight, 6, S.guideText, z + 5, zone)
	guide.AnchorPoint = Vector2.new(1, 0)
	guide.Position = UDim2.new(1, -10 - 4, 0, S.rowY - 4 + 4)

	local card = {}
	function card.refresh()
		local data = State.data
		local open = TrainingZones.unlocked(zone, data)
		local level = (data.upgrades and data.upgrades.focus) or 0
		local here = VenueUI.currentZoneId() == zone.id
		setTint(open and nil or "locked")
		value.Text = open and Format.mult(TrainingZones.mult(zone, level)) or ("x" .. tostring(zone.energyMult))
		if open then
			setPlate("list", zone.requirement and "YOURS FOR GOOD" or "OPEN TO EVERYONE", "check")
			plateLabel.TextSize = size(S.plateText)
		else
			setPlate("navy", string.upper(TrainingZones.requirementText(zone)), "locked")
			plateLabel.TextSize = size(11.5)
		end
		herePlate.Visible = here
		guide.Visible = not here
		setGuide(guide, VenueUI.tracked == zone)
	end
	return card
end

local function build(ctx)
	local z, size = ctx.z, ctx.size
	local r = STYLE.rule
	Kit.label({ Name = "Rule", Position = UDim2.fromOffset(r.x, r.y), Size = UDim2.new(1, -r.x - 70, 0, size(r.text) + 4), Font = Theme.fontBody, Text = "Anyone can watch anywhere. Get on a venue's list once to perform there for good.", TextSize = size(r.text), TextScaled = ctx.compact, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GW.rule, Stroke = 1.5, ZIndex = z + 2, Parent = ctx.face })
	local cards = {}
	-- A row of cards: on the window when they fit, else in a row that scrolls sideways (a drag on it is
	-- never a press: Windows.swiped), so no venue or zone is ever hidden.
	local function row(name: string, top: number, height: number, count: number, slots: number, step: number)
		if count <= slots then
			return { parent = ctx.face, top = top }
		end
		local pad = 10 -- room for the plates' outlines and drop shadows
		local scroller = Kit.make("ScrollingFrame", {
			Name = name,
			Position = UDim2.fromOffset(0, top - pad),
			Size = UDim2.new(1, 0, 0, height + 2 * pad + Glaze.WINDOW.scrollBar),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			CanvasSize = UDim2.fromOffset(24 + count * step + 4, 0),
			ScrollingDirection = Enum.ScrollingDirection.X,
			ScrollBarThickness = Glaze.WINDOW.scrollBar,
			ScrollBarImageColor3 = GW.rim,
			ElasticBehavior = Enum.ElasticBehavior.Never,
			ZIndex = z + 2,
			Parent = ctx.face,
		})
		return { parent = scroller, top = pad }
	end
	local SLOTS = 3
	local venueCount = #Venues.list
	-- MORE ON THE WAY takes the slot left over, or none.
	local withSoon = venueCount < SLOTS
	local venueRow = row("VenueRow", STYLE.venue.top, STYLE.venue.height, venueCount, SLOTS, STYLE.venue.step)
	for index, venue in Venues.list do
		table.insert(cards, venueCard(ctx, venue, index, venueRow))
	end
	if withSoon then
		soonCard(ctx, venueCount + 1, venueRow)
	end
	Glaze.head({ Position = UDim2.fromOffset(30, STYLE.zonesHead.y), Text = "TRAINING ZONES", Note = "HUSS BY HAND INSIDE ONE TO LOCK IN. ANYWHERE ELSE IS x1.", NoteSize = size(11), ZIndex = z + 2, Parent = ctx.face })
	local zoneRow = row("ZoneRow", STYLE.zone.top, STYLE.zone.height, #TrainingZones.list, 2, STYLE.zone.step)
	for index, zone in TrainingZones.list do
		table.insert(cards, zoneCard(ctx, zone, index, zoneRow))
	end
	local content = {}
	function content.refresh()
		for _, card in cards do
			card.refresh()
		end
	end
	-- Where you stand changes while it is open (YOU ARE HERE): twice a second, as the HUD tracker does.
	ctx.every(0.5, content.refresh)
	function content.info(): string
		local parts = {}
		for _, venue in Venues.list do
			table.insert(parts, string.format("%s %s", venue.id, Venues.unlocked(venue, State.data) and "open" or "locked"))
		end
		return table.concat(parts, ", ") .. (VenueUI.tracked and (", guiding " .. VenueUI.tracked.id) or "")
	end
	return content
end

-- GUIDE ME, as today: guide there and close; pressed while it guides, stop guiding.
function VenuesWindow.guide(target)
	if VenueUI.tracked == target then
		VenueUI.track(nil)
	else
		VenueUI.track(target)
		Panels.close()
	end
end

VenuesWindow.view = { name = "VenuesWindow", title = "VENUES", icon = "venues", color = "orange", layouts = LAYOUTS, build = build }

function VenuesWindow.init()
	GlazeScreen.register("venues", function()
		return VenuesWindow.view
	end)
end

return VenuesWindow
