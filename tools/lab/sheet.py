"""Lays the frames of a take out as one picture, in reading order, each stamped with its time in
hundredths of a second from the start of the action. This is how an assistant, which cannot watch
a video, reads motion: spacing between neighbouring frames is speed, and a pose that does not
change across several frames is a hold.

    python tools/lab/sheet.py <take.mp4> <out.png> [--from s] [--to s] [--fps n] [--cols n]
                              [--cell px] [--crop x0:y0:x1:y1] [--lead s]

--from/--to   the part of the take to show, in seconds of the action (default: all of it)
--fps         frames per second to sample (default 15; the takes are 30)
--cols        frames per row (default 6)
--cell        width of one frame in the sheet, pixels (default 420)
--crop        keep only this part of the picture, as fractions: left:top:right:bottom
--lead        seconds of the take before the action starts (cut.py's --lead, default 0.15)
"""
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cut import FFMPEG  # noqa: E402


def option(args, name, default):
    if name in args:
        i = args.index(name)
        value = args[i + 1]
        del args[i:i + 2]
        return value
    return default


def main():
    args = sys.argv[1:]
    start = float(option(args, "--from", 0))
    end = option(args, "--to", None)
    fps = float(option(args, "--fps", 15))
    cols = int(option(args, "--cols", 6))
    cell = int(option(args, "--cell", 420))
    crop = option(args, "--crop", None)
    lead = float(option(args, "--lead", 0.15))
    clip, out = args[0], args[1]

    probe = subprocess.run([FFMPEG, "-hide_banner", "-i", clip], capture_output=True, text=True, errors="replace").stderr
    length = 0.0
    for line in probe.splitlines():
        if "Duration:" in line:
            h, m, s = line.split("Duration:")[1].split(",")[0].strip().split(":")
            length = int(h) * 3600 + int(m) * 60 + float(s)
    end = float(end) if end is not None else length - lead
    frames = max(1, int(round((end - start) * fps)))
    rows = (frames + cols - 1) // cols

    chain = ["trim=start=%.3f:end=%.3f" % (start + lead, end + lead), "fps=%g" % fps]
    if crop:
        x0, y0, x1, y1 = (float(v) for v in crop.split(":"))
        chain.append("crop=iw*%.4f:ih*%.4f:iw*%.4f:ih*%.4f" % (x1 - x0, y1 - y0, x0, y0))
    chain.append("scale=%d:-2" % cell)
    font = next((f for f in (r"C:\Windows\Fonts\arialbd.ttf", r"C:\Windows\Fonts\segoeuib.ttf") if os.path.exists(f)), None)
    if font:
        escaped = font.replace("\\", "/").replace(":", "\\:")
        chain.append("drawtext=fontfile='%s':text='%%{eif\\:(t-%.3f)*100\\:d}':x=8:y=6:fontsize=%d:fontcolor=white:borderw=2:bordercolor=black"
                     % (escaped, lead, max(14, cell // 16)))
    chain.append("tile=%dx%d:padding=2:color=black" % (cols, rows))
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    subprocess.run([FFMPEG, "-hide_banner", "-nostdin", "-v", "error", "-y", "-i", clip, "-vf", ",".join(chain), "-frames:v", "1", out], check=True)
    print("%s: %d frames, %.2fs to %.2fs at %g a second" % (out, frames, start, end, fps))


if __name__ == "__main__":
    main()
