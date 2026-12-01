-- Layout: how the HUD is arranged, as data. Three ideas keep it maintainable:
--
--   Tokens       spacing, sizes and type come from the tables below, never from numbers typed into
--                a screen's code, so the HUD can be tightened or loosened in one place.
--   Regions      the HUD area (the safe area, less a margin) has nine anchors: the corners, the
--                middle of each edge and the centre. Each is a list that stacks what is put in it,
--                in LayoutOrder, from its anchor inwards. Nothing in the HUD has a hand-set position.
--   Arrangements an arrangement says, per device class, which region each HUD group goes in, in
--                what order and in what form ("grid2" or "column" for the menu, for example), which
--                menu buttons it shows, and the sizes it uses. Moving a group, adding a menu button
--                or resizing HUSS is a change of data, not of positions.
--
-- The device class (desktop, tablet, phone, console) is worked out from the screen and the input
-- by Layout.classify. Roblox's own controls are treated as obstacles with known sizes: the top bar
-- (top left, every device), the jump button and the thumbstick (touch). The player list is not:
-- the goal card has the top-right corner (Layout.ROBLOX). See the vault's UI Layout note.

local Layout = {}

-- Spacing, in design pixels (the HUD is designed at 1280 x 720 and scaled to the screen).
Layout.space = { xxs = 4, xs = 6, s = 8, m = 12, l = 16, xl = 24, xxl = 32 }

-- The type scale. Every HUD text size is one of these.
Layout.type = { tag = 11, caption = 13, small = 14, label = 16, body = 18, title = 22, value = 30, action = 42 }

-- Device classes. scale multiplies the fitted 1280 x 720 design (phones and TVs are read from
-- further away, relative to their size). Sizes are design pixels; on a phone one design pixel is
-- about two thirds of a point, so a 66 px button is about a 44 pt touch target. The proportions
-- follow the layout research (vault: UI Layout Research): menu buttons about 8% of the screen's
-- height on a desktop and 11 to 12% on touch; HUSS 16 to 20%; SHOW OFF about 77% of HUSS;
-- margins about 2% on a desktop, the safe area plus about 3% on touch, about 5% on a TV.
-- These are the sizes of the first layout pass (Rail, Dock, Band). An arrangement can override
-- any of them (`sizes`), which is how the hybrid layouts make HUSS and SHOW OFF bigger.
Layout.CLASSES = {
	desktop = { scale = 1, margin = 16, nav = 56, navIcon = 36, huss = 136, show = 104, energy = Vector2.new(420, 32), input = "keyboard" },
	-- A 4:3 tablet is too narrow for the training tray on one line beside the thumb's buttons.
	tablet = { scale = 1.05, margin = 18, nav = 62, navIcon = 40, huss = 124, show = 96, energy = Vector2.new(340, 32), input = "touch", train = "stacked", meter = 316 },
	phone = { scale = 1.22, margin = 16, nav = 66, navIcon = 42, huss = 120, show = 92, energy = Vector2.new(360, 32), input = "touch" },
	console = { scale = 1.2, margin = 36, nav = 62, navIcon = 40, huss = 136, show = 104, energy = Vector2.new(420, 32), input = "gamepad" },
}

-- Sizes every class has unless a class or an arrangement says otherwise.
--   pair       the gap between SHOW OFF and HUSS
--   navCell    a menu button in a grid (width, height); a square of `nav` unless given
--   navText    the menu buttons' label size; navGap the space between them
--   tile       a core progression button in a stack (wide: icon left, label right), its icon and label
--   square     a core progression button in a row or a column (icon over label), its icon and label
--   progGap    the space between core progression buttons
--   badge      a boost shown as a badge (icon, value tab, timer)
--   energy     the HUSS Energy bar (length, thickness) and energyText its numbers' size; on a desktop
--              or a TV it gives way to the actions (Hud.rescale)
--   meter      the training meter's least width (the instruction is written in it; under 200 it says less)
--   train      the training tray on one line ("row") or two ("stacked": zone and multiplier on top)
--   trayHeight the tray's line height, trayText its zone's label size
-- Buttons and the bar lay out their insides from these (padding, icon place, outline): see Hud.
Layout.DEFAULTS = {
	train = "row",
	pair = 12,
	navText = 11,
	navGap = 8,
	tile = Vector2.new(176, 66),
	tileIcon = 44,
	tileText = 22,
	square = 84,
	squareIcon = 50,
	squareText = 14,
	progGap = 8,
	badge = 44,
	energyText = 18,
	meter = 170,
	trayHeight = 28,
	trayText = 14,
}

-- A touch screen too narrow for the bottom centre beside the thumb's row (a 16:9 phone): the
-- energy bar gets shorter and the training tray goes on two lines as wide as it (Hud.rescale).
Layout.NARROW = { energy = Vector2.new(300, 34), train = "stacked", meter = 282 }

-- Roblox's own controls, in points (as Roblox lays them out; see the vault's UI Layout note).
-- Measured again on 2026-11-25 in Studio's device emulator (a 750 x 381 touch screen): Roblox's top bar is
-- a band 58 tall across the whole top (GuiService.TopbarInset), its buttons end 164 from the left and the
-- rest of the band is the game's; the jump button is 70 at 25 from the right and 20 from the bottom; the
-- dynamic thumbstick takes a touch anywhere in the left 40% under the band's first third, its ring (74)
-- resting at 29 from the left and 19 from the bottom.
Layout.ROBLOX = {
	-- left, top, width, height: the buttons; band: the top bar's height; on a real screen Roblox says both
	-- (GuiService.TopbarInset: Min.X where its buttons end, Height).
	topbar = { left = 8, top = 6, width = 156, height = 46, band = 58 },
	-- The left thumb on a small screen: where the ring rests, and reach, how far right of the safe area's
	-- left edge the thumb works (the ring's far side, 103, and a thumb), which a long bar keeps clear of.
	thumb = { share = 0.4, rest = { left = 29, bottom = 19, size = 74 }, reach = 150 },
	-- Where the player list opens (the game has leaderstats), and the classes on which the HUD keeps
	-- that corner free for it. None: Andrew put the goal card in the very top-right corner
	-- (2026-11-24). It is closed in his sessions; a player who opens it sees it over the card.
	-- `classes = { desktop = true }` brings the old reserve back.
	playerList = { width = 300, height = 150, classes = {} },
	jumpSmall = { size = 70, right = 25, bottom = 20 }, -- screens whose short side is 500 or less
	jumpLarge = { size = 120, right = 50, bottom = 90 },
}

-- The right edge is read as one column, top to bottom: the goal and the boosts under it, then
-- what stands at the bottom right (UPGRADES, BALLS, MOVES and the actions). The two halves are
-- separate regions, so the HUD measures the room between them (Hud: fitBoosts) and gives the
-- boosts the first of these that leaves CLEARANCE free: badges at their size under the goal,
-- smaller badges, then the badges beside the goal where the top centre leaves room for them.
Layout.CLEARANCE = Layout.space.l
Layout.BOOST_FIT = {
	{ badge = 1 },
	{ badge = 0.8 },
	{ badge = 0.8, beside = true },
}

-- Which menu buttons an arrangement shows, in which group, in order. The first layout pass had
-- one menu; the hybrid layouts split it into core progression (`prog`: what you buy with HUSS
-- Power) and secondary navigation (`nav`: what you open now and then). Button names are Hud's.
Layout.MENUS = {
	classic = {
		nav = { { "upgrades", "balls", "moves" }, { "venues", "lockin" }, { "more" } },
	},
	hybrid = {
		prog = { { "upgrades", "balls", "moves" } },
		nav = { { "venues", "lockin", "rewards", "shop", "settings", "codes" } },
	},
}

-- The hybrid layouts' sizes. Desktop HUSS is about 23% of the screen's height and SHOW OFF 78%
-- of HUSS, with room between them; console keeps the TV's distance (class scale) and opens the
-- gap a little more; touch keeps the first pass's thumb sizes.
-- Desktop proportions (Andrew, 2026-11-24, after two rounds: bigger, better padded menus; large
-- horizontal progression buttons; a longer, thicker energy bar), in his order of importance: HUSS and
-- SHOW OFF, then UPGRADES, BALLS and MOVES (wide tiles, the heaviest buttons after the actions), the
-- energy bar, the six occasional menus. Three sets were compared in the UI lab (vault: UI Layout);
-- this is set B, Andrew's final choice after trying C. Set C, the largest, for reference: menu
-- 112 x 104 (icon 62, label 18, gap 14), tiles 252 x 92 (icon 70, label 30, gap 12), squares 112
-- (64, 18), energy 640 x 48 (numbers 26), tray 34 (zone 17).
local HYBRID_SIZES = {
	desktop = {
		huss = 160, show = 124, pair = 22,
		navCell = Vector2.new(104, 96), navIcon = 56, navText = 17, navGap = 12,
		tile = Vector2.new(236, 86), tileIcon = 64, tileText = 28, progGap = 10,
		square = 104, squareIcon = 60, squareText = 17,
		badge = 44,
		energy = Vector2.new(580, 44), energyText = 24, meter = 220, trayHeight = 32, trayText = 16,
	},
	-- The bottom centre on a TV and a 4:3 tablet is narrow next to the bigger pair: the energy bar
	-- gives way to the actions (Hud.rescale), thicker rather than longer. The TV's right edge has the
	-- least height to spare: its progression tiles grow only as far as the edge's clearance allows.
	console = {
		huss = 148, show = 114, pair = 30,
		navCell = Vector2.new(84, 76), navIcon = 46, navText = 14, navGap = 10,
		tile = Vector2.new(176, 66), tileIcon = 46, tileText = 23, square = 80, squareIcon = 48,
		badge = 44,
		energy = Vector2.new(400, 38), energyText = 21, meter = 150, trayHeight = 30, trayText = 15,
	},
	tablet = { huss = 128, show = 98, pair = 16, nav = 64, navIcon = 40, navText = 13, tile = Vector2.new(168, 64), tileIcon = 42, square = 74, squareIcon = 46, badge = 48, meter = 286, energy = Vector2.new(310, 36), energyText = 20 },
	phone = { huss = 120, show = 92, pair = 14, nav = 66, navIcon = 42, navText = 13, tile = Vector2.new(168, 64), tileIcon = 42, square = 70, squareIcon = 44, badge = 50, meter = 180, energy = Vector2.new(360, 36), energyText = 20 },
}

-- The Glaze look's sizes (UI Overhaul 2.0), over the arrangement's, per device class: copied from the
-- design's token file (assets/ui/reference/ui2/tokens.json, `hud`), which stays as the record. Smaller,
-- better-spaced secondary buttons and progression tiles on a desktop; wider gaps on the other classes,
-- whose button sizes stay (on touch they are at the 44 point minimum). HUSS and SHOW OFF do not change
-- anywhere. rewardsIcon and rewardsText are the wide button's (two cells: icon, label, a note under it;
-- SHOP since 2026-11-30, REWARDS before); wideAlone is its label's size while it has no note.
-- The energy bar is thicker in Glaze on every class, its numbers larger (Andrew, 2026-11-25: one of the game's
-- main resources must read at a glance; before: 44 / 24 on a desktop, 36 / 20 on touch, 38 / 21 on a TV).
Layout.GLAZE_SIZES = {
	desktop = {
		navCell = Vector2.new(96, 88), navIcon = 58, navText = 15, navGap = 16,
		tile = Vector2.new(220, 78), tileIcon = 72, tileText = 24, progGap = 14,
		rewardsIcon = 70, rewardsText = 21, wideAlone = 34,
		energy = Vector2.new(580, 58), energyText = 30,
	},
	-- A TV has the least height to spare in the right-hand column: shorter progression tiles let four
	-- boosts with their timers fit under the goal card (the lead, 2026-11-25, after four boosts' timers
	-- ran under UPGRADES with the 66 tile). On a TV a 60 tile is about as large as the desktop's 78.
	console = { navGap = 12, tile = Vector2.new(176, 60), tileIcon = 44, tileText = 21, progGap = 8, energy = Vector2.new(400, 52), energyText = 27 },
	phone = { navGap = 10, progGap = 10, energy = Vector2.new(360, 50), energyText = 26 },
	tablet = { navGap = 10, progGap = 10, energy = Vector2.new(380, 50), energyText = 26 },
}

-- The Glaze menu: five secondary buttons, one of them two cells wide, no CODES (codes are a section of
-- SETTINGS). The rows each grid form shows, in order (tokens.json `hud.menu`); `wide` says how many cells
-- a button spans. Buttons added at run time join the last row.
--   shop     what players get (Andrew, 2026-11-30: "Large SHOP button and compact REWARDS button"): the
--            two trade places. SHOP wide, with a note under its name while a sale is on (Store.luau);
--            REWARDS one cell in the last row, what waits on a tab hanging from its bottom edge (which
--            is why it is in the last row: nothing stands under it).
--   rewards  as it was before that: REWARDS wide with its note, SHOP one cell. Kept to compare (the UI
--            lab's `menu rewards`).
Layout.GLAZE_MENUS = {
	shop = {
		label = "SHOP wide",
		prog = { { "upgrades", "balls", "moves" } },
		nav = { { "venues", "lockin", "shop", "settings", "rewards" } },
		rows = {
			grid2 = { { "venues", "lockin" }, { "shop" }, { "settings", "rewards" } },
			grid3 = { { "venues", "lockin", "settings" }, { "shop", "rewards" } },
			-- One row (a phone's top bar band: Layout.PHONE_DESIGNS profile).
			row = { { "venues", "lockin", "shop", "settings", "rewards" } },
		},
		wide = { shop = 2 },
	},
	rewards = {
		label = "REWARDS wide",
		prog = { { "upgrades", "balls", "moves" } },
		nav = { { "venues", "lockin", "rewards", "settings", "shop" } },
		rows = {
			grid2 = { { "venues", "lockin" }, { "rewards" }, { "settings", "shop" } },
			grid3 = { { "venues", "lockin", "settings" }, { "rewards", "shop" } },
			row = { { "venues", "lockin", "rewards", "settings", "shop" } },
		},
		wide = { rewards = 2 },
	},
}
Layout.GLAZE_MENU_DEFAULT = "shop"
-- The Glaze menu in use (a key of GLAZE_MENUS): the UI lab's choice, nil for the default.
Layout.glazeMenu = nil :: string?
-- (The default's table, for code that reads the Glaze menu without a HUD.)
Layout.GLAZE_MENU = Layout.GLAZE_MENUS[Layout.GLAZE_MENU_DEFAULT]

-- On a touch screen every hybrid candidate is the same: the occasional menus in a grid top left
-- (the thumbstick owns the bottom left), the goal and boosts top right, UPGRADES, BALLS and MOVES
-- in a column at the right edge above the thumb's row (SHOW OFF, HUSS, Roblox's jump button).
local HYBRID_TOUCH = {
	boosts = { "TopRight", 2, "badges" },
	nav = { "TopLeft", 1, "grid3" },
	prog = { "BottomRight", 1, "column" },
	actions = { "BottomRight", 2, "thumb" },
	tag = { "TopLeft", 2 },
}

-- Each group: region, order, form. `all` applies everywhere; a device class's table overrides it
-- group by group. `gaps` sets the space between groups in a region (default space.m).
Layout.ARRANGEMENTS = {
	-- The candidates compared in the first layout pass (2026-11-24), kept as they were. ------------
	-- A. Rail: a compact navigation rail down the left edge, the next goal over it; status top
	-- centre; boosts on the right edge; HUSS and SHOW OFF as a pair bottom right; energy bottom centre.
	rail = {
		label = "A  Rail",
		menu = "classic",
		all = {
			status = { "TopCenter", 1, "stack" },
			toasts = { "TopCenter", 2 },
			goal = { "TopLeft", 1 },
			nav = { "Left", 1, "column" },
			boosts = { "Right", 1 },
			hint = { "BottomCenter", 1 },
			energy = { "BottomCenter", 2, "wide" },
			actions = { "BottomRight", 1, "pair" },
			tag = { "BottomLeft", 1 },
		},
		phone = {
			goal = { "TopRight", 1 },
			boosts = { "TopRight", 2 },
			nav = { "TopLeft", 1, "grid3" },
			actions = { "BottomRight", 1, "thumb" },
			tag = { "TopLeft", 2 },
		},
		-- Tablets: the thumbstick reaches up the left edge, so the menu goes top left as on phones.
		tablet = {
			goal = { "TopRight", 1 },
			boosts = { "TopRight", 2 },
			nav = { "TopLeft", 1, "grid3" },
			actions = { "BottomRight", 1, "thumb" },
			tag = { "TopLeft", 2 },
		},
	},
	-- B. Dock: everything you act with in one place. HUSS, SHOW OFF and the energy they share
	-- form one block bottom right; the menu is a dock bottom left; status and goal top left.
	dock = {
		label = "B  Dock",
		menu = "classic",
		all = {
			status = { "TopCenter", 1, "stack" },
			toasts = { "TopCenter", 2 },
			goal = { "TopLeft", 1 },
			boosts = { "Right", 1 },
			nav = { "BottomLeft", 1, "row" },
			hint = { "BottomCenter", 1 },
			energy = { "BottomRight", 1, "dock" },
			actions = { "BottomRight", 2, "pair" },
			tag = { "TopLeft", 2 },
		},
		phone = {
			goal = { "TopRight", 1 },
			boosts = { "TopRight", 2 },
			nav = { "TopLeft", 1, "grid3" },
			energy = { "BottomCenter", 2, "wide" },
			actions = { "BottomRight", 1, "thumb" },
			tag = { "TopLeft", 2 },
		},
		tablet = {
			goal = { "TopRight", 1 },
			boosts = { "TopRight", 2 },
			nav = { "TopLeft", 1, "grid3" },
			energy = { "BottomCenter", 2, "wide" },
			actions = { "BottomRight", 1, "thumb" },
			tag = { "TopLeft", 2 },
		},
	},
	-- C. Band: status, goal and the menu share one band across the top; the bottom is only the
	-- energy and the two actions, stacked bottom right.
	band = {
		label = "C  Band",
		menu = "classic",
		all = {
			nav = { "TopLeft", 1, "row" },
			status = { "TopCenter", 1, "bar" },
			toasts = { "TopCenter", 2 },
			goal = { "TopCenter", 3 },
			boosts = { "Right", 1 },
			hint = { "BottomCenter", 1 },
			energy = { "BottomCenter", 2, "wide" },
			actions = { "BottomRight", 1, "stack" },
			tag = { "BottomLeft", 1 },
		},
		phone = {
			status = { "TopRight", 1, "stack" },
			goal = { "TopRight", 2 },
			boosts = { "Right", 1 },
			actions = { "BottomRight", 1, "thumb" },
			tag = { "TopLeft", 2 },
		},
		tablet = {
			status = { "TopCenter", 1, "stack" },
			goal = { "TopRight", 1 },
			boosts = { "TopRight", 2 },
			actions = { "BottomRight", 1, "thumb" },
			tag = { "TopLeft", 2 },
		},
	},

	-- The hybrid candidates (2026-11-24). Six occasional menus in a grid on the left; UPGRADES,
	-- BALLS and MOVES, what you spend HUSS Power on, larger and on the right; HUSS and SHOW OFF
	-- bigger, bottom right; the goal and the boosts under it, top right, filling in as you progress.
	-- H1. Split: the right edge reads top to bottom as where you are going (goal, boosts), what you
	-- can buy (a stack of wide buttons) and what you do (SHOW OFF, HUSS). The stack stands on the
	-- actions, so its place never moves when boosts come and go; boosts are badges in one row under
	-- the goal card in the corner, and give way (Layout.BOOST_FIT) before they could reach the stack.
	split = {
		label = "H1  Split",
		menu = "hybrid",
		sizes = HYBRID_SIZES,
		-- BottomRight's gap is the room between the progression stack and the actions it stands on:
		-- more on a desktop, where Andrew wanted the stack a little higher (2026-11-24).
		gaps = { TopRight = 8, BottomRight = 24, desktop = { BottomRight = 40 } },
		all = {
			status = { "TopCenter", 1, "stack" },
			toasts = { "TopCenter", 2 },
			goal = { "TopRight", 1 },
			boosts = { "TopRight", 2, "badges" },
			nav = { "Left", 1, "grid2" },
			prog = { "BottomRight", 1, "stack" },
			hint = { "BottomCenter", 1 },
			energy = { "BottomCenter", 2, "wide" },
			actions = { "BottomRight", 2, "pair" },
			tag = { "BottomLeft", 1 },
		},
		phone = HYBRID_TOUCH,
		tablet = HYBRID_TOUCH,
	},
	-- H2. Shelf: UPGRADES, BALLS and MOVES as a row of square buttons on top of the action pair:
	-- everything you press in one block bottom right, and the whole right edge above it left to the
	-- goal and the boosts, which keep their full labels.
	shelf = {
		label = "H2  Shelf",
		menu = "hybrid",
		sizes = HYBRID_SIZES,
		gaps = { TopRight = 8, BottomRight = 16 },
		all = {
			status = { "TopCenter", 1, "stack" },
			toasts = { "TopCenter", 2 },
			goal = { "TopRight", 1 },
			boosts = { "TopRight", 2, "chips" },
			nav = { "Left", 1, "grid2" },
			prog = { "BottomRight", 1, "row" },
			hint = { "BottomCenter", 1 },
			energy = { "BottomCenter", 2, "wide" },
			actions = { "BottomRight", 2, "pair" },
			tag = { "BottomLeft", 1 },
		},
		phone = {
			nav = { "TopLeft", 1, "grid3" },
			prog = { "BottomRight", 1, "row" },
			actions = { "BottomRight", 2, "thumb" },
			tag = { "TopLeft", 2 },
		},
		tablet = {
			nav = { "TopLeft", 1, "grid3" },
			prog = { "BottomRight", 1, "row" },
			actions = { "BottomRight", 2, "thumb" },
			tag = { "TopLeft", 2 },
		},
	},
	-- H3. Inset: the right side as two columns. The outer column, on the edge, is the goal, the
	-- boosts as a column of badges and HUSS; the inner column is UPGRADES, BALLS and MOVES as
	-- squares standing on SHOW OFF. Neither column can grow into the other.
	inset = {
		label = "H3  Inset",
		menu = "hybrid",
		sizes = HYBRID_SIZES,
		gaps = { TopRight = 8 },
		all = {
			status = { "TopCenter", 1, "stack" },
			toasts = { "TopCenter", 2 },
			goal = { "TopRight", 1 },
			boosts = { "TopRight", 2, "badgecolumn" },
			nav = { "Left", 1, "grid2" },
			prog = { "@actions", 1, "column" },
			hint = { "BottomCenter", 1 },
			energy = { "BottomCenter", 2, "wide" },
			actions = { "BottomRight", 1, "inset" },
			tag = { "BottomLeft", 1 },
		},
		phone = HYBRID_TOUCH,
		tablet = HYBRID_TOUCH,
	},
}

Layout.DEFAULT = "split"

-- Phones in the Glaze look (the mobile pass, 2026-11-25). Andrew: "Mobile deserves an intentionally designed
-- layout, not a uniformly scaled-down desktop layout"; the power and title module took about half a small
-- phone's width, and the numbers crowded the middle of the screen. Several designs were built and compared in
-- the UI lab before one was chosen (vault: UI Overhaul 2, Decision Log); each is data over the arrangement's
-- phone placements (Layout.placement) and sizes (Layout.tokens), and only the Glaze look uses them.
--   place    groups placed elsewhere than the arrangement's phone table says. Forms: the power and title module
--            (status) "stack" (the desktop's), "crest", "rail", "profile" (Theme.glaze.hud.forms); the menu
--            (nav) "row"; the energy bar "span": from the left thumb's reach to SHOW OFF (Hud.rescale)
--   readout  where the energy numbers are: "inside" the bar, in its middle (the HUSS ENERGY tab on its left end);
--            "end", in the bar at its right end, beside SHOW OFF, while it charges, and FULL! in its middle when full
--            (the tab on the left end); "float", on a tab of
--            their own on the bar's right end; "dash", the bar says both, no tab
--   sizes    tokens over the class's (Layout.tokens)
-- "TopBar" is a region of its own: Roblox's top bar band, from where its buttons end (Hud.rescale).
-- The lead chose A Crest on 2026-11-25 after comparing the first four in the UI lab (with the numbers at the bar's
-- right end and the bar a little thicker; as first built it was readout "inside", bar 50); Andrew then chose B Rail V2
-- (below, 2026-11-29; vault: Decision Log). Every design stays in the lab (`mobile <name>`) to compare.
Layout.PHONE_DESIGNS = {
	original = { label = "Original" },
	crest = {
		label = "A Crest",
		place = { status = { "TopCenter", 1, "crest" }, energy = { "BottomCenter", 2, "span" } },
		readout = "end",
		-- The training tray over the long bar: on two lines as wide as it (one line cut its instruction short), its
		-- words a size up (the instruction was a 13: about 8 points on a phone).
		sizes = { energy = Vector2.new(360, 54), trayHeight = 32, trayText = 18 },
	},
	rail = {
		label = "B Rail",
		place = { status = { "TopBar", 1, "rail" }, energy = { "BottomCenter", 2, "span" } },
		readout = "float",
	},
	profile = {
		label = "C Profile",
		place = { status = { "TopLeft", 1, "profile" }, nav = { "TopBar", 1, "row" }, energy = { "BottomCenter", 2, "span" } },
		readout = "dash",
		sizes = { energy = Vector2.new(360, 56), energyText = 26 },
	},
	-- B Rail V2 (Andrew, 2026-11-29, after comparing the four: "I actually prefer B Rail", with the HUSS Power counter
	-- apart from the title): the title alone in Roblox's top bar band (form "titlebar"), the counter on its own on the
	-- right above UPGRADES (group `power`), the boosts in a row beside the counter (inside its group: they multiply what
	-- it shows, and the right edge under the goal card has room for one row, not two).
	--   bandTop   where the band's pieces start, in design pixels from the screen's top (the margin is 16): level with
	--             Roblox's own buttons, and 8 more for the right edge on a phone with a home bar
	--   gaps      the right edge a little tighter: between the counter, the progression column and the actions
	--   boostFit  the boosts' fits (Layout.BOOST_FIT's form): one, their size beside the counter
	rail2 = {
		label = "B Rail V2",
		place = {
			status = { "TopBar", 1, "titlebar" },
			power = { "BottomRight", 0, "counter" },
			boosts = { "@power", 0, "badges" },
			energy = { "BottomCenter", 2, "span" },
		},
		readout = "end",
		sizes = { energy = Vector2.new(360, 54), trayHeight = 32, trayText = 18, progGap = 8 },
		gaps = { BottomRight = 12 },
		bandTop = 8,
		boostFit = { { badge = 0.8 } },
	},
}
-- Chosen (Andrew, 2026-11-29): B Rail V2. A Crest (the lead's choice of 2026-11-25), B Rail, C Profile and the original
-- stay as lab designs.
Layout.PHONE_DEFAULT = "rail2"
-- The phone design in use (a key of PHONE_DESIGNS): Hud sets it for a phone in the Glaze look, nil otherwise.
Layout.phone = nil :: string?

-- Where the HUSS Power counter stands on a screen that is not a phone, in the Glaze look (Andrew, 2026-11-30:
-- "Desktop HUSS Power placement"). Each is data over the arrangement's placements, as a phone design is; the UI
-- lab's `power <name>` switches.
--   side   what a desktop gets (chosen 2026-12-01 after the two were compared in Studio, Andrew leaning to it: vault,
--          Decision Log): as on a phone since B Rail V2, the title plate alone at the top centre (status form
--          "plate"), the counter on its own above UPGRADES (Theme.glaze.hud.counterWide), the boosts in its row. A
--          payout flies to it there and its receipt stands beside UPGRADES. Desktop only: a TV's right edge has no
--          room for it, and a tablet was not part of the question.
--   top    the counter over the title plate at the top centre, with room over it so the bolt breaking out of its top
--          is never cut by the screen's edge (Hud: mobile.topRoom). What a tablet and a TV get, and the desktop's
--          fallback (`power top`).
--   classes  the device classes a place applies to (all when nil); elsewhere the counter stays at the top
--   counter  the counter's geometry in Theme.glaze.hud (the phone's `counter` when nil)
Layout.POWER_PLACES = {
	top = { label = "Top centre" },
	side = {
		label = "Above UPGRADES",
		classes = { desktop = true },
		place = {
			status = { "TopCenter", 1, "plate" },
			power = { "BottomRight", 0, "counter" },
			boosts = { "@power", 0, "badges" },
		},
		counter = "counterWide",
		boostFit = { { badge = 1 } },
	},
}
Layout.POWER_DEFAULT = "side"
-- The place in use (a key of POWER_PLACES other than "top"): Hud sets it for the Glaze look off a phone, nil otherwise.
Layout.power = nil :: string?

-- The design over the arrangement on a device class: a phone's design, or the counter's place elsewhere.
local function phoneDesign(class: string)
	if class == "phone" then
		return Layout.phone ~= nil and Layout.PHONE_DESIGNS[Layout.phone] or nil
	end
	return Layout.power ~= nil and Layout.POWER_PLACES[Layout.power] or nil
end
Layout.phoneDesign = phoneDesign

-- The groups, in the order they are arranged (a group placed inside another comes first). `power` is the HUSS Power
-- counter on its own, for a design that takes it out of the power and title module (a phone's B Rail V2, the lab's
-- `power side`); no arrangement places it, so elsewhere it waits unseen and the module keeps its counter.
Layout.GROUPS = { "status", "power", "toasts", "goal", "boosts", "nav", "prog", "hint", "energy", "actions", "tag" }

-- Which region, order and form a group has in an arrangement on a device class. A region that
-- starts with "@" names another group to go inside.
function Layout.placement(arrangement: string, class: string, group: string): (string?, number, string?)
	local a = Layout.ARRANGEMENTS[arrangement] or Layout.ARRANGEMENTS[Layout.DEFAULT]
	local design = phoneDesign(class)
	local entry = (design and design.place and design.place[group]) or (a[class] and a[class][group]) or a.all[group]
	if not entry then
		return nil, 0, nil
	end
	return entry[1], entry[2] or 1, entry[3]
end

-- The sizes an arrangement uses on a device class: the class's, the arrangement's overrides, the
-- Glaze look's (look "glaze"), then any the UI lab sets (`overrides`).
function Layout.tokens(arrangement: string, class: string, overrides: { [string]: any }?, look: string?): { [string]: any }
	local a = Layout.ARRANGEMENTS[arrangement] or Layout.ARRANGEMENTS[Layout.DEFAULT]
	local tokens = table.clone(Layout.CLASSES[class] or Layout.CLASSES.desktop)
	for key, value in Layout.DEFAULTS do
		if tokens[key] == nil then
			tokens[key] = value
		end
	end
	local sizes = a.sizes and a.sizes[class]
	for key, value in sizes or {} do
		tokens[key] = value
	end
	if look == "glaze" then
		for key, value in Layout.GLAZE_SIZES[class] or {} do
			tokens[key] = value
		end
		local design = phoneDesign(class)
		for key, value in design and design.sizes or {} do
			tokens[key] = value
		end
	end
	for key, value in overrides or {} do
		tokens[key] = value
	end
	if tokens.navCell == nil then
		tokens.navCell = Vector2.new(tokens.nav, tokens.nav)
	end
	return tokens
end

-- The menu an arrangement shows (Layout.MENUS); in the Glaze look the hybrid menu is Glaze's five.
function Layout.menu(arrangement: string, look: string?)
	local a = Layout.ARRANGEMENTS[arrangement] or Layout.ARRANGEMENTS[Layout.DEFAULT]
	if look == "glaze" and a.menu == "hybrid" then
		return Layout.GLAZE_MENUS[Layout.glazeMenu or Layout.GLAZE_MENU_DEFAULT] or Layout.GLAZE_MENU
	end
	return Layout.MENUS[a.menu or "classic"]
end

-- The space between groups in a region: the device class's own if the arrangement gives one, then
-- the arrangement's, then space.m.
function Layout.gap(arrangement: string, region: string, class: string?): number
	local a = Layout.ARRANGEMENTS[arrangement] or Layout.ARRANGEMENTS[Layout.DEFAULT]
	local gaps = a.gaps or {}
	local design = class and phoneDesign(class)
	local mine = design and design.gaps and design.gaps[region]
	local own = class and type(gaps[class]) == "table" and gaps[class][region]
	return mine or own or gaps[region] or Layout.space.m
end

-- size: the screen in points. input: "touch", "gamepad" or "keyboard". tenFoot: a TV.
function Layout.classify(size: Vector2, input: string, tenFoot: boolean): string
	if tenFoot or input == "gamepad" then
		return "console"
	elseif input == "touch" then
		return math.min(size.X, size.Y) <= 500 and "phone" or "tablet"
	end
	return "desktop"
end

-- The jump button's rectangle in points (left, top, right, bottom from the screen's top left),
-- for a touch screen of this size.
function Layout.jumpRect(size: Vector2): (number, number, number, number)
	local jump = math.min(size.X, size.Y) <= 500 and Layout.ROBLOX.jumpSmall or Layout.ROBLOX.jumpLarge
	local right, bottom = size.X - jump.right, size.Y - jump.bottom
	return right - jump.size, bottom - jump.size, right, bottom
end

local REGIONS = {
	TopLeft = Vector2.new(0, 0),
	TopCenter = Vector2.new(0.5, 0),
	TopRight = Vector2.new(1, 0),
	Left = Vector2.new(0, 0.5),
	Center = Vector2.new(0.5, 0.5),
	Right = Vector2.new(1, 0.5),
	BottomLeft = Vector2.new(0, 1),
	BottomCenter = Vector2.new(0.5, 1),
	BottomRight = Vector2.new(1, 1),
	-- Roblox's top bar band, from where its buttons end: placed by the HUD (Hud.rescale), anchored top left.
	TopBar = Vector2.new(0, 0),
}
Layout.REGIONS = REGIONS

local H_ALIGN = { [0] = Enum.HorizontalAlignment.Left, [0.5] = Enum.HorizontalAlignment.Center, [1] = Enum.HorizontalAlignment.Right }
local V_ALIGN = { [0] = Enum.VerticalAlignment.Top, [0.5] = Enum.VerticalAlignment.Center, [1] = Enum.VerticalAlignment.Bottom }
Layout.H_ALIGN = H_ALIGN

-- Builds the nine regions inside `parent` (the safe area). Returns { [name] = frame }. Each
-- region has a UIPadding the HUD uses to step around Roblox's controls.
function Layout.regions(parent: Instance): { [string]: Frame }
	local regions = {}
	for name, anchor in REGIONS do
		local frame = Instance.new("Frame")
		frame.Name = "Region_" .. name
		frame.BackgroundTransparency = 1
		frame.AnchorPoint = anchor
		frame.Position = UDim2.fromScale(anchor.X, anchor.Y)
		frame.Size = UDim2.new()
		frame.AutomaticSize = Enum.AutomaticSize.XY
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Vertical
		list.HorizontalAlignment = H_ALIGN[anchor.X]
		list.VerticalAlignment = V_ALIGN[anchor.Y]
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Padding = UDim.new(0, Layout.space.m)
		list.Parent = frame
		local padding = Instance.new("UIPadding")
		padding.Parent = frame
		frame.Parent = parent
		regions[name] = frame
	end
	return regions
end

-- A plain container that sizes itself to what it holds, laid out as a list.
function Layout.group(name: string, direction: Enum.FillDirection?, gap: number?, hAlign: Enum.HorizontalAlignment?, vAlign: Enum.VerticalAlignment?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.new()
	frame.AutomaticSize = Enum.AutomaticSize.XY
	local list = Instance.new("UIListLayout")
	list.Name = "List"
	list.FillDirection = direction or Enum.FillDirection.Vertical
	list.Padding = UDim.new(0, gap or Layout.space.s)
	list.HorizontalAlignment = hAlign or Enum.HorizontalAlignment.Center
	list.VerticalAlignment = vAlign or Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = frame
	return frame
end

-- A container that lays what it holds out in a grid of equal cells (a size, or a square's side),
-- `columns` wide, filling rows from the top left. It sizes itself to the cells.
function Layout.grid(name: string, cell: Vector2 | number, columns: number, gap: number?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.new()
	frame.AutomaticSize = Enum.AutomaticSize.XY
	local grid = Instance.new("UIGridLayout")
	grid.Name = "Grid"
	local size = typeof(cell) == "Vector2" and cell or Vector2.new(cell, cell)
	grid.CellSize = UDim2.fromOffset(size.X, size.Y)
	grid.CellPadding = UDim2.fromOffset(gap or Layout.space.s, gap or Layout.space.s)
	grid.FillDirection = Enum.FillDirection.Horizontal
	grid.FillDirectionMaxCells = columns
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = frame
	return frame
end

-- A grid whose cells may span more than one column (the Glaze menu's wide REWARDS), so it cannot be
-- a UIGridLayout of equal cells: each item is placed by hand, rows from the top, items from the left.
-- rows: { { item, ... }, ... } where an item is { button, span }. Rows longer than `columns` cells
-- wrap. The frame is sized to the grid. Returns it.
function Layout.cellGrid(name: string, cell: Vector2, columns: number, gap: number, rows): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	local row, column, order = 0, 0, 0
	local widest = 0
	for index, items in rows do
		if index > 1 and column > 0 then
			row += 1
			column = 0
		end
		for _, item in items do
			local span = math.min(item[2] or 1, columns)
			if column + span > columns then
				row += 1
				column = 0
			end
			local button = item[1]
			order += 1
			button.LayoutOrder = order
			button.Position = UDim2.fromOffset(column * (cell.X + gap), row * (cell.Y + gap))
			button.Size = UDim2.fromOffset(span * cell.X + (span - 1) * gap, cell.Y)
			button.Parent = frame
			column += span
			widest = math.max(widest, column)
		end
	end
	local rowsUsed = order > 0 and row + 1 or 0
	frame.Size = UDim2.fromOffset(math.max(columns, widest) * cell.X + (math.max(columns, widest) - 1) * gap, rowsUsed * cell.Y + math.max(0, rowsUsed - 1) * gap)
	return frame
end

-- An empty block of a fixed size inside a list: room kept for something that is not ours.
function Layout.spacer(name: string, size: Vector2, order: number?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromOffset(size.X, size.Y)
	frame.LayoutOrder = order or 0
	return frame
end

return Layout
