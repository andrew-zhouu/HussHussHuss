-- SKIP TUTORIAL (build spec section 5): a pill with a small gear beside it that opens SETTINGS (volume and REDUCE
-- EFFECTS before the menu has arrived). It stands where the menu buttons will later stand (the menu's own place,
-- read from the HUD), away from HUSS, SHOW OFF, the screen's centre and the thumbstick. Its look and touch target
-- follow the cinematic's SKIP pill (CinematicSkip). Shown from joining until the menu arrives; hidden during a
-- cinematic and while a window is open (Onboarding decides: `wanted`).
-- One press, no confirmation: a click or tap on the pill, or on a gamepad B held HOLD seconds (B is free in play
-- outside windows and cinematics). A tap anywhere else still HUSSes.

local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local TutorialSkip = {}

TutorialSkip.HOLD = 0.6 -- seconds of B on a gamepad
TutorialSkip.TOUCH = 44 -- least touch target, points
TutorialSkip.REST = 0.08 -- group transparency at rest: clearly readable
TutorialSkip.PAD = Enum.KeyCode.ButtonB

local HEIGHT = 40
local ui = nil
local hooks = { wanted = function()
	return false
end, onSkip = nil }
local holdStart = nil
local lastResult = nil

local function inputMode(): string
	local last = UserInputService:GetLastInputType()
	if Hud.class == "console" or string.find(last.Name, "Gamepad") ~= nil then
		return "gamepad"
	elseif Hud.touchLayout then
		return "touch"
	end
	return "keyboard"
end

local function build()
	if ui then
		ui.holder:Destroy()
		ui = nil
	end
	local root = Hud.elements().root
	if not root then
		return
	end
	local glaze = Theme.look == "glaze"
	local holder = Kit.frame({ Name = "TutorialSkip", Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, Visible = false, ZIndex = 9, Parent = root })
	Kit.list(holder, Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)

	-- The gear: a round button that opens SETTINGS.
	local gear = Kit.make("TextButton", { Name = "TutorialGear", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Selectable = true, LayoutOrder = 1, ZIndex = 9, Parent = holder })
	local gearFace = Kit.make("CanvasGroup", { Name = "Face", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(HEIGHT, HEIGHT), BackgroundColor3 = glaze and Theme.ink or Color3.fromRGB(16, 16, 20), BackgroundTransparency = 0.12, GroupTransparency = TutorialSkip.REST, ZIndex = 9, Parent = gear })
	Kit.round(gearFace)
	Kit.stroke(gearFace, Color3.new(1, 1, 1), 2, 0.55)
	Kit.icon("gear", { Name = "Icon", Size = HEIGHT - 6, Look = glaze and "glaze" or nil, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 10, Parent = gearFace })

	-- The pill.
	local hit = Kit.make("TextButton", { Name = "TutorialSkipPill", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Selectable = true, LayoutOrder = 2, ZIndex = 9, Parent = holder })
	local group = Kit.make("CanvasGroup", { Name = "Pill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(200, HEIGHT), BackgroundColor3 = glaze and Theme.ink or Color3.fromRGB(16, 16, 20), BackgroundTransparency = glaze and 0.12 or 0.2, GroupTransparency = TutorialSkip.REST, ZIndex = 9, Parent = hit })
	Kit.round(group)
	Kit.stroke(group, Color3.new(1, 1, 1), 2, glaze and 0.55 or 0.7)
	-- The hold's progress (gamepad): a light band filling the pill from the left.
	local fill = Kit.frame({ Name = "Hold", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.75, ZIndex = 9, Parent = group })
	local row = Kit.frame({ Name = "Row", Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = group })
	Kit.list(row, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local label = Kit.text({ Name = "Label", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = glaze and Theme.fontDisplay or Theme.fontBodyHeavy, Text = "SKIP TUTORIAL", TextSize = glaze and 21 or 18, TextColor3 = Color3.new(1, 1, 1), LayoutOrder = 1, ZIndex = 11, Parent = row })
	local glyph = Kit.make("ImageLabel", { Name = "Glyph", Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, LayoutOrder = 2, ZIndex = 11, Visible = false, Parent = row })
	local okImage, image = pcall(function()
		return UserInputService:GetImageForKeyCode(TutorialSkip.PAD)
	end)
	if okImage and type(image) == "string" and image ~= "" then
		glyph.Image = image
	else
		glyph.BackgroundColor3 = Color3.fromRGB(220, 60, 70)
		glyph.BackgroundTransparency = 0
		Kit.round(glyph)
		Kit.text({ Size = UDim2.fromScale(1, 1), Font = Theme.fontBodyHeavy, Text = "B", TextSize = 16, ZIndex = 12, Parent = glyph })
	end
	ui = { holder = holder, gear = gear, gearFace = gearFace, hit = hit, group = group, fill = fill, label = label, glyph = glyph, look = Theme.look }

	hit.Activated:Connect(function()
		TutorialSkip.press("pointer")
	end)
	gear.Activated:Connect(function()
		Kit.clickSound()
		require(script.Parent.Panels).open("more", "settings")
	end)
	Kit.registry.TutorialSkip = function()
		TutorialSkip.press("pointer")
	end
	Kit.registry.TutorialGear = function()
		require(script.Parent.Panels).open("more", "settings")
	end
end

-- Size and place: the touch targets at least TOUCH points; the pair at the menu's own place (the nav group,
-- whose hidden buttons keep their cells), else under Roblox's top bar on the left.
local function layout()
	local info = Hud.layoutInfo()
	local scale = math.max(0.01, info.scale)
	local touch = Hud.touchLayout and TutorialSkip.TOUCH / scale or 0 -- (a touch target only where there is touch)
	local mode = inputMode()
	ui.glyph.Visible = mode == "gamepad"
	local width = math.ceil(ui.label.TextBounds.X) + 32 + (mode == "gamepad" and 34 or 0)
	ui.group.Size = UDim2.fromOffset(width, HEIGHT)
	ui.hit.Size = UDim2.fromOffset(math.max(width + 8, touch), math.max(HEIGHT + 8, touch))
	ui.gear.Size = UDim2.fromOffset(math.max(HEIGHT + 8, touch), math.max(HEIGHT + 8, touch))
	local elements = Hud.elements()
	local root = elements.root
	local k = root.UIScale.Scale
	local nav = Hud.slot("nav")
	local x, y
	if nav and nav.AbsoluteSize.X > 4 and nav.Parent and nav.Parent.Name ~= "Unplaced" then
		local p = (nav.AbsolutePosition - root.AbsolutePosition) / k
		x, y = p.X, p.Y
	else
		local hud = (elements.hud.AbsolutePosition - root.AbsolutePosition) / k
		x, y = hud.X + 16, hud.Y + 80
	end
	ui.holder.Position = UDim2.fromOffset(x, y)
end

function TutorialSkip.press(source: string): string
	if not hooks.onSkip then
		return "no tutorial"
	end
	lastResult = hooks.onSkip(source)
	return lastResult
end

function TutorialSkip.hide()
	if ui then
		ui.holder.Visible = false
	end
	holdStart = nil
end

function TutorialSkip.reset()
	holdStart = nil
	lastResult = nil
end

-- The pill's and the gear's rectangles (design pixels) while they show: the guide keeps clear of them.
function TutorialSkip.rects(): { { number } }
	if not ui or not ui.holder.Visible then
		return {}
	end
	local root = Hud.elements().root
	local k = root.UIScale.Scale
	local p = (ui.holder.AbsolutePosition - root.AbsolutePosition) / k
	local s = ui.holder.AbsoluteSize / k
	return { { p.X - 4, p.Y - 4, s.X + 8, s.Y + 8 } }
end

function TutorialSkip.describe(): string
	if not ui or not ui.holder.Visible then
		return "hidden" .. (lastResult and (" (last: " .. lastResult .. ")") or "")
	end
	local root = Hud.elements().root
	local info = Hud.layoutInfo()
	return string.format("shown at %d,%d %dx%d px, target %.0fx%.0f pt%s", ui.holder.AbsolutePosition.X - root.AbsolutePosition.X, ui.holder.AbsolutePosition.Y - root.AbsolutePosition.Y, ui.holder.AbsoluteSize.X, ui.holder.AbsoluteSize.Y,
		ui.hit.Size.X.Offset * info.scale, ui.hit.Size.Y.Offset * info.scale, holdStart and " (holding B)" or "")
end

function TutorialSkip.init(options)
	hooks = options
	RunService.RenderStepped:Connect(function()
		local want, withPill = hooks.wanted()
		if not want then
			if ui and ui.holder.Visible then
				TutorialSkip.hide()
			end
			return
		end
		if not ui or ui.look ~= Theme.look or not ui.holder.Parent then
			build()
		end
		if not ui then
			return
		end
		ui.hit.Visible = withPill ~= false
		if withPill == false then
			holdStart = nil
		end
		layout()
		if not ui.holder.Visible then
			ui.holder.Visible = true
			Kit.pop(ui.holder, 0.15, 0.3)
		end
		-- The gamepad's hold.
		if holdStart then
			local k = math.clamp((os.clock() - holdStart) / TutorialSkip.HOLD, 0, 1)
			ui.fill.Size = UDim2.fromScale(k, 1)
			if k >= 1 then
				holdStart = nil
				ui.fill.Size = UDim2.fromScale(0, 1)
				TutorialSkip.press("ButtonB")
			end
		elseif ui.fill.Size.X.Scale ~= 0 then
			ui.fill.Size = UDim2.fromScale(0, 1)
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode ~= TutorialSkip.PAD or not ui or not ui.holder.Visible or not ui.hit.Visible then
			return
		end
		if GuiService.MenuIsOpen or Hud.gamepadCaptured then
			return
		end
		holdStart = os.clock()
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == TutorialSkip.PAD then
			holdStart = nil
		end
	end)
end

return TutorialSkip
