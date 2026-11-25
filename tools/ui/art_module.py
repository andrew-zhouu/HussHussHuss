"""Writes StarterPlayerScripts/Client/UI/Art.luau from the art atlases' layout and their uploaded ids.

    python tools/ui/art_module.py

The layout comes from assets/ui/build/art.json, which tools/ui/art_atlas.py writes; the ids come
from the art_* entries of assets/ui/build/uploads.json ("rbxassetid://..." once uploaded, "" or 0
before). Run it after art_atlas.py and after every upload, and commit the files together.
"""
import json
import os
import re

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
BUILD = os.path.join(ROOT, "assets", "ui", "build")



def asset_id(value):
    """'rbxassetid://123', '123' or 123 -> 'rbxassetid://123'; anything else -> ''."""
    match = re.fullmatch(r"(?:rbxassetid://)?(\d+)", str(value or "").strip())
    return "rbxassetid://" + match.group(1) if match and int(match.group(1)) > 0 else ""


def main():
    with open(os.path.join(BUILD, "art.json"), encoding="utf-8") as f:
        layout = json.load(f)
    with open(os.path.join(BUILD, "uploads.json"), encoding="utf-8") as f:
        uploads = json.load(f)
    atlases = {name: asset_id(uploads.get(name)) for name in layout["atlases"]}
    counts = layout["kinds"]  # kind -> how many pictures, in the order art_atlas.py packed them
    cx, cy = layout["ballCentre"]
    lines = [
        "-- The collection art: a picture of every basketball, every move and (once drawn) every form,",
        "-- packed into 1024 x 1024 atlases. Drawn as SVG by assets/ui/art/make_art.py, rendered by",
        "-- tools/ui/art_atlas.py, uploaded, and this file written by tools/ui/art_module.py.",
        "-- Do not edit it by hand.",
        "",
        "local Art = {}",
        "",
        "export type Kind = " + " | ".join('"%s"' % k for k in counts),
        "",
        "-- Where the ball sits in a picture, as fractions of the picture: centre and diameter.",
        "Art.BALL_CENTRE = Vector2.new(%s, %s)" % (cx, cy),
        "Art.BALL_DIAMETER = %s" % layout["ballDiameter"],
        "Art.COUNT = { %s }" % ", ".join("%s = %d" % (k, n) for k, n in counts.items()),
        "",
        "-- Each atlas and its asset id (\"\" until it is uploaded).",
        "Art.ATLASES = {",
    ]
    for name, aid in atlases.items():
        lines.append('\t%s = "%s",' % (name, aid))
    lines += ["}", "", "-- kind -> index -> the picture's atlas and rect { x, y, width, height }.", "Art.pictures = {"]
    for kind in counts:
        entries = sorted((p for p in layout["pictures"] if p["kind"] == kind), key=lambda p: p["index"])
        lines.append("\t%s = {" % kind)
        for p in entries:
            lines.append('\t\t[%d] = { name = "%s", atlas = "%s", rect = { %d, %d, %d, %d } },'
                         % (p["index"], p["name"], p["atlas"], p["x"], p["y"], p["size"], p["size"]))
        lines.append("\t},")
    lines += [
        "}",
        "",
        "-- Pictures a dev tool supplies before an upload (an EditableImage's Content), by \"kind:index\".",
        "local overrides: { [string]: Content } = {}",
        "",
        "local function picture(kind: string, index: number)",
        "\tlocal pictures = (Art.pictures :: any)[kind]",
        "\treturn pictures and pictures[index]",
        "end",
        "",
        "-- True when Art.apply can show that picture: its atlas has an asset id, or a dev override is set.",
        "function Art.has(kind: string, index: number): boolean",
        "\tif overrides[kind .. \":\" .. index] then",
        "\t\treturn true",
        "\tend",
        "\tlocal p = picture(kind, index)",
        "\treturn p ~= nil and (Art.ATLASES :: any)[p.atlas] ~= \"\"",
        "end",
        "",
        "-- Points an ImageLabel or ImageButton at a picture. Returns false, and leaves the image alone,",
        "-- when there is nothing to show yet, so the caller can keep its icon.",
        "function Art.apply(image: ImageLabel | ImageButton, kind: string, index: number): boolean",
        "\tlocal content = overrides[kind .. \":\" .. index]",
        "\tif content then",
        "\t\timage.ImageContent = content",
        "\t\timage.ImageRectOffset = Vector2.zero",
        "\t\timage.ImageRectSize = Vector2.zero",
        "\t\treturn true",
        "\tend",
        "\tlocal p = picture(kind, index)",
        "\tlocal id = p and (Art.ATLASES :: any)[p.atlas]",
        "\tif not id or id == \"\" then",
        "\t\treturn false",
        "\tend",
        "\timage.Image = id",
        "\timage.ImageRectOffset = Vector2.new(p.rect[1], p.rect[2])",
        "\timage.ImageRectSize = Vector2.new(p.rect[3], p.rect[4])",
        "\treturn true",
        "end",
        "",
        "-- For dev tools: show `content` (e.g. Content.fromObject(editableImage)) for one picture instead",
        "-- of the atlas. nil removes the override. Labels already applied are not updated.",
        "function Art.override(kind: string, index: number, content: Content?)",
        "\toverrides[kind .. \":\" .. index] = content",
        "end",
        "",
        "-- The uploaded atlases' asset ids, for ContentProvider:PreloadAsync.",
        "function Art.preload(): { string }",
        "\tlocal ids = {}",
        "\tfor _, id in Art.ATLASES do",
        "\t\tif id ~= \"\" then",
        "\t\t\ttable.insert(ids, id)",
        "\t\tend",
        "\tend",
        "\treturn ids",
        "end",
        "",
        "return Art",
        "",
    ]
    out = os.path.join(ROOT, "StarterPlayerScripts", "Client", "UI", "Art.luau")
    # Written beside it and moved over it in one step, so Art.luau is never half written.
    tmp = out + ".tmp"
    with open(tmp, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))
    os.replace(tmp, out)
    uploaded = sum(1 for a in atlases.values() if a)
    print("wrote", out, "with", len(layout["pictures"]), "pictures;", uploaded, "of", len(atlases), "atlases uploaded")


if __name__ == "__main__":
    main()
