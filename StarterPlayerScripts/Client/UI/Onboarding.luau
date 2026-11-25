-- First-session guidance. The server owns the tutorial step (profile.tutorial); this only
-- points at the next thing to do: HUSS -> walk to the party -> SHOW OFF -> buy an upgrade.
-- After the tutorial it keeps one lightweight objective marker so the loop never feels lost.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local TrainingZones = require(ReplicatedStorage.Shared.TrainingZones)
local Venues = require(ReplicatedStorage.Shared.Venues)
local WorldSpec = require(ReplicatedStorage.Shared.WorldSpec)
local State = require(script.Parent.Parent.State)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Panels = require(script.Parent.Panels)
local Results = require(script.Parent.Results)
local Theme = require(script.Parent.Theme)
local VenueUI = require(script.Parent.VenueUI)

local Onboarding = {}

local T = Config.Tutorial
local C = Theme.colors
local localPlayer = Players.LocalPlayer

local marker, markerLabel, markerDistance, markerPart
local walkSince = nil -- when the tutorial's "walk to the party" step began (its hint is brief)
local WALK_HINT_SECONDS = 6
local arrow -- bouncing pointer in the HUD
local arrowTarget = nil
local arrowOffset = Vector2.new(0, -70)

local function buildMarker()
	markerPart = Instance.new("Part")
	markerPart.Name = "ObjectiveMarker"
	markerPart.Anchored = true
	markerPart.CanCollide = false
	markerPart.CanQuery = false
	markerPart.CanTouch = false
	markerPart.Transparency = 1
	markerPart.Size = Vector3.new(1, 1, 1)
	markerPart.Parent = workspace:FindFirstChild("ClientFX") or workspace
	marker = Instance.new("BillboardGui")
	marker.Name = "Objective"
	marker.ResetOnSpawn = false -- it lives in PlayerGui: keep it when the character respawns
	marker.Size = UDim2.fromOffset(240, 96)
	marker.AlwaysOnTop = true
	marker.LightInfluence = 0
	marker.MaxDistance = 2000
	marker.Adornee = markerPart
	marker.Enabled = false
	markerLabel = Kit.text({ Size = UDim2.new(1, 0, 0, 44), Font = Theme.fontComic, Text = "SHOW OFF", TextSize = 38, TextColor3 = C.orange, Parent = marker })
	Kit.textStroke(markerLabel, C.stroke, 3)
	markerDistance = Kit.text({ Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 22), Font = Theme.fontNumber, Text = "", TextSize = 18, Parent = marker })
	Kit.textStroke(markerDistance, C.stroke, 2)
	local pointer = Kit.text({ Name = "Pointer", Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 0, 34), Text = "▼", TextSize = 34, TextColor3 = C.orange, Parent = marker })
	Kit.textStroke(pointer, C.stroke, 3)
	marker.Parent = localPlayer:WaitForChild("PlayerGui")
end

local function setMarker(position: Vector3?, text: string?, color: Color3?)
	if not position then
		marker.Enabled = false
		return
	end
	markerPart.CFrame = CFrame.new(position)
	markerLabel.Text = text or ""
	markerLabel.TextColor3 = color or C.orange
	marker.Pointer.TextColor3 = color or C.orange
	marker.Enabled = true
end

local function buildArrow()
	arrow = Kit.text({
		Name = "TutorialArrow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(80, 80),
		Text = "👇",
		TextSize = 60,
		Visible = false,
		ZIndex = 50,
		Parent = Hud.elements().root,
	})
end

local function pointAt(target, offset: Vector2?, glyph: string?)
	arrowTarget = target
	arrowOffset = offset or Vector2.new(0, -74)
	arrow.Text = glyph or "👇"
	arrow.Visible = target ~= nil
end

local function refresh()
	local derived = State.derived()
	if not derived then
		return
	end
	local step = State.get("tutorial") or T.DONE
	local energy = State.get("energy")
	local elements = Hud.elements()
	-- The tutorial happens at the party; after it the marker points at the best stage you may use.
	local stage = Venues.list[1].stage + Vector3.new(0, 11, 0)
	local full = energy >= derived.capacity * 0.999
	local enough = energy >= derived.capacity * Config.SHOWOFF_MIN_FRACTION
	local showing = Hud.cinematic

	if showing then
		Hud.setHint(nil)
		pointAt(nil)
		setMarker(nil)
		return
	end

	if step == T.HUSS then
		Hud.setHint("TAP ANYWHERE TO HUSS!   FILL THE BAR")
		pointAt(elements.hussButton, Hud.actionPointer("huss"))
		setMarker(nil)
	elseif step == T.WALK then
		-- Said once, briefly, as the tank first fills; the marker over the party and SHOW OFF's tab
		-- (GO TO A STAGE) keep pointing the way. No message held over the game while you play
		-- (Andrew, 2026-11-24).
		walkSince = walkSince or os.clock()
		Hud.setHint(os.clock() - walkSince < WALK_HINT_SECONDS and "YOU'RE FULL!   WALK TO THE PARTY" or nil)
		pointAt(nil)
		setMarker(stage, "SHOW OFF HERE", C.orange)
	elseif step == T.SHOW then
		if Hud.inShowZone and enough then
			Hud.setHint("EVERYONE'S PARTYING.   SHOW THEM!")
			pointAt(elements.showButton, Hud.actionPointer("show"))
			setMarker(nil)
		elseif enough then
			Hud.setHint("STEP ONTO THE GLOWING STAGE")
			pointAt(nil)
			setMarker(stage, "SHOW OFF HERE", C.orange)
		else
			Hud.setHint("HUSS TO FILL YOUR ENERGY, THEN COME BACK")
			pointAt(elements.hussButton, Hud.actionPointer("huss"))
			setMarker(nil)
		end
	elseif step == T.UPGRADE then
		if Results.visible then
			Hud.setHint(nil)
			pointAt(nil)
		elseif Panels.current == "upgrades" then
			Hud.setHint(nil)
			pointAt(nil)
		elseif Panels.current then
			Hud.setHint(nil)
			pointAt(nil)
		else
			Hud.setHint("SPEND YOUR HUSS POWER ON AN UPGRADE")
			-- From the side the button's group leaves free (the HUD knows which: Hud.menuPointer).
			local offset, hand = Hud.menuPointer("upgrades")
			pointAt(Hud.menuButton("upgrades"), offset, hand)
		end
		setMarker(nil)
	else
		-- Tutorial done: quiet reminders only.
		pointAt(nil)
		Hud.setHint(nil)
		local character = localPlayer.Character
		local position = character and character:GetPivot().Position or Vector3.zero
		local tracked = VenueUI.tracked
		local here = WorldSpec.venueAround(position)
		-- A training zone you have earned but never used, next to the venue you are at.
		local fresh
		local trained = (State.get("zones") or {}).seen or {}
		for _, zone in TrainingZones.list do
			if zone.venue == here and not trained[zone.id] and TrainingZones.unlocked(zone, State.data) then
				fresh = zone
			end
		end
		local level = derived.focusLevel or 0
		if tracked then
			-- Being guided somewhere (asked for it, or just earned it).
			if tracked.energyMult then
				setMarker(tracked.marker, tracked.name, tracked.color)
			else
				setMarker(tracked.stage + Vector3.new(0, 11, 0), tracked.name, tracked.color)
			end
		elseif full and not Hud.inShowZone then
			local best = Venues.best(State.data)
			setMarker(best.stage + Vector3.new(0, 11, 0), best.order > 1 and ("SHOW OFF  ·  " .. best.name) or "SHOW OFF", C.orange)
		elseif fresh and energy < derived.capacity * 0.5 then
			setMarker(fresh.marker, "TRAIN HERE  ·  " .. Format.mult(TrainingZones.mult(fresh, level)), fresh.color)
		elseif energy < derived.capacity * 0.05 and here ~= nil and derived.autoRate <= 0 then
			local zone = TrainingZones.nearest(position, State.data)
			setMarker(zone.marker, "TRAIN  ·  " .. Format.mult(TrainingZones.mult(zone, level)), C.energy)
		else
			setMarker(nil)
		end
	end
end

-- What the objective marker says right now (nil while it is hidden). For the dev tools.
function Onboarding.markerText(): string?
	if marker and marker.Enabled then
		return markerLabel.Text
	end
	return nil
end

function Onboarding.init()
	buildMarker()
	buildArrow()

	State.changed("tutorial"):Connect(function(new, old)
		if old and new == T.DONE and old < T.DONE then
			Hud.banner("LOCKED IN.", "HUSS. Show off. Upgrade. Convert the whole town.", C.orange, 3.4)
		end
		refresh()
	end)
	State.onReady(refresh)
	Panels.opened:Connect(refresh)
	Panels.closed:Connect(refresh)
	Results.closed:Connect(refresh)
	VenueUI.trackChanged:Connect(refresh)

	local timer = 0
	RunService.RenderStepped:Connect(function(dt)
		timer += dt
		if timer > 0.25 then
			timer = 0
			refresh()
			if marker.Enabled then
				local character = localPlayer.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if root then
					local flat = Vector3.new(markerPart.Position.X - root.Position.X, 0, markerPart.Position.Z - root.Position.Z)
					markerDistance.Text = string.format("%d studs", math.floor(flat.Magnitude))
				end
			end
		end
		if arrowTarget and not arrowTarget.Parent then
			-- The HUD built its buttons again (a new look, device or layout): point at the new one now.
			arrowTarget = nil
			arrow.Visible = false
			refresh()
		end
		if arrow.Visible and arrowTarget and arrowTarget.Parent then
			local hudRoot = Hud.elements().root
			local scale = hudRoot.UIScale.Scale
			local center = (arrowTarget.AbsolutePosition - hudRoot.AbsolutePosition + arrowTarget.AbsoluteSize / 2) / scale
			local bob = math.sin(os.clock() * 7) * 9
			local direction = arrowOffset.Magnitude > 0 and arrowOffset.Unit or Vector2.new(0, -1)
			arrow.Position = UDim2.fromOffset(center.X + arrowOffset.X + direction.X * bob, center.Y + arrowOffset.Y + direction.Y * bob)
			arrow.Visible = arrowTarget.Visible
		end
	end)
end

return Onboarding
