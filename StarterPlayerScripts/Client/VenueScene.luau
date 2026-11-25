-- The parts of a venue that talk to you: the guest list by the door (your name is on it, or it
-- says what you still need), the bouncers' one-liners, the sign over a stage you may not use yet,
-- the LED wall and the marquee that put the current performer's name in lights, and the payout
-- that pops over a performer's head for everyone watching.
--
-- All of it is client-side dressing on parts the server only tagged (GuestList, LedWall, Marquee).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Venues = require(ReplicatedStorage.Shared.Venues)
local Crowd = require(script.Parent.Crowd)
local State = require(script.Parent.State)
local WorldFX = require(script.Parent.WorldFX)

local VenueScene = {}

local localPlayer = Players.LocalPlayer
local LOCKED_A = Color3.fromRGB(255, 140, 40)
local LOCKED_B = Color3.fromRGB(255, 236, 200)
local INK = Color3.fromRGB(8, 9, 18)
local BAR_COLORS = { Color3.fromRGB(255, 70, 170), Color3.fromRGB(60, 225, 255), Color3.fromRGB(255, 205, 80), Color3.fromRGB(150, 100, 255) }

local scenes = {} -- [venue id] = { venue, guestLists, walls, marquees, stageSign, bubbles, show }
local sceneList = {}
local popFolder

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

local function hash(a: number, b: number): number
	local x = math.sin(a * 127.1 + b * 311.7) * 43758.5453
	return x - math.floor(x)
end

local function label(props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	l.Font = Enum.Font.Bangers
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	for key, value in props do
		(l :: any)[key] = value
	end
	return l
end

local function outline(instance, color: Color3?, thickness: number?)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or INK
	stroke.Thickness = thickness or 3
	stroke.Parent = instance
	return stroke
end

local function cameraDistance(position: Vector3): number
	local camera = workspace.CurrentCamera
	return camera and (camera.CFrame.Position - position).Magnitude or math.huge
end

local function characterPosition(): Vector3?
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and root.Position or nil
end

-- Guest list ----------------------------------------------------------------------------------------
local REGULARS = { "Coach Dave", "Big Lungs Larry", "xX_Dribbl3r_Xx", "The Mailman", "a pigeon" }

local function buildGuestList(scene, board)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "GuestList"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.25
	label({ Name = "Title", Size = UDim2.new(1, -16, 0, 44), Position = UDim2.fromOffset(8, 8), Text = "GUEST LIST", TextColor3 = Color3.fromRGB(30, 24, 36), Parent = gui })
	label({ Name = "Sub", Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 52), Font = Enum.Font.GothamBold, Text = "tonight's performers", TextColor3 = Color3.fromRGB(110, 100, 120), Parent = gui })
	for i, name in REGULARS do
		label({ Size = UDim2.new(1, -28, 0, 26), Position = UDim2.fromOffset(14, 60 + i * 30), Font = Enum.Font.PermanentMarker, Text = name, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(60, 54, 70), Parent = gui })
	end
	local you = Instance.new("Frame")
	you.Name = "You"
	you.Position = UDim2.new(0, 8, 1, -88)
	you.Size = UDim2.new(1, -16, 0, 80)
	you.BorderSizePixel = 0
	you.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = you
	local name = label({ Name = "Name", Size = UDim2.new(1, -12, 0, 40), Position = UDim2.fromOffset(6, 4), Font = Enum.Font.PermanentMarker, Text = localPlayer.DisplayName, Parent = you })
	local status = label({ Name = "Status", Size = UDim2.new(1, -12, 0, 30), Position = UDim2.fromOffset(6, 46), Font = Enum.Font.GothamBlack, Text = "", Parent = you })
	gui.Parent = board
	table.insert(scene.guestLists, { board = board, you = you, name = name, status = status, state = nil })
end

local function refreshGuestList(scene, entry)
	local venue = scene.venue
	local open = Venues.unlocked(venue, State.data)
	local counter = Venues.requirementCounter(venue, State.data)
	local key = open and "open" or (counter or "closed")
	if entry.state == key then
		return
	end
	entry.state = key
	if open then
		entry.you.BackgroundColor3 = Color3.fromRGB(60, 190, 110)
		entry.name.Text = "✔ " .. localPlayer.DisplayName
		entry.status.Text = "ON THE LIST"
	else
		entry.you.BackgroundColor3 = Color3.fromRGB(220, 70, 80)
		entry.name.Text = localPlayer.DisplayName
		entry.status.Text = counter and (counter .. " ⚡") or "NOT ON THE LIST"
	end
end

-- Speech bubbles for the bouncers ---------------------------------------------------------------------
local function buildBubble(head)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Bubble"
	gui.ResetOnSpawn = false
	gui.Size = UDim2.fromScale(11, 3.2)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4.4, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 60
	gui.Adornee = head
	gui.Enabled = false
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 0.82)
	frame.BackgroundColor3 = Color3.fromRGB(250, 250, 255)
	frame.BorderSizePixel = 0
	frame.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.3, 0)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Color = INK
	stroke.Thickness = 3
	stroke.Parent = frame
	local tail = label({ Name = "Tail", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.74), Size = UDim2.fromScale(0.12, 0.3), Font = Enum.Font.GothamBlack, Text = "▼", TextColor3 = Color3.fromRGB(250, 250, 255), Parent = gui })
	outline(tail, INK, 3)
	local text = label({ Name = "Text", Position = UDim2.fromScale(0.04, 0.08), Size = UDim2.fromScale(0.92, 0.84), Font = Enum.Font.FredokaOne, Text = "", TextColor3 = Color3.fromRGB(30, 26, 44), TextWrapped = true, Parent = frame })
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	return { gui = gui, text = text, head = head }
end

local function bouncerLine(venue, index: number, lockedIn: boolean): string
	if lockedIn then
		return index == 1 and "HUSS." or "...HUSS. HUSS. HUSS."
	end
	if Venues.unlocked(venue, State.data) then
		return index == 1 and "You're on the list. The stage is yours." or "Go on. They're waiting."
	end
	local counter = Venues.requirementCounter(venue, State.data)
	if index == 1 then
		return "Watching is free. The stage is guest list only."
	end
	return counter and string.format("%s ⚡. Come back when it's full.", counter) or (Venues.requirementText(venue) .. ". Then we talk.")
end

-- Sign over a stage ---------------------------------------------------------------------------------
local function buildStageSign(scene)
	local venue = scene.venue
	local part = Instance.new("Part")
	part.Name = venue.id .. "StageSign"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.new(1, 1, 1)
	part.CFrame = CFrame.new(venue.stage + Vector3.new(0, 9.5, 0))
	part.Parent = popFolder
	local gui = Instance.new("BillboardGui")
	gui.Name = "StageSign"
	gui.ResetOnSpawn = false
	gui.Size = UDim2.fromScale(15, 4.6)
	gui.LightInfluence = 0
	gui.MaxDistance = 130
	gui.Adornee = part
	gui.Enabled = false
	local title = label({ Name = "Title", Size = UDim2.fromScale(1, 0.56), Text = "", Parent = gui })
	outline(title, INK, 4)
	local sub = label({ Name = "Sub", Position = UDim2.fromScale(0, 0.58), Size = UDim2.fromScale(1, 0.4), Font = Enum.Font.FredokaOne, Text = "", Parent = gui })
	outline(sub, INK, 3)
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	scene.stageSign = { gui = gui, title = title, sub = sub, state = nil }
end

local function refreshStageSign(scene, position: Vector3?)
	local sign = scene.stageSign
	local venue = scene.venue
	local open = Venues.unlocked(venue, State.data)
	local shows = ((State.get("venues") or {}).shows or {})[venue.id] or 0
	local counter = Venues.requirementCounter(venue, State.data)
	-- On the stage itself the SHOW OFF button already says all of this.
	local onStage = position ~= nil and (Vector3.new(position.X, 0, position.Z) - Vector3.new(venue.stage.X, 0, venue.stage.Z)).Magnitude < venue.stageRadius + 3
	local key = onStage and "onstage" or (open and (shows > 0 and "used" or "new") or ("closed" .. tostring(counter)))
	if sign.state == key then
		return
	end
	sign.state = key
	if onStage then
		sign.gui.Enabled = false
	elseif not open then
		sign.gui.Enabled = true
		sign.title.Text = "🔒 GUEST LIST ONLY"
		sign.title.TextColor3 = Color3.fromRGB(255, 96, 110)
		sign.sub.Text = Venues.requirementText(venue) .. (counter and ("   ·   " .. counter) or "")
		sign.sub.TextColor3 = Color3.new(1, 1, 1)
	elseif shows == 0 and venue.powerMult > 1 then
		sign.gui.Enabled = true
		sign.title.Text = "YOU'RE ON THE LIST"
		sign.title.TextColor3 = venue.color
		sign.sub.Text = string.format("x%s HUSS POWER on this stage", tostring(venue.powerMult))
		sign.sub.TextColor3 = Color3.new(1, 1, 1)
	else
		sign.gui.Enabled = false
	end
end

-- LED wall ------------------------------------------------------------------------------------------
local BAR_COUNT = 26

local function buildWall(scene, part)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Screen"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 12
	gui.LightInfluence = 0
	gui.Brightness = 2
	gui.ClipsDescendants = true
	local width = part.Size.X * 12
	local height = part.Size.Y * 12
	local bars = {}
	local pitch = width / BAR_COUNT
	for i = 1, BAR_COUNT do
		local bar = Instance.new("Frame")
		bar.Name = "Bar"
		bar.AnchorPoint = Vector2.new(0, 1)
		bar.Position = UDim2.fromOffset((i - 1) * pitch + 4, height)
		bar.Size = UDim2.fromOffset(pitch - 8, 20)
		bar.BorderSizePixel = 0
		bar.BackgroundColor3 = BAR_COLORS[i % #BAR_COLORS + 1]
		bar.BackgroundTransparency = 0.35
		bar.Parent = gui
		bars[i] = bar
	end
	local title = label({ Name = "Title", Position = UDim2.fromScale(0.04, 0.08), Size = UDim2.fromScale(0.92, 0.5), Text = scene.venue.name, TextColor3 = scene.venue.color, ZIndex = 2, Parent = gui })
	outline(title, INK, 6)
	local sub = label({ Name = "Sub", Position = UDim2.fromScale(0.06, 0.6), Size = UDim2.fromScale(0.88, 0.2), Font = Enum.Font.FredokaOne, Text = "", ZIndex = 2, Parent = gui })
	outline(sub, INK, 4)
	gui.Parent = part
	table.insert(scene.walls, { part = part, bars = bars, title = title, sub = sub, height = height, lastStep = -1 })
end

local IDLE_LINES = { "DJ LUNGS  ·  ALL NIGHT", "NO HUSSING INDOORS", "PERFORMERS BY GUEST LIST ONLY" }

local function refreshWall(scene, wall, beat: number, locked: number)
	local step = math.floor(beat * 4)
	if step == wall.lastStep then
		return
	end
	wall.lastStep = step
	local kick = math.max(0, 1 - (beat % 1) * 3.2)
	local lockedIn = locked > 0.985
	for i, bar in wall.bars do
		local level = 0.08 + hash(i, step) * 0.62 * (0.4 + kick * 0.6) + locked * 0.2
		bar.Size = UDim2.fromOffset(bar.Size.X.Offset, wall.height * level)
		bar.BackgroundColor3 = BAR_COLORS[(i + math.floor(step / 16)) % #BAR_COLORS + 1]:Lerp(LOCKED_A, locked)
	end
	local venue = scene.venue
	local show = scene.show
	local now = serverNow()
	if lockedIn then
		wall.title.Text = "LOCKED IN"
		wall.title.TextColor3 = step % 4 < 2 and LOCKED_A or LOCKED_B
		wall.sub.Text = "HUSS  ·  HUSS  ·  HUSS"
	elseif show and now < show.untilTime then
		wall.title.Text = show.name
		wall.title.TextColor3 = Color3.new(1, 1, 1)
		if now < show.endsAt then
			wall.sub.Text = string.format("%s   ·   INSPIRED %d / %d", show.move, Crowd.inspiredCount(venue.id), venue.npcCount)
		else
			wall.sub.Text = string.format("+%s ⚡   ·   INSPIRED %d / %d", Format.number(show.payout), show.inspired, venue.npcCount)
		end
		wall.sub.TextColor3 = Color3.fromRGB(255, 205, 80)
	else
		wall.title.Text = venue.name
		wall.title.TextColor3 = venue.color
		wall.sub.Text = IDLE_LINES[math.floor(now / 6) % #IDLE_LINES + 1]
		wall.sub.TextColor3 = Color3.fromRGB(235, 238, 250)
	end
end

local function refreshMarquee(scene, entry)
	local show = scene.show
	local now = serverNow()
	local text
	if scene.lockedIn then
		text = "EVERYONE IN HERE IS LOCKED IN"
	elseif show and now < show.endsAt then
		text = "NOW PERFORMING:  " .. show.name
	elseif show and now < show.untilTime then
		text = string.format("%s   +%s", show.name, Format.number(show.payout))
	else
		text = entry.idle
	end
	if entry.label.Text ~= text then
		entry.label.Text = text
	end
end

-- Public ------------------------------------------------------------------------------------------
-- Someone started a show-off at this venue: their name goes up in lights.
function VenueScene.showPerformer(venue, info)
	local scene = scenes[venue.id]
	if not scene then
		return
	end
	local move = Config.Moves[info.move]
	scene.show = {
		name = string.upper(info.name or "?"),
		move = move and string.upper(move.name) or "",
		payout = info.payout or 0,
		inspired = info.inspired or 0,
		endsAt = info.t0 + info.duration,
		untilTime = info.t0 + info.duration + 7,
	}
end

-- What a show was worth, floating over the performer for everyone else to see.
function VenueScene.payoutPop(character: Model?, info)
	local head = character and character:FindFirstChild("Head")
	if not head then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "PayoutPop"
	gui.ResetOnSpawn = false
	gui.Size = UDim2.fromScale(12, 3.4)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 260
	gui.AlwaysOnTop = true
	gui.Adornee = head
	local text = label({ Size = UDim2.fromScale(1, 1), Text = "+" .. Format.number(info.payout or 0) .. " ⚡", TextColor3 = Color3.fromRGB(255, 205, 80), Parent = gui })
	local stroke = outline(text, INK, 4)
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = text
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	task.spawn(function()
		local start = os.clock()
		local life = 2.6
		while os.clock() - start < life and gui.Parent do
			local k = (os.clock() - start) / life
			scale.Scale = k < 0.12 and (0.4 + k / 0.12 * 0.75) or (1.15 - math.min(1, (k - 0.12) / 0.2) * 0.15)
			gui.StudsOffsetWorldSpace = Vector3.new(0, 5 + k * 3.5, 0)
			local fade = k < 0.7 and 0 or (k - 0.7) / 0.3
			text.TextTransparency = fade
			stroke.Transparency = fade
			RunService.Heartbeat:Wait()
		end
		gui:Destroy()
	end)
end

function VenueScene.setLockedIn(venueId: string, lockedIn: boolean)
	local scene = scenes[venueId]
	if scene then
		scene.lockedIn = lockedIn
	end
end

function VenueScene.init()
	local clientFx = workspace:FindFirstChild("ClientFX")
	popFolder = Instance.new("Folder")
	popFolder.Name = "VenueScene"
	popFolder.Parent = clientFx or workspace

	for _, venue in Venues.list do
		local scene = { venue = venue, guestLists = {}, walls = {}, marquees = {}, bubbles = {}, show = nil, lockedIn = false }
		scenes[venue.id] = scene
		table.insert(sceneList, scene)
		buildStageSign(scene)
	end
	local function sceneOf(instance)
		return scenes[instance:GetAttribute("Venue") or "party"]
	end
	for _, board in CollectionService:GetTagged("GuestList") do
		local scene = sceneOf(board)
		if scene then
			buildGuestList(scene, board)
		end
	end
	for _, part in CollectionService:GetTagged("LedWall") do
		local scene = sceneOf(part)
		if scene then
			buildWall(scene, part)
		end
	end
	for _, part in CollectionService:GetTagged("Marquee") do
		local scene = sceneOf(part)
		local gui = part:FindFirstChild("Sign")
		local text = gui and gui:FindFirstChild("Label")
		if scene and text then
			table.insert(scene.marquees, { label = text, idle = text.Text })
		end
	end
	for _, scene in sceneList do
		for index, npc in Crowd.findKind(scene.venue.id, "bouncer") do
			local bubble = buildBubble(npc.head)
			bubble.index = index
			table.insert(scene.bubbles, bubble)
		end
	end

	-- Fast things (the wall's visualiser) every frame when close; the rest a few times a second.
	local slow = 0
	RunService.Heartbeat:Connect(function(dt)
		local now = serverNow()
		for _, scene in sceneList do
			for _, wall in scene.walls do
				if cameraDistance(wall.part.Position) < 260 then
					local beat = WorldFX.beatOf and WorldFX.beatOf(scene.venue.id, now) or now * Crowd.bpm(scene.venue.id) / 60
					refreshWall(scene, wall, beat, WorldFX.lockedFraction(scene.venue.id))
				end
			end
		end
		slow += dt
		if slow < 0.33 or not State.ready then
			return
		end
		slow = 0
		local position = characterPosition()
		for _, scene in sceneList do
			refreshStageSign(scene, position)
			for _, entry in scene.guestLists do
				refreshGuestList(scene, entry)
			end
			for _, entry in scene.marquees do
				refreshMarquee(scene, entry)
			end
			for _, bubble in scene.bubbles do
				local near = position ~= nil and (position - bubble.head.Position).Magnitude < 24
				if near then
					bubble.text.Text = bouncerLine(scene.venue, bubble.index, scene.lockedIn)
				end
				bubble.gui.Enabled = near
			end
		end
	end)
end

return VenueScene
