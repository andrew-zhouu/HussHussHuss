"""Renders the collection art (assets/ui/art) into the texture atlases the game uses.

    python tools/ui/art_atlas.py

It runs assets/ui/art/make_art.py first, so the SVGs are current, then:

  * renders every SVG in assets/ui/art/balls/ (and assets/ui/art/moves/, when it exists) to a
    1024 x 1024 PNG with Edge headless. The art uses SVG filters and blend modes, so Chromium has
    to draw it. The page is transparent and Edge is told to paint no background, so the PNG keeps
    its alpha; the script checks that every render is RGBA with transparent corners and stops if
    one is not;
  * downsamples each to 340 x 340 with ffmpeg (Lanczos, on premultiplied colour so the soft edges
    of glows do not go dark);
  * packs them nine to a 1024 x 1024 atlas, on a 3 x 3 grid of 341-pixel cells, one picture at the
    top left of each cell (so a 1-pixel transparent gutter): build/art_balls_a.png (balls 1-9),
    build/art_balls_b.png (balls 10-12), build/art_moves.png (when the moves exist);
  * writes build/art.json (where each picture is, and where the ball sits in a picture) and
    build/art_sheet.png, a contact sheet of every picture on a dark and on a light background;
  * adds an empty entry for each atlas to build/uploads.json if it has none. An id is filled in
    there by hand after an upload, then tools/ui/art_module.py writes Art.luau.

Needs Edge (the usual Windows path) and ffmpeg on PATH. Python's standard library only.
"""
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
ART = os.path.join(ROOT, "assets", "ui", "art")
BUILD = os.path.join(ROOT, "assets", "ui", "build")
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"

RENDER = 1024  # the size Edge draws each picture at
SIZE = 340  # a picture in the atlas
CELL = 341  # a cell: the picture and a 1-pixel gutter
GRID = 3  # cells per row and per column
ATLAS = 1024
KINDS = (("ball", "balls"), ("move", "moves"))
THUMB = 150  # a picture on the contact sheet
SHEET_COLS = 6
BACKDROPS = ((0x14, 0x10, 0x33), (0xff, 0xf3, 0xda))  # the game's dark ink-blue, and cream
PLANNED_ATLASES = ("art_balls_a", "art_balls_b", "art_moves")  # each gets an uploads.json entry, drawn or not


def load_make_art():
    spec = importlib.util.spec_from_file_location("make_art", os.path.join(ART, "make_art.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def ffmpeg_raw(png, size=None):
    """The picture as straight RGBA bytes, optionally resized to size x size."""
    cmd = ["ffmpeg", "-v", "error", "-i", png]
    if size:
        cmd += ["-vf", "format=rgba64le,premultiply=inplace=1,scale=%d:%d:flags=lanczos+accurate_rnd,unpremultiply=inplace=1" % (size, size)]
    cmd += ["-f", "rawvideo", "-pix_fmt", "rgba", "-"]
    return subprocess.run(cmd, check=True, capture_output=True).stdout


def write_png(path, width, height, rgba):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", "%dx%d" % (width, height),
                    "-i", "-", "-frames:v", "1", "-update", "1", path], input=bytes(rgba), check=True)


def pix_fmt(png):
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=pix_fmt", "-of", "csv=p=0", png],
                         check=True, capture_output=True, text=True).stdout
    return out.strip()


def render(svg_path, png, work):
    """Draws one SVG at RENDER x RENDER on a transparent page with Edge headless."""
    with open(svg_path, encoding="utf-8") as f:
        svg = f.read()
    page = os.path.join(work, "page.html")
    with open(page, "w", encoding="utf-8") as f:
        f.write('<!doctype html><html><head><meta charset="utf-8"><style>html,body{margin:0;padding:0;'
                'background:transparent;overflow:hidden}svg{display:block;width:%dpx;height:%dpx}</style></head>'
                '<body>%s</body></html>' % (RENDER, RENDER, svg))
    if os.path.exists(png):
        os.remove(png)
    subprocess.run([EDGE, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--default-background-color=00000000", "--window-size=%d,%d" % (RENDER, RENDER),
                    "--user-data-dir=" + os.path.join(work, "profile"), "--no-first-run", "--no-default-browser-check",
                    "--screenshot=" + png, "file:///" + page.replace("\\", "/")],
                   check=True, capture_output=True, timeout=120)
    if not os.path.exists(png):
        sys.exit("Edge wrote no screenshot for " + svg_path)


def check_render(name, png, rgba):
    """Stops unless the render is RGBA with transparent corners. Returns warnings about art that
    touches the edge of the picture (and may be cut off there)."""
    fmt = pix_fmt(png)
    if fmt not in ("rgba", "rgba64be", "rgba64le"):
        sys.exit("%s: Edge rendered %s, not RGBA: no transparency" % (name, fmt))
    n = RENDER
    alpha = lambda x, y: rgba[(y * n + x) * 4 + 3]
    if any(alpha(x, y) for x, y in ((0, 0), (n - 1, 0), (0, n - 1), (n - 1, n - 1))):
        sys.exit("%s: the corners are not transparent; Edge painted a background" % name)
    edges = {
        "top": max(alpha(x, 0) for x in range(n)), "bottom": max(alpha(x, n - 1) for x in range(n)),
        "left": max(alpha(0, y) for y in range(n)), "right": max(alpha(n - 1, y) for y in range(n)),
    }
    return ["%s (alpha up to %d/255%s)" % (side, a, ", cut off" if a >= 128 else ", a faint glow")
            for side, a in edges.items() if a]


def pictures():
    """[(kind, folder, [(index, name, svg path)])] for each kind whose folder exists."""
    found = []
    for kind, folder in KINDS:
        path = os.path.join(ART, folder)
        if not os.path.isdir(path):
            continue
        items = []
        for file in sorted(os.listdir(path)):
            stem, ext = os.path.splitext(file)
            if ext.lower() == ".svg" and stem[:2].isdigit() and stem[2:3] == "_":
                items.append((int(stem[:2]), stem[3:], os.path.join(path, file)))
        if items:
            found.append((kind, folder, items))
    return found


def atlas_name(folder, chunk, chunks):
    return "art_%s" % folder + ("_%s" % "abcdefgh"[chunk] if chunks > 1 else "")


def blend(dst, dst_w, x0, y0, src, size, backdrop=None):
    """Draws src (size x size straight RGBA) onto dst at (x0, y0): copied as is, or composited over
    an opaque backdrop when one is given."""
    for y in range(size):
        row = (y0 + y) * dst_w + x0
        if backdrop is None:
            dst[row * 4:(row + size) * 4] = src[y * size * 4:(y + 1) * size * 4]
            continue
        for x in range(size):
            s = (y * size + x) * 4
            a = src[s + 3]
            d = (row + x) * 4
            for c in range(3):
                dst[d + c] = (src[s + c] * a + dst[d + c] * (255 - a) + 127) // 255


def contact_sheet(thumbs, path):
    """Every picture, small, on each backdrop in turn."""
    pad = 10
    rows = (len(thumbs) + SHEET_COLS - 1) // SHEET_COLS
    band = rows * (THUMB + pad) + pad
    width = SHEET_COLS * (THUMB + pad) + pad
    height = band * len(BACKDROPS)
    sheet = bytearray(width * height * 4)
    for b, colour in enumerate(BACKDROPS):
        for y in range(b * band, (b + 1) * band):
            for x in range(width):
                sheet[(y * width + x) * 4:(y * width + x) * 4 + 4] = bytes((*colour, 255))
        for i, thumb in enumerate(thumbs):
            x = pad + (i % SHEET_COLS) * (THUMB + pad)
            y = b * band + pad + (i // SHEET_COLS) * (THUMB + pad)
            blend(sheet, width, x, y, thumb, THUMB, colour)
    write_png(path, width, height, sheet)
    return width, height


def ensure_upload_entries(names):
    path = os.path.join(BUILD, "uploads.json")
    data = {}
    if os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    added = [n for n in names if n not in data]
    for n in added:
        data[n] = ""
    if added:
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(json.dumps(data, indent=2) + "\n")
    return added


def main():
    for tool in ("ffmpeg", "ffprobe"):
        if not shutil.which(tool):
            sys.exit(tool + " is not on PATH")
    if not os.path.exists(EDGE):
        sys.exit("Edge not found at " + EDGE)
    make_art = load_make_art()
    make_art.main()
    os.makedirs(BUILD, exist_ok=True)

    layout = {
        "atlasSize": [ATLAS, ATLAS], "cell": CELL, "size": SIZE, "grid": GRID,
        # Where the ball sits in a picture, as fractions of the picture (the SIZE x SIZE rect).
        "ballCentre": [round(make_art.CX / 512, 4), round(make_art.CY / 512, 4)],
        "ballDiameter": round(2 * make_art.R / 512, 4),
        "atlases": {}, "pictures": [],
    }
    thumbs, warnings, written = [], [], []
    work = tempfile.mkdtemp(prefix="art_atlas_")
    try:
        for kind, folder, items in pictures():
            per = GRID * GRID
            chunks = (len(items) + per - 1) // per
            for chunk in range(chunks):
                name = atlas_name(folder, chunk, chunks)
                atlas = bytearray(ATLAS * ATLAS * 4)
                for slot, (index, pic, svg) in enumerate(items[chunk * per:(chunk + 1) * per]):
                    png = os.path.join(work, "%s_%02d.png" % (kind, index))
                    render(svg, png, work)
                    edges = check_render(os.path.basename(svg), png, ffmpeg_raw(png))
                    if edges:
                        warnings.append("%s reaches the edge of the picture: %s" % (os.path.basename(svg), "; ".join(edges)))
                    x, y = (slot % GRID) * CELL, (slot // GRID) * CELL
                    blend(atlas, ATLAS, x, y, ffmpeg_raw(png, SIZE), SIZE)
                    thumbs.append(ffmpeg_raw(png, THUMB))
                    layout["pictures"].append({"kind": kind, "index": index, "name": pic, "atlas": name, "x": x, "y": y, "size": SIZE})
                out = os.path.join(BUILD, name + ".png")
                write_png(out, ATLAS, ATLAS, atlas)
                layout["atlases"][name] = os.path.basename(out)
                written.append(out)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    with open(os.path.join(BUILD, "art.json"), "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(layout, indent=1) + "\n")
    sheet = os.path.join(BUILD, "art_sheet.png")
    sw, sh = contact_sheet(thumbs, sheet)
    added = ensure_upload_entries(list(dict.fromkeys(list(layout["atlases"]) + list(PLANNED_ATLASES))))

    counts = {}
    for p in layout["pictures"]:
        counts[p["kind"]] = counts.get(p["kind"], 0) + 1
    print("rendered %s" % ", ".join("%d %ss" % (n, k) for k, n in counts.items()))
    for out in written:
        print("wrote %s (%d KB)" % (os.path.relpath(out, ROOT), os.path.getsize(out) // 1024))
    print("wrote assets/ui/build/art.json and assets/ui/build/art_sheet.png (%d x %d)" % (sw, sh))
    if added:
        print("added empty upload entries to uploads.json: " + ", ".join(added))
    for w in warnings:
        print("warning: " + w)
    print("next: upload the atlases, put their ids in assets/ui/build/uploads.json, run tools/ui/art_module.py")


if __name__ == "__main__":
    main()
