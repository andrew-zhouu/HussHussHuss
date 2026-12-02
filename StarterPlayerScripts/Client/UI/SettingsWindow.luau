-- SETTINGS in the Glaze mode (UI Overhaul 2.0, Stage 3B; board `settings`): the three volumes as
-- sliders in the existing ten steps with their value, REDUCE EFFECTS, SHOW-OFF CINEMATICS and HUSS POP-UPS as switches, GOT A CODE? as its own
-- card with the field, REDEEM and the answer where you typed (Rewards.redeem), the credit line. Every
-- change is the existing setter (setSetting), as in the classic panel: a volume set back above zero also
-- turns its old on/off switch back on, and a sample plays at the new level.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Audio = require(script.Parent.Parent.Audio)
local State = require(script.Parent.Parent.State)
local Glaze = require(script.Parent.Glaze)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)
local Windows = require(script.Parent.Windows)

local SettingsWindow = {}

local GW = Theme.glazeWindow
local INK = Theme.ink

SettingsWindow.CINEMATICS_LINE = "Off: your camera stays yours. A new move still plays once."
local CINEMATICS_LINE = SettingsWindow.CINEMATICS_LINE
-- HUSS POP-UPS (Andrew, 2026-11-30: "Effects/popups toggle"): what the switch covers is VFX.HUSS_POPUPS.
SettingsWindow.POPUPS_LINE = "The floating words, numbers and sparks when you HUSS."

local VOLUMES = {
	{ key = "musicVolume", switch = "music", title = "MUSIC", sub = "The party, the court, the lock-in.", color = "purple", icon = "music" },
	{ key = "effectsVolume", switch = "sfx", title = "EFFECTS", sub = "Your HUSSes, the ball, the moves.", color = "blue", icon = "speaker", preview = "ball" },
	{ key = "crowdVolume", title = "CROWD", sub = "The chant, the stomps, the roar.", color = "orange", icon = "megaphone", preview = "stomp" },
}
local ANSWERS = {
	ok = { title = "CODE REDEEMED", icon = "check" },
	used = { title = "ALREADY USED", icon = "timer" },
	bad = { title = "NOT A CODE", icon = "close" },
	offline = { title = "NO CONNECTION", icon = "timer" },
}

-- The board's geometry (menus.css `.st`, `.codes`), design pixels from the window's inside.
-- (Five rows since SHOW-OFF CINEMATICS joined, six since HUSS POP-UPS, both 2026-11-30: each row a little
-- shorter and the window a little taller each time, so the wide one still fits a desktop without scrolling:
-- 624 is as tall as a window stands on the 720 canvas with its title tab and lip. top, nameY and lineY: where a
-- row's tile, name and line start.)
local function layout(compact: boolean)
	local rowGap = compact and 110 or 91
	return {
		window = Vector2.new(1084, compact and 736 or 624),
		drop = compact and 0 or -26,
		row = { x = 24, y = compact and 50 or 46, width = 600, height = compact and 100 or 84, gap = rowGap, tile = 66, top = compact and 13 or 9, nameY = compact and 12 or 8, lineY = compact and 38 or 33, name = 23, line = 12.5, value = Vector2.new(84, 38), valueText = 21 },
		slider = { x = 96, right = 110, y = compact and 66 or 56, height = 22 },
		switch = Vector2.new(120, 48),
		-- Compact (the lead, 2026-11-25): the field, REDEEM and the answer on screen together without
		-- scrolling: no key picture and no helper line there, everything moved up.
		codes = compact and { right = 24, y = 50, width = 388, height = 392, title = 34, titleY = 16, field = 62, fieldText = 28, fieldY = 64, button = 62, answer = 222, foot = 12, plain = true }
			or { right = 24, y = 50, width = 388, height = 434, key = 96, title = 36, titleY = 72, sub = 12.5, field = 62, fieldText = 28, fieldY = 146, button = 62, answer = 320, foot = 12 },
		credit = 13,
	}
end
local LAYOUTS = { wide = layout(false), compact = layout(true) }

local function level(spec): number
	local settings = State.get("settings") or {}
	if spec.switch and settings[spec.switch] == false then
		return 0
	end
	return math.clamp(tonumber(settings[spec.key]) or 1, 0, 1)
end

-- The existing setters, as the classic panel calls them.
local function setVolume(spec, value: number)
	local settings = State.get("settings") or {}
	task.spawn(function()
		if spec.switch and settings[spec.switch] == false and value > 0 then
			Windows.request("setSetting", { spec.switch, true }, function()
				return true
			end, { parallel = true })
		end
		Windows.request("setSetting", { spec.key, value }, function()
			return true
		end, { parallel = true })
		if spec.preview then
			task.delay(0.25, Audio.cue, spec.preview)
		end
	end)
end

local function build(ctx)
	local L = ctx.compact and LAYOUTS.compact or LAYOUTS.wide
	local face, z, size = ctx.face, ctx.z, ctx.size
	local sliders = {}
	local r = L.row
	for index, spec in VOLUMES do
		local plate = Glaze.plate({ Name = "Volume_" .. spec.key, Position = UDim2.fromOffset(r.x, r.y + (index - 1) * r.gap), Size = Vector2.new(r.width, r.height), ZIndex = z + 2, Parent = face })
		Glaze.tile({ Position = UDim2.fromOffset(14, r.top), Size = r.tile, Color = spec.color, Icon = spec.icon, ZIndex = z + 4, Parent = plate })
		Kit.text({ Position = UDim2.fromOffset(96, r.nameY), Size = UDim2.fromOffset(300, r.name + 2), Font = Theme.fontDisplay, Text = spec.title, TextSize = r.name, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 4, Parent = plate })
		Kit.text({ Position = UDim2.fromOffset(96, r.lineY), Size = UDim2.fromOffset(380, size(r.line) + 2), Font = Theme.fontBody, Text = spec.sub, TextSize = size(r.line), TextColor3 = GW.soft, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 4, Parent = plate })
		local sl = L.slider
		local slider = Glaze.slider({ Name = "Setting_" .. spec.key, Position = UDim2.fromOffset(sl.x, sl.y - 5), Size = Vector2.new(r.width - 8 - sl.x - sl.right, sl.height + 6), Color = spec.color, ZIndex = z + 4, Parent = plate, OnChange = function(value)
			setVolume(spec, value)
		end })
		local valueHolder, valueText = Glaze.readout({ Color = "navy", Text = "", TextSize = r.valueText, Height = r.value.Y, ZIndex = z + 4, Parent = plate })
		valueHolder.AutomaticSize = Enum.AutomaticSize.None
		valueHolder.Size = UDim2.fromOffset(r.value.X - 6, r.value.Y - 6)
		valueHolder.AnchorPoint = Vector2.new(1, 0)
		valueHolder.Position = UDim2.new(1, -14 - 3, 0, sl.y - 8 + 3)
		valueText.Parent.AutomaticSize = Enum.AutomaticSize.None
		valueText.Parent.Size = UDim2.fromScale(1, 1)
		valueText.Parent:FindFirstChildOfClass("UIListLayout").HorizontalAlignment = Enum.HorizontalAlignment.Center
		-- The classic step buttons' lab names still work: one step down or up.
		Kit.registry["Setting_" .. spec.key .. "_down"] = function()
			slider.step(-1)
		end
		Kit.registry["Setting_" .. spec.key .. "_up"] = function()
			slider.step(1)
		end
		sliders[index] = { spec = spec, slider = slider, value = valueText }
	end
	-- REDUCE EFFECTS.
	local reducePlate = Glaze.plate({ Name = "ReduceEffects", Position = UDim2.fromOffset(r.x, r.y + 3 * r.gap), Size = Vector2.new(r.width, r.height), ZIndex = z + 2, Parent = face })
	Glaze.tile({ Position = UDim2.fromOffset(14, r.top), Size = r.tile, Color = "green", Icon = "aura", ZIndex = z + 4, Parent = reducePlate })
	Kit.text({ Position = UDim2.fromOffset(96, r.nameY), Size = UDim2.fromOffset(330, r.name + 2), Font = Theme.fontDisplay, Text = "REDUCE EFFECTS", TextSize = r.name, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 4, Parent = reducePlate })
	Kit.text({ Position = UDim2.fromOffset(96, r.lineY), Size = UDim2.new(1, -96 - L.switch.X - 24, 0, ctx.compact and 40 or 16), Font = Theme.fontBody, Text = "Fewer particles, no flashes, no shake.", TextSize = size(r.line), TextColor3 = GW.soft, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = z + 4, Parent = reducePlate })
	local _, setSwitch = Glaze.switch({ Name = "Setting_reduceEffects", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, -3), Size = L.switch, ZIndex = z + 4, Parent = reducePlate, OnToggle = function()
		local on = (State.get("settings") or {}).reduceEffects == true
		Windows.request("setSetting", { "reduceEffects", not on }, function()
			return true
		end, { parallel = true })
	end })

	-- SHOW-OFF CINEMATICS: the camera presentation of your own show-off (CinematicSkip, ShowOffController).
	local cinePlate = Glaze.plate({ Name = "Cinematics", Position = UDim2.fromOffset(r.x, r.y + 4 * r.gap), Size = Vector2.new(r.width, r.height), ZIndex = z + 2, Parent = face })
	Glaze.tile({ Position = UDim2.fromOffset(14, r.top), Size = r.tile, Color = "purple", Icon = "moves", ZIndex = z + 4, Parent = cinePlate })
	Kit.text({ Position = UDim2.fromOffset(96, r.nameY), Size = UDim2.fromOffset(380, r.name + 2), Font = Theme.fontDisplay, Text = "SHOW-OFF CINEMATICS", TextSize = r.name, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 4, Parent = cinePlate })
	Kit.text({ Position = UDim2.fromOffset(96, r.lineY), Size = UDim2.new(1, -96 - L.switch.X - 24, 0, ctx.compact and 40 or 16), Font = Theme.fontBody, Text = CINEMATICS_LINE, TextSize = size(r.line), TextColor3 = GW.soft, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = z + 4, Parent = cinePlate })
	local _, setCinematics = Glaze.switch({ Name = "Setting_cinematics", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, -3), Size = L.switch, ZIndex = z + 4, Parent = cinePlate, OnToggle = function()
		local on = (State.get("settings") or {}).cinematics ~= false
		Windows.request("setSetting", { "cinematics", not on }, function()
			return true
		end, { parallel = true })
	end })

	-- HUSS POP-UPS: the floating words, numbers and sparks of a HUSS, yours and Auto HUSS's (VFX.hussPopups).
	local popPlate = Glaze.plate({ Name = "Popups", Position = UDim2.fromOffset(r.x, r.y + 5 * r.gap), Size = Vector2.new(r.width, r.height), ZIndex = z + 2, Parent = face })
	Glaze.tile({ Position = UDim2.fromOffset(14, r.top), Size = r.tile, Color = "orange", Icon = "plus", ZIndex = z + 4, Parent = popPlate })
	Kit.text({ Position = UDim2.fromOffset(96, r.nameY), Size = UDim2.fromOffset(380, r.name + 2), Font = Theme.fontDisplay, Text = "HUSS POP-UPS", TextSize = r.name, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 4, Parent = popPlate })
	Kit.text({ Position = UDim2.fromOffset(96, r.lineY), Size = UDim2.new(1, -96 - L.switch.X - 24, 0, ctx.compact and 40 or 16), Font = Theme.fontBody, Text = SettingsWindow.POPUPS_LINE, TextSize = size(r.line), TextColor3 = GW.soft, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = z + 4, Parent = popPlate })
	local _, setPopups = Glaze.switch({ Name = "Setting_popups", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, -3), Size = L.switch, ZIndex = z + 4, Parent = popPlate, OnToggle = function()
		local on = (State.get("settings") or {}).popups ~= false
		Windows.request("setSetting", { "popups", not on }, function()
			return true
		end, { parallel = true })
	end })

	-- GOT A CODE?
	local cd = L.codes
	local codeFace = Glaze.plate({ Name = "Codes", Position = UDim2.new(1, -cd.right - cd.width, 0, cd.y), Size = Vector2.new(cd.width, cd.height), ZIndex = z + 2, Parent = face })
	if not cd.plain then
		Glaze.tile({ Position = UDim2.new(0.5, -cd.key / 2 - 4, 0, -34 - 4), Size = cd.key, Radius = 26, Color = "gold", Icon = "key", ZIndex = z + 4, Parent = codeFace })
	end
	Kit.text({ Position = UDim2.fromOffset(0, cd.titleY), Size = UDim2.new(1, 0, 0, cd.title + 4), Font = Theme.fontDisplay, Text = "GOT A CODE?", TextSize = cd.title, TextColor3 = INK, ZIndex = z + 4, Parent = codeFace })
	Kit.text({ Visible = not cd.plain, Position = UDim2.fromOffset(8, 114), Size = UDim2.new(1, -16, 0, size(cd.sub or 12.5) * 2.4), Font = Theme.fontBody, Text = "Type it in exactly. Big or small letters both work.", TextSize = size(cd.sub or 12.5), TextWrapped = true, TextColor3 = GW.soft, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = z + 4, Parent = codeFace })
	local fieldY = cd.fieldY
	local box = Kit.make("TextBox", { Name = "CodeBox", Position = UDim2.fromOffset(26, fieldY), Size = UDim2.new(1, -52, 0, cd.field - 8), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Font = Theme.fontUI, PlaceholderText = "ENTER CODE", PlaceholderColor3 = Color3.fromHex("#B0A7C8"), Text = "", TextColor3 = INK, TextSize = cd.fieldText, ClearTextOnFocus = false, ZIndex = z + 4, Parent = codeFace })
	Kit.corner(box, 14)
	Kit.stroke(box, INK, 4)
	local answer, answerLabel, setAnswer = Glaze.statePlate({ Name = "Answer", Position = UDim2.fromOffset(22, cd.answer), Size = UDim2.new(1, -44, 0, ctx.compact and 84 or 70), Kind = "list", Icon = "check", IconSize = 34, Text = "", TextSize = size(12.5), Font = Theme.fontBody, ZIndex = z + 4, Parent = codeFace })
	answer.Visible = false
	answerLabel.TextWrapped = true
	answerLabel.AutomaticSize = Enum.AutomaticSize.None
	answerLabel.Size = UDim2.new(0, cd.width - 120, 1, -8)
	answerLabel.TextXAlignment = Enum.TextXAlignment.Left
	local function show(kind: string, line: string?)
		if not answer.Parent then
			return
		end
		local colours = GW.answers[kind]
		answer.Visible = true
		setAnswer("list", nil, ANSWERS[kind].icon)
		answer:FindFirstChildOfClass("UIGradient").Color = ColorSequence.new(colours[1], colours[2])
		answerLabel.TextColor3 = colours[3]
		answerLabel.Text = string.format('<font face="LuckiestGuy" size="%d">%s</font>\n%s', size(17), ANSWERS[kind].title, line or "")
		if kind == "ok" then
			box.Text = ""
		end
	end
	Kit.chunky({ Name = "RedeemCode", Position = UDim2.fromOffset(46 + 4, fieldY + cd.field + 20 + 4), Size = UDim2.new(1, -92 - 8, 0, cd.button - 8 + 9), Color = "green", Font = Theme.fontDisplay, Icon = "check", IconSize = 58, Text = "REDEEM", TextSize = 32, Radius = 16, Lip = 9, ZIndex = z + 4, Parent = codeFace }, function()
		task.spawn(require(script.Parent.Rewards).redeem, box.Text, show)
	end)
	Kit.text({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -12), Size = UDim2.new(1, -16, 0, (size(cd.foot) + 2) * (ctx.compact and 2 or 1)), Font = Theme.fontBody, Text = "Codes are posted with game updates by " .. Config.STUDIO_NAME .. ".", TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Bottom, TextSize = size(cd.foot), TextColor3 = GW.soft, ZIndex = z + 4, Parent = codeFace })
	-- The credit line.
	Kit.label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(1, 0, 0, size(L.credit) + 2), Font = Theme.fontBody, Text = Config.GAME_NAME .. "  ·  by " .. Config.STUDIO_NAME, TextSize = size(L.credit), TextColor3 = Color3.fromHex("#DCE8FF"), Stroke = 1.5, ZIndex = z + 2, Parent = face })

	if SettingsWindow.addFooter then SettingsWindow.addFooter(face, z, L) end -- HOW TO PLAY (the tutorial's HowToPlay)
	local content = { sliders = sliders }
	function content.refresh()
		for _, entry in sliders do
			local value = level(entry.spec)
			if math.abs(entry.slider.value - value) > 0.001 then
				entry.slider.set(value)
			end
			-- What the slider shows (it keeps its own value while a drag or a sent value is on its way).
			local shown = entry.slider.value
			entry.value.Text = shown <= 0 and "OFF" or string.format("%d%%", math.floor(shown * 100 + 0.5))
		end
		setSwitch((State.get("settings") or {}).reduceEffects == true)
		setCinematics((State.get("settings") or {}).cinematics ~= false)
		setPopups((State.get("settings") or {}).popups ~= false)
	end
	-- A gamepad's left and right step the selected slider.
	function content.nudge(direction: number): boolean
		local selected = game:GetService("GuiService").SelectedObject
		for _, entry in sliders do
			if selected == entry.slider.holder then
				entry.slider.step(direction)
				return true
			end
		end
		return false
	end
	function content.info(): string
		local parts = {}
		for _, entry in sliders do
			table.insert(parts, entry.spec.key .. " " .. entry.value.Text)
		end
		return table.concat(parts, ", ")
	end
	return content
end

SettingsWindow.view = { name = "SettingsWindow", title = "SETTINGS", icon = "gear", color = "orange", layouts = LAYOUTS, build = build }

return SettingsWindow
