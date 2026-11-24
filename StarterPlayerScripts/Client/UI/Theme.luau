-- The visual language of the interface ("Courtside Candy", chosen 2026-11-24; see the vault's
-- UI Design System note). Bright, chunky and toy-like against a dark night town: royal-blue
-- panels, cream cards, basketball-orange headers, and every shape, word and icon drawn with one
-- thick ink outline. Colour carries meaning (Theme.palette): cyan is HUSS Energy, gold is HUSS
-- Power, orange is HUSSing, pink is the party and showing off, green is buy / yours, red is
-- LOCK IN and warnings, purple is moves, blue is navigation.

local Theme = {}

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

return Theme
