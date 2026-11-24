"""Lays UI-lab stills out side by side, each labelled: for comparing layout candidates, devices or
before and after at a glance.

    python tools/uilab/grid.py <out.png> [--cols n] [--width px] <label>=<still.png> [...]

Every still is scaled to the same width (default 640) and keeps its shape; a row is as tall as its
tallest still. Needs ffmpeg (see tools/lab/cut.py).
"""
import os
import subprocess
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lab"))
from cut import FFMPEG  # noqa: E402


def option(args, name, default):
    if name in args:
        i = args.index(name)
        value = args[i + 1]
        del args[i:i + 2]
        return value
    return default


def size_of(path, width):
    probe = subprocess.run([FFMPEG, "-hide_banner", "-i", path], capture_output=True, text=True, errors="replace").stderr
    import re
    m = re.search(r", (\d{2,5})x(\d{2,5})", probe)
    w, h = (int(m.group(1)), int(m.group(2))) if m else (width, width // 2)
    return width, int(h * width / w) // 2 * 2


def main():
    args = sys.argv[1:]
    cols = int(option(args, "--cols", 3))
    width = int(option(args, "--width", 640))
    out, items = args[0], [a.split("=", 1) for a in args[1:]]
    font = r"C\:/Windows/Fonts/arialbd.ttf"
    heights = [size_of(path, width)[1] for _, path in items]
    rows = (len(items) + cols - 1) // cols
    row_heights = [max(heights[r * cols:(r + 1) * cols]) for r in range(rows)]
    inputs, chains, positions = [], [], []
    for i, (label, path) in enumerate(items):
        inputs += ["-i", path]
        text = label.replace(":", " ").replace("'", "")
        chains.append("[%d:v]scale=%d:-2,drawtext=fontfile='%s':text='%s':x=10:y=8:fontsize=24:fontcolor=yellow:borderw=3:bordercolor=black[v%d]" % (i, width, font, text, i))
        r, c = divmod(i, cols)
        positions.append("%d_%d" % (c * width, sum(row_heights[:r])))
    graph = ";".join(chains) + ";" + "".join("[v%d]" % i for i in range(len(items))) + "xstack=inputs=%d:layout=%s:fill=0x181030" % (len(items), "|".join(positions))
    if len(items) == 1:
        graph = chains[0].replace("[v0]", "")
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    subprocess.run([FFMPEG, "-hide_banner", "-nostdin", "-v", "error", "-y"] + inputs + ["-filter_complex", graph, "-frames:v", "1", out], check=True)
    print(out)


if __name__ == "__main__":
    main()
