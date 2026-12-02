-- The visual language of the interface ("Courtside Candy", chosen 2026-11-24; see the vault's
-- UI Design System note). Bright, chunky and toy-like against a dark night town: royal-blue
-- panels, cream cards, basketball-orange headers, and every shape, word and icon drawn with one
-- thick ink outline. Colour carries meaning (Theme.palette): cyan is HUSS Energy, gold is HUSS
-- Power, orange is HUSSing, pink is the party and showing off, green is buy / yours, red is
-- LOCK IN and warnings, purple is moves, blue is navigation.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Shared.Signal)

local Theme = {}

-- The look: "classic" (Courtside Candy as it shipped on the earlier branches, kept as the
-- fallback) or "glaze" (UI Overhaul 2.0: the same palette in a glossier, chunkier material; vault:
-- UI Overhaul 2). Components read it when they are built, so a change only shows on what is built
-- after it: Theme.setLook fires lookChanged, and the HUD and an open window build themselves again.
export type Look = "classic" | "glaze"
Theme.look = "glaze" :: Look
Theme.lookChanged = Signal.new()
-- The UI lab: a Studio session can start in the classic look (Workspace attribute LabStartLook =
-- "classic", set in the lab before a playtest and never saved), to compare it with a switch back to it.
if game:GetService("RunService"):IsStudio() and workspace:GetAttribute("LabStartLook") == "classic" then
	Theme.look = "classic"
end

function Theme.setLook(look: string): Look
	if (look == "classic" or look == "glaze") and look ~= Theme.look then
		Theme.look = look :: Look
		Theme.lookChanged:Fire(look)
	end
	return Theme.look
end

function Theme.isGlaze(): boolean
	return Theme.look == "glaze"
end

-- One outline colour for everything: a near-black violet, so outlines read as ink, not as grey.
Theme.ink = Color3.fromRGB(27, 16, 53)

-- Type. Display: titles, banners, the HUSS itself (all caps, heavy, comic). UI: numbers, buttons
-- and labels (heavy and rounded). Body: sentences, which have to stay readable small.
Theme.fontDisplay = Enum.Font.LuckiestGuy
Theme.fontUI = Enum.Font.FredokaOne
Theme.fontBody = Enum.Font.GothamBold
Theme.fontBodyHeavy = Enum.Font.GothamBlack
-- Older names, still used across the UI.
Theme.font = Theme.fontUI
Theme.fontNumber = Theme.fontUI
Theme.fontComic = Theme.fontDisplay

local rgb = Color3.fromRGB

-- Every colour the components are drawn in, as { light, base, dark, lip }: a face runs from light
-- (top) through base to dark (bottom), and sits on a lip of the last colour.
Theme.palette = {
	green = { rgb(166, 255, 106), rgb(70, 214, 46), rgb(34, 165, 42), rgb(17, 107, 31) },
	orange = { rgb(255, 207, 107), rgb(255, 138, 31), rgb(242, 92, 0), rgb(156, 52, 0) },
	pink = { rgb(255, 156, 224), rgb(255, 63, 174), rgb(212, 22, 134), rgb(134, 9, 79) },
	grey = { rgb(191, 196, 220), rgb(138, 144, 174), rgb(107, 113, 146), rgb(63, 68, 98) },
	blue = { rgb(143, 216, 255), rgb(47, 157, 255), rgb(26, 107, 224), rgb(12, 58, 138) },
	purple = { rgb(207, 164, 255), rgb(139, 77, 255), rgb(98, 39, 214), rgb(52, 18, 127) },
	red = { rgb(255, 154, 154), rgb(255, 59, 79), rgb(209, 22, 47), rgb(125, 10, 27) },
	gold = { rgb(255, 243, 160), rgb(255, 200, 31), rgb(243, 154, 0), rgb(138, 79, 0) },
	cyan = { rgb(168, 246, 255), rgb(51, 214, 255), rgb(29, 143, 255), rgb(12, 70, 150) },
	navy = { rgb(66, 80, 168), rgb(46, 57, 132), rgb(31, 39, 102), rgb(17, 21, 58) },
	cream = { rgb(255, 252, 244), rgb(255, 244, 222), rgb(255, 234, 200), rgb(214, 172, 120) },
}

-- Surfaces.
Theme.surface = {
	panel = { rgb(64, 130, 255), rgb(36, 82, 222), rgb(24, 56, 170) }, -- a window's body
	panelDeep = rgb(16, 36, 118), -- wells inside a panel (toolbars, empty slots)
	card = { rgb(255, 251, 242), rgb(255, 236, 204) }, -- an item card
	cardLip = rgb(214, 172, 120),
	trough = rgb(14, 10, 34), -- behind a meter's fill
	dim = rgb(8, 5, 20), -- behind a window
}

-- Text colours on the light cards.
Theme.textDark = rgb(27, 16, 53)
Theme.textSoft = rgb(96, 84, 128)
Theme.good = rgb(19, 138, 39) -- "+gain" on a card

-- Sizes in the HUD's design space (1280 x 720, scaled to the screen; see Hud.luau).
Theme.stroke = 4 -- outline on panels, buttons and cards
Theme.strokeSmall = 3 -- on chips, pills and small buttons
Theme.radius = 18
Theme.radiusPanel = 28

-- The colours the rest of the code names, kept for the screens that have not moved over. They now
-- point at the palette above.
Theme.colors = {
	bg = rgb(16, 36, 118),
	panel = rgb(36, 82, 222),
	panelLight = rgb(64, 130, 255),
	panelLighter = rgb(110, 165, 255),
	stroke = Theme.ink,
	text = rgb(255, 255, 255),
	sub = rgb(214, 226, 255),
	energy = rgb(51, 214, 255),
	energyDark = rgb(29, 143, 255),
	power = rgb(255, 200, 31),
	orange = rgb(255, 138, 31),
	orangeDark = rgb(242, 92, 0),
	pink = rgb(255, 63, 174),
	purple = rgb(139, 77, 255),
	green = rgb(70, 214, 46),
	greenDark = rgb(34, 165, 42),
	red = rgb(255, 59, 79),
	disabled = rgb(138, 144, 174),
	robux = rgb(70, 214, 46),
}

-- The palette a colour belongs to: older call sites pass a Color3, the components want a name.
local BY_COLOR = {}
for name, key in { green = "green", greenDark = "green", orange = "orange", orangeDark = "orange", pink = "pink", purple = "purple", red = "red", power = "gold", energy = "cyan", energyDark = "blue", disabled = "grey", robux = "green", panel = "blue", panelLight = "blue" } do
	BY_COLOR[Theme.colors[name]:ToHex()] = key
end
function Theme.paletteOf(color): { Color3 }
	if type(color) == "string" then
		return Theme.palette[color] or Theme.palette.orange
	end
	if typeof(color) ~= "Color3" then
		return Theme.palette.orange
	end
	local known = BY_COLOR[color:ToHex()]
	if known then
		return Theme.palette[known]
	end
	-- Any other colour: build the four shades from it.
	local white, black = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	return { color:Lerp(white, 0.45), color, color:Lerp(black, 0.18), color:Lerp(black, 0.55) }
end

-- ---- Glaze -----------------------------------------------------------------------------------------
-- The Glaze candy material, copied from the design's token file (assets/ui/reference/ui2/tokens.json,
-- `material`), which stays as the record of what was asked for; from here on this table is the
-- authority. Design pixels. In the engine a button's ink outline is drawn OUTSIDE its rectangle and
-- its lip is INSIDE it (Kit.chunky).
Theme.glaze = {
	outline = 4, -- buttons, capsules, the energy bar
	outlineHeavy = 5, -- HUSS
	outlineSmall = 3, -- chips, tabs, badges
	faceMid = 0.52, -- where the face's gradient reaches the palette's base colour
	-- A white band across the top of a face, fading downwards.
	gloss = { insetSides = 7, insetTop = 3, height = 0.36, transparencyTop = 0.28, transparencyBottom = 0.95 },
	-- A thin light line just inside the top edge: the edge catching the light.
	rimLine = { thickness = 3, transparency = 0.4, top = 2 },
	-- A dark band along the bottom of the face, inside it.
	bottomShade = { thickness = 6, transparency = 0.87 },
	lip = { nav = 10, tile = 10, showOff = 11, huss = 13, cta = 11, small = 8, window = 12, capsule = 9, badge = 7 },
	radius = { nav = 20, tile = 22, showOff = 30, cta = 22 },
	-- One dark slab under a button, no outline. (The prototype's colour: a deep violet, not black.)
	shadow = { drop = 6, inset = 2, transparency = 0.72, color = rgb(8, 4, 30) },
	-- Icons break out of their buttons by at most `maxOverflow`, tilted a little.
	icons = { maxOverflow = 6, tilt = -5 },
	-- A notification bubble at a desktop menu button's 88 (Andrew, 2026-11-25: the 26 one was an app's dot,
	-- not a simulator's): the red with an ink outline and a white ring round it, a white highlight in its top,
	-- a dark drop under it. A bubble that says something waits to be claimed (`claim`) pings now and then:
	-- it swells to pulseScale and a red ring leaves it, every pulseEvery seconds; a count of things you can
	-- buy keeps still. Neither moves with REDUCE EFFECTS.
	dot = { size = 40, ring = 3, font = 26, tilt = 8, drop = 4, gloss = 0.3, min = 28, pulseEvery = 2.6, pulseScale = 1.16, ping = 1.9 },
	-- HUSS's face: the reference lights it with a round highlight; on a straight ramp that light would
	-- wash out the whole top, so the ramp starts lower (the engine prototype's value) and the gloss
	-- band gives the highlight.
	hussTop = rgb(255, 200, 90),
}

-- The Glaze HUD's own proportions, from the reference board and the engine prototype (vault: UI
-- Overhaul 2), at the desktop canvas; Layout.GLAZE_SIZES has the sizes per device class.
--   power    the HUSS Power capsule: plate height and corners, the bolt (size, centre, tilt), the
--            value's size, the gold ring inside the face, the value's paddings
--   rank     the rank pill: height, lip, the trophy (size, centre), paddings, label size
--   badge    a boost badge at 44: corners, icon share, gloss, the value tab's height and text, and
--            how far the timer tab hangs under the badge (the right edge's fit counts it)
--   energy   the energy bar's icon, as a share of the bar's height
--   caption  the gold and cyan caption tabs (HUSS POWER, HUSS ENERGY)
--   insides  how a menu button or tile lays out its icon and label, measured on the reference at the
--            height `reference`: stacked (icon over label), wide (icon then label), rewards (two cells,
--            icon, label and a note under it); `minLip` is the least lip at any size
Theme.glaze.hud = {
	-- 2026-11-25 (Andrew: the power and the title were two tiny strips): the counter larger, and under it
	-- the title plate, one button with it (status). Before: height 56, text 34, the rank a 30 pill at 15.
	power = { height = 64, radius = 26, icon = 90, iconCentre = Vector2.new(24, 30), iconTilt = -8, text = 46, ring = rgb(255, 211, 77), ringInset = 3, padLeft = 80, padRight = 30, minWidth = 210 },
	-- The title plate: the trophy breaking out of its left end, the title you hold (its colour) and how far
	-- you are, the bar to the next title with that title's name in it, the gold knob that says it opens.
	--   gap: from the counter's lip to the plate; name / next: the two names' largest sizes (they shrink to
	--   fit, never under nameMin / nextMin); bar: the bar's height and text; knob: the round end's size.
	title = { width = 470, height = 84, lip = 9, radius = 24, gap = 14, trophy = 66, trophyCentre = Vector2.new(20, 22), trophyTilt = -10, padLeft = 64, padRight = 40, padTop = 7, name = 28, nameMin = 19, percent = 24, bar = 28, barText = 20, nextMin = 15, knob = 44, knobIcon = 28 },
	-- The module's other forms, for phones (the mobile pass, 2026-11-25; Layout.PHONE_DESIGNS): what each changes
	-- of power, title and caption above, and how the two plates stand (arrange):
	--   stack    the counter centred over the plate (the desktop's)
	--   left     the counter over the plate, both against the left edge
	--   row      the counter, then the plate, side by side (gap between them)
	-- percentInBar: the per cent is written in the bar, at its left end, so the title's name has the plate's width.
	forms = {
		crest = {
			arrange = "stack",
			power = { height = 54, radius = 23, icon = 74, iconCentre = Vector2.new(18, 25), text = 38, padLeft = 64, padRight = 24, minWidth = 170 },
			-- 340 wide (first built at 310): the next title's longest names keep the bar text at its size.
			title = { width = 340, height = 78, lip = 8, radius = 22, gap = 10, trophy = 58, trophyCentre = Vector2.new(15, 19), padLeft = 56, padRight = 32, padTop = 6, name = 28, nameMin = 19, bar = 28, barText = 18, nextMin = 13, knob = 40, knobIcon = 26, percentInBar = true },
			caption = { height = 21, text = 14 },
		},
		rail = {
			arrange = "row",
			gap = 24,
			power = { height = 64, radius = 24, icon = 78, iconCentre = Vector2.new(17, 28), text = 38, padLeft = 62, padRight = 22, minWidth = 170 },
			title = { width = 320, height = 72, lip = 7, radius = 22, trophy = 56, trophyCentre = Vector2.new(13, 19), padLeft = 50, padRight = 30, padTop = 5, name = 26, nameMin = 18, percent = 21, bar = 24, barText = 17, nextMin = 13, knob = 38, knobIcon = 24 },
			caption = { height = 20, text = 13 },
		},
		-- B Rail V2's title bar: the plate alone (arrange "plate": the counter has a place of its own, Theme.glaze.hud.
		-- counter), in the top bar band. Without the counter beside it, it is a size up from B Rail's on every line; its
		-- width is the band's room up to the boosts and the goal card, at most `width` (Hud.rescale: Hud.railWidth).
		titlebar = {
			arrange = "plate",
			title = { width = 400, height = 74, lip = 8, radius = 22, trophy = 62, trophyCentre = Vector2.new(15, 21), padLeft = 58, padRight = 34, padTop = 5, name = 28, nameMin = 19, percent = 23, bar = 26, barText = 18, nextMin = 13, knob = 40, knobIcon = 26 },
		},
		-- The title plate alone at its desktop size (the lab's `power side`: the counter stands above UPGRADES).
		plate = { arrange = "plate" },
		profile = {
			arrange = "left",
			power = { height = 56, radius = 24, icon = 78, iconCentre = Vector2.new(19, 26), text = 40, padLeft = 68, padRight = 26, minWidth = 180 },
			title = { width = 340, height = 80, lip = 8, radius = 22, gap = 10, trophy = 60, trophyCentre = Vector2.new(16, 20), padLeft = 58, padRight = 34, padTop = 6, name = 27, nameMin = 19, bar = 26, barText = 17, nextMin = 13, knob = 40, knobIcon = 26, percentInBar = true },
			caption = { height = 21, text = 14 },
		},
	},
	-- The HUSS Power counter on its own (B Rail V2: above UPGRADES on a phone): the capsule of `power` made for the right
	-- edge, its bolt breaking out of the left end, HUSS POWER on a gold tab across its bottom edge. 46 tall, its number a
	-- 32 (about 21 points on a phone): what the right edge has room for under the goal card on a phone with a home bar.
	counter = { height = 46, radius = 20, icon = 60, iconCentre = Vector2.new(12, 22), iconTilt = -8, text = 32, ring = rgb(255, 211, 77), ringInset = 3, padLeft = 52, padRight = 18, minWidth = 140, caption = { height = 19, text = 12 } },
	-- The same on a desktop (Layout.POWER_PLACES side: the UI lab's `power side`), nearly the module's own counter.
	counterWide = { height = 58, radius = 24, icon = 82, iconCentre = Vector2.new(20, 27), iconTilt = -8, text = 42, ring = rgb(255, 211, 77), ringInset = 3, padLeft = 72, padRight = 26, minWidth = 196, caption = { height = 23, text = 15 } },
	-- The power and title module keeps the bolt that breaks out of the counter's top at least this far from the
	-- screen's top edge (design pixels): on a desktop its 16 margin is less than the bolt stands out, and the bolt was
	-- cut (Andrew, 2026-11-30). Hud: mobile.topRoom.
	boltClear = 6,
	-- AUTO on the energy bar's right end while Auto HUSS is filling it (Hud: mobile.auto): the tab's own sizes are the
	-- HUSS ENERGY tab's a little smaller; pop: how far it swells on each automatic HUSS.
	-- every: the least time between two of its numbers (and swells), which carry what arrived in between.
	auto = { height = 28, text = 17, padX = 12, inset = 18, pop = 0.16, every = 0.6 },
	-- What waits on a one-cell menu button (REWARDS since 2026-11-30): a tab hanging from the middle of its bottom
	-- edge, `hang` of it under the button, at a button `reference` tall; never smaller than textMin.
	-- (Andrew, 2026-12-01: CLAIM! stays large and readable: 18 on a desktop's button, never under 15.)
	noteTab = { reference = 88, height = 28, text = 18, textMin = 15, padX = 9, hang = 13 },
	rank = { height = 30, lip = Theme.glaze.lip.badge, icon = 40, iconCentre = Vector2.new(14, 8), padLeft = 38, padRight = 12, text = 15 },
	-- Boost badges: the value and the timer tabs a size up (2026-11-25: 15 / 11 before).
	badge = { radius = 14, icon = 38 / 44, gloss = 0.6, tab = 19, tabText = 14, hang = 19 / 2 + 6, timerDrop = 5, tipHeight = 26 },
	-- The energy bar: the cloud's size as a share of the bar's height (at most iconMax), and HUSS ENERGY on
	-- a tab standing on the bar's top edge, `overlap` of it over the outline. Charging, the bar's body is a
	-- little see-through (glass: the trough, its lip and shadow; fillGlass: the fill); full, it is solid.
	energy = { icon = 80 / 44, iconMax = 100, label = { height = 32, text = 21, overlap = 10, padX = 14 }, glass = 0.3, fillGlass = 0.14, solidTime = 0.35 },
	caption = { height = 24, text = 16, heightShare = 0.36, textShare = 0.25 }, -- shares: of the energy bar's height
	insides = {
		minLip = 6,
		stacked = { reference = 88, pad = 6, label = 17, minPad = 4 },
		wide = { reference = 78, left = 4, gap = 6, right = 18, tiltExtra = -1, labelPad = 8 },
		-- (alone: the label's size while the button has no note, where the device class sets none: Layout wideAlone.)
		rewards = { reference = 88, left = 4, gap = 8, right = 10, labelPad = 4, noteText = 14, noteGap = 2, notePad = 6, label = 21, alone = 30, iconShare = 0.73 },
	},
}

-- Palettes the Glaze look adds or replaces (tokens.json, `palettesAdded`): { light, base, dark, lip }.
Theme.glazePalette = {
	gold = { rgb(255, 247, 176), rgb(255, 210, 63), rgb(242, 165, 22), rgb(138, 79, 0) },
	-- A selected tab (a white plate with ink text) and a switch's knob.
	white = { rgb(255, 255, 255), rgb(246, 246, 252), rgb(222, 224, 238), rgb(138, 143, 176) },
}

-- Palettes whose plates are light enough for ink text (no outline); on the others text is white and
-- outlined (tokens.json, `type.rules`).
Theme.lightPlates = { gold = true, cyan = true, cream = true, green = true }

-- ---- Foil ------------------------------------------------------------------------------------------
-- The Foil mode (UI Overhaul 2.0): collectibles on a dark indigo showcase lit from above. Its colours,
-- copied from tokens.json (`palettesAdded`, `collection`), which stays as the record; the sizes of its
-- parts are in Foil.luau (the kit's Foil parts) and the collection's layout in BallCollection.luau.
local hex = Color3.fromHex
Theme.foil = {
	window = { centre = hex("#3A2A9C"), mid = hex("#2A1C7C"), edge = hex("#170E4A"), lip = hex("#0E0834") },
	spotlight = hex("#D6C8FF"),
	-- The dim behind a Foil window: the board's (8, 5, 20 at 66%), deeper than the other windows'.
	backdrop = { color = rgb(8, 5, 20), transparency = 0.34 },
	well = hex("#120A3C"), -- the meter's trough, the comparison line's plate
	plate = hex("#150D44"),
	greyPlate = { hex("#5B5F86"), hex("#3B3F63") }, -- a plate that is waiting (LOCK IN not yet)
	hairline = hex("#FFD23F"),
	label = hex("#D9CEFF"), -- COLLECTION, the grid key's glyph
	hint = hex("#C9BFFF"),
	compare = hex("#E6DEFF"),
	better = hex("#9DFF7A"), -- the multiplier you would get; the next slot's breath
	refusal = hex("#FFB3B3"), -- the server's "not yet" on the comparison line
	multiplier = hex("#FFE14A"),
	multiplierLocked = hex("#D2D6EE"),
	ledge = { top = hex("#8F7CFF"), bottom = hex("#4A3AB8"), lip = hex("#1C1262") },
	key = { top = hex("#4A3CB8"), bottom = hex("#2A1F86"), lip = hex("#140C46") },
	slot = hex("#2B2176"),
	inHandRing = hex("#6FE3FF"),
	halo = hex("#FFD65A"), -- the light round the picked card (tokens: gold at 50%, blurred)
	-- The state strips (tokens.json `palettesAdded.stateStrip`): a fill (a palette name or two colours)
	-- and the text's colour; `outlined` text is white with its ink outline.
	strips = {
		owned = { fill = { hex("#FFFFFF"), hex("#FFFFFF") }, text = hex("#138A27"), icon = "check" },
		inHand = { palette = "blue", text = Color3.new(1, 1, 1), outlined = true },
		nextAffordable = { palette = "green", text = Color3.new(1, 1, 1), outlined = true, icon = "power" },
		nextNotYet = { fill = { hex("#5567CF"), hex("#27317E") }, text = hex("#DFE5FF"), icon = "power" },
		locked = { fill = { hex("#1D2250"), hex("#1D2250") }, text = hex("#C3C9EE"), icon = "locked" },
		featuredNext = { palette = "gold", text = Theme.ink, display = true },
	},
	-- A locked item keeps its own colours, mixed toward slate (tokens.json `lockedCard`): how much of
	-- its own colour each stop keeps, and the picture's tint (the engine cannot desaturate an image:
	-- the tint darkens it toward slate instead).
	slate = { hex("#8A90B4"), hex("#5D638A"), hex("#363A5C") },
	lockedKeep = { 0.66, 0.62, 0.58 },
	lockedWindow = { hex("#5A6090"), hex("#333866") },
	lockedArt = Color3.fromRGB(196, 198, 214),
	-- Each ball's card frame (tokens.json `palettesAdded.ballFrames`), by ball id: light, base, dark,
	-- lip, the art window's inner and outer colour.
	balls = {
		{ hex("#F6CFA8"), hex("#CF8A58"), hex("#93522A"), hex("#5B2F12"), hex("#FFF1E0"), hex("#F0C49C") },
		{ hex("#FFD9A6"), hex("#FF9434"), hex("#DC5C00"), hex("#8A3600"), hex("#FFF3E0"), hex("#FFCF94") },
		{ hex("#FFE6C0"), hex("#F0A556"), hex("#B46A22"), hex("#6E3B0C"), hex("#FFF6E6"), hex("#FFDAA8") },
		{ hex("#FFFFFF"), hex("#C9D3EA"), hex("#8090B8"), hex("#465078"), hex("#FFFFFF"), hex("#D2DBF0") },
		{ hex("#FFFBC8"), hex("#FFD640"), hex("#E69C00"), hex("#8A5A00"), hex("#FFFBE0"), hex("#FFE074") },
		{ hex("#FFC878"), hex("#FF6E2E"), hex("#C62410"), hex("#7A0F06"), hex("#FFF0D8"), hex("#FFAE6C") },
		{ hex("#F4FEFF"), hex("#A2E7FF"), hex("#3E98EE"), hex("#1C5AA8"), hex("#FFFFFF"), hex("#C4F0FF") },
		{ hex("#FFD6FF"), hex("#EA62FF"), hex("#8E22D4"), hex("#52108A"), hex("#FFF0FF"), hex("#F2B4FF") },
		{ hex("#BFAAFF"), hex("#6038D2"), hex("#2C167C"), hex("#170A4A"), hex("#ECE4FF"), hex("#A08CEE") },
		{ hex("#8A76B4"), hex("#3A2860"), hex("#150A2A"), hex("#000000"), hex("#DCD2F6"), hex("#7464A4") },
		{ hex("#FFFDE4"), hex("#FFE660"), hex("#FFA618"), hex("#B85E00"), hex("#FFFFFF"), hex("#FFEE98") },
		{ hex("#FFFFFF"), hex("#E2FDFF"), hex("#8CEBFF"), hex("#35B6E0"), hex("#FFFFFF"), hex("#DCFCFF") },
	},
}

-- Each move's card frame (the boards, foilmenus.mjs): light, base, dark, lip, the picture window's
-- inner and outer colour. The stage's light is the move's own colour (Moves.COLORS).
Theme.foil.moves = {
	{ hex("#FFE2AD"), hex("#FFAA46"), hex("#D97812"), hex("#7A3F00"), hex("#FFF7E8"), hex("#FFD49A") },
	{ hex("#CCF6FF"), hex("#5ADCFF"), hex("#1D9BD4"), hex("#0B4F78"), hex("#F2FDFF"), hex("#A6ECFF") },
	{ hex("#FFC6C6"), hex("#FF5A5A"), hex("#CC2A38"), hex("#6E0C18"), hex("#FFF2F2"), hex("#FFB2B2") },
	{ hex("#FFD59C"), hex("#FF8C28"), hex("#D25600"), hex("#7A2E00"), hex("#FFF3E2"), hex("#FFC78C") },
	{ hex("#E4FFF1"), hex("#8CF5BD"), hex("#33BF80"), hex("#136E45"), hex("#F6FFFA"), hex("#BDF6DA") },
	{ hex("#FFC4A4"), hex("#FF6E28"), hex("#C93A0A"), hex("#701A00"), hex("#FFF1E6"), hex("#FFB28C") },
	{ hex("#E0CCFF"), hex("#AA78FF"), hex("#6A3DD4"), hex("#33127C"), hex("#F7F2FF"), hex("#CFB7FF") },
	{ hex("#FFFFFF"), hex("#FFF1C0"), hex("#E2BF5C"), hex("#8A6410"), hex("#FFFFFF"), hex("#FFF0B8") },
}
-- The moves' stage: its dark room (top, bottom) and the move's name and line.
Theme.foil.stage = { top = hex("#2D1F86"), bottom = hex("#150B46"), line = hex("#F1ECFF") }
-- LOCK IN: red and gold. Medallions (reached, next, later), pedestals, the panels of what goes and stays.
Theme.foil.lockin = {
	red = { hex("#FFB0B8"), hex("#FF4A5C"), hex("#C8142E"), hex("#6A0818") },
	floor = hex("#FF465A"),
	rung = hex("#3A2C8E"),
	coinOff = { hex("#3A2C8E"), hex("#1A1250") },
	coinName = hex("#A49BD8"),
	bay = { hex("#24186C"), hex("#120A3A") },
	bayNext = { hex("#3A1E8C"), hex("#1A0C4A") },
	bayRim = hex("#4A3CB8"),
	bayRimNext = hex("#FF5A6A"),
	cone = hex("#C8BEFF"),
	coneNext = hex("#FFECBE"),
	base = { hex("#7A6AD8"), hex("#3A2C8E") },
	nameNow = hex("#D9D4F4"),
	caption = hex("#FFD8DC"),
	stronger = hex("#FF8F9B"),
	multNow = hex("#D9D4F4"),
	give = { fill = hex("#3A0F2E"), rim = hex("#FF7882"), title = hex("#FFB3BA"), chip = hex("#2A1238"), chipText = hex("#FFD6DA") },
	keep = { fill = hex("#103A2A"), rim = hex("#96FFAA"), title = hex("#B8FFB0"), chip = hex("#EAFFF0"), chipText = hex("#0F5A23") },
	barRim = hex("#FF5A64"),
}

-- The Glaze windows (UI Overhaul 2.0, Stage 3B; tokens.json `glazeWindows`, the boards' menus.css): the
-- blue candy window, the cream plates, the flat read-outs and the state plates.
Theme.glazeWindow = {
	face = { hex("#5AA8FF"), hex("#2F6EF0"), hex("#2150C9") },
	rim = hex("#AFDCFF"),
	lip = hex("#142E86"),
	cream = { hex("#FFFDF7"), hex("#FFEED2") },
	creamShade = hex("#D6AC78"),
	soft = hex("#5D5180"),
	rule = hex("#EAF2FF"),
	trough = hex("#2B2456"),
	tray = { hex("#1B2B92"), hex("#131D6A") },
	cards = { -- a cream plate's tint for a state
		done = { hex("#E9F7DF"), hex("#CDEBBD") },
		ready = { hex("#FFFBE0"), hex("#FFE58A") },
		locked = { hex("#EEF0FA"), hex("#D9DCEF") },
		max = { hex("#FFFBE2"), hex("#FFE9A6") },
	},
	-- Flat chips (no lip: they never read as buttons): fill (two stops) and text.
	chips = {
		navy = { hex("#3E4CAE"), hex("#1F2766"), Color3.new(1, 1, 1) },
		gold = { hex("#FFF7B0"), hex("#FFC81F"), hex("#1B1035") },
		cyan = { hex("#D4FBFF"), hex("#5AD8F7"), hex("#1B1035") },
		pink = { hex("#FFD0F0"), hex("#FF7CCB"), hex("#1B1035") },
		red = { hex("#FFC9C9"), hex("#FF6E7D"), hex("#1B1035") },
		white = { hex("#FFFFFF"), hex("#FFFFFF"), hex("#1B1035") },
		green = { hex("#D9FFB8"), hex("#7EE55A"), hex("#1B1035") },
	},
	-- State plates (flat, no lip, no gloss): fill (two stops), text.
	plates = {
		here = { hex("#FFF7B0"), hex("#FFD23F"), hex("#1B1035") },
		list = { hex("#E3FFD2"), hex("#E3FFD2"), hex("#14702A") },
		navy = { hex("#3443A4"), hex("#1F2766"), Color3.new(1, 1, 1) },
		gold = { hex("#FFF7B0"), hex("#FFC81F"), hex("#1B1035") },
		maxed = { hex("#FFE8A0"), hex("#FFE08A"), hex("#7A4A00") },
	},
	answers = {
		ok = { hex("#EAFFDC"), hex("#C9F7AE"), hex("#0F5A20") },
		used = { hex("#FFF7D8"), hex("#FFE7A0"), hex("#6A4500") },
		bad = { hex("#FFE6E8"), hex("#FFC4CA"), hex("#8A0F22") },
		offline = { hex("#E9EDFF"), hex("#C9D2FF"), hex("#1F2766") }, -- the server could not be reached
	},
	awning = { hex("#FF4FB5"), hex("#FFF4FA"), hex("#E5278F"), hex("#FFD9EE") },
	soonPink = hex("#E5278F"),
	gift = hex("#FF3FAE"),
	giftNext = hex("#FF7CD2"),
	good = hex("#138A27"),
	waiting = hex("#8A7FB0"),
	headline = hex("#FFD84A"),
}

-- The tint the classic look gives each ball's icon (BALLS panel), and the Foil cards' stand-in picture
-- while the art atlas has no id.
Theme.ballSwatch = {
	rgb(176, 92, 44), rgb(236, 122, 40), rgb(198, 104, 56), rgb(205, 210, 222),
	rgb(255, 200, 60), rgb(255, 96, 24), rgb(150, 228, 255), rgb(205, 90, 255),
	rgb(90, 60, 190), rgb(30, 26, 40), rgb(255, 232, 130), rgb(255, 255, 255),
}

-- A palette in a look: Glaze's own where it has one, else the shared one.
function Theme.paletteIn(color, look: Look?): { Color3 }
	if look == "glaze" and type(color) == "string" and Theme.glazePalette[color] then
		return Theme.glazePalette[color]
	end
	return Theme.paletteOf(color)
end

return Theme
