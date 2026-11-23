-- Small helpers for building the UI from code.

local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

local Kit = {}

Kit.registry = {} -- named button callbacks (lets the Studio dev tools "click" buttons)
Kit.clickSound = nil -- set by Audio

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
	s.Color = color or Theme.colors.stroke
	s.Thickness = thickness or 3
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

-- Outline for text.
function Kit.textStroke(label, color: Color3?, thickness: number?)
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.colors.stroke
	s.Thickness = thickness or 2.5
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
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
		Font = Theme.font,
		TextColor3 = Theme.colors.text,
		TextSize = 20,
		Text = "",
	}
	for key, value in props do
		defaults[key] = value
	end
	return Kit.make("TextLabel", defaults)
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

-- Styled button. props: Size, Position, AnchorPoint, Text, TextSize, Color, TextColor, Name, Parent, LayoutOrder, ZIndex, Radius.
function Kit.button(props, onClick)
	local color = props.Color or Theme.colors.orange
	local button = Kit.make("TextButton", {
		Name = props.Name or "Button",
		Size = props.Size or UDim2.fromOffset(160, 48),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = props.LayoutOrder or 0,
		ZIndex = props.ZIndex or 1,
	})
	Kit.corner(button, props.Radius or 12)
	Kit.stroke(button, Theme.colors.stroke, props.StrokeThickness or 3)
	-- The caption lives in a child label so it can have its own outline.
	local label = Kit.text({
		Name = "Label",
		Size = UDim2.new(1, -8, 1, -4),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Font = props.Font or Theme.font,
		Text = props.Text or "",
		TextColor3 = props.TextColor or Theme.colors.text,
		TextSize = props.TextSize or 22,
		TextWrapped = true,
		RichText = props.RichText or false,
		ZIndex = (props.ZIndex or 1) + 1,
		Parent = button,
	})
	if props.TextStroke ~= false then
		Kit.textStroke(label, Theme.colors.stroke, 2)
	end
	local scale = Kit.scaleOf(button)
	button.MouseButton1Down:Connect(function()
		Kit.tween(scale, 0.07, { Scale = 0.92 })
	end)
	local function release()
		Kit.tween(scale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	button.MouseButton1Up:Connect(release)
	button.MouseLeave:Connect(release)
	button.MouseEnter:Connect(function()
		if button.Active then
			Kit.tween(scale, 0.1, { Scale = 1.04 })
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
	if props.Parent then
		button.Parent = props.Parent
	end
	return button
end

function Kit.setButtonText(button, text: string)
	button.Label.Text = text
end

-- Enables/disables a Kit.button visually.
function Kit.setButtonEnabled(button, enabled: boolean, color: Color3?)
	button.Active = enabled
	button.BackgroundColor3 = enabled and (color or Theme.colors.green) or Theme.colors.disabled
	button.Label.TextTransparency = enabled and 0 or 0.35
end

-- Design foundations ---------------------------------------------------------------------------------
-- The pieces new UI is built from: chunky and toy-like. A saturated face that is lighter at the
-- top, a darker lip underneath, a thick navy outline, a soft shine and outlined text. Everything
-- here is plain frames (no image assets), sized in the HUD's 1280x720 design space, with tap
-- targets big enough for a thumb.

function Kit.darker(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(0, 0, 0), amount)
end

function Kit.lighter(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(1, 1, 1), amount)
end

-- A raised button: the face sits on a darker lip and sinks into it when pressed.
-- props: Name, Size, Position, AnchorPoint, Color, Text, TextSize, Font, Radius, Lip, RichText,
--        LayoutOrder, ZIndex, Parent, Silent
-- Change it later with Kit.setButton3d(button, { Text =, Color =, Enabled = }).
function Kit.button3d(props, onClick)
	local color = props.Color or Theme.colors.green
	local lip = props.Lip or 6
	local radius = props.Radius or 14
	local z = props.ZIndex or 1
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
	local base = Kit.frame({ Name = "Lip", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Kit.darker(color, 0.42), ZIndex = z, Parent = button })
	Kit.corner(base, radius)
	Kit.stroke(base, Theme.colors.stroke, props.StrokeThickness or 3.5)
	local face = Kit.frame({ Name = "Face", Size = UDim2.new(1, 0, 1, -lip), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = z + 1, Parent = button })
	Kit.corner(face, radius)
	local gradient = Kit.gradient(face, Kit.lighter(color, 0.25), color, 90)
	gradient.Name = "Tint"
	local shine = Kit.frame({ Name = "Shine", Position = UDim2.new(0, 5, 0, 4), Size = UDim2.new(1, -10, 0.4, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8, ZIndex = z + 2, Parent = face })
	Kit.corner(shine, math.max(4, radius - 5))
	local label = Kit.text({
		Name = "Label",
		Size = UDim2.new(1, -14, 1, -4),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Font = props.Font or Theme.font,
		Text = props.Text or "",
		TextSize = props.TextSize or 22,
		TextWrapped = true,
		RichText = props.RichText or false,
		ZIndex = z + 3,
		Parent = face,
	})
	Kit.textStroke(label, Theme.colors.stroke, 2.5)

	local enabled = true
	local function press(down: boolean)
		Kit.tween(face, 0.06, { Position = UDim2.fromOffset(0, down and enabled and lip - 1 or 0) })
	end
	button.MouseButton1Down:Connect(function()
		press(true)
	end)
	button.MouseButton1Up:Connect(function()
		press(false)
	end)
	button.MouseLeave:Connect(function()
		press(false)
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
	button:SetAttribute("Color", color)
	button:GetAttributeChangedSignal("Enabled"):Connect(function()
		enabled = button:GetAttribute("Enabled") ~= false
	end)
	if props.Parent then
		button.Parent = props.Parent
	end
	return button
end

-- changes: Text, Color, Enabled
function Kit.setButton3d(button, changes)
	local face = button.Face
	if changes.Text ~= nil then
		face.Label.Text = changes.Text
	end
	if changes.Color ~= nil then
		button:SetAttribute("Color", changes.Color)
	end
	if changes.Enabled ~= nil then
		button:SetAttribute("Enabled", changes.Enabled)
	end
	local enabled = button:GetAttribute("Enabled") ~= false
	local color = enabled and (button:GetAttribute("Color") or Theme.colors.green) or Theme.colors.disabled
	face.Tint.Color = ColorSequence.new(Kit.lighter(color, enabled and 0.25 or 0.1), color)
	button.Lip.BackgroundColor3 = Kit.darker(color, 0.42)
	face.Label.TextTransparency = enabled and 0 or 0.35
	face.Shine.Visible = enabled
	button.Active = enabled
end

-- A panel with a thick outline and a drop shadow. Returns the panel (parent your content to it)
-- and its holder (the thing a layout positions).
-- props: Name, Size, Position, AnchorPoint, Color, Radius, Shadow (pixels, 0 = none), LayoutOrder, ZIndex, Parent
function Kit.card(props)
	local color = props.Color or Theme.colors.panelLight
	local radius = props.Radius or 16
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
		local drop = Kit.frame({ Name = "Shadow", Position = UDim2.fromOffset(0, shadow), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.colors.stroke, BackgroundTransparency = 0.35, ZIndex = z, Parent = holder })
		Kit.corner(drop, radius)
	end
	local panel = Kit.frame({ Name = "Panel", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = z + 1, Parent = holder })
	Kit.corner(panel, radius)
	Kit.stroke(panel, Theme.colors.stroke, props.StrokeThickness or 3.5)
	local gradient = Kit.gradient(panel, Kit.lighter(color, 0.1), Kit.darker(color, 0.12), 90)
	gradient.Name = "Tint"
	return panel, holder
end

function Kit.setCardColor(panel, color: Color3)
	panel.Tint.Color = ColorSequence.new(Kit.lighter(color, 0.1), Kit.darker(color, 0.12))
end

-- A square badge holding an icon (emoji), in the venue's / item's colour.
-- props: Name, Size (pixels), Position, AnchorPoint, Color, Icon, ZIndex, Parent
function Kit.badge(props)
	local size = props.Size or 64
	local color = props.Color or Theme.colors.orange
	local z = props.ZIndex or 1
	local badge = Kit.frame({
		Name = props.Name or "Badge",
		Size = UDim2.fromOffset(size, size),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = z,
		Parent = props.Parent,
	})
	Kit.corner(badge, math.floor(size * 0.26))
	Kit.stroke(badge, Theme.colors.stroke, 3)
	local gradient = Kit.gradient(badge, Kit.lighter(color, 0.3), Kit.darker(color, 0.15), 90)
	gradient.Name = "Tint"
	local shine = Kit.frame({ Name = "Shine", Position = UDim2.new(0, 4, 0, 4), Size = UDim2.new(1, -8, 0.4, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.78, ZIndex = z + 1, Parent = badge })
	Kit.corner(shine, math.floor(size * 0.2))
	Kit.text({ Name = "Icon", Size = UDim2.fromScale(1, 1), Text = props.Icon or "", TextSize = math.floor(size * 0.56), ZIndex = z + 2, Parent = badge })
	return badge
end

-- A small rounded label for a stat or a price ("x3 HUSS POWER").
-- props: Name, Text, Color, TextColor, TextSize, Height, LayoutOrder, ZIndex, Parent
function Kit.pill(props)
	local z = props.ZIndex or 1
	local height = props.Height or 26
	local pill = Kit.frame({
		Name = props.Name or "Pill",
		Size = UDim2.fromOffset(0, height),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = props.Color or Theme.colors.bg,
		LayoutOrder = props.LayoutOrder or 0,
		ZIndex = z,
		Parent = props.Parent,
	})
	Kit.corner(pill, height / 2)
	Kit.stroke(pill, Theme.colors.stroke, 2.5)
	local label = Kit.text({
		Name = "Label",
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = props.Text or "",
		TextSize = props.TextSize or 15,
		TextColor3 = props.TextColor or Theme.colors.text,
		ZIndex = z + 1,
		Parent = pill,
	})
	Kit.padding(label, 10, 0, 10, 0)
	Kit.textStroke(label, Theme.colors.stroke, 2)
	return pill
end

-- A chunky progress bar. Returns { frame, set(ratio, text) }.
-- props: Name, Size, Position, AnchorPoint, Color, ColorEnd, TextSize, LayoutOrder, ZIndex, Parent
function Kit.progress(props)
	local z = props.ZIndex or 1
	local frame = Kit.frame({
		Name = props.Name or "Progress",
		Size = props.Size or UDim2.fromOffset(240, 26),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		BackgroundColor3 = Theme.colors.bg,
		LayoutOrder = props.LayoutOrder or 0,
		ZIndex = z,
		Parent = props.Parent,
	})
	Kit.corner(frame, 10)
	Kit.stroke(frame, Theme.colors.stroke, 3)
	local fill = Kit.frame({ Name = "Fill", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(0, 0, 1, -6), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = z + 1, Parent = frame })
	Kit.corner(fill, 7)
	Kit.gradient(fill, props.Color or Theme.colors.power, props.ColorEnd or Theme.colors.orange, 0)
	local shine = Kit.frame({ Name = "Shine", Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 0.38, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.7, ZIndex = z + 2, Parent = fill })
	Kit.corner(shine, 5)
	local label = Kit.text({ Name = "Label", Size = UDim2.fromScale(1, 1), Font = Theme.fontNumber, TextSize = props.TextSize or 14, ZIndex = z + 3, Parent = frame })
	Kit.textStroke(label, Theme.colors.stroke, 2.5)
	local bar = { frame = frame, fill = fill, label = label }
	function bar.set(ratio: number, text: string?)
		ratio = math.clamp(ratio, 0, 1)
		fill.Size = UDim2.new(ratio, -6 * ratio, 1, -6)
		fill.Visible = ratio > 0.01
		if text then
			label.Text = text
		end
	end
	return bar
end

-- A header ribbon across the top of a card.
-- props: Name, Text, Color, Height, TextSize, ZIndex, Parent
function Kit.ribbon(props)
	local z = props.ZIndex or 1
	local color = props.Color or Theme.colors.orange
	local height = props.Height or 44
	local ribbon = Kit.frame({
		Name = props.Name or "Ribbon",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.new(1, -40, 0, height),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = z,
		Parent = props.Parent,
	})
	Kit.corner(ribbon, 12)
	Kit.stroke(ribbon, Theme.colors.stroke, 3.5)
	Kit.gradient(ribbon, Kit.lighter(color, 0.25), Kit.darker(color, 0.1), 90)
	local label = Kit.text({ Name = "Label", Size = UDim2.fromScale(1, 1), Font = Theme.fontComic, Text = props.Text or "", TextSize = props.TextSize or 30, ZIndex = z + 1, Parent = ribbon })
	Kit.textStroke(label, Theme.colors.stroke, 3)
	return ribbon
end

return Kit
