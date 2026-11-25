"""Writes StarterPlayerScripts/Client/UI/Icons.luau from the atlas layouts and their uploaded ids.

    python tools/ui/icons_module.py [<atlas asset id> <stripes asset id>]

Two atlases, laid out alike ({ name: [x, y, width, height] }):

  * the classic one: assets/ui/build/atlas.json, which assets/ui/atlas.html writes;
  * the Glaze one (every icon with a white sticker edge): assets/ui/build/atlas_glaze.json, which
    tools/ui/glaze_atlas.py writes. Optional: without it the module has no Glaze rects.

The ids come from assets/ui/build/uploads.json ("atlas", "stripes", "atlas_glaze": "rbxassetid://..."
once uploaded, "" before), or, for the classic atlas and the stripes, from the command line as
before. Run this after every new upload, and commit the files together.
"""
import json
import os
import re
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
BUILD = os.path.join(ROOT, "assets", "ui", "build")

# Emoji the older code still writes, and the icon that stands for each.
EMOJI = {
    "⚡": "power", "💨": "energy", "🏀": "ball", "⬆️": "upgrades", "⬆": "upgrades", "🌀": "moves", "🗺️": "venues", "🗺": "venues",
    "🔒": "lockin", "🎁": "rewards", "⏱": "timer", "⏱️": "timer", "🏆": "trophy", "⭐": "star", "★": "star", "🔥": "fire",
    "✔": "check", "✅": "check", "✓": "check", "👑": "crown", "💎": "gem", "📅": "calendar", "🎯": "whistle", "⌨️": "key", "⌨": "key",
    "⚙": "gear", "⚙️": "gear", "🎵": "music", "🔊": "speaker", "🏠": "party", "🎧": "headphones", "📣": "megaphone", "🥤": "drink",
    "💰": "moneybag", "🏦": "vault", "🔋": "battery", "✨": "aura", "🎤": "mic",
}

# Icons only the Glaze atlas has, and the classic icon that stands in for each where it is missing.
FALLBACK = {"shopbag": "moneybag"}

# Icons that keep their classic drawing in the Glaze look: the soft glow and ray burst (an effect, not a
# sticker), and any whose sticker version reads worse at the sizes it is used.
CLASSIC_ONLY = ["fx_glow", "fx_rays", "hoop"]


def asset_id(value):
    """'rbxassetid://123', '123' or 123 -> 'rbxassetid://123'; anything else -> ''."""
    match = re.fullmatch(r"(?:rbxassetid://)?(\d+)", str(value or "").strip())
    return "rbxassetid://" + match.group(1) if match and int(match.group(1)) > 0 else ""


def rect_lines(rects, indent="\t"):
    return ["%s%s = { %d, %d, %d, %d }," % (indent, name, x, y, w, h) for name, (x, y, w, h) in rects.items()]


def main():
    with open(os.path.join(BUILD, "uploads.json"), encoding="utf-8") as f:
        uploads = json.load(f)
    if len(sys.argv) >= 3:
        atlas_id, stripes_id = asset_id(sys.argv[1]), asset_id(sys.argv[2])
    else:
        atlas_id, stripes_id = asset_id(uploads.get("atlas")), asset_id(uploads.get("stripes"))
    if not atlas_id or not stripes_id:
        sys.exit("no id for the classic atlas or the stripes: give them, or fill them in uploads.json")
    glaze_id = asset_id(uploads.get("atlas_glaze"))

    with open(os.path.join(BUILD, "atlas.json"), encoding="utf-8") as f:
        rects = json.load(f)["rects"]
    glaze_path = os.path.join(BUILD, "atlas_glaze.json")
    glaze = {"rects": {}, "scale": 1}
    if os.path.exists(glaze_path):
        with open(glaze_path, encoding="utf-8") as f:
            glaze = json.load(f)
    glaze_rects = glaze["rects"]
    names = set(rects) | set(glaze_rects)
    fallback = {k: v for k, v in FALLBACK.items() if k in names and v in rects}

    lines = [
        "-- The icon atlases: every icon the interface uses, in one 1024 x 1024 image. Two looks: the",
        "-- classic atlas, and the Glaze one (each icon with a white sticker edge baked in).",
        "-- Drawn as SVG in assets/ui/icons (make_icons.py), rendered by assets/ui/atlas.html (classic) and",
        "-- tools/ui/glaze_atlas.py (Glaze), uploaded, and this file written by tools/ui/icons_module.py.",
        "-- Do not edit the tables by hand.",
        "",
        "local Icons = {}",
        "",
        "export type Look = \"classic\" | \"glaze\"",
        "",
        'Icons.ATLAS = "%s"' % atlas_id,
        'Icons.STRIPES = "%s" -- 64 x 64, tiles' % stripes_id,
        'Icons.GLAZE = "%s" -- "" until the Glaze atlas is uploaded' % glaze_id,
        "",
        "-- A Glaze cell holds the drawing with transparent room round it for the edge and the shadow:",
        "-- a label this many times the classic size shows the drawing at the classic size.",
        "Icons.GLAZE_SCALE = %s" % glaze.get("scale", 1),
        "",
        "-- Icons that keep their classic drawing in the Glaze look (glows; any whose sticker reads worse).",
        "Icons.CLASSIC_ONLY = { %s }" % ", ".join("%s = true" % n for n in CLASSIC_ONLY),
        "",
        "-- The Studio-only preview of the Glaze atlas before it is uploaded (DevArtPreview: the atlas as an",
        "-- EditableImage's Content). Never set in a live game. Icons.changed fires when it changes.",
        "Icons.preview = nil :: Content?",
        "Icons.changed = Instance.new(\"BindableEvent\")",
        "",
        "Icons.rects = {",
    ]
    lines += rect_lines(rects)
    lines += ["}", "", "-- The Glaze atlas: { x, y, width, height } of each icon.", "Icons.glazeRects = {"]
    lines += rect_lines(glaze_rects)
    lines += ["} :: { [string]: { number } }", "",
              "-- Icons the classic atlas lacks, and the classic icon that stands in for each.",
              "Icons.FALLBACK = {"]
    lines += ["\t%s = \"%s\"," % (k, v) for k, v in fallback.items()]
    lines += ["} :: { [string]: string }", "", "-- Emoji the older code still uses, and the icon that stands for each.", "Icons.EMOJI = {"]
    for emoji, name in EMOJI.items():
        if name in rects:
            lines.append('\t["%s"] = "%s",' % (emoji, name))
    lines += [
        "}",
        "",
        "-- The icon called `name` (or standing for that emoji), or nil.",
        "function Icons.resolve(name: string?): string?",
        "\tif not name or name == \"\" then",
        "\t\treturn nil",
        "\tend",
        "\tif Icons.rects[name] or Icons.glazeRects[name] then",
        "\t\treturn name",
        "\tend",
        "\tlocal trimmed = string.gsub(name, \"%s\", \"\")",
        "\treturn Icons.EMOJI[trimmed] or Icons.EMOJI[string.gsub(trimmed, \"\\u{FE0F}\", \"\")]",
        "end",
        "",
        "-- True when the Glaze atlas can be shown: uploaded (it has an asset id), or previewed in Studio.",
        "function Icons.hasGlaze(): boolean",
        "\treturn Icons.GLAZE ~= \"\" or Icons.preview ~= nil",
        "end",
        "",
        "-- The Studio preview's atlas (nil takes it away). Only used while the Glaze atlas has no id.",
        "function Icons.override(content: Content?)",
        "\tIcons.preview = content",
        "\tIcons.changed:Fire()",
        "end",
        "",
        "-- The atlas and rect that show icon `key` in `look`: the Glaze atlas when it is asked for, uploaded",
        "-- and has the icon; otherwise the classic atlas, with a stand-in for an icon it lacks.",
        "local function locate(key: string, look: Look?): (string?, { number }?)",
        "\tif look == \"glaze\" and Icons.hasGlaze() and not Icons.CLASSIC_ONLY[key] then",
        "\t\tlocal rect = Icons.glazeRects[key]",
        "\t\tif rect then",
        "\t\t\treturn Icons.GLAZE ~= \"\" and Icons.GLAZE or \"preview\", rect",
        "\t\tend",
        "\tend",
        "\tlocal rect = (Icons.rects :: any)[key] or (Icons.rects :: any)[Icons.FALLBACK[key] or \"\"]",
        "\tif rect then",
        "\t\treturn Icons.ATLAS, rect",
        "\tend",
        "\treturn nil, nil",
        "end",
        "",
        "-- Points an ImageLabel or ImageButton at an icon. Returns false if there is no such icon.",
        "-- `look` \"glaze\" asks for the sticker-edged icon (size the label Icons.GLAZE_SCALE times bigger to",
        "-- keep the drawing's size); it falls back to the classic icon until the Glaze atlas is uploaded.",
        "function Icons.apply(image: ImageLabel | ImageButton, name: string?, look: Look?): boolean",
        "\tlocal key = Icons.resolve(name)",
        "\tlocal atlas, rect",
        "\tif key then",
        "\t\tatlas, rect = locate(key, look)",
        "\tend",
        "\tif not atlas or not rect then",
        "\t\timage.Image = \"\"",
        "\t\timage:SetAttribute(\"GlazeIcon\", nil)",
        "\t\treturn false",
        "\tend",
        "\tif atlas == \"preview\" then",
        "\t\timage.ImageContent = Icons.preview :: Content",
        "\telse",
        "\t\timage.Image = atlas",
        "\tend",
        "\timage:SetAttribute(\"GlazeIcon\", atlas ~= Icons.ATLAS or nil)",
        "\timage.ImageRectOffset = Vector2.new(rect[1], rect[2])",
        "\timage.ImageRectSize = Vector2.new(rect[3], rect[4])",
        "\treturn true",
        "end",
        "",
        "-- True when `image` shows a Glaze icon (Icons.apply with \"glaze\" found it in the Glaze atlas).",
        "function Icons.isGlaze(image: ImageLabel | ImageButton): boolean",
        "\treturn Icons.hasGlaze() and image:GetAttribute(\"GlazeIcon\") == true",
        "end",
        "",
        "return Icons",
        "",
    ]
    out = os.path.join(ROOT, "StarterPlayerScripts", "Client", "UI", "Icons.luau")
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))
    print("wrote", out, "with", len(rects), "classic and", len(glaze_rects), "Glaze icons;",
          "Glaze atlas", "uploaded" if glaze_id else "not uploaded yet (falls back to classic)")


if __name__ == "__main__":
    main()
