-- Actions: the two buttons the HUD is built around, and how they answer the player.
--
--   HUSS      the action you repeat thousands of times. It sinks when pressed and springs back;
--             every HUSS sends a gloss sweep across it and a ring off it, every third a bigger gold
--             ring and a bounce of the word. It shakes its head when the tank is full, and wears a
--             FULL tab until you spend the energy.
--   SHOW OFF  the payoff. It fills from the bottom as HUSS Energy reaches what a show-off needs
--             (the game's own rule: Config.SHOWOFF_MIN_FRACTION of capacity), muted until then.
--             When you can perform it colours up with a pop, then breathes and catches the light
--             now and then. A tab on its top edge says how close you are, what the show would pay,
--             or why you can't. Away from a stage it stays where it is, dimmer, and pressing it
--             asks to be guided to one.
--
-- Both are Kit chunky buttons; this module only adds the feedback. The HUD decides the state.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Icons)

local Actions = {}

local WHITE = Color3.new(1, 1, 1)
local INK = Theme.ink
local G = Theme.glaze

-- In the Glaze look the decoration that only says "look here" (light sweeps, breathing) stops with
-- REDUCE EFFECTS or Roblox's Reduce Motion. The classic look keeps it as it was.
local function stillness(glaze: boolean): boolean
	return glaze and Motion.reduced()
end

local function tween(instance, duration: number, goal, style: Enum.EasingStyle?, direction: Enum.EasingDirection?)
	local t = TweenService:Create(instance, TweenInfo.new(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

-- A band of light that crosses a face, inside its rounded shape (a gradient, so the corners clip it).
local function addSweep(face: Frame, z: number)
	local sweep = Kit.frame({ Name = "Sweep", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z, Parent = face })
	local corner = face:FindFirstChildOfClass("UICorner")
	if corner then
		corner:Clone().Parent = sweep
	end
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 24
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.38, 1),
		NumberSequenceKeypoint.new(0.5, 0.42),
		NumberSequenceKeypoint.new(0.62, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Offset = Vector2.new(-1.2, 0)
	gradient.Parent = sweep
	return gradient
end

local function sweep(gradient: UIGradient, duration: number?)
	gradient.Offset = Vector2.new(-1.2, 0)
	tween(gradient, duration or 0.42, { Offset = Vector2.new(1.2, 0) })
end

-- The same light for any chunky button (a menu button with something to buy behind it).
-- Returns play(duration).
function Actions.sheen(button: GuiObject)
	local face = button:FindFirstChild("Face") :: Frame
	local gradient = addSweep(face, face.ZIndex + 2)
	return function(duration: number?)
		sweep(gradient, duration or 0.6)
	end
end

-- A ring that leaves the button's edge and fades: one per HUSS, a big one on a beat.
local function ringPool(button: GuiObject, round: boolean, lip: number)
	local pool, cursor = {}, 0
	return function(color: Color3, grow: number, thickness: number, duration: number)
		cursor = cursor % 4 + 1
		local ring = pool[cursor]
		if not ring then
			ring = Kit.frame({ Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 0, Parent = button })
			ring.BackgroundTransparency = 1
			local corner = Instance.new("UICorner")
			corner.CornerRadius = round and UDim.new(0.5, 0) or UDim.new(0.26, 0)
			corner.Parent = ring
			local stroke = Instance.new("UIStroke")
			stroke.Name = "Stroke"
			stroke.Parent = ring
			pool[cursor] = ring
		end
		local stroke = ring.Stroke
		ring.Position = UDim2.new(0.5, 0, 0.5, -lip / 2)
		ring.Size = UDim2.new(1, -4, 1, -lip - 4)
		ring.Visible = true
		stroke.Color = color
		stroke.Thickness = thickness
		stroke.Transparency = 0.15
		tween(ring, duration, { Size = UDim2.new(grow, 0, grow, -lip) })
		tween(stroke, duration, { Transparency = 1, Thickness = 1 })
	end
end

-- A small tab on a button's top edge (state, payout, key) or a key cap on its corner. In the Glaze
-- look they are Glaze tabs (Kit.tag): ink text on the light ones.
local function tab(button: GuiObject, name: string, color: string, z: number)
	local pill
	if button:GetAttribute("Look") == "glaze" then
		pill = Kit.tag({ Name = name, Text = "", Color = color, TextSize = 13, Height = 20, PadX = 11, ZIndex = z, Parent = button })
		pill.Position = UDim2.new(0.5, 0, 0, -4)
	else
		pill = Kit.pill({ Name = name, Text = "", Color = color, TextSize = 12, Height = 22, ZIndex = z, Parent = button })
		pill.Position = UDim2.new(0.5, 0, 0, 1)
	end
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.Visible = false
	return pill
end

local function keyCap(button: GuiObject, z: number)
	local cap
	if button:GetAttribute("Look") == "glaze" then
		cap = Kit.tag({ Name = "Key", Text = "", Color = "navy", TextSize = 13, Height = 22, PadX = 7, Drop = false, ZIndex = z, Parent = button })
	else
		cap = Kit.pill({ Name = "Key", Text = "", Color = "navy", TextSize = 13, Height = 24, ZIndex = z, Parent = button })
	end
	cap.AnchorPoint = Vector2.new(0.5, 0.5)
	cap.Position = UDim2.new(0.14, 0, 0.16, 0)
	cap.Visible = false
	return cap
end

local function setTab(pill: Frame, text: string?, color: string?)
	if not text or text == "" then
		pill.Visible = false
		return
	end
	pill.Label.Text = text
	if color then
		if pill:GetAttribute("Look") == "glaze" then
			Kit.setTag(pill, color)
		else
			Kit.shade(pill, Theme.paletteOf(color))
		end
	end
	pill.Visible = true
end

-- HUSS ------------------------------------------------------------------------------------------------
-- props: Size (the face's diameter), Parent, LayoutOrder, ZIndex, Name (for a copy that must not
--        replace the HUD's button in Kit.registry)
-- Returns a controller: button, resize(size), tapped(beat), full(isFull), blocked(), setKey(text), update(dt, idle)
-- The Glaze HUSS (Theme.glaze): its label's share of the button and its tilt, the gloss band's
-- place on the round face, and the shadow a little further down than a button's (the engine
-- prototype's values, at the 160 design-pixel HUSS).
local HUSS_GLAZE = { text = 53 / 160, tilt = -5, glossInset = 24 / 160, glossTop = 9 / 160, glossHeight = 0.38, glossTransparency = 0.2 }

function Actions.huss(props)
	local size = props.Size or 144
	local glaze = (props.Look or Theme.look) == "glaze"
	local lip = glaze and G.lip.huss or 8
	local button = Kit.chunky({
		Name = props.Name or "HussButton",
		Look = props.Look,
		Size = UDim2.fromOffset(size, size + lip),
		Color = "orange",
		Font = Theme.fontDisplay,
		Text = "HUSS!",
		TextSize = math.floor(size * (glaze and HUSS_GLAZE.text or 0.3)),
		Radius = math.floor(size / 2),
		Lip = lip,
		StrokeThickness = glaze and G.outlineHeavy or 5,
		RimLine = false,
		Gloss = HUSS_GLAZE.glossTransparency,
		-- The Glaze press is played by the HUD after HussController has taken the input (Hud).
		ManualPress = glaze,
		Silent = true,
		LayoutOrder = props.LayoutOrder or 0,
		ZIndex = props.ZIndex or 2,
		Parent = props.Parent,
	})
	-- A circle at any size: the corners are half the button, not a number of pixels.
	Kit.setRadius(button, UDim.new(0.5, 0))
	button.Face.Shine:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
	if glaze then
		local orange = Theme.palette.orange
		button.Face.Tint.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, G.hussTop),
			ColorSequenceKeypoint.new(0.56, orange[2]),
			ColorSequenceKeypoint.new(1, orange[3]),
		})
		local shine = button.Face.Shine
		shine.Position = UDim2.new(HUSS_GLAZE.glossInset, 0, HUSS_GLAZE.glossTop, 0)
		shine.Size = UDim2.new(1 - 2 * HUSS_GLAZE.glossInset, 0, HUSS_GLAZE.glossHeight, 0)
		button.Shadow.Position = UDim2.fromOffset(G.shadow.inset, lip + G.shadow.drop + 2)
		button.Label.Rotation = HUSS_GLAZE.tilt
	end
	local z = props.ZIndex or 2
	local sweepGradient = addSweep(button.Face, z + 3)
	local ring = ringPool(button, true, lip)
	local fullTab = tab(button, "Status", "gold", z + 6)
	local key = keyCap(button, z + 6)
	local labelScale = Kit.scaleOf(button.Label)
	local scale = Kit.scaleOf(button)
	local controller = { button = button, pressing = false }
	local lastTap = os.clock()
	local lastSweep = 0

	function controller.resize(newSize: number)
		size = newSize
		button.Size = UDim2.fromOffset(size, size + lip)
		button.Label.TextSize = math.floor(size * (glaze and HUSS_GLAZE.text or 0.3))
		button.Label.Size = UDim2.new(1, -14, 1, -lip - 6)
	end

	-- Called by the HUD after HussController has had the input: cosmetic only.
	function controller.press(down: boolean)
		controller.pressing = down
		if glaze then
			-- The Glaze press: the face drops onto its lip and the button squashes (Motion).
			Kit.press(button, down)
		elseif down then
			tween(scale, 0.05, { Scale = 0.9 })
		else
			tween(scale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end

	-- beat: 1, 2, 3 (the third HUSS of a streak is the big one).
	function controller.tapped(beat: number)
		lastTap = os.clock()
		if stillness(glaze) then
			-- Reduced motion (Glaze): no punch, rings or light; the press itself (the face on its lip)
			-- says the HUSS was taken.
			return
		end
		local big = beat == 3
		labelScale.Scale = big and 1.32 or 1.12
		tween(labelScale, big and 0.32 or 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
		if os.clock() - lastSweep > 0.12 then
			lastSweep = os.clock()
			sweep(sweepGradient, big and 0.36 or 0.3)
		end
		if big then
			ring(Theme.palette.gold[1], 1.6, 6, 0.42)
			if not controller.pressing then
				Kit.pop(button, 0.07, 0.24)
			end
		else
			ring(WHITE, 1.22, 3, 0.3)
		end
	end

	-- Tried to HUSS with a full tank: a quick shake of the head.
	function controller.blocked()
		if stillness(glaze) then
			-- Reduced motion (Glaze): the word goes red for a moment instead of the shake.
			local label = button.Label
			label.TextColor3 = Theme.palette.red[1]
			task.delay(0.3, function()
				label.TextColor3 = WHITE
			end)
			return
		end
		local t = 0
		local connection
		connection = RunService.RenderStepped:Connect(function(dt)
			t += dt
			if t > 0.3 then
				button.Rotation = 0
				connection:Disconnect()
				return
			end
			button.Rotation = math.sin(t * 50) * 7 * (1 - t / 0.3)
		end)
	end

	function controller.full(isFull: boolean)
		setTab(fullTab, isFull and "FULL" or nil, "gold")
	end

	function controller.setKey(text: string?)
		setTab(key, text)
	end

	-- idle: nobody has HUSSed for a while and there is room in the tank. Now and then the light
	-- crosses the button, to say it can be pressed. Nothing else moves.
	function controller.update(_dt: number, invite: boolean)
		local now = os.clock()
		if invite and not stillness(glaze) and now - lastTap > 5 and now - lastSweep > 3.4 then
			lastSweep = now
			sweep(sweepGradient, 0.7)
		end
	end

	return controller
end

-- SHOW OFF --------------------------------------------------------------------------------------------
-- props: Size, Parent, LayoutOrder, ZIndex, OnClick
-- Returns a controller: button, resize(size), set(state, level, caption, captionColor), update(dt), setKey(text)
-- state: "away" (not on a stage), "charging" (on a stage, not enough energy), "ready", "closed"
-- (a stage you are not allowed on yet), "hidden". level: 0..1 of what a show-off needs.
-- The Glaze SHOW OFF (Theme.glaze, tokens.json): the icon's and the label's share of the button and
-- where their centres rest, as fractions so they follow every size (the reference's 124 button: icon
-- 76 from 4 under the top, label 20 on the bottom line).
local SHOW_GLAZE = { icon = 76 / 124, iconY = 0.34, text = 20 / 124, textY = 0.765, tilt = -6 }

function Actions.showOff(props)
	local size = props.Size or 112
	local glaze = (props.Look or Theme.look) == "glaze"
	local lip = glaze and G.lip.showOff or 7
	local z = props.ZIndex or 2
	local button = Kit.chunky({
		Name = props.Name or "ShowOffButton",
		Look = props.Look,
		Size = UDim2.fromOffset(size, size),
		Color = "grey",
		Font = Theme.fontDisplay,
		Text = "SHOW OFF",
		TextSize = glaze and math.floor(size * SHOW_GLAZE.text + 0.5) or 21,
		TextScaled = true,
		Icon = "venues",
		IconLayout = "top",
		IconSize = math.floor(size * (glaze and SHOW_GLAZE.icon or 0.5)),
		IconTilt = SHOW_GLAZE.tilt,
		IconPosition = glaze and UDim2.fromScale(0.5, SHOW_GLAZE.iconY) or nil,
		LabelPosition = glaze and UDim2.fromScale(0.5, SHOW_GLAZE.textY) or nil,
		LabelSize = glaze and UDim2.new(1, -12, 0, math.floor(size * 0.2)) or nil,
		Radius = glaze and G.radius.showOff or 26,
		Lip = lip,
		StrokeThickness = glaze and G.outline or 5,
		LayoutOrder = props.LayoutOrder or 0,
		ZIndex = z,
		Parent = props.Parent,
	}, props.OnClick)
	local face = button.Face
	-- The charge: the button's own colour, rising from the bottom of a grey face.
	local charge = Kit.frame({ Name = "Charge", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = face })
	face:FindFirstChildOfClass("UICorner"):Clone().Parent = charge
	if glaze then
		-- The face's bottom band darkens the charge as well.
		face.BottomShade.ZIndex = z + 2
	end
	local pink = Theme.palette.pink
	local chargeGradient = Instance.new("UIGradient")
	chargeGradient.Rotation = 90
	chargeGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, pink[1]),
		ColorSequenceKeypoint.new(0.55, pink[2]),
		ColorSequenceKeypoint.new(1, pink[3]),
	})
	chargeGradient.Parent = charge
	local sweepGradient = addSweep(face, z + 3)
	local ring = ringPool(button, false, lip)
	local caption = tab(button, "Status", "navy", z + 6)
	local key = keyCap(button, z + 6)
	local glyph = button.Glyph
	local glyphScale = Kit.scaleOf(glyph)
	local controller = { button = button, state = "hidden", level = 0 }
	local shownLevel = 0
	local lastSweep = 0
	local clock = 0

	local function setLevel(level: number)
		shownLevel = level
		if level <= 0.002 then
			chargeGradient.Transparency = NumberSequence.new(1)
		elseif level >= 0.998 then
			chargeGradient.Transparency = NumberSequence.new(0)
		else
			-- 0 is the top of the face. A soft edge a few pixels deep, with a slight wobble.
			local edge = 1 - level + math.sin(clock * 5) * 0.008
			local a = math.clamp(edge - 0.025, 0.002, 0.996)
			local b = math.clamp(edge + 0.025, a + 0.002, 0.998)
			chargeGradient.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(a, 1),
				NumberSequenceKeypoint.new(b, 0),
				NumberSequenceKeypoint.new(1, 0),
			})
		end
	end

	function controller.resize(newSize: number)
		size = newSize
		button.Size = UDim2.fromOffset(size, size)
		if glaze then
			local icon = Kit.iconSize(math.floor(size * SHOW_GLAZE.icon), "glaze")
			glyph.Size = UDim2.fromOffset(icon, icon)
			button.Label:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = math.floor(size * SHOW_GLAZE.text + 0.5)
			button.Label.Size = UDim2.new(1, -12, 0, math.floor(size * 0.2))
			return
		end
		glyph.Size = UDim2.fromOffset(math.floor(size * 0.5), math.floor(size * 0.5))
		-- The words grow with the button (21 at the first pass's 104).
		local limit = button.Label:FindFirstChildOfClass("UITextSizeConstraint")
		if limit then
			limit.MaxTextSize = math.max(21, math.floor(size * 0.19))
		end
		button.Label.Size = UDim2.new(1, -8, 0, math.max(24, math.floor(size * 0.2)))
	end

	function controller.setKey(text: string?)
		setTab(key, text)
	end

	function controller.set(state: string, level: number, text: string?, color: string?)
		local previous = controller.state
		controller.state = state
		controller.level = level
		button.Visible = state ~= "hidden"
		if state == "hidden" then
			return
		end
		local ready = state == "ready"
		if state ~= previous then
			Kit.setChunky(button, { Color = ready and "pink" or "grey", Enabled = true, Icon = state == "closed" and "locked" or "venues" })
			face.Shine.Visible = true
			if ready and previous ~= "hidden" and stillness(glaze) then
				-- Reduced motion (Glaze): the colour change alone says it.
			elseif ready and previous ~= "hidden" then
				-- The moment it becomes possible: a pop, a ring, the light across it.
				Kit.pop(button, 0.16, 0.32)
				ring(pink[1], 1.5, 6, 0.5)
				sweep(sweepGradient, 0.45)
			elseif previous ~= "hidden" then
				Kit.pop(button, 0.06, 0.2)
			end
		end
		charge.Visible = not ready and state ~= "closed"
		-- Away from a stage the charge still shows how close you are, a little dimmer.
		charge.BackgroundTransparency = state == "away" and 0.3 or 0
		setTab(caption, text, color or "navy")
	end

	-- Per frame: the charge eases to its level; when ready the icon breathes and the light
	-- crosses the button every few seconds.
	function controller.update(dt: number)
		clock += dt
		local state = controller.state
		if state == "hidden" then
			return
		end
		if state == "charging" or state == "away" then
			local target = controller.level
			if math.abs(target - shownLevel) > 0.001 or (target > 0 and target < 1) then
				setLevel(shownLevel + (target - shownLevel) * math.min(1, dt * 8))
			end
		end
		-- The Glaze icon rests tilted; the classic one upright.
		local tilt = glaze and SHOW_GLAZE.tilt or 0
		if state == "ready" and not stillness(glaze) then
			glyphScale.Scale = 1 + math.sin(clock * 3.4) * 0.05
			glyph.Rotation = tilt + math.sin(clock * 1.7) * 5
			if clock - lastSweep > 2.8 then
				lastSweep = clock
				sweep(sweepGradient, 0.55)
			end
		elseif glyphScale.Scale ~= 1 or glyph.Rotation ~= tilt then
			glyphScale.Scale = 1
			glyph.Rotation = tilt
		end
	end

	setLevel(0)
	return controller
end

-- Exposed for the lab's state sheet.
Actions.tabText = function(pill)
	return pill.Visible and pill.Label.Text or nil
end

return Actions
