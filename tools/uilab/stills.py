"""Turns a UI-lab recording into one still per shot, cropped to the emulated device.

    python tools/uilab/stills.py <recording.mp4> <out dir> [--rect x:y:w:h] [--sheet <sheet.png>]
                                 [--cols n] [--width px] <name> [<name> ...]

tools/uilab/shots.sh flashes the lab's corner square once per shot; the still is taken a moment
after each flash. The last N flashes in the recording are matched to the N names, in order.
A name can carry a folder and its own rectangle, so one recording can hold several devices:
"phone/court@46:0:1328:614" writes <out dir>/phone/court.png cropped to that rect.
--rect      the device's rectangle in the viewport, as printed by the lab's `device` command
--viewport  the viewport's size when that was printed, W:H (the recording may be slightly smaller)
--sheet     also lay all the stills out as one picture (for reading many states at once)
--cols      stills per row on the sheet (default 2)
--width     width of each still on the sheet (default 640)

Needs ffmpeg (see tools/lab/cut.py for where it is looked for).
"""
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lab"))
from cut import FFMPEG  # noqa: E402

VIEWPORT = "1419:614"  # the viewport the rect was measured in (the lab prints it); --viewport overrides
DELAY = 0.3  # seconds after the flash starts: the square is gone and the frame is settled


def flashes(video):
    log = subprocess.run([FFMPEG, "-hide_banner", "-nostdin", "-i", video, "-vf", "crop=8:8:3:3,signalstats,metadata=print", "-an", "-f", "null", "-"],
                         capture_output=True, text=True, errors="replace").stderr
    times, time, lit = [], 0.0, False
    for line in log.splitlines():
        m = re.search(r"pts_time:([0-9.]+)", line)
        if m:
            time = float(m.group(1))
        m = re.search(r"signalstats\.YAVG=([0-9.]+)", line)
        if m:
            bright = float(m.group(1)) > 215
            if bright and not lit:
                times.append(time)
            lit = bright
    return times


def option(args, name, default=None):
    if name in args:
        i = args.index(name)
        value = args[i + 1]
        del args[i:i + 2]
        return value
    return default


def main():
    args = sys.argv[1:]
    rect = option(args, "--rect")
    viewport_arg = option(args, "--viewport")
    sheet = option(args, "--sheet")
    cols = int(option(args, "--cols", 2))
    width = int(option(args, "--width", 640))
    video, out, names = args[0], args[1], args[2:]
    os.makedirs(out, exist_ok=True)
    starts = flashes(video)
    if len(starts) < len(names):
        sys.exit("found %d flashes for %d shots: %s" % (len(starts), len(names), starts))
    # The recording is the whole viewport, scaled a little smaller, and not by the same amount
    # across and down (1408 x 560 for 1421 x 574): each axis has its own factor.
    viewport = viewport_arg or VIEWPORT
    vw, vh = (float(v) for v in viewport.split(":"))
    probe = subprocess.run([FFMPEG, "-hide_banner", "-i", video], capture_output=True, text=True, errors="replace").stderr
    m = re.search(r"Video:.*?, (\d{2,5})x(\d{2,5})", probe)
    kx, ky = (int(m.group(1)) / vw, int(m.group(2)) / vh) if m else (1, 1)

    def crop_for(text):
        if not text:
            return []
        x, y, w, h = (float(v) for v in text.split(":"))
        x, y, w, h = round(x * kx), round(y * ky), int(w * kx) // 2 * 2, int(h * ky) // 2 * 2
        return ["-vf", "crop=%d:%d:%d:%d" % (w, h, x, y)]

    paths = []
    for index, (name, start) in enumerate(zip(names, starts[-len(names):])):
        # A name may carry its own rect ("phone/court@46:0:1328:614") and a folder.
        name, _, own = name.partition("@")
        names[index] = name
        path = os.path.join(out, name + ".png")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        subprocess.run([FFMPEG, "-hide_banner", "-nostdin", "-v", "error", "-y", "-ss", "%.3f" % (start + DELAY), "-i", video] + crop_for(own or rect) + ["-frames:v", "1", path], check=True)
        paths.append(path)
        print(path)
    if sheet:
        rows = (len(paths) + cols - 1) // cols
        inputs = []
        for path in paths:
            inputs += ["-i", path]
        font = r"C\:/Windows/Fonts/arialbd.ttf"
        chains = []
        for i, name in enumerate(names):
            chains.append("[%d:v]scale=%d:-2,drawtext=fontfile='%s':text='%s':x=8:y=6:fontsize=20:fontcolor=white:borderw=2:bordercolor=black[v%d]" % (i, width, font, name.replace(":", " "), i))
        blank = len(paths)
        filler = rows * cols - len(paths)
        layout = []
        for i in range(rows * cols):
            layout.append("%d_%d" % ((i % cols) * width, 0))
        # xstack needs every cell's position; heights come from the first still.
        probe = subprocess.run([FFMPEG, "-hide_banner", "-i", paths[0], "-vf", "scale=%d:-2" % width, "-f", "null", "-"], capture_output=True, text=True, errors="replace").stderr
        m = re.search(r"Stream.*Video:.* (\d+)x(\d+)", probe.split("Output")[-1]) or re.search(r", (\d+)x(\d+)", probe)
        height = int(m.group(2)) if m else int(width * 0.5)
        positions = "|".join("%d_%d" % ((i % cols) * width, (i // cols) * height) for i in range(len(paths)))
        graph = ";".join(chains) + ";" + "".join("[v%d]" % i for i in range(len(paths))) + "xstack=inputs=%d:layout=%s:fill=black" % (len(paths), positions)
        if len(paths) == 1:
            graph = chains[0].replace("[v0]", "")
        subprocess.run([FFMPEG, "-hide_banner", "-nostdin", "-v", "error", "-y"] + inputs + ["-filter_complex", graph, "-frames:v", "1", sheet], check=True)
        print(sheet)


if __name__ == "__main__":
    main()
