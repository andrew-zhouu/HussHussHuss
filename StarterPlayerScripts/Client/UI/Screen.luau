-- Screen: where the interface is drawn and how big it is.
--
-- In the game that is the whole viewport. In Studio the UI lab can emulate a device instead: the
-- interface is laid out at that device's own size (in points, as Roblox reports it there) and
-- drawn inside a rectangle of the viewport, with the device's safe areas, so one Studio window
-- shows how the HUD and the panels lay out on a phone, a tablet or a desktop. Everything that
-- sizes the interface asks this module, never the camera directly.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Shared.Signal)

local Screen = {}

Screen.changed = Signal.new()

-- size: what Roblox reports as the viewport on that device, in points. insets: the parts a
-- notch, a status bar or a home indicator take (left, top, right, bottom). touch: no mouse.
Screen.DEVICES = {
	phone = { label = "Phone, landscape (iPhone 14 class)", size = Vector2.new(844, 390), insets = { 47, 0, 47, 21 }, touch = true },
	phoneSmall = { label = "Small phone, landscape (iPhone SE class)", size = Vector2.new(667, 375), insets = { 0, 0, 0, 0 }, touch = true },
	-- Added for the mobile pass (2026-11-25): a large phone, and the common Android screen (360 points tall, the
	-- shortest of them; no cut-out modelled).
	phoneLarge = { label = "Large phone, landscape (iPhone Pro Max class)", size = Vector2.new(932, 430), insets = { 59, 0, 59, 21 }, touch = true },
	phoneAndroid = { label = "Android phone, landscape (20:9, 800 x 360)", size = Vector2.new(800, 360), insets = { 0, 0, 0, 0 }, touch = true },
	tablet = { label = "Tablet, landscape (iPad Air class)", size = Vector2.new(1180, 820), insets = { 0, 24, 0, 20 }, touch = true },
	laptop = { label = "Laptop (1366 x 768)", size = Vector2.new(1366, 768), insets = { 0, 0, 0, 0 }, touch = false },
	desktop = { label = "Desktop (1920 x 1080)", size = Vector2.new(1920, 1080), insets = { 0, 0, 0, 0 }, touch = false },
	-- Wider than 16:9 and short: an ultrawide monitor, or Andrew's Studio play window (2026-11-24).
	wide = { label = "Wide and short (Studio window, 1421 x 609)", size = Vector2.new(1421, 609), insets = { 0, 0, 0, 0 }, touch = false },
	-- A TV seen from the sofa, with a gamepad: the HUD's console class.
	console = { label = "Console / TV (1920 x 1080, gamepad)", size = Vector2.new(1920, 1080), insets = { 0, 0, 0, 0 }, touch = false, tenFoot = true },
}

Screen.device = nil -- the emulated device (one of DEVICES), or nil for the real screen

-- Where the interface goes in the viewport (pixels), its size (pixels), and how many pixels one
-- point is (1 unless a device is emulated).
function Screen.rect(): (Vector2, Vector2, number)
	local camera = workspace.CurrentCamera
	local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
	local device = Screen.device
	if not device then
		return Vector2.zero, viewport, 1
	end
	local k = math.min(viewport.X / device.size.X, viewport.Y / device.size.Y)
	local size = device.size * k
	return Vector2.new(math.floor((viewport.X - size.X) / 2), math.floor((viewport.Y - size.Y) / 2)), size, k
end

-- The screen's size in points.
function Screen.size(): Vector2
	local _, size, k = Screen.rect()
	return size / k
end

-- Safe-area insets in points (left, top, right, bottom). On a real device Roblox applies these
-- itself to a ScreenGui whose ScreenInsets is DeviceSafeInsets, so they are only reported here
-- while a device is being emulated.
function Screen.insets(): { number }
	local device = Screen.device
	return device and device.insets or { 0, 0, 0, 0 }
end

-- nil when not emulating: the HUD then works it out from the input devices.
function Screen.touch(): boolean?
	local device = Screen.device
	return device and device.touch or nil
end

-- name: a key of DEVICES, or nil / "off" for the real screen.
function Screen.emulate(name: string?)
	Screen.device = name and Screen.DEVICES[name] or nil
	Screen.changed:Fire()
	return Screen.device
end

return Screen
