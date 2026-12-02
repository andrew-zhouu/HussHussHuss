-- LOCK IN in the Foil mode with red and gold (UI Overhaul 2.0, Stage 3A): what LOCK IN opens under the
-- `glaze` look (Panels.registerWindow; under `classic` the panel is unchanged). A ceremony: the ladder
-- of forms, NOW and NEXT on two pedestals at one shared zoom, the multiplier as the hero, what a LOCK IN
-- resets and what it keeps in the game's own words, the requirement bar and the button (tokens.json
-- `lockin`).
--
-- The rules are the game's (Config's REBIRTH settings and Transformations, Formulas, ShopService): the
-- requirement, the multiplier, the forms and body scales. The button asks twice, through the confirmation
-- both looks share (LockInConfirm): the first press turns it into TAP AGAIN!, lights up what resets and
-- turns the run's bar red with what a second press does; its own bar fills in gold through the arming
-- moment (Motion.lockInArming: a press while it fills is the rest of a double tap and does nothing),
-- flashes, and runs down through the confirmation window, after which everything goes back. Only the
-- second press sends the existing action (Windows.request, one at a time): the button says LOCKING IN!
-- until the server answers, and on success the window closes as before. Opening the window always
-- starts at the first step.
--
-- On a phone (the compact layout) the type is larger (2026-11-25: the chips came out near 8.5 points), the
-- two panels hold their chips two to a row, and the line under the headline and the captions under the
-- pedestals are left out to make the room.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local State = require(script.Parent.Parent.State)
local Foil = require(script.Parent.Foil)
local Windows = require(script.Parent.Windows)
local Kit = require(script.Parent.Kit)
local LockInConfirm = require(script.Parent.LockInConfirm)
local Motion = require(script.Parent.Motion)
local Panels = require(script.Parent.Panels)
local Theme = require(script.Parent.Theme)

local LockInWindow = {}

local F = Theme.foil
local LI = F.lockin
local FORMS = Config.Transformations
local LAST = FORMS[#FORMS]

-- Each form's head-and-shoulders window in its picture (the boards' `crop`: top, size, in the picture's
-- 512-unit frame, centred on its middle line).
local CROPS = { { 172, 230 }, { 162, 230 }, { 150, 236 }, { 140, 244 }, { 124, 254 }, { 86, 272 }, { 38, 300 } }

-- The copy (the line is the classic panel's wording, Panels.luau `builders.lockin`).
local SUB = 'Start your training arc over and come back <font color="#%s">permanently stronger</font>.'
-- What a LOCK IN resets and keeps, as ShopService's `rebirth` does it (checked 2026-11-25): HUSS Power is
-- the spendable and this run's (the all-time total, which sets your title, stays); every upgrade goes
-- back to 0, Lock-In Focus named on its own because it sounds as if it would stay (Andrew asked for it and
-- HUSS Energy to be said), the rest as OTHER UPGRADES so it reads as one of them; the basketball and the
-- moves go back to the first ones; the training meter (session.focus) empties. The training zones you have
-- earned stay earned: ZONES UNLOCKED beside TRAINING METER says which goes (Andrew, 2026-11-25). Game
-- passes, running boosts, the daily streak, drills, gifts and codes are never touched.
local RESETS = {
	{ "power", "HUSS POWER" }, { "energy", "HUSS ENERGY" }, { "ball", "BALLS & MOVES" },
	{ "focus", "LOCK-IN FOCUS" }, { "upgrades", "OTHER UPGRADES" }, { "hoop", "TRAINING METER" },
}
local KEEPS = {
	{ "trophy", "TITLE" }, { "venues", "VENUES" }, { "whistle", "ZONES UNLOCKED" },
	{ "star", "STATS" }, { "shopbag", "GAME PASSES" }, { "timer", "BOOSTS" },
}
-- The run's bar while the confirmation is open.
local CONFIRM_LINE = "TAP AGAIN TO LOCK IN: YOUR RUN STARTS OVER"

-- The two layouts (foilmenus.css `.li.dk` and `.li.ph`): design pixels from the window's inside.
local LAYOUTS = {
	wide = {
		window = Vector2.new(1148, 618),
		drop = 14,
		ladder = { x = 352, y = 18, count = 60, gap = 14, width = 84, height = 84, rung = 8, rungWidth = 16, rungY = 22, coin = 52, coinNext = 58, badge = 22, badgeText = 14, badgeX = 21, nameGap = 7, nameText = 12, nextRing = 6, nextNameWiden = 6, names = "all", tagText = 12, countText = 22, countSmall = 14, countCaption = 11 },
		now = { x = 92, y = 128, size = Vector2.new(212, 220), picture = 188, pictureTop = 16, baseBottom = 12, baseHeight = 30, tabText = 17, nameText = 22, captionText = 13 },
		next = { x = 844, y = 128, size = Vector2.new(212, 220), picture = 188, pictureTop = 16, baseBottom = 12, baseHeight = 30, tabText = 17, nameText = 22, captionText = 13 },
		centre = { x = 312, y = 128, width = 520, headline = 30, sub = 15, subY = 38, now = 72, next = 138, multY = 155, chevron = 44, gap = 18, caption = 13, captionY = 236 },
		-- Six chips a panel, three to a row (2026-11-25: the window grew 34 for the second row).
		panels = { y = 420, height = 108, give = { x = 24, width = 520 }, keep = { x = 580, width = 520 }, spec = { title = 18, chip = 30, text = 13, icon = 24, gap = 4, pad = 12, cols = 3, colGap = 8, rowGap = 6 } },
		requirement = { x = 44, y = 546, size = Vector2.new(610, 48), text = 19 },
		cta = { x = 700, y = 536, size = Vector2.new(400, 66), lip = 11, radius = 24, price = 42, waitPrice = 30, small = 15, icon = 62, more = 13, info = 30, lockInfo = 30, infoIcon = 34, label = 42, plateSub = 13 },
		floor = { y = 320, size = Vector2.new(900, 220) },
	},
	-- The phone (2026-11-25, Andrew: the chips came out near 8.5 points on a phone): nothing under 17 that
	-- carries meaning, the chips 21, two to a row in panels twice as tall; the line under the headline
	-- (sub = 0) and the captions under the pedestals (captionText = 0) are left out for the room, and
	-- the pedestals are a little shorter. The window keeps its height, so it fits a phone as before.
	compact = {
		window = Vector2.new(1109, 576),
		drop = 2,
		ladder = { x = 318, y = 10, count = 64, gap = 10, width = 88, height = 92, rung = 4, rungWidth = 12, rungY = 23, coin = 52, coinNext = 58, badge = 26, badgeText = 18, badgeX = 22, nameGap = 5, nameText = 18, nextRing = 6, nextNameWiden = 20, names = "next", tagText = 18, countText = 28, countSmall = 19, countCaption = 17 },
		now = { x = 34, y = 126, size = Vector2.new(190, 164), picture = 138, pictureTop = 12, baseBottom = 10, baseHeight = 24, tabText = 20, nameText = 24, captionText = 0 },
		next = { x = 885, y = 126, size = Vector2.new(190, 164), picture = 138, pictureTop = 12, baseBottom = 10, baseHeight = 24, tabText = 20, nameText = 24, captionText = 0 },
		centre = { x = 244, y = 112, width = 620, headline = 34, sub = 0, subY = 40, now = 64, next = 110, multY = 98, chevron = 40, gap = 14, caption = 18, captionY = 166 },
		-- Six chips a panel, two to a row.
		panels = { y = 318, height = 180, give = { x = 14, width = 532 }, keep = { x = 558, width = 532 }, spec = { title = 22, chip = 36, text = 21, icon = 30, gap = 6, pad = 12, cols = 2, colGap = 10, rowGap = 6 } },
		requirement = { x = 40, y = 512, size = Vector2.new(620, 54), text = 22 },
		cta = { x = 684, y = 504, size = Vector2.new(400, 64), lip = 11, radius = 24, price = 38, waitPrice = 30, small = 19, icon = 56, more = 19, info = 30, lockInfo = 30, infoIcon = 34, label = 40, plateSub = 19 },
		floor = { y = 300, size = Vector2.new(860, 210) },
		glyph = 15,
	},
}
LockInWindow.LAYOUTS = LAYOUTS

-- ---- state ---------------------------------------------------------------------------------------------
local ui = nil
-- Where the two presses are is LockInConfirm's (shared with the classic panel).
local message = nil -- the server's refusal, shown under the headline for a moment
local connections = {}
local idleTweens = {}
local unbind = nil
local parentFrame = nil
local lastRender = nil

LockInWindow.isOpen = false

local function level(): number
	return State.get("rebirths") or 0
end

local function formIndex(rebirths: number): number
	local best = 1
	for index, form in FORMS do
		if rebirths >= form.level then
			best = index
		end
	end
	return best
end

local function stopIdle()
	if ui then
		ui.action.sweepEvery(nil)
	end
	for _, tween in idleTweens do
		tween:Cancel()
	end
	table.clear(idleTweens)
end

-- ---- building ------------------------------------------------------------------------------------------

local render
local press

local function build(parent: GuiObject)
	local place = Windows.place(LAYOUTS)
	local layout = place.layout
	local z = 31
	local win, fitFrame, inside = Windows.shell(parent, place, {
		Name = "LockInWindow",
		Title = "LOCK IN",
		Icon = "lockin",
		TitleColor = "red",
		OnClose = function()
			Panels.close()
		end,
	})
	win.spotlight.ImageColor3 = LI.coneNext
	local face = win.face
	local built = { win = win, fit = fitFrame, fitting = place, layout = layout, inside = inside, medals = {}, rungs = {} }
	-- The red floor light under the ceremony.
	local fl = layout.floor
	Foil.glow(win.bg, LI.floor, UDim2.fromOffset(fl.size.X / 0.66, fl.size.Y / 0.66), UDim2.fromOffset(inside.X / 2, fl.y), 0.68, z + 1, "RedFloor")

	-- The ladder: the count, then one medallion per form with a rung between.
	local ld = layout.ladder
	local count = Kit.frame({ Name = "FormsCount", Position = UDim2.fromOffset(ld.x, ld.y), Size = UDim2.fromOffset(ld.count, ld.height), ZIndex = z + 6, Parent = face })
	local pill = Kit.tag({ Name = "Count", Text = "", Color = "gold", Font = Theme.fontDisplay, TextSize = ld.countText, Height = ld.countText + 10, PadX = 11, StrokeThickness = 3, ZIndex = z + 6, Parent = count })
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = UDim2.new(0.5, 0, 0, 2)
	pill.Label.RichText = true
	built.countPill = pill
	Kit.text({ Name = "Caption", Position = UDim2.fromOffset(-10, ld.countText + 16), Size = UDim2.new(1, 20, 0, ld.countCaption + 2), Font = Theme.fontBodyHeavy, Text = "FORMS", TextSize = ld.countCaption, TextColor3 = F.label, ZIndex = z + 6, Parent = count })
	local x = ld.x + ld.count + ld.gap
	for index, form in FORMS do
		if index > 1 then
			local rung = Kit.frame({ Name = "Rung", Position = UDim2.fromOffset(x - ld.rung / 2 - ld.rungWidth / 2, ld.y + ld.rungY), Size = UDim2.fromOffset(ld.rungWidth, 6), BackgroundColor3 = LI.rung, ZIndex = z + 5, Parent = face })
			Kit.make("UICorner", { CornerRadius = UDim.new(0, 3), Parent = rung })
			Kit.stroke(rung, Theme.ink, 2)
			built.rungs[index] = rung
		end
		local medal = Foil.medallion({ Spec = ld, Index = index, Level = form.level, Name = form.name, Crop = CROPS[index], ZIndex = z + 6, Parent = face })
		medal.holder.Position = UDim2.fromOffset(x, ld.y)
		built.medals[index] = medal
		x += ld.width + ld.rung
	end

	-- NOW and NEXT.
	built.now = Foil.pedestal({ Spec = layout.now, Position = UDim2.fromOffset(layout.now.x, layout.now.y), ZIndex = z + 4, Parent = face })
	built.next = Foil.pedestal({ Spec = layout.next, Next = true, Position = UDim2.fromOffset(layout.next.x, layout.next.y), ZIndex = z + 4, Parent = face })

	-- The centre: the headline, the line, the multiplier now to next, its caption.
	local c = layout.centre
	local centre = Kit.frame({ Name = "Centre", Position = UDim2.fromOffset(c.x, c.y), Size = UDim2.fromOffset(c.width, c.captionY + c.caption + 12), ZIndex = z + 6, Parent = face })
	built.headline = Kit.label({ Name = "Headline", Size = UDim2.new(1, 0, 0, c.headline + 4), Font = Theme.fontDisplay, Text = "", TextSize = c.headline, Stroke = 3, ZIndex = z + 7, Parent = centre })
	built.sub = Kit.text({ Name = "Sub", Position = UDim2.fromOffset(0, c.subY), Size = UDim2.new(1, 0, 0, math.max(c.sub, 17) + 6), Font = Theme.fontUI, Text = "", TextSize = math.max(c.sub, 17), TextColor3 = F.compare, RichText = true, TextWrapped = true, ZIndex = z + 7, Parent = centre })
	-- The compact layout leaves the line out (sub = 0), except to show a refusal.
	built.subShown = c.sub > 0
	local row = Kit.frame({ Name = "Multiplier", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, c.multY), Size = UDim2.new(0, 0, 0, c.next + 10), AutomaticSize = Enum.AutomaticSize.X, ZIndex = z + 7, Parent = centre })
	Kit.list(row, Enum.FillDirection.Horizontal, c.gap, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	built.multNow = Kit.label({ Name = "Now", Size = UDim2.new(0, 0, 0, c.now + 6), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontDisplay, Text = "", TextSize = c.now, TextColor3 = LI.multNow, Stroke = 4, LayoutOrder = 1, ZIndex = z + 8, Parent = row })
	local chevrons = Kit.frame({ Name = "Chevrons", Size = UDim2.fromOffset(c.chevron * 1.6, c.chevron), LayoutOrder = 2, ZIndex = z + 8, Parent = row })
	for i, transparency in { 0.55, 0.3, 0 } do
		local arrow = Kit.icon("arrow", { Size = c.chevron, Position = UDim2.fromOffset((i - 1) * c.chevron * 0.3, 0), Color = Theme.glazePalette.gold[2], ZIndex = z + 8 + i, Parent = chevrons })
		arrow.ImageTransparency = transparency
	end
	local nextHolder = Kit.frame({ Name = "NextHolder", Size = UDim2.new(0, 0, 0, c.next + 6), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 3, ZIndex = z + 8, Parent = row })
	Foil.glow(nextHolder, Theme.glazePalette.gold[2], UDim2.new(1.6, 0, 1.3, 0), UDim2.fromScale(0.5, 0.5), 0.55, z + 7, "Glow")
	built.multNext = Kit.label({ Name = "Next", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontDisplay, Text = "", TextSize = c.next, Stroke = 6, ZIndex = z + 9, Parent = nextHolder })
	local gold = Theme.glazePalette.gold
	local goldText = Instance.new("UIGradient")
	goldText.Rotation = 90
	goldText.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, gold[1]), ColorSequenceKeypoint.new(0.45, F.multiplier), ColorSequenceKeypoint.new(1, gold[3]) })
	goldText.Parent = built.multNext
	local cap = Kit.frame({ Name = "Caption", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, c.captionY), Size = UDim2.fromOffset(0, c.caption + 12), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = F.plate, ZIndex = z + 7, Parent = centre })
	Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = cap })
	Kit.stroke(cap, Theme.ink, 3)
	local capText = Kit.text({ Name = "Text", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontBodyHeavy, Text = "HUSS MULTIPLIER  ·  FOR GOOD", TextSize = c.caption, TextColor3 = gold[2], ZIndex = z + 8, Parent = cap })
	Kit.padding(capText, 16, 0, 16, 0)

	-- What goes and what stays.
	local pn = layout.panels
	built.resets = Foil.chipPanel({ Kind = "give", Title = "RESETS", Icon = "close", Items = RESETS, Position = UDim2.fromOffset(pn.give.x, pn.y), Size = Vector2.new(pn.give.width, pn.height), Spec = pn.spec, ZIndex = z + 5, Parent = face })
	Foil.chipPanel({ Kind = "keep", Title = "KEEPS", Icon = "check", Items = KEEPS, Position = UDim2.fromOffset(pn.keep.x, pn.y), Size = Vector2.new(pn.keep.width, pn.height), Spec = pn.spec, ZIndex = z + 5, Parent = face })

	-- The requirement and the button.
	local rq = layout.requirement
	built.requirement = Foil.requirement({ Position = UDim2.fromOffset(rq.x, rq.y), Size = rq.size, TextSize = rq.text, ZIndex = z + 6, Parent = face })
	local ct = layout.cta
	built.action = Windows.action(face, ct, Vector2.new(ct.x, ct.y), z + 10, "LockInButton", function()
		press()
	end, layout.glyph)
	built.closeGlyph = Foil.glyph(win.close, "B", UDim2.new(0, 2, 0, 2), z + 30, layout.glyph)
	return built
end

-- ---- what everything says ------------------------------------------------------------------------------

function render()
	if not ui then
		return
	end
	local r = level()
	local run = State.get("runPower") or 0
	local requirement = Formulas.rebirthRequirement(r)
	local ready = run >= requirement
	local stage = LockInConfirm.stage()
	if not ready and (stage == "arming" or stage == "armed") then
		-- No longer ready (a refusal, a reset elsewhere): back to the first step.
		LockInConfirm.reset()
		stage = LockInConfirm.stage()
	end
	local confirm = stage == "arming" or stage == "armed"
	local sending = stage == "sending"
	local signature = table.concat({ tostring(ui), r, Format.number(run), tostring(ready), stage, tostring(message), tostring(Windows.gamepad()), tostring(Motion.reduced()) }, "|")
	if signature == lastRender then
		return
	end
	lastRender = signature
	local nowIndex, nextIndex = formIndex(r), formIndex(r + 1)
	local same = nowIndex == nextIndex
	local final = FORMS[nowIndex] == LAST
	local upcoming = nil
	for index, form in FORMS do
		if form.level > r then
			upcoming = index
			break
		end
	end
	-- The ladder.
	local reached = 0
	for index, medal in ui.medals do
		local form = FORMS[index]
		local state = form.level <= r and "on" or (index == upcoming and "next" or "off")
		if state == "on" then
			reached += 1
		end
		medal.set(state, (same and index == upcoming) and ("LEVEL " .. form.level) or nil)
		if ui.rungs[index] then
			ui.rungs[index].BackgroundColor3 = form.level <= r and LI.red[2] or LI.rung
		end
	end
	ui.countPill.Label.Text = string.format('%d<font size="%d" transparency="0.25">/%d</font>', reached, ui.layout.ladder.countSmall, #FORMS)
	-- The pedestals: one zoom for both, so the NEXT figure fills its bay (tokens.json `lockin.pedestals`).
	local zoom = Formulas.characterScale(LAST.level) / Formulas.characterScale(r + 1)
	local grow = same and Formulas.characterScale(r + 1) / Formulas.characterScale(r) or 1
	ui.now.set(nowIndex, zoom, FORMS[nowIndex].name, nil)
	local caption
	if not same then
		caption = "You also get bigger"
	elseif final then
		local bigger = Formulas.characterScale(r + 1) > Formulas.characterScale(r)
		caption = string.format('<font face="LuckiestGuy" color="#FFFFFF">THE LAST FORM%s</font>\nTHE MULTIPLIER KEEPS CLIMBING', bigger and ", A LITTLE BIGGER" or "")
	else
		caption = string.format('<font face="LuckiestGuy" color="#FFFFFF">SAME FORM, A LITTLE BIGGER</font>\n%s AT LEVEL %d', string.upper(FORMS[upcoming].name), FORMS[upcoming].level)
	end
	ui.next.set(nextIndex, zoom * grow, FORMS[nextIndex].name, caption)
	-- The centre.
	-- It asks only what can be done: short of the requirement, the first LOCK IN is named instead (QA, 2026-12-01).
	ui.headline.Text = r > 0 and ("LOCK-IN LEVEL " .. r) or (ready and "READY TO REALLY LOCK IN?" or "YOUR FIRST LOCK IN")
	ui.sub.Text = message and string.format('<font color="#%s">%s</font>', F.refusal:ToHex(), message) or string.format(SUB, LI.stronger:ToHex())
	ui.sub.Visible = ui.subShown or message ~= nil
	ui.multNow.Text = Foil.mult(Formulas.rebirthMult(r))
	ui.multNext.Text = Foil.mult(Formulas.rebirthMult(r + 1))
	-- The confirmation open (TAP AGAIN!): what resets lights up and the run's bar says what is coming.
	local asking = confirm or sending
	ui.resets.alert(asking)
	ui.requirement(run / requirement, asking and CONFIRM_LINE or string.format("%s / %s earned this run", Format.number(run), Format.number(requirement)), asking)
	-- The button: a grey plate until ready; LOCK IN; TAP AGAIN! with its bar filling (arming), then
	-- running down; LOCKING IN! while the second press is out.
	if sending then
		ui.action.set("button", { color = "red", icon = "lockin", text = "LOCKING IN!" })
	elseif not ready then
		ui.action.set("plate", { tint = "grey", icon = "locked", text = "LOCK IN", textColor = Color3.fromRGB(199, 203, 230), sub = string.format("EARN %s MORE THIS RUN", Format.number(requirement - run)) })
	elseif stage == "arming" then
		-- Arming: it already says TAP AGAIN!, and its bar fills in gold; a press now is the rest of a
		-- double tap and does nothing. The countdown starts when the bar is full.
		ui.action.set("button", { color = "red", icon = "lockin", text = "TAP AGAIN!", timer = LockInConfirm.WINDOW, charge = LockInConfirm.armedAt() - os.clock() })
	elseif confirm then
		-- The bar shows the time really left (a window built again partway through keeps it).
		ui.action.set("button", { color = "red", icon = "lockin", text = "TAP AGAIN!", timer = LockInConfirm.WINDOW, timerLeft = LockInConfirm.left() })
	else
		ui.action.set("button", { color = "red", icon = "lockin", text = "LOCK IN" })
	end
	local pad = Windows.gamepad()
	ui.action.glyph.Visible = pad and ui.action.isButton == true
	ui.closeGlyph.Visible = pad
	-- What moves by itself: the NEXT medallion's glow while you can LOCK IN.
	stopIdle()
	if ready and not Motion.reduced() and upcoming then
		for _, stroke in ui.medals[upcoming].halo do
			local t = TweenService:Create(stroke, TweenInfo.new(Motion.idle.ringBreath / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = Foil.HALO.breath })
			t:Play()
			table.insert(idleTweens, t)
		end
		if not confirm and not sending then
			ui.action.sweepEvery(Motion.idle.sweepEvery, Motion.idle.sweepDelay)
		end
	end
end

-- ---- the two presses -----------------------------------------------------------------------------------

-- The button's flash when the arming moment ends: from now a press is the second one. Not when motion
-- is reduced (the bar still shows it).
local function armedFlash()
	if not ui or Kit.still() then
		return
	end
	local button = ui.action.button
	local face = button:FindFirstChild("Face")
	local row = button:FindFirstChild("Row")
	if not face then
		return
	end
	local spec = Motion.lockInArmed
	local flash = Kit.frame({ Name = "Armed", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = spec.flash, ZIndex = row and row.ZIndex - 1 or face.ZIndex + 1, Parent = face })
	local corner = face:FindFirstChildOfClass("UICorner")
	if corner then
		corner:Clone().Parent = flash
	end
	Kit.tween(flash, spec.time, { BackgroundTransparency = 1 })
	task.delay(spec.time, function()
		flash:Destroy()
	end)
end

function press()
	if not ui or Windows.busy() then
		return false
	end
	local r = level()
	if (State.get("runPower") or 0) < Formulas.rebirthRequirement(r) then
		return false
	end
	-- The first press only asks again; a press while it arms (the gold bar filling) is the rest of a double
	-- tap and does nothing; once armed, the second press sends, once (LockInConfirm). What the button says
	-- follows the stage (LockInConfirm.changed: render).
	local result, refusal = LockInConfirm.press(function()
		return Windows.request("rebirth", {}, function()
			return level() > r
		end)
	end)
	if result == "sent" then
		-- Done: the window closes, whichever build of it is open now (as the classic panel does).
		if LockInWindow.isOpen and Panels.current == "lockin" then
			Panels.close()
		end
		return true
	elseif result ~= "refused" then
		return false
	end
	if ui then
		local shown = ui
		message = refusal
		lastRender = nil
		render()
		task.delay(Motion.refusal.hold, function()
			if ui == shown then
				message = nil
				lastRender = nil
				render()
			end
		end)
		Windows.refuse(shown.action)
	end
	return false
end
LockInWindow.press = press

-- ---- open and close ------------------------------------------------------------------------------------

local function rebuild()
	if not LockInWindow.isOpen or not parentFrame then
		return
	end
	stopIdle()
	if ui then
		ui.fit:Destroy()
	end
	ui = build(parentFrame)
	lastRender = nil
	render()
end

function LockInWindow.open(parent: GuiObject)
	parentFrame = parent
	LockInWindow.isOpen = true
	-- Always the first step: opening (by hand or from the lab) never arms the confirmation.
	LockInConfirm.reset()
	message = nil
	-- Each change of stage redraws; the moment it is armed, the button flashes.
	table.insert(connections, LockInConfirm.changed:Connect(function(stage)
		if not LockInWindow.isOpen then
			return
		end
		lastRender = nil
		render()
		if stage == "armed" then
			armedFlash()
		end
	end))
	game:GetService("GuiService").SelectedObject = nil -- the HUD button that opened it must not keep A
	ui = build(parent)
	lastRender = nil
	render()
	Windows.openMotion(ui.win)
	unbind = Windows.bind({
		browse = function() end,
		primary = function()
			if ui and ui.action.button.Visible then
				Windows.pressButton(ui.action.button, press)
			end
		end,
		changed = function()
			lastRender = nil
			render()
		end,
	})
	Kit.registry.LockInButton = function()
		if ui then
			task.spawn(press)
		end
	end
	table.insert(connections, require(script.Parent.Hud).elements().root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		task.defer(rebuild)
	end))
end

function LockInWindow.close(): number
	LockInWindow.isOpen = false
	LockInConfirm.reset()
	if unbind then
		unbind()
		unbind = nil
	end
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	stopIdle()
	if not ui then
		return 0
	end
	local closing = ui
	ui = nil
	return Windows.closeMotion(closing.win, closing.fit)
end

function LockInWindow.info(): string
	if not ui then
		return "closed"
	end
	local r = level()
	local stage = LockInConfirm.stage()
	return string.format("open | %s layout | fit %.3f | level %d | run %s / %s | confirm %s (%s) | action %s", ui.fitting.kind, ui.fitting.fit, r, Format.number(State.get("runPower") or 0), Format.number(Formulas.rebirthRequirement(r)), tostring(stage == "arming" or stage == "armed"), LockInConfirm.info(), tostring(ui.action.form))
end

function LockInWindow.refreshArt()
	if ui then
		rebuild()
	end
end

function LockInWindow.init()
	Panels.registerWindow("lockin", {
		looks = { glaze = true },
		backdrop = Theme.foil.backdrop,
		open = LockInWindow.open,
		close = LockInWindow.close,
		refresh = function()
			render()
		end,
	})
end

return LockInWindow
