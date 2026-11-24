"""Cuts a lab recording into one clip per take, by the white sync square the lab flashes in the
top-left corner when an action starts (lab command: sync on).

    python tools/lab/cut.py <recording.mp4> <out dir> <name>:<seconds> [<name>:<seconds> ...]

Each take becomes <out dir>/<name>.mp4 at full speed, cropped to 4:3 around the middle of the
picture. With --sheets <dir>, also writes for each take the two pictures an assistant reads motion
from: <name>_frames.png (every other frame, in reading order) and <name>_trail.png (the whole take
in one picture: bright things leave their path behind them). Needs ffmpeg on PATH, in FFMPEG, or
installed by winget.
"""
import glob
import os
import re
import shutil
import subprocess
import sys


def find_ffmpeg():
    exe = os.environ.get("FFMPEG") or shutil.which("ffmpeg")
    if exe:
        return exe
    hits = glob.glob(os.path.expandvars(r"%LOCALAPPDATA%\Microsoft\WinGet\Packages\Gyan.FFmpeg*\*\bin\ffmpeg.exe"))
    if not hits:
        sys.exit("ffmpeg not found: put it on PATH or set FFMPEG")
    return hits[0]


FFMPEG = find_ffmpeg()


def run(args, capture=False):
    result = subprocess.run([FFMPEG, "-hide_banner", "-nostdin"] + args, capture_output=True, text=True, errors="replace")
    return result.stderr if capture else None


def flashes(video):
    """Times at which the sync square turns white."""
    log = run(["-i", video, "-vf", "crop=16:16:6:6,signalstats,metadata=print", "-an", "-f", "null", "-"], capture=True)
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


def main():
    args = sys.argv[1:]
    sheets = None
    if "--sheets" in args:
        i = args.index("--sheets")
        sheets = args[i + 1]
        del args[i:i + 2]
    lead = 0.15
    if "--lead" in args:
        i = args.index("--lead")
        lead = float(args[i + 1])
        del args[i:i + 2]
    video, out = args[0], args[1]
    takes = [(a.rsplit(":", 1)[0], float(a.rsplit(":", 1)[1])) for a in args[2:]]
    os.makedirs(out, exist_ok=True)
    if sheets:
        os.makedirs(sheets, exist_ok=True)
    starts = flashes(video)
    if len(starts) < len(takes):
        sys.exit("found %d sync flashes for %d takes: %s" % (len(starts), len(takes), starts))
    crop = "crop=ih*4/3:ih:(iw-ih*4/3)/2:0"
    for (name, seconds), start in zip(takes, starts[-len(takes):]):
        begin = max(0.0, start - lead)
        clip = os.path.join(out, name + ".mp4")
        run(["-y", "-ss", "%.3f" % begin, "-t", "%.3f" % (seconds + lead), "-i", video, "-vf", crop + ",fps=30", "-an",
             "-c:v", "libx264", "-crf", "18", "-pix_fmt", "yuv420p", clip])
        print("%-44s %5.2fs from %6.2fs" % (name + ".mp4", seconds, begin))
        if sheets:
            frames = int(round((seconds + lead) * 15))
            cols = 8
            rows = (frames + cols - 1) // cols
            run(["-y", "-i", clip, "-vf", "fps=15,scale=320:-1,tile=%dx%d" % (cols, rows), "-frames:v", "1", os.path.join(sheets, name + "_frames.png")])
            # Every frame laid over the ones before it, lighter pixels winning: paths and spacing in one picture.
            run(["-y", "-i", clip, "-vf", "scale=960:-1,lagfun=decay=1", "-update", "1", "-frames:v", "%d" % int((seconds + lead) * 30), os.path.join(sheets, name + "_trail.png")])


if __name__ == "__main__":
    main()
