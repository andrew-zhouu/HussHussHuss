-- Payout: what an ordinary show-off pays, shown without stopping the game. SHOW OFF is pressed
-- again and again, so its reward is quick and asks nothing of the player: the amount appears,
-- goes into the HUSS Power counter, and the counter counts up as it lands, in a ring of light. A
-- receipt under the counter names the crowd's part for a few seconds; pressing it opens the full
-- breakdown. Rare show-offs (a whole crowd locked in for the first time, a record in a new unit) get
-- the celebration card instead: Results.luau decides which a show-off gets.
-- The player's FIRST show-off (result.firstShow) has no card (the tutorial, 2026-12-01: nothing may
-- cover the performer or the crowd, nothing to dismiss): it gets this fly-in with an accent, a
-- FIRST SHOW OFF! tag over the amount, the new hussers as its one part, the fanfare and the crowd's
-- roar, a longer hold, more sparks and a bigger burst on the counter (none of the motion with REDUCE
-- EFFECTS). Payout.busy() then lasts until the amount has landed in the counter.
--
-- Three treatments, compared in the UI lab (`reward fly|ticker|stamp`):
--   fly     the amount pops up over the player, then flies into the counter with a trail of sparks
--   ticker  nothing near the player: the receipt opens under the counter and the parts tick into it
--   stamp   the amount is stamped beside the player and fades there; then the counter counts up

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Format = require(ReplicatedStorage.Shared.Format)
local Venues = require(ReplicatedStorage.Shared.Venues)
local Audio = require(script.Parent.Parent.Audio)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Payout = {}

Payout.STYLES = { fly = true, ticker = true, stamp = true }
Payout.style = "fly"

local C = Theme.colors
local INK = Theme.ink
local WHITE = Color3.new(1, 1, 1)

local token = 0
local busyUntil = 0
local receipt -- the receipt on screen, if any

-- Announcements (a rank-up, an unlock) wait while the amount is still on its way to the counter.
function Payout.busy(): boolean
	return os.clock() < busyUntil
end

-- Big display type in a colour: white at the top, the colour at the bottom, an ink outline.
local function shout(props, color: Color3)
	props.Font = Theme.fontDisplay
	props.TextColor3 = WHITE
	local label = Kit.text(props)
	Kit.textStroke(label, INK, math.clamp(props.TextSize * 0.08, 3, 7))
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.45, WHITE:Lerp(color, 0.35)), ColorSequenceKeypoint.new(1, color) })
	gradient.Parent = label
	return label
end

local function bezier(a: Vector2, b: Vector2, c: Vector2, t: number): Vector2
	local u = 1 - t
	return a * (u * u) + b * (2 * u * t) + c * (t * t)
end

local function cubic(a: Vector2, b: Vector2, c: Vector2, d: Vector2, t: number): Vector2
	local u = 1 - t
	return a * (u * u * u) + b * (3 * u * u * t) + c * (3 * u * t * t) + d * (t * t * t)
end

-- The way from where the amount shows to the counter, as a function of 0..1. The counter over the player (the top
-- centre, the desktop's): one arc over both, bowed by `spread` and lifted by `rise`. The counter off to one side (a
-- phone's, above UPGRADES: Hud.elements().power wherever it is drawn): out toward it and a little down first, then up
-- into it from under its open side, so the flight stays under what stands along the top and beside the counter (the
-- goal card, the boosts) and clear of the buttons under it.
local function aside(start: Vector2, target: Vector2): boolean
	return math.abs(target.X - start.X) > 260 and target.Y > start.Y - 220
end

local function pathTo(start: Vector2, target: Vector2, spread: number, rise: number): (number) -> Vector2
	if not aside(start, target) then
		local control = Vector2.new((start.X + target.X) / 2 + spread, math.min(start.Y, target.Y) - rise)
		return function(t)
			return bezier(start, control, target, t)
		end
	end
	local toward = target.X > start.X and 1 or -1
	local out = start + Vector2.new(toward * (120 + spread * 0.3), 40 + math.abs(spread) * 0.15 + rise * 0.1)
	local into = target + Vector2.new(-toward * (90 + math.abs(spread) * 0.3), 90 + spread * 0.12)
	return function(t)
		return cubic(start, out, into, target, t)
	end
end

-- The parts worth naming at a glance: a first show on a new stage, a whole crowd locked in (after
-- the first, which had its card), the crowd (when anyone was inspired), a FULL SEND, a chain.
-- Everything else (the move, the stage, rank and boosts) is in the breakdown.
local function parts(result)
	local list = {}
	local venue = Venues.get(result.venue)
	if result.firstHere and venue and venue.order > 1 then
		table.insert(list, { icon = "venues", text = string.upper(venue.name) .. " DEBUT", color = "gold" })
	end
	if (result.townBonus or 1) > 1 then
		table.insert(list, { icon = "lockin", text = "WHOLE CROWD", value = Format.mult(result.townBonus), color = "red" })
	end
	if (result.inspired or 0) > 0 then
		table.insert(list, { icon = "party", text = string.format("%d INSPIRED", result.inspired), value = Format.mult(result.crowdMult), color = "pink" })
	end
	if (result.fullMult or 1) > 1 then
		table.insert(list, { icon = "fire", text = "FULL SEND", value = Format.mult(result.fullMult), color = "orange" })
	end
	if (result.chainMult or 1) > 1 then
		table.insert(list, { icon = "star", text = "CHAIN", value = Format.mult(result.chainMult), color = "green" })
	end
	return list
end

-- The first show-off's parts: how many people it turned (the result's own count; none at 0), and FULL SEND when
-- the tank was full, the reward for the tutorial's FILL THE BAR! (release, 2026-12-01).
local function firstParts(result)
	local list = {}
	local new = math.max(0, (result.inspired or 0) - (result.rehyped or 0))
	if new > 0 then
		table.insert(list, { icon = "party", text = new == 1 and "1 NEW HUSSER!" or string.format("%d NEW HUSSERS!", new), color = "pink" })
	end
	if (result.fullMult or 1) > 1 then
		table.insert(list, { icon = "fire", text = "FULL SEND", value = Format.mult(result.fullMult), color = "orange" })
	end
	return list
end

local function partChip(part, height: number, order: number, parent: Instance)
	local chip = Kit.chip({ Name = "Part", Icon = part.icon, Text = part.text, Note = part.value, Color = part.color, TextSize = height <= 26 and 13 or 15, Height = height, LayoutOrder = order, ZIndex = 31, Parent = parent })
	local note = chip.Row.Note
	note.Font = Theme.fontDisplay
	note.TextSize = height <= 26 and 15 or 18
	note.TextColor3 = Color3.fromRGB(255, 236, 140)
	return chip
end

local function grow(instance: GuiObject, from: number, duration: number)
	local scale = Kit.scaleOf(instance)
	scale.Scale = from
	Kit.tween(scale, duration, { Scale = 1 }, Enum.EasingStyle.Back)
	return scale
end

local function shrinkAway(instance: GuiObject, duration: number)
	Kit.tween(Kit.scaleOf(instance), duration, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.delay(duration + 0.02, function()
		instance:Destroy()
	end)
end

-- The receipt under the counter: the amount, the crowd's part, and a way into the breakdown.
-- ticking: the amount counts up in it and the parts arrive one by one (the ticker treatment).
local function showReceipt(result, onDetails, ticking: boolean, hold: number)
	if receipt then
		receipt:Destroy()
	end
	-- Not a button itself: mouse players click anywhere to HUSS, and a click that lands on it must
	-- not open the breakdown. Only its plus does.
	local holder = Kit.frame({
		Name = "PayoutReceipt",
		Size = UDim2.fromOffset(0, 38),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = -10, -- first under the counter, over any toast
		-- Under the counter's row where it stands on its own (a phone's, above UPGRADES), else with the toasts under it.
		Parent = Hud.receiptPlace() or Hud.slot("toasts"),
	})
	receipt = holder
	Kit.list(holder, Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local amount = Kit.chip({ Name = "Amount", Icon = "power", Text = "+" .. Format.number(result.payout), Note = "HUSS POWER", Color = "navy", TextSize = 20, Height = 34, LayoutOrder = 1, ZIndex = 31, Parent = holder })
	local amountLabel = amount.Row.Label
	amountLabel.Font = Theme.fontDisplay
	amountLabel.TextColor3 = Color3.fromRGB(255, 224, 90)
	local chips = {}
	for index, part in parts(result) do
		local chip = partChip(part, 28, 1 + index, holder)
		chips[index] = chip
		if ticking then
			chip.Visible = false
		end
	end
	-- The way into the breakdown: the plus at the end, a button of its own.
	local more = Kit.make("TextButton", { Name = "More", Size = UDim2.fromOffset(44, 34), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", LayoutOrder = 20, ZIndex = 31, Parent = holder })
	local plus = Kit.pill({ Name = "Plus", Text = "", Icon = "plus", Color = "navy", Height = 26, ZIndex = 31, Parent = more })
	plus.AnchorPoint = Vector2.new(0.5, 0.5)
	plus.Position = UDim2.fromScale(0.5, 0.5)
	local open = function()
		if receipt == holder then
			receipt = nil
			shrinkAway(holder, 0.15)
		end
		if onDetails then
			onDetails()
		end
	end
	more.Activated:Connect(open)
	Kit.registry.PayoutReceipt = open
	more.MouseEnter:Connect(function()
		Kit.tween(Kit.scaleOf(plus), 0.12, { Scale = 1.18 })
	end)
	more.MouseLeave:Connect(function()
		Kit.tween(Kit.scaleOf(plus), 0.12, { Scale = 1 })
	end)
	grow(holder, 0.4, 0.3)
	if ticking then
		task.spawn(function()
			local start, duration = os.clock(), 0.9
			while receipt == holder and os.clock() - start < duration do
				local k = (os.clock() - start) / duration
				amountLabel.Text = "+" .. Format.number(math.floor(result.payout * (1 - (1 - k) ^ 3)))
				RunService.RenderStepped:Wait()
			end
			amountLabel.Text = "+" .. Format.number(result.payout)
		end)
		for index, chip in chips do
			task.delay(0.18 + index * 0.2, function()
				if chip.Parent then
					chip.Visible = true
					grow(chip, 0.3, 0.25)
					Audio.play("ding", { pitch = 1.1 + index * 0.12, volume = 0.4 })
				end
			end)
		end
	end
	task.delay(hold, function()
		if receipt == holder then
			receipt = nil
			shrinkAway(holder, 0.22)
		end
	end)
end

-- The amount with the power glyph, in a burst of light: what fly and stamp show by the player.
local function amountBurst(result, position: Vector2, textSize: number, parent: Instance)
	local group = Kit.frame({ Name = "Payout", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(position.X, position.Y), Size = UDim2.fromOffset(textSize * 5, textSize * 1.2), ZIndex = 30, Parent = parent })
	local glow = Kit.icon("fx_glow", { Name = "Glow", Size = textSize * 4.2, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Color = C.power, ZIndex = 30, Parent = group })
	glow.ImageTransparency = 0.35
	local rays = Kit.icon("fx_rays", { Name = "Rays", Size = textSize * 4.6, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Color = C.power, ZIndex = 30, Parent = group })
	rays.ImageTransparency = 0.55
	local row = Kit.frame({ Name = "Amount", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, textSize * 1.15), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 31, Parent = group })
	Kit.list(row, Enum.FillDirection.Horizontal, 0, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	shout({ Name = "Value", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = "+" .. Format.number(result.payout), TextSize = textSize, LayoutOrder = 1, ZIndex = 32, Parent = row }, C.power)
	Kit.icon("power", { Name = "Glyph", Size = math.floor(textSize * 1.15), LayoutOrder = 2, ZIndex = 33, Parent = row })
	local started = os.clock()
	local spin
	spin = RunService.RenderStepped:Connect(function()
		if not rays.Parent then
			spin:Disconnect()
			return
		end
		rays.Rotation = (os.clock() - started) * 40
	end)
	return group, glow, rays
end

local function partsRow(list, position: Vector2, parent: Instance)
	if #list == 0 then
		return nil, {}
	end
	local row = Kit.frame({ Name = "Parts", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(position.X, position.Y), Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 31, Parent = parent })
	Kit.list(row, Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local chips = {}
	for index, part in list do
		local chip = partChip(part, 30, index, row)
		chip.Visible = false
		chips[index] = chip
	end
	return row, chips
end

local function revealParts(chips, firstDelay: number, myToken: number)
	for index, chip in chips do
		task.delay(firstDelay + (index - 1) * 0.12, function()
			if token == myToken and chip.Parent then
				chip.Visible = true
				grow(chip, 0.3, 0.25)
				Audio.play("ding", { pitch = 1.25 + index * 0.1, volume = 0.4 })
			end
		end)
	end
end

-- Where the amount first shows: over the player's head and clear of it, however close the camera
-- is (the parts' line under the amount ends a little above the head), and below the counter.
local AMOUNT_HALF = 37 -- half the amount's height
local PARTS_ROOM = 44 -- from the amount's centre to the top of the parts' line under it
-- The first show-off's amount is drawn larger (release, 2026-12-01), so its parts stand lower under it.
local FIRST_SIZE, FIRST_PARTS_ROOM = 78, 54
local function startPoint(hasParts: boolean, partsRoom: number?): Vector2
	local screen = Hud.designSize()
	local head = Hud.characterPoint(1.1)
	if not head then
		return Vector2.new(screen.X * 0.5, screen.Y * 0.34)
	end
	local lowest = hasParts and ((partsRoom or PARTS_ROOM) + 30) or (partsRoom and math.ceil(FIRST_SIZE * 0.6) or AMOUNT_HALF)
	return Vector2.new(head.X, math.clamp(head.Y - 26 - lowest, 150, screen.Y * 0.6))
end

-- fly: the amount pops up over the player's head, holds for a beat with the crowd's part under it,
-- then flies into the counter; a few power sparks follow it in.
local FIRST_HOLD = 1.45 -- the first show-off's amount holds this long over him before it flies (the ordinary: 0.75)
local function fly(result, myToken: number, landed)
	local layer = Hud.elements().pops
	local accent = result.firstShow == true
	local list = accent and firstParts(result) or parts(result)
	local partsRoom = accent and FIRST_PARTS_ROOM or PARTS_ROOM
	local function place(): Vector2
		local start = startPoint(#list > 0, accent and partsRoom or nil)
		if Hud.counterOnTheSide() then
			-- The counter on the side (a phone's, above UPGRADES): the amount shows well clear of it, left of it and lower,
			-- whatever angle the show-off's camera left the player at, so its way in can be seen and it covers nothing
			-- beside the counter while it holds.
			local counter = Hud.pointOf(Hud.elements().power)
			start = Vector2.new(math.min(start.X, counter.X - 340), math.max(start.Y, counter.Y + 80))
			if accent then
				-- The first one never comes down onto him: no lower than over his head.
				start = Vector2.new(start.X, math.min(start.Y, startPoint(#list > 0, partsRoom).Y))
			end
		end
		return start
	end
	local start = place()
	local group, glow, rays = amountBurst(result, start, accent and FIRST_SIZE or 62, layer)
	grow(group, 0.35, 0.3)
	Audio.play("ding", { pitch = 1.15, volume = 0.55 })
	local tag = nil
	if accent then
		-- FIRST SHOW OFF! over the amount; it rides with the amount and goes as the amount flies.
		tag = Kit.pill({ Name = "FirstShowOff", Text = "FIRST SHOW OFF!", Color = "orange", TextSize = 22, Height = 36, ZIndex = 33, Parent = group })
		tag.AnchorPoint = Vector2.new(0.5, 1)
		tag.Position = UDim2.new(0.5, 0, 0, -8)
		grow(tag, 0.3, 0.32)
		Audio.play("fanfare")
		if not Audio.classic then
			Audio.cue("erupt", { volume = 0.6 }) -- the crowd goes up with it, as it did with the card
		end
	end
	local row, chips = partsRow(list, start + Vector2.new(0, partsRoom), layer)
	revealParts(chips, 0.18, myToken)
	if accent then
		-- It holds longer, and keeps over his head while the camera eases home (the show-off's camera glides back
		-- to the player's as this starts): never over him.
		local began = os.clock()
		while token == myToken and os.clock() - began < FIRST_HOLD do
			local dt = RunService.RenderStepped:Wait()
			start = start:Lerp(place(), math.min(1, dt * 12))
			group.Position = UDim2.fromOffset(start.X, start.Y)
			if row then
				row.Position = UDim2.fromOffset(start.X, start.Y + partsRoom)
			end
		end
	else
		task.wait(0.75)
	end
	if token ~= myToken then
		group:Destroy()
		if row then
			row:Destroy()
		end
		return
	end
	if row then
		shrinkAway(row, 0.16)
	end
	if tag then
		shrinkAway(tag, 0.16)
	end
	Kit.tween(glow, 0.2, { ImageTransparency = 1 })
	Kit.tween(rays, 0.2, { ImageTransparency = 1 })
	Audio.play("whoosh", { pitch = 1.3, volume = 0.3 })
	-- The counter as it is drawn now (the top centre, or a phone's above UPGRADES), never a fixed place.
	local power = Hud.elements().power
	local target = Hud.pointOf(power)
	-- Sparks: each on its own way in, landing just after the amount, one tick each; to a counter off to the side they pop
	-- out to full size first and shrink as they arrive (to the top centre they shrink all the way, as before). None with
	-- REDUCE EFFECTS: the amount still travels, it carries the news.
	local sparks = Kit.still() and 0 or (accent and 14 or 7)
	local popOut = aside(start, target)
	for index = 1, sparks do
		task.delay(0.03 * index, function()
			local side = index % 2 == 0 and 1 or -1
			local spark = Kit.icon("power", { Name = "Spark", Size = 30, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(start.X, start.Y), ZIndex = 29, Parent = layer })
			local along = pathTo(start, target, side * math.random(50, 150), math.random(10, 110))
			local duration = 0.4 + math.random() * 0.14
			local began = os.clock()
			while spark.Parent do
				local k = math.clamp((os.clock() - began) / duration, 0, 1)
				local e = k * k
				local point = along(e)
				spark.Position = UDim2.fromOffset(point.X, point.Y)
				local size = popOut and 30 * (k < 0.2 and (0.5 + 3.25 * k) or (1.15 - 0.6 * (k - 0.2) / 0.8)) or (30 - 14 * e)
				spark.Size = UDim2.fromOffset(size, size)
				spark.Rotation = side * 200 * k
				if k >= 1 then
					break
				end
				RunService.RenderStepped:Wait()
			end
			spark:Destroy()
			if token == myToken then
				Kit.pop(power, 0.05, 0.12)
				Audio.play("ding", { pitch = 1.6 + index * 0.05, volume = 0.12 })
			end
		end)
	end
	-- The amount itself, on the same way in, faster as it goes, shrinking into the counter.
	local along = pathTo(start, target, 0, 70)
	local scale = Kit.scaleOf(group)
	local began, duration = os.clock(), 0.42
	while token == myToken do
		local k = math.clamp((os.clock() - began) / duration, 0, 1)
		local e = k * k
		local point = along(e)
		group.Position = UDim2.fromOffset(point.X, point.Y)
		scale.Scale = 1 - 0.62 * e
		if k >= 1 then
			break
		end
		RunService.RenderStepped:Wait()
	end
	group:Destroy()
	landed()
end

-- stamp: the amount lands beside the player (on the side away from SHOW OFF and HUSS) with a
-- thump, the crowd's part under it, then rises and fades as the counter counts up.
local function stamp(result, myToken: number, landed)
	local layer = Hud.elements().pops
	local screen = Hud.designSize()
	local head = Hud.characterPoint(1.4) or Vector2.new(screen.X * 0.5, screen.Y * 0.42)
	local start = Vector2.new(math.max(330, head.X - 300), head.Y - 30)
	local group = amountBurst(result, start, 80, layer)
	group.Rotation = -7
	grow(group, 2.1, 0.22)
	Audio.play("punch", { volume = 0.35 })
	Audio.play("ding", { pitch = 1.05, volume = 0.5 })
	local row, chips = partsRow(parts(result), start + Vector2.new(0, 54), layer)
	revealParts(chips, 0.2, myToken)
	task.wait(0.95)
	if token ~= myToken then
		group:Destroy()
		if row then
			row:Destroy()
		end
		return
	end
	landed()
	Kit.tween(group, 0.35, { Position = UDim2.fromOffset(start.X, start.Y - 40) })
	for _, item in group:GetDescendants() do
		if item:IsA("TextLabel") then
			Kit.tween(item, 0.3, { TextTransparency = 1 })
		elseif item:IsA("ImageLabel") then
			Kit.tween(item, 0.3, { ImageTransparency = 1 })
		elseif item:IsA("UIStroke") then
			Kit.tween(item, 0.3, { Transparency = 1 })
		end
	end
	if row then
		shrinkAway(row, 0.2)
	end
	task.wait(0.36)
	group:Destroy()
end

-- The bigger burst a first show-off's amount lands with, over the counter's own (Hud.powerBurst).
local function bigBurst()
	if Kit.still() then
		return
	end
	local power = Hud.elements().power
	local ring = Kit.icon("fx_glow", { Name = "FirstBurst", Size = 160, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Color = C.power, ZIndex = 0, Parent = power })
	ring.ImageTransparency = 0
	Kit.tween(ring, 0.8, { Size = UDim2.fromOffset(620, 620), ImageTransparency = 1 })
	local rays = Kit.icon("fx_rays", { Name = "FirstRays", Size = 160, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Color = C.power, ZIndex = 0, Parent = power })
	rays.ImageTransparency = 0.1
	Kit.tween(rays, 0.9, { Size = UDim2.fromOffset(540, 540), ImageTransparency = 1, Rotation = 90 })
	task.delay(1, function()
		ring:Destroy()
		rays:Destroy()
	end)
end

-- When the last payout showed, landed and stopped being busy (os.clock), for the dev link's timing checks.
Payout.last = nil

-- Shows what an ordinary show-off paid (and the first show-off, with its accent: always the fly-in). onDetails
-- opens the full breakdown (the receipt's press).
function Payout.play(result, _info, onDetails)
	token += 1
	local myToken = token
	local accent = result.firstShow == true
	local style = accent and "fly" or (Payout.STYLES[Payout.style] and Payout.style or "fly")
	local record = { shown = os.clock(), first = accent }
	Payout.last = record
	local function landed()
		record.landed = os.clock()
		if accent and token == myToken then
			busyUntil = os.clock() -- the amount is in the counter: the announcements may come
		end
		if token ~= myToken then
			Hud.releasePower(0.3)
			return
		end
		if accent then
			bigBurst()
		end
		Hud.powerBurst()
		-- The first one counts up for longer, so the number is seen climbing (release, 2026-12-01).
		Hud.releasePower(accent and 1.6 or 0.8)
		Audio.play("chime", { pitch = 1.05 })
		if not Audio.classic then
			Audio.cue("kick", { volume = 0.55 }) -- the amount lands with some weight
		end
		task.delay(0.15, function()
			if token == myToken then
				showReceipt(result, onDetails, false, 3.4)
			end
		end)
	end
	-- A big announcement (a rank-up) takes the top of the screen: the receipt makes way for it.
	Hud.onBanner = function()
		if receipt then
			local old = receipt
			receipt = nil
			shrinkAway(old, 0.15)
		end
	end
	if style == "ticker" then
		busyUntil = os.clock() + 1.1
		task.spawn(function()
			task.wait(0.1)
			if token ~= myToken then
				return
			end
			Hud.powerBurst()
			Hud.releasePower(0.9)
			Audio.play("ding", { pitch = 1.15, volume = 0.5 })
			showReceipt(result, onDetails, true, 3.8)
			task.wait(0.95)
			if token == myToken then
				Audio.play("chime", { pitch = 1.05 })
				Kit.pop(Hud.elements().power, 0.12, 0.25)
			end
		end)
	elseif style == "stamp" then
		busyUntil = os.clock() + 1.3
		task.spawn(stamp, result, myToken, landed)
	else
		-- The first show-off's is busy until it lands (landed() ends it; this is only a limit).
		busyUntil = os.clock() + (accent and 4 or 1.3)
		task.spawn(fly, result, myToken, landed)
	end
end

return Payout
