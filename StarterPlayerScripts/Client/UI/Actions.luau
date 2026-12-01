-- Actions: the two buttons the HUD is built around, and how they answer the player.
--
--   HUSS      the action you repeat thousands of times. It sinks when pressed and springs back;
--             every HUSS sends a gloss sweep across it and a ring off it, every third a bigger gold
--             ring and a bounce of the word. While the tank is full (Glaze) it is in its ready state:
--             bigger, a hotter gold, a glow and turning rays behind it, a rattle every few seconds that
--             SHOW OFF answers, a FULL! tab (HUSS_FULL); it shakes its head if pressed, and goes back
--             when the energy is spent. In a slot of its own, so it grows without moving SHOW OFF.
--   SHOW OFF  the payoff. It fills from the bottom as HUSS Energy reaches what a show-off needs
--             (the game's own rule: the server's derived.showMin, Formulas.derive), muted until then.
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

-- A ring that leaves the button's edge and fades: one per HUSS, a big one on a beat. It starts just
-- outside the face's outline (`outline`), so all of it is seen, and stays strong most of its way out
-- before it fades (2026-11-25: the rings started under the face and were faded by the time they left
-- it, so on a busy screen they hardly showed).
local function ringPool(button: GuiObject, round: boolean, lip: number, outline: number?)
	local pool, cursor = {}, 0
	local edge = 2 * ((outline or 0) + 1)
	return function(color: Color3, grow: number, thickness: number, duration: number)
		cursor = cursor % 6 + 1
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
		ring.Size = UDim2.new(1, edge, 1, -lip + edge)
		ring.Visible = true
		stroke.Color = color
		stroke.Thickness = thickness
		stroke.Transparency = 0
		tween(ring, duration, { Size = UDim2.new(grow, edge, grow, -lip * grow + edge) })
		tween(stroke, duration, { Transparency = 1, Thickness = math.max(1, thickness * 0.35) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
end

-- A tab on a button's top edge (state, payout, key) or a key cap on its corner. In the Glaze look they are
-- Glaze tabs (Kit.tag): ink text on the light ones, and sized from the button (Andrew, 2026-11-25: GO TO A
-- STAGE and FULL! were 13-point footnotes): TAB.share of the button's size, between TAB.min and TAB.max,
-- the tab that much plus TAB.pad tall.
local TAB = { share = 0.152, min = 16, max = 21, pad = 12, padX = 13 }
local function tabSize(buttonSize: number): (number, number)
	local text = math.clamp(math.floor(buttonSize * TAB.share + 0.5), TAB.min, TAB.max)
	return text, text + TAB.pad
end

local function tab(button: GuiObject, name: string, color: string, z: number, buttonSize: number?, font: Enum.Font?)
	local pill
	if button:GetAttribute("Look") == "glaze" then
		local text, height = tabSize(buttonSize or 120)
		pill = Kit.tag({ Name = name, Text = "", Color = color, Font = font, TextSize = text, Height = height, PadX = TAB.padX, StrokeThickness = 3, ZIndex = z, Parent = button })
		pill.Position = UDim2.new(0.5, 0, 0, -4)
	else
		pill = Kit.pill({ Name = name, Text = "", Color = color, TextSize = 12, Height = 22, ZIndex = z, Parent = button })
		pill.Position = UDim2.new(0.5, 0, 0, 1)
	end
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.Visible = false
	return pill
end

local function resizeTab(pill: Frame, buttonSize: number, extra: number?)
	if pill:GetAttribute("Look") ~= "glaze" then
		return
	end
	local text, height = tabSize(buttonSize)
	text += extra or 0
	Kit.resizeTag(pill, height + (extra or 0), text)
end

local function keyCap(button: GuiObject, z: number)
	local cap
	if button:GetAttribute("Look") == "glaze" then
		cap = Kit.tag({ Name = "Key", Text = "", Color = "navy", TextSize = 15, Height = 25, PadX = 8, Drop = false, ZIndex = z, Parent = button })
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

-- HUSS while the tank is full (Andrew, 2026-11-25: the button should all but beg you to spend it): it grows
-- and stays grown, its face turns a hotter, shinier gold, a glow breathes behind it and rays turn slowly
-- behind that; reaching full it bursts (a pop past its full size, a gold ring, the rays flashing). Every
-- `rattleEvery` seconds it rattles side to side and the word punches, and the HUD answers with SHOW OFF
-- (controller.onRattle), so the eye goes from the full tank to what spends it. A light sweep crosses it
-- every `sweepEvery`. With REDUCE EFFECTS: the colours, the size, a still glow and the FULL! tab, nothing
-- that moves. `growTouch` is the size on a touch screen, where SHOW OFF's tab stands close beside it.
local HUSS_FULL = {
	grow = 1.1, growTouch = 1.07, burst = 1.3, enterTime = 0.5, leaveTime = 0.28,
	-- A saturated gold into deep orange (2026-11-25: a pale top washed out the white HUSS!), and a white
	-- line just inside the face's edge (hotRim) that only the ready state wears.
	top = Color3.fromRGB(255, 226, 84), mid = Color3.fromRGB(255, 170, 24), bottom = Color3.fromRGB(232, 92, 6),
	gloss = 0.04, hotRim = 0.15,
	halo = 2.05, haloLow = 0.1, haloHigh = 0.45, haloPeriod = 1.05,
	rays = 2.4, raysTransparency = 0.42, raysTurn = 26,
	rattleEvery = 2.2, rattleFirst = 0.9, rattleTime = 0.44, rattleAngle = 10,
	sweepEvery = 1.35,
	tabExtra = 4, -- FULL! is a little larger than the other tabs
}
Actions.HUSS_FULL = HUSS_FULL

function Actions.huss(props)
	local size = props.Size or 144
	local glaze = (props.Look or Theme.look) == "glaze"
	local lip = glaze and G.lip.huss or 8
	-- The slot the HUD places (a list's child): the button sits in its middle, so it can grow and pop
	-- without pushing SHOW OFF.
	local holder = Kit.frame({ Name = (props.Name or "HussButton") .. "Slot", Size = UDim2.fromOffset(size, size + lip), LayoutOrder = props.LayoutOrder or 0, ZIndex = props.ZIndex or 2, Parent = props.Parent })
	local button = Kit.chunky({
		Name = props.Name or "HussButton",
		Look = props.Look,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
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
		ZIndex = props.ZIndex or 2,
		Parent = holder,
	})
	-- A circle at any size: the corners are half the button, not a number of pixels.
	Kit.setRadius(button, UDim.new(0.5, 0))
	button.Face.Shine:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
	local orange = Theme.palette.orange
	local restTint = ColorSequence.new({
		ColorSequenceKeypoint.new(0, G.hussTop),
		ColorSequenceKeypoint.new(0.56, orange[2]),
		ColorSequenceKeypoint.new(1, orange[3]),
	})
	local hotTint = ColorSequence.new({
		ColorSequenceKeypoint.new(0, HUSS_FULL.top),
		ColorSequenceKeypoint.new(0.5, HUSS_FULL.mid),
		ColorSequenceKeypoint.new(1, HUSS_FULL.bottom),
	})
	local shineGradient
	if glaze then
		button.Face.Tint.Color = restTint
		local shine = button.Face.Shine
		shine.Position = UDim2.new(HUSS_GLAZE.glossInset, 0, HUSS_GLAZE.glossTop, 0)
		shine.Size = UDim2.new(1 - 2 * HUSS_GLAZE.glossInset, 0, HUSS_GLAZE.glossHeight, 0)
		shineGradient = shine:FindFirstChildOfClass("UIGradient")
		button.Shadow.Position = UDim2.fromOffset(G.shadow.inset, lip + G.shadow.drop + 2)
		button.Label.Rotation = HUSS_GLAZE.tilt
	end
	local z = props.ZIndex or 2
	local sweepGradient = addSweep(button.Face, z + 3)
	local ring = ringPool(button, true, lip, glaze and G.outlineHeavy or 5)
	local fullTab = tab(button, "Status", "gold", z + 6, size, Theme.fontDisplay)
	resizeTab(fullTab, size, HUSS_FULL.tabExtra)
	local key = keyCap(button, z + 6)
	local labelScale = Kit.scaleOf(button.Label)
	local scale = Kit.scaleOf(button)
	-- Behind the button in its slot: the glow and the rays of the full state (hidden until then); on its
	-- face, the ready state's white line just inside the edge.
	local halo, rays, hotRim
	if glaze then
		hotRim = Kit.frame({ Name = "HotRim", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -8), ZIndex = z + 3, Parent = button.Face })
		Kit.round(hotRim)
		Kit.stroke(hotRim, WHITE, 4, 1).Name = "Line"
		halo = Kit.icon("fx_glow", { Name = "FullGlow", Size = 10, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -lip / 2), Color = HUSS_FULL.mid, ZIndex = z - 1, Parent = holder })
		halo.Size = UDim2.fromScale(HUSS_FULL.halo, HUSS_FULL.halo * size / (size + lip))
		halo.ImageTransparency = 1
		rays = Kit.icon("fx_rays", { Name = "FullRays", Size = 10, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -lip / 2), Color = HUSS_FULL.top, ZIndex = z - 1, Parent = holder })
		rays.Size = UDim2.fromScale(HUSS_FULL.rays, HUSS_FULL.rays * size / (size + lip))
		rays.ImageTransparency = 1
	end
	local controller = { button = button, holder = holder, pressing = false, isFull = false }
	local lastTap = os.clock()
	local lastSweep = 0
	local fullSince = 0
	local nextRattle = 0
	local rattleConnection = nil

	local function fullGrow(): number
		local touch = game:GetService("UserInputService").TouchEnabled and not game:GetService("UserInputService").MouseEnabled
		return controller.touch == true and HUSS_FULL.growTouch or (touch and HUSS_FULL.growTouch or HUSS_FULL.grow)
	end

	function controller.resize(newSize: number)
		size = newSize
		holder.Size = UDim2.fromOffset(size, size + lip)
		button.Size = UDim2.fromOffset(size, size + lip)
		button.Label.TextSize = math.floor(size * (glaze and HUSS_GLAZE.text or 0.3))
		button.Label.Size = UDim2.new(1, -14, 1, -lip - 6)
		resizeTab(fullTab, size, HUSS_FULL.tabExtra)
		if halo then
			halo.Size = UDim2.fromScale(HUSS_FULL.halo, HUSS_FULL.halo * size / (size + lip))
			rays.Size = UDim2.fromScale(HUSS_FULL.rays, HUSS_FULL.rays * size / (size + lip))
		end
		if controller.isFull then
			Kit.setBaseScale(button, fullGrow())
		end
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

	-- beat: 1, 2, 3 (the third HUSS of a streak is the big one). While charging, every HUSS sends a
	-- ring off the button's edge and the word punches; the third a gold ring with a white one after it.
	function controller.tapped(beat: number)
		lastTap = os.clock()
		if stillness(glaze) then
			-- Reduced motion (Glaze): no punch, rings or light; the press itself (the face on its lip)
			-- says the HUSS was taken.
			return
		end
		local big = beat == 3
		labelScale.Scale = big and 1.32 or 1.14
		tween(labelScale, big and 0.32 or 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
		if os.clock() - lastSweep > 0.12 then
			lastSweep = os.clock()
			sweep(sweepGradient, big and 0.36 or 0.3)
		end
		if glaze then
			if big then
				ring(Theme.palette.gold[1], 1.7, 12, 0.5)
				task.delay(0.07, function()
					ring(Color3.fromRGB(255, 248, 222), 1.42, 5, 0.4)
				end)
				if not controller.pressing then
					Kit.pop(button, 0.07, 0.24)
				end
			else
				ring(Color3.fromRGB(255, 248, 222), 1.36, 7, 0.36)
			end
			return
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

	-- The rattle: side to side, a little less each time, and the word punching.
	local function rattle(angle: number, duration: number)
		if rattleConnection then
			rattleConnection:Disconnect()
		end
		local t = 0
		rattleConnection = RunService.RenderStepped:Connect(function(dt)
			t += dt
			if t > duration then
				button.Rotation = 0
				rattleConnection:Disconnect()
				rattleConnection = nil
				return
			end
			button.Rotation = math.sin(t * 46) * angle * (1 - t / duration)
		end)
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
		rattle(7, 0.3)
	end

	local glowTweens = {}
	local function stopGlow()
		for _, t in glowTweens do
			t:Cancel()
		end
		table.clear(glowTweens)
	end

	-- The ready state (Glaze): see HUSS_FULL. celebrate: it has just filled (not on joining full, nor
	-- after a cinematic).
	local function enterFull(celebrate: boolean)
		local still = stillness(glaze)
		fullSince = os.clock()
		nextRattle = fullSince + HUSS_FULL.rattleFirst
		button.Face.Tint.Color = hotTint
		if shineGradient then
			shineGradient.Transparency = NumberSequence.new(HUSS_FULL.gloss, G.gloss.transparencyBottom)
		end
		stopGlow()
		hotRim.Line.Transparency = HUSS_FULL.hotRim
		if still then
			Kit.setBaseScale(button, fullGrow())
			halo.ImageTransparency = (HUSS_FULL.haloLow + HUSS_FULL.haloHigh) / 2
			rays.ImageTransparency = 1
			return
		end
		if celebrate then
			scale.Scale = (scale:GetAttribute("Hover") or 1) * HUSS_FULL.burst
			ring(Theme.palette.gold[1], 1.95, 14, 0.6)
			task.delay(0.08, function()
				ring(WHITE, 1.6, 6, 0.45)
			end)
			rays.ImageTransparency = 0.1
			sweep(sweepGradient, 0.45)
			Kit.pop(button.Label, 0.3, 0.4)
		end
		Kit.setBaseScale(button, fullGrow(), HUSS_FULL.enterTime)
		halo.ImageTransparency = HUSS_FULL.haloHigh
		local breath = TweenService:Create(halo, TweenInfo.new(HUSS_FULL.haloPeriod / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { ImageTransparency = HUSS_FULL.haloLow })
		breath:Play()
		table.insert(glowTweens, breath)
		table.insert(glowTweens, tween(rays, celebrate and 0.6 or 0.3, { ImageTransparency = HUSS_FULL.raysTransparency }))
	end

	local function leaveFull()
		stopGlow()
		if rattleConnection then
			rattleConnection:Disconnect()
			rattleConnection = nil
		end
		button.Rotation = 0
		button.Face.Tint.Color = restTint
		hotRim.Line.Transparency = 1
		if shineGradient then
			shineGradient.Transparency = NumberSequence.new(HUSS_GLAZE.glossTransparency, G.gloss.transparencyBottom)
		end
		local time = stillness(glaze) and 0 or HUSS_FULL.leaveTime
		Kit.setBaseScale(button, 1, time > 0 and time or nil)
		if time > 0 then
			table.insert(glowTweens, tween(halo, time, { ImageTransparency = 1 }))
			table.insert(glowTweens, tween(rays, time, { ImageTransparency = 1 }))
		else
			halo.ImageTransparency = 1
			rays.ImageTransparency = 1
		end
	end

	-- isFull: the tank is full. celebrate: it has just filled.
	function controller.full(isFull: boolean, celebrate: boolean?)
		setTab(fullTab, isFull and (glaze and "FULL!" or "FULL") or nil, "gold")
		if not glaze or isFull == controller.isFull then
			return
		end
		controller.isFull = isFull
		if isFull then
			enterFull(celebrate == true)
		else
			leaveFull()
		end
	end

	function controller.setKey(text: string?)
		setTab(key, text)
	end

	-- idle: nobody has HUSSed for a while and there is room in the tank. Now and then the light
	-- crosses the button, to say it can be pressed. Nothing else moves.
	-- full (Glaze): the ready state's rhythm: the rays turn, the light crosses it often, and every
	-- rattleEvery it rattles, then the HUD's onRattle answers with SHOW OFF.
	function controller.update(dt: number, invite: boolean, full: boolean?)
		local now = os.clock()
		if full and glaze and controller.isFull then
			if stillness(glaze) then
				return
			end
			rays.Rotation = (rays.Rotation + dt * HUSS_FULL.raysTurn) % 360
			if now - lastSweep > HUSS_FULL.sweepEvery then
				lastSweep = now
				sweep(sweepGradient, 0.5)
			end
			if now >= nextRattle then
				nextRattle = now + HUSS_FULL.rattleEvery
				rattle(HUSS_FULL.rattleAngle, HUSS_FULL.rattleTime)
				Kit.pop(button.Label, 0.18, 0.32)
				Kit.pop(fullTab, 0.25, 0.35)
				if controller.onRattle then
					controller.onRattle()
				end
			end
			return
		end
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
	local ring = ringPool(button, false, lip, glaze and G.outline or 5)
	local caption = tab(button, "Status", "navy", z + 6, size)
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
			resizeTab(caption, size)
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

	-- HUSS is full and has just rattled: SHOW OFF answers (a pop, its tab punching, the light across it),
	-- so the eye goes on to what spends the energy. Nothing with REDUCE EFFECTS.
	function controller.nudge()
		if controller.state == "hidden" or stillness(glaze) then
			return
		end
		Kit.pop(button, 0.1, 0.34)
		if caption.Visible then
			Kit.pop(caption, 0.22, 0.34)
		end
		sweep(sweepGradient, 0.45)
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
