-- Glaze: the kit's parts for the everyday windows in the Glaze mode (UI Overhaul 2.0, Stage 3B):
-- Upgrades, Shop, Settings, Rewards and Venues (tokens.json `glazeWindows`; the boards' menus.css).
-- The blue candy window, cream plates, candy tiles with an icon breaking out, flat chips and state
-- plates (no lip: they never read as buttons), bars, tabs with the white selected plate, the x1 / x10 /
-- MAX switch, a slider, a switch, the COMING SOON ribbon. Buttons are Kit.chunky's Glaze buttons.
--
-- Sizes are written the way the board writes them: a box including its border (Glaze.box), as in
-- Foil.luau. Colours are Theme.glazeWindow's.

local Foil = require(script.Parent.Foil)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Theme = require(script.Parent.Theme)

local Glaze = {}

local INK = Theme.ink
local WHITE = Color3.new(1, 1, 1)
local GW = Theme.glazeWindow
local G = Theme.glaze

Glaze.box = Foil.box

local function corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = typeof(radius) == "UDim" and radius or UDim.new(0, math.max(0, radius))
	c.Parent = parent
	return c
end

local function gradient(parent, a: Color3, b: Color3, rotation: number?)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(a, b)
	g.Rotation = rotation or 90
	g.Parent = parent
	return g
end

-- The compact layout's type: nothing under 15 there (tokens.json `type.rules`); the wide layout keeps
-- the board's sizes (never under 11).
Glaze.COMPACT_MIN = 15
function Glaze.size(size: number, compact: boolean?): number
	return compact and math.max(size, Glaze.COMPACT_MIN) or size
end

-- ---- the window ---------------------------------------------------------------------------------------
-- The same title tab and close button as the Foil window (Foil.WINDOW's geometry), on the blue candy body.
Glaze.WINDOW = {
	border = 5,
	lip = 12,
	rim = { inset = 4, thickness = 4, transparency = 0.4 },
	stripes = { tile = 68, transparency = 0.93 },
	shadow = { drop = 14, transparency = 0.55 },
	scrollBar = 8,
	wide = {
		radius = 36,
		title = { x = 34, y = -44, height = 66, lip = 10, radius = 26, padLeft = 94, padRight = 34, text = 40, icon = 108, iconAt = Vector2.new(-24, -24), iconTilt = -10 },
		close = { right = -20, top = -22, size = 58, lip = 8, icon = 30 },
	},
	compact = {
		radius = 32,
		title = { x = 30, y = -38, height = 58, lip = 10, radius = 26, padLeft = 80, padRight = 28, text = 34, icon = 92, iconAt = Vector2.new(-20, -20), iconTilt = -10 },
		close = { right = -16, top = -18, size = 66, lip = 8, icon = 34 },
	},
}

-- props: Size (Vector2, as drawn), ContentHeight (the layout's height: more than drawn, the body
-- scrolls), Layout, Title, Icon, TitleColor, CloseName, CloseSize, OnClose, ZIndex, Parent
-- Returns { holder, face (where content goes: a ScrollingFrame when the body scrolls), frame (the
-- window's inside, not scrolling), title, titleTab, icon, close, setSpotlight, setHairline }.
function Glaze.window(props)
	local spec = Glaze.WINDOW
	local layout = spec[props.Layout or "wide"]
	local b, lip = spec.border, spec.lip
	local size: Vector2 = props.Size
	local z = props.ZIndex or 31
	local inner = layout.radius - b
	local holder = Kit.frame({ Name = props.Name or "GlazeWindow", Size = UDim2.fromOffset(size.X, size.Y + lip), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = z, Parent = props.Parent })
	Kit.make("TextButton", { Name = "Catch", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Selectable = false, ZIndex = z, Parent = holder })
	local position, frameSize = Glaze.box(0, 0, size.X, size.Y, b)
	local shadow = Kit.frame({ Name = "Shadow", Position = position + UDim2.fromOffset(0, lip + spec.shadow.drop), Size = frameSize, BackgroundColor3 = G.shadow.color, BackgroundTransparency = spec.shadow.transparency, ZIndex = z, Parent = holder })
	corner(shadow, inner)
	local lipFrame = Kit.frame({ Name = "Lip", Position = position + UDim2.fromOffset(0, lip), Size = frameSize, BackgroundColor3 = GW.lip, ZIndex = z, Parent = holder })
	corner(lipFrame, inner)
	Kit.stroke(lipFrame, INK, b)
	local frame = Kit.frame({ Name = "Face", Position = position, Size = frameSize, BackgroundColor3 = WHITE, ClipsDescendants = false, ZIndex = z + 1, Parent = holder })
	corner(frame, inner)
	Kit.stroke(frame, INK, b)
	local tint = Instance.new("UIGradient")
	tint.Rotation = 90
	tint.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, GW.face[1]), ColorSequenceKeypoint.new(0.55, GW.face[2]), ColorSequenceKeypoint.new(1, GW.face[3]) })
	tint.Parent = frame
	local stripes = Kit.make("ImageLabel", { Name = "Stripes", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = Icons.STRIPES, ImageTransparency = spec.stripes.transparency, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(spec.stripes.tile, spec.stripes.tile), ZIndex = z + 1, Parent = frame })
	corner(stripes, inner)
	local r = spec.rim
	local rim = Kit.frame({ Name = "Rim", Position = UDim2.fromOffset(r.inset / 2, r.inset / 2), Size = UDim2.new(1, -r.inset, 1, -r.inset), ZIndex = z + 1, Parent = frame })
	corner(rim, inner - 2)
	Kit.stroke(rim, GW.rim, r.thickness, r.transparency)
	local bottom = Kit.frame({ Name = "BottomShade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 30, 120), ZIndex = z + 1, Parent = frame })
	corner(bottom, inner)
	local bg = Instance.new("UIGradient")
	bg.Rotation = 90
	local from = 1 - 14 / math.max(60, frameSize.Y.Offset)
	bg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(from - 0.001, 1), NumberSequenceKeypoint.new(from, 0.65), NumberSequenceKeypoint.new(1, 0.65) })
	bg.Parent = bottom

	-- The body: the window's inside, or a scrolling one when the layout is taller than the window.
	local contentHeight = (props.ContentHeight or size.Y) - 2 * b
	local face = frame
	if contentHeight > frameSize.Y.Offset + 1 then
		face = Kit.make("ScrollingFrame", {
			Name = "Body",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			CanvasSize = UDim2.fromOffset(0, contentHeight),
			ScrollBarThickness = spec.scrollBar,
			ScrollBarImageColor3 = GW.rim,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ElasticBehavior = Enum.ElasticBehavior.Never,
			ZIndex = z + 2,
			Parent = frame,
		})
	end

	-- The title tab, its icon, the close button: the same parts as the Foil window's.
	local t = layout.title
	local tabPosition = UDim2.fromOffset(b + t.x + G.outline, b + t.y + G.outline)
	local titleTab = Kit.capsule({ Name = "Title", Position = tabPosition, Size = UDim2.fromOffset(200, t.height - 2 * G.outline + t.lip), Color = props.TitleColor or "orange", Lip = t.lip, Radius = t.radius - G.outline, ZIndex = z + 6, Parent = holder })
	local row = Kit.frame({ Name = "Row", Size = UDim2.new(0, 0, 1, -t.lip), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z + 9, Parent = titleTab })
	Kit.padding(row, t.padLeft, 0, t.padRight, 0)
	local title = Kit.label({ Name = "Text", Size = UDim2.new(0, 0, 1, 4), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontDisplay, Text = props.Title or "", TextSize = t.text, Stroke = 3, ZIndex = z + 9, Parent = row })
	Kit.fitWidth(titleTab, row, 120)
	local icon = Kit.icon(props.Icon or "star", { Name = "Badge", Size = t.icon, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(t.iconAt.X + t.icon / 2, t.iconAt.Y + t.icon / 2), Rotation = t.iconTilt, ZIndex = z + 10, Parent = titleTab })
	local c = layout.close
	local closeSize = props.CloseSize or c.size
	local close = Kit.closeButton({
		Name = props.CloseName or "PanelClose",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(1, -b - c.right - c.size / 2, 0, b + c.top + G.outline - (closeSize - c.size) / 2),
		Size = UDim2.fromOffset(closeSize - 2 * G.outline, closeSize - 2 * G.outline + c.lip),
		-- The X is drawn on it (Kit.cross), a little smaller than the icon it replaces: its outline is its own.
		Cross = math.floor(c.icon * closeSize / c.size * 0.9 + 0.5),
		Lip = c.lip,
		ZIndex = z + 10,
		Parent = holder,
	}, props.OnClose)
	local win = { holder = holder, face = face, frame = frame, title = title, titleTab = titleTab, icon = icon, close = close, layout = layout }
	function win.setSpotlight() end
	function win.setHairline() end
	return win
end

-- ---- plates, tiles, chips --------------------------------------------------------------------------------

-- A cream plate (a card): props Position, Size (the board's box), Radius, Tint (Theme.glazeWindow.cards
-- key or nil), ZIndex, Parent. Returns the face (content goes in it, from its inside) and setTint(key).
Glaze.PLATE = { border = 4, radius = 22, drop = 6, dropTransparency = 0.55, shade = 6 }
function Glaze.plate(props)
	local spec = Glaze.PLATE
	local size: Vector2 = props.Size
	local b = spec.border
	local z = props.ZIndex or 1
	local radius = props.Radius or spec.radius
	local position, frameSize = Glaze.box(0, 0, size.X, size.Y, b)
	local holder = Kit.frame({ Name = props.Name or "Plate", Position = props.Position, Size = UDim2.fromOffset(size.X, size.Y), ZIndex = z, Parent = props.Parent })
	local drop = Kit.frame({ Name = "Drop", Position = position + UDim2.fromOffset(0, spec.drop), Size = frameSize, BackgroundColor3 = Color3.fromRGB(8, 16, 80), BackgroundTransparency = spec.dropTransparency, ZIndex = z, Parent = holder })
	corner(drop, radius)
	local face = Kit.frame({ Name = "Face", Position = position, Size = frameSize, BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = holder })
	corner(face, radius - b)
	Kit.stroke(face, INK, b)
	local tint = gradient(face, GW.cream[1], GW.cream[2])
	local shade = Kit.frame({ Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = GW.creamShade, ZIndex = z + 1, Parent = face })
	corner(shade, radius - b)
	local sg = Instance.new("UIGradient")
	sg.Rotation = 90
	local from = 1 - spec.shade / math.max(30, frameSize.Y.Offset)
	sg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(from - 0.001, 1), NumberSequenceKeypoint.new(from, 0.6), NumberSequenceKeypoint.new(1, 0.6) })
	sg.Parent = shade
	local function setTint(key: string?)
		local colours = key and GW.cards[key] or GW.cream
		tint.Color = ColorSequence.new(colours[1], colours[2])
	end
	setTint(props.Tint)
	return face, setTint, holder
end

-- A candy tile with an icon breaking out of it: props Position, Size (the board's box), Radius, Color
-- (palette), Icon, ZIndex, Parent. Returns the tile and its icon.
function Glaze.tile(props)
	local size = props.Size
	local b = 4
	local z = props.ZIndex or 1
	local palette = Theme.paletteIn(props.Color or "blue", "glaze")
	local position, frameSize = Glaze.box(0, 0, size, size, b)
	local holder = Kit.frame({ Name = props.Name or "Tile", Position = props.Position, Size = UDim2.fromOffset(size, size), ZIndex = z, Parent = props.Parent })
	local drop = Kit.frame({ Name = "Drop", Position = position + UDim2.fromOffset(0, 4), Size = frameSize, BackgroundColor3 = INK, BackgroundTransparency = 0.65, ZIndex = z, Parent = holder })
	corner(drop, (props.Radius or 20) - b)
	local face = Kit.frame({ Name = "Face", Position = position, Size = frameSize, BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = holder })
	corner(face, (props.Radius or 20) - b)
	Kit.stroke(face, INK, b)
	Kit.glazeShade(face, palette)
	local shine = Kit.frame({ Name = "Shine", Position = UDim2.fromOffset(6, 3), Size = UDim2.new(1, -12, 0.34, 0), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = face })
	corner(shine, UDim.new(0.5, 0))
	local sg = Instance.new("UIGradient")
	sg.Rotation = 90
	sg.Transparency = NumberSequence.new(0.4, 1)
	sg.Parent = shine
	local icon = Kit.icon(props.Icon, { Name = "Glyph", Size = size + 20, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = z + 3, Parent = holder })
	return holder, icon
end

-- A flat chip (no lip): a pill in a colour (Theme.glazeWindow.chips key) with an optional icon and text.
-- props: Color, Icon, Text, TextSize, Height, Font, PadX, Border, Radius, ZIndex, Parent, Name.
-- Returns the chip and its label (AutomaticSize X).
function Glaze.chip(props)
	local z = props.ZIndex or 1
	local colours = GW.chips[props.Color or "navy"]
	local height = props.Height or 26
	local b = props.Border or 3
	local chip = Kit.frame({ Name = props.Name or "Chip", Size = UDim2.fromOffset(0, height - 2 * b), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = WHITE, ZIndex = z, Parent = props.Parent })
	corner(chip, props.Radius or UDim.new(0.5, 0))
	Kit.stroke(chip, INK, b)
	local tint = gradient(chip, colours[1], colours[2])
	local row = Kit.frame({ Name = "Row", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z + 1, Parent = chip })
	Kit.list(row, Enum.FillDirection.Horizontal, 4, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	Kit.padding(row, props.Icon and 2 or (props.PadX or 8), 0, props.PadX or 8, 0)
	local icon
	if props.Icon then
		icon = Kit.icon(props.Icon, { Name = "Glyph", Size = props.IconSize or (height - 4), LayoutOrder = 1, ZIndex = z + 1, Parent = row })
	end
	local label = Kit.text({ Name = "Label", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = props.Font or Theme.fontUI, Text = props.Text or "", TextSize = props.TextSize or 14, TextColor3 = colours[3], RichText = true, LayoutOrder = 2, ZIndex = z + 1, Parent = row })
	local function setColor(key: string)
		local c = GW.chips[key]
		tint.Color = ColorSequence.new(c[1], c[2])
		label.TextColor3 = c[3]
	end
	return chip, label, setColor, icon
end

-- A flat candy read-out (the NEW value, a multiplier): the candy colours with no lip, white outlined
-- text. props: Color (palette), Text, TextSize, Height, Icon, IconSize, ZIndex, Parent.
function Glaze.readout(props)
	local z = props.ZIndex or 1
	local height = props.Height or 34
	local b = 3
	local holder = Kit.frame({ Name = props.Name or "Readout", Size = UDim2.fromOffset(0, height - 2 * b), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = WHITE, ZIndex = z, Parent = props.Parent })
	corner(holder, props.Radius or 11)
	Kit.stroke(holder, INK, b)
	local shade = Kit.glazeShade(holder, Theme.paletteIn(props.Color or "green", "glaze"))
	local row = Kit.frame({ Name = "Row", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z + 1, Parent = holder })
	Kit.list(row, Enum.FillDirection.Horizontal, 4, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	Kit.padding(row, props.Icon and 4 or 8, 0, 8, 0)
	if props.Icon then
		Kit.icon(props.Icon, { Name = "Glyph", Size = props.IconSize or (height - 6), LayoutOrder = 1, ZIndex = z + 1, Parent = row })
	end
	local label = Kit.label({ Name = "Label", Size = UDim2.new(0, 0, 1, 0), Position = UDim2.fromOffset(0, 1), AutomaticSize = Enum.AutomaticSize.X, Font = props.Font or Theme.fontUI, Text = props.Text or "", TextSize = props.TextSize or 22, Stroke = 2.5, LayoutOrder = 2, ZIndex = z + 1, Parent = row })
	local function setColor(color: string)
		Kit.glazeShade(holder, Theme.paletteIn(color, "glaze"))
	end
	return holder, label, setColor, shade
end

-- A flat state plate (never a button): props Position, Size, Kind (Theme.glazeWindow.plates key),
-- Dashed, Icon, IconSize, Text, TextSize, Font, Radius, ZIndex, Parent, AnchorPoint. Returns the plate,
-- its label and set(kind, text, icon).
function Glaze.statePlate(props)
	local z = props.ZIndex or 1
	local b = 3
	local plate = Kit.frame({ Name = props.Name or "State", Position = props.Position, Size = props.Size, AnchorPoint = props.AnchorPoint or Vector2.zero, BackgroundColor3 = WHITE, ZIndex = z, Parent = props.Parent })
	corner(plate, props.Radius or 16)
	local stroke = Kit.stroke(plate, INK, b)
	local tint = gradient(plate, WHITE, WHITE)
	local dashes
	if props.Dashed then
		-- The engine has no dashed outline: short ink dashes along a transparent stroke.
		stroke.Transparency = 1
		dashes = Kit.frame({ Name = "Dashes", Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = plate })
		corner(dashes, props.Radius or 16)
		local dash = Kit.stroke(dashes, INK, b)
		dash.Transparency = 0
		local g = Instance.new("UIGradient")
		local keys = {}
		for i = 0, 18 do -- (a NumberSequence holds at most 20 points)
			table.insert(keys, NumberSequenceKeypoint.new(i / 18, i % 2 == 0 and 0 or 0.75))
		end
		g.Transparency = NumberSequence.new(keys)
		g.Parent = dash
	end
	local row = Kit.frame({ Name = "Row", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z + 1, Parent = plate })
	Kit.list(row, Enum.FillDirection.Horizontal, 7, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local icon = Kit.icon(props.Icon or "check", { Name = "Glyph", Size = props.IconSize or 28, LayoutOrder = 1, ZIndex = z + 1, Parent = row })
	icon.Visible = props.Icon ~= nil
	local label = Kit.text({ Name = "Label", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = props.Font or Theme.fontUI, Text = props.Text or "", TextSize = props.TextSize or 17, RichText = true, LayoutOrder = 2, ZIndex = z + 1, Parent = row })
	local function set(kind: string, text: string?, iconName: string?)
		local c = GW.plates[kind] or GW.plates.navy
		tint.Color = ColorSequence.new(c[1], c[2])
		label.TextColor3 = c[3]
		if text then
			label.Text = text
		end
		icon.Visible = iconName ~= nil
		if iconName then
			Kit.applyIcon(icon, iconName)
		end
	end
	set(props.Kind or "navy", props.Text, props.Icon)
	return plate, label, set
end

-- A progress bar: props Position, Size (the board's box), Color ("green" | "gold" | palette), TextSize
-- (a line written over it), ZIndex, Parent. Returns set(ratio, text), the holder and the fill.
function Glaze.bar(props)
	local z = props.ZIndex or 1
	local size: Vector2 = props.Size
	local b = 3
	local position, frameSize = Glaze.box(0, 0, size.X, size.Y, b)
	local holder = Kit.frame({ Name = props.Name or "Bar", Position = props.Position, Size = UDim2.fromOffset(size.X, size.Y), AnchorPoint = props.AnchorPoint or Vector2.zero, ZIndex = z, Parent = props.Parent })
	-- The trough follows the holder (a caller may give the holder a scale width).
	local trough = Kit.frame({ Name = "Trough", Position = position, Size = UDim2.new(1, -2 * b, 1, -2 * b), BackgroundColor3 = GW.trough, ClipsDescendants = true, ZIndex = z, Parent = holder })
	corner(trough, UDim.new(0.5, 0))
	Kit.stroke(trough, INK, b)
	local fill = Kit.frame({ Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = trough })
	corner(fill, UDim.new(0.5, 0))
	Kit.glazeShade(fill, Theme.paletteIn(props.Color or "green", "glaze"))
	local shine = Kit.frame({ Name = "Shine", Position = UDim2.new(0, 4, 0, 2), Size = UDim2.new(1, -8, 0.3, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, ZIndex = z + 1, Parent = fill })
	corner(shine, UDim.new(0.5, 0))
	local label
	if props.TextSize then
		label = Kit.label({ Name = "Text", Size = UDim2.fromScale(1, 1), Font = Theme.fontUI, Text = "", TextSize = props.TextSize, Stroke = 2, ZIndex = z + 2, Parent = trough })
	end
	local ratioNow = 0
	local function set(ratio: number, text: string?, animate: boolean?)
		ratio = math.clamp(ratio, 0, 1)
		local goal = UDim2.fromScale(math.max(ratio, ratio > 0 and 0.04 or 0), 1)
		if animate and not Kit.still() and ratio ~= ratioNow then
			-- The fill bounces to its new length (Motion.release's spring).
			Motion.tween(fill, Motion.release, { Size = goal })
		else
			fill.Size = goal
		end
		ratioNow = ratio
		if label and text then
			label.Text = text
		end
	end
	local function setColor(color: string)
		Kit.glazeShade(fill, Theme.paletteIn(color, "glaze"))
	end
	return set, holder, fill, setColor
end

-- Tabs: candy buttons in a row; the selected one is a white plate with ink text (the lead's call).
-- props: Tabs ({ { name, label, icon } }), Height, MinWidth, TextSize, IconSize, Gap, ZIndex, Parent,
-- OnSelect(name). Returns the row and select(name).
function Glaze.tabs(props)
	local z = props.ZIndex or 1
	local row = Kit.frame({ Name = "Tabs", Size = UDim2.new(0, 0, 0, props.Height + 12), AutomaticSize = Enum.AutomaticSize.X, Position = props.Position, AnchorPoint = props.AnchorPoint or Vector2.zero, ZIndex = z, Parent = props.Parent })
	Kit.list(row, Enum.FillDirection.Horizontal, props.Gap or 12, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Top)
	local buttons = {}
	local selected
	local function select(name: string)
		selected = name
		for tabName, button in buttons do
			local on = tabName == name
			Kit.setChunky(button, { Color = on and "white" or "blue" })
			button.Label.TextColor3 = on and INK or WHITE
			local stroke = button.Label:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Enabled = not on
			end
			button.Ring.Visible = on
		end
	end
	for order, tab in props.Tabs do
		local button = Kit.chunky({
			Name = "Tab_" .. tab[1],
			Size = UDim2.fromOffset(props.MinWidth, props.Height),
			Color = "blue",
			Font = Theme.fontDisplay,
			Icon = tab[3],
			IconSize = props.IconSize or 50,
			Text = tab[2],
			TextSize = props.TextSize or 22,
			Radius = 16,
			Lip = 7,
			LayoutOrder = order,
			ZIndex = z,
			Parent = row,
		}, function()
			if props.OnSelect then
				props.OnSelect(tab[1])
			end
		end)
		button.Label.TextWrapped = false
		-- The selected plate's white ring and ink outline round it.
		local ring = Kit.frame({ Name = "Ring", Position = UDim2.fromOffset(-9, -9), Size = UDim2.new(1, 18, 1, 18 - 7), ZIndex = z, Visible = false, Parent = button })
		corner(ring, 25)
		Kit.stroke(ring, INK, 3)
		local white = Kit.frame({ Name = "White", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), ZIndex = z, Parent = ring })
		corner(white, 22)
		Kit.stroke(white, WHITE, 5)
		buttons[tab[1]] = button
	end
	return row, select, buttons
end

-- The x1 / x10 / MAX switch: a dark tray with small candy keys; the one in use pressed in and orange.
-- props: Options ({ { value, text } }), Selected, ZIndex, Parent, Position, AnchorPoint, Caption, OnSelect,
-- TextSize. Returns the holder and set(value).
function Glaze.segment(props)
	local z = props.ZIndex or 1
	local holder = Kit.frame({ Name = "Amounts", Position = props.Position, AnchorPoint = props.AnchorPoint or Vector2.zero, Size = UDim2.new(0, 0, 0, 52), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z, Parent = props.Parent })
	Kit.list(holder, Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
	if props.Caption then
		Kit.text({ Name = "Caption", Size = UDim2.fromOffset(36, 14), Font = Theme.fontBodyHeavy, Text = props.Caption, TextSize = props.CaptionSize or 11, TextColor3 = Color3.fromRGB(219, 230, 255), LayoutOrder = 1, ZIndex = z, Parent = holder })
	end
	local tray = Kit.frame({ Name = "Tray", Size = UDim2.new(0, 0, 0, 46), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = WHITE, LayoutOrder = 2, ZIndex = z, Parent = holder })
	corner(tray, 15)
	Kit.stroke(tray, INK, 3)
	gradient(tray, GW.tray[2], GW.tray[1])
	Kit.list(tray, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	Kit.padding(tray, 6, 3, 6, 5)
	local keys = {}
	local function set(value)
		for v, key in keys do
			Kit.setChunky(key, { Color = v == value and "orange" or "navy" })
		end
	end
	for order, option in props.Options do
		keys[option[1]] = Kit.chunky({
			Name = "Amount_" .. tostring(option[1]),
			Size = UDim2.fromOffset(props.KeyWidth or 60, 36),
			Color = "navy",
			Text = option[2],
			TextSize = props.TextSize or 17,
			Radius = 11,
			Lip = 5,
			StrokeThickness = 3,
			LayoutOrder = order,
			ZIndex = z + 1,
			Parent = tray,
		}, function()
			set(option[1])
			if props.OnSelect then
				props.OnSelect(option[1])
			end
		end)
	end
	set(props.Selected)
	return holder, set, keys
end

-- A slider in ten steps (a volume): drag the knob, tap the track, or step it (a gamepad's left and
-- right: slider.step). props: Position, Size (the board's track box), Color (palette), Steps, Name,
-- ZIndex, Parent, OnChange(value) (called once a drag ends or a tap lands, with the stepped value).
-- Returns { holder, set(value), step(direction), knob }.
function Glaze.slider(props)
	local z = props.ZIndex or 1
	local size: Vector2 = props.Size
	local steps = props.Steps or 10
	local palette = Theme.paletteIn(props.Color or "blue", "glaze")
	local holder = Kit.make("TextButton", { Name = props.Name or "Slider", Position = props.Position, Size = UDim2.fromOffset(size.X, size.Y + 10), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = z, Parent = props.Parent })
	local position, frameSize = Glaze.box(0, 5, size.X, size.Y, 3)
	local trough = Kit.frame({ Name = "Trough", Position = position, Size = frameSize, BackgroundColor3 = GW.trough, ClipsDescendants = true, ZIndex = z, Parent = holder })
	corner(trough, UDim.new(0.5, 0))
	Kit.stroke(trough, INK, 3)
	local fill = Kit.frame({ Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = trough })
	gradient(fill, palette[1], palette[3])
	for i = 1, steps - 1 do
		Kit.frame({ Name = "Tick", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(i / steps, 0.5), Size = UDim2.new(0, 3, 1, -10), BackgroundColor3 = WHITE, BackgroundTransparency = 0.65, ZIndex = z + 2, Parent = trough })
	end
	local knob = Kit.chunky({ Name = (props.Name or "Slider") .. "_knob", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0, 0, 0, -1), Size = UDim2.fromOffset(40, 36), Color = props.Color or "blue", Text = "", Radius = "full", Lip = 6, Silent = true, ZIndex = z + 4, Parent = holder })
	knob.Active = false
	knob.Interactable = false -- a press on the knob is a press on the slider (it starts the drag)
	knob.Selectable = false
	local slider = { holder = holder, knob = knob, value = 0 }
	local function draw(value: number)
		slider.value = value
		fill.Size = UDim2.fromScale(value, 1)
		knob.Position = UDim2.new(value, 0, 0, -1)
	end
	-- The slider owns its value while a drag is on and while a committed value is on its way to the
	-- server: a refresh with the old value (any state change refreshes the window) is ignored until the
	-- new one has come back, or a short while has passed.
	local dragging = nil -- the input dragging it
	local pending, pendingUntil = nil, 0
	Glaze.SLIDER_PENDING = Glaze.SLIDER_PENDING or 3 -- seconds to wait for a committed value to come back
	function slider.set(value: number)
		value = math.clamp(value, 0, 1)
		if dragging then
			return
		end
		if pending then
			if math.abs(value - pending) < 0.001 or os.clock() > pendingUntil then
				pending = nil
			else
				return
			end
		end
		draw(value)
	end
	local function commit(value: number)
		value = math.clamp(math.floor(value * steps + 0.5) / steps, 0, 1)
		draw(value)
		pending, pendingUntil = value, os.clock() + Glaze.SLIDER_PENDING
		if props.OnChange then
			props.OnChange(value)
		end
	end
	function slider.step(direction: number)
		commit(slider.value + direction / steps)
	end
	function slider.busy(): boolean
		return dragging ~= nil or pending ~= nil
	end
	-- Pointer. A mouse press anywhere on it jumps there and drags; the value lands where it is let go. A
	-- finger is a gesture first: it drags the slider only once it has moved sideways past the drag
	-- threshold (more sideways than up or down), a tap sets it where it landed, and a gesture that
	-- turns out to be the body scrolling up or down changes nothing.
	local UserInputService = game:GetService("UserInputService")
	local TOUCH_DRAG = 10 -- screen pixels
	local touch, touchStart, touchMode = nil, nil, nil -- touchMode: nil (undecided), "drag", "scroll"
	local before = 0
	local function valueAt(x: number): number
		local left = trough.AbsolutePosition.X
		return math.clamp((x - left) / math.max(1, trough.AbsoluteSize.X), 0, 1)
	end
	holder.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = input
			draw(valueAt(input.Position.X))
		elseif input.UserInputType == Enum.UserInputType.Touch and not touch then
			touch, touchStart, touchMode = input, Vector2.new(input.Position.X, input.Position.Y), nil
			before = slider.value
		end
	end)
	slider.connections = {
		UserInputService.InputChanged:Connect(function(input)
			if dragging and input.UserInputType == Enum.UserInputType.MouseMovement and dragging.UserInputType == Enum.UserInputType.MouseButton1 then
				draw(valueAt(input.Position.X))
			elseif touch and input == touch then
				local d = Vector2.new(input.Position.X, input.Position.Y) - touchStart
				if touchMode == nil and d.Magnitude > TOUCH_DRAG then
					touchMode = math.abs(d.X) > math.abs(d.Y) and "drag" or "scroll"
					if touchMode == "drag" then
						dragging = input
					end
				end
				if touchMode == "drag" then
					draw(valueAt(input.Position.X))
				end
			end
		end),
		UserInputService.InputEnded:Connect(function(input)
			if touch and input == touch then
				local mode = touchMode
				touch, touchStart, touchMode = nil, nil, nil
				if mode == "drag" then
					dragging = nil
					commit(slider.value)
				elseif mode == nil and not (Kit.blockActivation and Kit.blockActivation()) then
					commit(valueAt(input.Position.X)) -- a tap
				else
					dragging = nil
					draw(before)
				end
			elseif dragging and input.UserInputType == Enum.UserInputType.MouseButton1 then
				dragging = nil
				commit(slider.value)
			end
		end),
		-- A finger the system takes away never ends: forget it.
		UserInputService.WindowFocusReleased:Connect(function()
			if touch then
				touch, touchStart, touchMode = nil, nil, nil
				dragging = nil
				draw(before)
			end
		end),
	}
	holder.Destroying:Connect(function()
		for _, connection in slider.connections do
			connection:Disconnect()
		end
	end)
	return slider
end

-- An on/off switch (REDUCE EFFECTS): a track that is grey or green with the knob at one end and the
-- word at the other. props: Position, Size, Name, ZIndex, Parent, OnToggle. Returns the switch and
-- set(on).
function Glaze.switch(props)
	local z = props.ZIndex or 1
	local size: Vector2 = props.Size
	local button = Kit.make("TextButton", { Name = props.Name or "Switch", Position = props.Position, AnchorPoint = props.AnchorPoint or Vector2.zero, Size = UDim2.fromOffset(size.X, size.Y), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = z, Parent = props.Parent })
	local position, frameSize = Glaze.box(0, 0, size.X, size.Y, 4)
	local track = Kit.frame({ Name = "Track", Position = position, Size = frameSize, BackgroundColor3 = WHITE, ZIndex = z, Parent = button })
	corner(track, UDim.new(0.5, 0))
	Kit.stroke(track, INK, 4)
	local tint = gradient(track, WHITE, WHITE)
	local knob = Kit.chunky({ Name = (props.Name or "Switch") .. "_knob", Size = UDim2.fromOffset(44 - 8, size.Y - 12), Color = "grey", Text = "", Radius = "full", Lip = 5, Silent = true, ZIndex = z + 2, Parent = button })
	knob.Active = false
	knob.Interactable = false -- a press on the knob is a press on the switch
	knob.Selectable = false
	local word = Kit.label({ Name = "Word", Size = UDim2.new(1, -60, 1, 0), Font = Theme.fontUI, Text = "OFF", TextSize = 19, Stroke = 2, ZIndex = z + 2, Parent = button })
	local function set(on: boolean)
		local a, b = Color3.fromHex(on and "#1F9A2A" or "#5E6486"), Color3.fromHex(on and "#46D62E" or "#8A90AE")
		tint.Color = ColorSequence.new(a, b)
		Kit.setChunky(knob, { Color = on and "white" or "grey" })
		knob.Position = on and UDim2.new(1, -(44 - 8) - 6, 0, 6) or UDim2.fromOffset(6, 6)
		word.Text = on and "ON" or "OFF"
		word.Position = on and UDim2.fromOffset(12, 0) or UDim2.fromOffset(48, 0)
	end
	button.Activated:Connect(function()
		-- A scroll that ends on the switch is not a press (Windows.swiped).
		if Kit.blockActivation and Kit.blockActivation() then
			return
		end
		if Kit.clickSound then
			Kit.clickSound()
		end
		if props.OnToggle then
			props.OnToggle()
		end
	end)
	if props.Name then
		Kit.registry[props.Name] = function()
			if props.OnToggle then
				props.OnToggle()
			end
		end
	end
	return button, set
end

-- A section head over a window's group: a big outlined word and a chip beside it.
function Glaze.head(props)
	local z = props.ZIndex or 1
	local row = Kit.frame({ Name = props.Name or "Head", Position = props.Position, Size = UDim2.new(0, 0, 0, 30), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z, Parent = props.Parent })
	Kit.list(row, Enum.FillDirection.Horizontal, 12, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	Kit.label({ Name = "Title", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontDisplay, Text = props.Text, TextSize = props.TextSize or 26, Stroke = 3, LayoutOrder = 1, ZIndex = z, Parent = row })
	if props.Chip then
		Glaze.chip({ Color = props.ChipColor or "gold", Text = props.Chip, TextSize = props.ChipSize or 13, Height = 24, LayoutOrder = 2, ZIndex = z, Parent = row }).LayoutOrder = 2
	end
	if props.Note then
		Kit.text({ Name = "Note", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontBodyHeavy, Text = props.Note, TextSize = props.NoteSize or 11, TextColor3 = Color3.fromRGB(219, 230, 255), LayoutOrder = 3, ZIndex = z, Parent = row })
	end
	return row
end

-- The COMING SOON ribbon: a navy band with notched ends and a star.
function Glaze.ribbon(props)
	local z = props.ZIndex or 1
	local holder = Kit.frame({ Name = "Ribbon", Position = props.Position, AnchorPoint = props.AnchorPoint or Vector2.zero, Size = UDim2.new(0, 0, 0, 28), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z, Parent = props.Parent })
	local band = Kit.frame({ Name = "Band", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = WHITE, ZIndex = z, Parent = holder })
	corner(band, 4)
	Kit.stroke(band, INK, 3)
	gradient(band, GW.chips.navy[1], GW.chips.navy[2])
	local row = Kit.frame({ Name = "Row", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z + 1, Parent = band })
	Kit.list(row, Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	Kit.padding(row, 14, 0, 16, 0)
	Kit.icon("star", { Size = 18, LayoutOrder = 1, ZIndex = z + 1, Parent = row })
	Kit.text({ Name = "Text", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontUI, Text = props.Text or "COMING SOON", TextSize = props.TextSize or 13, LayoutOrder = 2, ZIndex = z + 1, Parent = row })
	-- (The board's notched ends are a clip-path showing what is behind; the engine cannot cut a frame,
	-- and a wedge painted in one colour showed as a diamond where the ribbon hangs over the card's edge:
	-- the ends are square.)
	return holder
end

-- A "+1" (or any short line) rising off a point and fading: a purchase's feedback.
function Glaze.rise(parent: GuiObject, position: UDim2, text: string, z: number)
	if Kit.still() then
		return
	end
	local label = Kit.label({ Name = "Rise", AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(120, 34), Font = Theme.fontDisplay, Text = text, TextSize = 30, TextColor3 = Theme.palette.green[1], Stroke = 3, ZIndex = z, Parent = parent })
	local spec = Motion.buy
	Kit.tween(label, spec.flyUp, { Position = position - UDim2.fromOffset(0, spec.flyRise * 0.6) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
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

return Glaze
