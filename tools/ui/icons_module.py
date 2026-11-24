"""Writes StarterPlayerScripts/Client/UI/Icons.luau from the atlas layout and its uploaded ids.

    python tools/ui/icons_module.py <atlas asset id> <stripes asset id>

The layout comes from assets/ui/build/atlas.json, which assets/ui/atlas.html writes when it renders
the atlas. Run this after every new upload of the atlas, and commit the three files together.
"""
import json
import os
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))

# Emoji the older code still writes, and the icon that stands for each.
EMOJI = {
    "⚡": "power", "💨": "energy", "🏀": "ball", "⬆️": "upgrades", "⬆": "upgrades", "🌀": "moves", "🗺️": "venues", "🗺": "venues",
    "🔒": "lockin", "🎁": "rewards", "⏱": "timer", "⏱️": "timer", "🏆": "trophy", "⭐": "star", "★": "star", "🔥": "fire",
    "✔": "check", "✅": "check", "✓": "check", "👑": "crown", "💎": "gem", "📅": "calendar", "🎯": "whistle", "⌨️": "key", "⌨": "key",
    "⚙": "gear", "⚙️": "gear", "🎵": "music", "🔊": "speaker", "🏠": "party", "🎧": "headphones", "📣": "megaphone", "🥤": "drink",
    "💰": "moneybag", "🏦": "vault", "🔋": "battery", "✨": "aura", "🎤": "mic",
}


def main():
    atlas_id, stripes_id = sys.argv[1], sys.argv[2]
    with open(os.path.join(ROOT, "assets", "ui", "build", "atlas.json"), encoding="utf-8") as f:
        layout = json.load(f)
    rects = layout["rects"]
    lines = [
        "-- The icon atlas: every icon the interface uses, in one 1024 x 1024 image.",
        "-- Drawn as SVG in assets/ui/icons (make_icons.py), rendered by assets/ui/atlas.html, uploaded,",
        "-- and this file written by tools/ui/icons_module.py. Do not edit the tables by hand.",
        "",
        "local Icons = {}",
        "",
        'Icons.ATLAS = "rbxassetid://%s"' % atlas_id,
        'Icons.STRIPES = "rbxassetid://%s" -- 64 x 64, tiles' % stripes_id,
        "",
        "Icons.rects = {",
    ]
    for name, (x, y, w, h) in rects.items():
        lines.append("\t%s = { %d, %d, %d, %d }," % (name, x, y, w, h))
    lines += ["}", "", "-- Emoji the older code still uses, and the icon that stands for each.", "Icons.EMOJI = {"]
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
        "\tif Icons.rects[name] then",
        "\t\treturn name",
        "\tend",
        "\tlocal trimmed = string.gsub(name, \"%s\", \"\")",
        "\treturn Icons.EMOJI[trimmed] or Icons.EMOJI[string.gsub(trimmed, \"\\u{FE0F}\", \"\")]",
        "end",
        "",
        "-- Points an ImageLabel or ImageButton at an icon. Returns false if there is no such icon.",
        "function Icons.apply(image: ImageLabel | ImageButton, name: string?): boolean",
        "\tlocal key = Icons.resolve(name)",
        "\tlocal rect = key and Icons.rects[key]",
        "\tif not rect then",
        "\t\timage.Image = \"\"",
        "\t\treturn false",
        "\tend",
        "\timage.Image = Icons.ATLAS",
        "\timage.ImageRectOffset = Vector2.new(rect[1], rect[2])",
        "\timage.ImageRectSize = Vector2.new(rect[3], rect[4])",
        "\treturn true",
        "end",
        "",
        "return Icons",
        "",
    ]
    out = os.path.join(ROOT, "StarterPlayerScripts", "Client", "UI", "Icons.luau")
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))
    print("wrote", out, "with", len(rects), "icons")


if __name__ == "__main__":
    main()
