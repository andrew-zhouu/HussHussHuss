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

return Kit
