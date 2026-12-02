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

local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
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
	spotlight = { width = 620, height = 1000, at = 0.2, transparency = 0.3 },
	-- The light: the edge colour, then the mid and centre colours as soft glows round (50%, 38%).
	light = { at = Vector2.new(0.5, 0.38), mid = Vector2.new(1.9, 1.75), centre = Vector2.new(1.2, 1.25) },
	-- The dark edges and corners (the board's radial falls to the edge colour): a band of the edge
	-- colour along each side, solid at the edge and gone by its inner end (`fade`: transparency at its
	-- middle). Shares of the window; the corners get two bands.
	edges = { side = 0.26, top = 0.22, bottom = 0.3, fade = 0.45 },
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
		-- (The compact layout's type is never under 15: the board's flavour 13 and number 12.5 are raised.)
		flavour = { top = 279, height = 38, side = 10, text = 15 },
		strip = { side = 8, bottom = 8, height = 40, border = 3, radius = 12, text = 20, icon = 27 },
		number = { x = 14, y = 14, height = 25, text = 16, small = 15 },
	},
	gridCompact = {
		size = Vector2.new(168, 200),
		well = { inset = 5, height = 96, border = 3, radius = 12 },
		art = { size = 168, top = -22, shadow = 6 },
		name = { top = 104, height = 22, text = 17, stroke = 2 },
		mult = { top = 126, height = 30, text = 27, stroke = 3 },
		strip = { side = 5, bottom = 5, height = 34, border = 3, radius = 10, text = 17, icon = 22 },
		number = { x = 9, y = 9, height = 25, text = 15 },
		lock = { size = 28, right = 10, top = 74 },
		flag = { top = -14, height = 22, text = 15, tilt = -3 },
	},
}

-- The focus ring a gamepad shows on what it acts on (tokens.json `input.gamepad.focusRing`).
Foil.FOCUS = { thickness = 4, gap = 5 }

-- ---- helpers ------------------------------------------------------------------------------------------

-- A multiplier as the game writes it (Format.mult), shown with the real multiplication sign: the
-- display face draws x as a capital X (LuckiestGuy has no lower case), and draws the sign at its own
-- weight. Display only; Format is unchanged.
Foil.TIMES = "\u{00D7}"
function Foil.mult(value: number): string
	return (string.gsub(Format.mult(value), "^x", Foil.TIMES))
end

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
-- (Reach: first + steps * step design pixels past the ring.)
Foil.HALO = { steps = 10, step = 3, first = 1, transparency = 0.92, breath = 0.87 }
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
	band.Destroying:Connect(function()
		if loop then
			loop:Cancel()
			loop = nil
		end
	end)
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
function Foil.glyph(parent: GuiObject, text: string, position: UDim2, z: number, size: number?)
	local cap = Kit.tag({ Name = "Glyph_" .. text, Text = text, Color = "navy", TextSize = size or 13, Height = (size or 13) + 9, PadX = 7, Drop = false, ZIndex = z, Parent = parent })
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
	local edges = spec.edges
	for _, band in {
		{ "EdgeLeft", UDim2.fromScale(0, 0), UDim2.fromScale(edges.side, 1), 0 },
		{ "EdgeRight", UDim2.fromScale(1 - edges.side, 0), UDim2.fromScale(edges.side, 1), 180 },
		{ "EdgeTop", UDim2.fromScale(0, 0), UDim2.fromScale(1, edges.top), 90 },
		{ "EdgeBottom", UDim2.fromScale(0, 1 - edges.bottom), UDim2.fromScale(1, edges.bottom), 270 },
	} do
		local frame = Kit.frame({ Name = band[1], Position = band[2], Size = band[3], BackgroundColor3 = F.window.edge, BackgroundTransparency = 0, ZIndex = z + 1, Parent = bg })
		local fade = Instance.new("UIGradient")
		fade.Rotation = band[4]
		fade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, edges.fade), NumberSequenceKeypoint.new(1, 1) })
		fade.Parent = frame
	end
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
	local close = Kit.closeButton({
		Name = props.CloseName or "PanelClose",
		AnchorPoint = Vector2.new(0.5, 0),
		-- Its centre stays where the board's is when a touch screen makes it bigger.
		Position = UDim2.new(1, -b - c.right - c.size / 2, 0, b + c.top + G.outline - (closeSize - c.size) / 2),
		Size = UDim2.fromOffset(closeSize - 2 * G.outline, closeSize - 2 * G.outline + c.lip),
		-- The X is drawn on it (Kit.cross), a little smaller than the icon it replaces: its outline is its own.
		Cross = math.floor(c.icon * closeSize / c.size * 0.9 + 0.5),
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
		if Kit.blockActivation and Kit.blockActivation() then
			return
		end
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
	Kit.make("UITextSizeConstraint", { MaxTextSize = props.TextSize or 14, MinTextSize = props.MinTextSize or 11, Parent = label })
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
	Kit.text({ Name = "Caption", Position = UDim2.fromOffset(spec.labelX, props.LabelY or spec.labelY), Size = UDim2.fromOffset(160, props.Label or 11), Font = Theme.fontBodyHeavy, Text = props.Caption or "C O L L E C T I O N", TextSize = props.Label or 11, TextColor3 = F.label, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z, Parent = holder })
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
	local breath, breathKey = nil, nil
	-- owned: how many are yours (in order); nextCan: the next one can be bought now; showing: the slot
	-- with the white ring.
	function meter.set(owned: number, nextCan: boolean, showing: number?)
		-- The breath is made again only when the breathing slot or its on/off changes, so a refresh does
		-- not restart it.
		local nextSlot = slots[owned + 1]
		local key = (nextSlot and nextCan and not Motion.reduced()) and (owned + 1) or nil
		local keep = key ~= nil and key == breathKey
		for index, button in slots do
			local mine = index <= owned
			button.Gold.Enabled = mine
			if not (keep and index == key) then
				button.BackgroundColor3 = mine and WHITE or (index == owned + 1 and WHITE or F.slot)
			end
			local isCurrent = index == showing
			button.Current.Visible = isCurrent
			Kit.scaleOf(button).Scale = isCurrent and spec.curScale or 1
		end
		if not keep then
			if breath then
				breath:Cancel()
				breath = nil
			end
			breathKey = key
			if key then
				nextSlot.BackgroundColor3 = WHITE
				breath = game:GetService("TweenService"):Create(nextSlot, TweenInfo.new(Motion.idle.slotBreath / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundColor3 = F.better })
				breath:Play()
			end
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
		breathKey = nil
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
			Kit.applyIcon(icon, name)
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

	-- Gold ring (picked) and its glow, behind the card: built the first time the card is picked (most
	-- cards never are, and a halo is thirty frames).
	local ringSpec = spec.ring
	local ringBox = Vector2.new(frameSize.X.Offset + 2 * ringSpec.out, frameSize.Y.Offset + 2 * ringSpec.out)
	local ring, haloStrokes
	local function buildRing()
		ring = Kit.frame({ Name = "Ring", Position = framePosition - UDim2.fromOffset(ringSpec.out, ringSpec.out), Size = UDim2.fromOffset(ringBox.X, ringBox.Y), ZIndex = z, Visible = false, Parent = box })
		haloStrokes = select(2, Foil.halo(ring, ringSpec.radius, F.halo, z))
		local outerInk = Kit.frame({ Name = "OuterInk", Size = UDim2.fromScale(1, 1), ZIndex = z + 1, Parent = ring })
		corner(outerInk, ringSpec.radius)
		Kit.stroke(outerInk, INK, ringSpec.ink)
		local goldBand = Kit.frame({ Name = "Gold", Position = UDim2.fromOffset(ringSpec.gold, ringSpec.gold), Size = UDim2.new(1, -2 * ringSpec.gold, 1, -2 * ringSpec.gold), ZIndex = z + 1, Parent = ring })
		corner(goldBand, ringSpec.radius - ringSpec.gold)
		Kit.stroke(goldBand, Theme.glazePalette.gold[2], ringSpec.gold)
		local innerInk = Kit.frame({ Name = "InnerInk", Position = UDim2.fromOffset(ringSpec.gold + ringSpec.ink, ringSpec.gold + ringSpec.ink), Size = UDim2.new(1, -2 * (ringSpec.gold + ringSpec.ink), 1, -2 * (ringSpec.gold + ringSpec.ink)), ZIndex = z + 1, Parent = ring })
		corner(innerInk, ringSpec.radius - ringSpec.gold - ringSpec.ink)
		Kit.stroke(innerInk, INK, ringSpec.ink)
	end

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
	local focus -- the gamepad's ring: built when first needed

	-- The whole card is a button.
	local button = Kit.make("TextButton", { Name = "Hit", Position = UDim2.fromOffset(m, m), Size = UDim2.fromOffset(size.X, size.Y + lip), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = z + 12, Parent = group })
	if props.OnClick then
		button.Activated:Connect(function()
			if Kit.blockActivation and Kit.blockActivation() then
				return
			end
			props.OnClick()
		end)
	end

	local card = { group = group, body = body, button = button, face = face, art = art, artHolder = artHolder, float = float, rays = rays, seal = seal, flag = flag, strip = strip, spec = spec, size = size, sweep = play, multiplier = multLabel }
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
		if on and not ring then
			buildRing()
			card.ring, card.halo = ring, haloStrokes
		end
		if ring then
			ring.Visible = on
		end
	end
	function card.setFocus(on: boolean)
		if on and not focus then
			focus = Foil.focusRing(face, inner + b, z + 11)
			card.focus = focus
		end
		if focus then
			focus.Visible = on
		end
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
-- size: the area's size in design pixels (the window's inside); measured on screen it would be in
-- screen pixels, wrong under a fit scale.
function Foil.confetti(parent: GuiObject, z: number, size: Vector2)
	if Kit.still() then
		return
	end
	local spec = Motion.complete
	local gold = Theme.glazePalette.gold
	local colours = { gold[1], gold[2], gold[3], WHITE }
	local width, height = size.X, size.Y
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


-- ---- Stage 3A: the parts Moves and LOCK IN add -------------------------------------------------------

-- Shows a picture cut to a window of it: `top` and `size` in the picture's own 512-unit frame, centred
-- on x = 250 (the art's centre line). Returns false when there is no picture to show yet.
Foil.ART_FRAME = 512
function Foil.applyCrop(image: ImageLabel, kind: string, index: number, top: number, size: number): boolean
	if not Art.apply(image, kind, index) then
		return false
	end
	-- In units of the image actually shown: the atlas's cell, or a dev preview of any size.
	local picture = (Art.pictures :: any)[kind][index]
	local side = picture.rect[3]
	if image.ImageRectSize.X <= 0 then
		local ok, object = pcall(function()
			return image.ImageContent.Object
		end)
		if ok and object and object:IsA("EditableImage") then
			side = object.Size.X
		end
	end
	local k = side / Foil.ART_FRAME
	local base = image.ImageRectSize.X > 0 and image.ImageRectOffset or Vector2.zero
	image.ImageRectOffset = base + Vector2.new((250 - size / 2) * k, top * k)
	image.ImageRectSize = Vector2.new(size * k, size * k)
	return true
end

-- A small pill with a number (a card's or a medallion's).
local function numberPill(parent, text: string, x: number, y: number, height: number, textSize: number, z: number)
	local pill = Kit.frame({ Name = "Number", Position = UDim2.fromOffset(x + 2, y + 2), Size = UDim2.fromOffset(0, height - 4), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = INK, ZIndex = z, Parent = parent })
	corner(pill, UDim.new(0.5, 0))
	Kit.stroke(pill, WHITE, 2, 0.1)
	local label = Kit.text({ Name = "Text", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontUI, Text = text, TextSize = textSize, ZIndex = z, Parent = pill })
	Kit.padding(label, 5, 0, 5, 0)
	return pill, label
end
Foil.numberPill = numberPill

-- A gold ring round a box (the picked card): ink, gold, ink, and its halo. Returns the ring and its
-- halo's strokes. `out`: how far outside the box; radius: the ring's outer corner.
function Foil.goldRing(parent: GuiObject, out: number, radius: number, gold: number, ink: number, z: number)
	local ring = Kit.frame({ Name = "Ring", Position = UDim2.fromOffset(-out, -out), Size = UDim2.new(1, 2 * out, 1, 2 * out), ZIndex = z, Visible = false, Parent = parent })
	local strokes = select(2, Foil.halo(ring, radius, F.halo, z))
	local outer = Kit.frame({ Name = "OuterInk", Size = UDim2.fromScale(1, 1), ZIndex = z + 1, Parent = ring })
	corner(outer, radius)
	Kit.stroke(outer, INK, ink)
	local band = Kit.frame({ Name = "Gold", Position = UDim2.fromOffset(gold, gold), Size = UDim2.new(1, -2 * gold, 1, -2 * gold), ZIndex = z + 1, Parent = ring })
	corner(band, radius - gold)
	Kit.stroke(band, Theme.glazePalette.gold[2], gold)
	local inner = Kit.frame({ Name = "InnerInk", Position = UDim2.fromOffset(gold + ink, gold + ink), Size = UDim2.new(1, -2 * (gold + ink), 1, -2 * (gold + ink)), ZIndex = z + 1, Parent = ring })
	corner(inner, radius - gold - ink)
	Kit.stroke(inner, INK, ink)
	return ring, strokes
end

-- The programme card (Moves): a compact collectible lying on its side, its picture breaking out of a
-- window on the left, its number, its name and a state strip on the right (tokens.json `moves.cardStrip`).
-- props: Spec (the layout's card sizes), Frame ({ Color3 } x 6), Number, Name, Art (function(image) ->
--        boolean), Fallback (an icon name), ZIndex, Parent, OnClick
Foil.ROW_CARD = { border = 4, lip = 8, radius = 18, ring = { out = 10, radius = 26, gold = 4, ink = 3 }, handRing = 3 }
function Foil.rowCard(props)
	local spec = props.Spec
	local rc = Foil.ROW_CARD
	local size: Vector2 = spec.size
	local b, lip = rc.border, rc.lip
	local z = props.ZIndex or 1
	local frame: { Color3 } = props.Frame
	local radius = spec.radius or rc.radius
	local inner = radius - b
	local group = Kit.frame({ Name = "Card_" .. props.Number, Size = UDim2.fromOffset(size.X, size.Y + lip), ZIndex = z, Parent = props.Parent })
	local body = Kit.frame({ Name = "Body", Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = group })
	local framePosition, frameSize = Foil.box(0, 0, size.X, size.Y, b)
	local box = Kit.frame({ Name = "Box", Position = framePosition, Size = frameSize, ZIndex = z, Parent = body })
	local handRing = Kit.frame({ Name = "HandRing", Position = UDim2.fromOffset(-b, -b), Size = UDim2.new(1, 2 * b, 1, 2 * b + lip), ZIndex = z, Visible = false, Parent = box })
	corner(handRing, radius)
	Kit.stroke(handRing, F.inHandRing, rc.handRing)
	local cardLip = Kit.frame({ Name = "Lip", Position = UDim2.fromOffset(0, lip), Size = UDim2.fromScale(1, 1), BackgroundColor3 = frame[4], ZIndex = z + 2, Parent = box })
	corner(cardLip, inner)
	Kit.stroke(cardLip, INK, b)
	local face = Kit.frame({ Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 3, Parent = box })
	corner(face, inner)
	Kit.stroke(face, INK, b)
	local tint = gradient(face, { { 0, frame[1] }, { 0.46, frame[2] }, { 1, frame[3] } }, 70)
	local edge = Kit.frame({ Name = "Edge", Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), ZIndex = z + 3, Parent = face })
	corner(edge, inner - 2)
	Kit.stroke(edge, WHITE, 2, 0.5)
	-- The picture's window on the left.
	local w = spec.well
	local wellPosition, wellSize = Foil.box(w.left, w.left, w.width, frameSize.Y.Offset - 2 * w.left, w.border)
	local well = Kit.frame({ Name = "Well", Position = wellPosition, Size = wellSize, BackgroundColor3 = frame[6], ClipsDescendants = true, ZIndex = z + 4, Parent = face })
	corner(well, w.radius - w.border)
	Kit.stroke(well, INK, w.border)
	local wellGlow = glow(well, frame[5], UDim2.fromScale(1.5, 1.6), UDim2.fromScale(0.5, 0.58), 0, z + 4, "Light")
	local a = spec.art
	local art = Kit.make("ImageLabel", { Name = "Art", Position = UDim2.fromOffset(a.left, a.top), Size = UDim2.fromOffset(a.size, a.size), BackgroundTransparency = 1, ZIndex = z + 6, Parent = face })
	local fallback = Kit.icon(props.Fallback or "moves", { Name = "Fallback", Size = math.floor(w.width * 0.8), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, w.left + w.width / 2, 0.5, 0), ZIndex = z + 6, Parent = face })
	local n = spec.number
	numberPill(face, tostring(props.Number), n.x, n.y, n.height, n.text, z + 8)
	local nm = spec.name
	local name = Kit.label({ Name = "Name", Position = UDim2.fromOffset(nm.left, nm.top), Size = UDim2.new(1, -nm.left - nm.right, 0, nm.height), Font = Theme.fontDisplay, Text = string.upper(props.Name or ""), TextSize = nm.text, TextScaled = true, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Stroke = 2, ZIndex = z + 7, Parent = face })
	Kit.make("UITextSizeConstraint", { MaxTextSize = nm.text, MinTextSize = nm.min or 12, Parent = name })
	local s = spec.strip
	local strip = Foil.strip({ Position = UDim2.new(0, s.left + s.border, 1, -s.bottom - s.height + s.border), Size = UDim2.new(1, -s.left - s.right - 2 * s.border, 0, s.height - 2 * s.border), Radius = s.radius, Border = s.border, TextSize = s.text, IconSize = s.icon, ZIndex = z + 8, Parent = face })
	local lk = spec.lock
	local padlock = Kit.icon("locked", { Name = "Padlock", Size = lk.size, Position = UDim2.fromOffset(lk.left, lk.top), ZIndex = z + 9, Parent = face })
	padlock.Visible = false
	local button = Kit.make("TextButton", { Name = "Hit", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = z + 12, Parent = group })
	if props.OnClick then
		button.Activated:Connect(props.OnClick)
	end
	local sweep = Foil.sweep(face, z + 8, 0.6)
	local card = { group = group, body = body, face = face, button = button, sweep = sweep }
	local ring, focus
	function card.refreshArt()
		local shown = props.Art and props.Art(art) or false
		art.Visible = shown
		fallback.Visible = not shown
	end
	-- state: "owned" | "equipped" | "next" | "locked"; info: { can, price }
	function card.setState(state: string, info)
		local locked = state == "locked"
		local colours = locked and Foil.lockedColours(frame) or frame
		tint.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, colours[1]), ColorSequenceKeypoint.new(0.46, colours[2]), ColorSequenceKeypoint.new(1, colours[3]) })
		cardLip.BackgroundColor3 = colours[4]
		well.BackgroundColor3 = colours[6]
		wellGlow.ImageColor3 = colours[5]
		art.ImageColor3 = locked and F.lockedArt or WHITE
		fallback.ImageColor3 = locked and F.lockedArt or WHITE
		padlock.Visible = locked
		handRing.Visible = state == "equipped"
		if state == "owned" then
			strip.set("owned", "OWNED")
		elseif state == "equipped" then
			strip.set("inHand", "EQUIPPED", "check")
		elseif state == "next" then
			strip.set(info.can and "nextAffordable" or "nextNotYet", info.price)
		else
			strip.set("locked", info.price)
		end
	end
	function card.setPicked(on: boolean)
		if on and not ring then
			local r = rc.ring
			ring, card.halo = Foil.goldRing(box, r.out, r.radius, r.gold, r.ink, z)
			ring.Size = UDim2.new(1, 2 * r.out, 1, 2 * r.out)
		end
		if ring then
			ring.Visible = on
		end
		group.ZIndex = on and z + 1 or z
	end
	function card.setFocus(on: boolean)
		if on and not focus then
			focus = Foil.focusRing(face, inner + b, z + 11)
		end
		if focus then
			focus.Visible = on
		end
	end
	card.refreshArt()
	return card
end

-- A loud number on a plate in the item's colours (POWER, CROWD REACH): the number, a caption, an icon
-- breaking out of its top-left corner. props: Position, Size (the board's box), Frame, Icon, Caption,
-- TextSize, CaptionSize, ZIndex, Parent. Returns the chip and set(text, frame).
Foil.STAT_CHIP = { border = 4, lip = 6, radius = 20, pad = 14, icon = 46, iconAt = Vector2.new(-26, -16) }
function Foil.statChip(props)
	local spec = Foil.STAT_CHIP
	local z = props.ZIndex or 1
	local size: Vector2 = props.Size
	local b = spec.border
	local holder = Kit.frame({ Name = props.Name or "Chip", Position = props.Position, Size = UDim2.fromOffset(size.X, size.Y + spec.lip), ZIndex = z, Parent = props.Parent })
	local position, frameSize = Foil.box(0, 0, size.X, size.Y, b)
	local lip = Kit.frame({ Name = "Lip", Position = position + UDim2.fromOffset(0, spec.lip), Size = frameSize, BackgroundColor3 = WHITE, ZIndex = z, Parent = holder })
	corner(lip, spec.radius - b)
	Kit.stroke(lip, INK, b)
	local face = Kit.frame({ Name = "Face", Position = position, Size = frameSize, BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = holder })
	corner(face, spec.radius - b)
	Kit.stroke(face, INK, b)
	local tint = gradient(face, { { 0, WHITE }, { 1, WHITE } })
	local shine = Kit.frame({ Name = "Shine", Position = UDim2.fromOffset(8, 2), Size = UDim2.new(1, -16, 0, 3), BackgroundColor3 = WHITE, BackgroundTransparency = 0.2, ZIndex = z + 1, Parent = face })
	corner(shine, 1)
	local value = Kit.text({ Name = "Value", Position = UDim2.fromOffset(spec.pad - b, 0), Size = UDim2.new(1, -spec.pad, 0.68, 0), Font = Theme.fontDisplay, Text = "", TextSize = props.TextSize or 46, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom, ZIndex = z + 2, Parent = face })
	Kit.text({ Name = "Caption", Position = UDim2.new(0, spec.pad - b, 0.68, 2), Size = UDim2.new(1, -spec.pad, 0, (props.CaptionSize or 13) + 2), Font = Theme.fontBodyHeavy, Text = props.Caption or "", TextSize = props.CaptionSize or 13, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 2, Parent = face })
	Kit.icon(props.Icon or "power", { Name = "Glyph", Size = spec.icon, Look = "glaze", Position = UDim2.fromOffset(spec.iconAt.X, spec.iconAt.Y), ZIndex = z + 3, Parent = holder })
	local chip = { holder = holder, value = value }
	function chip.set(text: string, frame: { Color3 })
		value.Text = text
		tint.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.45, frame[1]), ColorSequenceKeypoint.new(1, frame[2]) })
		lip.BackgroundColor3 = frame[4]
	end
	return chip
end

-- The moves' stage: a dark proscenium lit in the move's own colour, its picture big in a bright window,
-- a ring in the move's colour inside the outline. props: Size (the board's box), Spec (the layout's
-- stage), ZIndex, Parent. Returns the stage: { holder, face, art, fallback, set(frame, light, dim) }.
Foil.STAGE = { border = 5, lip = 10, radius = 28, colourRing = 4, inkRing = 3 }
function Foil.moveStage(props)
	local spec = Foil.STAGE
	local layout = props.Spec
	local z = props.ZIndex or 1
	local size: Vector2 = props.Size
	local b = spec.border
	local holder = Kit.frame({ Name = "Stage", Position = props.Position, Size = UDim2.fromOffset(size.X, size.Y + spec.lip), ZIndex = z, Parent = props.Parent })
	local position, frameSize = Foil.box(0, 0, size.X, size.Y, b)
	local lip = Kit.frame({ Name = "Lip", Position = position + UDim2.fromOffset(0, spec.lip), Size = frameSize, BackgroundColor3 = WHITE, ZIndex = z, Parent = holder })
	corner(lip, spec.radius - b)
	Kit.stroke(lip, INK, b)
	-- (A UIGradient on a CanvasGroup would tint everything in it: the room's colour is a frame inside.)
	local face = Kit.make("CanvasGroup", { Name = "Face", Position = position, Size = frameSize, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = z + 1, Parent = holder })
	corner(face, spec.radius - b)
	local room = Kit.frame({ Name = "Room", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = face })
	gradient(room, { { 0, F.stage.top }, { 0.78, F.stage.bottom }, { 1, F.stage.bottom } })
	local outline = Kit.frame({ Name = "Outline", Position = position, Size = frameSize, ZIndex = z + 2, Parent = holder })
	corner(outline, spec.radius - b)
	Kit.stroke(outline, INK, b)
	local colourRing = Kit.frame({ Name = "ColourRing", Position = position + UDim2.fromOffset(spec.colourRing / 2, spec.colourRing / 2), Size = frameSize - UDim2.fromOffset(spec.colourRing, spec.colourRing), ZIndex = z + 2, Parent = holder })
	corner(colourRing, spec.radius - b - 2)
	local colourStroke = Kit.stroke(colourRing, WHITE, spec.colourRing)
	colourStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	-- The light: a pool behind the picture, a beam from above, a glow on the floor.
	local inside = frameSize.X.Offset
	local pool = glow(face, WHITE, UDim2.fromScale(1.2, 1.1), UDim2.fromScale(0.3, 0.46), 0.4, z + 1, "Pool")
	local floor = glow(face, WHITE, UDim2.fromScale(1.4, 0.8), UDim2.fromScale(0.7, 1), 0.62, z + 1, "Floor")
	local bm = layout.beam
	local beam = glow(face, WHITE, UDim2.fromOffset(bm.width, bm.height * 2), UDim2.fromOffset(bm.left + bm.width / 2, bm.top), 0.45, z + 1, "Beam")
	-- The picture's window.
	local sw = layout.window
	local windowPosition, windowSize = Foil.box(sw.left, sw.top, sw.width, sw.height, 4)
	local window = Kit.frame({ Name = "Window", Position = windowPosition, Size = windowSize, BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = z + 3, Parent = face })
	corner(window, 16)
	Kit.stroke(window, INK, 4)
	local windowRing = Kit.frame({ Name = "WindowRing", Position = windowPosition - UDim2.fromOffset(7, 7), Size = windowSize + UDim2.fromOffset(14, 14), ZIndex = z + 2, Parent = face })
	corner(windowRing, 23)
	local windowRingStroke = Kit.stroke(windowRing, WHITE, 3)
	local windowOuter = glow(window, WHITE, UDim2.fromScale(1.9, 1.9), UDim2.fromScale(0.5, 0.56), 0, z + 3, "Outer")
	local windowInner = glow(window, WHITE, UDim2.fromScale(1.2, 1.2), UDim2.fromScale(0.5, 0.56), 0, z + 3, "Inner")
	local windowCore = glow(window, WHITE, UDim2.fromScale(0.6, 0.6), UDim2.fromScale(0.5, 0.56), 0.1, z + 3, "Core")
	local rays = Kit.icon("fx_rays", { Name = "Rays", Size = UDim2.fromOffset(windowSize.X.Offset * 2.2, windowSize.X.Offset * 2.2), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), ZIndex = z + 3, Parent = window })
	rays.ImageTransparency = 0.55
	local disc = layout.disc
	local discGlow = glow(face, WHITE, UDim2.fromOffset(disc.width, disc.height), UDim2.fromOffset(disc.left + disc.width / 2, disc.top + disc.height / 2), 0.1, z + 4, "Disc")
	-- The picture, over the window, breaking out of its top (in the holder: the face clips).
	local a = layout.art
	local float = Kit.frame({ Name = "Float", Position = position, Size = frameSize, ZIndex = z + 5, Parent = holder })
	local art = Kit.make("ImageLabel", { Name = "Art", Position = UDim2.fromOffset(a.left, a.top), Size = UDim2.fromOffset(a.size, a.size), BackgroundTransparency = 1, ZIndex = z + 6, Parent = float })
	local fallback = Kit.icon("moves", { Name = "Fallback", Size = math.floor(sw.width * 0.6), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(sw.left + sw.width / 2, sw.top + sw.height / 2), ZIndex = z + 6, Parent = float })
	local stage = { holder = holder, face = face, art = art, fallback = fallback, float = float, rays = rays, inside = inside }
	function stage.set(frame: { Color3 }, light: Color3, dim: boolean)
		local frameColours = dim and Foil.lockedColours(frame) or frame
		lip.BackgroundColor3 = frameColours[4]
		colourStroke.Color = frameColours[2]
		windowRingStroke.Color = frameColours[2]
		pool.ImageColor3, floor.ImageColor3, beam.ImageColor3, discGlow.ImageColor3 = light, light, light, light
		beam.ImageTransparency = dim and 0.78 or 0.45
		pool.ImageTransparency = dim and 0.6 or 0.4
		windowOuter.ImageColor3 = frameColours[2]
		windowInner.ImageColor3 = frameColours[6]
		windowCore.ImageColor3 = frameColours[5]
		window.BackgroundColor3 = frameColours[2]
		art.ImageColor3 = dim and F.lockedArt or WHITE
		fallback.ImageColor3 = dim and F.lockedArt or WHITE
	end
	return stage
end

-- A medallion on the LOCK IN ladder: a round crop of a form's head and shoulders, its level on a small
-- badge, its name under it. props: Spec (the layout's ladder), Index, Level, Name, Crop ({ top, size }),
-- ZIndex, Parent. Returns { holder, set(state, tag) } with state "on" | "next" | "off" and tag text or nil.
Foil.MEDAL_NAME_STROKE = 1.5
function Foil.medallion(props)
	local spec = props.Spec
	local z = props.ZIndex or 1
	local LI = F.lockin
	local holder = Kit.frame({ Name = "Form_" .. props.Index, Size = UDim2.fromOffset(spec.width, spec.height), ZIndex = z, Parent = props.Parent })
	local coinHolder = Kit.frame({ Name = "CoinHolder", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(spec.coin, spec.coin), ZIndex = z, Parent = holder })
	local coin = Kit.make("CanvasGroup", { Name = "Coin", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = z + 1, Parent = coinHolder })
	corner(coin, UDim.new(0.5, 0))
	local coinBack = Kit.frame({ Name = "Back", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = coin })
	local coinTint = gradient(coinBack, { { 0, LI.coinOff[1] }, { 1, LI.coinOff[2] } })
	local image = Kit.make("ImageLabel", { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z + 2, Parent = coin })
	local shown = Foil.applyCrop(image, "form", props.Index, props.Crop[1], props.Crop[2])
	image.Visible = shown
	local numeral = Kit.label({ Name = "Numeral", Size = UDim2.fromScale(1, 1), Font = Theme.fontDisplay, Text = tostring(props.Index), TextSize = math.floor(spec.coin * 0.45), Visible = not shown, ZIndex = z + 2, Parent = coin })
	local outline = Kit.frame({ Name = "Outline", Size = UDim2.fromScale(1, 1), ZIndex = z + 3, Parent = coinHolder })
	corner(outline, UDim.new(0.5, 0))
	local outlineStroke = Kit.stroke(outline, INK, 4)
	local whiteRing = Kit.frame({ Name = "WhiteRing", Position = UDim2.fromOffset(-4, -4), Size = UDim2.new(1, 8, 1, 8), ZIndex = z, Visible = false, Parent = coinHolder })
	corner(whiteRing, UDim.new(0.5, 0))
	Kit.stroke(whiteRing, WHITE, 3)
	local haloFolder, haloStrokes = Foil.halo(whiteRing, 99, F.halo, z)
	local badge = Kit.frame({ Name = "Level", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, spec.badgeX, 0, spec.coin - 6), Size = UDim2.fromOffset(spec.badge, spec.badge), BackgroundColor3 = WHITE, ZIndex = z + 4, Parent = holder })
	corner(badge, UDim.new(0.5, 0))
	Kit.stroke(badge, INK, 2.5)
	local badgeTint = gradient(badge, { { 0, F.slot }, { 1, F.slot } })
	local badgeText = Kit.label({ Name = "Text", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 1), Font = Theme.fontDisplay, Text = tostring(props.Level), TextSize = spec.badgeText, Stroke = 1.5, ZIndex = z + 5, Parent = badge })
	local name = Kit.text({ Name = "Name", Position = UDim2.fromOffset(0, spec.coin + spec.nameGap), Size = UDim2.new(1, 0, 0, spec.nameText * 2.2), Font = Theme.fontUI, Text = string.upper(props.Name), TextSize = spec.nameText, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = z + 2, Parent = holder })
	-- A thin ink edge: the names are small, and the NEXT one is gold over its coin's gold light.
	Kit.textStroke(name, INK, Foil.MEDAL_NAME_STROKE)
	local tag = Kit.tag({ Name = "Tag", Text = "", Color = "gold", Font = Theme.fontDisplay, TextSize = spec.tagText, Height = spec.tagText + 6, PadX = 7, ZIndex = z + 6, Parent = holder })
	tag.AnchorPoint = Vector2.new(0.5, 0.5)
	tag.Position = UDim2.new(0.5, 0, 0, -10)
	tag.Rotation = -3
	tag.Visible = false
	local medal = { holder = holder, halo = haloStrokes }
	function medal.set(state: string, tagText: string?)
		local gold = Theme.glazePalette.gold
		local next = state == "next"
		local size = next and spec.coinNext or spec.coin
		coinHolder.Size = UDim2.fromOffset(size, size)
		coinHolder.Position = UDim2.new(0.5, 0, 0, next and -(spec.coinNext - spec.coin) / 2 or 0)
		whiteRing.Visible = next
		if state == "on" then
			coinTint.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, LI.red[1]), ColorSequenceKeypoint.new(0.6, LI.red[2]), ColorSequenceKeypoint.new(1, LI.red[3]) })
			badgeTint.Color = ColorSequence.new(LI.red[1], LI.red[2])
			name.TextColor3 = WHITE
		elseif next then
			coinTint.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, gold[1]), ColorSequenceKeypoint.new(0.6, gold[2]), ColorSequenceKeypoint.new(1, gold[3]) })
			badgeTint.Color = ColorSequence.new(gold[1], gold[2])
			name.TextColor3 = gold[2]
		else
			coinTint.Color = ColorSequence.new(LI.coinOff[1], LI.coinOff[2])
			badgeTint.Color = ColorSequence.new(F.slot, F.slot)
			name.TextColor3 = LI.coinName
		end
		image.ImageColor3 = state == "off" and Color3.fromRGB(148, 140, 170) or WHITE
		badgeText.TextColor3 = next and INK or WHITE
		local stroke = badgeText:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Enabled = not next
		end
		badge.Position = UDim2.new(0.5, spec.badgeX, 0, (next and spec.coinNext - (spec.coinNext - spec.coin) / 2 or spec.coin) - 6)
		-- The name: under the coin, clear of the NEXT coin's larger size and its white ring; on the
		-- compact layout only the NEXT form's (spec.names = "next": the others would run together).
		local bottom = next and (spec.coinNext - (spec.coinNext - spec.coin) / 2 + spec.nextRing) or spec.coin
		name.Position = UDim2.fromOffset(next and -spec.nextNameWiden or 0, bottom + spec.nameGap)
		name.Size = UDim2.new(1, next and 2 * spec.nextNameWiden or 0, 0, spec.nameText * 2.3)
		name.Visible = spec.names ~= "next" or next
		tag.Visible = tagText ~= nil
		tag.Label.Text = tagText or ""
	end
	return medal
end

-- A pedestal (LOCK IN's NOW and NEXT): a tall bay with a cone of light, a disc, a form's picture standing
-- on it at a zoom about its feet, a tab above (NOW / NEXT) and the form's name on a plate below.
-- props: Spec (the layout's pedestal), Next (the lit one), ZIndex, Parent.
-- Returns { holder, set(index, zoom, name, caption, captionTwo) }.
Foil.PEDESTAL = { border = 5, radius = 26, feet = Vector2.new(250 / 512, 480 / 512), shadow = 6 }
function Foil.pedestal(props)
	local spec = props.Spec
	local P = Foil.PEDESTAL
	local LI = F.lockin
	local z = props.ZIndex or 1
	local nextOne = props.Next == true
	local size: Vector2 = spec.size
	local b = P.border
	local holder = Kit.frame({ Name = nextOne and "Next" or "Now", Position = props.Position, Size = UDim2.fromOffset(size.X, size.Y), ZIndex = z, Parent = props.Parent })
	local position, frameSize = Foil.box(0, 0, size.X, size.Y, b)
	if nextOne then
		-- The gold ring and its glow round the lit bay.
		local ring = Kit.frame({ Name = "GoldRing", Position = position - UDim2.fromOffset(b + 4, b + 4), Size = frameSize + UDim2.fromOffset(2 * b + 8, 2 * b + 8), ZIndex = z, Parent = holder })
		corner(ring, P.radius + 4)
		Kit.stroke(ring, Theme.glazePalette.gold[2], 4)
		Foil.halo(ring, P.radius + 4, Color3.fromRGB(255, 90, 100), z)
	end
	local bay = Kit.make("CanvasGroup", { Name = "Bay", Position = position, Size = frameSize, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = z + 1, Parent = holder })
	corner(bay, P.radius - b)
	local bayColours = nextOne and LI.bayNext or LI.bay
	local bayBack = Kit.frame({ Name = "Back", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = bay })
	gradient(bayBack, { { 0, bayColours[1] }, { 1, bayColours[2] } })
	if nextOne then
		glow(bay, Color3.fromRGB(255, 120, 120), UDim2.fromScale(1.6, 1.1), UDim2.fromScale(0.5, 0.62), 0.45, z + 1, "Warm")
	end
	glow(bay, nextOne and LI.coneNext or LI.cone, UDim2.new(0.9, 0, 1.6, 0), UDim2.fromScale(0.5, 0), nextOne and 0.35 or 0.7, z + 1, "Cone")
	local inner = frameSize.X.Offset
	local base = Kit.frame({ Name = "Base", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -spec.baseBottom), Size = UDim2.new(0.76, 0, 0, spec.baseHeight), BackgroundColor3 = WHITE, ZIndex = z + 2, Parent = bay })
	corner(base, UDim.new(0.5, 0))
	Kit.stroke(base, INK, 4)
	if nextOne then
		local gold = Theme.glazePalette.gold
		gradient(base, { { 0, gold[1] }, { 0.45, gold[2] }, { 1, LI.red[3] } })
	else
		gradient(base, { { 0, LI.base[1] }, { 1, LI.base[2] } })
	end
	local outline = Kit.frame({ Name = "Outline", Position = position, Size = frameSize, ZIndex = z + 2, Parent = holder })
	corner(outline, P.radius - b)
	Kit.stroke(outline, INK, b)
	local rim = Kit.frame({ Name = "Rim", Position = position + UDim2.fromOffset(1.5, 1.5), Size = frameSize - UDim2.fromOffset(3, 3), ZIndex = z + 2, Parent = holder })
	corner(rim, P.radius - b - 2)
	Kit.stroke(rim, nextOne and LI.bayRimNext or LI.bayRim, 3)
	-- The picture: one frame for every form, scaled about the feet (Foil.PEDESTAL.feet).
	local picture = Kit.make("ImageLabel", { Name = "Form", BackgroundTransparency = 1, ZIndex = z + 3, Parent = bay })
	local fallback = Kit.frame({ Name = "Medal", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -spec.baseBottom - spec.baseHeight / 2), Size = UDim2.fromOffset(spec.picture * 0.5, spec.picture * 0.5), BackgroundColor3 = F.slot, ZIndex = z + 3, Parent = bay })
	corner(fallback, UDim.new(0.5, 0))
	Kit.stroke(fallback, INK, 4)
	local fallbackText = Kit.label({ Name = "Text", Size = UDim2.fromScale(1, 1), Font = Theme.fontDisplay, Text = "", TextSize = math.floor(spec.picture * 0.22), ZIndex = z + 4, Parent = fallback })
	-- Tab and name.
	local tab = Kit.tag({ Name = "Tab", Text = nextOne and "NEXT" or "NOW", Color = nextOne and "red" or "navy", Font = Theme.fontDisplay, TextSize = spec.tabText, Height = spec.tabText + 8, PadX = 14, StrokeThickness = 3, ZIndex = z + 6, Parent = holder })
	tab.AnchorPoint = Vector2.new(0.5, 0.5)
	tab.Position = UDim2.new(0.5, 0, 0, 0)
	local plate = Kit.frame({ Name = "NamePlate", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(0, spec.nameText + 8), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = nextOne and WHITE or LI.nameNow, ZIndex = z + 6, Parent = holder })
	corner(plate, 14)
	Kit.stroke(plate, INK, 4)
	if nextOne then
		gradient(plate, { { 0, Theme.palette.red[1] }, { 0.55, Theme.palette.red[2] }, { 1, Theme.palette.red[3] } })
	end
	local nameLabel = Kit.text({ Name = "Text", Size = UDim2.new(0, 0, 1, 0), Position = UDim2.fromOffset(0, 2), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontDisplay, Text = "", TextSize = spec.nameText, TextColor3 = nextOne and WHITE or INK, ZIndex = z + 7, Parent = plate })
	Kit.padding(nameLabel, 16, 0, 16, 0)
	if nextOne then
		Kit.textStroke(nameLabel, INK, 2.5)
	end
	-- The caption under the name plate (none where the layout gives it no size: LOCK IN's compact layout).
	local caption = Kit.text({ Name = "Caption", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, spec.nameText / 2 + 12), Size = UDim2.new(1, 80, 0, spec.captionText * 2.6), Font = Theme.fontUI, Text = "", TextSize = math.max(spec.captionText, 1), TextColor3 = LI.caption, RichText = true, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Visible = spec.captionText > 0, ZIndex = z + 6, Parent = holder })
	local pedestal = { holder = holder }
	-- index: the form's picture; zoom: the shared zoom (times any growth); caption: rich text or nil.
	function pedestal.set(index: number, zoom: number, name: string, captionText: string?)
		nameLabel.Text = string.upper(name)
		caption.Text = captionText or ""
		local shown = Art.apply(picture, "form", index)
		picture.Visible = shown
		fallback.Visible = not shown
		fallbackText.Text = tostring(index)
		local s = spec.picture
		-- Unzoomed: s wide, centred, its top `spec.pictureTop` into the bay. The feet stay put.
		local feet = Vector2.new(inner / 2 - s / 2 + P.feet.X * s, spec.pictureTop + P.feet.Y * s)
		local scaled = s * zoom
		picture.Size = UDim2.fromOffset(scaled, scaled)
		picture.Position = UDim2.fromOffset(feet.X - P.feet.X * scaled, feet.Y - P.feet.Y * scaled)
		picture.ImageColor3 = nextOne and WHITE or Color3.fromRGB(222, 216, 232)
	end
	return pedestal
end

-- A panel of what a LOCK IN takes or leaves (tokens.json `lockin.copy`): a title with its icon over a
-- grid of chips, `spec.cols` to a row, every chip one width with its icon and words in its middle.
-- props: Kind ("give" | "keep"), Title, Icon, Items ({ { icon, text } }), Position, Size, Spec (title;
-- chip, a chip's height; text; icon; gap, title to chips; pad, the sides; cols; colGap; rowGap),
-- ZIndex, Parent. Returns { holder, alert(on) }: alert lights the panel up (LOCK IN's TAP AGAIN!).
-- wordGap: FredokaOne's space is about a quarter of its size, which at a chip's size reads as no gap
-- at all ("TRAININGZONES"), so a chip's words are set two spaces apart.
Foil.CHIP = { wordGap = "  ", alertTime = 0.18, alertPop = 1.04, alertSettle = 0.35, haloRadius = 15 }
function Foil.chipPanel(props)
	local spec = props.Spec
	local C = Foil.CHIP
	local LI = F.lockin
	local colours = props.Kind == "give" and LI.give or LI.keep
	local z = props.ZIndex or 1
	local size: Vector2 = props.Size
	local position, frameSize = Foil.box(0, 0, size.X, size.Y, 3)
	-- Anchored in its middle, so the alert's pop grows it evenly.
	local holder = Kit.frame({ Name = props.Kind == "give" and "Resets" or "Keeps", AnchorPoint = Vector2.new(0.5, 0.5), Position = props.Position + UDim2.fromOffset(size.X / 2, size.Y / 2), Size = UDim2.fromOffset(size.X, size.Y), ZIndex = z, Parent = props.Parent })
	-- The light round the panel while it is alerted (off otherwise).
	local haloFrame = Kit.frame({ Name = "AlertHalo", Position = position, Size = frameSize, ZIndex = z, Parent = holder })
	corner(haloFrame, C.haloRadius)
	local _, halo = Foil.halo(haloFrame, C.haloRadius, colours.rim, z)
	for _, stroke in halo do
		stroke.Transparency = 1
	end
	local face = Kit.frame({ Name = "Face", Position = position, Size = frameSize, BackgroundColor3 = colours.fill, BackgroundTransparency = 0.15, ZIndex = z, Parent = holder })
	corner(face, 15)
	Kit.stroke(face, INK, 3)
	local rim = Kit.frame({ Name = "Rim", Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), ZIndex = z, Parent = face })
	corner(rim, 14)
	local rimStroke = Kit.stroke(rim, colours.rim, 2, 0.6)
	local list = Kit.frame({ Name = "List", Size = UDim2.fromScale(1, 1), ZIndex = z + 1, Parent = face })
	Kit.list(list, Enum.FillDirection.Vertical, spec.gap, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	Kit.padding(list, spec.pad, 0, spec.pad, 0)
	local head = Kit.frame({ Name = "Head", Size = UDim2.new(1, 0, 0, spec.title + 2), LayoutOrder = 1, ZIndex = z + 1, Parent = list })
	Kit.list(head, Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	Kit.icon(props.Icon, { Size = spec.title + 6, LayoutOrder = 1, ZIndex = z + 2, Parent = head })
	local title = Kit.label({ Name = "Title", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontDisplay, Text = props.Title, TextSize = spec.title, TextColor3 = colours.title, Stroke = 2, LayoutOrder = 2, ZIndex = z + 2, Parent = head })
	local cols = spec.cols
	local rows = math.ceil(#props.Items / cols)
	local grid = Kit.frame({ Name = "Chips", Size = UDim2.new(1, 0, 0, rows * spec.chip + (rows - 1) * spec.rowGap), LayoutOrder = 2, ZIndex = z + 1, Parent = list })
	-- Whole design pixels: a share of the row (1/3 less a third of the gaps) can come out a hair over
	-- the row, and the grid then wraps a column early.
	local cellWidth = math.floor((frameSize.X.Offset - 2 * spec.pad - spec.colGap * (cols - 1)) / cols)
	Kit.make("UIGridLayout", {
		CellSize = UDim2.fromOffset(cellWidth, spec.chip),
		CellPadding = UDim2.fromOffset(spec.colGap, spec.rowGap),
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = grid,
	})
	for order, item in props.Items do
		local chip = Kit.frame({ Name = "Chip", BackgroundColor3 = colours.chip, LayoutOrder = order, ZIndex = z + 2, Parent = grid })
		corner(chip, UDim.new(0.5, 0))
		Kit.stroke(chip, INK, 3)
		local inside = Kit.frame({ Name = "Row", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z + 3, Parent = chip })
		Kit.list(inside, Enum.FillDirection.Horizontal, 4, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
		local icon = Kit.icon(item[1], { Size = spec.icon, LayoutOrder = 1, ZIndex = z + 3, Parent = inside })
		if props.Kind == "give" then
			icon.ImageTransparency = 0.1
		end
		Kit.text({ Name = "Text", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontUI, Text = (string.gsub(item[2], " ", C.wordGap)), TextSize = spec.text, TextColor3 = colours.chipText, LayoutOrder = 2, ZIndex = z + 3, Parent = inside })
	end
	local panel = { holder = holder }
	local alerted = false
	-- Lit (TAP AGAIN!: this is what goes): a full rim, its light round the panel, a solid face, a
	-- white title and, unless motion is reduced, a small pop. Off puts it back.
	function panel.alert(on: boolean)
		if on == alerted then
			return
		end
		alerted = on
		local still = Kit.still()
		local time = still and Motion.reducedChange.time or C.alertTime
		Kit.tween(rimStroke, time, { Transparency = on and 0 or 0.6, Thickness = on and 3 or 2 })
		Kit.tween(face, time, { BackgroundTransparency = on and 0 or 0.15 })
		for _, stroke in halo do
			Kit.tween(stroke, time, { Transparency = on and Foil.HALO.transparency or 1 })
		end
		title.TextColor3 = on and WHITE or colours.title
		local scale = Kit.scaleOf(holder)
		if on and not still then
			scale.Scale = C.alertPop
			Kit.tween(scale, C.alertSettle, { Scale = 1 }, Enum.EasingStyle.Back)
		else
			scale.Scale = 1
		end
	end
	return panel
end

-- The requirement bar (LOCK IN): a dark trough with a gold fill, the line over it, the bolt breaking out
-- of its left end; the trough's red rim turns gold with a glow when it is full. Alerted (TAP AGAIN!:
-- this run is about to start over), the fill, the rim and its glow turn red.
-- props: Position, Size (the board's box), TextSize, ZIndex, Parent. Returns set(ratio, text, alert).
function Foil.requirement(props)
	local z = props.ZIndex or 1
	local size: Vector2 = props.Size
	local LI = F.lockin
	local holder = Kit.frame({ Name = "Requirement", Position = props.Position, Size = UDim2.fromOffset(size.X, size.Y), ZIndex = z, Parent = props.Parent })
	local position, frameSize = Foil.box(0, 0, size.X, size.Y, 4)
	local trough = Kit.frame({ Name = "Trough", Position = position, Size = frameSize, BackgroundColor3 = F.well, ClipsDescendants = true, ZIndex = z, Parent = holder })
	corner(trough, UDim.new(0.5, 0))
	Kit.stroke(trough, INK, 4)
	local rim = Kit.frame({ Name = "Rim", Position = position - UDim2.fromOffset(6, 6), Size = frameSize + UDim2.fromOffset(12, 12), ZIndex = z, Parent = holder })
	corner(rim, UDim.new(0.5, 0))
	local rimStroke = Kit.stroke(rim, LI.barRim, 2, 0.45)
	local fill = Kit.frame({ Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = trough })
	corner(fill, UDim.new(0.5, 0))
	local gold = Theme.glazePalette.gold
	local fillTint = gradient(fill, { { 0, gold[1] }, { 0.5, gold[2] }, { 1, gold[3] } })
	local goldFill = fillTint.Color
	local redFill = ColorSequence.new({ ColorSequenceKeypoint.new(0, LI.red[1]), ColorSequenceKeypoint.new(0.5, LI.red[2]), ColorSequenceKeypoint.new(1, LI.red[3]) })
	local label = Kit.label({ Name = "Text", Size = UDim2.fromScale(1, 1), Font = Theme.fontUI, Text = "", TextSize = props.TextSize or 19, Stroke = 2.5, ZIndex = z + 3, Parent = trough })
	Kit.icon("power", { Name = "Glyph", Size = size.Y + 16, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 18, 0.5, 0), Rotation = -6, ZIndex = z + 4, Parent = holder })
	local halo = select(2, Foil.halo(rim, 99, gold[2], z))
	local function set(ratio: number, text: string, alert: boolean?)
		ratio = math.clamp(ratio, 0, 1)
		fill.Size = UDim2.fromScale(ratio, 1)
		fill.Visible = ratio > 0.005
		fillTint.Color = alert and redFill or goldFill
		label.Text = text
		local lit = alert or ratio >= 1
		local ring = alert and LI.red[2] or gold[2]
		rimStroke.Color = lit and ring or LI.barRim
		rimStroke.Transparency = lit and 0 or 0.45
		for _, stroke in halo do
			stroke.Enabled = lit
			stroke.Color = ring
		end
	end
	return set
end

return Foil
