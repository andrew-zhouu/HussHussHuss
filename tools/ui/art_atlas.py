"""Renders the collection art (assets/ui/art) into the texture atlases the game uses.

    python tools/ui/art_atlas.py

It runs assets/ui/art/make_art.py first, so the SVGs are current, then:

  * renders every SVG named NN_name.svg in each kind's folder that exists (assets/ui/art/balls/,
    moves/ and forms/) to a 1024 x 1024 PNG with Edge headless. The art uses SVG filters and blend
    modes, so Chromium has to draw it. The page is transparent and Edge is told to paint no
    background, so the PNG keeps its alpha; the script checks that every render is RGBA with
    transparent corners and stops if one is not;
  * downsamples each to its kind's picture size with ffmpeg (Lanczos, on premultiplied colour so
    the soft edges of glows do not go dark);
  * packs each kind into 1024 x 1024 atlases on that kind's grid, one picture at the top left of
    each cell (so a 1-pixel transparent gutter). KINDS below says how big each kind's pictures
    are: balls and moves 511 px, four to an atlas (build/art_balls_a/b/c.png,
    build/art_moves_a/b.png), forms 340 px, nine to an atlas (build/art_forms.png);
  * writes build/art.json (where each picture is, how many of each kind, and where the ball sits
    in a picture) and build/art_sheet.png, a contact sheet of every picture, one block per kind,
    on a dark and on a light background;
  * makes build/uploads.json carry exactly one art_* entry per atlas written: adds an empty one for
    a new atlas, removes an empty one for an atlas no longer written, and leaves every other key
    alone. An id is filled in there by hand after an upload, then tools/ui/art_module.py writes
    Art.luau.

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

RENDER = 1024  # the size Edge draws each picture at, before it is downsampled to its kind's size
ATLAS = 1024
# kind, folder, picture size, cell size (the picture and a 1-pixel gutter), cells per row and column.
# A kind is packed only when its folder exists.
KINDS = (
    ("ball", "balls", 511, 512, 2),
    ("move", "moves", 511, 512, 2),
    ("form", "forms", 340, 341, 3),
)
THUMB = 150  # a picture on the contact sheet
SHEET_COLS = 6
BACKDROPS = ((0x14, 0x10, 0x33), (0xff, 0xf3, 0xda))  # the game's dark ink-blue, and cream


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
    """[(kind, folder, size, cell, grid, [(index, name, svg path)])] for each kind whose folder exists."""
    found = []
    for kind, folder, size, cell, grid in KINDS:
        assert grid * cell <= ATLAS and size < cell, kind
        path = os.path.join(ART, folder)
        if not os.path.isdir(path):
            continue
        items = []
        for file in sorted(os.listdir(path)):
            stem, ext = os.path.splitext(file)
            if ext.lower() == ".svg" and stem[:2].isdigit() and stem[2:3] == "_":
                items.append((int(stem[:2]), stem[3:], os.path.join(path, file)))
        if items:
            found.append((kind, folder, size, cell, grid, items))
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


def contact_sheet(blocks, path):
    """Every picture, small, one block of rows per kind (blocks: [[thumb, ...], ...]), on each
    backdrop in turn. A wider gap separates the kinds."""
    pad, gap = 10, 30
    rows = [(len(thumbs) + SHEET_COLS - 1) // SHEET_COLS for thumbs in blocks]
    band = sum(r * (THUMB + pad) for r in rows) + pad + gap * (len(blocks) - 1)
    width = SHEET_COLS * (THUMB + pad) + pad
    height = band * len(BACKDROPS)
    sheet = bytearray(width * height * 4)
    for b, colour in enumerate(BACKDROPS):
        fill = bytes((*colour, 255)) * width
        for y in range(b * band, (b + 1) * band):
            sheet[y * width * 4:(y + 1) * width * 4] = fill
        top = b * band + pad
        for k, thumbs in enumerate(blocks):
            for i, thumb in enumerate(thumbs):
                x = pad + (i % SHEET_COLS) * (THUMB + pad)
                y = top + (i // SHEET_COLS) * (THUMB + pad)
                blend(sheet, width, x, y, thumb, THUMB, colour)
            top += rows[k] * (THUMB + pad) + gap
    write_png(path, width, height, sheet)
    return width, height


def sync_upload_entries(names):
    """Makes uploads.json carry one art_* key per atlas in names. New keys are empty and go where
    the art keys are; an art_* key for an atlas no longer written is removed when it is empty (and
    kept, with a warning, when it holds an id). Every other key is left exactly as it is."""
    path = os.path.join(BUILD, "uploads.json")
    data = {}
    if os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    stale = [k for k in data if k.startswith("art_") and k not in names]
    removed = [k for k in stale if not data[k]]
    kept = [k for k in stale if data[k]]
    added = [n for n in names if n not in data]
    out, placed = {}, False
    for key, value in data.items():
        if key.startswith("art_") and not placed:
            for n in names:  # every art key, in atlas order, at the first art key's place
                out[n] = data.get(n, "")
            placed = True
        if key in removed or key in out:
            continue
        out[key] = value
    if not placed:
        for n in names:
            out[n] = ""
    if out != data or list(out) != list(data):
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(json.dumps(out, indent=2) + "\n")
    return added, removed, kept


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
        "atlasSize": [ATLAS, ATLAS],
        # Where the ball sits in a picture, as fractions of the picture (its size x size rect).
        "ballCentre": [round(make_art.CX / 512, 4), round(make_art.CY / 512, 4)],
        "ballDiameter": round(2 * make_art.R / 512, 4),
        "kinds": {},  # kind -> how many pictures of it there are
        "grids": {},  # kind -> { size, cell, grid } of its atlases
        "atlases": {}, "pictures": [],
    }
    blocks, warnings, written = [], [], []
    work = tempfile.mkdtemp(prefix="art_atlas_")
    try:
        for kind, folder, size, cell, grid, items in pictures():
            layout["kinds"][kind] = len(items)
            layout["grids"][kind] = {"size": size, "cell": cell, "grid": grid}
            thumbs = []
            per = grid * grid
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
                    x, y = (slot % grid) * cell, (slot // grid) * cell
                    blend(atlas, ATLAS, x, y, ffmpeg_raw(png, size), size)
                    thumbs.append(ffmpeg_raw(png, THUMB))
                    layout["pictures"].append({"kind": kind, "index": index, "name": pic, "atlas": name, "x": x, "y": y, "size": size})
                out = os.path.join(BUILD, name + ".png")
                write_png(out, ATLAS, ATLAS, atlas)
                layout["atlases"][name] = os.path.basename(out)
                written.append(out)
            blocks.append(thumbs)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    with open(os.path.join(BUILD, "art.json"), "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(layout, indent=1) + "\n")
    sheet = os.path.join(BUILD, "art_sheet.png")
    sw, sh = contact_sheet(blocks, sheet)
    added, removed, kept = sync_upload_entries(list(layout["atlases"]))
    stale_png = [f for f in os.listdir(BUILD) if f.startswith("art_") and f.endswith(".png")
                 and f != "art_sheet.png" and f not in layout["atlases"].values()]

    print("rendered %s" % ", ".join("%d %ss" % (n, k) for k, n in layout["kinds"].items()))
    for out in written:
        size = os.path.getsize(out)
        print("wrote %s (%d KB)%s" % (os.path.relpath(out, ROOT), size // 1024, "  OVER 2 MB" if size > 2 * 1024 * 1024 else ""))
    print("wrote assets/ui/build/art.json and assets/ui/build/art_sheet.png (%d x %d)" % (sw, sh))
    if added:
        print("added empty upload entries to uploads.json: " + ", ".join(added))
    if removed:
        print("removed empty upload entries for atlases no longer written: " + ", ".join(removed))
    for k in kept:
        print("warning: uploads.json has an id for %s, which is no longer written; left in place" % k)
    for f in stale_png:
        print("warning: assets/ui/build/%s is no longer written by this tool; delete it" % f)
    for w in warnings:
        print("warning: " + w)
    print("next: upload the atlases, put their ids in assets/ui/build/uploads.json, run tools/ui/art_module.py")


if __name__ == "__main__":
    main()
