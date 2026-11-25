-- The icon atlases: every icon the interface uses, in one 1024 x 1024 image. Two looks: the
-- classic atlas, and the Glaze one (each icon with a white sticker edge baked in).
-- Drawn as SVG in assets/ui/icons (make_icons.py), rendered by assets/ui/atlas.html (classic) and
-- tools/ui/glaze_atlas.py (Glaze), uploaded, and this file written by tools/ui/icons_module.py.
-- Do not edit the tables by hand.

local Icons = {}

export type Look = "classic" | "glaze"

Icons.ATLAS = "rbxassetid://97822046412094"
Icons.STRIPES = "rbxassetid://125220037274982" -- 64 x 64, tiles
Icons.GLAZE = "rbxassetid://107447383730376" -- "" until the Glaze atlas is uploaded

-- A Glaze cell holds the drawing with transparent room round it for the edge and the shadow:
-- a label this many times the classic size shows the drawing at the classic size.
Icons.GLAZE_SCALE = 1.2188

-- Icons that keep their classic drawing in the Glaze look (glows; any whose sticker reads worse).
Icons.CLASSIC_ONLY = { fx_glow = true, fx_rays = true, hoop = true }

-- The Studio-only preview of the Glaze atlas before it is uploaded (DevArtPreview: the atlas as an
-- EditableImage's Content). Never set in a live game. Icons.changed fires when it changes.
Icons.preview = nil :: Content?
Icons.changed = Instance.new("BindableEvent")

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

-- The Glaze atlas: { x, y, width, height } of each icon.
Icons.glazeRects = {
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
	shopbag = { 512, 640, 128, 128 },
} :: { [string]: { number } }

-- Icons the classic atlas lacks, and the classic icon that stands in for each.
Icons.FALLBACK = {
	shopbag = "moneybag",
} :: { [string]: string }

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
	if Icons.rects[name] or Icons.glazeRects[name] then
		return name
	end
	local trimmed = string.gsub(name, "%s", "")
	return Icons.EMOJI[trimmed] or Icons.EMOJI[string.gsub(trimmed, "\u{FE0F}", "")]
end

-- True when the Glaze atlas can be shown: uploaded (it has an asset id), or previewed in Studio.
function Icons.hasGlaze(): boolean
	return Icons.GLAZE ~= "" or Icons.preview ~= nil
end

-- The Studio preview's atlas (nil takes it away). Only used while the Glaze atlas has no id.
function Icons.override(content: Content?)
	Icons.preview = content
	Icons.changed:Fire()
end

-- The atlas and rect that show icon `key` in `look`: the Glaze atlas when it is asked for, uploaded
-- and has the icon; otherwise the classic atlas, with a stand-in for an icon it lacks.
local function locate(key: string, look: Look?): (string?, { number }?)
	if look == "glaze" and Icons.hasGlaze() and not Icons.CLASSIC_ONLY[key] then
		local rect = Icons.glazeRects[key]
		if rect then
			return Icons.GLAZE ~= "" and Icons.GLAZE or "preview", rect
		end
	end
	local rect = (Icons.rects :: any)[key] or (Icons.rects :: any)[Icons.FALLBACK[key] or ""]
	if rect then
		return Icons.ATLAS, rect
	end
	return nil, nil
end

-- Points an ImageLabel or ImageButton at an icon. Returns false if there is no such icon.
-- `look` "glaze" asks for the sticker-edged icon (size the label Icons.GLAZE_SCALE times bigger to
-- keep the drawing's size); it falls back to the classic icon until the Glaze atlas is uploaded.
function Icons.apply(image: ImageLabel | ImageButton, name: string?, look: Look?): boolean
	local key = Icons.resolve(name)
	local atlas, rect
	if key then
		atlas, rect = locate(key, look)
	end
	if not atlas or not rect then
		image.Image = ""
		image:SetAttribute("GlazeIcon", nil)
		return false
	end
	if atlas == "preview" then
		image.ImageContent = Icons.preview :: Content
	else
		image.Image = atlas
	end
	image:SetAttribute("GlazeIcon", atlas ~= Icons.ATLAS or nil)
	image.ImageRectOffset = Vector2.new(rect[1], rect[2])
	image.ImageRectSize = Vector2.new(rect[3], rect[4])
	return true
end

-- True when `image` shows a Glaze icon (Icons.apply with "glaze" found it in the Glaze atlas).
function Icons.isGlaze(image: ImageLabel | ImageButton): boolean
	return Icons.hasGlaze() and image:GetAttribute("GlazeIcon") == true
end

return Icons
