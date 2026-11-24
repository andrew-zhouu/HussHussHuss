-- The icon atlas: every icon the interface uses, in one 1024 x 1024 image.
-- Drawn as SVG in assets/ui/icons (make_icons.py), rendered by assets/ui/atlas.html, uploaded,
-- and this file written by tools/ui/icons_module.py. Do not edit the tables by hand.

local Icons = {}

Icons.ATLAS = "rbxassetid://97822046412094"
Icons.STRIPES = "rbxassetid://125220037274982" -- 64 x 64, tiles

Icons.rects = {
	power = { 0, 0, 128, 128 },
	energy = { 128, 0, 128, 128 },
	ball = { 256, 0, 128, 128 },
	upgrades = { 384, 0, 128, 128 },
	moves = { 512, 0, 128, 128 },
	venues = { 640, 0, 128, 128 },
	lockin = { 768, 0, 128, 128 },
	rewards = { 896, 0, 128, 128 },
	timer = { 0, 128, 128, 128 },
	trophy = { 128, 128, 128, 128 },
	star = { 256, 128, 128, 128 },
	fire = { 384, 128, 128, 128 },
	check = { 512, 128, 128, 128 },
	locked = { 640, 128, 128, 128 },
	lungs = { 768, 128, 128, 128 },
	battery = { 896, 128, 128, 128 },
	auto = { 0, 256, 128, 128 },
	aura = { 128, 256, 128, 128 },
	mic = { 256, 256, 128, 128 },
	focus = { 384, 256, 128, 128 },
	crown = { 512, 256, 128, 128 },
	gem = { 640, 256, 128, 128 },
	calendar = { 768, 256, 128, 128 },
	whistle = { 896, 256, 128, 128 },
	key = { 0, 384, 128, 128 },
	gear = { 128, 384, 128, 128 },
	music = { 256, 384, 128, 128 },
	speaker = { 384, 384, 128, 128 },
	party = { 512, 384, 128, 128 },
	headphones = { 640, 384, 128, 128 },
	hoop = { 768, 384, 128, 128 },
	bricks = { 896, 384, 128, 128 },
	megaphone = { 0, 512, 128, 128 },
	drink = { 128, 512, 128, 128 },
	moneybag = { 256, 512, 128, 128 },
	vault = { 384, 512, 128, 128 },
	plus = { 512, 512, 128, 128 },
	close = { 640, 512, 128, 128 },
	arrow = { 768, 512, 128, 128 },
	ballwhite = { 896, 512, 128, 128 },
	fx_rays = { 0, 640, 256, 256 },
	fx_glow = { 256, 640, 256, 256 },
}

-- Emoji the older code still uses, and the icon that stands for each.
Icons.EMOJI = {
	["⚡"] = "power",
	["💨"] = "energy",
	["🏀"] = "ball",
	["⬆️"] = "upgrades",
	["⬆"] = "upgrades",
	["🌀"] = "moves",
	["🗺️"] = "venues",
	["🗺"] = "venues",
	["🔒"] = "lockin",
	["🎁"] = "rewards",
	["⏱"] = "timer",
	["⏱️"] = "timer",
	["🏆"] = "trophy",
	["⭐"] = "star",
	["★"] = "star",
	["🔥"] = "fire",
	["✔"] = "check",
	["✅"] = "check",
	["✓"] = "check",
	["👑"] = "crown",
	["💎"] = "gem",
	["📅"] = "calendar",
	["🎯"] = "whistle",
	["⌨️"] = "key",
	["⌨"] = "key",
	["⚙"] = "gear",
	["⚙️"] = "gear",
	["🎵"] = "music",
	["🔊"] = "speaker",
	["🏠"] = "party",
	["🎧"] = "headphones",
	["📣"] = "megaphone",
	["🥤"] = "drink",
	["💰"] = "moneybag",
	["🏦"] = "vault",
	["🔋"] = "battery",
	["✨"] = "aura",
	["🎤"] = "mic",
}

-- The icon called `name` (or standing for that emoji), or nil.
function Icons.resolve(name: string?): string?
	if not name or name == "" then
		return nil
	end
	if Icons.rects[name] then
		return name
	end
	local trimmed = string.gsub(name, "%s", "")
	return Icons.EMOJI[trimmed] or Icons.EMOJI[string.gsub(trimmed, "\u{FE0F}", "")]
end

-- Points an ImageLabel or ImageButton at an icon. Returns false if there is no such icon.
function Icons.apply(image: ImageLabel | ImageButton, name: string?): boolean
	local key = Icons.resolve(name)
	local rect = key and Icons.rects[key]
	if not rect then
		image.Image = ""
		return false
	end
	image.Image = Icons.ATLAS
	image.ImageRectOffset = Vector2.new(rect[1], rect[2])
	image.ImageRectSize = Vector2.new(rect[3], rect[4])
	return true
end

return Icons
