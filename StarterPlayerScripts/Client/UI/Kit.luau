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
local UserInputService = game:GetService("UserInputService")

local Icons = require(script.Parent.Icons)
local Motion = require(script.Parent.Motion)
local Theme = require(script.Parent.Theme)

local Kit = {}

Kit.registry = {} -- named button callbacks (lets the Studio dev tools "click" buttons)
Kit.clickSound = nil -- set by Audio
Kit.blockActivation = nil -- set by an open window (Windows.swiped): true ignores a button's activation

local INK = Theme.ink
local WHITE = Color3.new(1, 1, 1)
local G = Theme.glaze

-- Per Glaze button: where each piece rests (Kit.setRest moves one) and how to press it (Kit.press).
local restOf = setmetatable({}, { __mode = "k" })
local pressOf = setmetatable({}, { __mode = "k" })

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

-- The label size that shows an icon's drawing at `size`: a Glaze atlas cell keeps room round the
-- drawing for its sticker edge and drop, so its label is Icons.GLAZE_SCALE bigger. Until the Glaze
-- atlas is uploaded the classic icon stands in, at the classic size.
function Kit.iconSize(size: number, look: string?, name: string?): number
	local key = name and Icons.resolve(name)
	if look == "glaze" and Icons.hasGlaze() and not (key and Icons.CLASSIC_ONLY[key]) then
		return math.floor(size * Icons.GLAZE_SCALE + 0.5)
	end
	return size
end

-- An icon from the atlas. name: an icon's name or an emoji that stands for one.
-- props: Name, Size (UDim2 or pixels), Position, AnchorPoint, ZIndex, Color (tint), Rotation, LayoutOrder, Parent,
--        Look ("glaze": the sticker-edged icon from the Glaze atlas, sized by Kit.iconSize)
function Kit.icon(name: string?, props)
	props = props or {}
	local size = props.Size or 48
	-- In the Glaze look an icon is the sticker-edged one unless asked otherwise (Look = "classic"), or
	-- tinted (the tint would colour its white edge too), or sized by scale (it could not keep its size).
	local look = props.Look
	if look == nil and Theme.look == "glaze" and type(size) == "number" and (props.Color == nil or props.Color == WHITE) then
		look = "glaze"
	end
	if look ~= "glaze" then
		look = nil
	end
	if look == "glaze" and type(size) == "number" then
		size = Kit.iconSize(size, "glaze", name)
	end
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
	image:SetAttribute("IconLook", look)
	Icons.apply(image, name, look)
	return image
end

-- Points an icon Kit.icon made at another icon, in the look it was made in.
function Kit.applyIcon(image: ImageLabel, name: string?): boolean
	return Icons.apply(image, name, image:GetAttribute("IconLook"))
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

-- True when the Glaze look's motion is stilled (REDUCE EFFECTS or the system's reduced motion): the
-- feedback that only moves (pops, punches, shakes, rings, sweeps) is left out. The classic look keeps
-- all of it as it was.
function Kit.still(): boolean
	return Theme.look == "glaze" and Motion.reduced()
end

-- A lasting size for something that also pops and is hovered (HUSS while the tank is full): its resting
-- scale becomes base times the hover's grow (the Glaze hover keeps the two apart: the attributes Base and
-- Hover), over `time` seconds with a spring, or at once.
function Kit.setBaseScale(instance, base: number, time: number?)
	local scale = Kit.scaleOf(instance)
	local rest = (scale:GetAttribute("Hover") or 1) * base
	scale:SetAttribute("Base", base)
	scale:SetAttribute("Rest", rest)
	if time and time > 0 then
		Kit.tween(scale, time, { Scale = rest }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	else
		scale.Scale = rest
	end
end

-- Quick "pop" (scale punch) for feedback. None under Glaze with reduced motion (Kit.still).
function Kit.pop(instance, amount: number?, duration: number?)
	if Kit.still() then
		return
	end
	local scale = Kit.scaleOf(instance)
	-- From its resting size (a Glaze button under the pointer rests at the hover's size) and back to it:
	-- a pop never undoes the hover, nor the hover a pop.
	local rest = scale:GetAttribute("Rest") or 1
	scale.Scale = rest * (1 + (amount or 0.18))
	Kit.tween(scale, duration or 0.28, { Scale = rest }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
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

-- ---- the Glaze material --------------------------------------------------------------------------------
-- What the Glaze look puts on a face (Theme.glaze): the palette as a gradient that reaches its base
-- colour at faceMid, a dark band along the bottom, a gloss band that fades downwards, and a thin
-- light line just inside the top edge. Under it, the lip (as in the classic look) and one dark slab
-- for a shadow.

-- The face's gradient (named Tint, like Kit.shade's, so recolouring finds it).
function Kit.glazeShade(parent, palette, rotation: number?)
	local g = parent:FindFirstChild("Tint") or Instance.new("UIGradient")
	g.Name = "Tint"
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, palette[1]),
		ColorSequenceKeypoint.new(G.faceMid, palette[2]),
		ColorSequenceKeypoint.new(1, palette[3]),
	})
	g.Rotation = rotation or 90
	g.Parent = parent
	return g
end

-- A plate the HUD builds once (the hint, the training tray, a toast) worn in the look: in Glaze its
-- palette as the Glaze gradient, the small outline and no classic gloss; in classic exactly as built
-- (Kit.shade, the classic outline, its gloss if it had one).
function Kit.lookSurface(frame: GuiObject, color: string)
	local glaze = Theme.look == "glaze"
	if glaze then
		Kit.glazeShade(frame, Theme.paletteIn(color, "glaze"))
	else
		Kit.shade(frame, Theme.paletteOf(color))
	end
	local stroke = frame:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Thickness = glaze and G.outlineSmall or Theme.strokeSmall
	end
	local shine = frame:FindFirstChild("Shine")
	if shine then
		shine.Visible = not glaze
	end
end

local function cornerRadius(radius): UDim
	if radius == "full" then
		return UDim.new(0.5, 0)
	elseif typeof(radius) == "UDim" then
		return radius
	end
	return UDim.new(0, radius)
end

local function glazeCorner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = cornerRadius(radius)
	c.Parent = parent
	return c
end

-- The bottom band: a copy of the face's shape, dark only in its last `thickness` pixels (a gradient,
-- so the rounded corners shape it). faceHeight: the face's height in design pixels.
local function bottomShade(face, radius, z: number, faceHeight: number)
	local shade = Kit.frame({ Name = "BottomShade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, ZIndex = z, Parent = face })
	glazeCorner(shade, radius)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Parent = shade
	local function fit(height: number)
		local from = math.clamp(1 - G.bottomShade.thickness / math.max(height, 12), 0.05, 0.95)
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(from - 0.001, 1),
			NumberSequenceKeypoint.new(from, G.bottomShade.transparency),
			NumberSequenceKeypoint.new(1, G.bottomShade.transparency),
		})
	end
	fit(faceHeight)
	return shade, fit
end

-- The gloss band (named Shine, like the classic one, so the code that hides or reshapes it finds it).
local function glazeGloss(face, z: number, transparencyTop: number?)
	local spec = G.gloss
	local shine = Kit.frame({
		Name = "Shine",
		Position = UDim2.fromOffset(spec.insetSides, spec.insetTop),
		Size = UDim2.new(1, -spec.insetSides * 2, spec.height, 0),
		BackgroundColor3 = WHITE,
		ZIndex = z,
		Parent = face,
	})
	glazeCorner(shine, "full")
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Transparency = NumberSequence.new(transparencyTop or spec.transparencyTop, spec.transparencyBottom)
	gradient.Parent = shine
	return shine
end

-- The rim line, inset from the corners so it follows the flat part of the top edge.
local function rimLine(face, radius, z: number)
	local r = radius == "full" and 0 or (typeof(radius) == "UDim" and 0 or radius)
	local inset = radius == "full" and 0.18 or nil
	local line = Kit.frame({
		Name = "Rim",
		Position = inset and UDim2.new(inset, 0, 0, G.rimLine.top) or UDim2.fromOffset(math.floor(r * 0.75 + 0.5), G.rimLine.top),
		Size = inset and UDim2.new(1 - 2 * inset, 0, 0, G.rimLine.thickness) or UDim2.new(1, -2 * math.floor(r * 0.75 + 0.5), 0, G.rimLine.thickness),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = G.rimLine.transparency,
		ZIndex = z,
		Parent = face,
	})
	glazeCorner(line, "full")
	return line
end

-- A Glaze plate with no button behind it (the HUD's power capsule, rank pill, goal card, boost
-- badges): the shadow slab, the lip and the face, inside `holder`'s rectangle. Content goes in the
-- holder over the face (ZIndex z + 3 or more), within the top (height - lip) pixels.
-- props: Name, Size, Position, AnchorPoint, AutomaticSize, Color (palette name), Lip, Radius (pixels
--        or "full"), StrokeThickness, Gloss (false, or the gloss's top transparency), RimLine (false
--        for none), Shadow (false for none), BottomShade (false for none), FaceHeight (the face's
--        height when Size is not in pixels), Ring ({ Color, Inset, Thickness }: a thin ring inside
--        the face), ZIndex, LayoutOrder, Parent
-- Returns the holder and the face.
function Kit.capsule(props)
	local palette = Theme.paletteIn(props.Color or "navy", "glaze")
	local lip = props.Lip or G.lip.capsule
	local radius = props.Radius or Theme.radius
	local z = props.ZIndex or 1
	local holder = Kit.frame({
		Name = props.Name or "Capsule",
		Size = props.Size or UDim2.fromOffset(200, 56),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.None,
		LayoutOrder = props.LayoutOrder or 0,
		ZIndex = z,
		Parent = props.Parent,
	})
	holder:SetAttribute("Look", "glaze")
	if props.Shadow ~= false then
		local shadow = Kit.frame({ Name = "Shadow", Position = UDim2.fromOffset(G.shadow.inset, lip + G.shadow.drop), Size = UDim2.new(1, -2 * G.shadow.inset, 1, -lip), BackgroundColor3 = G.shadow.color, BackgroundTransparency = G.shadow.transparency, ZIndex = z, Parent = holder })
		glazeCorner(shadow, radius)
	end
	local thickness = props.StrokeThickness or G.outline
	local lipFrame = Kit.frame({ Name = "Lip", Position = UDim2.fromOffset(0, lip), Size = UDim2.new(1, 0, 1, -lip), BackgroundColor3 = palette[4], ZIndex = z, Parent = holder })
	glazeCorner(lipFrame, radius)
	Kit.stroke(lipFrame, INK, thickness)
	local face = Kit.frame({ Name = "Face", Size = UDim2.new(1, 0, 1, -lip), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = holder })
	glazeCorner(face, radius)
	Kit.stroke(face, INK, thickness)
	Kit.glazeShade(face, palette)
	local height = props.FaceHeight or ((props.Size and props.Size.Y.Offset or 56) - lip)
	if props.BottomShade ~= false then
		bottomShade(face, radius, z + 1, height)
	end
	if props.Gloss ~= false then
		glazeGloss(face, z + 2, type(props.Gloss) == "number" and props.Gloss or nil)
	end
	if props.RimLine ~= false then
		rimLine(face, radius, z + 2)
	end
	if props.Ring then
		-- A thin ring inside the face (the power capsule's gold ring).
		local inset = props.Ring.Inset or 3
		local ring = Kit.frame({ Name = "GoldRing", Position = UDim2.fromOffset(inset, inset), Size = UDim2.new(1, -2 * inset, 1, -2 * inset), ZIndex = z + 3, Parent = face })
		glazeCorner(ring, type(radius) == "number" and radius - inset or radius)
		Kit.stroke(ring, props.Ring.Color or Theme.glazePalette.gold[2], props.Ring.Thickness or G.outlineSmall)
	end
	return holder, face
end

-- A Glaze boost badge (the HUD's boosts): a small navy plate on its lip, the boost's icon, its value
-- on a tab in the boost's colour across the top edge, the time left on a navy tab hanging under it
-- (Theme.glaze.hud.badge), and a hidden pill beside it for the whole line (badge.Tip).
-- props: Name, Size (pixels, the reference is 44), Icon, Color (the value tab's palette), TipTextSize,
--        LayoutOrder, Parent
function Kit.boostBadge(props)
	local spec = G.hud.badge
	local size = props.Size or 44
	local lip = math.max(4, math.floor(G.lip.badge * size / 44 + 0.5))
	local badge = Kit.capsule({ Name = props.Name or "Badge", Size = UDim2.fromOffset(size, size), Color = "navy", Lip = lip, Radius = math.floor(spec.radius * size / 44 + 0.5), StrokeThickness = G.outlineSmall, Gloss = spec.gloss, RimLine = false, LayoutOrder = props.LayoutOrder, Parent = props.Parent })
	Kit.icon(props.Icon, { Name = "Glyph", Size = math.floor(size * spec.icon), Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, (size - lip) / 2), ZIndex = 5, Parent = badge })
	local value = Kit.tag({ Name = "Value", Text = "", Color = props.Color or "gold", TextSize = spec.tabText, Height = spec.tab, PadX = 7, Drop = false, ZIndex = 7, Parent = badge })
	value.AnchorPoint = Vector2.new(0.5, 0.5)
	value.Position = UDim2.new(0.5, 0, 0, -2)
	local timer = Kit.tag({ Name = "Timer", Text = "", Color = "navy", Font = Theme.fontBodyHeavy, TextSize = spec.tabText - 1, Height = spec.tab - 1, PadX = 6, Drop = false, StrokeThickness = 2, ZIndex = 7, Parent = badge })
	timer.AnchorPoint = Vector2.new(0.5, 0.5)
	timer.Position = UDim2.new(0.5, 0, 1, spec.timerDrop)
	local tip = Kit.pill({ Name = "Tip", Text = "", Color = "navy", TextSize = props.TipTextSize or 14, Height = spec.tipHeight, ZIndex = 9, Parent = badge })
	tip.Visible = false
	return badge
end

-- Keeps a plate as wide as what it holds (`content`, which sizes itself: AutomaticSize X), at least
-- `minWidth`. A plate cannot size itself with AutomaticSize: its layers are sized as a share of it.
-- Widths are measured on screen and turned back into design pixels by the plate's own height.
function Kit.fitWidth(holder, content: GuiObject, minWidth: number?)
	local function fit()
		local height = holder.Size.Y.Offset
		if holder.AbsoluteSize.Y < 1 or height <= 0 then
			return
		end
		local width = content.AbsoluteSize.X * height / holder.AbsoluteSize.Y
		holder.Size = UDim2.fromOffset(math.max(minWidth or 0, math.ceil(width)), height)
	end
	content:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
end

-- Recolours a Glaze plate or button face.
function Kit.setCapsuleColor(holder, color)
	local palette = Theme.paletteIn(color, "glaze")
	Kit.glazeShade(holder.Face, palette)
	holder.Lip.BackgroundColor3 = palette[4]
end

-- Light plates take ink text; the others white text with its ink outline.
local function tagText(label, color)
	local light = type(color) == "string" and Theme.lightPlates[color] == true
	label.TextColor3 = light and INK or WHITE
	local stroke = label:FindFirstChild("TextStroke")
	if stroke then
		stroke.Enabled = not light
	end
end

-- A Glaze tab: a small pill (a state on a button's edge, a caption on a capsule, a value on a badge).
-- A two-stop gradient, round ends, an ink outline, a short ink drop under it; ink text on a light
-- plate, outlined white text otherwise. Sized by its text, like Kit.pill.
-- props: Name, Text, Color (palette name), TextSize, Height, Font, PadX, StrokeThickness, Drop
--        (false for none), ZIndex, Parent
-- tag.Label is its text; recolour with Kit.setTag(tag, color).
function Kit.tag(props)
	local z = props.ZIndex or 1
	local height = props.Height or 18
	local color = props.Color or "gold"
	local palette = Theme.paletteIn(color, "glaze")
	local thickness = props.StrokeThickness or 2.5
	local tag = Kit.frame({
		Name = props.Name or "Tag",
		Size = UDim2.fromOffset(0, height),
		AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = z,
		Parent = props.Parent,
	})
	tag:SetAttribute("Look", "glaze")
	if props.Drop ~= false then
		local drop = Kit.frame({ Name = "Drop", Position = UDim2.fromOffset(0, 3), Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.5, ZIndex = z, Parent = tag })
		glazeCorner(drop, "full")
	end
	local face = Kit.frame({ Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = tag })
	glazeCorner(face, "full")
	Kit.stroke(face, INK, thickness)
	local gradient = Instance.new("UIGradient")
	gradient.Name = "Tint"
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(palette[1], palette[2])
	gradient.Parent = face
	local label = Kit.text({
		Name = "Label",
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Font = props.Font or Theme.fontUI,
		Text = props.Text or "",
		TextSize = props.TextSize or 12,
		ZIndex = z + 2,
		Parent = tag,
	})
	local pad = props.PadX or 9
	Kit.padding(label, pad, 0, pad, 0)
	local stroke = Kit.textStroke(label, INK, math.clamp((props.TextSize or 12) * 0.14, 1.5, 3))
	stroke.Name = "TextStroke"
	tagText(label, color)
	return tag
end

function Kit.setTag(tag, color)
	local face = tag:FindFirstChild("Face")
	if not face then
		return
	end
	local palette = Theme.paletteIn(color, "glaze")
	face.Tint.Color = ColorSequence.new(palette[1], palette[2])
	tagText(tag.Label, color)
end

-- A Glaze tab at a new height and text size.
function Kit.resizeTag(tag, height: number, textSize: number?)
	tag.Size = UDim2.fromOffset(0, height)
	if textSize then
		tag.Label.TextSize = textSize
	end
end

-- Where a piece of a Glaze button rests (it rides the face when pressed); for a piece added or
-- moved after the button was made.
function Kit.setRest(button, item: GuiObject, position: UDim2)
	local rest = restOf[button]
	if rest then
		rest[item] = position
	end
	item.Position = position
end

-- Presses or releases a Glaze button from code: for a button made with ManualPress, whose press
-- the caller plays after its own input handling (HUSS: Hud).
function Kit.press(button, down: boolean)
	local press = pressOf[button]
	if press then
		press(down)
	end
end

-- Rounds every layer of a Glaze or classic button the same way (HUSS is a circle at any size).
function Kit.setRadius(button, radius)
	local value = cornerRadius(radius)
	for _, name in { "Shadow", "Lip", "Face" } do
		local part = button:FindFirstChild(name)
		local corner = part and part:FindFirstChildOfClass("UICorner")
		if corner then
			corner.CornerRadius = value
		end
	end
	local face = button:FindFirstChild("Face")
	for _, name in { "BottomShade", "Bright" } do
		local part = face and face:FindFirstChild(name)
		local corner = part and part:FindFirstChildOfClass("UICorner")
		if corner then
			corner.CornerRadius = value
		end
	end
end

-- A point of a button squashed by k (x about the centre, y about the bottom), as a UDim2.
local function squashPosition(p: UDim2, k: Vector2): UDim2
	return UDim2.new(k.X * p.X.Scale + (1 - k.X) / 2, k.X * p.X.Offset, k.Y * p.Y.Scale + (1 - k.Y), k.Y * p.Y.Offset)
end

local function squashSize(s: UDim2, k: Vector2): UDim2
	return UDim2.new(k.X * s.X.Scale, k.X * s.X.Offset, k.Y * s.Y.Scale, k.Y * s.Y.Offset)
end

local function mouseInput(): boolean
	local last = UserInputService:GetLastInputType()
	return last ~= Enum.UserInputType.Touch and string.find(last.Name, "Gamepad") == nil
end

-- The Glaze candy button: Kit.chunky's props and behaviour, in the Glaze material and with the
-- Glaze motion (Motion.luau). Extra props: Shadow (false for none), Gloss (the gloss's top
-- transparency), RimLine (false for none), IconTilt (degrees), ManualPress (the caller presses it
-- with Kit.press, after its own input handling).
local function glazeChunky(props, onClick)
	local palette = Theme.paletteIn(props.Color or "green", "glaze")
	local lip = props.Lip or G.lip.small
	local radius = props.Radius or Theme.radius
	local z = props.ZIndex or 1
	local thickness = props.StrokeThickness or G.outline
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
	button:SetAttribute("Look", "glaze")
	if props.Shadow ~= false then
		local shadow = Kit.frame({ Name = "Shadow", Position = UDim2.fromOffset(G.shadow.inset, lip + G.shadow.drop), Size = UDim2.new(1, -2 * G.shadow.inset, 1, -lip), BackgroundColor3 = G.shadow.color, BackgroundTransparency = G.shadow.transparency, ZIndex = z, Parent = button })
		glazeCorner(shadow, radius)
	end
	local lipFrame = Kit.frame({ Name = "Lip", Position = UDim2.fromOffset(0, lip), Size = UDim2.new(1, 0, 1, -lip), BackgroundColor3 = palette[4], ZIndex = z, Parent = button })
	glazeCorner(lipFrame, radius)
	Kit.stroke(lipFrame, INK, thickness)
	local face = Kit.frame({ Name = "Face", Size = UDim2.new(1, 0, 1, -lip), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = button })
	glazeCorner(face, radius)
	Kit.stroke(face, INK, thickness)
	Kit.glazeShade(face, palette)
	local function faceHeight(): number
		local size = button.Size
		return (size.Y.Scale == 0 and size.Y.Offset > 0) and (size.Y.Offset - lip) or 48
	end
	local _, fitShade = bottomShade(face, radius, z + 1, faceHeight())
	button:GetPropertyChangedSignal("Size"):Connect(function()
		fitShade(faceHeight())
	end)
	-- What the pointer brightens (Motion.hover).
	local bright = Kit.frame({ Name = "Bright", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = z + 2, Parent = face })
	glazeCorner(bright, radius)
	glazeGloss(face, z + 2, props.Gloss)
	if props.RimLine ~= false then
		rimLine(face, radius, z + 2)
	end

	-- What is written on it, as in the classic button: on the button itself, riding the face down.
	local layout = props.IconLayout or "left"
	local iconSize = props.IconSize or 0
	local glyph
	if props.Icon then
		iconSize = props.IconSize or (layout == "top" and 52 or 34)
		glyph = Kit.icon(props.Icon, { Name = "Glyph", Size = iconSize, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Rotation = props.IconTilt or 0, ZIndex = z + 4, Parent = button })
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

	local rest = {}
	restOf[button] = rest
	if glyph and layout == "only" then
		rest[glyph] = props.IconPosition or UDim2.new(0.5, 0, 0.5, -lip / 2)
		label.Visible = false
	elseif glyph and layout == "top" then
		rest[glyph] = props.IconPosition or UDim2.new(0.5, 0, 0.5, -lip / 2 - (sub and 18 or 10))
		rest[label] = props.LabelPosition or UDim2.new(0.5, 0, 1, -lip - 16)
		label.Size = props.LabelSize or UDim2.new(1, -8, 0, 24)
	elseif glyph then
		rest[glyph] = props.IconPosition or UDim2.new(0, 10 + iconSize / 2, 0.5, -lip / 2)
		rest[label] = props.LabelPosition or UDim2.new(0.5, (iconSize + 6) / 2, 0.5, -lip / 2 - (sub and 7 or 0))
		label.Size = props.LabelSize or UDim2.new(1, -(iconSize + 26), 1, -lip - (sub and 18 or 6))
	else
		rest[label] = props.LabelPosition or UDim2.new(0.5, 0, 0.5, -lip / 2 - (sub and 8 or 0))
		label.Size = props.LabelSize or UDim2.new(1, -14, 1, -lip - (sub and 20 or 6))
	end
	if sub then
		rest[sub] = UDim2.new(0.5, glyph and layout == "left" and (iconSize + 6) / 2 or 0, 1, -lip - 12 - (props.SubOffset or 0))
		sub.Size = UDim2.new(1, -12, 0, 14)
	end
	for item, position in rest do
		item.Position = position
	end

	-- The press, the release and the hover, as one pose: where the lip, the face and everything on
	-- the face go for (pressed, hovered), tweened with that moment's timing.
	local enabled = true
	local pressed, hovered = false, false
	local lipRest, faceRest = lipFrame.Position, face.Position
	local partSize = lipFrame.Size
	local scale = Kit.scaleOf(button)
	local function pose(spec)
		local reduced = Motion.reduced()
		local down = pressed and enabled
		local drop = down and (lip - 1) or 0
		local k = (down and not reduced) and Motion.press.squash or Vector2.one
		local lift = UDim2.fromOffset(0, (hovered and enabled and not down and not reduced) and -Motion.hover.lift or 0)
		Motion.tween(lipFrame, spec, { Position = squashPosition(lipRest, k) + lift, Size = squashSize(partSize, k) })
		Motion.tween(face, spec, { Position = squashPosition(faceRest + UDim2.fromOffset(0, drop), k) + lift, Size = squashSize(partSize, k) })
		for item, position in rest do
			Motion.tween(item, spec, { Position = squashPosition(position + UDim2.fromOffset(0, drop), k) + lift })
		end
	end
	local function hover(on: boolean)
		hovered = on and enabled
		local reduced = Motion.reduced()
		local spec = Motion.hover
		local time = on and spec.time or spec.out
		-- The size a pop settles back to (Kit.pop): the hover's, not 1, while the pointer is on it (times a
		-- lasting size, Kit.setBaseScale).
		local hoverGrow = (hovered and not reduced) and spec.grow or 1
		scale:SetAttribute("Hover", hoverGrow)
		local rest = hoverGrow * (scale:GetAttribute("Base") or 1)
		scale:SetAttribute("Rest", rest)
		Motion.tween(scale, spec, { Scale = rest }, time)
		Motion.tween(button, spec, { Rotation = (hovered and not reduced) and spec.tilt or 0 }, time)
		Motion.tween(bright, spec, { BackgroundTransparency = hovered and (1 - spec.brighten) or 1 }, time)
		pose(spec)
	end
	local function press(down: boolean)
		if down == pressed then
			return
		end
		pressed = down
		pose(down and Motion.press or Motion.release)
	end
	pressOf[button] = press
	if not props.ManualPress then
		button.MouseButton1Down:Connect(function()
			press(true)
		end)
		button.MouseButton1Up:Connect(function()
			press(false)
		end)
	end
	button.MouseLeave:Connect(function()
		pressed = false
		if hovered then
			hover(false)
		else
			pose(Motion.release)
		end
	end)
	button.MouseEnter:Connect(function()
		if enabled and mouseInput() then
			hover(true)
		end
	end)
	local function fire()
		-- An activation that ends a touch drag inside a window is not a press (Windows.swiped).
		if Kit.blockActivation and Kit.blockActivation() then
			return
		end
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

-- ---- the chunky button --------------------------------------------------------------------------------
-- A raised button: a glossy face on a darker lip, sinking into it when pressed.
-- props: Name, Size, Position, AnchorPoint, Color (palette name or Color3), Text, TextSize, Font,
--        Icon (name or emoji), IconSize, IconLayout ("left" | "top" | "only"), Sub (smaller second
--        line), SubSize, SubOffset (pixels up from the bottom edge, for round buttons), Radius,
--        Lip, StrokeThickness, RichText, TextScaled, LayoutOrder, ZIndex, Parent, Silent (no click sound),
--        IconPosition, LabelPosition, LabelSize (where the icon's and the label's centres rest, and the
--        label's box, for a button that lays out its own insides; otherwise the layout's defaults)
-- Change it later with Kit.setChunky(button, { Text =, Color =, Enabled =, Icon =, Sub = }).
-- In the Glaze look (Theme.look, or props.Look) it is drawn in the Glaze material (glazeChunky).
function Kit.chunky(props, onClick)
	if (props.Look or Theme.look) == "glaze" then
		return glazeChunky(props, onClick)
	end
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
		-- An activation that ends a touch drag inside a window is not a press (Windows.swiped).
		if Kit.blockActivation and Kit.blockActivation() then
			return
		end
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
-- An X drawn in the engine: two crossed bars with one ink outline round the whole shape. Sharp at any size,
-- and no icon atlas behind it. props: Name, Size (the X's width and height), Color, Outline (its thickness),
-- ZIndex, Parent. Returns its frame (place it by its middle).
function Kit.cross(props)
	local size = props.Size or 28
	local z = props.ZIndex or 1
	local outline = props.Outline or math.max(2, math.floor(size * 0.11 + 0.5))
	local thick = math.floor(size * 0.3 + 0.5)
	-- A bar this long, turned 45 degrees, is `size` across with its thickness.
	local long = math.floor(size * 1.414 - thick + 0.5)
	local holder = Kit.frame({ Name = props.Name or "Cross", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), ZIndex = z, Parent = props.Parent })
	-- The outline first (both bars, grown by it), then the bars over it: no line where they cross.
	for layer, grow in { 2 * outline, 0 } do
		for _, angle in { 45, -45 } do
			local bar = Kit.frame({
				Name = layer == 1 and "Edge" or "Bar",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(long + grow, thick + grow),
				Rotation = angle,
				BackgroundColor3 = layer == 1 and INK or (props.Color or WHITE),
				ZIndex = z + layer - 1,
				Parent = holder,
			})
			Kit.corner(bar, math.floor((thick + grow) * 0.28 + 0.5))
		end
	end
	return holder
end

-- A window's close button in the Glaze material: the red candy button, round, with the X drawn on it
-- (Kit.cross). It was the atlas's `close` icon, whose sticker edge put a pale ring round a thin X at this
-- size (Andrew, 2026-11-30: "Close-button X rendering"). props: Kit.chunky's, and Cross (the X's size).
-- The X is the button's `Glyph` and rides its face when pressed.
function Kit.closeButton(props, onClose)
	local size = props.Cross or 28
	props.Cross = nil
	props.Color = props.Color or "red"
	props.Text = ""
	props.Radius = props.Radius or "full"
	local button = Kit.chunky(props, onClose)
	local cross = Kit.cross({ Name = "Glyph", Size = size, ZIndex = (props.ZIndex or 1) + 4, Parent = button })
	Kit.setRest(button, cross, UDim2.new(0.5, 0, 0.5, -(props.Lip or G.lip.small) / 2))
	return button
end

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
	local glaze = button:GetAttribute("Look") == "glaze"
	if changes.Icon ~= nil and button:FindFirstChild("Glyph") then
		Icons.apply(button.Glyph, changes.Icon, glaze and "glaze" or nil)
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
	local colorKey = button:GetAttribute("Palette") or button:GetAttribute("Color") or "green"
	local palette = enabled and (glaze and Theme.paletteIn(colorKey, "glaze") or Theme.paletteOf(colorKey)) or Theme.palette.grey
	if glaze then
		Kit.glazeShade(face, palette)
	else
		Kit.shade(face, palette)
	end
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

-- The Glaze bubble (Theme.glaze.dot): a dark drop under it, a white ring round the red, the red's ink
-- outline, a white highlight across its top, the count or "!" in display type with an ink edge; tilted a
-- little. dot.Label is its text. Kit.setDotText sets it (a count over 9 reads 9+, and the type steps down
-- for two characters).
local function glazeDot(props)
	local spec = G.dot
	local size = props.Size or spec.size
	local z = props.ZIndex or 10
	-- `size` is the bubble with its ink outline; the white ring is drawn round that.
	local outer = size + 2 * spec.ring
	local dot = Kit.frame({
		Name = props.Name or "Dot",
		Size = UDim2.fromOffset(outer, outer),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = props.Position or UDim2.new(1, -4, 0, 4),
		Rotation = spec.tilt,
		ZIndex = z,
		Visible = props.Visible ~= false,
		Parent = props.Parent,
	})
	dot:SetAttribute("Look", "glaze")
	dot:SetAttribute("Size", size)
	local drop = Kit.frame({ Name = "Drop", Position = UDim2.fromOffset(0, math.max(2, math.floor(spec.drop * size / spec.size + 0.5))), Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.45, ZIndex = z, Parent = dot })
	Kit.round(drop)
	local ring = Kit.frame({ Name = "Ring", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z, Parent = dot })
	Kit.round(ring)
	-- The red inside the ring; its ink outline is drawn outside it, so it is that much smaller.
	local inner = size - 2 * G.outlineSmall
	local red = Kit.frame({ Name = "Red", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(inner, inner), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = dot })
	Kit.round(red)
	Kit.stroke(red, INK, G.outlineSmall)
	Kit.shade(red, Theme.palette.red)
	local shine = Kit.frame({ Name = "Shine", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.09, 0), Size = UDim2.new(0.62, 0, 0.32, 0), BackgroundColor3 = WHITE, ZIndex = z + 2, Parent = red })
	Kit.round(shine)
	local shineFade = Instance.new("UIGradient")
	shineFade.Rotation = 90
	shineFade.Transparency = NumberSequence.new(spec.gloss, 0.95)
	shineFade.Parent = shine
	local label = Kit.label({ Name = "Label", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 1), Font = Theme.fontDisplay, Text = props.Text or "!", TextSize = math.floor(spec.font * size / spec.size + 0.5), Stroke = math.max(1.5, size / 16), ZIndex = z + 3, Parent = dot })
	label:SetAttribute("Full", label.TextSize)
	return dot
end

-- What a bubble says: "!" or a count (over 9: "9+"), in its full type size for one character and a step
-- smaller for two. Works for either look's bubble.
function Kit.setDotText(dot: GuiObject, text: string?)
	local label = dot:FindFirstChild("Label")
	if not label then
		return
	end
	local value = text or "!"
	local count = tonumber(value)
	if count and count > 9 then
		value = "9+"
	end
	label.Text = value
	local full = label:GetAttribute("Full")
	if full then
		label.TextSize = #value > 1 and math.floor(full * 0.8 + 0.5) or full
	end
end

-- A bubble that waits to be claimed calls now and then: it swells and a red ring leaves it (Theme.glaze.dot).
-- Nothing with REDUCE EFFECTS (Kit.still).
function Kit.dotPing(dot: GuiObject)
	if Kit.still() or not dot.Visible then
		return
	end
	local spec = G.dot
	local scale = Kit.scaleOf(dot)
	local rest = scale:GetAttribute("Rest") or 1
	scale.Scale = rest
	local up = TweenService:Create(scale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = rest * spec.pulseScale })
	up.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed then
			Kit.tween(scale, 0.34, { Scale = rest }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end
	end)
	up:Play()
	local ping = Kit.frame({ Name = "Ping", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.9), ZIndex = dot.ZIndex, Parent = dot })
	Kit.round(ping)
	local stroke = Kit.stroke(ping, Theme.palette.red[2], 4)
	Kit.tween(ping, 0.6, { Size = UDim2.fromScale(spec.ping, spec.ping) })
	Kit.tween(stroke, 0.6, { Transparency = 1, Thickness = 1 })
	task.delay(0.62, function()
		ping:Destroy()
	end)
end

-- A red bubble on a button's corner: "!" or a count.
function Kit.dot(props)
	if (props.Look or Theme.look) == "glaze" then
		return glazeDot(props)
	end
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

-- The Glaze meter (the HUD's energy bar): a dark tube with an ink outline on a lip of its own, a
-- glossy striped fill, a shadow slab under it, the label over it and an optional icon over its left
-- end. The same controller as Kit.meter: { frame, fill, label, icon, set(ratio, text), resize(size) },
-- where frame is the holder (its size is the whole bar, lip included).
-- props: Name, Size, Position, AnchorPoint, Color (palette name), Lip, Icon, IconSize, TextSize, Font,
--        LayoutOrder, ZIndex, Parent
local STRIPE_TILE = 34
-- How far the body's group reaches past the bar on every side: the ink outlines are drawn outside their
-- rectangles, and a group cuts off what leaves it.
local TUBE_MARGIN = 6
function Kit.tube(props)
	local z = props.ZIndex or 1
	local size = props.Size or UDim2.fromOffset(240, 36)
	local frame = Kit.frame({
		Name = props.Name or "Meter",
		Size = size,
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		LayoutOrder = props.LayoutOrder or 0,
		ZIndex = z,
		Parent = props.Parent,
	})
	frame:SetAttribute("Look", "glaze")
	-- The body (the shadow, the lip, the trough) is one group: drawn as one picture, then made as see-through
	-- as asked (meter.setGlass), so its layers never show through one another. The fill, the numbers, the
	-- icon and the trough's outline are drawn over it and keep their own strength.
	local m = TUBE_MARGIN
	local body = Kit.make("CanvasGroup", { Name = "Body", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(-m, -m), ZIndex = z, Parent = frame })
	local shadow = Kit.frame({ Name = "Shadow", BackgroundColor3 = G.shadow.color, BackgroundTransparency = G.shadow.transparency, ZIndex = z, Parent = body })
	glazeCorner(shadow, "full")
	local lipFrame = Kit.frame({ Name = "Lip", BackgroundColor3 = Theme.palette.navy[4], ZIndex = z, Parent = body })
	glazeCorner(lipFrame, "full")
	Kit.stroke(lipFrame, INK, G.outline)
	local trough = Kit.frame({ Name = "Trough", BackgroundColor3 = Theme.surface.trough, ZIndex = z + 1, Parent = body })
	glazeCorner(trough, "full")
	Kit.stroke(trough, INK, G.outline)
	-- The trough's edge again, over the group: it stays dark and crisp while the body is see-through.
	local rim = Kit.frame({ Name = "Rim", ZIndex = z + 1, Parent = frame })
	glazeCorner(rim, "full")
	Kit.stroke(rim, INK, G.outline)
	-- Where the fill lives: the trough's rectangle, over the body.
	local fillLayer = Kit.frame({ Name = "FillLayer", ZIndex = z + 2, Parent = frame })
	local fill = Kit.frame({ Name = "Fill", BackgroundColor3 = WHITE, ZIndex = z + 2, Parent = fillLayer })
	glazeCorner(fill, "full")
	Kit.glazeShade(fill, Theme.paletteIn(props.Color or "gold", "glaze"))
	-- Stripes inside the fill's round ends (a UICorner clips an image to its shape).
	local STRIPES = 0.72
	local stripes = Kit.make("ImageLabel", { Name = "Stripes", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = Icons.STRIPES, ImageTransparency = STRIPES, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(STRIPE_TILE, STRIPE_TILE), ZIndex = z + 3, Parent = fill })
	glazeCorner(stripes, "full")
	glazeGloss(fill, z + 4)
	local label = Kit.label({ Name = "Label", Text = "", Font = props.Font or Theme.fontDisplay, TextSize = props.TextSize or 15, ZIndex = z + 5, Parent = frame })
	local icon
	if props.Icon then
		icon = Kit.icon(props.Icon, { Name = "Glyph", Size = props.IconSize or 60, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = z + 6, Parent = frame })
	end
	local meter = { frame = frame, fill = fill, label = label, icon = icon, lip = 0, body = body }
	local ratioNow, inset = 0, 4
	function meter.set(ratio: number, text: string?)
		ratio = math.clamp(ratio, 0, 1)
		ratioNow = ratio
		fill.Size = UDim2.new(ratio, -inset * 2 * ratio, 1, -inset * 2)
		fill.Visible = ratio > 0.01
		if text then
			label.Text = text
		end
	end
	-- How see-through the body (0 solid) and the fill are; over `time` seconds, or at once.
	local glassTweens = {}
	function meter.setGlass(bodyGlass: number, fillGlass: number, time: number?)
		for _, t in glassTweens do
			t:Cancel()
		end
		table.clear(glassTweens)
		local goals = {
			{ body, { GroupTransparency = bodyGlass } },
			{ fill, { BackgroundTransparency = fillGlass } },
			{ stripes, { ImageTransparency = STRIPES + (1 - STRIPES) * fillGlass } },
		}
		for _, entry in goals do
			if time and time > 0 then
				local t = TweenService:Create(entry[1], TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), entry[2])
				t:Play()
				table.insert(glassTweens, t)
			else
				for key, value in entry[2] do
					(entry[1] :: any)[key] = value
				end
			end
		end
	end
	-- A new size: the lip, the tube, the fill's inset and the shadow follow the height.
	function meter.resize(newSize: Vector2)
		frame.Size = UDim2.fromOffset(newSize.X, newSize.Y)
		local lip = math.max(4, math.floor(newSize.Y * 8 / 44 + 0.5))
		meter.lip = lip
		local tube = newSize.Y - lip
		inset = math.max(3, math.floor(tube * 0.11 + 0.5))
		body.Size = UDim2.new(1, 2 * m, 1, 2 * m + G.shadow.drop)
		trough.Position = UDim2.fromOffset(m, m)
		trough.Size = UDim2.new(1, -2 * m, 0, tube)
		rim.Size = UDim2.new(1, 0, 0, tube)
		fillLayer.Size = UDim2.new(1, 0, 0, tube)
		lipFrame.Position = UDim2.fromOffset(m, m + lip)
		lipFrame.Size = UDim2.new(1, -2 * m, 0, tube)
		shadow.Position = UDim2.fromOffset(m, m + lip + G.shadow.drop)
		shadow.Size = UDim2.new(1, -2 * m, 0, tube)
		fill.Position = UDim2.fromOffset(inset, inset)
		label.Size = UDim2.new(1, 0, 0, tube)
		meter.set(ratioNow)
	end
	meter.resize(Vector2.new(size.X.Offset, size.Y.Offset))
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
