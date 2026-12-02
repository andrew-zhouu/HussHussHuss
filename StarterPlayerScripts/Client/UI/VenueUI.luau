-- Venue UI: the "next venue" tracker in the HUD, the VENUES panel (the ladder of places to
-- perform and the training zones, with what each one needs and gives), and the card that pops
-- when you get on a list.
--
-- Built from Kit's design foundations (card, badge, pill, progress, button3d, ribbon). The panel
-- is also where fast travel will live: every venue card already has its action button.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Signal = require(ReplicatedStorage.Shared.Signal)
local TrainingZones = require(ReplicatedStorage.Shared.TrainingZones)
local Venues = require(ReplicatedStorage.Shared.Venues)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local Audio = require(script.Parent.Parent.Audio)
local State = require(script.Parent.Parent.State)
local VFX = require(script.Parent.Parent.VFX)
local Hud = require(script.Parent.Hud)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Panels = require(script.Parent.Panels)
local Theme = require(script.Parent.Theme)

local VenueUI = {}

VenueUI.tracked = nil -- venue or training zone the player is being guided to (Onboarding draws the marker)
VenueUI.trackChanged = Signal.new() -- (venue or zone?)

local C = Theme.colors
local localPlayer = Players.LocalPlayer

local tracker, trackerBadge, trackerCaption, trackerName, trackerBar, trackerGo
local trackerState = nil
local celebration

local function characterPosition(): Vector3?
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and root.Position or nil
end

local function currentVenueId(): string?
	local position = characterPosition()
	return position and WorldSpec.venueAround(position) or nil
end

local function currentZoneId(): string?
	local position = characterPosition()
	return position and WorldSpec.trainingZoneAt(position) or nil
end

-- Where the player is standing (the Glaze VENUES window's YOU ARE HERE).
VenueUI.currentVenueId = currentVenueId
VenueUI.currentZoneId = currentZoneId

-- Guide the player to a venue or a training zone (nil stops guiding).
function VenueUI.track(venue)
	if VenueUI.tracked == venue then
		return
	end
	VenueUI.tracked = venue
	VenueUI.trackChanged:Fire(venue)
	Panels.refresh()
end

-- HUD tracker ---------------------------------------------------------------------------------------
-- The Glaze card (UI Overhaul 2.0): a navy plate on its lip (Kit.capsule), the venue's icon breaking
-- out of its left end instead of a tile, the same three lines beside it. The face is the classic
-- card's height; the lip adds to it.
-- 2026-11-25 (the HUD's readability pass): the caption 13 and the action line 15 (were 11 and 13), the
-- face 8 taller for them.
local GLAZE_CARD = { width = 240, face = 58, radius = 18, gloss = 0.75, icon = 60, iconCentre = Vector2.new(28, 26), left = 62, caption = 13, name = 20, go = 15 }

local function trackerHit(card)
	card.Activated:Connect(function()
		if Kit.clickSound then
			Kit.clickSound()
		end
		Panels.open("venues")
	end)
	Kit.registry.VenueTracker = function()
		Panels.open("venues")
	end
end

local function buildGlazeTracker()
	local spec = GLAZE_CARD
	local lip = Theme.glaze.lip.capsule
	local card = Kit.make("TextButton", {
		Name = "VenueTracker",
		Size = UDim2.fromOffset(spec.width, spec.face + lip),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		Parent = Hud.slot("goal"),
	})
	card:SetAttribute("Look", "glaze")
	tracker = card
	Kit.capsule({ Name = "Plate", Size = UDim2.fromScale(1, 1), FaceHeight = spec.face, Color = "navy", Lip = lip, Radius = spec.radius, Gloss = spec.gloss, ZIndex = 1, Parent = card })
	trackerBadge = Kit.icon("🎧", { Name = "Badge", Size = spec.icon, Look = "glaze", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(spec.iconCentre.X, spec.iconCentre.Y), Rotation = Theme.glaze.icons.tilt, ZIndex = 6, Parent = card })
	trackerCaption = Kit.text({ Name = "Caption", Position = UDim2.fromOffset(spec.left, 5), Size = UDim2.new(1, -spec.left - 8, 0, spec.caption + 1), Font = Theme.fontBodyHeavy, Text = "NEXT VENUE", TextSize = spec.caption, TextColor3 = Color3.fromRGB(197, 204, 255), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, Parent = card })
	trackerName = Kit.text({ Name = "Name", Position = UDim2.fromOffset(spec.left, 19), Size = UDim2.new(1, -spec.left - 8, 0, spec.name + 1), Font = Theme.fontDisplay, Text = "", TextSize = spec.name, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, Parent = card })
	Kit.textStroke(trackerName, Theme.ink, 2)
	trackerBar = Kit.progress({ Position = UDim2.fromOffset(spec.left, 43), Size = UDim2.new(1, -spec.left - 12, 0, 10), Color = "gold", ZIndex = 6, Parent = card })
	trackerGo = Kit.text({ Name = "Go", Position = UDim2.fromOffset(spec.left, 40), Size = UDim2.new(1, -spec.left - 8, 0, spec.go + 1), Font = Theme.fontUI, Text = "", TextSize = spec.go, TextColor3 = Color3.fromRGB(150, 255, 160), TextXAlignment = Enum.TextXAlignment.Left, Visible = false, ZIndex = 6, Parent = card })
	Kit.textStroke(trackerGo, Theme.ink, 1.5)
	trackerHit(card)
end

local function buildTracker()
	-- Built again in the new look when it changes.
	if tracker then
		tracker:Destroy()
		tracker = nil
		trackerState = nil
	end
	if Theme.look == "glaze" then
		buildGlazeTracker()
		return
	end
	-- The next goal: a compact card in the HUD's goal slot (where it sits is the HUD layout's
	-- business). The venue's badge, what it is, and how far you are; the card opens VENUES.
	local card = Kit.make("TextButton", {
		Name = "VenueTracker",
		Size = UDim2.fromOffset(232, 50),
		BackgroundColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		Parent = Hud.slot("goal"),
	})
	Kit.corner(card, 14)
	Kit.stroke(card, Theme.ink, Theme.strokeSmall)
	Kit.shade(card, Theme.palette.navy)
	tracker = card
	trackerBadge = Kit.badge({ Size = 40, Position = UDim2.fromOffset(5, 5), Icon = "🎧", Color = C.power, ZIndex = 3, Parent = card })
	trackerCaption = Kit.text({ Name = "Caption", Position = UDim2.fromOffset(52, 4), Size = UDim2.new(1, -60, 0, 13), Font = Theme.fontBodyHeavy, Text = "NEXT VENUE", TextSize = 11, TextColor3 = Color3.fromRGB(190, 205, 255), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = card })
	trackerName = Kit.text({ Name = "Name", Position = UDim2.fromOffset(52, 16), Size = UDim2.new(1, -60, 0, 18), Font = Theme.fontDisplay, Text = "", TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = card })
	Kit.textStroke(trackerName, Theme.ink, 2)
	trackerBar = Kit.progress({ Position = UDim2.fromOffset(52, 36), Size = UDim2.new(1, -62, 0, 10), Color = "gold", ZIndex = 3, Parent = card })
	trackerGo = Kit.text({ Name = "Go", Position = UDim2.fromOffset(52, 33), Size = UDim2.new(1, -60, 0, 14), Font = Theme.fontUI, Text = "", TextSize = 13, TextColor3 = Color3.fromRGB(150, 255, 160), TextXAlignment = Enum.TextXAlignment.Left, Visible = false, ZIndex = 3, Parent = card })
	Kit.textStroke(trackerGo, Theme.ink, 1.5)
	local hit = card
	hit.Activated:Connect(function()
		if Kit.clickSound then
			Kit.clickSound()
		end
		Panels.open("venues")
	end)
	Kit.registry.VenueTracker = function()
		Panels.open("venues")
	end
end

local function refreshTracker()
	if not tracker then
		return
	end
	local derived = State.derived()
	local tutorialDone = require(script.Parent.Reveal).menuShown() -- arrives with the menu (the tutorial's Reveal)
	if not derived or not tutorialDone or Hud.cinematic then
		tracker.Visible = false
		return
	end
	local data = State.data
	local nextVenue = Venues.nextLocked(data)
	local best = Venues.best(data)
	local here = currentVenueId()
	local venue, state
	if nextVenue then
		venue = nextVenue
		state = "locked:" .. tostring(Venues.requirementCounter(nextVenue, data))
	elseif best.order > 1 and here ~= best.id then
		venue = best
		state = "go"
	end
	if not venue then
		tracker.Visible = false
		trackerState = nil
		return
	end
	tracker.Visible = true
	local key = venue.id .. state
	if key == trackerState then
		return
	end
	trackerState = key
	if tracker:GetAttribute("Look") == "glaze" then
		-- The icon alone, no tile behind it.
		Icons.apply(trackerBadge, venue.icon, "glaze")
	else
		trackerBadge.Icon.Text = venue.icon
		trackerBadge.Tint.Color = ColorSequence.new(Kit.lighter(venue.color, 0.3), Kit.darker(venue.color, 0.15))
	end
	trackerName.Text = venue.name
	trackerName.TextColor3 = venue.color
	if state == "go" then
		trackerCaption.Text = "YOU'RE ON THE LIST"
		trackerBar.frame.Visible = false
		trackerGo.Visible = true
		trackerGo.Text = string.format("x%s HUSS POWER  >>", tostring(venue.powerMult))
	else
		local progress = Venues.requirementProgress(venue, data)
		trackerCaption.Text = string.format("NEXT VENUE  ·  %d%%", math.floor(progress * 100))
		trackerBar.frame.Visible = true
		trackerGo.Visible = false
		trackerBar.set(progress, "")
	end
end

-- VENUES panel ----------------------------------------------------------------------------------------
local function buildPanel(content, refreshers)
	local list = Kit.make("ScrollingFrame", {
		Name = "Venues",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = C.panelLighter,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 32,
		Parent = content,
	})
	Kit.list(list, Enum.FillDirection.Vertical, 14)
	Kit.padding(list, 6, 6, 16, 12)

	local intro = Kit.text({
		Size = UDim2.new(1, 0, 0, 36),
		LayoutOrder = 0,
		Font = Theme.fontBody,
		Text = "Anyone can walk into any venue and watch. To perform there you have to get on its list - once.\nYou stay on it for good, through every LOCK IN. Bigger venues pay more and have tougher crowds.",
		TextSize = 15,
		TextColor3 = C.sub,
		TextWrapped = true,
		ZIndex = 33,
		Parent = list,
	})
	intro.TextXAlignment = Enum.TextXAlignment.Left

	for _, venue in Venues.list do
		local panel = Kit.card({
			Name = "Venue_" .. venue.id,
			Size = UDim2.new(1, 0, 0, 138),
			Color = C.panelLight,
			LayoutOrder = venue.order,
			ZIndex = 33,
			Parent = list,
		})
		Kit.badge({ Size = 78, Position = UDim2.fromOffset(14, 14), Icon = venue.icon, Color = venue.color, ZIndex = 35, Parent = panel })
		local rung = Kit.text({ Position = UDim2.fromOffset(14, 98), Size = UDim2.fromOffset(78, 18), Font = Theme.fontBody, Text = "VENUE " .. venue.order, TextSize = 12, TextColor3 = C.sub, ZIndex = 35, Parent = panel })
		rung.TextXAlignment = Enum.TextXAlignment.Center
		local name = Kit.text({ Position = UDim2.fromOffset(106, 6), Size = UDim2.new(1, -290, 0, 36), Font = Theme.fontComic, Text = venue.name, TextSize = 36, TextColor3 = venue.color, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 35, Parent = panel })
		Kit.textStroke(name, C.stroke, 3)
		Kit.text({ Position = UDim2.fromOffset(106, 42), Size = UDim2.new(1, -290, 0, 18), Font = Theme.fontBody, Text = string.format("%s  ·  %d %s to convert", venue.kind, venue.npcCount, venue.crowdNoun), TextSize = 14, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 35, Parent = panel })
		local pills = Kit.frame({ Position = UDim2.fromOffset(106, 64), Size = UDim2.new(1, -290, 0, 28), ZIndex = 35, Parent = panel })
		Kit.list(pills, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
		Kit.pill({ Text = string.format("⚡ x%s HUSS POWER", tostring(venue.powerMult)), TextColor = C.power, LayoutOrder = 1, ZIndex = 36, Parent = pills })
		Kit.pill({ Text = string.format("🔥 lock it in: x%s for all", tostring(venue.eventMult)), TextColor = C.orange, LayoutOrder = 2, ZIndex = 36, Parent = pills })

		local bar = Kit.progress({ Position = UDim2.fromOffset(106, 100), Size = UDim2.new(1, -290, 0, 26), TextSize = 13, ZIndex = 35, Parent = panel })
		local status = Kit.pill({ Text = "", Color = C.greenDark, Height = 28, ZIndex = 35, Parent = panel })
		status.Position = UDim2.fromOffset(106, 99)

		local button
		button = Kit.button3d({
			Name = "Venue_" .. venue.id .. "_Guide",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -16, 0.5, 0),
			Size = UDim2.fromOffset(158, 76),
			Color = C.energyDark,
			Text = "GUIDE ME",
			TextSize = 24,
			Font = Theme.fontComic,
			ZIndex = 35,
			Parent = panel,
		}, function()
			if VenueUI.tracked == venue then
				VenueUI.track(nil)
			else
				VenueUI.track(venue)
				Panels.close()
			end
		end)

		local function refresh()
			local data = State.data
			local open = Venues.unlocked(venue, data)
			local here = currentVenueId() == venue.id
			bar.frame.Visible = not open
			status.Visible = open
			if open then
				status.Label.Text = venue.requirement and "✔ YOU'RE ON THE LIST" or "✔ OPEN TO EVERYONE"
				Kit.setCardColor(panel, C.panelLight)
			else
				local counter = Venues.requirementCounter(venue, data)
				bar.set(Venues.requirementProgress(venue, data), Venues.requirementText(venue) .. (counter and ("   ·   " .. counter) or ""))
				Kit.setCardColor(panel, C.panel)
			end
			if here then
				Kit.setButton3d(button, { Text = "YOU ARE HERE", Enabled = false })
			elseif VenueUI.tracked == venue then
				Kit.setButton3d(button, { Text = "GUIDING...", Color = C.orange, Enabled = true })
			else
				Kit.setButton3d(button, { Text = "GUIDE ME", Color = C.energyDark, Enabled = true })
			end
		end
		table.insert(refreshers, refresh)
		refresh()
	end

	-- Training zones: where the HUSS Energy comes from.
	local zoneHeader = Kit.frame({ Name = "ZonesHeader", Size = UDim2.new(1, 0, 0, 50), LayoutOrder = 50, ZIndex = 33, Parent = list })
	local zoneTitle = Kit.text({ Size = UDim2.new(1, 0, 0, 28), Font = Theme.fontComic, Text = "TRAINING ZONES", TextSize = 28, TextColor3 = C.energy, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 34, Parent = zoneHeader })
	Kit.textStroke(zoneTitle, C.stroke, 2.5)
	local zoneIntro = Kit.text({ Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 18), Font = Theme.fontBody, Text = "HUSS by hand inside one to lock in: every HUSS is worth more HUSS Energy there. Anywhere else is x1.", TextSize = 14, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 34, Parent = zoneHeader })
	zoneIntro.TextTruncate = Enum.TextTruncate.AtEnd

	for _, zone in TrainingZones.list do
		local panel = Kit.card({
			Name = "Zone_" .. zone.id,
			Size = UDim2.new(1, 0, 0, 104),
			Color = C.panelLight,
			LayoutOrder = 50 + zone.order,
			ZIndex = 33,
			Parent = list,
		})
		Kit.badge({ Size = 64, Position = UDim2.fromOffset(21, 12), Icon = zone.icon, Color = zone.color, ZIndex = 35, Parent = panel })
		local base = Kit.text({ Position = UDim2.fromOffset(14, 79), Size = UDim2.fromOffset(78, 16), Font = Theme.fontBody, Text = "ZONE x" .. tostring(zone.energyMult), TextSize = 12, TextColor3 = C.sub, ZIndex = 35, Parent = panel })
		base.TextXAlignment = Enum.TextXAlignment.Center
		local name = Kit.text({ Position = UDim2.fromOffset(106, 4), Size = UDim2.new(1, -290, 0, 30), Font = Theme.fontComic, Text = zone.name, TextSize = 30, TextColor3 = zone.color, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 35, Parent = panel })
		Kit.textStroke(name, C.stroke, 3)
		local blurb = Kit.text({ Position = UDim2.fromOffset(106, 34), Size = UDim2.new(1, -290, 0, 18), Font = Theme.fontBody, Text = zone.blurb, TextSize = 14, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 35, Parent = panel })
		blurb.TextTruncate = Enum.TextTruncate.AtEnd
		local pills = Kit.frame({ Position = UDim2.fromOffset(106, 62), Size = UDim2.new(1, -290, 0, 28), ZIndex = 35, Parent = panel })
		Kit.list(pills, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
		local multPill = Kit.pill({ Text = "", TextColor = C.energy, LayoutOrder = 1, ZIndex = 36, Parent = pills })
		local status = Kit.pill({ Text = "", Color = C.greenDark, LayoutOrder = 2, ZIndex = 36, Parent = pills })

		local button
		button = Kit.button3d({
			Name = "Zone_" .. zone.id .. "_Guide",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -16, 0.5, 0),
			Size = UDim2.fromOffset(158, 64),
			Color = C.energyDark,
			Text = "GUIDE ME",
			TextSize = 24,
			Font = Theme.fontComic,
			ZIndex = 35,
			Parent = panel,
		}, function()
			if VenueUI.tracked == zone then
				VenueUI.track(nil)
			else
				VenueUI.track(zone)
				Panels.close()
			end
		end)

		local function refresh()
			local data = State.data
			local open = TrainingZones.unlocked(zone, data)
			local level = (data.upgrades and data.upgrades.focus) or 0
			local here = currentZoneId() == zone.id
			if open then
				multPill.Label.Text = string.format("💨 %s HUSS ENERGY", Format.mult(TrainingZones.mult(zone, level)))
				status.BackgroundColor3 = C.greenDark
				status.Label.Text = zone.requirement and "✔ YOURS FOR GOOD" or "✔ OPEN TO EVERYONE"
				Kit.setCardColor(panel, C.panelLight)
			else
				multPill.Label.Text = string.format("💨 x%s HUSS ENERGY", tostring(zone.energyMult))
				status.BackgroundColor3 = C.disabled
				status.Label.Text = "🔒 " .. TrainingZones.requirementText(zone)
				Kit.setCardColor(panel, C.panel)
			end
			if here then
				Kit.setButton3d(button, { Text = "YOU ARE HERE", Enabled = false })
			elseif VenueUI.tracked == zone then
				Kit.setButton3d(button, { Text = "GUIDING...", Color = C.orange, Enabled = true })
			else
				Kit.setButton3d(button, { Text = "GUIDE ME", Color = C.energyDark, Enabled = true })
			end
		end
		table.insert(refreshers, refresh)
		refresh()
	end

	-- What is past the roadworks.
	local soon = Kit.card({ Name = "ComingSoon", Size = UDim2.new(1, 0, 0, 56), Color = C.panel, Shadow = 3, LayoutOrder = 99, ZIndex = 33, Parent = list })
	Kit.text({ Position = UDim2.fromOffset(14, 0), Size = UDim2.fromOffset(56, 56), Text = "🚧", TextSize = 30, ZIndex = 35, Parent = soon })
	local soonText = Kit.text({ Position = UDim2.fromOffset(76, 0), Size = UDim2.new(1, -92, 1, 0), Font = Theme.fontBody, Text = "More venues and training zones are being built past the roadworks on Buzzer Boulevard.", TextSize = 15, TextColor3 = C.sub, TextWrapped = true, ZIndex = 35, Parent = soon })
	soonText.TextXAlignment = Enum.TextXAlignment.Left
end

-- "You're on the list" ----------------------------------------------------------------------------------
-- `zones` = training zones that opened with the venue.
function VenueUI.celebrate(venue, zones)
	zones = zones or {}
	local extra = #zones > 0 and 28 or 0
	if celebration then
		celebration:Destroy()
		celebration = nil
	end
	local root = Hud.elements().root
	local panel, holder = Kit.card({
		Name = "VenueUnlocked",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.54),
		Size = UDim2.fromOffset(540, 326 + extra),
		Color = C.panelLight,
		Radius = 24,
		Shadow = 8,
		ZIndex = 26,
		Parent = root,
	})
	celebration = holder
	Hud.setModal("celebrate", true)
	Hud.clearBanner() -- not under a banner still fading out (the announcement queue's HOLD is shorter than a banner)
	-- Rays turning behind the venue's badge.
	local rays = Kit.icon("fx_rays", { Size = 330, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 88), Color = venue.color, ZIndex = 27, Parent = panel })
	rays.ImageTransparency = 0.45
	task.spawn(function()
		local started = os.clock()
		while rays.Parent do
			rays.Rotation = (os.clock() - started) * 22
			task.wait()
		end
	end)
	Kit.ribbon({ Text = "YOU'RE ON THE LIST!", Color = venue.color, Height = 52, TextSize = 36, ZIndex = 29, Parent = panel })
	Kit.badge({ Size = 96, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 40), Icon = venue.icon, Color = venue.color, ZIndex = 28, Parent = panel })
	local name = Kit.text({ Position = UDim2.fromOffset(0, 140), Size = UDim2.new(1, 0, 0, 48), Font = Theme.fontComic, Text = venue.name, TextSize = 52, TextColor3 = venue.color, ZIndex = 28, Parent = panel })
	Kit.textStroke(name, C.stroke, 4)
	local line = Kit.text({ Position = UDim2.fromOffset(20, 188), Size = UDim2.new(1, -40, 0, 22), Text = string.format("⚡ x%s HUSS POWER   ·   %d %s to convert", tostring(venue.powerMult), venue.npcCount, venue.crowdNoun), TextSize = 19, ZIndex = 28, Parent = panel })
	Kit.textStroke(line, C.stroke, 2)
	if #zones > 0 then
		local zone = zones[1]
		local perk = Kit.text({ Position = UDim2.fromOffset(20, 214), Size = UDim2.new(1, -40, 0, 22), Text = string.format("💨 + %s training zone: x%s HUSS ENERGY", zone.name, tostring(zone.energyMult)), TextSize = 19, TextColor3 = C.energy, ZIndex = 28, Parent = panel })
		Kit.textStroke(perk, C.stroke, 2)
	end
	local keep = Kit.text({ Position = UDim2.fromOffset(20, 216 + extra), Size = UDim2.new(1, -40, 0, 18), Font = Theme.fontBody, Text = "Yours for good. A LOCK IN never takes it away.", TextSize = 14, TextColor3 = C.sub, ZIndex = 28, Parent = panel })
	Kit.textStroke(keep, C.stroke, 2)
	local token = holder
	local function close()
		if celebration == token then
			celebration = nil
			Hud.setModal("celebrate", false)
		end
		token:Destroy()
	end
	Kit.button3d({
		Name = "VenueUnlockedGo",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(300, 64),
		Color = C.green,
		Text = "SHOW ME THE WAY",
		TextSize = 28,
		Font = Theme.fontComic,
		ZIndex = 28,
		Parent = panel,
	}, function()
		VenueUI.track(venue)
		close()
	end)
	local scale = Kit.scaleOf(holder)
	scale.Scale = 0.5
	Kit.tween(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	Audio.play("fanfare")
	Audio.play("shimmer")
	VFX.flash(venue.color, 0.25, 0.7)
	-- Guide them there whether or not they press the button.
	VenueUI.track(venue)
	task.delay(9, function()
		if token.Parent then
			close()
		end
	end)
end

function VenueUI.init()
	buildTracker()
	Theme.lookChanged:Connect(function()
		buildTracker()
		refreshTracker()
	end)
	Panels.register("venues", "🗺️  VENUES", buildPanel)
	-- SHOW OFF pressed away from a stage: guide the player to the best stage they may use.
	Hud.onGuideToStage = function()
		VenueUI.track(Venues.best(State.data))
	end

	for _, key in { "runPower", "totalPower", "rebirths", "tutorial", "derived", "venues", "zones" } do
		State.changed(key):Connect(function()
			refreshTracker()
			if Panels.current == "venues" then
				Panels.refresh()
			end
		end)
	end
	State.onReady(refreshTracker)
	local function refreshDot()
		local shows = (State.get("venues") or {}).shows or {}
		local waiting = false
		for _, venue in Venues.list do
			if venue.order > 1 and Venues.unlocked(venue, State.data) and (shows[venue.id] or 0) == 0 then
				waiting = true
			end
		end
		-- A venue you are on the list of and have never performed at: one to go and try (it pings).
		Hud.setMenuDot("venues", waiting, nil, "claim")
	end
	for _, key in { "runPower", "venues", "rebirths" } do
		State.changed(key):Connect(refreshDot)
	end
	State.onReady(refreshDot)

	local timer = 0
	RunService.Heartbeat:Connect(function(dt)
		timer += dt
		if timer < 0.5 then
			return
		end
		timer = 0
		refreshTracker()
		-- Arrived: stop guiding.
		local tracked = VenueUI.tracked
		if tracked then
			local arrived
			if tracked.energyMult then
				arrived = currentZoneId() == tracked.id
			else
				arrived = currentVenueId() == tracked.id
			end
			if arrived then
				VenueUI.track(nil)
			end
		end
	end)
end

return VenueUI
