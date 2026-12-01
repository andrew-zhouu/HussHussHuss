-- The guide: ONE chip and ONE pulse on the pad (build spec section 3). Andrew: "Choose the simplest effective
-- combination rather than displaying all these elements simultaneously."
--
-- The chip is drawn in the HUD's own layer (placed every frame from the target's place on screen), so no HUD
-- piece ever hides its words. One element, three states:
--   over   the target is in view and clear of the HUD: the chip stands over it, its arrow down
--   edge   the target is off screen, behind the camera or under a HUD piece: the chip holds to the nearest free
--          point inside the screen's margin, its arrow turned to the target
--   dock   beside a button (SHOW OFF, on the pad), its arrow at the button
-- Free means: inside the safe area less a margin, outside every visible HUD piece (read from the live HUD every
-- frame), outside Roblox's own controls (Layout.ROBLOX) and outside the character's box on screen.
-- The quiet form (after the tutorial: Onboarding's reminders) is smaller and never pulses.
-- The pad's pulse is a ring that swells from the stage's rim and fades, in the chip's colour, built here in
-- ClientFX (still with REDUCE EFFECTS).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)
local Motion = require(script.Parent.Motion)
local Theme = require(script.Parent.Theme)

local Guide = {}

Guide.MARGIN = 14 -- design pixels inside the safe area
Guide.TEXT = 26 -- the chip's words (design pixels; never under MIN_POINTS on screen)
Guide.MIN_POINTS = 16
Guide.QUIET_TEXT = 19
Guide.QUIET_POINTS = 12
Guide.ARROW = 30
Guide.TAB_ROOM = 20 -- design pixels kept clear over a docked button (SHOW OFF's tab)
Guide.PULSE_EVERY = 1.6 -- the pad's ring
Guide.extraObstacles = nil -- function(): { rect } more places the chip keeps out of (the SKIP pill)

local localPlayer = Players.LocalPlayer
local WHITE = Color3.new(1, 1, 1)

local chip -- { frame, tag, arrow, glyph, look, text, size }
local spec = nil -- what the guide shows (Guide.set)
local current = { mode = "hidden" } -- what it showed last frame (Guide.state)
local shownSince = 0
local pad -- { folder, parts }
local padOn = false
local padStill = false

-- Geometry -------------------------------------------------------------------------------------------------
-- Rectangles are { x, y, w, h } in the HUD's design pixels (what Hud.pointOf and the pops layer use).

local function k(): number
	local root = Hud.elements().root
	local scale = root and root:FindFirstChildOfClass("UIScale")
	return scale and math.max(0.01, scale.Scale) or 1
end

local function rectOf(gui: GuiObject, pad: number?): { number }
	local root = Hud.elements().root
	local s = k()
	local p = (gui.AbsolutePosition - root.AbsolutePosition) / s
	local size = gui.AbsoluteSize / s
	local e = pad or 0
	return { p.X - e, p.Y - e, size.X + 2 * e, size.Y + 2 * e }
end
Guide.rectOf = rectOf

local function overlaps(a, b): boolean
	return a[1] < b[1] + b[3] and b[1] < a[1] + a[3] and a[2] < b[2] + b[4] and b[2] < a[2] + a[4]
end
Guide.overlaps = overlaps

local function inside(a, outer): boolean
	return a[1] >= outer[1] and a[2] >= outer[2] and a[1] + a[3] <= outer[1] + outer[3] and a[2] + a[4] <= outer[2] + outer[4]
end

-- Whether a GUI object is drawn: it and everything it hangs from visible, and of some size.
local function drawn(gui: Instance?): boolean
	if not gui or not gui:IsA("GuiObject") or gui.AbsoluteSize.X < 2 or gui.AbsoluteSize.Y < 2 then
		return false
	end
	local item = gui
	while item and not item:IsA("LayerCollector") do
		if item:IsA("GuiObject") and not item.Visible then
			return false
		end
		item = item.Parent
	end
	return item ~= nil
end
Guide.drawn = drawn

-- The safe area less the margin.
function Guide.safe(margin: number?): { number }
	local hud = Hud.elements().hud
	local r = rectOf(hud)
	local m = margin or Guide.MARGIN
	return { r[1] + m, r[2] + m, r[3] - 2 * m, r[4] - 2 * m }
end

-- The character's box on screen (nil when it is not in view).
function Guide.characterRect(): { number }?
	local character = localPlayer.Character
	local camera = workspace.CurrentCamera
	if not character or not camera or not character:FindFirstChild("HumanoidRootPart") then
		return nil
	end
	local ok, cframe, size = pcall(character.GetBoundingBox, character)
	if not ok then
		return nil
	end
	local root = Hud.elements().root
	local s = k()
	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	local any = false
	for _, x in { -0.5, 0.5 } do
		for _, y in { -0.5, 0.5 } do
			for _, z in { -0.5, 0.5 } do
				local world = cframe:PointToWorldSpace(size * Vector3.new(x, y, z))
				local point, front = camera:WorldToViewportPoint(world)
				if point.Z > 0 then
					any = any or front
					local p = (Vector2.new(point.X, point.Y) - root.AbsolutePosition) / s
					minX, minY = math.min(minX, p.X), math.min(minY, p.Y)
					maxX, maxY = math.max(maxX, p.X), math.max(maxY, p.Y)
				end
			end
		end
	end
	if not any then
		return nil
	end
	return { minX - 8, minY - 8, maxX - minX + 16, maxY - minY + 16 }
end

-- Roblox's own controls, in design pixels: the top bar's buttons; on touch the jump button and the thumbstick.
function Guide.robloxRects(): { { number } }
	local info = Hud.layoutInfo()
	local scale = math.max(0.01, info.scale)
	local rects = {}
	local bar = Layout.ROBLOX.topbar
	table.insert(rects, { 0, 0, (bar.left + bar.width + 8) / scale, (bar.top + bar.height + 6) / scale })
	if Hud.touchLayout then
		local design = Hud.designSize()
		local points = design * scale
		local left, top, right, bottom = Layout.jumpRect(points)
		table.insert(rects, { left / scale, top / scale, (right - left) / scale, (bottom - top) / scale })
		-- The thumbstick: its reach from the safe area's left edge, up from the bottom past its ring.
		local thumb = Layout.ROBLOX.thumb
		local height = thumb.rest.bottom + thumb.rest.size + 40
		local safeLeft = rectOf(Hud.elements().hud)[1]
		table.insert(rects, { 0, (points.Y - height) / scale, safeLeft + (thumb.reach + 10) / scale, height / scale })
	end
	return rects
end

-- Every visible HUD piece, read from the live HUD (nothing hard-coded: the other branches move things).
function Guide.hudRects(except: GuiObject?): { { number } }
	local rects = {}
	local function add(gui)
		if gui and gui ~= except and drawn(gui) then
			table.insert(rects, rectOf(gui, 4))
		end
	end
	local e = Hud.elements()
	add(e.hussButton)
	add(e.showButton)
	add(e.energyBar)
	add(e.power)
	for _, name in { "status", "goal", "boosts", "toasts", "tag" } do
		local slot = Hud.slot(name)
		if slot then
			for _, child in slot:GetChildren() do
				if child:IsA("GuiObject") and string.sub(child.Name, 1, 5) ~= "Held_" then
					add(child)
				end
			end
		end
	end
	local energy = Hud.slot("energy")
	if energy then
		add(energy:FindFirstChild("TrainingStrip"))
	end
	for _, slotName in { "nav", "prog" } do
		local slot = Hud.slot(slotName)
		if slot then
			for _, item in slot:GetDescendants() do
				if item:IsA("GuiButton") and string.sub(item.Name, 1, 5) == "Menu_" then
					add(item)
				end
			end
		end
	end
	return rects
end

function Guide.obstacles(except: GuiObject?, withCharacter: boolean?): { { number } }
	local list = Guide.hudRects(except)
	for _, r in Guide.robloxRects() do
		table.insert(list, r)
	end
	if Guide.extraObstacles then
		for _, r in Guide.extraObstacles() do
			table.insert(list, r)
		end
	end
	if withCharacter ~= false then
		local character = Guide.characterRect()
		if character then
			table.insert(list, character)
		end
	end
	return list
end

local function free(rect, obstacles, safe): boolean
	if safe and not inside(rect, safe) then
		return false
	end
	for _, o in obstacles do
		if overlaps(rect, o) then
			return false
		end
	end
	return true
end
Guide.free = free

-- Where a box of `size` goes beside `target` (a rect): the first free side, trying the side away from the
-- screen's nearest edge first. gap: room between them (for an arrow). Returns the box's top-left and the side.
function Guide.dock(target, size: Vector2, gap: number, obstacles, safe, order: { string }?): (Vector2?, string?)
	local cx, cy = target[1] + target[3] / 2, target[2] + target[4] / 2
	local sides = order
	if not sides then
		local sx = safe[1] + safe[3] / 2
		local sy = safe[2] + safe[4] / 2
		local horizontal = cx > sx and "left" or "right"
		local vertical = cy > sy and "above" or "below"
		sides = { horizontal, vertical, horizontal == "left" and "right" or "left", vertical == "above" and "below" or "above" }
	end
	for _, side in sides do
		local x, y
		if side == "left" then
			x, y = target[1] - gap - size.X, cy - size.Y / 2
		elseif side == "right" then
			x, y = target[1] + target[3] + gap, cy - size.Y / 2
		elseif side == "above" then
			x, y = cx - size.X / 2, target[2] - gap - size.Y
		else
			x, y = cx - size.X / 2, target[2] + target[4] + gap
		end
		-- Slide along that side (inside the safe area) to the nearest free place, at most a box's length off.
		local along = (side == "left" or side == "right") and size.Y or size.X
		for _, step in { 0, -0.25, 0.25, -0.5, 0.5, -0.75, 0.75, -1, 1 } do
			local bx, by = x, y
			if side == "left" or side == "right" then
				by = math.clamp(y + step * along, safe[2], safe[2] + safe[4] - size.Y)
			else
				bx = math.clamp(x + step * along, safe[1], safe[1] + safe[3] - size.X)
			end
			if free({ bx, by, size.X, size.Y }, obstacles, safe) then
				return Vector2.new(bx, by), side
			end
		end
	end
	return nil, nil
end

-- The chip ---------------------------------------------------------------------------------------------------
local function build()
	if chip then
		chip.frame:Destroy()
		chip = nil
	end
	local root = Hud.elements().root
	if not root then
		return
	end
	local glaze = Theme.look == "glaze"
	local frame = Kit.frame({ Name = "TutorialGuide", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(10, 10), Visible = false, ZIndex = 9, Parent = root })
	local body = Kit.frame({ Name = "Body", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.XY, ZIndex = 9, Parent = frame })
	Kit.list(body, Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local glyph = Kit.make("ImageLabel", { Name = "Glyph", Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, LayoutOrder = 1, Visible = false, ZIndex = 12, Parent = body })
	local tag
	if glaze then
		tag = Kit.tag({ Name = "Words", Text = "", Color = "pink", Font = Theme.fontDisplay, TextSize = Guide.TEXT, Height = Guide.TEXT + 16, PadX = 16, StrokeThickness = 3, ZIndex = 10, Parent = body })
		-- The gloss: a soft white band over the upper half of the face.
		local shine = Kit.frame({ Name = "Gloss", Position = UDim2.new(0, 10, 0, 3), Size = UDim2.new(1, -20, 0.34, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.6, ZIndex = 11, Parent = tag })
		Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = shine })
	else
		tag = Kit.pill({ Name = "Words", Text = "", Color = "pink", TextSize = Guide.TEXT, Height = Guide.TEXT + 14, ZIndex = 10, Parent = body })
		tag.Label.Font = Theme.fontDisplay
	end
	tag.LayoutOrder = 2
	-- The chunky arrow: the atlas's arrow (it points right), turned to the target.
	local arrow = Kit.icon("arrow", { Name = "Arrow", Size = Guide.ARROW + 8, Look = glaze and "glaze" or nil, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 12, Parent = frame })
	local ring = Kit.frame({ Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 8, Parent = frame })
	Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = ring })
	local ringStroke = Kit.make("UIStroke", { Color = Theme.palette.pink[2], Thickness = 4, Parent = ring })
	chip = { frame = frame, body = body, tag = tag, label = tag.Label, arrow = arrow, glyph = glyph, ring = ring, ringStroke = ringStroke, look = Theme.look }
end

local function setWords(text: string, quiet: boolean, glyphImage: string?)
	local scale = math.max(0.01, Hud.layoutInfo().scale)
	local size = quiet and math.max(Guide.QUIET_TEXT, math.ceil(Guide.QUIET_POINTS / scale)) or math.max(Guide.TEXT, math.ceil(Guide.MIN_POINTS / scale))
	local label = chip.label
	if label.Text ~= text then
		label.Text = text
	end
	if label.TextSize ~= size then
		if chip.look == "glaze" then
			Kit.resizeTag(chip.tag, size + 16, size)
		else
			Kit.resizePill(chip.tag, size + 14, size)
		end
	end
	chip.glyph.Visible = glyphImage ~= nil
	if glyphImage then
		chip.glyph.Image = glyphImage
		chip.glyph.Size = UDim2.fromOffset(size + 12, size + 12)
	end
	local arrowSize = quiet and math.floor(Guide.ARROW * 0.8) or Guide.ARROW
	chip.arrow.Size = UDim2.fromOffset(arrowSize + 8, arrowSize + 8)
	chip.arrowSize = arrowSize
end

local function ringOnce()
	if Kit.still() or not chip then
		return
	end
	local ring = chip.ring
	ring.Visible = true
	ring.Size = UDim2.fromScale(1, 1)
	chip.ringStroke.Transparency = 0.1
	Kit.tween(ring, 0.55, { Size = UDim2.new(1, 60, 1, 60) })
	Kit.tween(chip.ringStroke, 0.55, { Transparency = 1 })
	task.delay(0.6, function()
		if chip and chip.ring == ring then
			ring.Visible = false
		end
	end)
end

-- Where the chip points for the party's pad: the pad, or the gate while the player is beside or behind the lot
-- (its side hedges are 8 studs high; the low front wall can be jumped, so from the front the pad is fine).
function Guide.partyTarget(): Vector3
	local party = WorldSpec.Party
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local stageTip = party.stage + Vector3.new(0, 9, 0)
	if not root then
		return stageTip
	end
	local p = root.Position
	if WorldSpec.inParty(p) then
		return stageTip
	end
	if p.Z < party.gateZ - 2 or (math.abs(p.X) > party.lotHalfX - 2 and p.Z < party.gateZ + 10) then
		-- Beside or behind the lot: round to the gate first.
		return Vector3.new(0, 9, party.gateZ + 6)
	end
	return stageTip
end

-- What the guide shows: nil hides it. spec:
--   world     the point the arrow's tip marks (Vector3), or party = true for the party's pad (Guide.partyTarget)
--   dock      a button to stand beside instead (SHOW OFF on the pad)
--   text      the words; glyph: an image beside them (a gamepad's button)
--   quiet     the after-the-tutorial form: smaller, no pop, no ring, no bob
--   color     a palette name for the quiet form (default pink)
--   quick     the stalled form: the bob quickens
function Guide.set(newSpec)
	local was = spec
	spec = newSpec
	if not newSpec and chip then
		chip.frame.Visible = false
		current = { mode = "hidden" }
	end
	if newSpec and (not was or was.quiet ~= newSpec.quiet or was.text ~= newSpec.text) then
		shownSince = 0 -- a new message arrives with its pop
	end
end

function Guide.get()
	return spec
end

function Guide.state()
	return current
end

local function project(world: Vector3): (Vector2, boolean, boolean)
	local camera = workspace.CurrentCamera
	local root = Hud.elements().root
	local point, onScreen = camera:WorldToViewportPoint(world)
	local p = (Vector2.new(point.X, point.Y) - root.AbsolutePosition) / k()
	return p, point.Z > 0, onScreen
end

-- The chip's box with its arrow on the side facing `angle` (radians, screen space), centred at `center`.
local function place(center: Vector2, angle: number, bob: number)
	local body = chip.body
	local s = k()
	local size = body.AbsoluteSize / s
	local dir = Vector2.new(math.cos(angle), math.sin(angle))
	-- Distance from the centre to the box's edge along dir, plus half the arrow.
	local hx, hy = size.X / 2, size.Y / 2
	local tx = math.abs(dir.X) > 1e-3 and hx / math.abs(dir.X) or math.huge
	local ty = math.abs(dir.Y) > 1e-3 and hy / math.abs(dir.Y) or math.huge
	local reach = math.min(tx, ty) + chip.arrowSize * 0.45
	local offset = dir * bob
	chip.frame.Position = UDim2.fromOffset(center.X + offset.X, center.Y + offset.Y)
	chip.frame.Size = UDim2.fromOffset(size.X, size.Y)
	chip.arrow.Position = UDim2.new(0.5, dir.X * reach, 0.5, dir.Y * reach)
	chip.arrow.Rotation = math.deg(angle)
end

-- The chip's full rectangle (box and arrow) if its centre were at `center` with the arrow toward angle.
local function boxAt(center: Vector2, angle: number): { number }
	local size = chip.body.AbsoluteSize / k()
	local a = chip.arrowSize
	local dir = Vector2.new(math.cos(angle), math.sin(angle))
	local w, h = size.X + a * math.abs(dir.X) * 2, size.Y + a * math.abs(dir.Y) * 2
	return { center.X - w / 2, center.Y - h / 2, w, h }
end

local function update()
	if not spec then
		if chip then
			chip.frame.Visible = false
		end
		return
	end
	if not chip or chip.look ~= Theme.look or not chip.frame.Parent then
		build()
		shownSince = 0
	end
	if not chip then
		return
	end
	local glyphImage = spec.glyph
	setWords(spec.text or "", spec.quiet == true, glyphImage)
	local tint = spec.quiet and (spec.color or "pink") or "pink"
	if chip.look == "glaze" and type(tint) ~= "string" then
		tint = "orange" -- a zone's or a venue's own colour: the Glaze tag takes a palette name
	end
	if chip.tint ~= tint then
		chip.tint = tint
		if chip.look == "glaze" then
			if type(tint) == "string" then
				Kit.setTag(chip.tag, tint)
			end
		else
			chip.tag.BackgroundColor3 = type(tint) == "string" and (Theme.palette[tint] and Theme.palette[tint][2] or Theme.colors.pink) or tint
		end
	end
	local safe = Guide.safe()
	local size = chip.body.AbsoluteSize / k()
	if size.X < 2 then
		chip.frame.Visible = true -- laid out next frame
		return
	end
	local now = os.clock()
	local still = Motion.reduced() or spec.quiet
	local bobSpeed = spec.quick and 9 or 4.5
	local bob = still and 0 or math.sin(now * bobSpeed) * 5
	local mode, center, angle, trueAngle
	if spec.dock then
		local button = spec.dock
		if not drawn(button) then
			chip.frame.Visible = false
			current = { mode = "hidden" }
			return
		end
		local target = rectOf(button)
		-- SHOW OFF wears a tab standing out of its top edge: keep clear of that too.
		target = { target[1], target[2] - Guide.TAB_ROOM, target[3], target[4] + Guide.TAB_ROOM }
		local obstacles = Guide.obstacles(button, true)
		local boxSize = Vector2.new(size.X + chip.arrowSize, size.Y + chip.arrowSize)
		local topLeft, side = Guide.dock(target, boxSize, 6, obstacles, safe)
		if not topLeft then
			-- Nowhere free beside it: over it (the button is still readable around the chip).
			topLeft, side = Vector2.new(target[1] + target[3] / 2 - boxSize.X / 2, target[2] - boxSize.Y - 6), "above"
		end
		center = topLeft + boxSize / 2
		local aim = Vector2.new(target[1] + target[3] / 2, target[2] + target[4] / 2)
		angle = math.atan2(aim.Y - center.Y, aim.X - center.X)
		mode, trueAngle = "dock", angle
	else
		local world = spec.world or (spec.party and Guide.partyTarget()) or Vector3.zero
		local tip, front = project(world)
		local obstacles = Guide.obstacles(nil, true)
		local overCenter = tip - Vector2.new(0, chip.arrowSize + size.Y / 2)
		local overBox = boxAt(overCenter, math.pi / 2)
		local tipFree = front and free({ tip.X - 4, tip.Y - 4, 8, 8 }, obstacles, safe)
		local raised = nil
		if front and not (tipFree and free(overBox, obstacles, safe)) then
			-- Only the character in the way (the pad behind him, or the chip over the pad would cover him): the chip
			-- stands over his head instead, its arrow still down toward the pad.
			local character = Guide.characterRect()
			local others = Guide.obstacles(nil, false)
			if character and free({ tip.X - 4, tip.Y - 4, 8, 8 }, others, safe) then
				local c = Vector2.new(tip.X, math.min(overCenter.Y, character[2] - chip.arrowSize - size.Y / 2 - 4))
				if free(boxAt(c, math.pi / 2), obstacles, safe) then
					raised = c
				end
			end
		end
		if front and tipFree and free(overBox, obstacles, safe) then
			mode, center, angle, trueAngle = "over", overCenter, math.pi / 2, math.pi / 2
		elseif raised then
			mode, center, angle, trueAngle = "over", raised, math.pi / 2, math.pi / 2
		else
			-- The edge: along the ray from the screen's middle to the target (mirrored when it is behind).
			local middle = Vector2.new(safe[1] + safe[3] / 2, safe[2] + safe[4] / 2)
			local toward = front and tip or (middle - (tip - middle))
			local d = toward - middle
			if d.Magnitude < 1 then
				d = Vector2.new(0, 1)
			end
			local reachX = safe[3] / 2 - size.X / 2 - chip.arrowSize
			local reachY = safe[4] / 2 - size.Y / 2 - chip.arrowSize
			local unit = d.Unit
			local t = math.min(math.abs(unit.X) > 1e-3 and reachX / math.abs(unit.X) or math.huge, math.abs(unit.Y) > 1e-3 and reachY / math.abs(unit.Y) or math.huge)
			if front then
				t = math.min(t, d.Magnitude) -- in view but under the HUD: no further out than the target
			end
			local ideal = middle + unit * t
			local function angleFrom(c: Vector2): number
				local v = toward - c
				return math.atan2(v.Y, v.X)
			end
			center = ideal
			if not free(boxAt(ideal, angleFrom(ideal)), obstacles, safe) then
				-- The nearest free point round the inner rectangle (and a ring further in).
				local best, bestDistance = nil, math.huge
				for _, inset in { 0, 0.22, 0.42 } do
					local rx, ry = reachX * (1 - inset), reachY * (1 - inset)
					for i = 0, 71 do
						local a = i / 72 * 2 * math.pi
						local u = Vector2.new(math.cos(a), math.sin(a))
						local tt = math.min(math.abs(u.X) > 1e-3 and rx / math.abs(u.X) or math.huge, math.abs(u.Y) > 1e-3 and ry / math.abs(u.Y) or math.huge)
						local c = middle + u * tt
						local distance = (c - ideal).Magnitude
						if distance < bestDistance and free(boxAt(c, angleFrom(c)), obstacles, safe) then
							best, bestDistance = c, distance
						end
					end
					if best then
						break
					end
				end
				center = best or ideal
			end
			angle = angleFrom(center)
			mode, trueAngle = "edge", angle
		end
	end
	if not chip.frame.Visible or shownSince == 0 then
		chip.frame.Visible = true
		shownSince = now
		if not spec.quiet then
			Kit.pop(chip.frame, 0.3, 0.35)
			ringOnce()
		end
	end
	place(center, angle, bob)
	local box = boxAt(center, angle)
	current = { mode = mode, rect = box, text = spec.text, angle = math.deg(angle), trueAngle = math.deg(trueAngle), quiet = spec.quiet == true, textPoints = chip.label.TextSize * Hud.layoutInfo().scale }
end

-- The pad's pulse -------------------------------------------------------------------------------------------
local RING_PARTS = 32
local function buildPad()
	local folder = Instance.new("Folder")
	folder.Name = "TutorialPadPulse"
	folder.Parent = workspace:FindFirstChild("ClientFX") or workspace
	local parts = {}
	for i = 1, RING_PARTS do
		local part = Instance.new("Part")
		part.Name = "Ring"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = Theme.palette.pink[2]
		part.Transparency = 1
		part.Size = Vector3.new(0.6, 0.12, 1)
		part.Parent = folder
		parts[i] = part
	end
	pad = { folder = folder, parts = parts }
end

local function setRing(radius: number, transparency: number)
	local center = WorldSpec.Party.stage + Vector3.new(0, 0.08, 0)
	local length = 2 * math.pi * radius / RING_PARTS + 0.15
	for i, part in pad.parts do
		local a = (i - 0.5) / RING_PARTS * 2 * math.pi
		local p = center + Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius)
		part.Size = Vector3.new(0.7, 0.12, length)
		part.CFrame = CFrame.lookAt(p, p + Vector3.new(-math.sin(a), 0, math.cos(a)))
		part.Transparency = transparency
	end
end

function Guide.pulsePad(on: boolean)
	if on == padOn then
		return
	end
	padOn = on
	if not pad then
		buildPad()
	end
	if not on then
		setRing(WorldSpec.Party.stageRadius, 1)
	end
end

local function updatePad()
	if not padOn or not pad then
		return
	end
	local rim = WorldSpec.Party.stageRadius
	if Motion.reduced() then
		-- Still: a steady ring on the rim.
		if not padStill then
			padStill = true
			setRing(rim + 0.4, 0.35)
		end
		return
	end
	padStill = false
	local phase = (os.clock() % Guide.PULSE_EVERY) / Guide.PULSE_EVERY
	local ease = 1 - (1 - phase) ^ 2
	setRing(rim + 0.3 + ease * 5, 0.15 + 0.85 * phase)
end

function Guide.padState(): string
	return padOn and (Motion.reduced() and "still" or "pulsing") or "off"
end

-- For the lab: where the chip would point right now and how true its arrow is (edge state).
function Guide.describe(): string
	local c = current
	if c.mode == "hidden" then
		return "hidden"
	end
	local r = c.rect
	return string.format("%s%s '%s' rect %d,%d %dx%d arrow %.0f text %.1fpt", c.mode, c.quiet and "(quiet)" or "", tostring(c.text), r[1], r[2], r[3], r[4], c.angle, c.textPoints or 0)
end

-- The true direction to the target from the chip (for the guide test): the angle, in degrees, from the chip's
-- centre to the target's place on screen (mirrored when behind the camera).
function Guide.trueDirection(): number?
	if not spec or spec.dock or current.mode == "hidden" then
		return nil
	end
	local world = spec.world or (spec.party and Guide.partyTarget()) or Vector3.zero
	local tip, front = project(world)
	local safe = Guide.safe()
	local middle = Vector2.new(safe[1] + safe[3] / 2, safe[2] + safe[4] / 2)
	local toward = front and tip or (middle - (tip - middle))
	local r = current.rect
	local c = Vector2.new(r[1] + r[3] / 2, r[2] + r[4] / 2)
	local v = toward - c
	return math.deg(math.atan2(v.Y, v.X))
end

function Guide.init()
	RunService.RenderStepped:Connect(function()
		update()
		updatePad()
	end)
	Theme.lookChanged:Connect(function()
		if chip then
			build()
		end
	end)
end

return Guide
