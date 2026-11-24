-- Kit: the interface's components, built from code (see the vault's UI Design System note).
--
-- Every piece is drawn the same way, which is what makes the screens look like one game: a face
-- that runs from a light top through its colour to a darker bottom, often sitting on a darker lip
-- that reads as thickness; a thick ink outline around everything, text included; a soft white
-- gloss across the top; illustrated icons from the atlas (Icons.luau). Sizes are in the HUD's
-- design space (1280 x 720 before Hud.luau scales it to the screen).
--
-- Components: chunky (the 3D button), window, item (a cream card), card (a coloured card), tile
-- (an icon on a glossy square), counter, meter, chip, pill, dot, price, icon, label, ribbon. The
-- older names (button, button3d, badge, progress) build the same components, so every screen
-- written against them picks the new look up.

local TweenService = game:GetService("TweenService")

local Icons = require(script.Parent.Icons)
local Theme = require(script.Parent.Theme)

local Kit = {}

Kit.registry = {} -- named button callbacks (lets the Studio dev tools "click" buttons)
Kit.clickSound = nil -- set by Audio

local INK = Theme.ink
local WHITE = Color3.new(1, 1, 1)

-- ---- primitives -------------------------------------------------------------------------------------

-- Kit.make("Frame", { Size = ..., Parent = ... }, { child, child })
function Kit.make(className: string, props, children)
	local instance = Instance.new(className)
	local parent
	if props then
		for key, value in props do
			if key == "Parent" then
				parent = value
			else
				(instance :: any)[key] = value
			end
		end
	end
	if children then
		for _, child in children do
			child.Parent = instance
		end
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

function Kit.corner(parent, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 12)
	c.Parent = parent
	return c
end

function Kit.round(parent)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = parent
	return c
end

function Kit.stroke(parent, color: Color3?, thickness: number?, transparency: number?)
	local s = Instance.new("UIStroke")
	s.Color = color or INK
	s.Thickness = thickness or Theme.stroke
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = parent
	return s
end

-- An outline for text. Without a thickness it scales with the text: heavy type wants a heavy line.
function Kit.textStroke(label, color: Color3?, thickness: number?)
	local s = Instance.new("UIStroke")
	s.Color = color or INK
	s.Thickness = thickness or math.clamp((label.TextSize or 20) * 0.12, 1.5, 6)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = label
	return s
end

function Kit.gradient(parent, top: Color3, bottom: Color3, rotation: number?)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(top, bottom)
	g.Rotation = rotation or 90
	g.Parent = parent
	return g
end

-- A face in a palette (Theme.palette): light at the top, the colour, darker at the bottom.
function Kit.shade(parent, palette, rotation: number?)
	local g = parent:FindFirstChild("Tint") or Instance.new("UIGradient")
	g.Name = "Tint"
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, palette[1]),
		ColorSequenceKeypoint.new(0.55, palette[2]),
		ColorSequenceKeypoint.new(1, palette[3]),
	})
	g.Rotation = rotation or 90
	g.Parent = parent
	return g
end

function Kit.padding(parent, left: number, top: number?, right: number?, bottom: number?)
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, left)
	p.PaddingTop = UDim.new(0, top or left)
	p.PaddingRight = UDim.new(0, right or left)
	p.PaddingBottom = UDim.new(0, bottom or top or left)
	p.Parent = parent
	return p
end

function Kit.list(parent, direction: Enum.FillDirection?, gap: number?, hAlign: Enum.HorizontalAlignment?, vAlign: Enum.VerticalAlignment?)
	local l = Instance.new("UIListLayout")
	l.FillDirection = direction or Enum.FillDirection.Vertical
	l.Padding = UDim.new(0, gap or 8)
	l.HorizontalAlignment = hAlign or Enum.HorizontalAlignment.Center
	l.VerticalAlignment = vAlign or Enum.VerticalAlignment.Top
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = parent
	return l
end

function Kit.frame(props)
	props.BorderSizePixel = 0
	if props.BackgroundColor3 == nil and props.BackgroundTransparency == nil then
		props.BackgroundTransparency = 1
	end
	return Kit.make("Frame", props)
end

function Kit.text(props)
	local defaults = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Font = Theme.fontUI,
		TextColor3 = WHITE,
		TextSize = 20,
		Text = "",
	}
	for key, value in props do
		defaults[key] = value
	end
	return Kit.make("TextLabel", defaults)
end

-- Text with its ink outline. props as for Kit.text, plus Stroke (thickness, or false for none).
function Kit.label(props)
	local stroke = props.Stroke
	props.Stroke = nil
	local label = Kit.text(props)
	if stroke ~= false then
		Kit.textStroke(label, INK, stroke)
	end
	return label
end

-- An icon from the atlas. name: an icon's name or an emoji that stands for one.
-- props: Name, Size (UDim2 or pixels), Position, AnchorPoint, ZIndex, Color (tint), Rotation, LayoutOrder, Parent
function Kit.icon(name: string?, props)
	props = props or {}
	local size = props.Size or 48
	local image = Kit.make("ImageLabel", {
		Name = props.Name or "Icon",
		Size = type(size) == "number" and UDim2.fromOffset(size, size) or size,
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		ImageColor3 = props.Color or WHITE,
		Rotation = props.Rotation or 0,
		ZIndex = props.ZIndex or 1,
		LayoutOrder = props.LayoutOrder or 0,
		Parent = props.Parent,
	})
	Icons.apply(image, name)
	return image
end

function Kit.tween(instance, duration: number, goal, style: Enum.EasingStyle?, direction: Enum.EasingDirection?)
	local tween = TweenService:Create(instance, TweenInfo.new(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	tween:Play()
	return tween
end

-- Gives the instance a UIScale (once) and returns it.
function Kit.scaleOf(instance)
	local scale = instance:FindFirstChild("KitScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "KitScale"
		scale.Parent = instance
	end
	return scale
end

-- Quick "pop" (scale punch) for feedback.
function Kit.pop(instance, amount: number?, duration: number?)
	local scale = Kit.scaleOf(instance)
	scale.Scale = 1 + (amount or 0.18)
	Kit.tween(scale, duration or 0.28, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

function Kit.darker(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(0, 0, 0), amount)
end

function Kit.lighter(color: Color3, amount: number): Color3
	return color:Lerp(WHITE, amount)
end

-- A white band across the top of a face: the gloss that makes it read as plastic.
local function gloss(face, radius: number, z: number, height: number?)
	local inset = math.max(5, math.floor(radius * 0.45))
	local shine = Kit.frame({
		Name = "Shine",
		Position = UDim2.new(0, inset, 0, 3),
		Size = UDim2.new(1, -inset * 2, height or 0.38, 0),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.62,
		ZIndex = z,
		Parent = face,
	})
	Kit.corner(shine, math.max(4, radius - 4))
	return shine
end

Kit.gloss = gloss

-- ---- the chunky button --------------------------------------------------------------------------------
-- A raised button: a glossy face on a darker lip, sinking into it when pressed.
-- props: Name, Size, Position, AnchorPoint, Color (palette name or Color3), Text, TextSize, Font,
--        Icon (name or emoji), IconSize, IconLayout ("left" | "top" | "only"), Sub (smaller second
--        line), SubSize, SubOffset (pixels up from the bottom edge, for round buttons), Radius,
--        Lip, StrokeThickness, RichText, TextScaled, LayoutOrder, ZIndex, Parent, Silent (no click sound),
--        IconPosition, LabelPosition, LabelSize (where the icon's and the label's centres rest, and the
--        label's box, for a button that lays out its own insides; otherwise the layout's defaults)
-- Change it later with Kit.setChunky(button, { Text =, Color =, Enabled =, Icon =, Sub = }).
function Kit.chunky(props, onClick)
	local palette = Theme.paletteOf(props.Color or "green")
	local lip = props.Lip or 6
	local radius = props.Radius or Theme.radius
	local z = props.ZIndex or 1
	local thickness = props.StrokeThickness or Theme.stroke
	local button = Kit.make("TextButton", {
		Name = props.Name or "Button",
		Size = props.Size or UDim2.fromOffset(180, 56),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = props.LayoutOrder or 0,
		ZIndex = z,
	})
	local lipFrame = Kit.frame({ Name = "Lip", Position = UDim2.fromOffset(0, lip), Size = UDim2.new(1, 0, 1, -lip), BackgroundColor3 = palette[4], ZIndex = z, Parent = button })
	Kit.corner(lipFrame, radius)
	Kit.stroke(lipFrame, INK, thickness)
	local face = Kit.frame({ Name = "Face", Size = UDim2.new(1, 0, 1, -lip), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = button })
	Kit.corner(face, radius)
	Kit.stroke(face, INK, thickness)
	Kit.shade(face, palette)
	gloss(face, radius, z + 2)

	-- What is written on it lives on the button itself (button.Label, button.Glyph) and rides the face down.
	local layout = props.IconLayout or "left"
	local iconSize = props.IconSize or 0
	local glyph
	if props.Icon then
		iconSize = props.IconSize or (layout == "top" and 52 or 34)
		glyph = Kit.icon(props.Icon, { Name = "Glyph", Size = iconSize, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = z + 4, Parent = button })
	end
	local label = Kit.text({
		Name = "Label",
		Font = props.Font or Theme.fontUI,
		Text = props.Text or "",
		TextSize = props.TextSize or 22,
		TextWrapped = true,
		TextScaled = props.TextScaled or false,
		RichText = props.RichText or false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = z + 4,
		Parent = button,
	})
	Kit.textStroke(label, INK)
	if props.TextScaled then
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = props.TextSize or 22
		limit.MinTextSize = 10
		limit.Parent = label
	end
	local sub
	if props.Sub then
		sub = Kit.label({ Name = "Sub", Font = Theme.fontBodyHeavy, Text = props.Sub, TextSize = props.SubSize or 11, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = z + 4, Parent = button })
	end

	-- Where each piece sits, at rest, on a face (lip) pixels shorter than the button.
	local rest = {}
	local function place()
		local textOnly = not glyph or layout ~= "only"
		if glyph and layout == "only" then
			rest[glyph] = UDim2.new(0.5, 0, 0.5, -lip / 2)
			label.Visible = false
		elseif glyph and layout == "top" then
			rest[glyph] = props.IconPosition or UDim2.new(0.5, 0, 0.5, -lip / 2 - (sub and 18 or 10))
			rest[label] = props.LabelPosition or UDim2.new(0.5, 0, 1, -lip - 16)
			label.Size = props.LabelSize or UDim2.new(1, -8, 0, 24)
		elseif glyph then
			-- Icon on the left, text centred in what is left.
			rest[glyph] = props.IconPosition or UDim2.new(0, 10 + iconSize / 2, 0.5, -lip / 2)
			rest[label] = props.LabelPosition or UDim2.new(0.5, (iconSize + 6) / 2, 0.5, -lip / 2 - (sub and 7 or 0))
			label.Size = props.LabelSize or UDim2.new(1, -(iconSize + 26), 1, -lip - (sub and 18 or 6))
		else
			rest[label] = UDim2.new(0.5, 0, 0.5, -lip / 2 - (sub and 8 or 0))
			label.Size = UDim2.new(1, -14, 1, -lip - (sub and 20 or 6))
		end
		if sub then
			rest[sub] = UDim2.new(0.5, glyph and layout == "left" and (iconSize + 6) / 2 or 0, 1, -lip - 12 - (props.SubOffset or 0))
			sub.Size = UDim2.new(1, -12, 0, 14)
		end
		for item, position in rest do
			item.Position = position
		end
		return textOnly
	end
	place()

	local enabled = true
	local function press(down: boolean)
		local d = (down and enabled) and (lip - 1) or 0
		Kit.tween(face, 0.06, { Position = UDim2.fromOffset(0, d) })
		for item, position in rest do
			Kit.tween(item, 0.06, { Position = position + UDim2.fromOffset(0, d) })
		end
	end
	local scale = Kit.scaleOf(button)
	button.MouseButton1Down:Connect(function()
		press(true)
	end)
	button.MouseButton1Up:Connect(function()
		press(false)
	end)
	button.MouseLeave:Connect(function()
		press(false)
		Kit.tween(scale, 0.12, { Scale = 1 })
	end)
	button.MouseEnter:Connect(function()
		if enabled then
			Kit.tween(scale, 0.12, { Scale = 1.04 })
		end
	end)
	local function fire()
		if props.Silent ~= true and Kit.clickSound then
			Kit.clickSound()
		end
		if onClick then
			onClick(button)
		end
	end
	button.Activated:Connect(fire)
	if props.Name then
		Kit.registry[props.Name] = fire
	end
	button:SetAttribute("Palette", type(props.Color) == "string" and props.Color or nil)
	button:SetAttribute("Color", typeof(props.Color) == "Color3" and props.Color or nil)
	button:GetAttributeChangedSignal("Enabled"):Connect(function()
		enabled = button:GetAttribute("Enabled") ~= false
	end)
	-- Older screens recolour a button by setting its BackgroundColor3: take that as a new colour.
	button.BackgroundColor3 = palette[2]
	button:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		local color = button.BackgroundColor3
		if color ~= (button:GetAttribute("Applied") or palette[2]) then
			Kit.setChunky(button, { Color = color, Enabled = color:ToHex() ~= Theme.colors.disabled:ToHex() })
		end
	end)
	if props.Parent then
		button.Parent = props.Parent
	end
	return button
end

-- changes: Text, Color (palette name or Color3), Enabled, Icon, Sub
function Kit.setChunky(button, changes)
	local face = button:FindFirstChild("Face")
	if not face then
		return
	end
	if changes.Text ~= nil then
		button.Label.Text = changes.Text
	end
	if changes.Sub ~= nil and button:FindFirstChild("Sub") then
		button.Sub.Text = changes.Sub
	end
	if changes.Icon ~= nil and button:FindFirstChild("Glyph") then
		Icons.apply(button.Glyph, changes.Icon)
	end
	if changes.Color ~= nil then
		if type(changes.Color) == "string" then
			button:SetAttribute("Palette", changes.Color)
			button:SetAttribute("Color", nil)
		else
			button:SetAttribute("Palette", nil)
			button:SetAttribute("Color", changes.Color)
		end
	end
	local wasEnabled = button:GetAttribute("Enabled") ~= false
	if changes.Enabled ~= nil then
		button:SetAttribute("Enabled", changes.Enabled)
	end
	local enabled = button:GetAttribute("Enabled") ~= false
	if enabled and not wasEnabled and button.Visible then
		-- It just became possible (you can afford it now): a small hop says so.
		Kit.pop(button, 0.08, 0.26)
	end
	local palette = enabled and Theme.paletteOf(button:GetAttribute("Palette") or button:GetAttribute("Color") or "green") or Theme.palette.grey
	Kit.shade(face, palette)
	button.Lip.BackgroundColor3 = palette[4]
	button:SetAttribute("Applied", palette[2])
	button.BackgroundColor3 = palette[2]
	button.Label.TextTransparency = enabled and 0 or 0.15
	button.Label.TextColor3 = enabled and WHITE or Color3.fromRGB(236, 238, 248)
	if button:FindFirstChild("Glyph") then
		button.Glyph.ImageTransparency = enabled and 0 or 0.25
	end
	face.Shine.Visible = enabled
	button.Active = enabled
	button.AutoButtonColor = false
end

-- Older names, same component.
function Kit.button3d(props, onClick)
	return Kit.chunky(props, onClick)
end

function Kit.setButton3d(button, changes)
	Kit.setChunky(button, changes)
end

-- The first-generation flat button: now a chunky one. Its colour defaults to orange as it did.
function Kit.button(props, onClick)
	props.Color = props.Color or Theme.colors.orange
	props.Lip = props.Lip or 5
	props.Radius = props.Radius or 14
	return Kit.chunky(props, onClick)
end

function Kit.setButtonText(button, text: string)
	button.Label.Text = text
end

-- Enables/disables a button visually.
function Kit.setButtonEnabled(button, enabled: boolean, color: Color3?)
	Kit.setChunky(button, { Enabled = enabled, Color = enabled and (color or "green") or nil })
end

-- ---- surfaces ---------------------------------------------------------------------------------------

-- A hard shadow under a shape: the same rounded rectangle in ink, offset down and to the right.
local function shadowUnder(holder, radius: number, z: number, offset: number?)
	local drop = Kit.frame({
		Name = "Shadow",
		Position = UDim2.fromOffset(offset or 5, offset or 6),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = INK,
		BackgroundTransparency = 0.45,
		ZIndex = z,
		Parent = holder,
	})
	Kit.corner(drop, radius)
	return drop
end

-- A coloured card: a panel with a thick outline and a hard shadow. Returns the panel (parent your
-- content to it) and its holder (the thing a layout positions).
-- props: Name, Size, Position, AnchorPoint, Color (Color3 or palette name), Radius, Shadow (pixels,
--        0 = none), StrokeThickness, LayoutOrder, ZIndex, Parent
function Kit.card(props)
	local palette = Theme.paletteOf(props.Color or "blue")
	local radius = props.Radius or Theme.radius
	local z = props.ZIndex or 1
	local shadow = props.Shadow == nil and 5 or props.Shadow
	local holder = Kit.frame({
		Name = props.Name or "Card",
		Size = props.Size or UDim2.fromOffset(300, 120),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		LayoutOrder = props.LayoutOrder or 0,
		ZIndex = z,
		Parent = props.Parent,
	})
	if shadow > 0 then
		shadowUnder(holder, radius, z, shadow)
	end
	local panel = Kit.frame({ Name = "Panel", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = holder })
	Kit.corner(panel, radius)
	Kit.stroke(panel, INK, props.StrokeThickness or Theme.stroke)
	Kit.shade(panel, { palette[1]:Lerp(palette[2], 0.55), palette[2], palette[3] })
	return panel, holder
end

function Kit.setCardColor(panel, color)
	local palette = Theme.paletteOf(color)
	Kit.shade(panel, { palette[1]:Lerp(palette[2], 0.55), palette[2], palette[3] })
end

-- An item card: cream, on a tan lip, for things you can buy or own. Tone: "cream" (default),
-- "owned" (a green tint), "equipped" (gold), "locked" (grey).
-- props: Name, Size, Position, AnchorPoint, Tone, Radius, Lip, LayoutOrder, ZIndex, Parent
-- Returns the face (content goes in it) and the holder.
local TONES = {
	cream = { Color3.fromRGB(255, 252, 244), Color3.fromRGB(255, 236, 204), Color3.fromRGB(214, 172, 120) },
	owned = { Color3.fromRGB(240, 255, 226), Color3.fromRGB(198, 245, 170), Color3.fromRGB(96, 168, 70) },
	equipped = { Color3.fromRGB(255, 250, 210), Color3.fromRGB(255, 226, 120), Color3.fromRGB(200, 140, 30) },
	locked = { Color3.fromRGB(228, 230, 242), Color3.fromRGB(196, 200, 220), Color3.fromRGB(128, 134, 166) },
}
function Kit.item(props)
	local tone = TONES[props.Tone or "cream"] or TONES.cream
	local radius = props.Radius or 20
	local lip = props.Lip or 6
	local z = props.ZIndex or 1
	local holder = Kit.frame({
		Name = props.Name or "Item",
		Size = props.Size or UDim2.fromOffset(320, 150),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		LayoutOrder = props.LayoutOrder or 0,
		ZIndex = z,
		Parent = props.Parent,
	})
	local base = Kit.frame({ Name = "Lip", Position = UDim2.fromOffset(0, lip), Size = UDim2.new(1, 0, 1, -lip), BackgroundColor3 = tone[3], ZIndex = z, Parent = holder })
	Kit.corner(base, radius)
	Kit.stroke(base, INK, Theme.stroke)
	local face = Kit.frame({ Name = "Face", Size = UDim2.new(1, 0, 1, -lip), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = holder })
	Kit.corner(face, radius)
	Kit.stroke(face, INK, Theme.stroke)
	Kit.gradient(face, tone[1], tone[2], 90).Name = "Tint"
	return face, holder
end

function Kit.setItemTone(holder, toneName: string)
	local tone = TONES[toneName] or TONES.cream
	holder.Lip.BackgroundColor3 = tone[3]
	holder.Face.Tint.Color = ColorSequence.new(tone[1], tone[2])
end

-- A window: the royal-blue panel every menu opens in, with a striped body, a title tab breaking
-- the top edge (an icon over its left end), and a red close button on the top-right corner.
-- props: Name, Size, Position, AnchorPoint, Title, Icon, TitleColor (palette name), ZIndex, Parent, OnClose
-- Returns { holder, body, content, title (the label), icon, close }.
function Kit.window(props)
	local z = props.ZIndex or 30
	local radius = Theme.radiusPanel
	local holder = Kit.frame({
		Name = props.Name or "Window",
		Size = props.Size or UDim2.fromOffset(760, 520),
		Position = props.Position or UDim2.fromScale(0.5, 0.5),
		AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
		ZIndex = z,
		Parent = props.Parent,
	})
	shadowUnder(holder, radius, z, 8)
	local body = Kit.frame({ Name = "Body", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = holder })
	Kit.corner(body, radius)
	Kit.stroke(body, INK, 5)
	local s = Theme.surface.panel
	Kit.shade(body, { s[1], s[2], s[3] })
	local stripes = Kit.make("ImageLabel", {
		Name = "Stripes",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = Icons.STRIPES,
		ImageTransparency = 0.93,
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(48, 48),
		ZIndex = z + 1,
		Parent = body,
	})
	Kit.corner(stripes, radius)
	-- An inner rim: a lighter line just inside the outline, the edge catching the light.
	local rim = Kit.frame({ Name = "Rim", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), ZIndex = z + 1, Parent = body })
	Kit.corner(rim, radius - 5)
	Kit.stroke(rim, Color3.fromRGB(140, 190, 255), 2, 0.35)

	local title = Kit.frame({ Name = "Title", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(0, 62), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = WHITE, ZIndex = z + 6, Parent = holder })
	Kit.corner(title, 20)
	Kit.stroke(title, INK, 5)
	Kit.shade(title, Theme.paletteOf(props.TitleColor or "orange"))
	gloss(title, 20, z + 7, 0.34)
	Kit.padding(title, props.Icon and 74 or 34, 0, 34, 0)
	local titleLabel = Kit.label({ Name = "Text", Size = UDim2.new(0, 0, 1, 4), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontDisplay, Text = props.Title or "", TextSize = 40, ZIndex = z + 8, Parent = title })
	local icon
	if props.Icon then
		-- Children of a padded frame are placed from inside the padding: -40 puts its centre 34 pixels
		-- into the tab, so it hangs over the tab's left end.
		icon = Kit.icon(props.Icon, { Name = "Badge", Size = 84, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, -40, 0.5, -6), ZIndex = z + 9, Parent = title })
	end

	local close = Kit.chunky({ Name = props.CloseName or "PanelClose", Size = UDim2.fromOffset(58, 62), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 0, 8), Color = "red", Icon = "close", IconLayout = "only", IconSize = 34, Radius = 18, ZIndex = z + 10, Parent = holder }, props.OnClose)
	local content = Kit.frame({ Name = "Content", Position = UDim2.fromOffset(26, 50), Size = UDim2.new(1, -52, 1, -74), ZIndex = z + 3, Parent = holder })
	return { holder = holder, body = body, content = content, title = titleLabel, titleTab = title, icon = icon, close = close }
end

-- ---- small parts ------------------------------------------------------------------------------------

-- An icon on a glossy square tile in a colour (an item's badge).
-- props: Name, Size (pixels), Position, AnchorPoint, Color (palette name or Color3), Icon (name or
--        emoji), IconScale, ZIndex, LayoutOrder, Parent
-- tile.Icon is a text label (an emoji the atlas has no icon for still shows); tile.Glyph the icon.
function Kit.tile(props)
	local size = props.Size or 64
	local palette = Theme.paletteOf(props.Color or "blue")
	local z = props.ZIndex or 1
	local radius = math.floor(size * 0.28)
	local tile = Kit.frame({
		Name = props.Name or "Tile",
		Size = UDim2.fromOffset(size, size),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		BackgroundColor3 = WHITE,
		LayoutOrder = props.LayoutOrder or 0,
		ZIndex = z,
		Parent = props.Parent,
	})
	Kit.corner(tile, radius)
	Kit.stroke(tile, INK, size >= 56 and Theme.stroke or Theme.strokeSmall)
	Kit.shade(tile, palette)
	gloss(tile, radius, z + 1, 0.4)
	local glyph = Kit.icon(props.Icon, { Name = "Glyph", Size = UDim2.fromScale(props.IconScale or 0.86, props.IconScale or 0.86), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), ZIndex = z + 2, Parent = tile })
	local text = Kit.text({ Name = "Icon", Size = UDim2.fromScale(1, 1), Text = props.Icon or "", TextSize = math.floor(size * 0.56), ZIndex = z + 2, Parent = tile })
	local function sync()
		local shown = Icons.apply(glyph, text.Text)
		glyph.Visible = shown
		text.TextTransparency = shown and 1 or 0
	end
	sync()
	text:GetPropertyChangedSignal("Text"):Connect(sync)
	return tile
end

-- The older name. props.Icon is usually an emoji; the atlas icon for it is shown when there is one.
function Kit.badge(props)
	props.Color = props.Color or Theme.colors.orange
	return Kit.tile(props)
end

-- A small rounded label for a stat or a price ("x3 HUSS POWER"), in a colour, with an optional
-- icon over its left end. Recolour it by setting its BackgroundColor3.
-- props: Name, Text, Color (palette name or Color3; default navy), Icon, TextColor, TextSize, Height,
--        LayoutOrder, ZIndex, Parent
function Kit.pill(props)
	local z = props.ZIndex or 1
	local height = props.Height or 28
	local palette = Theme.paletteOf(props.Color or "navy")
	local pill = Kit.frame({
		Name = props.Name or "Pill",
		Size = UDim2.fromOffset(0, height),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = WHITE,
		LayoutOrder = props.LayoutOrder or 0,
		ZIndex = z,
		Parent = props.Parent,
	})
	Kit.corner(pill, height / 2)
	Kit.stroke(pill, INK, Theme.strokeSmall)
	Kit.shade(pill, palette)
	local iconRoom = props.Icon and math.floor(height * 0.95) or 0
	local label = Kit.label({
		Name = "Label",
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = props.Text or "",
		TextSize = props.TextSize or 15,
		TextColor3 = props.TextColor or WHITE,
		ZIndex = z + 2,
		Parent = pill,
	})
	Kit.padding(label, 10 + iconRoom, 0, 11, 0)
	if props.Icon then
		Kit.icon(props.Icon, { Name = "Glyph", Size = height + 12, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, iconRoom / 2 + 2, 0.5, -1), ZIndex = z + 3, Parent = pill })
	end
	-- Older screens recolour a pill through BackgroundColor3.
	pill:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		if pill.BackgroundColor3 ~= WHITE then
			Kit.shade(pill, Theme.paletteOf(pill.BackgroundColor3))
			pill.BackgroundColor3 = WHITE
		end
	end)
	return pill
end

-- A pill at a new height (and label size): its round ends, its icon and the room kept for it follow.
function Kit.resizePill(pill, height: number, textSize: number?)
	pill.Size = UDim2.fromOffset(0, height)
	pill:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, height / 2)
	local label = pill:FindFirstChild("Label")
	local glyph = pill:FindFirstChild("Glyph")
	local iconRoom = glyph and math.floor(height * 0.95) or 0
	if label then
		if textSize then
			label.TextSize = textSize
		end
		local padding = label:FindFirstChildOfClass("UIPadding")
		if padding then
			padding.PaddingLeft = UDim.new(0, 10 + iconRoom)
		end
	end
	if glyph then
		glyph.Size = UDim2.fromOffset(height + 12, height + 12)
		glyph.Position = UDim2.new(0, iconRoom / 2 + 2, 0.5, -1)
	end
end

-- A chip for the HUD: an icon breaking out of the left end of a glossy pill, a value, a small note.
-- props: Name, Icon, Text, Note, Color (palette name), TextSize, Height, LayoutOrder, ZIndex, Parent
-- Returns the chip; chip.Label and chip.Note can be changed later.
function Kit.chip(props)
	local z = props.ZIndex or 1
	local height = props.Height or 34
	local chip = Kit.frame({
		Name = props.Name or "Chip",
		Size = UDim2.fromOffset(0, height),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = WHITE,
		LayoutOrder = props.LayoutOrder or 0,
		ZIndex = z,
		Parent = props.Parent,
	})
	Kit.corner(chip, height / 2)
	Kit.stroke(chip, INK, Theme.strokeSmall)
	Kit.shade(chip, Theme.paletteOf(props.Color or "navy"))
	gloss(chip, height / 2, z + 1, 0.36)
	local row = Kit.frame({ Name = "Row", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z + 2, Parent = chip })
	Kit.list(row, Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	Kit.padding(row, props.Icon and height + 6 or 12, 0, 12, 0)
	local label = Kit.label({ Name = "Label", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = props.Text or "", TextSize = props.TextSize or 17, LayoutOrder = 1, ZIndex = z + 2, Parent = row })
	local note = Kit.label({ Name = "Note", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontBodyHeavy, Text = props.Note or "", TextSize = 13, TextColor3 = Color3.fromRGB(255, 244, 200), Visible = props.Note ~= nil, LayoutOrder = 2, ZIndex = z + 2, Parent = row })
	if props.Icon then
		Kit.icon(props.Icon, { Name = "Glyph", Size = height + 14, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, height / 2 - 2, 0.5, -2), ZIndex = z + 3, Parent = chip })
	end
	chip:SetAttribute("Kind", "chip")
	return chip, label, note
end

-- A red bubble on a button's corner: "!" or a count.
function Kit.dot(props)
	local size = props.Size or 26
	local dot = Kit.frame({
		Name = props.Name or "Dot",
		Size = UDim2.fromOffset(size, size),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = props.Position or UDim2.new(1, -4, 0, 4),
		BackgroundColor3 = WHITE,
		ZIndex = props.ZIndex or 10,
		Visible = props.Visible ~= false,
		Parent = props.Parent,
	})
	Kit.round(dot)
	Kit.stroke(dot, INK, Theme.strokeSmall)
	Kit.shade(dot, Theme.palette.red)
	Kit.label({ Name = "Label", Size = UDim2.fromScale(1, 1), Text = props.Text or "!", TextSize = math.floor(size * 0.62), ZIndex = (props.ZIndex or 10) + 1, Parent = dot })
	return dot
end

-- A meter: a dark trough with a glossy fill and a label over it, and an optional icon over its
-- left end. Returns { frame, fill, label, set(ratio, text) }.
-- props: Name, Size, Position, AnchorPoint, Color (palette name), ColorEnd (Color3, for the
--        older two-colour call), Icon, IconSize, TextSize, LayoutOrder, ZIndex, Parent
function Kit.meter(props)
	local z = props.ZIndex or 1
	local frame = Kit.frame({
		Name = props.Name or "Meter",
		Size = props.Size or UDim2.fromOffset(240, 28),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		BackgroundColor3 = Theme.surface.trough,
		BackgroundTransparency = 0.15,
		LayoutOrder = props.LayoutOrder or 0,
		ZIndex = z,
		Parent = props.Parent,
	})
	local height = frame.Size.Y.Offset > 0 and frame.Size.Y.Offset or 28
	Kit.corner(frame, height / 2)
	Kit.stroke(frame, INK, height >= 30 and Theme.stroke or Theme.strokeSmall)
	local inset = height >= 30 and 4 or 3
	local fill = Kit.frame({ Name = "Fill", Position = UDim2.fromOffset(inset, inset), Size = UDim2.new(0, 0, 1, -inset * 2), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = frame })
	Kit.corner(fill, (height - inset * 2) / 2)
	if props.ColorEnd and typeof(props.Color) == "Color3" then
		Kit.gradient(fill, props.Color, props.ColorEnd, 0).Name = "Tint"
	else
		Kit.shade(fill, Theme.paletteOf(props.Color or "gold"))
	end
	gloss(fill, (height - inset * 2) / 2, z + 2, 0.36)
	local label = Kit.label({ Name = "Label", Size = UDim2.fromScale(1, 1), Text = "", TextSize = props.TextSize or 15, ZIndex = z + 3, Parent = frame })
	local icon
	if props.Icon then
		local size = props.IconSize or height + 24
		icon = Kit.icon(props.Icon, { Name = "Glyph", Size = size, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 2, 0.5, -2), ZIndex = z + 4, Parent = frame })
	end
	local meter = { frame = frame, fill = fill, label = label, icon = icon }
	local ratioNow = 0
	function meter.set(ratio: number, text: string?)
		ratio = math.clamp(ratio, 0, 1)
		ratioNow = ratio
		fill.Size = UDim2.new(ratio, -inset * 2 * ratio, 1, -inset * 2)
		fill.Visible = ratio > 0.01
		if text then
			label.Text = text
		end
	end
	-- A new size: the round ends, the outline and the fill's inset follow the height.
	function meter.resize(size: Vector2)
		frame.Size = UDim2.fromOffset(size.X, size.Y)
		inset = size.Y >= 30 and math.max(4, math.floor(size.Y * 0.11 + 0.5)) or 3
		frame:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, size.Y / 2)
		frame:FindFirstChildOfClass("UIStroke").Thickness = size.Y >= 30 and Theme.stroke or Theme.strokeSmall
		fill.Position = UDim2.fromOffset(inset, inset)
		fill:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, (size.Y - inset * 2) / 2)
		meter.set(ratioNow)
	end
	return meter
end

-- The older name.
function Kit.progress(props)
	return Kit.meter(props)
end

-- A price: the currency's icon and the amount, as one row (for buttons and cards).
-- props: Name, Icon (default "power"), Text, TextSize, IconSize, ZIndex, LayoutOrder, Parent
function Kit.price(props)
	local z = props.ZIndex or 1
	local row = Kit.frame({ Name = props.Name or "Price", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = props.LayoutOrder or 0, ZIndex = z, Parent = props.Parent })
	Kit.list(row, Enum.FillDirection.Horizontal, 2, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	Kit.icon(props.Icon or "power", { Size = props.IconSize or 30, LayoutOrder = 1, ZIndex = z + 1, Parent = row })
	local label = Kit.label({ Name = "Label", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = props.Text or "", TextSize = props.TextSize or 20, LayoutOrder = 2, ZIndex = z + 1, Parent = row })
	return row, label
end

-- A header ribbon across the top of a card.
-- props: Name, Text, Color, Height, TextSize, ZIndex, Parent
function Kit.ribbon(props)
	local z = props.ZIndex or 1
	local height = props.Height or 48
	local ribbon = Kit.frame({
		Name = props.Name or "Ribbon",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.new(1, -40, 0, height),
		BackgroundColor3 = WHITE,
		ZIndex = z,
		Parent = props.Parent,
	})
	Kit.corner(ribbon, 16)
	Kit.stroke(ribbon, INK, Theme.stroke)
	Kit.shade(ribbon, Theme.paletteOf(props.Color or "orange"))
	gloss(ribbon, 16, z + 1, 0.34)
	Kit.label({ Name = "Label", Size = UDim2.fromScale(1, 1), Font = Theme.fontDisplay, Text = props.Text or "", TextSize = props.TextSize or 30, ZIndex = z + 2, Parent = ribbon })
	return ribbon
end

return Kit
