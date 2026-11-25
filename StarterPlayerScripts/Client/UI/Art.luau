-- The collection art: a picture of every basketball, every move and (once drawn) every form,
-- packed into 1024 x 1024 atlases. Drawn as SVG by assets/ui/art/make_art.py, rendered by
-- tools/ui/art_atlas.py, uploaded, and this file written by tools/ui/art_module.py.
-- Do not edit it by hand.

local Art = {}

export type Kind = "ball" | "move" | "form"

-- Where the ball sits in a picture, as fractions of the picture: centre and diameter.
Art.BALL_CENTRE = Vector2.new(0.5, 0.5508)
Art.BALL_DIAMETER = 0.5859
Art.COUNT = { ball = 12, move = 8, form = 7 }

-- Each atlas and its asset id ("" until it is uploaded).
Art.ATLASES = {
	art_balls_a = "rbxassetid://90362348777818",
	art_balls_b = "rbxassetid://131372622743763",
	art_balls_c = "rbxassetid://115415123788165",
	art_moves_a = "rbxassetid://123342654625372",
	art_moves_b = "rbxassetid://87520430414768",
	art_forms = "rbxassetid://94630562188633",
}

-- kind -> index -> the picture's atlas and rect { x, y, width, height }.
Art.pictures = {
	ball = {
		[1] = { name = "worn_rubber", atlas = "art_balls_a", rect = { 0, 0, 511, 511 } },
		[2] = { name = "street_ball", atlas = "art_balls_a", rect = { 512, 0, 511, 511 } },
		[3] = { name = "indoor_leather", atlas = "art_balls_a", rect = { 0, 512, 511, 511 } },
		[4] = { name = "chrome", atlas = "art_balls_a", rect = { 512, 512, 511, 511 } },
		[5] = { name = "solid_gold", atlas = "art_balls_b", rect = { 0, 0, 511, 511 } },
		[6] = { name = "inferno", atlas = "art_balls_b", rect = { 512, 0, 511, 511 } },
		[7] = { name = "frostbite", atlas = "art_balls_b", rect = { 0, 512, 511, 511 } },
		[8] = { name = "plasma", atlas = "art_balls_b", rect = { 512, 512, 511, 511 } },
		[9] = { name = "galaxy", atlas = "art_balls_c", rect = { 0, 0, 511, 511 } },
		[10] = { name = "black_hole", atlas = "art_balls_c", rect = { 512, 0, 511, 511 } },
		[11] = { name = "the_sun", atlas = "art_balls_c", rect = { 0, 512, 511, 511 } },
		[12] = { name = "pure_huss", atlas = "art_balls_c", rect = { 512, 512, 511, 511 } },
	},
	move = {
		[1] = { name = "basic_crossover", atlas = "art_moves_a", rect = { 0, 0, 511, 511 } },
		[2] = { name = "spin_cycle", atlas = "art_moves_a", rect = { 512, 0, 511, 511 } },
		[3] = { name = "ankle_breaker", atlas = "art_moves_a", rect = { 0, 512, 511, 511 } },
		[4] = { name = "windmill_dunk", atlas = "art_moves_a", rect = { 512, 512, 511, 511 } },
		[5] = { name = "tornado_handles", atlas = "art_moves_b", rect = { 0, 0, 511, 511 } },
		[6] = { name = "meteor_dunk", atlas = "art_moves_b", rect = { 512, 0, 511, 511 } },
		[7] = { name = "galaxy_dribble", atlas = "art_moves_b", rect = { 0, 512, 511, 511 } },
		[8] = { name = "ascension", atlas = "art_moves_b", rect = { 512, 512, 511, 511 } },
	},
	form = {
		[1] = { name = "just_a_guy", atlas = "art_forms", rect = { 0, 0, 340, 340 } },
		[2] = { name = "sweatband_mode", atlas = "art_forms", rect = { 341, 0, 340, 340 } },
		[3] = { name = "steam_lungs", atlas = "art_forms", rect = { 682, 0, 340, 340 } },
		[4] = { name = "flame_on", atlas = "art_forms", rect = { 0, 341, 340, 340 } },
		[5] = { name = "thunder_chest", atlas = "art_forms", rect = { 341, 341, 340, 340 } },
		[6] = { name = "halo_hooper", atlas = "art_forms", rect = { 682, 341, 340, 340 } },
		[7] = { name = "final_form", atlas = "art_forms", rect = { 0, 682, 340, 340 } },
	},
}

-- Pictures a dev tool supplies before an upload (an EditableImage's Content), by "kind:index".
local overrides: { [string]: Content } = {}

local function picture(kind: string, index: number)
	local pictures = (Art.pictures :: any)[kind]
	return pictures and pictures[index]
end

-- True when Art.apply can show that picture: its atlas has an asset id, or a dev override is set.
function Art.has(kind: string, index: number): boolean
	if overrides[kind .. ":" .. index] then
		return true
	end
	local p = picture(kind, index)
	return p ~= nil and (Art.ATLASES :: any)[p.atlas] ~= ""
end

-- Points an ImageLabel or ImageButton at a picture. Returns false, and leaves the image alone,
-- when there is nothing to show yet, so the caller can keep its icon.
function Art.apply(image: ImageLabel | ImageButton, kind: string, index: number): boolean
	local content = overrides[kind .. ":" .. index]
	if content then
		image.ImageContent = content
		image.ImageRectOffset = Vector2.zero
		image.ImageRectSize = Vector2.zero
		return true
	end
	local p = picture(kind, index)
	local id = p and (Art.ATLASES :: any)[p.atlas]
	if not id or id == "" then
		return false
	end
	image.Image = id
	image.ImageRectOffset = Vector2.new(p.rect[1], p.rect[2])
	image.ImageRectSize = Vector2.new(p.rect[3], p.rect[4])
	return true
end

-- For dev tools: show `content` (e.g. Content.fromObject(editableImage)) for one picture instead
-- of the atlas. nil removes the override. Labels already applied are not updated.
function Art.override(kind: string, index: number, content: Content?)
	overrides[kind .. ":" .. index] = content
end

-- The uploaded atlases' asset ids, for ContentProvider:PreloadAsync.
function Art.preload(): { string }
	local ids = {}
	for _, id in Art.ATLASES do
		if id ~= "" then
			table.insert(ids, id)
		end
	end
	return ids
end

return Art
