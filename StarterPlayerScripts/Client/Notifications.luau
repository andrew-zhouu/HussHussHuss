-- Server -> client one-off events: toasts, rank-ups, unlocks, cheers, town lock-in, party state.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Net = require(ReplicatedStorage.Shared.Net)
local TrainingZones = require(ReplicatedStorage.Shared.TrainingZones)
local Venues = require(ReplicatedStorage.Shared.Venues)
local Audio = require(script.Parent.Audio)
local Crowd = require(script.Parent.Crowd)
local State = require(script.Parent.State)
local VenueScene = require(script.Parent.VenueScene)
local VFX = require(script.Parent.VFX)
local WorldFX = require(script.Parent.WorldFX)
local Hud = require(script.Parent.UI.Hud)
local Panels = require(script.Parent.UI.Panels)
local Results = require(script.Parent.UI.Results)
local Theme = require(script.Parent.UI.Theme)
local VenueUI = require(script.Parent.UI.VenueUI)

local Notifications = {}

local localPlayer = Players.LocalPlayer
local lockTokens = {} -- [venue id] = token of the latest lock-in

local function serverNow()
	return workspace:GetServerTimeNow()
end

-- A whole venue is locked in until `untilTime`: its crowd HUSSes in sync, its lights go orange
-- and its DJ plays the lock-in track.
local function startLockedMode(venueId: string, untilTime: number)
	local remaining = untilTime - serverNow()
	if remaining <= 0 then
		return
	end
	local token = (lockTokens[venueId] or 0) + 1
	lockTokens[venueId] = token
	WorldFX.setTownMode(venueId, true)
	Audio.setLockedMode(venueId, true)
	VenueScene.setLockedIn(venueId, true)
	task.delay(remaining, function()
		if lockTokens[venueId] == token then
			WorldFX.setTownMode(venueId, false)
			Audio.setLockedMode(venueId, false)
			VenueScene.setLockedIn(venueId, false)
		end
	end)
end

local handlers = {}

function handlers.toast(payload)
	Hud.toast(payload.text, payload.tone)
end

-- Rank-ups. The first ones come minutes into a new game, a few show-offs apart: they are told
-- where the rank is shown, under the HUSS Power counter, without stopping anything. From
-- MAJOR_RANK on, each rank is a long way from the last, and reaching it has the big banner.
local MAJOR_RANK = 4
function handlers.rank(payload)
	local rank = Config.Ranks[payload.index]
	local bonus = string.format("+%d%% HUSS Power", math.floor((payload.index - 1) * Config.RANK_POWER_BONUS * 100))
	if payload.index < MAJOR_RANK then
		Hud.rankUp(string.upper(payload.name), rank and rank.color or nil, bonus)
		Audio.play("shimmer", { volume = 0.3 })
		return
	end
	-- Glaze calls them titles (the HUD's title plate, TITLES): the banner says NEW TITLE!, and the plate
	-- lights up under it without a tag of its own.
	local glaze = Theme.look == "glaze"
	if glaze then
		Hud.rankUp(string.upper(payload.name), rank and rank.color or nil, nil, true)
	end
	Hud.banner(glaze and "NEW TITLE!" or "RANK UP!", string.upper(payload.name) .. "   ·   " .. bonus, rank and rank.color or nil, 2.8)
	Audio.play("shimmer")
	VFX.flash(rank and rank.color or Color3.new(1, 1, 1), 0.18, 0.5)
end

function handlers.unlock(payload)
	Hud.banner(string.upper(payload.name), payload.kind == "ball" and "NEW BASKETBALL UNLOCKED" or "NEW SHOW-OFF MOVE LEARNED", Color3.fromRGB(255, 205, 80), 2.4)
	Audio.play("shimmer")
end

function handlers.cheer(payload)
	if payload.to == localPlayer.UserId then
		Hud.toast(string.format("🔥 %s hyped you up!  +%s HUSS Power", payload.fromName, Format.number(payload.bonus)), "good")
		Audio.play("chime", { pitch = 1.2 })
	elseif payload.from == localPlayer.UserId then
		-- The energy only when the cheer gave some (PartyService: one refill between two of your own show-offs).
		Hud.toast(payload.energy and "🔥 You caught the hype!  +HUSS Energy" or "🔥 You caught the hype!", "good")
		Audio.play("chime", { pitch = 1.2 })
	end
end

function handlers.venueLocked(payload)
	local venue = Venues.get(payload.venue) or Venues.list[1]
	local title = payload.wholeTown and "THE WHOLE TOWN IS LOCKED IN" or (venue.name .. " IS LOCKED IN")
	local what = payload.wholeTown and "Every venue in town is HUSSing at once!" or string.format("%s converted every single one of the %s!", payload.by, venue.crowdNoun)
	Hud.banner(title, string.format("%s  Everyone earns x%s HUSS Power for %ds", what, tostring(payload.mult), payload.seconds), Color3.fromRGB(255, 140, 40), 4.5)
	Audio.play("boom")
	Audio.play("shimmer")
	VFX.flash(Color3.fromRGB(255, 160, 60), 0.35, 0.9)
	startLockedMode(venue.id, serverNow() + payload.seconds)
	-- With the boom: the lock-in track, if it waited for a whole crowd's chant (VenueMusic).
	Audio.lockInMoment(venue.id)
end

-- You just got on a venue's list (for good). payload.zones = training zones that came with it.
function handlers.venueUnlocked(payload)
	local venue = Venues.get(payload.venue)
	if venue then
		local zones = {}
		for _, id in payload.zones or {} do
			local zone = TrainingZones.get(id)
			if zone then
				table.insert(zones, zone)
			end
		end
		VenueUI.celebrate(venue, zones)
	end
end

-- You just earned a training zone on its own.
function handlers.zoneUnlocked(payload)
	local zone = TrainingZones.get(payload.zone)
	if not zone then
		return
	end
	Hud.banner("NEW TRAINING ZONE", string.format("%s   ·   x%s HUSS Energy   ·   yours for good", zone.name, tostring(zone.energyMult)), zone.color, 4)
	Audio.play("stinger")
	Audio.play("shimmer")
	VenueUI.track(zone)
end

-- First time you set foot in a venue.
function handlers.venueDiscovered(payload)
	local venue = Venues.get(payload.venue)
	if not venue then
		return
	end
	local line
	if payload.unlocked then
		line = string.format("Finder's fee +%s ⚡   ·   the stage is yours: x%s HUSS Power", Format.number(payload.reward), tostring(venue.powerMult))
	else
		line = string.format("Finder's fee +%s ⚡   ·   %s to perform here", Format.number(payload.reward), Venues.requirementText(venue))
	end
	Hud.banner("DISCOVERED: " .. venue.name, line, venue.color, 4)
	Audio.play("stinger")
	Audio.play("shimmer")
end

function handlers.rebirth(payload)
	if payload.uid == localPlayer.UserId then
		Hud.banner("LOCKED IN", string.format("Level %d   ·   %s", payload.level, payload.form), Color3.fromRGB(255, 80, 95), 3.6)
		Audio.play("boom")
		VFX.flash(Color3.fromRGB(255, 90, 90), 0.5, 1)
	else
		Hud.toast(string.format("🔒 %s just LOCKED IN (level %d)", payload.name, payload.level), "info")
	end
end

function handlers.serverHype(payload)
	Hud.banner("SERVER HYPE!", string.format("%s boosted everyone: x%s HUSS Power for %d minutes", payload.by, tostring(payload.mult), payload.minutes), Color3.fromRGB(255, 70, 170), 4)
	Audio.play("shimmer")
end

function handlers.reward(payload)
	Hud.banner(payload.title or "REWARD!", payload.text, Color3.fromRGB(255, 205, 80), 2.6)
	Audio.play("chime")
end

-- LOCK IN READY (the client's own, from State): the run's HUSS Power has reached the LOCK IN requirement. Once a
-- session; the line says what it gives, from Formulas (the next level's HUSS multiplier).
function handlers.lockInReady()
	local level = State.get("rebirths") or 0
	Hud.banner("LOCK IN READY!", string.format("%s HUSS multiplier for good   ·   open LOCK IN", Format.mult(Formulas.rebirthMult(level + 1))), Color3.fromRGB(255, 80, 95), 3.6)
	Audio.play("shimmer")
end

-- The server pays for a show-off as it starts, so everything the payout earns (a rank, a venue,
-- a move) is announced while the player's own cinematic is on screen: the rank-up banner landed on
-- the title and the venue card covered the whole move. These kinds wait their turn instead: first
-- the move, then the payout (an ordinary one landing in the counter, or a milestone's card), then
-- what it unlocked, one announcement at a time (two that arrive together used to be drawn on top
-- of each other). Anyone not in a cinematic sees the first of them at once.
local AFTER_THE_SHOW = { rank = true, unlock = true, venueUnlocked = true, zoneUnlocked = true, venueLocked = true, reward = true }
local SHOW_GRACE = 0.25 -- the payout's notices can arrive a moment before the show-off itself does
local RESULTS_PATIENCE = 8 -- never wait longer than this for the payout card to close
local MODAL_PATIENCE = 10 -- nor for a card that holds the centre (VenueUI's closes itself after 9 s)
-- How long each kind keeps the screen before the next announcement may start.
local HOLD = { rank = 2.2, unlock = 2.0, reward = 2.0, zoneUnlocked = 2.8, venueLocked = 3.0, venueUnlocked = 1.0, lockInReady = 2.6 }
-- The client's own announcements in the queue (LOCK IN READY, a banner Hud held for an open window): never dropped
-- when too many wait for a window (WINDOW_KEEP).
local KEEP = { lockInReady = true, banner = true }

local waiting = {} -- { kind, handler, payload, received }
local announcing = false

-- Banners and open windows, in the Glaze look (the lead's rule, 2026-11-25): a banner or card that only
-- repeats what the open window is already showing is dropped (the window is the celebration); any other
-- waits in this queue and plays when the window closes, only the newest WINDOW_KEEP if more wait.
-- Toasts (one light line) still show, above the window (Hud.toast). The classic look is unchanged.
local WINDOW_KEEP = 3
local BANNERS = { rank = true, unlock = true, venueUnlocked = true, zoneUnlocked = true, venueLocked = true, reward = true, venueDiscovered = true, rebirth = true, serverHype = true }

local function windowHolds(): boolean
	return Theme.look == "glaze" and Panels.current ~= nil
end

-- True when the open window already shows what this notice says.
local function repeatsWindow(kind: string, payload): boolean
	local open = Panels.current
	if kind == "unlock" then
		return (payload.kind == "ball" and open == "balls") or (payload.kind == "move" and open == "moves")
	elseif kind == "reward" then
		-- REWARDS, SHOP and SETTINGS are the `more` entry: a claim there, or a code redeemed in SETTINGS.
		return open == "more"
	end
	return false
end

-- Too many waiting for a window: only the newest few, but never the client's own (KEEP).
local function trimWaiting()
	local i = 1
	while #waiting > WINDOW_KEEP and i <= #waiting do
		if KEEP[waiting[i].kind] then
			i += 1
		else
			table.remove(waiting, i)
		end
	end
end

-- Until nothing holds the screen: a show-off's cinematic and the payout after it, a card that holds the centre
-- (a venue unlock), an open Glaze window. Asked again before EVERY announcement, not only the first (QA, 2026-12-01:
-- a window opened while the queue was playing let the next one through; Hud held its banner for the window, and
-- THE PARTY IS LOCKED IN then landed on the OVERTIME card that waited for the same window).
local function waitClear()
	if Hud.cinematic then
		repeat
			task.wait(0.1)
		until not Hud.cinematic
		task.wait(0.3) -- the payout shows as the cinematic closes
		local deadline = os.clock() + RESULTS_PATIENCE
		while Results.busy() and os.clock() < deadline do
			task.wait(0.1)
		end
		task.wait(0.2)
	end
	-- Nor on top of any other card that holds the centre (a venue unlock): longer than that card's own 9 s.
	local deadline = os.clock() + MODAL_PATIENCE
	while Hud.modalOpen() and os.clock() < deadline do
		task.wait(0.1)
	end
	-- Nor over an open Glaze window: until it closes, then only the newest few.
	if windowHolds() then
		repeat
			task.wait(0.1)
		until not windowHolds()
		trimWaiting()
	end
end

local heldUntil = 0 -- the last announcement keeps the screen until then (HOLD)
local function announce()
	announcing = true
	task.wait(SHOW_GRACE)
	while #waiting > 0 do
		local hold = heldUntil - os.clock()
		if hold > 0 then
			task.wait(hold)
		end
		waitClear()
		local entry = table.remove(waiting, 1)
		if not entry then
			break
		end
		local late = os.clock() - entry.received
		if type(entry.payload.seconds) == "number" and late > 1 then
			-- A timed bonus started when the server said so, not when we got round to showing it.
			entry.payload.seconds = math.max(1, math.floor(entry.payload.seconds - late + 0.5))
		end
		heldUntil = os.clock() + (HOLD[entry.kind] or 2)
		task.spawn(entry.handler, entry.payload)
	end
	announcing = false
end

local function afterTheShow(kind, handler, payload)
	table.insert(waiting, { kind = kind, handler = handler, payload = payload, received = os.clock() })
	if not announcing then
		task.spawn(announce)
	end
end

function Notifications.init()
	-- A banner of the client's own that Hud holds for an open window waits in this queue, so it takes its turn with
	-- the server's (Hud.banner).
	Hud.queueBanner = function(show)
		afterTheShow("banner", show, {})
	end
	-- LOCK IN READY: the first time this session the run reaches the LOCK IN requirement, one banner (in the queue:
	-- after the show-off that earned it and its payout, never over a window or a card). Not at joining with it
	-- already reached (the red ! and the NEXT GOAL tag say it then: Onboarding).
	local lockInSeen = nil
	local function lockInReady(): boolean
		return (State.get("runPower") or 0) >= Formulas.rebirthRequirement(State.get("rebirths") or 0)
	end
	State.onReady(function()
		if lockInSeen == nil then
			lockInSeen = lockInReady()
		end
	end)
	State.changed("runPower"):Connect(function()
		if lockInSeen == false and State.ready and lockInReady() then
			lockInSeen = true
			afterTheShow("lockInReady", handlers.lockInReady, {})
		end
	end)
	Net.event("Notify").OnClientEvent:Connect(function(kind, payload)
		local handler = handlers[kind]
		if not handler then
			return
		end
		payload = payload or {}
		if windowHolds() and BANNERS[kind] and (kind ~= "rebirth" or payload.uid == localPlayer.UserId) then
			if repeatsWindow(kind, payload) then
				return
			end
			afterTheShow(kind, handler, payload)
			return
		end
		if AFTER_THE_SHOW[kind] then
			afterTheShow(kind, handler, payload or {})
		else
			handler(payload or {})
		end
	end)
	Net.event("PartyState").OnClientEvent:Connect(function(snapshot)
		Crowd.applySnapshot(snapshot)
		for venueId, data in snapshot.venues or {} do
			if data.lockedUntil and data.lockedUntil > serverNow() then
				startLockedMode(venueId, data.lockedUntil)
			end
		end
	end)
end

return Notifications
