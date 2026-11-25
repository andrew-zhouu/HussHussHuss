-- TITLES (Andrew, 2026-11-25): what the HUD's power and title module opens under the Glaze look. The title
-- you hold, the next one fully revealed with what it takes and how far you are, and every title on a path:
-- the ones you have earned, yours raised and lit, the next with its gold ring, and the rest as mystery
-- cards (no name, no requirement) until each becomes the next. In Foil, the collectibles' deep indigo, as
-- LOCK IN's ladder of forms is.
--
-- The rules are the game's and nothing here changes them: Config.Ranks (each title's name, colour and the
-- all-time HUSS Power it needs), Formulas.rankIndex (titles come from all-time HUSS Power, profile.totalPower:
-- spending never lowers it and a LOCK IN never resets it, ShopService), Config.RANK_POWER_BONUS (each title
-- past the first adds that share of HUSS Power for good, Formulas.derive), and the aura each title grows on
-- your character (CharacterFX: steam from the 2nd, flames from the 4th, sparks from the 6th).
--
-- Mouse: the arrows and the wheel move the path; touch drags it; a gamepad's bumpers and its left and right.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local State = require(script.Parent.Parent.State)
local Foil = require(script.Parent.Foil)
local GlazeScreen = require(script.Parent.GlazeScreen)
local Hud = require(script.Parent.Hud)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Motion = require(script.Parent.Motion)
local Panels = require(script.Parent.Panels)
local Theme = require(script.Parent.Theme)
local Windows = require(script.Parent.Windows)

local TitlesWindow = {}

local F = Theme.foil
local INK = Theme.ink
local WHITE = Color3.new(1, 1, 1)
local GOLD = Theme.glazePalette.gold
local RANKS = Config.Ranks

-- Design pixels from the window's inside. hero: the two cards at the top (YOUR TITLE, NEXT TITLE) and the
-- progress between them; path: the strip of title cards and the track under them; note: the line at the
-- bottom. The compact layout (a phone) has nothing under 17 that carries meaning.
local LAYOUTS = {
	-- The hero row starts low enough that YOUR TITLE's tab clears the window's own title tab.
	wide = {
		window = Vector2.new(1120, 626),
		drop = 10,
		hero = { y = 58, card = Vector2.new(352, 170), leftX = 40, rightX = 718, name = 38, nameMin = 22, perk = 18, tab = 18, trophy = 98, count = 16, need = 18 },
		progress = { y = 66, percent = 46, bar = Vector2.new(300, 50), barText = 21, caption = 17, chevron = 30 },
		path = { y = 268, card = Vector2.new(150, 214), gap = 18, sides = 70, name = 21, nameMin = 15, need = 16, perk = 15, emblem = 78, mystery = 76, track = 16, arrow = 56, arrowIcon = 30, lip = 8, number = 15 },
		note = { y = 576, text = 16 },
	},
	-- A phone: a shorter window than the desktop's (shorter cards), so it fits the screen larger (2026-11-25:
	-- at 592 tall it fitted at 0.82 and its smaller lines came out near 9 points).
	compact = {
		window = Vector2.new(1109, 548),
		drop = 0,
		hero = { y = 50, card = Vector2.new(352, 150), leftX = 34, rightX = 714, name = 32, nameMin = 21, nameY = 16, perk = 19, tab = 20, trophy = 84, count = 17, need = 19 },
		progress = { y = 46, percent = 44, bar = Vector2.new(306, 52), barText = 22, caption = 19, chevron = 28 },
		path = { y = 236, card = Vector2.new(156, 200), gap = 16, sides = 76, name = 21, nameMin = 17, need = 18, perk = 17, emblem = 66, mystery = 66, track = 16, arrow = 64, arrowIcon = 32, lip = 8, number = 17 },
		note = { y = 500, text = 17 },
	},
}
TitlesWindow.LAYOUTS = LAYOUTS

local NOTE = "Titles come from all-time HUSS Power: spending it and LOCK IN never take one away. Every title adds +%d%% HUSS Power for good."

-- ---- the rules, read ----------------------------------------------------------------------------------

local function standing()
	local total = State.get("totalPower") or 0
	local index = Formulas.rankIndex(total)
	local rank, nextRank = RANKS[index], RANKS[index + 1]
	local progress = nextRank and math.clamp((total - rank.need) / (nextRank.need - rank.need), 0, 1) or 1
	return index, progress, total
end

-- What a title gives (the share of HUSS Power on top, all titles to it counted) and the aura it brings.
local function bonusText(index: number): string
	return string.format("+%d%% HUSS POWER", math.floor((index - 1) * Config.RANK_POWER_BONUS * 100 + 0.5))
end
local AURAS = { [2] = "STEAM AURA", [4] = "FLAME AURA", [6] = "SPARK AURA" }

local function emblemOf(index: number): string
	return index == #RANKS and "crown" or "trophy"
end

-- A title's own colours (Theme's way of turning one colour into four stops). A title whose colour is
-- nearly white (ASCENDED) is silver instead, or its white name would sit on white.
local SILVER = { Color3.fromRGB(236, 238, 255), Color3.fromRGB(186, 192, 226), Color3.fromRGB(128, 134, 178), Color3.fromRGB(70, 74, 112) }
local function shadesOf(index: number)
	local color = RANKS[index].color
	local _, saturation, value = color:ToHSV()
	if saturation < 0.15 and value > 0.85 then
		return SILVER
	end
	return Theme.paletteOf(color)
end

-- ---- small parts ----------------------------------------------------------------------------------------

local function corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = typeof(radius) == "UDim" and radius or UDim.new(0, radius)
	c.Parent = parent
	return c
end

local function gradient(parent, stops, rotation: number?)
	local keys = {}
	for _, stop in stops do
		table.insert(keys, ColorSequenceKeypoint.new(stop[1], stop[2]))
	end
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(keys)
	g.Rotation = rotation or 90
	g.Parent = parent
	return g
end

-- The largest size (from max down to min) at which `text` fits `width` in at most `lines` lines, breaking
-- only between words (TextScaled would rather break BENCHWARMER in the middle than make it smaller).
local function fitSize(text: string, font: Enum.Font, maxSize: number, minSize: number, width: number, lines: number): number
	local words = string.split(text, " ")
	for size = maxSize, minSize, -1 do
		local space = TextService:GetTextSize(" ", size, font, Vector2.new(4000, 400)).X
		local used, count, fits = 0, 1, true
		for _, word in words do
			local w = TextService:GetTextSize(word, size, font, Vector2.new(4000, 400)).X
			if w > width then
				fits = false
				break
			end
			if used == 0 then
				used = w
			elseif used + space + w <= width then
				used += space + w
			else
				count += 1
				used = w
			end
		end
		if fits and count <= lines then
			return size
		end
	end
	return minSize
end

-- A name on up to two lines, at the largest size that fits its box whole words at a time (never under `min`).
local function fittedName(props)
	local width = props.Size.X.Offset
	local size = fitSize(props.Text, Theme.fontDisplay, props.Max, props.Min, width - 4, 2)
	local label = Kit.label({ Name = props.Name or "Title", Position = props.Position, Size = props.Size, AnchorPoint = props.AnchorPoint or Vector2.zero, Font = Theme.fontDisplay, Text = props.Text, TextSize = size, TextWrapped = true, TextColor3 = props.Color or WHITE, Stroke = props.Stroke or 3, ZIndex = props.ZIndex, Parent = props.Parent })
	label.TextXAlignment = props.XAlign or Enum.TextXAlignment.Center
	return label
end

-- ---- the hero row ---------------------------------------------------------------------------------------

-- YOUR TITLE: the title's colours washing down a dark plate, the trophy in its glow, the name, what it gives.
local function yourCard(ctx, h, index: number)
	local z = ctx.z
	local size = h.card
	local rank = RANKS[index]
	local shades = shadesOf(index)
	local holder = Kit.frame({ Name = "YourTitle", Position = UDim2.fromOffset(h.leftX, h.y), Size = UDim2.fromOffset(size.X, size.Y), ZIndex = z + 2, Parent = ctx.face })
	Foil.glow(holder, rank.color, UDim2.new(1.3, 0, 1.5, 0), UDim2.fromScale(0.5, 0.5), 0.55, z + 1, "Glow")
	local plate = Kit.frame({ Name = "Plate", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 2, Parent = holder })
	corner(plate, 24)
	Kit.stroke(plate, INK, 5)
	gradient(plate, { { 0, shades[2]:Lerp(F.plate, 0.35) }, { 0.55, F.plate:Lerp(shades[3], 0.25) }, { 1, F.plate } })
	local ring = Kit.frame({ Name = "Ring", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), ZIndex = z + 2, Parent = plate })
	corner(ring, 21)
	Kit.stroke(ring, shades[1], 3, 0.25)
	local trophySize = h.trophy
	Foil.glow(plate, shades[1], UDim2.fromOffset(trophySize * 2, trophySize * 2), UDim2.fromOffset(18 + trophySize / 2, size.Y / 2 + 4), 0.35, z + 2, "TrophyGlow")
	Kit.icon(emblemOf(index), { Name = "Trophy", Size = trophySize, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(18 + trophySize / 2, size.Y / 2 + 4), Rotation = -8, ZIndex = z + 4, Parent = plate })
	local left = 26 + trophySize
	fittedName({ Name = "Name", Position = UDim2.fromOffset(left, h.nameY or 22), Size = UDim2.fromOffset(size.X - left - 16, h.name * 2 + 4), Text = string.upper(rank.name), Max = h.name, Min = h.nameMin, Color = rank.color, Stroke = 4, XAlign = Enum.TextXAlignment.Left, ZIndex = z + 4, Parent = plate })
	local perks = Kit.label({ Name = "Perk", Position = UDim2.fromOffset(left, size.Y - 26 - h.perk - h.count - 6), Size = UDim2.fromOffset(size.X - left - 12, h.perk + 4), Font = Theme.fontUI, Text = index > 1 and bonusText(index) or "THE START OF IT ALL", TextSize = h.perk, TextColor3 = GOLD[2], TextXAlignment = Enum.TextXAlignment.Left, Stroke = 2.5, ZIndex = z + 4, Parent = plate })
	perks.TextScaled = true
	Kit.make("UITextSizeConstraint", { MaxTextSize = h.perk, MinTextSize = 14, Parent = perks })
	Kit.label({ Name = "Count", Position = UDim2.fromOffset(left, size.Y - 22 - h.count), Size = UDim2.fromOffset(size.X - left - 12, h.count + 4), Font = Theme.fontUI, Text = string.format("TITLE %d OF %d", index, #RANKS), TextSize = h.count, TextColor3 = F.label, TextXAlignment = Enum.TextXAlignment.Left, Stroke = 2, ZIndex = z + 4, Parent = plate })
	local tab = Kit.tag({ Name = "Tab", Text = "YOUR TITLE", Color = "navy", Font = Theme.fontDisplay, TextSize = h.tab, Height = h.tab + 12, PadX = 16, StrokeThickness = 3, ZIndex = z + 8, Parent = holder })
	tab.AnchorPoint = Vector2.new(0.5, 0.5)
	tab.Position = UDim2.new(0.5, 0, 0, 0)
	return holder
end

-- NEXT TITLE: revealed, in a gold ring with its light: the trophy with a padlock on it, the name, what it
-- needs, what it gives. At the top title: a crown and that there is nothing above it.
local function nextCard(ctx, h, index: number)
	local z = ctx.z
	local size = h.card
	local holder = Kit.frame({ Name = "NextTitle", Position = UDim2.fromOffset(h.rightX, h.y), Size = UDim2.fromOffset(size.X, size.Y), ZIndex = z + 2, Parent = ctx.face })
	local goldRing = Kit.frame({ Name = "GoldRing", Position = UDim2.fromOffset(-7, -7), Size = UDim2.new(1, 14, 1, 14), ZIndex = z + 1, Parent = holder })
	corner(goldRing, 30)
	Kit.stroke(goldRing, GOLD[2], 4)
	local _, halo = Foil.halo(goldRing, 30, GOLD[2], z + 1)
	local plate = Kit.frame({ Name = "Plate", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 2, Parent = holder })
	corner(plate, 24)
	Kit.stroke(plate, INK, 5)
	gradient(plate, { { 0, F.slot:Lerp(GOLD[3], 0.18) }, { 0.6, F.slot }, { 1, F.plate } })
	local nextRank = RANKS[index + 1]
	local tab = Kit.tag({ Name = "Tab", Text = nextRank and "NEXT TITLE" or "TOP TITLE", Color = "gold", Font = Theme.fontDisplay, TextSize = h.tab, Height = h.tab + 12, PadX = 16, StrokeThickness = 3, ZIndex = z + 8, Parent = holder })
	tab.AnchorPoint = Vector2.new(0.5, 0.5)
	tab.Position = UDim2.new(0.5, 0, 0, 0)
	local trophySize = h.trophy
	local centre = UDim2.fromOffset(18 + trophySize / 2, size.Y / 2 + 4)
	Foil.glow(plate, GOLD[2], UDim2.fromOffset(trophySize * 2, trophySize * 2), centre, 0.5, z + 2, "TrophyGlow")
	local left = 26 + trophySize
	if not nextRank then
		Kit.icon("crown", { Name = "Crown", Size = trophySize, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Position = centre, Rotation = -8, ZIndex = z + 4, Parent = plate })
		fittedName({ Name = "Name", Position = UDim2.fromOffset(left, 26), Size = UDim2.fromOffset(size.X - left - 16, h.name * 2 + 4), Text = "NOTHING ABOVE YOU", Max = h.name - 6, Min = h.nameMin, Color = GOLD[1], Stroke = 4, XAlign = Enum.TextXAlignment.Left, ZIndex = z + 4, Parent = plate })
		Kit.label({ Name = "Need", Position = UDim2.fromOffset(left, size.Y - 26 - h.need), Size = UDim2.fromOffset(size.X - left - 12, h.need + 4), Font = Theme.fontUI, Text = "EVERY TITLE EARNED", TextSize = h.need, TextColor3 = GOLD[2], TextXAlignment = Enum.TextXAlignment.Left, Stroke = 2.5, ZIndex = z + 4, Parent = plate })
		return holder, halo
	end
	local trophy = Kit.icon(emblemOf(index + 1), { Name = "Trophy", Size = trophySize, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Position = centre, Rotation = -8, ZIndex = z + 4, Parent = plate })
	trophy.ImageColor3 = Color3.fromRGB(205, 200, 226)
	Kit.icon("locked", { Name = "Padlock", Size = math.floor(trophySize * 0.5), Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Position = centre + UDim2.fromOffset(trophySize * 0.32, trophySize * 0.3), Rotation = 8, ZIndex = z + 5, Parent = plate })
	fittedName({ Name = "Name", Position = UDim2.fromOffset(left, h.nameY or 22), Size = UDim2.fromOffset(size.X - left - 16, h.name * 2 + 4), Text = string.upper(nextRank.name), Max = h.name, Min = h.nameMin, Color = WHITE, Stroke = 4, XAlign = Enum.TextXAlignment.Left, ZIndex = z + 4, Parent = plate })
	local need = Kit.label({ Name = "Need", Position = UDim2.fromOffset(left, size.Y - 26 - h.need - h.count - 6), Size = UDim2.fromOffset(size.X - left - 12, h.need + 4), Font = Theme.fontUI, Text = string.format("EARN %s ALL-TIME", string.upper(Format.number(nextRank.need))), TextSize = h.need, TextColor3 = GOLD[2], TextXAlignment = Enum.TextXAlignment.Left, Stroke = 2.5, ZIndex = z + 4, Parent = plate })
	need.TextScaled = true
	Kit.make("UITextSizeConstraint", { MaxTextSize = h.need, MinTextSize = 14, Parent = need })
	local perkText = AURAS[index + 1] and string.format("+%d%% POWER  ·  %s", math.floor(index * Config.RANK_POWER_BONUS * 100 + 0.5), AURAS[index + 1]) or bonusText(index + 1)
	local perk = Kit.label({ Name = "Perk", Position = UDim2.fromOffset(left, size.Y - 22 - h.count), Size = UDim2.fromOffset(size.X - left - 12, h.count + 4), Font = Theme.fontUI, Text = perkText, TextSize = h.count, TextColor3 = F.better, TextXAlignment = Enum.TextXAlignment.Left, Stroke = 2, ZIndex = z + 4, Parent = plate })
	perk.TextScaled = true
	Kit.make("UITextSizeConstraint", { MaxTextSize = h.count, MinTextSize = 13, Parent = perk })
	return holder, halo
end

-- ---- the path -------------------------------------------------------------------------------------------

-- One title card. state: "earned", "current", "next" or "mystery".
local function titleCard(parent, p, index: number, state: string, x: number, z: number)
	local size = p.card
	local rank = RANKS[index]
	local holder = Kit.frame({ Name = "Title" .. index, Position = UDim2.fromOffset(x, state == "current" and 0 or 14), Size = UDim2.fromOffset(size.X, size.Y), ZIndex = z, Parent = parent })
	holder:SetAttribute("State", state)
	local plate = Kit.frame({ Name = "Plate", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = holder })
	corner(plate, 20)
	Kit.stroke(plate, INK, 4)
	local centreX = size.X / 2
	if state == "mystery" then
		-- A mystery: the dark plate with its hairlines, a big question mark, the padlock; no name.
		gradient(plate, { { 0, F.slot }, { 1, F.plate } })
		local stripes = Kit.make("ImageLabel", { Name = "Stripes", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = Icons.STRIPES, ImageTransparency = 0.9, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(30, 30), ZIndex = z + 1, Parent = plate })
		corner(stripes, 20)
		Kit.label({ Name = "Mystery", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(centreX, size.Y * 0.38), Size = UDim2.fromOffset(size.X, p.mystery + 10), Font = Theme.fontDisplay, Text = "?", TextSize = p.mystery, TextColor3 = F.hint, Stroke = 4, ZIndex = z + 3, Parent = plate })
		Kit.icon("locked", { Name = "Padlock", Size = 40, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(centreX + 34, size.Y * 0.38 + 30), Rotation = 10, ZIndex = z + 4, Parent = plate })
		Kit.label({ Name = "Name", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(centreX, size.Y * 0.66), Size = UDim2.fromOffset(size.X - 12, p.name + 6), Font = Theme.fontDisplay, Text = "? ? ?", TextSize = p.name, TextColor3 = F.hint, Stroke = 2.5, ZIndex = z + 3, Parent = plate })
		Kit.label({ Name = "Need", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(centreX, size.Y - 14 - p.need), Size = UDim2.fromOffset(size.X - 12, p.need + 4), Font = Theme.fontUI, Text = "LOCKED", TextSize = p.need, TextColor3 = F.hint, Stroke = 2, ZIndex = z + 3, Parent = plate })
		return holder
	end
	local shades = shadesOf(index)
	if state == "next" then
		gradient(plate, { { 0, F.slot:Lerp(GOLD[3], 0.22) }, { 1, F.plate } })
		local goldRing = Kit.frame({ Name = "GoldRing", Position = UDim2.fromOffset(-6, -6), Size = UDim2.new(1, 12, 1, 12), ZIndex = z, Parent = holder })
		corner(goldRing, 25)
		Kit.stroke(goldRing, GOLD[2], 4)
		Foil.halo(goldRing, 25, GOLD[2], z)
	else
		gradient(plate, { { 0, shades[1]:Lerp(shades[2], 0.3) }, { 0.55, shades[2] }, { 1, shades[3] } })
		local shine = Kit.frame({ Name = "Shine", Position = UDim2.new(0, 8, 0, 4), Size = UDim2.new(1, -16, 0.28, 0), BackgroundColor3 = WHITE, ZIndex = z + 1, Parent = plate })
		corner(shine, 16)
		local fade = Instance.new("UIGradient")
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new(0.45, 1)
		fade.Parent = shine
	end
	if state == "current" then
		-- Yours: a white ring and its gold light, a YOU tab, a size up.
		local whiteRing = Kit.frame({ Name = "WhiteRing", Position = UDim2.fromOffset(-7, -7), Size = UDim2.new(1, 14, 1, 14), ZIndex = z, Parent = holder })
		corner(whiteRing, 26)
		Kit.stroke(whiteRing, WHITE, 5)
		Foil.halo(whiteRing, 26, F.halo, z)
		local you = Kit.tag({ Name = "You", Text = "YOU", Color = "pink", Font = Theme.fontDisplay, TextSize = p.name - 2, Height = p.name + 10, PadX = 14, StrokeThickness = 3, ZIndex = z + 8, Parent = holder })
		you.AnchorPoint = Vector2.new(0.5, 0.5)
		you.Position = UDim2.new(0.5, 0, 0, 0)
	elseif state == "next" then
		local flag = Kit.tag({ Name = "Next", Text = "NEXT", Color = "gold", Font = Theme.fontDisplay, TextSize = p.name - 2, Height = p.name + 10, PadX = 14, StrokeThickness = 3, ZIndex = z + 8, Parent = holder })
		flag.AnchorPoint = Vector2.new(0.5, 0.5)
		flag.Position = UDim2.new(0.5, 0, 0, 0)
	end
	local emblemY = size.Y * 0.3
	local emblem = Kit.icon(emblemOf(index), { Name = "Emblem", Size = p.emblem, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(centreX, emblemY), Rotation = -6, ZIndex = z + 3, Parent = plate })
	if state == "next" then
		emblem.ImageColor3 = Color3.fromRGB(196, 192, 220)
		Kit.icon("locked", { Name = "Padlock", Size = 40, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(centreX + 30, emblemY + 26), Rotation = 10, ZIndex = z + 4, Parent = plate })
	elseif state == "earned" then
		Kit.icon("check", { Name = "Seal", Size = 38, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 0, 10), Rotation = 8, ZIndex = z + 6, Parent = holder })
	end
	fittedName({ Name = "Name", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(centreX, size.Y * 0.55), Size = UDim2.fromOffset(size.X - 14, p.name * 2 + 2), Text = string.upper(rank.name), Max = p.name, Min = p.nameMin, Color = WHITE, Stroke = 3, ZIndex = z + 4, Parent = plate })
	local needText
	if index == 1 then
		needText = "WHERE YOU START"
	elseif state == "next" then
		needText = "EARN " .. string.upper(Format.number(rank.need))
	else
		needText = bonusText(index)
	end
	local need = Kit.label({ Name = "Need", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(centreX, size.Y - 14 - p.need), Size = UDim2.fromOffset(size.X - 12, p.need + 4), Font = Theme.fontUI, Text = needText, TextSize = p.need, TextColor3 = state == "next" and GOLD[2] or WHITE, Stroke = 2.5, ZIndex = z + 4, Parent = plate })
	need.TextScaled = true
	Kit.make("UITextSizeConstraint", { MaxTextSize = p.need, MinTextSize = 12, Parent = need })
	Kit.label({ Name = "Number", Position = UDim2.fromOffset(10, 6), Size = UDim2.fromOffset(30, p.number + 4), Font = Theme.fontDisplay, Text = tostring(index), TextSize = p.number, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Stroke = 2, ZIndex = z + 5, Parent = plate })
	return holder
end

-- ---- the window -----------------------------------------------------------------------------------------

local VIEW
local shownIndex = nil -- the title the open build was made for

local function build(ctx)
	local layout = ctx.compact and LAYOUTS.compact or LAYOUTS.wide
	local h, pr, p = layout.hero, layout.progress, layout.path
	local z = ctx.z
	local index, progress, total = standing()
	shownIndex = index
	local nextRank = RANKS[index + 1]
	local inside = ctx.inside

	-- The hero row.
	yourCard(ctx, h, index)
	local _, nextHalo = nextCard(ctx, h, index)
	local midLeft = h.leftX + h.card.X
	local midWidth = h.rightX - midLeft
	local middle = Kit.frame({ Name = "Progress", Position = UDim2.fromOffset(midLeft, pr.y), Size = UDim2.fromOffset(midWidth, h.card.Y), ZIndex = z + 4, Parent = ctx.face })
	local percent = Kit.label({ Name = "Percent", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(1, 0, 0, pr.percent + 6), Font = Theme.fontDisplay, Text = "", TextSize = pr.percent, TextColor3 = GOLD[2], Stroke = 4, ZIndex = z + 6, Parent = middle })
	local gold = Instance.new("UIGradient")
	gold.Rotation = 90
	gold.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, GOLD[1]), ColorSequenceKeypoint.new(0.5, F.multiplier), ColorSequenceKeypoint.new(1, GOLD[3]) })
	gold.Parent = percent
	-- Chevrons from your card toward the next one.
	local chevrons = Kit.frame({ Name = "Chevrons", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, pr.percent + 8), Size = UDim2.fromOffset(pr.chevron * 2.2, pr.chevron), ZIndex = z + 6, Parent = middle })
	for i, transparency in { 0.55, 0.3, 0 } do
		local arrow = Kit.icon("arrow", { Size = pr.chevron, Position = UDim2.fromOffset((i - 1) * pr.chevron * 0.6, 0), Color = GOLD[2], ZIndex = z + 6 + i, Parent = chevrons })
		arrow.ImageTransparency = transparency
	end
	local barTop = pr.percent + 8 + pr.chevron + 10
	local setBar = Foil.requirement({ Position = UDim2.fromOffset(math.floor((midWidth - pr.bar.X) / 2 + 10), barTop), Size = pr.bar, TextSize = pr.barText, ZIndex = z + 6, Parent = middle })
	local caption = Kit.label({ Name = "Caption", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 10, 0, barTop + pr.bar.Y + 8), Size = UDim2.new(1, 0, 0, pr.caption + 4), Font = Theme.fontUI, Text = "", TextSize = pr.caption, TextColor3 = F.label, Stroke = 2, ZIndex = z + 6, Parent = middle })

	-- The path.
	local count = #RANKS
	local cardW, gap = p.card.X, p.gap
	local stripWidth = inside.X - 2 * p.sides
	local trackHeight = p.track
	local canvasWidth = count * cardW + (count - 1) * gap + 40
	local strip = Kit.make("ScrollingFrame", {
		Name = "Path",
		Position = UDim2.fromOffset(p.sides, p.y - 22),
		Size = UDim2.fromOffset(stripWidth, p.card.Y + 22 + 30 + trackHeight + 10),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.fromOffset(canvasWidth, 0),
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 0,
		ScrollBarImageTransparency = 1, -- (a thickness of 0 still drew a hairline under the path)
		ElasticBehavior = Enum.ElasticBehavior.Never,
		ClipsDescendants = true,
		ZIndex = z + 4,
		Parent = ctx.face,
	})
	local row = Kit.frame({ Name = "Cards", Position = UDim2.fromOffset(20, 22), Size = UDim2.new(0, canvasWidth - 40, 0, p.card.Y + 30), ZIndex = z + 4, Parent = strip })
	-- The track under the cards: filled to your card, and on toward the next as far as you are.
	local trackY = p.card.Y + 14 + 14
	local function centreOf(i: number): number
		return (i - 1) * (cardW + gap) + cardW / 2
	end
	local track = Kit.frame({ Name = "Track", Position = UDim2.fromOffset(centreOf(1), trackY), Size = UDim2.fromOffset(centreOf(count) - centreOf(1), trackHeight), BackgroundColor3 = F.well, ZIndex = z + 4, Parent = row })
	corner(track, UDim.new(0.5, 0))
	Kit.stroke(track, INK, 3)
	local trackFill = Kit.frame({ Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, ZIndex = z + 5, Parent = track })
	corner(trackFill, UDim.new(0.5, 0))
	gradient(trackFill, { { 0, GOLD[1] }, { 0.5, GOLD[2] }, { 1, GOLD[3] } })
	local cards = {}
	for i = 1, count do
		local state = i < index and "earned" or (i == index and "current" or (i == index + 1 and "next" or "mystery"))
		cards[i] = titleCard(row, p, i, state, (i - 1) * (cardW + gap), z + 5)
		-- Its stop on the track.
		local node = Kit.frame({ Name = "Node" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(centreOf(i), trackY + trackHeight / 2), Size = UDim2.fromOffset(i == index and 30 or 22, i == index and 30 or 22), BackgroundColor3 = i <= index and GOLD[2] or (i == index + 1 and WHITE or F.slot), ZIndex = z + 6, Parent = row })
		corner(node, UDim.new(0.5, 0))
		Kit.stroke(node, INK, 3)
	end
	local filled = centreOf(index) - centreOf(1) + (nextRank and progress * (cardW + gap) or 0)
	trackFill.Size = UDim2.fromScale(math.clamp(filled / math.max(1, centreOf(count) - centreOf(1)), 0, 1), 1)

	-- Where the path rests: your card in the middle (the start and the end hold at the edges).
	local maxScroll = math.max(0, canvasWidth - stripWidth)
	local function scrollFor(i: number): number
		return math.clamp(20 + centreOf(i) - stripWidth / 2, 0, maxScroll)
	end
	local scrollTween
	local function scrollTo(x: number, animate: boolean)
		x = math.clamp(x, 0, maxScroll)
		if scrollTween then
			scrollTween:Cancel()
		end
		if animate and not Motion.reduced() then
			scrollTween = ctx.loop(Motion.tween(strip, Motion.carouselStep, { CanvasPosition = Vector2.new(x, 0) }))
		else
			strip.CanvasPosition = Vector2.new(x, 0)
		end
	end
	local function step(cardsBy: number)
		scrollTo(strip.CanvasPosition.X + cardsBy * (cardW + gap), true)
	end
	local arrowY = p.y + p.card.Y / 2
	local pad = Windows.gamepad()
	local leftArrow, leftGlyph = Windows.arrow(ctx.face, "PathLeft", Vector2.new(p.sides / 2, arrowY), p.arrow, p.lip, p.arrowIcon, true, z + 8, function()
		step(-3)
	end, 15)
	local rightArrow, rightGlyph = Windows.arrow(ctx.face, "PathRight", Vector2.new(inside.X - p.sides / 2, arrowY), p.arrow, p.lip, p.arrowIcon, false, z + 8, function()
		step(3)
	end, 15)
	leftGlyph.Visible = pad
	rightGlyph.Visible = pad

	-- The opening: the path slides to your card and the cards rise in from left to right; yours last, with
	-- a pop. Reduced: all of it simply there.
	local start = scrollFor(index)
	if Motion.reduced() then
		strip.CanvasPosition = Vector2.new(start, 0)
	else
		strip.CanvasPosition = Vector2.new(math.max(0, start - 3 * (cardW + gap)), 0)
		scrollTo(start, true)
		for i, card in cards do
			local rest = card.Position
			card.Position = rest + UDim2.fromOffset(0, Motion.dealIn.rise + 8)
			task.delay(math.min(Motion.dealIn.within, (i - 1) * Motion.dealIn.stagger), function()
				if card.Parent then
					ctx.loop(Motion.tween(card, Motion.dealIn, { Position = rest }))
				end
			end)
		end
		task.delay(Motion.dealIn.within + 0.15, function()
			if cards[index] and cards[index].Parent then
				Kit.pop(cards[index], 0.08, 0.4)
			end
		end)
	end

	-- The line at the bottom.
	local n = layout.note
	local note = Kit.text({ Name = "Note", Position = UDim2.fromOffset(40, n.y), Size = UDim2.new(1, -80, 0, n.text * 2 + 6), Font = Theme.fontUI, Text = string.format(NOTE, math.floor(Config.RANK_POWER_BONUS * 100 + 0.5)), TextSize = n.text, TextColor3 = F.label, TextWrapped = true, ZIndex = z + 4, Parent = ctx.face })
	Kit.textStroke(note, INK, 1.5)

	local content = {}
	function content.refresh()
		local nowIndex, nowProgress, nowTotal = standing()
		if nowIndex ~= shownIndex then
			-- A new title while the window is open: build it again on the new one.
			task.defer(ctx.rebuild)
			return
		end
		if nextRank then
			percent.Text = string.format("%d%%", math.floor(nowProgress * 100))
			setBar(nowProgress, string.format("%s / %s", string.upper(Format.number(nowTotal)), string.upper(Format.number(nextRank.need))))
			caption.Text = "ALL-TIME HUSS POWER"
		else
			percent.Text = "MAX!"
			setBar(1, "EVERY TITLE EARNED")
			caption.Text = string.upper(Format.number(nowTotal)) .. " ALL-TIME"
		end
		local nowFilled = centreOf(nowIndex) - centreOf(1) + (nextRank and nowProgress * (cardW + gap) or 0)
		trackFill.Size = UDim2.fromScale(math.clamp(nowFilled / math.max(1, centreOf(count) - centreOf(1)), 0, 1), 1)
		local gamepad = Windows.gamepad()
		leftGlyph.Visible = gamepad
		rightGlyph.Visible = gamepad
	end
	-- The gamepad: the bumpers move the path three cards, left and right one.
	function content.bumper(direction: number)
		step(3 * direction)
	end
	function content.nudge(direction: number): boolean
		step(direction)
		return true
	end
	-- Breathing: the next card's light while the window is open (none when reduced).
	if not Motion.reduced() and nextHalo then
		for _, stroke in nextHalo do
			local breath = TweenService:Create(stroke, TweenInfo.new(Motion.idle.ringBreath / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = Foil.HALO.breath })
			breath:Play()
			ctx.loop(breath)
		end
	end
	function content.info(): string
		local i, pg, tot = standing()
		local nr = RANKS[i + 1]
		local states = {}
		for k, card in cards do
			table.insert(states, string.sub(card:GetAttribute("State"), 1, 1))
		end
		return string.format("titles: %s (%d of %d) | all-time %s | %s | path %s | scroll %d of %d", string.upper(RANKS[i].name), i, #RANKS, Format.number(tot), nr and string.format("%d%% to %s (needs %s)", math.floor(pg * 100), string.upper(nr.name), Format.number(nr.need)) or "top title", table.concat(states), math.floor(strip.CanvasPosition.X), math.floor(maxScroll))
	end
	return content
end

VIEW = {
	name = "TitlesWindow",
	title = "TITLES",
	icon = "trophy",
	color = "gold",
	part = Foil,
	layouts = LAYOUTS,
	build = build,
}
TitlesWindow.view = VIEW

function TitlesWindow.info(): string
	if GlazeScreen.current ~= VIEW then
		return "closed"
	end
	return GlazeScreen.info()
end

function TitlesWindow.init()
	Panels.registerWindow("titles", {
		looks = { glaze = true },
		backdrop = Theme.foil.backdrop,
		open = function(parent)
			GlazeScreen.open(VIEW, parent)
		end,
		close = function()
			return GlazeScreen.close()
		end,
		refresh = GlazeScreen.refresh,
	})
	-- The HUD's power and title module opens it (and closes it again).
	Hud.onTitles = function()
		Panels.toggle("titles")
	end
	-- What the window shows follows the all-time total while it is open.
	State.changed("totalPower"):Connect(function()
		if GlazeScreen.current == VIEW then
			GlazeScreen.refresh()
		end
	end)
end

return TitlesWindow
