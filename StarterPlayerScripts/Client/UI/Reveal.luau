-- What of the HUD is on screen during the first-time tutorial (vault: First-Time Tutorial; build spec section 4).
-- HUSS, SHOW OFF and the energy bar are always there. The rest arrives once, in its final place, with a small pop:
--   power    the HUSS Power counter and the title plate (wherever each stands), when the first show-off starts
--   tray     the training tray and the edge glow, after the first show-off
--   upgrades UPGRADES, the first time something can be bought after a show-off
--   prog     BALLS and MOVES, a fifth of a second apart, when the first upgrade is bought
--   menu     every other menu button (found at run time from what the HUD built), the goal card and REWARDS'
--            bubble and note: a short cascade on the first payout that lands after the tutorial is done, on
--            leaving for the street, on a later join, or on skip
-- A hidden piece keeps its cell: it is made invisible and a transparent placeholder of the same size, order and
-- place stands in for it, so nothing already visible moves when it arrives. The HUD builds its buttons again
-- when the look, the device or the layout changes: the pieces are found again every frame, so that survives it.
-- Nothing here is saved; the rules that decide what arrives when are in Onboarding.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Signal = require(ReplicatedStorage.Shared.Signal)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)

local Reveal = {}

Reveal.PIECES = { "power", "tray", "upgrades", "prog", "menu" }
Reveal.CASCADE = 0.08 -- seconds between the menu buttons as they arrive
Reveal.PROG_GAP = 0.2 -- BALLS, then MOVES
Reveal.changed = Signal.new() -- (piece)

-- Everything shown until Onboarding says otherwise (a returning player, or a session that never became a
-- tutorial, sees the whole HUD; Onboarding.begin hides what a new player has not met yet).
local shown = { power = true, tray = true, upgrades = true, prog = true, menu = true }
Reveal.shown = shown
local arrivedAt = {} -- [gui] = when it may show (a cascade's stagger)
local held = {} -- [gui] = its placeholder
local log = {} -- what arrived, and when (os.clock)

local function scaleK(): number
	local root = Hud.elements().root
	local scale = root and root:FindFirstChildOfClass("UIScale")
	return scale and math.max(0.01, scale.Scale) or 1
end

-- The menu's other buttons, from what the HUD built: every Menu_ button in the menu's groups that is not one of
-- the three the tutorial names.
local PROG = { Menu_upgrades = true, Menu_balls = true, Menu_moves = true }
local function menuButtons(): { GuiObject }
	local list = {}
	for _, slotName in { "nav", "prog" } do
		local slot = Hud.slot(slotName)
		if slot then
			for _, item in slot:GetDescendants() do
				if item:IsA("GuiButton") and string.sub(item.Name, 1, 5) == "Menu_" and not PROG[item.Name] then
					table.insert(list, item)
				end
			end
		end
	end
	return list
end

-- The power and title pieces: what the status group holds (the module, or the title plate alone), and the
-- counter when it stands on its own.
local function powerPieces(): { GuiObject }
	local list = {}
	local status = Hud.slot("status")
	if status then
		for _, child in status:GetChildren() do
			if child:IsA("GuiObject") and string.sub(child.Name, 1, 5) ~= "Held_" then
				table.insert(list, child)
			end
		end
	end
	local counter = Hud.elements().power
	if counter and counter.Parent and not (status and counter:IsDescendantOf(status)) then
		table.insert(list, counter)
	end
	return list
end

-- What each piece is on screen right now.
function Reveal.pieces(piece: string): { GuiObject }
	if piece == "power" then
		return powerPieces()
	elseif piece == "upgrades" then
		return { Hud.menuButton("upgrades") }
	elseif piece == "prog" then
		return { Hud.menuButton("balls"), Hud.menuButton("moves") }
	elseif piece == "menu" then
		return menuButtons()
	end
	return {}
end

local function placeholderSize(gui: GuiObject): UDim2
	if gui.AutomaticSize ~= Enum.AutomaticSize.None and gui.AbsoluteSize.X > 1 then
		local k = scaleK()
		return UDim2.fromOffset(math.floor(gui.AbsoluteSize.X / k + 0.5), math.floor(gui.AbsoluteSize.Y / k + 0.5))
	end
	return gui.Size
end

local function hold(gui: GuiObject)
	local placeholder = held[gui]
	if not placeholder or not placeholder.Parent then
		placeholder = Instance.new("Frame")
		placeholder.Name = "Held_" .. gui.Name
		placeholder.BackgroundTransparency = 1
		placeholder.Size = placeholderSize(gui)
		held[gui] = placeholder
	end
	if gui.AutomaticSize == Enum.AutomaticSize.None then
		placeholder.Size = gui.Size
	end
	placeholder.AnchorPoint = gui.AnchorPoint
	placeholder.Position = gui.Position
	placeholder.LayoutOrder = gui.LayoutOrder
	placeholder.SizeConstraint = gui.SizeConstraint
	if placeholder.Parent ~= gui.Parent then
		placeholder.Parent = gui.Parent
	end
	if gui.Visible then
		gui.Visible = false
	end
end

local function release(gui: GuiObject, pop: boolean)
	local placeholder = held[gui]
	held[gui] = nil
	if placeholder then
		placeholder:Destroy()
	end
	if not gui.Visible then
		gui.Visible = true
		if pop then
			Kit.pop(gui, 0.22, 0.32)
		end
	end
end

-- Every frame: hide what is not shown yet, let in what is (a cascade lets each in at its time).
function Reveal.apply()
	for gui, placeholder in held do
		if not gui.Parent then
			placeholder:Destroy()
			held[gui] = nil
		end
	end
	local now = os.clock()
	for _, piece in Reveal.PIECES do
		if piece ~= "tray" then
			for _, gui in Reveal.pieces(piece) do
				if gui and gui.Parent then
					local at = arrivedAt[gui]
					if shown[piece] and (at == nil or now >= at) then
						if held[gui] then
							release(gui, true)
						end
					else
						hold(gui)
					end
				end
			end
		end
	end
	Hud.quietTraining = not shown.tray
end

-- Show a piece (once: what has arrived stays). instant: no cascade, no pop (a skip shows the whole HUD at once).
function Reveal.show(piece: string, instant: boolean?)
	if shown[piece] then
		return
	end
	shown[piece] = true
	table.insert(log, { piece = piece, clock = os.clock() })
	local now = os.clock()
	if not instant then
		local gap = piece == "menu" and Reveal.CASCADE or (piece == "prog" and Reveal.PROG_GAP or 0)
		for index, gui in Reveal.pieces(piece) do
			if gui then
				arrivedAt[gui] = now + (index - 1) * gap
			end
		end
	end
	Reveal.apply()
	Reveal.changed:Fire(piece)
end

function Reveal.all(instant: boolean?)
	for _, piece in Reveal.PIECES do
		Reveal.show(piece, instant)
	end
end

-- Hide what a new player has not met yet (Onboarding, on a first session or `tutorial again`).
function Reveal.begin(pieces: { [string]: boolean })
	for piece, value in pieces do
		shown[piece] = value
	end
	table.clear(arrivedAt)
	table.clear(log)
	Reveal.apply()
	Reveal.changed:Fire("begin")
end

function Reveal.isShown(piece: string): boolean
	return shown[piece] == true
end

-- The goal card (VenueUI) and REWARDS' bubble and note (Rewards) arrive with the menu.
function Reveal.menuShown(): boolean
	return shown.menu == true
end

-- For the lab: what is shown, and what arrived when (seconds since `since`).
function Reveal.describe(since: number?): string
	local parts = {}
	for _, piece in Reveal.PIECES do
		table.insert(parts, piece .. (shown[piece] and "+" or "-"))
	end
	local arrivals = {}
	for _, entry in log do
		table.insert(arrivals, string.format("%s@%.1f", entry.piece, entry.clock - (since or 0)))
	end
	local count = 0
	for _ in held do
		count += 1
	end
	return table.concat(parts, " ") .. string.format(" | held %d", count) .. (#arrivals > 0 and (" | arrived " .. table.concat(arrivals, " ")) or "")
end

function Reveal.init()
	RunService.RenderStepped:Connect(Reveal.apply)
end

return Reveal
