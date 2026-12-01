-- What your own show-off paid, in one of two sizes (Andrew, 2026-11-24):
--   an ordinary show-off   brief feedback over the game, nothing to dismiss (Payout.luau); its
--                          receipt opens the full breakdown for whoever wants it
--   a milestone            the celebration card: the first whole crowd locked in, a record in a new
--                          unit (first 1M, 1B, ...) (Results.milestone)
-- The first show-off ever is the ordinary one with a first-time accent (Payout.luau; the tutorial,
-- 2026-12-01). Results.busy() stays true until its amount has landed in the counter.
-- The card lists every multiplier one by one, then counts the total up. `Results.mode = "card"`
-- gives every show-off the card, as before this pass (kept as the fallback; `reward card` in the
-- UI lab). What a show-off pays is the server's (PartyService); none of it is worked out here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Venues = require(ReplicatedStorage.Shared.Venues)
local Audio = require(script.Parent.Parent.Audio)
local VFX = require(script.Parent.Parent.VFX)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Payout = require(script.Parent.Payout)
local Theme = require(script.Parent.Theme)

local Results = {}

Results.closed = Signal.new()
Results.visible = false
Results.mode = "light" -- "light": ordinary show-offs get Payout's feedback; "card": every one gets the card

local C = Theme.colors
local card
local token = 0
local cardHolds = false -- the card on screen still owes the HUSS Power counter its count-up

-- Announcements wait while the card is up or an ordinary payout is still landing.
function Results.busy(): boolean
	return Results.visible or Payout.busy()
end

function Results.hide()
	Hud.setModal("results", false)
	if card then
		card:Destroy()
		card = nil
	end
	if cardHolds then
		-- A card closed before its total finished counting lets the counter go.
		cardHolds = false
		Hud.releasePower(0.5)
	end
	if Results.visible then
		Results.visible = false
		Hud.suppressShowButton = false
		Results.closed:Fire()
	end
end

-- 1 for thousands, 2 for millions, 3 for billions: the step the counter's unit takes (K, M, B, T).
local function unit(n: number): number
	return math.floor(math.log10(math.max(1, n)) / 3 + 1e-9)
end

-- Is this show-off a milestone, and which? nil for an ordinary one. Each kind comes a handful of
-- times in a whole game and never in a run of routine show-offs (Andrew, 2026-11-24: no big popup
-- every few show-offs):
--   lockin   the first time the player inspires a whole crowd
--   record   a record that reaches a new unit: the first 1M show-off, then 1B, 1T, ...
-- Not milestones, shown as a part of the ordinary payout instead (Payout.luau): a first show on a
-- new stage (getting on its list already had its card), later whole crowds, smaller records.
function Results.milestone(result, info)
	local venue = Venues.get(result.venue or (info and info.venue)) or Venues.list[1]
	if (result.townBonus or 1) > 1 and (result.lockInsBefore or 0) == 0 then
		return { kind = "lockin", title = string.upper(venue.name) .. " LOCKED IN!", sub = string.format("Every one of the %s is HUSSing", venue.crowdNoun) }
	end
	-- (The first show-off ever is no longer a card: the tutorial, 2026-12-01. It gets the ordinary fly-in with a
	-- first-time accent, Payout.luau, so nothing covers the performer and the crowd or waits to be dismissed.)
	local before = result.bestBefore
	if before and before > 0 and result.payout >= 1e6 and unit(result.payout) > unit(before) then
		return { kind = "record", title = "NEW RECORD!", sub = string.format("Your first %s HUSS Power show-off", Format.number(10 ^ (3 * unit(result.payout)))) }
	end
	return nil
end

-- The card. opts.milestone: the celebration (its title, a line under it, light and a fanfare).
-- opts.details: opened from an ordinary payout's receipt (no fanfare; the counter already counted).
local function showCard(result, info, opts)
	opts = opts or {}
	Results.hide()
	token += 1
	local myToken = token
	local milestone = opts.milestone
	Results.visible = true
	cardHolds = not opts.details
	Hud.setModal("results", true)
	Hud.suppressShowButton = true
	local move = Config.Moves[info.move] or Config.Moves[1]
	local venue = Venues.get(result.venue or info.venue) or Venues.list[1]
	local lines = {
		{ "HUSS Energy spent", Format.number(result.spent), C.energy },
		{ move.name, Format.mult(result.movePower * result.conversion), C.purple },
		{ string.format("Crowd inspired  %d / %d", result.inspired, result.npcCount), Format.mult(result.crowdMult), C.pink },
	}
	if result.rehyped > 0 then
		lines[3][1] ..= string.format("  (%d already HUSSing!)", result.rehyped)
	end
	if (result.venueMult or 1) > 1 then
		table.insert(lines, { venue.name .. " stage", Format.mult(result.venueMult), venue.color })
	end
	if result.fullMult > 1 then
		table.insert(lines, { "FULL SEND", Format.mult(result.fullMult), C.orange })
	end
	if result.chainMult > 1 then
		table.insert(lines, { "Show-off chain", Format.mult(result.chainMult), C.green })
	end
	if result.powerMult > 1.001 then
		table.insert(lines, { "Rank & boosts", Format.mult(result.powerMult), C.power })
	end
	if result.townBonus > 1 then
		table.insert(lines, { "EVERYONE HERE LOCKED IN", Format.mult(result.townBonus), C.red })
	end

	local top = milestone and 104 or 78 -- the first line; a milestone's own line sits over them
	local height = top + 72 + #lines * 34 + 96
	-- The card is a button (a tap anywhere on it closes it) holding a window.
	card = Kit.make("TextButton", {
		Name = "Results",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.54),
		Size = UDim2.fromOffset(540, height),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 25,
		Parent = Hud.elements().root,
	})
	local titleText
	if milestone then
		titleText = milestone.title
	else
		titleText = result.townBonus > 1 and (string.upper(venue.name) .. " LOCKED IN!") or ((result.firstHere and venue.order > 1) and (venue.name .. " DEBUT!") or (result.inspired >= 10 and "THEY'RE HUSSING!" or "SHOWED OFF!"))
	end
	local window = Kit.window({ Name = "Frame", Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0.5, 0.5), Title = titleText, Icon = milestone and "crown" or "trophy", TitleColor = "gold", ZIndex = 20, Parent = card })
	window.close.Visible = false
	window.title.TextSize = milestone and 40 or 36
	local scale = Kit.scaleOf(card)
	if milestone then
		-- A celebration: the whole screen lights up, the card bounces in on a fanfare, a glow turns
		-- behind it for as long as it is up.
		local halo = Kit.icon("fx_glow", { Name = "Halo", Size = 1100, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Color = C.power, ZIndex = 17, Parent = card })
		halo.ImageTransparency = 0.25
		local burst = Kit.icon("fx_rays", { Name = "Burst", Size = 1300, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Color = C.power, ZIndex = 18, Parent = card })
		burst.ImageTransparency = 0.35
		local sub = Kit.pill({ Name = "Milestone", Text = milestone.sub, Color = "orange", TextSize = 18, Height = 32, ZIndex = 27, Parent = card })
		sub.AnchorPoint = Vector2.new(0.5, 0)
		sub.Position = UDim2.new(0.5, 0, 0, 52)
		scale.Scale = 0.25
		Kit.tween(scale, 0.42, { Scale = 1 }, Enum.EasingStyle.Back)
		VFX.flash(C.power, 0.3, 0.8)
		Audio.play("fanfare")
		Audio.play("shimmer")
		if not Audio.classic then
			Audio.cue("erupt", { volume = 0.6 }) -- and the crowd goes up with it
		end
		task.spawn(function()
			local started = os.clock()
			while token == myToken and halo.Parent do
				local t = os.clock() - started
				-- Bright as it lands, then a slow glow and turning rays for as long as it is up.
				local settle = math.min(1, t / 1.2)
				halo.ImageTransparency = 0.25 + 0.3 * settle + 0.08 * math.sin(t * 3)
				burst.ImageTransparency = 0.35 + 0.4 * settle
				burst.Rotation = t * 12
				RunService.RenderStepped:Wait()
			end
		end)
	else
		scale.Scale = 0.6
		Kit.tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end

	local rows = {}
	for index, line in lines do
		local y = top + (index - 1) * 34
		local name = Kit.label({ Position = UDim2.fromOffset(34, y), Size = UDim2.new(1, -190, 0, 30), Text = line[1], TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1, ZIndex = 26, Parent = card })
		local value = Kit.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -34, 0, y), Size = UDim2.fromOffset(150, 30), Font = Theme.fontNumber, Text = line[2], TextSize = 24, TextColor3 = line[3], TextXAlignment = Enum.TextXAlignment.Right, TextTransparency = 1, ZIndex = 26, Parent = card })
		rows[index] = { name, value }
	end
	local totalY = top + #lines * 34 + 12
	local divider = Kit.frame({ Position = UDim2.fromOffset(30, totalY), Size = UDim2.new(1, -60, 0, 4), BackgroundColor3 = Theme.surface.panelDeep, ZIndex = 26, Parent = card })
	Kit.corner(divider, 2)
	-- Rays turning behind the total.
	local rays = Kit.icon("fx_rays", { Size = milestone and 380 or 300, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, totalY + 42), Color = C.power, ZIndex = 26, Parent = card })
	rays.ImageTransparency = milestone and 0.45 or 0.6
	task.spawn(function()
		local started = os.clock()
		while token == myToken and rays.Parent do
			rays.Rotation = (os.clock() - started) * 20
			RunService.RenderStepped:Wait()
		end
	end)
	local totalRow = Kit.frame({ Position = UDim2.fromOffset(0, totalY + 10), Size = UDim2.new(1, 0, 0, 64), ZIndex = 27, Parent = card })
	Kit.list(totalRow, Enum.FillDirection.Horizontal, 4, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	Kit.icon("power", { Size = 70, LayoutOrder = 2, ZIndex = 28, Parent = totalRow })
	local total = Kit.label({ Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontUI, Text = "", TextSize = 60, TextColor3 = C.power, LayoutOrder = 1, ZIndex = 28, Parent = totalRow })
	local caption = Kit.text({ Position = UDim2.fromOffset(0, totalY + 70), Size = UDim2.new(1, 0, 0, 22), Font = Theme.fontBody, Text = "HUSS POWER", TextSize = 16, TextColor3 = C.sub, ZIndex = 26, Parent = card })
	local tapHint = Kit.text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, 0, 0, 20), Font = Theme.fontBody, Text = "tap to continue", TextSize = 14, TextColor3 = C.sub, TextTransparency = 1, ZIndex = 26, Parent = card })
	caption.TextTransparency = 0

	card.Activated:Connect(function()
		if token == myToken then
			Results.hide()
		end
	end)

	local step = opts.details and 0.08 or 0.16
	task.spawn(function()
		task.wait(milestone and 0.35 or 0)
		for index, pair in rows do
			if token ~= myToken then
				return
			end
			Kit.tween(pair[1], 0.12, { TextTransparency = 0 })
			Kit.tween(pair[2], 0.12, { TextTransparency = 0 })
			Kit.pop(pair[2], 0.3, 0.2)
			Audio.play("ding", { pitch = 0.9 + index * 0.08 })
			task.wait(step)
		end
		if token ~= myToken then
			return
		end
		-- Count the total up; the HUSS Power counter counts with it (it was held for this).
		local start = os.clock()
		local duration = 0.7
		if cardHolds then
			cardHolds = false
			if Hud.releasePower(duration) then
				Hud.powerBurst()
			end
		end
		while token == myToken and os.clock() - start < duration do
			local k = (os.clock() - start) / duration
			total.Text = "+" .. Format.number(math.floor(result.payout * (1 - (1 - k) ^ 3)))
			RunService.RenderStepped:Wait()
		end
		if token ~= myToken then
			return
		end
		total.Text = "+" .. Format.number(result.payout)
		Kit.pop(total, milestone and 0.5 or 0.35, 0.3)
		Audio.play("chime")
		Kit.tween(tapHint, 0.3, { TextTransparency = 0.2 })
		local hold = (result.firstShow and 6) or (opts.details and 6) or (milestone and 4.5) or 3.2
		task.wait(hold)
		if token == myToken then
			Results.hide()
		end
	end)
end

-- Called by ShowOffController as your show-off ends.
function Results.show(result, info)
	local milestone = Results.milestone(result, info)
	if milestone or Results.mode == "card" then
		showCard(result, info, { milestone = milestone })
		return
	end
	Results.hide()
	Payout.play(result, info, function()
		showCard(result, info, { details = true })
	end)
end

return Results
