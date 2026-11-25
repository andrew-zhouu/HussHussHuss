-- Foil: the kit's parts for the Foil mode (UI Overhaul 2.0), where collectibles are shown: a dark
-- indigo window lit from above, items as collectible cards in their own colours, gold kept for what
-- matters (tokens.json `modes.foil`, `collection`). Basketballs uses them (BallCollection.luau); Moves
-- and LOCK IN are meant to.
--
-- Sizes are design pixels, written the way the reference draws them (assets/ui/reference/ui2/src/
-- round3/foil2.css): a part's CSS box includes its border. In the engine an outline (UIStroke) is
-- drawn OUTSIDE a frame, so a box (x, y, w, h) with a border b is a frame at (x + b, y + b) sized
-- (w - 2b, h - 2b) (Foil.box), and a lip is a copy of the face pushed down under it. Candy buttons
-- follow Kit.chunky's own geometry (a rect plus its lip, the outline outside: Foil.button).
--
-- The engine has no radial gradient, blur or blend modes: the window's light, the spotlight and the
-- glows are the atlas's soft glow (`fx_glow`) tinted and stretched, the rays are `fx_rays`, the
-- crossed hairlines are the stripes tile, and the gradients are UIGradients. A CanvasGroup gives a
-- card its brightness (GroupColor3) and its fade.

local Art = require(script.Parent.Art)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Theme = require(script.Parent.Theme)

local Foil = {}

local INK = Theme.ink
local WHITE = Color3.new(1, 1, 1)
local F = Theme.foil
local G = Theme.glaze

-- ---- sizes --------------------------------------------------------------------------------------------

-- The window: its border, lip, corner, the light inside it and its parts (title tab, close button).
-- `wide` is the desktop board, `compact` the phone board (tokens.json `windows.layouts`).
Foil.WINDOW = {
	border = 5,
	lip = 12,
	texture = { tile = 37, transparency = 0.972 }, -- the crossed hairlines, 13 apart
	hairline = { inset = 7, thickness = 2, transparency = 0.58, full = 0 },
	-- The spotlight: the soft glow, its middle a little under the window's top (so its upper part is
	-- cut off and the light seems to come from above), reaching down past the cards.
	spotlight = { width = 640, height = 900, at = 0.18, transparency = 0.45 },
	-- The light: the edge colour, then the mid and centre colours as soft glows round (50%, 38%).
	light = { at = Vector2.new(0.5, 0.38), mid = Vector2.new(1.9, 1.75), centre = Vector2.new(1.4, 1.35) },
	shadow = { drop = 14, transparency = 0.6 },
	wide = {
		radius = 36,
		title = { x = 34, y = -42, height = 66, lip = 10, radius = 26, padLeft = 88, padRight = 34, text = 40, icon = 104, iconAt = Vector2.new(-22, -20), iconTilt = -10 },
		close = { right = -20, top = -22, size = 58, lip = 8, icon = 30 },
	},
	compact = {
		radius = 32,
		title = { x = 30, y = -38, height = 58, lip = 10, radius = 26, padLeft = 78, padRight = 28, text = 34, icon = 88, iconAt = Vector2.new(-18, -16), iconTilt = -10 },
		close = { right = -16, top = -18, size = 66, lip = 8, icon = 34 },
	},
}

-- A collectible card at its two sizes (featured: the showcase; grid: all of them), and the compact
-- layout's changes to each. Every position is from the card's inside (inside its border), as on the
-- board.
Foil.CARD = {
	featured = {
		size = Vector2.new(232, 372), border = 5, radius = 22, lip = 12,
		well = { inset = 8, height = 196, border = 4, radius = 15 },
		art = { size = 272, top = -34, shadow = 10 },
		number = { x = 14, y = 14, height = 21, text = 13, small = 10.5 },
		name = { top = 210, height = 28, text = 25, stroke = 2.5 },
		mult = { top = 236, height = 46, text = 42, stroke = 3.5 },
		flavour = { top = 284, height = 31, side = 10, text = 11 },
		strip = { side = 8, bottom = 8, height = 36, border = 3, radius = 12, text = 17, icon = 24 },
		seal = { size = 42, out = 14 },
		flag = { bottom = -17, height = 22, text = 15, tilt = -2 },
		lock = { size = 40, right = 16, top = 160 },
		ring = { out = 11, radius = 31, gold = 4, ink = 3 },
		handRing = 4,
		margin = 70, -- room round the card in its CanvasGroup for the picture, the ring and the seal
	},
	grid = {
		size = Vector2.new(168, 204), border = 4, radius = 18, lip = 9,
		well = { inset = 5, height = 104, border = 3, radius = 12 },
		art = { size = 176, top = -22, shadow = 6 },
		number = { x = 9, y = 9, height = 22, text = 12 },
		name = { top = 113, height = 20, text = 14, stroke = 2 },
		mult = { top = 133, height = 27, text = 24, stroke = 2.5 },
		strip = { side = 5, bottom = 5, height = 30, border = 3, radius = 10, text = 14, icon = 19 },
		seal = { size = 32, out = 11 },
		flag = { top = -13, height = 20, text = 13, tilt = -3 },
		lock = { size = 28, right = 10, top = 84 },
		ring = { out = 9, radius = 25, gold = 4, ink = 3 },
		handRing = 3,
		margin = 0,
	},
	-- The phone board's larger type.
	featuredCompact = {
		name = { top = 208, height = 30, text = 27, stroke = 2.5 },
		flavour = { top = 280, height = 34, side = 10, text = 13 },
		strip = { side = 8, bottom = 8, height = 40, border = 3, radius = 12, text = 20, icon = 27 },
		number = { x = 14, y = 14, height = 24, text = 15, small = 12.5 },
	},
	gridCompact = {
		size = Vector2.new(168, 200),
		well = { inset = 5, height = 96, border = 3, radius = 12 },
		art = { size = 168, top = -22, shadow = 6 },
		name = { top = 104, height = 22, text = 17, stroke = 2 },
		mult = { top = 126, height = 30, text = 27, stroke = 3 },
		strip = { side = 5, bottom = 5, height = 34, border = 3, radius = 10, text = 17, icon = 22 },
		number = { x = 9, y = 9, height = 25, text = 14 },
		lock = { size = 28, right = 10, top = 74 },
	},
}

-- The focus ring a gamepad shows on what it acts on (tokens.json `input.gamepad.focusRing`).
Foil.FOCUS = { thickness = 4, gap = 5 }

-- ---- helpers ------------------------------------------------------------------------------------------

-- A box drawn the CSS way (x, y, w, h including a border b) as an engine frame's place and size.
function Foil.box(x: number, y: number, w: number, h: number, b: number): (UDim2, UDim2)
	return UDim2.fromOffset(x + b, y + b), UDim2.fromOffset(w - 2 * b, h - 2 * b)
end

local function corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = typeof(radius) == "UDim" and radius or UDim.new(0, math.max(0, radius))
	c.Parent = parent
	return c
end

local function gradient(parent, stops, rotation: number?)
	local g = Instance.new("UIGradient")
	local keys = {}
	for _, stop in stops do
		table.insert(keys, ColorSequenceKeypoint.new(stop[1], stop[2]))
	end
	g.Color = ColorSequence.new(keys)
	g.Rotation = rotation or 90
	g.Parent = parent
	return g
end

local function glow(parent, color: Color3, size: UDim2, position: UDim2, transparency: number, z: number, name: string?)
	local image = Kit.icon("fx_glow", { Name = name or "Glow", Size = size, AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Color = color, ZIndex = z, Parent = parent })
	image.ScaleType = Enum.ScaleType.Stretch
	image.ImageTransparency = transparency
	return image
end
Foil.glow = glow

-- A soft halo round a rounded box (the board's blurred box-shadow): outlines of growing width, each
-- faint, stacked, so the light is strongest at the edge and fades outwards. Returns the folder and a
-- function that sets its strength (1 = as built).
Foil.HALO = { steps = 7, step = 5, first = 3, transparency = 0.86, breath = 0.79 }
function Foil.halo(parent: GuiObject, radius: number, color: Color3, z: number)
	local spec = Foil.HALO
	local folder = Instance.new("Folder")
	folder.Name = "Halo"
	local strokes = {}
	for i = 1, spec.steps do
		local frame = Kit.frame({ Name = "Step" .. i, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = folder })
		corner(frame, radius)
		table.insert(strokes, Kit.stroke(frame, color, spec.first + i * spec.step, spec.transparency))
	end
	folder.Parent = parent
	return folder, strokes
end

-- A frame's colour mixed toward slate: a locked item keeps its own colour, dimmed (Theme.foil).
function Foil.lockedColours(frame: { Color3 }): { Color3 }
	local out = table.clone(frame)
	for i = 1, 3 do
		out[i] = F.slate[i]:Lerp(frame[i], F.lockedKeep[i])
	end
	out[4] = F.slate[3]:Lerp(frame[4], F.lockedKeep[3])
	out[5] = F.lockedWindow[1]:Lerp(frame[5], 0.5)
	out[6] = F.lockedWindow[2]:Lerp(frame[6], 0.4)
	return out
end

-- A light sweep across a face: a band of light (a UIGradient) moved across by its Offset, so it needs
-- no clipping. Returns the sweep's play(duration) function.
function Foil.sweep(face: GuiObject, z: number, strength: number?)
	local band = Kit.frame({ Name = "Sweep", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0, ZIndex = z, Parent = face })
	local radius = face:FindFirstChildOfClass("UICorner")
	if radius then
		radius:Clone().Parent = band
	end
	local g = Instance.new("UIGradient")
	g.Rotation = 18
	local peak = 1 - (strength or 0.7)
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.42, 1),
		NumberSequenceKeypoint.new(0.5, peak),
		NumberSequenceKeypoint.new(0.58, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Offset = Vector2.new(-1, 0)
	g.Parent = band
	local current
	local function play(duration: number)
		if Kit.still() then
			return
		end
		if current then
			current:Cancel()
		end
		g.Offset = Vector2.new(-1, 0)
		current = Kit.tween(g, duration, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	end
	-- A sweep every `every` seconds until stopped (only what you can buy: Motion.idle).
	local loop
	local function repeatEvery(every: number?, delay: number?)
		if loop then
			loop:Cancel()
			loop = nil
		end
		g.Offset = Vector2.new(-1, 0)
		if not every or Kit.still() then
			return
		end
		loop = game:GetService("TweenService"):Create(g, TweenInfo.new(every * 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1, false, every * 0.8), { Offset = Vector2.new(1, 0) })
		task.delay(delay or 0, function()
			if loop then
				loop:Play()
			end
		end)
	end
	return play, repeatEvery
end

-- A small key cap for a gamepad button (A, B, Y, LB, RB), hidden until a gamepad is in use.
function Foil.glyph(parent: GuiObject, text: string, position: UDim2, z: number)
	local cap = Kit.tag({ Name = "Glyph_" .. text, Text = text, Color = "navy", TextSize = 13, Height = 22, PadX = 7, Drop = false, ZIndex = z, Parent = parent })
	cap.AnchorPoint = Vector2.new(0.5, 0.5)
	cap.Position = position
	cap.Visible = false
	return cap
end

-- The white ring round what a gamepad acts on.
function Foil.focusRing(parent: GuiObject, radius: number, z: number)
	local gap = Foil.FOCUS.gap
	local ring = Kit.frame({ Name = "Focus", Position = UDim2.fromOffset(-gap, -gap), Size = UDim2.new(1, 2 * gap, 1, 2 * gap), ZIndex = z, Visible = false, Parent = parent })
	corner(ring, radius + gap)
	Kit.stroke(ring, WHITE, Foil.FOCUS.thickness)
	return ring
end

-- ---- the window ---------------------------------------------------------------------------------------

-- props: Size (Vector2, the board's box), Layout ("wide" | "compact"), Title, Icon, TitleColor,
--        CloseName, CloseSize (touch: the close button at this size instead), OnClose, ZIndex, Parent
-- Returns { holder, face (where content goes: the board's coordinates inside the border), bg,
--           spotlight, hairline, title, titleTab, close, setSpotlight(alpha), setHairline(full) }.
function Foil.window(props)
	local spec = Foil.WINDOW
	local layout = spec[props.Layout or "wide"]
	local b, lip = spec.border, spec.lip
	local size: Vector2 = props.Size
	local z = props.ZIndex or 31
	local inner = layout.radius - b
	local holder = Kit.frame({ Name = props.Name or "FoilWindow", Size = UDim2.fromOffset(size.X, size.Y + lip), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = z, Parent = props.Parent })
	-- Clicks inside the window stay in it (the backdrop behind closes it).
	Kit.make("TextButton", { Name = "Catch", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Selectable = false, ZIndex = z, Parent = holder })
	local framePosition, frameSize = Foil.box(0, 0, size.X, size.Y, b)
	local shadow = Kit.frame({ Name = "Shadow", Position = framePosition + UDim2.fromOffset(0, lip + spec.shadow.drop), Size = frameSize, BackgroundColor3 = G.shadow.color, BackgroundTransparency = spec.shadow.transparency, ZIndex = z, Parent = holder })
	corner(shadow, inner)
	local lipFrame = Kit.frame({ Name = "Lip", Position = framePosition + UDim2.fromOffset(0, lip), Size = frameSize, BackgroundColor3 = F.window.lip, ZIndex = z, Parent = holder })
	corner(lipFrame, inner)
	Kit.stroke(lipFrame, INK, b)
	local face = Kit.frame({ Name = "Face", Position = framePosition, Size = frameSize, BackgroundColor3 = F.window.edge, ZIndex = z + 1, Parent = holder })
	corner(face, inner)
	Kit.stroke(face, INK, b)

	-- The light, in a CanvasGroup so the window's rounded corners clip it.
	local bg = Kit.make("CanvasGroup", { Name = "Light", Size = UDim2.fromScale(1, 1), BackgroundColor3 = F.window.edge, BorderSizePixel = 0, ZIndex = z + 1, Parent = face })
	corner(bg, inner)
	local light = spec.light
	local at = UDim2.fromScale(light.at.X, light.at.Y)
	glow(bg, F.window.mid, UDim2.fromScale(light.mid.X, light.mid.Y), at, 0, z + 1, "Mid")
	glow(bg, F.window.centre, UDim2.fromScale(light.centre.X, light.centre.Y), at, 0, z + 1, "Centre")
	-- The crossed hairlines: the stripes tile one way, and turned a quarter for the other.
	local side = math.max(size.X, size.Y) * 1.5
	for index, rotation in { 0, 90 } do
		local tex = Kit.make("ImageLabel", {
			Name = "Texture" .. index,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(side, side),
			Rotation = rotation,
			BackgroundTransparency = 1,
			Image = Icons.STRIPES,
			ImageTransparency = spec.texture.transparency,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(spec.texture.tile, spec.texture.tile),
			ZIndex = z + 1,
			Parent = bg,
		})
		tex:SetAttribute("Texture", true)
	end
	-- The spotlight from above: the soft glow, its upper half cut off by the window's top.
	local spot = spec.spotlight
	local spotlight = glow(bg, F.spotlight, UDim2.fromOffset(spot.width, spot.height), UDim2.fromScale(0.5, spot.at), spot.transparency, z + 1, "Spotlight")
	-- The gold hairline just inside the edge.
	local h = spec.hairline
	local hairFrame = Kit.frame({ Name = "Hairline", Position = UDim2.fromOffset(h.inset + h.thickness, h.inset + h.thickness), Size = UDim2.new(1, -2 * (h.inset + h.thickness), 1, -2 * (h.inset + h.thickness)), ZIndex = z + 2, Parent = face })
	corner(hairFrame, inner - h.inset - h.thickness)
	local hairline = Kit.stroke(hairFrame, F.hairline, h.thickness, h.transparency)

	-- The title tab (an orange Glaze plate) with its icon breaking out of it.
	local t = layout.title
	local tabPosition = UDim2.fromOffset(b + t.x + G.outline, b + t.y + G.outline)
	local titleTab = Kit.capsule({ Name = "Title", Position = tabPosition, Size = UDim2.fromOffset(200, t.height - 2 * G.outline + t.lip), Color = props.TitleColor or "orange", Lip = t.lip, Radius = t.radius - G.outline, ZIndex = z + 6, Parent = holder })
	local row = Kit.frame({ Name = "Row", Size = UDim2.new(0, 0, 1, -t.lip), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z + 9, Parent = titleTab })
	Kit.padding(row, t.padLeft, 0, t.padRight, 0)
	local title = Kit.label({ Name = "Text", Size = UDim2.new(0, 0, 1, 4), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontDisplay, Text = props.Title or "", TextSize = t.text, Stroke = 3, ZIndex = z + 9, Parent = row })
	Kit.fitWidth(titleTab, row, 120)
	local icon = Kit.icon(props.Icon or "ball", { Name = "Badge", Size = t.icon, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(t.iconAt.X + t.icon / 2, t.iconAt.Y + t.icon / 2), Rotation = t.iconTilt, ZIndex = z + 10, Parent = titleTab })

	-- The close button: the red candy button, round.
	local c = layout.close
	local closeSize = props.CloseSize or c.size
	local close = Kit.chunky({
		Name = props.CloseName or "PanelClose",
		AnchorPoint = Vector2.new(0.5, 0),
		-- Its centre stays where the board's is when a touch screen makes it bigger.
		Position = UDim2.new(1, -b - c.right - c.size / 2, 0, b + c.top + G.outline - (closeSize - c.size) / 2),
		Size = UDim2.fromOffset(closeSize - 2 * G.outline, closeSize - 2 * G.outline + c.lip),
		Color = "red",
		Icon = "close",
		IconLayout = "only",
		IconSize = math.floor(c.icon * closeSize / c.size + 0.5),
		Radius = "full",
		Lip = c.lip,
		ZIndex = z + 10,
		Parent = holder,
	}, props.OnClose)

	local win = { holder = holder, face = face, bg = bg, spotlight = spotlight, hairline = hairline, title = title, titleTab = titleTab, icon = icon, close = close, layout = layout }
	-- The spotlight is dimmer behind the grid (the board: 35%).
	function win.setSpotlight(alpha: number, time: number?)
		local goal = { ImageTransparency = 1 - (1 - spot.transparency) * alpha }
		if time and time > 0 then
			Kit.tween(spotlight, time, goal)
		else
			spotlight.ImageTransparency = goal.ImageTransparency
		end
	end
	-- The hairline brightens to full gold when a collection is complete.
	function win.setHairline(full: boolean, time: number?)
		local goal = { Transparency = full and h.full or h.transparency }
		if time and time > 0 and not Kit.still() then
			Kit.tween(hairline, time, goal)
		else
			hairline.Transparency = goal.Transparency
		end
	end
	return win
end

-- ---- small parts --------------------------------------------------------------------------------------

-- The grid key: a small dark glass key (not a candy button) that switches between a collection's
-- showcase and its grid. Its glyph shows the view it would go to: "grid" (nine squares) or "cards".
-- props: Size (Vector2, the board's box), Radius, Position, AnchorPoint, ZIndex, Parent, Name
-- Returns the key (a TextButton) and setGlyph(kind).
Foil.KEY = { border = 3, lip = 5, cell = 7, gap = 3, cellCompact = 9, gapCompact = 4, card = Vector2.new(13, 19), press = 3, hover = 1.06 }
function Foil.key(props, onClick)
	local spec = Foil.KEY
	local size: Vector2 = props.Size
	local b = spec.border
	local z = props.ZIndex or 1
	local key = Kit.make("TextButton", {
		Name = props.Name or "GridKey",
		Size = UDim2.fromOffset(size.X, size.Y + spec.lip),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = z,
		Parent = props.Parent,
	})
	local radius = (props.Radius or 13) - b
	local position, frameSize = Foil.box(0, 0, size.X, size.Y, b)
	local lip = Kit.frame({ Name = "Lip", Position = position + UDim2.fromOffset(0, spec.lip), Size = frameSize, BackgroundColor3 = F.key.lip, ZIndex = z, Parent = key })
	corner(lip, radius)
	Kit.stroke(lip, INK, b)
	local face = Kit.frame({ Name = "Face", Position = position, Size = frameSize, BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = key })
	corner(face, radius)
	Kit.stroke(face, INK, b)
	gradient(face, { { 0, F.key.top }, { 1, F.key.bottom } })
	-- The glass's top edge catching the light.
	local rim = Kit.frame({ Name = "Rim", Position = UDim2.fromOffset(radius * 0.6, 0), Size = UDim2.new(1, -radius * 1.2, 0, 2), BackgroundColor3 = WHITE, BackgroundTransparency = 0.78, ZIndex = z + 2, Parent = face })
	corner(rim, 1)
	local glyph = Kit.frame({ Name = "Glyph", Size = UDim2.fromScale(1, 1), ZIndex = z + 3, Parent = face })
	local compact = size.X >= 60
	local cell = compact and spec.cellCompact or spec.cell
	local gap = compact and spec.gapCompact or spec.gap
	local grid = Kit.frame({ Name = "Grid", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(3 * cell + 2 * gap, 3 * cell + 2 * gap), ZIndex = z + 3, Parent = glyph })
	for row = 0, 2 do
		for col = 0, 2 do
			local square = Kit.frame({ Position = UDim2.fromOffset(col * (cell + gap), row * (cell + gap)), Size = UDim2.fromOffset(cell, cell), BackgroundColor3 = F.label, ZIndex = z + 3, Parent = grid })
			corner(square, 2)
		end
	end
	local cards = Kit.frame({ Name = "Cards", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(26, 22), ZIndex = z + 3, Visible = false, Parent = glyph })
	for index, spin in { -10, 8 } do
		local card = Kit.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(index == 1 and 8 or 17, 11), Size = UDim2.fromOffset(spec.card.X - 4, spec.card.Y - 4), Rotation = spin, BackgroundColor3 = F.label, BackgroundTransparency = index == 1 and 0.25 or 0, ZIndex = z + 3 + index, Parent = cards })
		corner(card, 3)
		Kit.stroke(card, INK, 2)
	end
	local scale = Kit.scaleOf(key)
	local glyphScale = Kit.scaleOf(cards)
	glyphScale.Scale = compact and 1.25 or 1
	local function setGlyph(kind: string)
		grid.Visible = kind == "grid"
		cards.Visible = kind ~= "grid"
	end
	local pressed, hovered = false, false
	local function pose(time: number, style)
		local still = Motion.reduced()
		local y = pressed and spec.press or ((hovered and not still) and -2 or 0)
		Kit.tween(face, time, { Position = position + UDim2.fromOffset(0, y) }, style)
		Kit.tween(scale, time, { Scale = (hovered and not pressed and not still) and spec.hover or 1 }, style)
	end
	key.MouseButton1Down:Connect(function()
		pressed = true
		pose(Motion.press.time)
	end)
	key.MouseButton1Up:Connect(function()
		pressed = false
		pose(Motion.release.time, Motion.reduced() and Enum.EasingStyle.Quad or Enum.EasingStyle.Back)
	end)
	key.MouseEnter:Connect(function()
		local last = game:GetService("UserInputService"):GetLastInputType()
		hovered = last ~= Enum.UserInputType.Touch and string.find(last.Name, "Gamepad") == nil
		pose(Motion.hover.time)
	end)
	key.MouseLeave:Connect(function()
		hovered, pressed = false, false
		pose(Motion.hover.out)
	end)
	key.Activated:Connect(function()
		if Kit.clickSound then
			Kit.clickSound()
		end
		if onClick then
			onClick()
		end
	end)
	if props.Name then
		Kit.registry[props.Name] = onClick
	end
	return key, setGlyph
end

-- A thin vertical hairline (between the grid key and the close button).
function Foil.separator(parent, position: UDim2, height: number, z: number)
	local line = Kit.frame({ Name = "Separator", Position = position, Size = UDim2.fromOffset(2, height), BackgroundColor3 = WHITE, BackgroundTransparency = 0.84, ZIndex = z, Parent = parent })
	corner(line, 1)
	return line
end

-- What you have to spend: a navy capsule with a thin gold ring inside, the bolt breaking out of its
-- left end, the value (and on the compact layout HUSS POWER beside it).
-- props: Height (the board's box), Text, Note (or nil), TextSize, NoteSize, Icon, IconSize, IconAt,
--        PadLeft, PadRight, ZIndex, Parent. Returns the capsule and its value label.
Foil.WALLET = { border = 3, lip = 4, ring = 2 }
function Foil.wallet(props)
	local spec = Foil.WALLET
	local height = props.Height - 2 * spec.border + spec.lip
	local z = props.ZIndex or 1
	local holder = Kit.capsule({ Name = props.Name or "Wallet", Size = UDim2.fromOffset(120, height), Color = "navy", Lip = spec.lip, Radius = "full", StrokeThickness = spec.border, Gloss = false, RimLine = false, Shadow = false, Ring = { Color = Theme.glaze.hud.power.ring, Inset = 0, Thickness = spec.ring }, ZIndex = z, Parent = props.Parent })
	local row = Kit.frame({ Name = "Row", Size = UDim2.new(0, 0, 1, -spec.lip), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z + 4, Parent = holder })
	Kit.list(row, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	Kit.padding(row, props.PadLeft or 44, 0, props.PadRight or 14, 0)
	local value = Kit.label({ Name = "Value", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontUI, Text = props.Text or "", TextSize = props.TextSize or 22, Stroke = 2, LayoutOrder = 1, ZIndex = z + 4, Parent = row })
	if props.Note then
		Kit.text({ Name = "Note", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontUI, Text = props.Note, TextSize = props.NoteSize or 13, TextColor3 = Color3.fromHex("#C5CCFF"), LayoutOrder = 2, ZIndex = z + 4, Parent = row })
	end
	Kit.fitWidth(holder, row, 60)
	local iconSize = props.IconSize or 56
	local at = props.IconAt or Vector2.new(-10, -12)
	Kit.icon(props.Icon or "power", { Name = "Glyph", Size = iconSize, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(at.X + iconSize / 2, at.Y + iconSize / 2), ZIndex = z + 5, Parent = holder })
	return holder, value
end

-- A dark plate with a faint gold ring (the comparison line): rich text, centred.
-- props: Position, Size, AnchorPoint, Radius, TextSize, ZIndex, Parent. Returns the plate and its label.
function Foil.plate(props)
	local z = props.ZIndex or 1
	local b = 3
	local plate = Kit.frame({ Name = props.Name or "Plate", Position = props.Position, Size = props.Size, AnchorPoint = props.AnchorPoint or Vector2.zero, BackgroundColor3 = F.plate, ZIndex = z, Parent = props.Parent })
	corner(plate, props.Radius or UDim.new(0.5, 0))
	Kit.stroke(plate, INK, b)
	local ring = Kit.frame({ Name = "Ring", Position = UDim2.fromOffset(-b, -b), Size = UDim2.new(1, 2 * b, 1, 2 * b), ZIndex = z, Parent = plate })
	corner(ring, typeof(props.Radius) == "number" and props.Radius + b or UDim.new(0.5, 0))
	Kit.stroke(ring, F.hairline, 1.5, 0.7)
	local label = Kit.text({ Name = "Text", Size = UDim2.new(1, -16, 1, -4), Position = UDim2.fromOffset(8, 2), Font = Theme.fontUI, TextSize = props.TextSize or 14, TextColor3 = F.compare, RichText = true, TextWrapped = true, TextScaled = true, ZIndex = z + 1, Parent = plate })
	-- A longer line (the server's answer to a refused buy) shrinks to fit, never under 11.
	Kit.make("UITextSizeConstraint", { MaxTextSize = props.TextSize or 14, MinTextSize = 11, Parent = label })
	return plate, label
end

-- The ledge the showcase's cards stand on, and the warm light on the floor under them.
-- props: Position, Size (the board's box: width, 12), ZIndex, Parent
Foil.LEDGE = { border = 3, lip = 6, goldInset = 14, glow = Vector2.new(1 / 0.68, 1 / 0.68), glowTransparency = 0.25 }
function Foil.ledge(props)
	local spec = Foil.LEDGE
	local z = props.ZIndex or 1
	local size: Vector2 = props.Size
	local b = spec.border
	local holder = Kit.frame({ Name = "Ledge", Position = props.Position, Size = UDim2.fromOffset(size.X, size.Y + spec.lip), ZIndex = z, Parent = props.Parent })
	local position, frameSize = Foil.box(0, 0, size.X, size.Y, b)
	local shade = Kit.frame({ Name = "Shadow", Position = position + UDim2.fromOffset(0, spec.lip + 8), Size = frameSize + UDim2.fromOffset(0, 6), BackgroundColor3 = G.shadow.color, BackgroundTransparency = 0.55, ZIndex = z, Parent = holder })
	corner(shade, UDim.new(0.5, 0))
	local lip = Kit.frame({ Name = "Lip", Position = position + UDim2.fromOffset(0, spec.lip), Size = frameSize, BackgroundColor3 = F.ledge.lip, ZIndex = z, Parent = holder })
	corner(lip, UDim.new(0.5, 0))
	Kit.stroke(lip, INK, b)
	local face = Kit.frame({ Name = "Face", Position = position, Size = frameSize, BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = holder })
	corner(face, UDim.new(0.5, 0))
	Kit.stroke(face, INK, b)
	gradient(face, { { 0, F.ledge.top }, { 1, F.ledge.bottom } })
	local shine = Kit.frame({ Name = "Shine", Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -12, 0, 2), BackgroundColor3 = WHITE, BackgroundTransparency = 0.5, ZIndex = z + 2, Parent = face })
	corner(shine, 1)
	local gold = Kit.frame({ Name = "Gold", Position = UDim2.fromOffset(b + spec.goldInset, 0), Size = UDim2.new(1, -2 * (b + spec.goldInset), 0, 2), BackgroundColor3 = F.hairline, BackgroundTransparency = 0.25, ZIndex = z + 3, Parent = holder })
	corner(gold, 1)
	return holder
end

-- A soft warm light on the floor: the board's ellipse (`size`), drawn as the glow it fades out of.
function Foil.floorGlow(parent, centre: UDim2, size: Vector2, z: number)
	local spec = Foil.LEDGE
	return glow(parent, Theme.glazePalette.gold[2], UDim2.fromOffset(size.X * spec.glow.X, size.Y * spec.glow.Y), centre, spec.glowTransparency, z, "Floor")
end

-- ---- the collection meter -----------------------------------------------------------------------------

-- One slot per item, in order: gold when it is yours, white when it is the next one (breathing while
-- you can afford it), dark otherwise, a white ring on the one being shown. Each slot is a button.
-- Beside it the count in a gold pill (COMPLETE with a small crown when everything is owned), and over
-- it the word COLLECTION.
-- props: Count, Slot (size), Gap, PadX, PadY, Label (text size), CountText, CountSmall, CompleteText, ZIndex,
--        Parent, OnSlot(index)
-- Returns { frame, slots, count, set(owned, nextCan, showing), tick() }.
Foil.METER = { border = 3, slotBorder = 2.5, gap = 10, ringOut = 2.5, curScale = 1.25, countPad = 12, countLip = 4, labelX = 12, labelY = -14 }
function Foil.meter(props)
	local spec = Foil.METER
	local z = props.ZIndex or 1
	local count = props.Count
	local slot, gap, padX, padY = props.Slot, props.Gap or 5, props.PadX or 9, props.PadY or 5
	local b = spec.border
	local wellWidth = count * slot + (count - 1) * gap + 2 * padX + 2 * b
	local wellHeight = slot + 2 * padY + 2 * b
	local holder = Kit.frame({ Name = "Meter", Size = UDim2.fromOffset(wellWidth, wellHeight), ZIndex = z, Parent = props.Parent })
	Kit.text({ Name = "Caption", Position = UDim2.fromOffset(spec.labelX, props.LabelY or spec.labelY), Size = UDim2.fromOffset(160, props.Label or 11), Font = Theme.fontBodyHeavy, Text = "C O L L E C T I O N", TextSize = props.Label or 11, TextColor3 = F.label, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z, Parent = holder })
	local position, frameSize = Foil.box(0, 0, wellWidth, wellHeight, b)
	local well = Kit.frame({ Name = "Well", Position = position, Size = frameSize, BackgroundColor3 = F.well, ZIndex = z, Parent = holder })
	corner(well, UDim.new(0.5, 0))
	Kit.stroke(well, INK, b)
	local ring = Kit.frame({ Name = "GoldRing", Position = UDim2.fromOffset(-b, -b), Size = UDim2.new(1, 2 * b, 1, 2 * b), ZIndex = z, Parent = well })
	corner(ring, UDim.new(0.5, 0))
	Kit.stroke(ring, F.hairline, 1.5, 0.65)
	local inset = Kit.frame({ Name = "Inset", Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.6, ZIndex = z, Parent = well })
	corner(inset, 2)
	local slots = {}
	local gold = Theme.glazePalette.gold
	for index = 1, count do
		local button = Kit.make("TextButton", {
			Name = "Slot_" .. index,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(padX + (index - 1) * (slot + gap) + slot / 2, padY + slot / 2),
			Size = UDim2.fromOffset(slot - 2 * spec.slotBorder, slot - 2 * spec.slotBorder),
			BackgroundColor3 = F.slot,
			Text = "",
			AutoButtonColor = false,
			ZIndex = z + 1,
			Parent = well,
		})
		corner(button, UDim.new(0.5, 0))
		Kit.stroke(button, INK, spec.slotBorder)
		local fill = gradient(button, { { 0, gold[1] }, { 0.6, gold[2] }, { 1, gold[3] } }, 60)
		fill.Name = "Gold"
		fill.Enabled = false
		local current = Kit.frame({ Name = "Current", Position = UDim2.fromOffset(-spec.slotBorder - spec.ringOut, -spec.slotBorder - spec.ringOut), Size = UDim2.new(1, 2 * (spec.slotBorder + spec.ringOut), 1, 2 * (spec.slotBorder + spec.ringOut)), ZIndex = z + 1, Visible = false, Parent = button })
		corner(current, UDim.new(0.5, 0))
		Kit.stroke(current, WHITE, spec.ringOut)
		button.Activated:Connect(function()
			if props.OnSlot then
				props.OnSlot(index)
			end
		end)
		slots[index] = button
	end
	-- The count, in a gold pill.
	local countPill = Kit.frame({ Name = "Count", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, wellWidth + spec.gap + b, 0.5, -1), Size = UDim2.fromOffset(0, (props.CountHeight or 30) - 2 * b), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z, Parent = holder })
	local countLip = Kit.frame({ Name = "Lip", Position = UDim2.fromOffset(0, spec.countLip), Size = UDim2.fromScale(1, 1), BackgroundColor3 = gold[4], ZIndex = z, Parent = countPill })
	corner(countLip, UDim.new(0.5, 0))
	Kit.stroke(countLip, INK, b)
	local countFace = Kit.frame({ Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = countPill })
	corner(countFace, UDim.new(0.5, 0))
	Kit.stroke(countFace, INK, b)
	gradient(countFace, { { 0, gold[1] }, { 1, gold[2] } })
	local countRow = Kit.frame({ Name = "Row", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z + 2, Parent = countPill })
	Kit.list(countRow, Enum.FillDirection.Horizontal, 2, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	Kit.padding(countRow, spec.countPad - b, 2, spec.countPad - b, 0)
	local crown = Kit.icon("crown", { Name = "Crown", Size = (props.CompleteText or 16) + 4, LayoutOrder = 0, ZIndex = z + 2, Parent = countRow })
	crown.Visible = false
	local countText = Kit.text({ Name = "Value", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontDisplay, Text = "0", TextSize = props.CountText or 22, TextColor3 = INK, LayoutOrder = 1, ZIndex = z + 2, Parent = countRow })
	local ofText = Kit.text({ Name = "Of", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontDisplay, Text = "/" .. count, TextSize = props.CountSmall or 14, TextColor3 = INK, TextTransparency = 0.25, TextYAlignment = Enum.TextYAlignment.Bottom, LayoutOrder = 2, ZIndex = z + 2, Parent = countRow })
	local countScale = Kit.scaleOf(countPill)

	local meter = { frame = holder, slots = slots, count = countPill, width = wellWidth, height = wellHeight }
	local breath
	-- owned: how many are yours (in order); nextCan: the next one can be bought now; showing: the slot
	-- with the white ring.
	function meter.set(owned: number, nextCan: boolean, showing: number?)
		for index, button in slots do
			local mine = index <= owned
			button.Gold.Enabled = mine
			button.BackgroundColor3 = mine and WHITE or (index == owned + 1 and WHITE or F.slot)
			local isCurrent = index == showing
			button.Current.Visible = isCurrent
			Kit.scaleOf(button).Scale = isCurrent and spec.curScale or 1
		end
		if breath then
			breath:Cancel()
			breath = nil
		end
		local nextSlot = slots[owned + 1]
		if nextSlot and nextCan and not Motion.reduced() then
			breath = game:GetService("TweenService"):Create(nextSlot, TweenInfo.new(Motion.idle.slotBreath / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundColor3 = F.better })
			breath:Play()
		end
		local complete = owned >= count
		crown.Visible = complete
		countText.Text = complete and "COMPLETE" or tostring(owned)
		countText.TextSize = complete and (props.CompleteText or 16) or (props.CountText or 22)
		ofText.Visible = not complete
	end
	-- The count ticking (a buy).
	function meter.tick()
		if Kit.still() then
			return
		end
		local spin = Motion.buy
		countScale.Scale = spin.tickScale
		countPill.Rotation = spin.tickTilt
		Kit.tween(countScale, spin.meterTick, { Scale = 1 }, Enum.EasingStyle.Back)
		Kit.tween(countPill, spin.meterTick, { Rotation = 0 }, Enum.EasingStyle.Back)
	end
	function meter.stop()
		if breath then
			breath:Cancel()
			breath = nil
		end
	end
	return meter
end

-- ---- the state strip ---------------------------------------------------------------------------------

-- The strip along a card's bottom that says where the item stands (Theme.foil.strips): OWNED, IN HAND,
-- the price, a locked price, or YOUR NEXT BALL. props: Position, Size, Radius, Border, TextSize,
-- IconSize, ZIndex, Parent. Returns { frame, set(kind, text, icon) }.
function Foil.strip(props)
	local z = props.ZIndex or 1
	local b = props.Border or 3
	local frame = Kit.frame({ Name = "Strip", Position = props.Position, Size = props.Size, AnchorPoint = props.AnchorPoint or Vector2.zero, BackgroundColor3 = WHITE, ZIndex = z, Parent = props.Parent })
	corner(frame, (props.Radius or 12) - b)
	Kit.stroke(frame, INK, b)
	local tint = gradient(frame, { { 0, WHITE }, { 1, WHITE } })
	local row = Kit.frame({ Name = "Row", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z + 1, Parent = frame })
	Kit.list(row, Enum.FillDirection.Horizontal, 5, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local icon = Kit.icon("check", { Name = "Glyph", Size = props.IconSize or 24, LayoutOrder = 1, ZIndex = z + 1, Parent = row })
	local label = Kit.text({ Name = "Label", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontUI, TextSize = props.TextSize or 17, LayoutOrder = 2, ZIndex = z + 1, Parent = row })
	local stroke = Kit.textStroke(label, INK, 2)
	local strip = { frame = frame, label = label }
	function strip.set(kind: string, text: string, iconName: string?)
		local spec = F.strips[kind]
		local colours
		if spec.palette then
			local palette = Theme.paletteIn(spec.palette, "glaze")
			colours = ColorSequence.new({ ColorSequenceKeypoint.new(0, palette[1]), ColorSequenceKeypoint.new(0.55, palette[2]), ColorSequenceKeypoint.new(1, palette[3]) })
		else
			colours = ColorSequence.new(spec.fill[1], spec.fill[2])
		end
		tint.Color = colours
		label.Text = text
		label.TextColor3 = spec.text
		label.Font = spec.display and Theme.fontDisplay or Theme.fontUI
		stroke.Enabled = spec.outlined == true
		local name = iconName == nil and spec.icon or iconName
		icon.Visible = name ~= nil and name ~= false and name ~= ""
		if icon.Visible then
			Icons.apply(icon, name)
		end
	end
	return strip
end

-- ---- the collectible card ----------------------------------------------------------------------------

-- A card for one item, in the item's own frame colours (light, base, dark, lip, the picture window's
-- inner and outer colour): its picture breaking out of the top of its window, its number, name,
-- multiplier, a line of flavour (featured only) and its state strip; the seal (owned), the padlock
-- (locked), the NEXT flag; the gold ring (picked) or the cyan ring (in hand); a focus ring.
-- props: Kind ("featured" | "grid"), Compact (the phone board's type), Frame ({ Color3 } x 6),
--        Number (index), Of (how many), Name, Multiplier, Flavour, Art (function(image) -> boolean:
--        shows the real picture, false when there is none yet), Fallback (Color3: today's tinted ball
--        icon stands in), Canvas (true: in a CanvasGroup, for its brightness and fade), ZIndex,
--        Parent, OnClick
-- Returns the card object (see the functions on it below).
local function merged(kind: string, compact: boolean?)
	local base = Foil.CARD[kind]
	local over = compact and Foil.CARD[kind .. "Compact"] or nil
	local spec = table.clone(base)
	if over then
		for key, value in over do
			spec[key] = value
		end
	end
	return spec
end
Foil.cardSpec = merged

function Foil.card(props)
	local spec = merged(props.Kind or "featured", props.Compact)
	local size: Vector2 = spec.size
	local b, lip, m = spec.border, spec.lip, spec.margin
	local z = props.ZIndex or 1
	local inner = spec.radius - b
	local frame: { Color3 } = props.Frame

	-- The group: the card and the room round it. Anchored at the card's bottom centre, the point it
	-- scales about (the board's transform-origin 50% 100%).
	local groupSize = Vector2.new(size.X + 2 * m, size.Y + lip + 2 * m)
	local group = Kit.make(props.Canvas and "CanvasGroup" or "Frame", {
		Name = props.Name or ("Card_" .. props.Number),
		Size = UDim2.fromOffset(groupSize.X, groupSize.Y),
		AnchorPoint = Vector2.new(0.5, (m + size.Y) / groupSize.Y),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = z,
		Parent = props.Parent,
	})
	-- Everything moves together inside the group (a hover lifts this).
	local body = Kit.frame({ Name = "Body", Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = group })
	-- The card box, at (m, m) in the group; the face is its inside.
	local box = Kit.frame({ Name = "Box", Position = UDim2.fromOffset(m, m), Size = UDim2.fromOffset(size.X, size.Y + lip), ZIndex = z, Parent = body })
	local framePosition, frameSize = Foil.box(0, 0, size.X, size.Y, b)

	-- Gold ring (picked) and its glow, behind the card.
	local ringSpec = spec.ring
	local ringBox = Vector2.new(frameSize.X.Offset + 2 * ringSpec.out, frameSize.Y.Offset + 2 * ringSpec.out)
	local ring = Kit.frame({ Name = "Ring", Position = framePosition - UDim2.fromOffset(ringSpec.out, ringSpec.out), Size = UDim2.fromOffset(ringBox.X, ringBox.Y), ZIndex = z, Visible = false, Parent = box })
	local _, haloStrokes = Foil.halo(ring, ringSpec.radius, F.halo, z)
	local outerInk = Kit.frame({ Name = "OuterInk", Size = UDim2.fromScale(1, 1), ZIndex = z + 1, Parent = ring })
	corner(outerInk, ringSpec.radius)
	Kit.stroke(outerInk, INK, ringSpec.ink)
	local goldBand = Kit.frame({ Name = "Gold", Position = UDim2.fromOffset(ringSpec.gold, ringSpec.gold), Size = UDim2.new(1, -2 * ringSpec.gold, 1, -2 * ringSpec.gold), ZIndex = z + 1, Parent = ring })
	corner(goldBand, ringSpec.radius - ringSpec.gold)
	Kit.stroke(goldBand, Theme.glazePalette.gold[2], ringSpec.gold)
	local innerInk = Kit.frame({ Name = "InnerInk", Position = UDim2.fromOffset(ringSpec.gold + ringSpec.ink, ringSpec.gold + ringSpec.ink), Size = UDim2.new(1, -2 * (ringSpec.gold + ringSpec.ink), 1, -2 * (ringSpec.gold + ringSpec.ink)), ZIndex = z + 1, Parent = ring })
	corner(innerInk, ringSpec.radius - ringSpec.gold - ringSpec.ink)
	Kit.stroke(innerInk, INK, ringSpec.ink)

	-- In hand: a cyan ring round the card and its lip.
	local handRing = Kit.frame({ Name = "HandRing", Size = UDim2.fromScale(1, 1), ZIndex = z + 1, Visible = false, Parent = box })
	corner(handRing, spec.radius)
	Kit.stroke(handRing, F.inHandRing, spec.handRing)

	-- Lip and face.
	local cardLip = Kit.frame({ Name = "Lip", Position = framePosition + UDim2.fromOffset(0, lip), Size = frameSize, BackgroundColor3 = frame[4], ZIndex = z + 2, Parent = box })
	corner(cardLip, inner)
	Kit.stroke(cardLip, INK, b)
	local face = Kit.frame({ Name = "Face", Position = framePosition, Size = frameSize, BackgroundColor3 = WHITE, ZIndex = z + 3, Parent = box })
	corner(face, inner)
	Kit.stroke(face, INK, b)
	local faceTint = gradient(face, { { 0, frame[1] }, { 0.46, frame[2] }, { 1, frame[3] } }, 70)
	-- The inside edge catching the light, and a little shade along the bottom.
	local edge = Kit.frame({ Name = "Edge", Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), ZIndex = z + 3, Parent = face })
	corner(edge, inner - 2)
	Kit.stroke(edge, WHITE, 2, 0.5)
	local bottom = Kit.frame({ Name = "BottomShade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = z + 3, Parent = face })
	corner(bottom, inner)
	local bottomGradient = Instance.new("UIGradient")
	bottomGradient.Rotation = 90
	local shadeFrom = 1 - 8 / frameSize.Y.Offset
	bottomGradient.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(shadeFrom - 0.001, 1), NumberSequenceKeypoint.new(shadeFrom, 0.85), NumberSequenceKeypoint.new(1, 0.85) })
	bottomGradient.Parent = bottom

	-- The picture's window: the item's own light behind it, rays, a little shade at the bottom.
	local w = spec.well
	local wellPosition, wellSize = Foil.box(w.inset, w.inset, frameSize.X.Offset - 2 * w.inset, w.height, w.border)
	local well = Kit.frame({ Name = "Well", Position = wellPosition, Size = wellSize, BackgroundColor3 = frame[6], ClipsDescendants = true, ZIndex = z + 4, Parent = face })
	corner(well, w.radius - w.border)
	Kit.stroke(well, INK, w.border)
	local wellGlow = glow(well, frame[5], UDim2.fromScale(1.5, 1.6), UDim2.fromScale(0.5, 0.58), 0, z + 4, "Light")
	local wellWhite = glow(well, WHITE, UDim2.fromScale(0.75, 0.8), UDim2.fromScale(0.5, 0.58), 0.1, z + 4, "Core")
	local rays = Kit.icon("fx_rays", { Name = "Rays", Size = UDim2.fromOffset(wellSize.X.Offset * 1.9, wellSize.X.Offset * 1.9), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58), ZIndex = z + 4, Parent = well })
	rays.ImageTransparency = 0.5
	local wellShade = Kit.frame({ Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(20, 10, 70), ZIndex = z + 4, Parent = well })
	local wellShadeGradient = Instance.new("UIGradient")
	wellShadeGradient.Rotation = 90
	wellShadeGradient.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.55, 1), NumberSequenceKeypoint.new(1, 0.72) })
	wellShadeGradient.Parent = wellShade

	-- The picture: wider than its window, breaking out of the top, with a shadow under it.
	local a = spec.art
	local inside = frameSize.X.Offset
	local artHolder = Kit.frame({ Name = "ArtHolder", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(inside / 2, a.top + a.size / 2), Size = UDim2.fromOffset(a.size, a.size), ZIndex = z + 5, Parent = face })
	-- What floats (the idle bob moves this; the arrival moves the holder).
	local float = Kit.frame({ Name = "Float", Size = UDim2.fromScale(1, 1), ZIndex = z + 5, Parent = artHolder })
	local artShadow = Kit.make("ImageLabel", { Name = "Shadow", Position = UDim2.fromOffset(0, a.shadow), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageColor3 = Color3.fromRGB(10, 4, 40), ImageTransparency = 0.6, ZIndex = z + 5, Parent = float })
	local art = Kit.make("ImageLabel", { Name = "Art", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z + 6, Parent = float })
	-- The stand-in: today's tinted ball icon, where the picture's ball would be (Art.BALL_CENTRE).
	local fallbackSize = Art.BALL_DIAMETER / 0.88
	local fallback = Kit.icon("ballwhite", { Name = "Fallback", Size = UDim2.fromScale(fallbackSize, fallbackSize), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(Art.BALL_CENTRE.X, Art.BALL_CENTRE.Y), Color = props.Fallback or WHITE, ZIndex = z + 6, Parent = float })
	local fallbackShadow = Kit.icon("ballwhite", { Name = "FallbackShadow", Size = UDim2.fromScale(fallbackSize, fallbackSize), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(Art.BALL_CENTRE.X, 0, Art.BALL_CENTRE.Y, a.shadow), Color = Color3.fromRGB(10, 4, 40), ZIndex = z + 5, Parent = float })
	fallbackShadow.ImageTransparency = 0.6

	-- Number, name, multiplier, flavour.
	local n = spec.number
	local numberPill = Kit.frame({ Name = "Number", Position = UDim2.fromOffset(n.x + 2, n.y + 2), Size = UDim2.fromOffset(0, n.height - 4), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = INK, ZIndex = z + 7, Parent = face })
	corner(numberPill, UDim.new(0.5, 0))
	Kit.stroke(numberPill, WHITE, 2, 0.1)
	local numberText = Kit.text({ Name = "Text", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontUI, TextSize = n.text, RichText = true, ZIndex = z + 7, Parent = numberPill })
	Kit.padding(numberText, n.small and 6 or 4, 0, n.small and 6 or 4, 0)
	local two = string.format("%02d", props.Number)
	numberText.Text = n.small and string.format('%s<font size="%d" transparency="0.3">/%d</font>', two, math.floor(n.small + 0.5), props.Of or 12) or tostring(props.Number)
	local nm = spec.name
	local nameLabel = Kit.label({ Name = "Name", Position = UDim2.fromOffset(2, nm.top), Size = UDim2.new(1, -4, 0, nm.height), Font = Theme.fontDisplay, Text = string.upper(props.Name or ""), TextSize = nm.text, TextScaled = true, Stroke = nm.stroke, ZIndex = z + 7, Parent = face })
	Kit.make("UITextSizeConstraint", { MaxTextSize = nm.text, MinTextSize = 10, Parent = nameLabel })
	local mx = spec.mult
	local multLabel = Kit.label({ Name = "Multiplier", Position = UDim2.fromOffset(0, mx.top), Size = UDim2.new(1, 0, 0, mx.height), Font = Theme.fontDisplay, Text = props.Multiplier or "", TextSize = mx.text, TextColor3 = F.multiplier, Stroke = mx.stroke, ZIndex = z + 7, Parent = face })
	local flavour
	if spec.flavour then
		local fl = spec.flavour
		flavour = Kit.frame({ Name = "Flavour", Position = UDim2.fromOffset(fl.side, fl.top), Size = UDim2.new(1, -2 * fl.side, 0, fl.height), BackgroundColor3 = INK, BackgroundTransparency = 0.54, ZIndex = z + 7, Parent = face })
		corner(flavour, 9)
		Kit.text({ Name = "Text", Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -12, 1, 0), Font = Theme.fontBody, Text = props.Flavour or "", TextSize = fl.text, TextWrapped = true, ZIndex = z + 7, Parent = flavour })
	end
	-- The state strip.
	local s = spec.strip
	local strip = Foil.strip({ Position = UDim2.new(0, s.side + s.border, 1, -s.bottom - s.height + s.border), Size = UDim2.new(1, -2 * (s.side + s.border), 0, s.height - 2 * s.border), Radius = s.radius, Border = s.border, TextSize = s.text, IconSize = s.icon, ZIndex = z + 8, Parent = face })

	-- Seal (owned), padlock (locked), NEXT flag.
	local se = spec.seal
	local seal = Kit.frame({ Name = "Seal", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, se.out - se.size / 2, 0, -se.out + se.size / 2), Size = UDim2.fromOffset(se.size, se.size), ZIndex = z + 9, Visible = false, Parent = face })
	local sealBack = Kit.frame({ Name = "Edge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.86, 0.86), BackgroundColor3 = WHITE, ZIndex = z + 9, Parent = seal })
	corner(sealBack, UDim.new(0.5, 0))
	Kit.icon("check", { Name = "Glyph", Size = UDim2.fromScale(1, 1), ZIndex = z + 10, Parent = seal })
	local lk = spec.lock
	local padlock = Kit.icon("locked", { Name = "Padlock", Size = lk.size, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -lk.right, 0, lk.top), ZIndex = z + 9, Parent = face })
	padlock.Visible = false
	local fg = spec.flag
	local flag = Kit.tag({ Name = "Flag", Text = "NEXT", Color = "gold", Font = Theme.fontDisplay, TextSize = fg.text, Height = fg.height, PadX = 12, StrokeThickness = 3, ZIndex = z + 12, Parent = face }) -- over the focus ring
	flag.AnchorPoint = Vector2.new(0.5, 0.5)
	flag.Position = fg.top and UDim2.new(0.5, 0, 0, fg.top + fg.height / 2 - b) or UDim2.new(0.5, 0, 1, -fg.bottom - fg.height / 2 + b)
	flag.Rotation = fg.tilt
	flag.Visible = false
	local play = Foil.sweep(face, z + 8, 0.7)
	local focus = Foil.focusRing(face, inner + b, z + 11)

	-- The whole card is a button.
	local button = Kit.make("TextButton", { Name = "Hit", Position = UDim2.fromOffset(m, m), Size = UDim2.fromOffset(size.X, size.Y + lip), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = z + 12, Parent = group })
	if props.OnClick then
		button.Activated:Connect(function()
			props.OnClick()
		end)
	end

	local card = { group = group, body = body, button = button, face = face, art = art, artHolder = artHolder, float = float, ring = ring, halo = haloStrokes, rays = rays, seal = seal, flag = flag, strip = strip, focus = focus, spec = spec, size = size, sweep = play, multiplier = multLabel }
	card.artRest, card.artSize = artHolder.Position, artHolder.Size -- where the picture rests (motion returns it there)
	local artShown = false
	local artColour = WHITE
	-- Shows the picture (or the stand-in while there is none).
	function card.refreshArt()
		artShown = props.Art and props.Art(art) or false
		if artShown then
			artShadow.Image = art.Image
			artShadow.ImageContent = art.ImageContent
			artShadow.ImageRectOffset = art.ImageRectOffset
			artShadow.ImageRectSize = art.ImageRectSize
		end
		art.Visible = artShown
		artShadow.Visible = artShown
		fallback.Visible = not artShown
		fallbackShadow.Visible = not artShown
	end
	-- state: "owned" | "inHand" | "next" | "locked"; info: { can (the next one is affordable),
	-- price (text), featured (the showcase's middle card) }.
	function card.setState(state: string, info)
		info = info or {}
		local locked = state == "locked"
		local colours = locked and Foil.lockedColours(frame) or frame
		faceTint.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, colours[1]), ColorSequenceKeypoint.new(0.46, colours[2]), ColorSequenceKeypoint.new(1, colours[3]) })
		cardLip.BackgroundColor3 = colours[4]
		well.BackgroundColor3 = colours[6]
		wellGlow.ImageColor3 = colours[5]
		wellWhite.ImageTransparency = locked and 0.7 or 0.1
		rays.ImageTransparency = locked and 0.82 or 0.5
		artColour = locked and F.lockedArt or WHITE
		art.ImageColor3 = artColour
		fallback.ImageColor3 = locked and (props.Fallback or WHITE):Lerp(F.slate[2], 0.3) or (props.Fallback or WHITE)
		multLabel.TextColor3 = locked and F.multiplierLocked or F.multiplier
		padlock.Visible = locked
		seal.Visible = state == "owned"
		handRing.Visible = state == "inHand"
		flag.Visible = state == "next" and not info.featured
		if flavour then
			flavour.Visible = info.featured == true
		end
		if state == "owned" then
			strip.set("owned", "OWNED")
		elseif state == "inHand" then
			strip.set("inHand", "IN HAND", false)
		elseif state == "next" and info.featured then
			strip.set("featuredNext", info.nextText or "YOUR NEXT BALL", false)
		elseif state == "next" then
			strip.set(info.can and "nextAffordable" or "nextNotYet", info.price or "")
		else
			strip.set("locked", info.price or "")
		end
	end
	function card.setPicked(on: boolean)
		ring.Visible = on
	end
	function card.setFocus(on: boolean)
		focus.Visible = on
	end
	return card
end

-- ---- moments ------------------------------------------------------------------------------------------

-- The seal stamped onto a card (a buy): it lands big and turned, overshoots, settles.
function Foil.stampSeal(card)
	local seal = card.seal
	seal.Visible = true
	if Kit.still() then
		return
	end
	local spec = Motion.buy
	local scale = Kit.scaleOf(seal)
	scale.Scale = spec.sealFrom
	seal.Rotation = spec.sealSpin
	Kit.tween(scale, spec.sealStamp, { Scale = 1 }, Enum.EasingStyle.Back)
	Kit.tween(seal, spec.sealStamp, { Rotation = 0 }, Enum.EasingStyle.Back)
end

-- A short burst of gold confetti inside `parent` (a frame that clips), from the top, once.
function Foil.confetti(parent: GuiObject, z: number)
	if Kit.still() then
		return
	end
	local spec = Motion.complete
	local gold = Theme.glazePalette.gold
	local colours = { gold[1], gold[2], gold[3], WHITE }
	local size = parent.AbsoluteSize
	local scale = parent.AbsoluteSize.X > 0 and (parent.Size.X.Offset > 0 and parent.Size.X.Offset / parent.AbsoluteSize.X or 1) or 1
	local width, height = size.X * scale, size.Y * scale
	for index = 1, spec.pieces do
		local x = math.random() * width
		local piece = Kit.frame({
			Name = "Confetti",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, -10 - math.random() * 40),
			Size = UDim2.fromOffset(6 + math.random() * 6, 10 + math.random() * 8),
			Rotation = math.random() * 360,
			BackgroundColor3 = colours[(index % #colours) + 1],
			ZIndex = z,
			Parent = parent,
		})
		Kit.stroke(piece, INK, 1.5)
		local time = spec.time * (0.7 + math.random() * 0.5)
		Kit.tween(piece, time, { Position = UDim2.fromOffset(x + (math.random() - 0.5) * 160, height * (0.55 + math.random() * 0.4)), Rotation = piece.Rotation + (math.random() - 0.5) * 540, BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		task.delay(time, function()
			piece:Destroy()
		end)
	end
end

return Foil
