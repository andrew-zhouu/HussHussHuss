-- SKIP, in the player's own SHOW OFF cinematic: a small pill at the bottom centre, inside the lower
-- letterbox bar, with the key that does the same (a Q keycap with a keyboard, the B glyph with a gamepad,
-- nothing more on touch). What it skips is the CAMERA PRESENTATION (the scripted camera, the letterbox,
-- the screen-only treatment), never the PERFORMANCE (the move, its effects, the crowd, the sound, the
-- server's timing, the payout): ShowOffController.skip does the skipping, and nothing is sent to the
-- server.
--
-- It shows, and is armed, ARM seconds after the cinematic starts, so the press that started the
-- show-off (or a double tap) cannot skip it. One press: a click or tap ON the pill (anywhere else the
-- mouse button is HUSS), Q, or the gamepad's B (not while Roblox's menu, a text box, a window that has
-- taken the gamepad or a classic panel has it). Quiet: REST
-- opaque at rest, full on hover or a gamepad's selection.
--
-- Bottom centre, because the pointer rests on SHOW OFF (bottom right) as a cinematic starts and thumbs
-- rest in the bottom corners of a phone (the jump button, the thumbstick): `client skippill check`
-- measures it against them on every device the UI lab has. Its touch target is TOUCH points or more.

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local CinematicSkip = {}

CinematicSkip.ARM = 0.6 -- seconds after the cinematic starts
CinematicSkip.FADE = 0.2 -- seconds to fade in
CinematicSkip.REST = 0.4 -- group transparency at rest (about 60% opaque); 0 on hover or focus
CinematicSkip.TOUCH = 44 -- least touch target, points
CinematicSkip.KEY = Enum.KeyCode.Q
CinematicSkip.PAD = Enum.KeyCode.ButtonB
CinematicSkip.armed = false
CinematicSkip.lastSource = nil -- what made the last skip: "pointer", "Q", "ButtonB", "dev"
CinematicSkip.lastRefused = nil -- the last Q or B not taken while armed, and why (the dev link reports it)
CinematicSkip.mode = "keyboard" -- the key it shows: keyboard | gamepad | touch

local HEIGHT = 36 -- the pill, design pixels
local WIDTH = { keyboard = 112, gamepad = 112, touch = 84 }

local ui = nil -- { hit, group, label, key, keyText, glyph }
local onSkip = nil
local token = 0
local hovered = false

local function inputMode(): string
	local last = UserInputService:GetLastInputType()
	local gamepad = Hud.class == "console" or string.find(last.Name, "Gamepad") ~= nil
	if gamepad then
		return "gamepad"
	elseif Hud.touchLayout then
		return "touch"
	end
	return "keyboard"
end

local function opacity(duration: number?)
	if not ui or not ui.hit.Visible then
		return
	end
	local focused = hovered or GuiService.SelectedObject == ui.hit
	Kit.tween(ui.group, duration or 0.12, { GroupTransparency = focused and 0 or CinematicSkip.REST })
end

local function build()
	if ui then
		ui.hit:Destroy()
		ui = nil
	end
	local overlay = Hud.elements().overlay
	if not overlay then
		return
	end
	local glaze = Theme.look == "glaze"
	local hit = Kit.make("TextButton", {
		Name = "CinematicSkip",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Selectable = true,
		Visible = false,
		ZIndex = 6,
		Parent = overlay,
	})
	local group = Kit.make("CanvasGroup", {
		Name = "Pill",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = glaze and Theme.ink or Color3.fromRGB(16, 16, 20),
		BackgroundTransparency = glaze and 0.12 or 0.2,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		ZIndex = 6,
		Parent = hit,
	})
	Kit.round(group)
	Kit.stroke(group, Color3.new(1, 1, 1), 2, glaze and 0.55 or 0.7)
	Kit.list(group, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local label = Kit.text({
		Name = "Label",
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Font = glaze and Theme.fontDisplay or Theme.fontBodyHeavy,
		Text = "SKIP",
		TextSize = glaze and 21 or 18,
		TextColor3 = Color3.new(1, 1, 1),
		LayoutOrder = 1,
		ZIndex = 7,
		Parent = group,
	})
	-- A keycap: a light rounded square with the letter.
	local key = Kit.frame({ Name = "Key", Size = UDim2.fromOffset(24, 24), BackgroundColor3 = Color3.fromRGB(236, 238, 248), LayoutOrder = 2, ZIndex = 7, Parent = group })
	Kit.corner(key, 6)
	local keyText = Kit.text({ Name = "Letter", Size = UDim2.fromScale(1, 1), Font = glaze and Theme.fontUI or Theme.fontBodyHeavy, Text = "Q", TextSize = 16, TextColor3 = Theme.ink, ZIndex = 8, Parent = key })
	-- The gamepad's B: the platform's own glyph where Roblox has one, else a round B.
	local glyph = Kit.make("ImageLabel", { Name = "Glyph", Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, LayoutOrder = 2, ZIndex = 7, Visible = false, Parent = group })
	local okImage, image = pcall(function()
		return UserInputService:GetImageForKeyCode(CinematicSkip.PAD)
	end)
	if okImage and type(image) == "string" and image ~= "" then
		glyph.Image = image
	else
		glyph.BackgroundColor3 = Color3.fromRGB(220, 60, 70)
		glyph.BackgroundTransparency = 0
		Kit.round(glyph)
		Kit.text({ Size = UDim2.fromScale(1, 1), Font = Theme.fontBodyHeavy, Text = "B", TextSize = 16, ZIndex = 8, Parent = glyph })
	end
	ui = { hit = hit, group = group, label = label, key = key, keyText = keyText, glyph = glyph }

	hit.Activated:Connect(function()
		CinematicSkip.press("pointer")
	end)
	hit.MouseEnter:Connect(function()
		hovered = true
		opacity()
	end)
	hit.MouseLeave:Connect(function()
		hovered = false
		opacity()
	end)
	hit.SelectionGained:Connect(function()
		opacity()
	end)
	hit.SelectionLost:Connect(function()
		opacity()
	end)
end

-- Its size and place for the device and the input in use: the pill centred in the lower letterbox bar,
-- its bottom never under the safe area's (a phone's home indicator); the touch target at least TOUCH
-- points each way.
function CinematicSkip.layout()
	if not ui then
		build()
	end
	if not ui then
		return
	end
	local mode = inputMode()
	CinematicSkip.mode = mode
	ui.key.Visible = mode == "keyboard"
	ui.glyph.Visible = mode == "gamepad"
	local width = WIDTH[mode]
	ui.group.Size = UDim2.fromOffset(width, HEIGHT)
	local elements = Hud.elements()
	local info = Hud.layoutInfo()
	local k = math.max(0.01, elements.root.UIScale.Scale)
	local rootBottom = elements.root.AbsolutePosition.Y + elements.root.AbsoluteSize.Y
	local hudBottom = elements.hud.AbsolutePosition.Y + elements.hud.AbsoluteSize.Y
	local inset = math.max(0, (rootBottom - hudBottom) / k) -- design pixels
	local touch = CinematicSkip.TOUCH / math.max(0.01, info.scale) -- TOUCH points in design pixels
	local targetHeight = math.max(HEIGHT + 12, touch)
	ui.hit.Size = UDim2.fromOffset(math.max(width + 16, touch), targetHeight)
	-- Centred in the bar; raised so the touch target clears the safe area's bottom too, but never so far
	-- that the pill leaves the bar; and the pill itself always clears the safe area. (On a phone with a
	-- home indicator the pill then touches the bar's top edge and the lowest points of its touch target
	-- reach into the indicator's band.)
	local lowest = inset + HEIGHT / 2 + 1
	local wanted = math.max(Hud.LETTERBOX / 2, inset + targetHeight / 2)
	local highest = Hud.LETTERBOX - HEIGHT / 2
	local fromBottom = math.max(lowest, math.min(wanted, highest))
	ui.hit.Position = UDim2.new(0.5, 0, 1, -fromBottom)
end

-- The cinematic has started: in ARM seconds the pill fades in and a press skips (skip(source)).
-- now: show it armed at once (the UI lab's captures).
function CinematicSkip.show(skip: ((string) -> ())?, now: boolean?)
	token += 1
	local mine = token
	onSkip = skip
	CinematicSkip.armed = false
	hovered = false
	CinematicSkip.layout()
	if not ui then
		return
	end
	ui.hit.Visible = false
	ui.group.GroupTransparency = 1
	task.delay(now and 0 or CinematicSkip.ARM, function()
		if token ~= mine or not ui then
			return
		end
		CinematicSkip.layout()
		ui.hit.Visible = true
		CinematicSkip.armed = true
		opacity(CinematicSkip.FADE)
	end)
end

function CinematicSkip.hide()
	token += 1
	CinematicSkip.armed = false
	onSkip = nil
	hovered = false
	if ui then
		ui.hit.Visible = false
		ui.group.GroupTransparency = 1
		if GuiService.SelectedObject == ui.hit then
			GuiService.SelectedObject = nil
		end
	end
end

-- One press, whatever made it (the pill, Q, B, or the dev link's `client skip`). False when nothing
-- was skipped (not armed: none showing, or in its first ARM seconds).
function CinematicSkip.press(source: string): boolean
	if not CinematicSkip.armed then
		return false
	end
	local skip = onSkip
	CinematicSkip.lastSource = source
	CinematicSkip.hide()
	if skip then
		skip(source)
	end
	return true
end

-- For the UI lab: the pill's and its touch target's rectangles on the screen (viewport pixels, with
-- Roblox's top-bar inset added back as the lab's own drawing does), and whether it is showing.
function CinematicSkip.rects()
	if not ui then
		return nil
	end
	local inset = GuiService:GetGuiInset()
	return {
		pill = { position = ui.group.AbsolutePosition + inset, size = ui.group.AbsoluteSize },
		target = { position = ui.hit.AbsolutePosition + inset, size = ui.hit.AbsoluteSize },
		showing = ui.hit.Visible,
		mode = CinematicSkip.mode,
	}
end

function CinematicSkip.instance(): GuiObject?
	return ui and ui.hit or nil
end

function CinematicSkip.init()
	build()
	Theme.lookChanged:Connect(function()
		local showing = ui ~= nil and ui.hit.Visible
		build()
		if showing then
			CinematicSkip.layout()
			ui.hit.Visible = true
			opacity(0)
		end
	end)
	UserInputService.LastInputTypeChanged:Connect(function()
		if ui and ui.hit.Visible then
			CinematicSkip.layout()
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not CinematicSkip.armed then
			return
		end
		if input.KeyCode ~= CinematicSkip.KEY and input.KeyCode ~= CinematicSkip.PAD then
			return
		end
		-- One press never both closes something and skips: not while Roblox's menu is open, a text box has
		-- the keyboard, a window has taken the gamepad, or a classic panel is open (or was closed by this
		-- very press a moment ago: Panels' own B handler may run first, and a gamepad's InputObject is
		-- reused from press to press, so the time is what tells them apart).
		local Panels = require(script.Parent.Panels)
		local refused = (GuiService.MenuIsOpen and "Roblox's menu is open")
			or (UserInputService:GetFocusedTextBox() ~= nil and "a text box has focus")
			or (Hud.gamepadCaptured and "a window has the gamepad")
			or ((Panels.current ~= nil or os.clock() - (Panels.padClosedAt or -1) < 0.1) and "a classic panel was open")
			or nil
		if refused then
			CinematicSkip.lastRefused = input.KeyCode.Name .. ": " .. refused
			return
		end
		if input.KeyCode == CinematicSkip.KEY and not processed then
			CinematicSkip.press("Q")
		elseif input.KeyCode == CinematicSkip.PAD then
			-- (B may arrive marked processed by Roblox's gamepad navigation; nothing else is on screen.)
			CinematicSkip.press("ButtonB")
		end
	end)
end

return CinematicSkip
