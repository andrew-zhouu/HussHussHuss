"""Renders the Glaze icon atlas: every icon with a white sticker edge baked in.

    python tools/ui/glaze_atlas.py

The classic atlas (assets/ui/atlas.html -> build/atlas.png, atlas.json) is not touched. This
writes a second one beside it:

  * runs assets/ui/icons/make_icons.py first, so the SVGs are current;
  * wraps each icon's drawing (from make_icons.ICONS) in a sticker: the drawing is stamped as a
    white silhouette at STAMPS points round a circle of radius EDGE (a round dilation of its whole
    silhouette, ink outline included), the drawing goes on top, and the icon's own short hard
    shadow (make_icons.SHADOW) is cast by the whole sticker, so it falls under the white edge and
    never between the edge and the drawing. The drawing is not edited;
  * EDGE is 2 px at an icon size of 58 (assets/ui/reference/ui2/tokens.json, material.icons);
  * each sticker is drawn with PAD units of transparent room on every side, so the edge and the
    shadow are never clipped. A 128-pixel cell therefore holds (128 + 2 PAD) units: shown in a label
    SCALE times the classic size, the drawing comes out at the classic size;
  * renders each with Edge headless (tools/ui/art_atlas.py's way: transparent page, RGBA checked),
    downsamples to 128 with ffmpeg and packs them on the classic atlas's grid: an icon in the
    classic atlas keeps its rectangle, a new icon (shopbag) takes a free cell. The effect sprites
    (fx_rays, fx_glow) get no edge and keep their rectangles;
  * writes build/atlas_glaze.png, build/atlas_glaze.json (the same layout keys as atlas.json, plus
    pad and scale) and build/atlas_glaze_sheet.png: every icon with the drawing at 58 px on the blue
    button colour and on dark indigo, to judge the edge;
  * adds an empty "atlas_glaze" entry to build/uploads.json if it has none.

Then tools/ui/icons_module.py writes Icons.luau. Needs Edge and ffmpeg, like art_atlas.py.
"""
import importlib.util
import json
import math
import os
import re
import shutil
import sys
import tempfile

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
ICON_DIR = os.path.join(ROOT, "assets", "ui", "icons")
BUILD = os.path.join(ROOT, "assets", "ui", "build")

ATLAS = 1024
CELL = 128  # as the classic atlas
UNITS = 128  # an icon's drawing is 128 x 128 units
EDGE = UNITS * 2 / 58  # the white edge, in units: 2 px at a 58-px icon (about 3.5%)
PAD = 14  # transparent room round the drawing, in units: the edge, the 5-unit drop and its blur
VIEW = UNITS + 2 * PAD
SCALE = VIEW / UNITS  # how much bigger a Glaze label is than a classic one for the same drawing size
STAMPS = 32  # white copies round the circle: the edge's outline is a 32-gon, smooth at any size used
SHEET_ICON = 58  # the drawing's size on the contact sheet
SHEET_COLS = 7
SHEET_BACKDROPS = ((0x2f, 0x9d, 0xff), (0x2a, 0x1c, 0x7c))  # the blue button colour, dark indigo


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def sticker(icon_svg, shadow):
    """The icon's SVG with the white edge round it and the shadow under the edge."""
    m = re.fullmatch(r'<svg [^>]*><defs>(.*?)</defs><g filter="url\(#sh\)">(.*)</g></svg>', icon_svg, re.S)
    if not m:
        sys.exit("an icon is not in make_icons.svg()'s shape")
    defs, body = m.groups()
    if not defs.startswith(shadow):
        sys.exit("an icon's defs do not start with make_icons.SHADOW")
    stamps = "".join('<use href="#art" transform="translate(%.3f %.3f)"/>'
                     % (EDGE * math.cos(2 * math.pi * i / STAMPS), EDGE * math.sin(2 * math.pi * i / STAMPS))
                     for i in range(STAMPS))
    region = 'filterUnits="userSpaceOnUse" x="%d" y="%d" width="%d" height="%d"' % (-PAD, -PAD, VIEW, VIEW)
    white = ('<filter id="glaze_white" %s><feFlood flood-color="#ffffff"/>'
             '<feComposite in2="SourceAlpha" operator="in"/></filter>' % region)
    # The same drop as make_icons.SHADOW, over the whole sticker (a fixed region: a percentage one
    # would follow the bigger bounding box).
    drop = re.sub(r'id="sh" x="[^"]*" y="[^"]*" width="[^"]*" height="[^"]*"', 'id="sh" ' + region, shadow)
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%d %d %d %d" width="%d" height="%d">'
            '<defs>%s%s%s</defs><g filter="url(#sh)"><g filter="url(#glaze_white)">%s</g><g id="art">%s</g></g></svg>'
            % (-PAD, -PAD, VIEW, VIEW, VIEW, VIEW, drop, white, defs[len(shadow):], stamps, body))


def free_cells(taken):
    """The free 128 cells of the atlas, in reading order."""
    def overlaps(x, y, r):
        return x < r[0] + r[2] and r[0] < x + CELL and y < r[1] + r[3] and r[1] < y + CELL
    return [(x, y) for y in range(0, ATLAS, CELL) for x in range(0, ATLAS, CELL)
            if not any(overlaps(x, y, r) for r in taken)]


def ink_margin(rgba, n):
    """How far, in units, the nearest visible pixel is from each side of a render."""
    rows = [y for y in range(n) if any(rgba[(y * n + x) * 4 + 3] > 2 for x in range(n))]
    cols = [x for x in range(n) if any(rgba[(y * n + x) * 4 + 3] > 2 for y in range(n))]
    k = VIEW / n
    return {"top": rows[0] * k, "bottom": (n - 1 - rows[-1]) * k, "left": cols[0] * k, "right": (n - 1 - cols[-1]) * k}


def main():
    aa = load("art_atlas", os.path.join(ROOT, "tools", "ui", "art_atlas.py"))
    for tool in ("ffmpeg", "ffprobe"):
        if not shutil.which(tool):
            sys.exit(tool + " is not on PATH")
    if not os.path.exists(aa.EDGE):
        sys.exit("Edge not found at " + aa.EDGE)
    icons = load("make_icons", os.path.join(ICON_DIR, "make_icons.py"))
    icons.main()
    with open(os.path.join(BUILD, "atlas.json"), encoding="utf-8") as f:
        classic = json.load(f)["rects"]

    # The classic rectangles first, then a free cell for each icon the classic atlas lacks.
    rects = {}
    for name, r in classic.items():
        if name.startswith("fx_") or name in icons.ICONS:
            rects[name] = list(r)
    new = [n for n in icons.ICONS if n not in rects]
    cells = free_cells(rects.values())
    if len(cells) < len(new):
        sys.exit("no room in the atlas for " + ", ".join(new[len(cells):]))
    for name, (x, y) in zip(new, cells):
        rects[name] = [x, y, CELL, CELL]

    atlas = bytearray(ATLAS * ATLAS * 4)
    thumbs, margins, written = [], {}, []
    thumb = round(SHEET_ICON * SCALE)
    work = tempfile.mkdtemp(prefix="glaze_atlas_")
    try:
        for name, (x, y, w, h) in rects.items():
            fx = name.startswith("fx_")
            src = os.path.join(work, name + ".svg")
            with open(src, "w", encoding="utf-8") as f:
                if fx:
                    with open(os.path.join(ICON_DIR, name + ".svg"), encoding="utf-8") as g:
                        f.write(g.read())
                else:
                    f.write(sticker(icons.ICONS[name], icons.SHADOW))
            png = os.path.join(work, name + ".png")
            aa.render(src, png, work)
            full = aa.ffmpeg_raw(png)
            if not fx:
                edges = aa.check_render(name, png, full)
                if edges:
                    sys.exit("%s: the sticker reaches the edge of its cell (%s): raise PAD" % (name, "; ".join(edges)))
                margins[name] = ink_margin(aa.ffmpeg_raw(png, 256), 256)
                thumbs.append((name, aa.ffmpeg_raw(png, thumb)))
            aa.blend(atlas, ATLAS, x, y, aa.ffmpeg_raw(png, w), w)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    out = os.path.join(BUILD, "atlas_glaze.png")
    aa.write_png(out, ATLAS, ATLAS, atlas)
    layout = {"size": [ATLAS, ATLAS], "cell": CELL, "pad": PAD, "units": UNITS, "scale": round(SCALE, 4),
              "edge": round(EDGE, 3), "rects": rects}
    with open(os.path.join(BUILD, "atlas_glaze.json"), "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(layout, indent=1) + "\n")
    sheet = os.path.join(BUILD, "atlas_glaze_sheet.png")
    sw, sh = contact_sheet(aa, [t for _, t in thumbs], thumb, sheet)
    added = aa.ensure_upload_entries(["atlas_glaze"])

    tightest = min(((side, m, n) for n, ms in margins.items() for side, m in ms.items()), key=lambda t: t[1])
    print("rendered %d stickered icons and %d effect sprites (edge %.2f units, pad %d, scale %.4f)"
          % (len(thumbs), len(rects) - len(thumbs), EDGE, PAD, SCALE))
    print("new cells: " + (", ".join("%s at %s" % (n, rects[n][:2]) for n in new) or "none"))
    print("tightest room left: %.1f units at the %s of %s" % (tightest[1], tightest[0], tightest[2]))
    print("wrote assets/ui/build/atlas_glaze.png (%d KB), atlas_glaze.json, atlas_glaze_sheet.png (%d x %d)"
          % (os.path.getsize(out) // 1024, sw, sh))
    if added:
        print("added an empty upload entry to uploads.json: " + ", ".join(added))
    print("next: upload atlas_glaze.png, put its id in assets/ui/build/uploads.json, run tools/ui/icons_module.py")


def contact_sheet(aa, thumbs, size, path):
    """Every Glaze icon, the drawing at SHEET_ICON px, on each backdrop in turn."""
    pad = 12
    rows = (len(thumbs) + SHEET_COLS - 1) // SHEET_COLS
    band = rows * (size + pad) + pad
    width = SHEET_COLS * (size + pad) + pad
    height = band * len(SHEET_BACKDROPS)
    sheet = bytearray(width * height * 4)
    for b, colour in enumerate(SHEET_BACKDROPS):
        fill = bytes((*colour, 255)) * width
        for y in range(b * band, (b + 1) * band):
            sheet[y * width * 4:(y + 1) * width * 4] = fill
        for i, t in enumerate(thumbs):
            x = pad + (i % SHEET_COLS) * (size + pad)
            y = b * band + pad + (i // SHEET_COLS) * (size + pad)
            aa.blend(sheet, width, x, y, t, size, colour)
    aa.write_png(path, width, height, sheet)
    return width, height


if __name__ == "__main__":
    main()
