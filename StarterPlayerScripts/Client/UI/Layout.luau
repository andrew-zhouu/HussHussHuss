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
-- (top left, every device), the player list (top right on desktop, because the game has
-- leaderstats), the jump button and the thumbstick (touch). See the vault's UI Layout note.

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
--   pair      the gap between SHOW OFF and HUSS
--   navText   the menu buttons' label size
--   tile      a core progression button in a stack (wide: icon left, label right), and its icon
--   square    a core progression button in a row or a column (icon over label), and its icon
--   badge     a boost shown as a badge (icon, value tab, timer)
--   meter     the training meter's width (the instruction is written in it; under 200 it says less)
--   train     the training tray on one line ("row") or two ("stacked": zone and multiplier on top)
Layout.DEFAULTS = {
	train = "row",
	pair = 12,
	navText = 11,
	tile = Vector2.new(176, 66),
	tileIcon = 44,
	square = 84,
	squareIcon = 50,
	badge = 44,
	meter = 170,
}

-- A touch screen too narrow for the bottom centre beside the thumb's row (a 16:9 phone): the
-- energy bar gets shorter and the training tray goes on two lines as wide as it (Hud.rescale).
Layout.NARROW = { energy = Vector2.new(300, 32), train = "stacked", meter = 282 }

-- Roblox's own controls, in points (as Roblox lays them out; see the vault's UI Layout note).
Layout.ROBLOX = {
	topbar = { left = 8, top = 6, width = 176, height = 46 }, -- the menu, chat and more buttons
	-- Open top right while you play, on these classes only. On a console the list is reached from
	-- Roblox's menu instead (an assumption until it is seen on one: vault, UI Layout).
	playerList = { width = 300, height = 150, classes = { desktop = true } },
	jumpSmall = { size = 70, right = 25, bottom = 20 }, -- screens whose short side is 500 or less
	jumpLarge = { size = 120, right = 50, bottom = 90 },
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
local HYBRID_SIZES = {
	desktop = { huss = 160, show = 124, pair = 22, nav = 68, navIcon = 40, navText = 13, tile = Vector2.new(176, 66), tileIcon = 44, square = 84, squareIcon = 50, badge = 44, meter = 220 },
	-- The bottom centre on a TV and a 4:3 tablet is narrow next to the bigger pair: the energy bar and
	-- the training tray give way (the overlap check passes either way; this keeps a visible gap).
	console = { huss = 148, show = 114, pair = 30, nav = 66, navIcon = 40, navText = 13, tile = Vector2.new(168, 62), tileIcon = 42, square = 80, squareIcon = 48, badge = 44, meter = 150, energy = Vector2.new(380, 32) },
	tablet = { huss = 128, show = 98, pair = 16, nav = 64, navIcon = 40, navText = 13, tile = Vector2.new(168, 64), tileIcon = 42, square = 74, squareIcon = 46, badge = 48, meter = 286, energy = Vector2.new(310, 32) },
	phone = { huss = 120, show = 92, pair = 14, nav = 66, navIcon = 42, navText = 13, tile = Vector2.new(168, 64), tileIcon = 42, square = 70, squareIcon = 44, badge = 50, meter = 180 },
}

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
	-- actions, so its place never moves when boosts come and go; boosts are badges in one row, so
	-- five of them fit between the player list and the stack on a 1280 x 720 screen.
	split = {
		label = "H1  Split",
		menu = "hybrid",
		sizes = HYBRID_SIZES,
		gaps = { TopRight = 8, BottomRight = 24 },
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

-- The groups, in the order they are arranged (a group placed inside another comes first).
Layout.GROUPS = { "status", "toasts", "goal", "boosts", "nav", "prog", "hint", "energy", "actions", "tag" }

-- Which region, order and form a group has in an arrangement on a device class. A region that
-- starts with "@" names another group to go inside.
function Layout.placement(arrangement: string, class: string, group: string): (string?, number, string?)
	local a = Layout.ARRANGEMENTS[arrangement] or Layout.ARRANGEMENTS[Layout.DEFAULT]
	local entry = (a[class] and a[class][group]) or a.all[group]
	if not entry then
		return nil, 0, nil
	end
	return entry[1], entry[2] or 1, entry[3]
end

-- The sizes an arrangement uses on a device class: the class's, the arrangement's overrides, then
-- any the UI lab sets (`overrides`).
function Layout.tokens(arrangement: string, class: string, overrides: { [string]: any }?): { [string]: any }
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
	for key, value in overrides or {} do
		tokens[key] = value
	end
	return tokens
end

-- The menu an arrangement shows (Layout.MENUS).
function Layout.menu(arrangement: string)
	local a = Layout.ARRANGEMENTS[arrangement] or Layout.ARRANGEMENTS[Layout.DEFAULT]
	return Layout.MENUS[a.menu or "classic"]
end

-- The space between groups in a region.
function Layout.gap(arrangement: string, region: string): number
	local a = Layout.ARRANGEMENTS[arrangement] or Layout.ARRANGEMENTS[Layout.DEFAULT]
	return (a.gaps and a.gaps[region]) or Layout.space.m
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

-- A container that lays what it holds out in a grid of equal cells, `columns` wide, filling rows
-- from the top left. It sizes itself to the cells.
function Layout.grid(name: string, cell: number, columns: number, gap: number?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.new()
	frame.AutomaticSize = Enum.AutomaticSize.XY
	local grid = Instance.new("UIGridLayout")
	grid.Name = "Grid"
	grid.CellSize = UDim2.fromOffset(cell, cell)
	grid.CellPadding = UDim2.fromOffset(gap or Layout.space.s, gap or Layout.space.s)
	grid.FillDirection = Enum.FillDirection.Horizontal
	grid.FillDirectionMaxCells = columns
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = frame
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
