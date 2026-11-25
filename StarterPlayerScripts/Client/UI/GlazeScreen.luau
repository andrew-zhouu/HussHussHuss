-- GlazeScreen: the life of a Glaze window (UI Overhaul 2.0, Stage 3B): Upgrades, Shop, Settings,
-- Rewards and Venues each describe their content (a view); this opens it through Panels' path in the
-- window that fits the screen (Windows.place with the Glaze part; a short screen scrolls the body),
-- rebuilds it when the screen changes, owns every looping animation the content starts (ctx.loop), gives
-- each button the white gamepad focus ring, binds the bumpers (tabs) and a slider's left and right, and
-- drops it all on close. Nothing runs while no window is open.
--
-- A view: { layouts = { wide = { window = Vector2 }, compact = ... }, title, icon, color,
--           build(ctx) -> { refresh(), info() -> string, bumper(dir)?, nudge(dir) -> handled? } }
-- ctx: { face, frame, inside (Vector2), compact, z, size(n) (type size for the layout), loop(tween),
--        every(seconds, fn), connect(signal, fn) (both stopped on close and rebuild), win, place, rebuild() }

local GuiService = game:GetService("GuiService")

local Glaze = require(script.Parent.Glaze)
local Hud = require(script.Parent.Hud)
local Panels = require(script.Parent.Panels)
local Windows = require(script.Parent.Windows)

local GlazeScreen = {}

GlazeScreen.FOCUS = { thickness = 4, gap = 5 } -- tokens.json `input.gamepad.focusRing`

local current = nil -- { view, ui, content, unbind, connections, loops, parent }
GlazeScreen.current = nil
local selectIn -- (state, name?): the gamepad's selection on a button of the open window

local function focusRing(): Frame
	local ring = Instance.new("Frame")
	ring.Name = "FocusRing"
	ring.BackgroundTransparency = 1
	ring.Size = UDim2.new(1, 2 * GlazeScreen.FOCUS.gap, 1, 2 * GlazeScreen.FOCUS.gap)
	ring.Position = UDim2.fromOffset(-GlazeScreen.FOCUS.gap, -GlazeScreen.FOCUS.gap)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 16)
	c.Parent = ring
	local s = Instance.new("UIStroke")
	s.Color = Color3.new(1, 1, 1)
	s.Thickness = GlazeScreen.FOCUS.thickness
	s.Parent = ring
	return ring
end

local function stopLoops(state)
	for _, item in state.loops do
		if type(item) == "thread" then
			pcall(task.cancel, item)
		elseif typeof(item) == "RBXScriptConnection" or (type(item) == "table" and item.Disconnect) then
			item:Disconnect()
		else
			item:Cancel()
		end
	end
	table.clear(state.loops)
end

local function build(state)
	local view = state.view
	-- A view may ask for the Foil window (view.part = Foil: TITLES); it is then fitted whole, as the Foil
	-- windows are, rather than cut down to scroll.
	local part = view.part or Glaze
	local place = Windows.place(view.layouts, part, part == Glaze)
	local win, fitFrame, inside = Windows.shell(state.parent, place, {
		Part = part,
		Name = view.name,
		Title = view.title,
		Icon = view.icon,
		TitleColor = view.color or "orange",
		OnClose = function()
			Panels.close()
		end,
	})
	local compact = place.kind == "compact"
	local ctx = {
		face = win.face,
		frame = win.frame,
		inside = inside,
		compact = compact,
		z = 34,
		win = win,
		place = place,
		size = function(n: number): number
			return Glaze.size(n, compact)
		end,
		loop = function(tween)
			table.insert(state.loops, tween)
			return tween
		end,
		-- fn every `seconds` while this build of the window is open (a countdown): stopped on close and
		-- on a rebuild like the looping tweens.
		every = function(seconds: number, fn)
			table.insert(state.loops, task.spawn(function()
				while true do
					task.wait(seconds)
					fn()
				end
			end))
		end,
		-- fn on each of a signal's (or an event's) fires while this build of the window is open: dropped on
		-- close and on a rebuild like the looping tweens.
		connect = function(signal, fn)
			local connection = signal:Connect(fn)
			table.insert(state.loops, connection)
			return connection
		end,
		-- Shows another view in the same window (a tab with its own size): built again, no open motion.
		swap = function(view)
			GlazeScreen.swap(view)
		end,
		rebuild = function()
			GlazeScreen.rebuild()
		end,
	}
	state.ui = { win = win, fit = fitFrame, place = place }
	state.content = view.build(ctx)
	-- The gamepad's ring on every button of the window.
	local ring = focusRing()
	for _, item in win.holder:GetDescendants() do
		if item:IsA("GuiButton") and item.Selectable then
			item.SelectionImageObject = ring
		end
	end
	state.content.refresh()
end

function GlazeScreen.rebuild()
	local state = current
	if not state then
		return
	end
	stopLoops(state)
	-- The gamepad's selection stays on the same button in the new build.
	local selected = GuiService.SelectedObject
	local keep = selected and state.ui and selected:IsDescendantOf(state.ui.fit) and selected.Name or nil
	if state.ui then
		state.ui.fit:Destroy()
	end
	build(state)
	if keep then
		selectIn(state, keep)
	end
end

-- The gamepad's selection on a window's button: `name` if it has one by that name, else its first.
function selectIn(state, name: string?)
	if not Windows.gamepad() or not state.ui then
		return
	end
	local face = state.ui.win.holder
	local target = name and face:FindFirstChild(name, true)
	if not (target and target:IsA("GuiButton")) then
		target = nil
		for _, item in state.ui.win.face:GetDescendants() do
			if item:IsA("GuiButton") and item.Selectable and item.Active and item.Visible then
				target = item
				break
			end
		end
	end
	-- Nothing to press (the shop while nothing is on sale) but a body that scrolls: the body itself, so
	-- the stick can scroll it.
	if not target and state.ui.win.face:IsA("ScrollingFrame") then
		target = state.ui.win.face
		target.Selectable = true
		-- The same white ring as a button's, drawn just inside the body (it would sit under the frame
		-- round it outside), so the selection is seen.
		local ring = focusRing()
		ring.Size = UDim2.new(1, -2 * GlazeScreen.FOCUS.gap, 1, -2 * GlazeScreen.FOCUS.gap)
		ring.Position = UDim2.fromOffset(GlazeScreen.FOCUS.gap, GlazeScreen.FOCUS.gap)
		target.SelectionImageObject = ring
	end
	GuiService.SelectedObject = target
end

-- Another view in the open window (a tab with a size of its own): built again in place, the gamepad's
-- selection on `focus` (a button's name) if given.
function GlazeScreen.swap(view, focus: string?)
	local state = current
	if not state then
		return
	end
	state.view = view
	GlazeScreen.current = view
	GlazeScreen.rebuild()
	selectIn(state, focus)
end

-- Opens a view in `parent` (Panels' backdrop).
function GlazeScreen.open(view, parent: GuiObject)
	GlazeScreen.close(true)
	local state = { view = view, parent = parent, loops = {}, connections = {} }
	current = state
	GlazeScreen.current = view
	build(state)
	Windows.openMotion(state.ui.win)
	state.unbind = Windows.bind({
		bumper = function(direction)
			if state.content.bumper then
				state.content.bumper(direction)
			end
		end,
		nudge = function(direction): boolean
			return state.content.nudge ~= nil and state.content.nudge(direction) == true
		end,
		-- A drag in a scrolling body is not a press on the button it ends on (Windows.swiped).
		area = function()
			return state.ui and state.ui.win.frame or nil
		end,
		swipeScale = function()
			return Windows.swipeScale(state.ui and state.ui.place.fit or 1)
		end,
		changed = function()
			if state.content then
				state.content.refresh()
			end
		end,
	})
	table.insert(state.connections, GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
		local selected = GuiService.SelectedObject
		if selected and state.ui and selected:IsDescendantOf(state.ui.fit) then
			state.lastSelected = selected.AbsolutePosition + selected.AbsoluteSize / 2
		end
	end))
	table.insert(state.connections, Hud.elements().root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		task.defer(function()
			if current == state then
				GlazeScreen.rebuild()
			end
		end)
	end))
	-- With a gamepad, the selection starts on the window's first button (Panels' rule for its windows).
	if Windows.gamepad() then
		selectIn(state, view.focus)
	else
		GuiService.SelectedObject = nil
	end
end

-- True when `item` and everything it sits in, up to `top`, is visible.
local function shown(item: GuiObject, top: Instance): boolean
	local node: Instance? = item
	while node and node ~= top do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		end
		node = node.Parent
	end
	return node == top
end

-- After a redraw: every button gets the focus ring, and if the gamepad's selection has left the window
-- (its button was rebuilt, or hidden, as BUY at the cap), it moves to the nearest button still shown.
function GlazeScreen.reselect()
	local state = current
	if not state or not state.ui or not Windows.gamepad() then
		return
	end
	local fit = state.ui.fit
	local candidates = {}
	for _, item in fit:GetDescendants() do
		if item:IsA("GuiButton") and item.Selectable then
			if not item.SelectionImageObject then
				item.SelectionImageObject = focusRing()
			end
			if item.Active and shown(item, fit) then
				table.insert(candidates, item)
			end
		end
	end
	local selected = GuiService.SelectedObject
	if selected and selected:IsDescendantOf(fit) and shown(selected, fit) then
		return
	end
	local from = state.lastSelected
	local best, bestDistance = nil, math.huge
	for _, item in candidates do
		local d = from and (item.AbsolutePosition + item.AbsoluteSize / 2 - from).Magnitude or 0
		if d < bestDistance then
			best, bestDistance = item, d
		end
		if not from then
			break
		end
	end
	if best then
		GuiService.SelectedObject = best
	else
		selectIn(state, nil)
	end
end

function GlazeScreen.refresh()
	if current and current.content then
		current.content.refresh()
		GlazeScreen.reselect()
	end
end

-- Closes the open view (quietly: for a view about to be replaced). Returns how long it takes.
function GlazeScreen.close(quiet: boolean?): number
	local state = current
	if not state then
		return 0
	end
	current = nil
	GlazeScreen.current = nil
	if state.unbind then
		state.unbind()
	end
	for _, connection in state.connections do
		connection:Disconnect()
	end
	stopLoops(state)
	if state.content and state.content.closed then
		state.content.closed()
	end
	if not state.ui then
		return 0
	end
	if quiet then
		state.ui.fit:Destroy()
		return 0
	end
	return Windows.closeMotion(state.ui.win, state.ui.fit)
end

function GlazeScreen.info(): string
	if not current or not current.content then
		return "closed"
	end
	local place = current.ui.place
	return string.format("%s | %s layout | fit %.3f | height %d of %d | %s", current.view.name, place.kind, place.fit, place.height, place.layout.window.Y, current.content.info and current.content.info() or "")
end

-- Registers a panel whose Glaze look is a view (or, for "more", one view per entry: viewFor(tab)).
function GlazeScreen.register(panel: string, viewFor)
	Panels.registerWindow(panel, {
		looks = { glaze = true },
		open = function(parent, tab)
			GlazeScreen.open(viewFor(tab), parent)
		end,
		close = function()
			return GlazeScreen.close()
		end,
		refresh = GlazeScreen.refresh,
	})
end

return GlazeScreen
