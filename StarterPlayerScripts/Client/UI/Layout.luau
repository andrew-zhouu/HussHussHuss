-- Layout: how the HUD is arranged, as data. Three ideas keep it maintainable:
--
--   Tokens       spacing, sizes and type come from the tables below, never from numbers typed into
--                a screen's code, so the HUD can be tightened or loosened in one place.
--   Regions      the HUD area (the safe area, less a margin) has nine anchors: the corners, the
--                middle of each edge and the centre. Each is a list that stacks what is put in it,
--                in LayoutOrder, from its anchor inwards. Nothing in the HUD has a hand-set position.
--   Arrangements an arrangement says, per device class, which region each HUD group goes in, in
--                what order and in what form ("column" or "row" for the navigation, for example).
--                Moving a group or adding a menu button is a change of data, not of positions.
--
-- The device class (desktop, tablet, phone, console) is worked out from the screen and the input
-- by Layout.classify. Roblox's own controls are treated as obstacles with known sizes: the top bar
-- (top left, every device), the player list (top right on desktop and console, because the game
-- has leaderstats), the jump button and the thumbstick (touch). See the vault's UI Layout note.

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
Layout.CLASSES = {
	desktop = { scale = 1, margin = 16, nav = 56, navIcon = 36, huss = 136, show = 104, energy = Vector2.new(420, 32), input = "keyboard" },
	tablet = { scale = 1.05, margin = 18, nav = 62, navIcon = 40, huss = 124, show = 96, energy = Vector2.new(340, 32), input = "touch" },
	phone = { scale = 1.22, margin = 16, nav = 66, navIcon = 42, huss = 120, show = 92, energy = Vector2.new(360, 32), input = "touch" },
	console = { scale = 1.2, margin = 36, nav = 62, navIcon = 40, huss = 136, show = 104, energy = Vector2.new(420, 32), input = "gamepad" },
}

-- Roblox's own controls, in points (as Roblox lays them out; see the vault's UI Layout note).
Layout.ROBLOX = {
	topbar = { left = 8, top = 6, width = 176, height = 46 }, -- the menu, chat and more buttons
	playerList = { width = 300, height = 150 }, -- desktop and console: top right while it is open
	jumpSmall = { size = 70, right = 25, bottom = 20 }, -- screens whose short side is 500 or less
	jumpLarge = { size = 120, right = 50, bottom = 90 },
}

-- The candidates compared in the 2026-11-24 layout pass. Each group: region, order, form.
-- `all` applies everywhere; a device class's table overrides it group by group.
Layout.ARRANGEMENTS = {
	-- A. Rail: a compact navigation rail down the left edge, the next goal over it; status top
	-- centre; boosts on the right edge; HUSS and SHOW OFF as a pair bottom right; energy bottom centre.
	rail = {
		label = "A  Rail",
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
			nav = { "TopLeft", 1, "grid" },
			actions = { "BottomRight", 1, "thumb" },
			tag = { "TopLeft", 2 },
		},
		-- Tablets: the thumbstick reaches up the left edge, so the menu goes top left as on phones.
		tablet = {
			goal = { "TopRight", 1 },
			boosts = { "TopRight", 2 },
			nav = { "TopLeft", 1, "grid" },
			actions = { "BottomRight", 1, "thumb" },
			tag = { "TopLeft", 2 },
		},
	},
	-- B. Dock: everything you act with in one place. HUSS, SHOW OFF and the energy they share
	-- form one block bottom right; the menu is a dock bottom left; status and goal top left.
	dock = {
		label = "B  Dock",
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
			nav = { "TopLeft", 1, "grid" },
			energy = { "BottomCenter", 2, "wide" },
			actions = { "BottomRight", 1, "thumb" },
			tag = { "TopLeft", 2 },
		},
		tablet = {
			goal = { "TopRight", 1 },
			boosts = { "TopRight", 2 },
			nav = { "TopLeft", 1, "grid" },
			energy = { "BottomCenter", 2, "wide" },
			actions = { "BottomRight", 1, "thumb" },
			tag = { "TopLeft", 2 },
		},
	},
	-- C. Band: status, goal and the menu share one band across the top; the bottom is only the
	-- energy and the two actions, stacked bottom right.
	band = {
		label = "C  Band",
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
}

Layout.DEFAULT = "rail"

-- Which region, order and form a group has in an arrangement on a device class.
function Layout.placement(arrangement: string, class: string, group: string): (string?, number, string?)
	local a = Layout.ARRANGEMENTS[arrangement] or Layout.ARRANGEMENTS[Layout.DEFAULT]
	local entry = (a[class] and a[class][group]) or a.all[group]
	if not entry then
		return nil, 0, nil
	end
	return entry[1], entry[2] or 1, entry[3]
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
