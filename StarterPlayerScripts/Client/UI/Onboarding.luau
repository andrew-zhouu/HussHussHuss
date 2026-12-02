-- The first-time tutorial (build spec, review/tutorial/build/SPEC.md; vault: First-Time Tutorial). The server owns
-- the five saved steps (profile.tutorial: HUSS, WALK, SHOW, UPGRADE, DONE). The client works out a PHASE from the
-- game's state, and each phase has exactly one emphasised action:
--   HUSS    not eligible, no show-off yet       the HUSS button: a hand and a soft ring (gamepad: the button pulses)
--   FILL    eligible, not full, no show-off yet the HUSS button, FILL THE BAR! (SHOW OFF already works: never blocked)
--   GO      full, not on a stage                the guide's chip (Guide) and the pad's pulse
--   SHOW    full, on a stage                    the chip docks beside SHOW OFF
--   (show)  the cinematic is on                 nothing
--   (reward) the payout is landing              nothing
--   SPEND   first show-off done, can buy        UPGRADES (just arrived); START HERE on one card in its window
--   REFILL  first show-off done, cannot buy, not full: the HUSS button
--   END     the first upgrade is bought         NEXT GOAL beside the title plate, about five seconds, once
-- eligible = energy >= the show-off minimum (derived.showMin, else the capacity times SHOWOFF_MIN_FRACTION).
-- full = the bar's own FULL! (Onboarding.FULL of the capacity). The guidance asks for a full bar (Andrew, 2026-12-01: a
-- spectacular first payout); a player who presses SHOW OFF away from a stage while eligible is guided there at once.
-- The player has control from the first frame; nothing is blocked; nothing is granted.
-- What of the HUD is on screen when is Reveal's; the rules for each arrival are here (arrivals()).
-- After the tutorial the quiet reminders stay as they were (a marker to the best stage with a full tank, TRAIN when
-- empty at a venue, the tracked venue or zone), drawn by the guide in its quiet form.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local TrainingZones = require(ReplicatedStorage.Shared.TrainingZones)
local Venues = require(ReplicatedStorage.Shared.Venues)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local HussController = require(script.Parent.Parent.HussController)
local State = require(script.Parent.Parent.State)
local Guide = require(script.Parent.Guide)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)
local Motion = require(script.Parent.Motion)
local Panels = require(script.Parent.Panels)
local Results = require(script.Parent.Results)
local ShowOffController = require(script.Parent.Parent.ShowOffController)
local Reveal = require(script.Parent.Reveal)
local Theme = require(script.Parent.Theme)
local TutorialSkip = require(script.Parent.TutorialSkip)
local VenueUI = require(script.Parent.VenueUI)

local Onboarding = {}

local T = Config.Tutorial
local C = Theme.colors
local localPlayer = Players.LocalPlayer

-- Stalled players: each hint once, this many seconds after its phase began with no progress (to be tuned from
-- real players).
Onboarding.STALL = { HUSS = 4, GO = 4, SHOW = 4 }
Onboarding.END_SECONDS = 5
-- Leaving for the street: this far from the line between the court and the party's gate (studs, along x), and
-- not inside the lot, brings the menu in.
Onboarding.STREET_X = 45

-- For the popups recorder (DevTools `client popups`): every phase change, every word shown, every arrival. A field
-- so the recorder can wrap it.
function Onboarding.note(_text: string) end

-- The session's tutorial state. `again` (the lab) starts it over.
local session = nil
local function newSession()
	return {
		active = false, -- this session runs the tutorial
		first = false, -- a first session (else a later join: the menu is there at once)
		skipped = false,
		started = os.clock(),
		phase = "none",
		phaseSince = os.clock(),
		timeline = {}, -- { phase, t }
		cinematicSeen = false, -- the first show-off has started
		wasCinematic = false,
		showsEnded = 0, -- show-offs whose cinematic ended this session
		showDone = false, -- the first show-off is over
		goEarly = false, -- the player asked for a stage before a full tank (computePhase)
		stalled = {}, -- [phase] = true once its hint has been given
		stallNow = nil, -- the phase whose stall hint is showing
		endShown = false,
		endUntil = 0,
		lastTap = 0,
		lastShowEnd = nil, -- os.clock when the player's last own show-off ended here (the cooldown's fallback)
		showsAtDone = nil, -- showsEnded when the tutorial was first seen DONE (the menu waits for one more payout)
		startPosition = nil,
		words = nil, -- what the words say right now
	}
end
session = newSession()

-- Input -------------------------------------------------------------------------------------------------------
local function inputMode(): string
	local last = UserInputService:GetLastInputType()
	if Hud.class == "console" or string.find(last.Name, "Gamepad") ~= nil then
		return "gamepad"
	elseif Hud.touchLayout then
		return "touch"
	end
	return "mouse"
end
Onboarding.inputMode = inputMode

local glyphCache = {}
local function glyph(key: Enum.KeyCode): string?
	if glyphCache[key] == nil then
		local ok, image = pcall(function()
			return UserInputService:GetImageForKeyCode(key)
		end)
		glyphCache[key] = (ok and type(image) == "string" and image ~= "") and image or false
	end
	return glyphCache[key] or nil
end
Onboarding.glyph = glyph

-- Game state --------------------------------------------------------------------------------------------------
local function need(derived): number
	return derived.showMin or derived.capacity * Config.SHOWOFF_MIN_FRACTION
end

-- A full tank, as the energy bar says FULL! (Hud.refreshEnergy).
Onboarding.FULL = 0.999
local function isFull(derived): boolean
	return (State.get("energy") or 0) >= derived.capacity * Onboarding.FULL
end

local function cheapestUpgrade(): (number?, string?)
	local upgrades = State.get("upgrades") or {}
	local best, bestId
	for _, upgrade in Config.Upgrades do
		local level = upgrades[upgrade.id] or 0
		if level < upgrade.max then
			local cost = Formulas.upgradeCost(upgrade.id, level)
			if not best or cost < best then
				best, bestId = cost, upgrade.id
			end
		end
	end
	return best, bestId
end

local function canBuy(): boolean
	local cost = cheapestUpgrade()
	return cost ~= nil and (State.get("power") or 0) >= cost
end

-- START HERE: the cheapest upgrade the player can afford; Lung Power when it is one of them.
local function startHereId(): string?
	local upgrades = State.get("upgrades") or {}
	local power = State.get("power") or 0
	local best, bestId
	for _, upgrade in Config.Upgrades do
		local level = upgrades[upgrade.id] or 0
		if level < upgrade.max then
			local cost = Formulas.upgradeCost(upgrade.id, level)
			if power >= cost then
				if upgrade.id == "lungs" then
					return "lungs"
				end
				if not best or cost < best then
					best, bestId = cost, upgrade.id
				end
			end
		end
	end
	return bestId
end

local function rootPart(): BasePart?
	local character = localPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- The pieces on screen --------------------------------------------------------------------------------------
-- Words: a Glaze tag (a plain pill in the classic look) with a gamepad's glyph before it, docked beside the control
-- they are about. A hand and a soft ring for HUSS (never for a gamepad). The move hint. START HERE. NEXT GOAL.
local ui = {}

local function makeWords(name: string)
	local root = Hud.elements().root
	local frame = Kit.frame({ Name = name, Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, Visible = false, ZIndex = 9, Parent = root })
	Kit.list(frame, Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	local image = Kit.make("ImageLabel", { Name = "Glyph", Size = UDim2.fromOffset(36, 36), BackgroundTransparency = 1, LayoutOrder = 1, Visible = false, ZIndex = 12, Parent = frame })
	local words = { frame = frame, glyph = image, look = Theme.look, color = nil, text = nil }
	function words.set(text: string, color: string, glyphImage: string?, size: number?)
		local scale = math.max(0.01, Hud.layoutInfo().scale)
		local textSize = math.max(size or 24, math.ceil(15 / scale))
		if words.tag == nil or words.color ~= color or words.size ~= textSize or words.look ~= Theme.look then
			if words.tag then
				words.tag:Destroy()
			end
			words.look = Theme.look
			if Theme.look == "glaze" then
				words.tag = Kit.tag({ Name = "Words", Text = text, Color = color, Font = Theme.fontDisplay, TextSize = textSize, Height = textSize + 16, PadX = 14, StrokeThickness = 3, ZIndex = 10, Parent = frame })
			else
				words.tag = Kit.pill({ Name = "Words", Text = text, Color = color, TextSize = textSize, Height = textSize + 14, ZIndex = 10, Parent = frame })
				words.tag.Label.Font = Theme.fontDisplay
			end
			words.tag.LayoutOrder = 2
			words.color, words.size = color, textSize
		end
		words.tag.Label.Text = text
		words.text = text
		image.Visible = glyphImage ~= nil
		if glyphImage then
			image.Image = glyphImage
			image.Size = UDim2.fromOffset(textSize + 14, textSize + 14)
		end
	end
	function words.size2(): Vector2
		local root2 = Hud.elements().root
		local k = root2.UIScale.Scale
		return frame.AbsoluteSize / k
	end
	function words.hide()
		if frame.Visible then
			frame.Visible = false
		end
		words.shownText = nil
	end
	function words.show(topLeft: Vector2)
		frame.Position = UDim2.fromOffset(topLeft.X, topLeft.Y)
		if not frame.Visible or words.shownText ~= words.text then
			frame.Visible = true
			if words.shownText ~= words.text then
				words.shownText = words.text
				Kit.pop(frame, 0.25, 0.3)
				Onboarding.note("words " .. tostring(words.text))
			end
		end
	end
	return words
end

local function buildUi()
	for _, item in ui do
		if typeof(item) == "Instance" then
			item:Destroy()
		elseif type(item) == "table" and item.frame then
			item.frame:Destroy()
		end
	end
	table.clear(ui)
	local root = Hud.elements().root
	ui.hand = Kit.text({ Name = "TutorialHand", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(80, 80), Text = "👇", TextSize = 60, Visible = false, ZIndex = 9, Parent = root })
	ui.ring = Kit.frame({ Name = "TutorialRing", AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 8, Parent = root })
	Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = ui.ring })
	ui.ringStroke = Kit.make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 5, Parent = ui.ring })
	ui.words = makeWords("TutorialWords")
	ui.move = makeWords("TutorialMoveHint")
	ui.thumb = Kit.frame({ Name = "TutorialThumb", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(84, 84), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.55, Visible = false, ZIndex = 9, Parent = root })
	Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = ui.thumb })
	Kit.make("UIStroke", { Color = Theme.ink, Thickness = 3, Transparency = 0.2, Parent = ui.thumb })
	ui.next = makeWords("TutorialNextGoal")
	ui.lockIn = makeWords("TutorialLockInGoal")
	ui.look = Theme.look
end

local function clearPieces(keepGuide: boolean?)
	if not ui.hand then
		return
	end
	ui.hand.Visible = false
	ui.ring.Visible = false
	ui.words.hide()
	ui.move.hide()
	ui.thumb.Visible = false
	ui.next.hide()
	if ui.startHere then
		ui.startHere:Destroy()
		ui.startHere = nil
	end
	if not keepGuide then
		Guide.set(nil)
	end
	Guide.pulsePad(false)
end

-- The design-pixel rectangle of a GUI object, and of a hand placed at a point.
local function centreOf(gui: GuiObject): Vector2
	return Hud.pointOf(gui)
end

-- The hand at a button (Hud.actionPointer / Hud.menuPointer), its ring round it.
local function pointHand(button: GuiObject, offset: Vector2, hand: string, big: boolean, quick: boolean, withRing: boolean): { number }?
	local reduced = Motion.reduced()
	local centre = centreOf(button)
	local direction = offset.Magnitude > 0 and offset.Unit or Vector2.new(0, -1)
	local bob = reduced and 0 or math.sin(os.clock() * (quick and 11 or 7)) * 9
	local handScale = big and 1.35 or 1
	ui.hand.Text = hand
	ui.hand.TextSize = math.floor(60 * handScale)
	ui.hand.Size = UDim2.fromOffset(80 * handScale, 80 * handScale)
	local position = centre + offset * (big and 1.15 or 1) + direction * bob
	ui.hand.Position = UDim2.fromOffset(position.X, position.Y)
	ui.hand.Visible = true
	if withRing then
		local size = button.AbsoluteSize / Hud.elements().root.UIScale.Scale
		local period = quick and 0.7 or 1.25
		local phase = reduced and 0.15 or (os.clock() % period) / period
		local grow = 1.02 + phase * 0.35
		ui.ring.Position = UDim2.fromOffset(centre.X, centre.Y)
		ui.ring.Size = UDim2.fromOffset(size.X * grow, size.Y * grow)
		ui.ringStroke.Transparency = reduced and 0.35 or (0.1 + 0.9 * phase)
		ui.ring.Visible = true
	end
	return { position.X - 40 * handScale, position.Y - 40 * handScale, 80 * handScale, 80 * handScale }
end

-- Words docked beside `target` (a rect), clear of the HUD, Roblox's controls, the character and `avoid`.
local function dockWords(words, target, avoid: { number }?, except: GuiObject?)
	local size = words.size2()
	if size.X < 2 then
		words.frame.Visible = true -- laid out next frame
		words.frame.Position = UDim2.fromOffset(-2000, -2000)
		return
	end
	local safe = Guide.safe()
	local obstacles = Guide.obstacles(except, true)
	if avoid then
		table.insert(obstacles, avoid)
	end
	local topLeft = Guide.dock(target, size, 10, obstacles, safe)
	if not topLeft and avoid then
		-- Beside the control and the hand together.
		local union = {
			math.min(target[1], avoid[1]),
			math.min(target[2], avoid[2]),
			math.max(target[1] + target[3], avoid[1] + avoid[3]) - math.min(target[1], avoid[1]),
			math.max(target[2] + target[4], avoid[2] + avoid[4]) - math.min(target[2], avoid[2]),
		}
		topLeft = Guide.dock(union, size, 10, obstacles, safe)
	end
	if not topLeft then
		topLeft = Vector2.new(target[1] + target[3] / 2 - size.X / 2, target[2] - size.Y - 90)
	end
	words.show(topLeft)
end

-- Phases -------------------------------------------------------------------------------------------------------
-- The server refuses a show-off for Config.SHOWOFF_COOLDOWN after the last one's end: never prompt one before.
-- From the server's own times for the last show-off (its start t0 and length), else this client's end of it.
Onboarding.COOLDOWN_MARGIN = 0.15
local function cooledDown(): boolean
	local run = ShowOffController.lastRun or ShowOffController.run
	if run and run.t0 and run.duration then
		return workspace:GetServerTimeNow() >= run.t0 + run.duration + Config.SHOWOFF_COOLDOWN + Onboarding.COOLDOWN_MARGIN
	end
	return session.lastShowEnd == nil or os.clock() >= session.lastShowEnd + Config.SHOWOFF_COOLDOWN + Onboarding.COOLDOWN_MARGIN
end
Onboarding.cooledDown = cooledDown

local function computePhase(): string
	local derived = State.derived()
	if not derived or not session.active then
		return "none"
	end
	if session.skipped then
		return "skipped"
	end
	local step = State.get("tutorial") or T.DONE
	if step >= T.DONE then
		return (session.endShown and os.clock() > session.endUntil) and "done" or "END"
	end
	if Hud.cinematic then
		return "show"
	end
	if Results.busy() then
		return "reward"
	end
	local enough = (State.get("energy") or 0) >= need(derived)
	local eligible = enough and cooledDown()
	if session.showDone and canBuy() and Reveal.isShown("upgrades") then
		return "SPEND"
	end
	if enough and not eligible then
		return "cooldown" -- past the minimum, but the server would still refuse: nothing until it would not
	end
	-- GO waits for a full tank; a player who asks for a stage sooner is guided there from the minimum, until that
	-- show-off (session.goEarly, set in Onboarding.init).
	local go = eligible and (isFull(derived) or session.goEarly == true)
	if not session.showDone then
		if go then
			return Hud.inShowZone and "SHOW" or "GO"
		end
		return eligible and "FILL" or "HUSS"
	end
	if canBuy() and Reveal.isShown("upgrades") then
		return "SPEND"
	end
	if go then
		return Hud.inShowZone and "SHOW" or "GO"
	end
	return "REFILL"
end

-- The guide with the tutorial's words (noted for the recorder when they change).
local function guide(spec)
	local was = Guide.get()
	if spec and (not was or was.text ~= spec.text or was.quiet) then
		Onboarding.note("words " .. tostring(spec.text) .. " (guide)")
	end
	Guide.set(spec)
end

local function setPhase(phase: string)
	if phase == session.phase then
		return
	end
	if session.phase == "HUSS" and not session.introFinished then
		-- The chip is about to arrive: the opening's lines end now (Intro.finish, TUT-B's), once.
		session.introFinished = true
		local ok, Intro = pcall(require, script.Parent.Intro)
		if ok and type(Intro) == "table" and Intro.finish then
			pcall(Intro.finish)
		end
	end
	session.phase = phase
	session.phaseSince = os.clock()
	session.stallNow = nil
	local root = rootPart()
	session.startPosition = root and root.Position or nil
	table.insert(session.timeline, { phase = phase, t = os.clock() - session.started })
	Onboarding.note("phase " .. phase)
end

-- Arrivals (Reveal): from the game's state, each once.
local function arrivals()
	if not session.active or session.skipped then
		return
	end
	local step = State.get("tutorial") or T.DONE
	local busy = Results.busy()
	if Hud.cinematic and not session.cinematicSeen then
		session.cinematicSeen = true
		Reveal.show("power") -- there when the HUD comes back and the payout flies into it
		Onboarding.note("reveal power")
	end
	if session.wasCinematic and not Hud.cinematic then
		session.showsEnded += 1
		session.showDone = true
		session.lastShowEnd = os.clock()
		session.goEarly = false -- the next one is asked for at a full tank again
	end
	if step >= T.DONE and session.showsAtDone == nil then
		session.showsAtDone = session.showsEnded
	end
	session.wasCinematic = Hud.cinematic
	if session.showDone and not Reveal.isShown("tray") then
		Reveal.show("tray")
		Onboarding.note("reveal tray")
	end
	if session.showDone and not Hud.cinematic and not busy and not Reveal.isShown("upgrades") and canBuy() then
		Reveal.show("upgrades")
		Onboarding.note("reveal upgrades")
	end
	if step >= T.DONE and not Reveal.isShown("prog") then
		Reveal.show("prog")
		Onboarding.note("reveal balls+moves")
	end
	if not Reveal.isShown("menu") then
		local why = nil
		-- The first payout after the tutorial is DONE (the first upgrade bought): never while it is still running.
		if session.showsAtDone ~= nil and session.showsEnded > session.showsAtDone and not Hud.cinematic and not busy then
			why = "first payout after the tutorial"
		else
			local root = rootPart()
			if root and math.abs(root.Position.X) > Onboarding.STREET_X and not WorldSpec.inParty(root.Position) then
				why = "out on the street"
			end
		end
		if why then
			Reveal.show("menu")
			Onboarding.note("reveal menu (" .. why .. ")")
		end
	end
end

-- The move hint for the input in use (a stalled GO).
local function showMoveHint()
	local mode = inputMode()
	local safe = Guide.safe()
	if mode == "touch" then
		-- A ghost thumb over the thumbstick's place, DRAG TO MOVE over it.
		local scale = math.max(0.01, Hud.layoutInfo().scale)
		local rest = Layout.ROBLOX.thumb.rest
		local design = Hud.designSize()
		local cx = Guide.rectOf(Hud.elements().hud)[1] + (rest.left + rest.size / 2) / scale
		local cy = design.Y - (rest.bottom + rest.size / 2) / scale
		local drift = Motion.reduced() and 0 or math.sin(os.clock() * 3) * 18
		ui.thumb.Position = UDim2.fromOffset(cx + drift, cy - math.abs(drift) * 0.5)
		ui.thumb.Visible = true
		ui.move.set("DRAG TO MOVE", "cyan", nil, 22)
		local size = ui.move.size2()
		ui.move.show(Vector2.new(math.max(safe[1], cx - size.X / 2), cy - 42 - 14 - size.Y))
	elseif mode == "gamepad" then
		ui.move.set("MOVE", "cyan", glyph(Enum.KeyCode.Thumbstick1), 22)
		local size = ui.move.size2()
		ui.move.show(Vector2.new(safe[1] + 40, safe[2] + safe[4] * 0.62 - size.Y / 2))
	else
		ui.move.set("W A S D", "cyan", nil, 24)
		local size = ui.move.size2()
		ui.move.show(Vector2.new(safe[1] + 40, safe[2] + safe[4] * 0.62 - size.Y / 2))
	end
end

-- START HERE on a card in the UPGRADES window (both looks): found by its name in what the window built.
local function startHere()
	local id = startHereId()
	if not id then
		return
	end
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	local card = nil
	if playerGui then
		for _, item in playerGui:GetDescendants() do
			if (item.Name == "Upgrade_" .. id or item.Name == "Buy_" .. id) and item:IsA("GuiObject") and Guide.drawn(item) then
				card = item
				if item.Name == "Upgrade_" .. id then
					break
				end
			end
		end
	end
	if not card then
		return
	end
	if ui.startHere and ui.startHere.Parent == card then
		return
	end
	if ui.startHere then
		ui.startHere:Destroy()
	end
	local tag
	if Theme.look == "glaze" then
		tag = Kit.tag({ Name = "StartHere", Text = "START HERE", Color = "gold", Font = Theme.fontDisplay, TextSize = 20, Height = 34, PadX = 14, StrokeThickness = 3, ZIndex = 60, Parent = card })
	else
		tag = Kit.pill({ Name = "StartHere", Text = "START HERE", Color = "gold", TextSize = 18, Height = 30, ZIndex = 60, Parent = card })
		tag.Label.Font = Theme.fontDisplay
	end
	-- On the card's top edge, right of its name.
	tag.AnchorPoint = Vector2.new(1, 0.5)
	tag.Position = UDim2.new(1, -16, 0, 0)
	Kit.pop(tag, 0.3, 0.35)
	ui.startHere = tag
	Onboarding.note("words START HERE (" .. id .. ")")
end

local function titlePlate(): GuiObject?
	local status = Hud.slot("status")
	if not status then
		return nil
	end
	local plate = status:FindFirstChild("Title", true)
	if plate and Guide.drawn(plate) then
		return plate
	end
	for _, child in status:GetChildren() do
		if child:IsA("GuiObject") and Guide.drawn(child) then
			return child
		end
	end
	return nil
end

-- The quiet reminders after the tutorial (as they were), drawn by the guide in its quiet form.
local function quiet()
	local derived = State.derived()
	local energy = State.get("energy") or 0
	local full = energy >= derived.capacity * 0.999
	local character = localPlayer.Character
	local position = character and character:GetPivot().Position or Vector3.zero
	local tracked = VenueUI.tracked
	local here = WorldSpec.venueAround(position)
	local fresh
	local trained = (State.get("zones") or {}).seen or {}
	for _, zone in TrainingZones.list do
		if zone.venue == here and not trained[zone.id] and TrainingZones.unlocked(zone, State.data) then
			fresh = zone
		end
	end
	local level = derived.focusLevel or 0
	local function mark(world: Vector3, text: string, color)
		Guide.set({ world = world, text = text, quiet = true, color = color })
	end
	if Hud.cinematic or Panels.current then
		Guide.set(nil)
	elseif tracked then
		if tracked.energyMult then
			mark(tracked.marker, tracked.name, tracked.color)
		else
			mark(tracked.stage + Vector3.new(0, 11, 0), tracked.name, tracked.color)
		end
	elseif full and not Hud.inShowZone then
		local best = Venues.best(State.data)
		mark(best.stage + Vector3.new(0, 11, 0), best.order > 1 and ("SHOW OFF  ·  " .. best.name) or "SHOW OFF", "orange")
	elseif fresh and energy < derived.capacity * 0.5 then
		mark(fresh.marker, "TRAIN HERE  ·  " .. Format.mult(TrainingZones.mult(fresh, level)), fresh.color)
	elseif energy < derived.capacity * 0.05 and here ~= nil and derived.autoRate <= 0 then
		local zone = TrainingZones.nearest(position, State.data)
		mark(zone.marker, "TRAIN  ·  " .. Format.mult(TrainingZones.mult(zone, level)), "cyan")
	else
		Guide.set(nil)
	end
end

-- NEXT GOAL: LOCK IN, beside the LOCK IN button, while a LOCK IN is ready and not taken (QA, 2026-12-01: the red ! alone
-- was the only cue). After the tutorial; never in a cinematic, over the payout, beside a card that holds the centre or
-- with a window open. Its own words (ui.lockIn), so the tutorial's pieces are not cleared from under it every frame.
local function lockInGoal()
	local ready = (State.get("runPower") or 0) >= Formulas.rebirthRequirement(State.get("rebirths") or 0)
	local button = ready and not Hud.cinematic and not Results.busy() and not Hud.modalOpen() and Panels.current == nil and Reveal.isShown("menu") and Hud.menuButton("lockin") or nil
	if not button or not Guide.drawn(button) then
		ui.lockIn.hide()
		return
	end
	ui.lockIn.set("NEXT GOAL: LOCK IN", "gold", nil, 22)
	local size = ui.lockIn.size2()
	if size.X < 2 then
		ui.lockIn.frame.Visible = true -- laid out next frame
		ui.lockIn.frame.Position = UDim2.fromOffset(-2000, -2000)
		return
	end
	-- Beside the button, toward the middle of the screen first; with no room there (a tablet's menu grid), beside the
	-- whole menu; never on anything of the HUD (else not at all: the red ! stays).
	local obstacles, safe = Guide.obstacles(button, true), Guide.safe()
	local topLeft = Guide.dock(Guide.rectOf(button, 4), size, 10, obstacles, safe)
	if not topLeft then
		local nav = Hud.slot("nav")
		topLeft = nav and Guide.drawn(nav) and Guide.dock(Guide.rectOf(nav, 4), size, 10, obstacles, safe) or nil
	end
	if not topLeft then
		ui.lockIn.hide()
		return
	end
	ui.lockIn.show(topLeft)
end

-- One frame of guidance.
local function render()
	if not State.ready or not State.derived() then
		return
	end
	if not ui.hand or ui.look ~= Theme.look or not ui.hand.Parent then
		buildUi()
	end
	arrivals()
	local phase = computePhase()
	setPhase(phase)
	-- While the chip says GO SHOW OFF!, SHOW OFF's own "away" tab says nothing (Hud.refreshShowButton); nor while the
	-- words say FILL THE BAR! (one instruction at a time: its GO TO A STAGE would contradict them).
	Hud.quietAwayTab = phase == "GO" or phase == "FILL"
	if phase == "none" or phase == "done" or phase == "skipped" then
		clearPieces(true)
		if phase == "done" or phase == "none" or phase == "skipped" then
			quiet()
		end
		lockInGoal()
		return
	end
	ui.lockIn.hide()
	local mode = inputMode()
	local elements = Hud.elements()
	local windowOpen = Panels.current ~= nil
	-- Movement, for the GO stall: the last time the character moved half a stud or more.
	local here = rootPart()
	if here then
		if session.lastPosition == nil or (here.Position - session.lastPosition).Magnitude > 0.5 then
			if session.lastPosition ~= nil then
				session.lastMove = os.clock()
			end
			session.lastPosition = here.Position
		end
	end
	local elapsed = os.clock() - session.phaseSince
	if phase == "GO" then
		-- A player who is HUSSing or moving is not stalled: count from the later of the phase's start, the last HUSS
		-- and the last movement.
		elapsed = os.clock() - math.max(session.phaseSince, session.lastTap or 0, session.lastMove or 0)
	end
	local stallKey = (phase == "REFILL" or phase == "FILL") and "HUSS" or phase
	local stallAfter = Onboarding.STALL[stallKey]
	if stallAfter and elapsed > stallAfter and not session.stalled[stallKey] and not session.stallNow then
		local key = stallKey
		local progress = false
		if key == "HUSS" then
			progress = session.lastTap > session.phaseSince
		end
		if not progress then
			session.stalled[key] = true
			session.stallNow = key
			Onboarding.note("stall " .. key)
		end
	end
	local stalled = session.stallNow ~= nil

	-- Nothing of the tutorial during the show-off, the payout, or while a window is open (but START HERE).
	if phase == "show" or phase == "reward" or phase == "cooldown" or (windowOpen and not (phase == "SPEND" and Panels.current == "upgrades")) then
		clearPieces()
		return
	end

	if phase == "HUSS" or phase == "FILL" or phase == "REFILL" then
		Guide.set(nil)
		Guide.pulsePad(false)
		ui.move.hide()
		ui.thumb.Visible = false
		ui.next.hide()
		local button = elements.hussButton
		local text = phase ~= "HUSS" and "FILL THE BAR!" or (mode == "touch" and "TAP HUSS!" or (mode == "gamepad" and "HUSS!" or "CLICK HUSS!"))
		local handRect = nil
		if mode == "gamepad" then
			ui.hand.Visible = false
			ui.ring.Visible = false
			-- The button and its glyph pulse instead of a hand.
			if not Motion.reduced() and os.clock() - (session.lastPulse or 0) > (stalled and 0.6 or 1.1) then
				session.lastPulse = os.clock()
				Kit.pop(button, 0.08, 0.3)
			end
		else
			local offset, hand = Hud.actionPointer("huss")
			handRect = pointHand(button, offset, hand, stalled, stalled, true)
		end
		ui.words.set(text, "orange", mode == "gamepad" and glyph(Enum.KeyCode.ButtonR2) or nil)
		dockWords(ui.words, Guide.rectOf(button, 4), handRect, button)
	elseif phase == "GO" then
		ui.hand.Visible = false
		ui.ring.Visible = false
		ui.words.hide()
		ui.next.hide()
		guide({ party = true, text = "GO SHOW OFF!" })
		Guide.pulsePad(true)
		local root = rootPart()
		local moved = root ~= nil and session.startPosition ~= nil and (root.Position - session.startPosition).Magnitude > 4
		if session.stallNow == "GO" and not moved then
			showMoveHint()
		else
			ui.move.hide()
			ui.thumb.Visible = false
		end
	elseif phase == "SHOW" then
		ui.hand.Visible = false
		ui.ring.Visible = false
		ui.words.hide()
		ui.move.hide()
		ui.thumb.Visible = false
		ui.next.hide()
		Guide.pulsePad(false)
		guide({ dock = elements.showButton, text = "SHOW OFF!", glyph = mode == "gamepad" and glyph(Enum.KeyCode.ButtonY) or nil, quick = session.stallNow == "SHOW" })
		if mode == "gamepad" and not Motion.reduced() and os.clock() - (session.lastPulse or 0) > 1.1 then
			session.lastPulse = os.clock()
			Kit.pop(elements.showButton, 0.08, 0.3)
		end
	elseif phase == "SPEND" then
		Guide.set(nil)
		Guide.pulsePad(false)
		ui.move.hide()
		ui.thumb.Visible = false
		ui.next.hide()
		if Panels.current == "upgrades" then
			ui.hand.Visible = false
			ui.ring.Visible = false
			ui.words.hide()
			startHere()
			return
		end
		if ui.startHere then
			ui.startHere:Destroy()
			ui.startHere = nil
		end
		local button = Hud.menuButton("upgrades")
		if not button or not Guide.drawn(button) then
			clearPieces()
			return
		end
		local handRect = nil
		if mode == "gamepad" then
			ui.hand.Visible = false
			ui.ring.Visible = false
			if not Motion.reduced() and os.clock() - (session.lastPulse or 0) > 1.1 then
				session.lastPulse = os.clock()
				Kit.pop(button, 0.08, 0.3)
			end
		else
			local offset, hand = Hud.menuPointer("upgrades")
			handRect = pointHand(button, offset, hand, false, false, false)
			ui.ring.Visible = false
		end
		ui.words.set("SPEND YOUR POWER!", "green", nil)
		dockWords(ui.words, Guide.rectOf(button, 4), handRect, button)
	elseif phase == "END" then
		ui.hand.Visible = false
		ui.ring.Visible = false
		ui.words.hide()
		ui.move.hide()
		ui.thumb.Visible = false
		Guide.set(nil)
		Guide.pulsePad(false)
		if not session.endShown then
			session.endShown = true
			session.endUntil = os.clock() + Onboarding.END_SECONDS
		end
		local plate = titlePlate()
		-- The next title by name, from the game's data (Config.Ranks, Formulas.rankIndex): none past the last.
		local nextRank = Config.Ranks[Formulas.rankIndex(State.get("totalPower") or 0) + 1]
		if plate and nextRank and os.clock() < session.endUntil then
			ui.next.set("NEXT GOAL: " .. string.upper(nextRank.name), "gold", nil, 22)
			local r = Guide.rectOf(plate, 2)
			local size = ui.next.size2()
			local safe = Guide.safe()
			local obstacles = Guide.obstacles(plate, true)
			-- The payout's receipt (under the plate in the toasts' column, or in its own place beside the counter):
			-- kept clear, and one hanging under the plate makes the tag stand under it instead.
			local receipts = {}
			local toasts = Hud.slot("toasts")
			for _, child in toasts and toasts:GetChildren() or {} do
				table.insert(receipts, child)
			end
			local pops = Hud.elements().pops
			local place = pops and pops:FindFirstChild("ReceiptPlace")
			for _, child in place and place:GetChildren() or {} do
				table.insert(receipts, child)
			end
			for _, item in receipts do
				if item:IsA("GuiObject") and Guide.drawn(item) then
					local q = Guide.rectOf(item, 4)
					table.insert(obstacles, q)
					local below = q[2] >= r[2] + r[4] - 6 and q[2] <= r[2] + r[4] + 60
					local across = q[1] < r[1] + r[3] and r[1] < q[1] + q[3]
					if below and across then
						local right, bottom = math.max(r[1] + r[3], q[1] + q[3]), math.max(r[2] + r[4], q[2] + q[4])
						r = { math.min(r[1], q[1]), r[2], right - math.min(r[1], q[1]), bottom - r[2] }
					end
				end
			end
			local topLeft = Guide.dock(r, size, 8, obstacles, safe, { "below", "right", "left", "above" }) or Vector2.new(r[1] + r[3] / 2 - size.X / 2, r[2] + r[4] + 8)
			ui.next.show(topLeft)
		else
			ui.next.hide()
		end
	end
end

-- Skip ------------------------------------------------------------------------------------------------------------
-- One press, no confirmation. The server sets the tutorial to DONE if it is lower and changes nothing else; the
-- client shows the whole HUD at once and removes every tutorial element in the same frame.
function Onboarding.skip(source: string?): string
	if not session.active or session.skipped then
		return "nothing to skip (" .. (session.skipped and "already skipped" or "no tutorial running") .. ")"
	end
	local at = session.phase
	session.skipped = true
	clearPieces()
	Reveal.all(true)
	TutorialSkip.hide()
	setPhase("skipped")
	Onboarding.note("skip at " .. at .. " (" .. tostring(source) .. ")")
	task.spawn(function()
		local ok, result, message = pcall(function()
			return require(ReplicatedStorage.Shared.Net).func("Action"):InvokeServer("skipTutorial", at)
		end)
		if not ok or not result then
			warn("[Onboarding] skip refused: " .. tostring(ok and message or result))
		end
	end)
	Hud.toast("HOW TO PLAY IS IN SETTINGS")
	return "skipped at " .. at
end

-- Whether the SKIP pill stands now: from joining until the menu arrives, not in a cinematic, not with a window open.
-- After the first upgrade (DONE) only the gear stays, until the menu (and its SETTINGS) arrives.
local function pillWanted(): (boolean, boolean)
	local shown = session.active and not session.skipped and not Reveal.isShown("menu") and not Hud.cinematic and Panels.current == nil
	return shown, shown and (State.get("tutorial") or T.DONE) < T.DONE
end

-- Start (or start over) -----------------------------------------------------------------------------------------
local function begin(forceFirst: boolean?)
	clearPieces()
	session = newSession()
	local step = State.get("tutorial") or T.DONE
	local counters = State.get("counters") or {}
	local shows = counters.showOffs or 0
	if step >= T.DONE then
		Reveal.all(true)
		return
	end
	session.active = true
	session.first = forceFirst == true or (step == T.HUSS and shows == 0)
	session.showDone = shows > 0 or step >= T.UPGRADE
	session.cinematicSeen = session.showDone
	Reveal.begin({
		power = session.showDone,
		tray = session.showDone,
		upgrades = session.showDone and canBuy(),
		prog = false,
		menu = not session.first,
	})
	Onboarding.note(string.format("begin (step %d, shows %d, %s)", step, shows, session.first and "first session" or "later join"))
end

-- What the markers say right now (DevTools `state`).
function Onboarding.markerText(): string?
	local spec = Guide.get()
	return spec and spec.text or nil
end

function Onboarding.session()
	return session
end

-- The lab (DevTools `client tutorial ...`) ---------------------------------------------------------------------
local function rectText(gui: GuiObject?): string
	if not gui then
		return "-"
	end
	return string.format("%d,%d %dx%d", gui.AbsolutePosition.X, gui.AbsolutePosition.Y, gui.AbsoluteSize.X, gui.AbsoluteSize.Y)
end

local function heldOrSelf(gui: GuiObject?): GuiObject?
	if gui and not gui.Visible and gui.Parent then
		local placeholder = gui.Parent:FindFirstChild("Held_" .. gui.Name)
		if placeholder then
			return placeholder
		end
	end
	return gui
end

function Onboarding.lab(action: string?, a, b)
	action = action or "status"
	if action == "status" then
		local times = {}
		for _, entry in session.timeline do
			table.insert(times, string.format("%s@%.1f", entry.phase, entry.t))
		end
		local words = {}
		if ui.words and ui.words.frame.Visible then
			table.insert(words, ui.words.text)
		end
		if ui.move and ui.move.frame.Visible then
			table.insert(words, ui.move.text)
		end
		if ui.next and ui.next.frame.Visible then
			table.insert(words, ui.next.text)
		end
		if ui.lockIn and ui.lockIn.frame.Visible then
			table.insert(words, ui.lockIn.text)
		end
		if ui.startHere then
			table.insert(words, "START HERE")
		end
		local g = Guide.state()
		if g.mode ~= "hidden" then
			table.insert(words, tostring(g.text))
		end
		return string.format(
			"phase %s (%.1fs) | step %s | active %s first %s skipped %s | words [%s] | hand %s ring %s | guide %s | pad %s | reveal %s | pill %s | stall %s | input %s | timeline %s",
			session.phase, os.clock() - session.phaseSince, tostring(State.get("tutorial")), tostring(session.active), tostring(session.first), tostring(session.skipped),
			table.concat(words, ", "), tostring(ui.hand and ui.hand.Visible), tostring(ui.ring and ui.ring.Visible), Guide.describe(), Guide.padState(),
			Reveal.describe(session.started), TutorialSkip.describe(), tostring(session.stallNow), inputMode(), table.concat(times, " ")
		)
	elseif action == "skip" then
		return TutorialSkip.press("dev")
	elseif action == "howto" then
		require(script.Parent.HowToPlay).open()
		return "how to play open"
	elseif action == "rects" then
		local e = Hud.elements()
		return string.format("huss %s | show %s | energy %s | upgrades %s | counter %s | title %s",
			rectText(e.hussButton), rectText(e.showButton), rectText(e.energyBar), rectText(heldOrSelf(Hud.menuButton("upgrades"))),
			rectText(heldOrSelf(e.power)), rectText(heldOrSelf(titlePlate() or (Hud.slot("status") and Hud.slot("status"):FindFirstChildWhichIsA("GuiObject")))))
	elseif action == "again" then
		begin(true)
		TutorialSkip.reset()
		local ok, Intro = pcall(require, script.Parent.Intro)
		local replayed = false
		if ok and type(Intro) == "table" and type(Intro.replay) == "function" then
			replayed = pcall(Intro.replay)
		end
		return "a first session again (intro replay " .. tostring(replayed) .. ")"
	elseif action == "reduce" then
		-- REDUCE EFFECTS as the player's setting reads it (Motion.forceReduced), for test 9: on | off.
		Motion.forceReduced = (a == "on") or nil
		return "reduced " .. tostring(Motion.reduced())
	elseif action == "motion" then
		-- Test 9: does anything of the tutorial move? Three samples of each piece's place and size, 0.2 s apart.
		local samples = {}
		for i = 1, 3 do
			local parts = {}
			for _, item in { ui.hand, ui.ring, ui.words and ui.words.frame, ui.thumb } do
				if item and item.Visible then
					table.insert(parts, string.format("%s %d,%d %dx%d", item.Name, item.AbsolutePosition.X, item.AbsolutePosition.Y, item.AbsoluteSize.X, item.AbsoluteSize.Y))
				end
			end
			local g = Guide.state()
			if g.mode ~= "hidden" then
				table.insert(parts, string.format("chip %d,%d", g.rect[1], g.rect[2]))
			end
			table.insert(samples, table.concat(parts, ", "))
			if i < 3 then
				task.wait(0.2)
			end
		end
		return table.concat(samples, " || ") .. " | pad " .. Guide.padState()
	elseif action == "rejoin" then
		-- The join path as a later join takes it (begin, not forced first), for the later-join test.
		begin(false)
		TutorialSkip.reset()
		return "joined again: " .. Reveal.describe(session.started) .. " | active " .. tostring(session.active) .. " first " .. tostring(session.first)
	elseif action == "guide" then
		-- The guide's arrow against the true direction (the guide test): angle difference in degrees.
		local truth = Guide.trueDirection()
		local g = Guide.state()
		if not truth or g.mode == "hidden" then
			return "guide " .. Guide.describe()
		end
		local diff = math.abs(((g.angle - truth) + 180) % 360 - 180)
		local character = Guide.characterRect()
		local overlapsCharacter = character ~= nil and Guide.overlaps(g.rect, character)
		local hudHit = false
		for _, r in Guide.hudRects() do
			if Guide.overlaps(g.rect, r) then
				hudHit = true
			end
		end
		local safe = Guide.safe(0)
		local onScreen = g.rect[1] >= safe[1] and g.rect[2] >= safe[2] and g.rect[1] + g.rect[3] <= safe[1] + safe[3] and g.rect[2] + g.rect[4] <= safe[2] + safe[4]
		return string.format("%s | off %.0f deg | onScreen %s | hud %s | character %s", Guide.describe(), diff, tostring(onScreen), tostring(hudHit), tostring(overlapsCharacter))
	elseif action == "check" then
		-- Every tutorial piece on screen against the character's box, the HUD and Roblox's controls (test 3).
		local character = Guide.characterRect()
		local hud = Guide.hudRects()
		local roblox = Guide.robloxRects()
		local scale = Hud.layoutInfo().scale
		local lines = {}
		local function check(name: string, rect)
			if not rect then
				return
			end
			local hits = {}
			if character and Guide.overlaps(rect, character) then
				table.insert(hits, "CHARACTER")
			end
			for _, r in hud do
				if Guide.overlaps(rect, r) then
					table.insert(hits, "hud")
					break
				end
			end
			for _, r in roblox do
				if Guide.overlaps(rect, r) then
					table.insert(hits, "ROBLOX")
					break
				end
			end
			table.insert(lines, string.format("%s %d,%d %dx%d%s", name, rect[1], rect[2], rect[3], rect[4], #hits > 0 and (" hits " .. table.concat(hits, "+")) or " clear"))
		end
		local function guiRect(gui)
			return gui and Guide.drawn(gui) and Guide.rectOf(gui) or nil
		end
		if ui.words then
			check("words", guiRect(ui.words.frame))
			check("move", guiRect(ui.move.frame))
			check("thumb", guiRect(ui.thumb))
			check("next", guiRect(ui.next.frame))
			check("lockIn", guiRect(ui.lockIn.frame))
			check("hand", guiRect(ui.hand))
		end
		local g = Guide.state()
		if g.mode ~= "hidden" then
			check("chip", g.rect)
		end
		for index, r in TutorialSkip.rects() do
			check("pill" .. index, r)
		end
		local words = ui.words and ui.words.tag
		return string.format("scale %.3f | character %s | %s | words text %.1fpt chip text %.1fpt", scale,
			character and string.format("%d,%d %dx%d", character[1], character[2], character[3], character[4]) or "-",
			table.concat(lines, " ; "), words and words.Label.TextSize * scale or 0, g.textPoints or 0)
	elseif action == "stall" then
		Onboarding.STALL = { HUSS = tonumber(a) or 4, GO = tonumber(a) or 4, SHOW = tonumber(a) or 4 }
		return "stall " .. tostring(a)
	end
	return "tutorial status|skip|howto|rects|again|rejoin|guide|check|motion|reduce on|off|stall <s>"
end

function Onboarding.init()
	Reveal.init()
	Guide.init()
	TutorialSkip.init({
		wanted = pillWanted,
		onSkip = Onboarding.skip,
	})
	require(script.Parent.HowToPlay).init()
	Guide.extraObstacles = TutorialSkip.rects
	HussController.tapped:Connect(function()
		session.lastTap = os.clock()
	end)
	-- A stage asked for before a full tank (SHOW OFF pressed away from one tracks the best stage: Hud.onGuideToStage).
	-- While eligible, GO comes at once. Below the minimum it is a stray press (SHOW OFF stands beside HUSS): the track
	-- is let go, so it neither brings GO early later nor swallows a later, deliberate press. The tutorial draws no
	-- tracked marker of its own before DONE, so nothing on screen changes.
	VenueUI.trackChanged:Connect(function(target)
		if not session.active or session.skipped or target == nil or target.energyMult ~= nil then
			return
		end
		local derived = State.derived()
		if not derived or (State.get("tutorial") or T.DONE) >= T.DONE then
			return
		end
		if (State.get("energy") or 0) >= need(derived) and cooledDown() then
			session.goEarly = true
		else
			task.defer(function()
				if VenueUI.tracked == target then
					VenueUI.track(nil)
				end
			end)
		end
	end)
	State.onReady(function()
		begin(false)
	end)
	RunService.RenderStepped:Connect(render)
end

return Onboarding
