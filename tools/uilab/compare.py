"""Before-and-after pictures from two folders of UI-lab stills with the same names.

    python tools/uilab/compare.py <before dir> <after dir> <out dir> [--height px]

For every still that exists in both folders, writes <out dir>/<name>_BEFORE-vs-AFTER.png: the two
side by side, each labelled. Needs ffmpeg (see tools/lab/cut.py).
"""
import os
import subprocess
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lab"))
from cut import FFMPEG  # noqa: E402


def main():
    args = sys.argv[1:]
    height = 540
    if "--height" in args:
        i = args.index("--height")
        height = int(args[i + 1])
        del args[i:i + 2]
    before, after, out = args[0], args[1], args[2]
    os.makedirs(out, exist_ok=True)
    font = r"C\:/Windows/Fonts/arialbd.ttf"

    def label(text, color):
        return "drawtext=fontfile='%s':text='%s':x=14:y=12:fontsize=28:fontcolor=%s:borderw=3:bordercolor=black" % (font, text, color)

    made = 0
    for name in sorted(os.listdir(after)):
        if not name.endswith(".png") or not os.path.exists(os.path.join(before, name)):
            continue
        target = os.path.join(out, name[:-4] + "_BEFORE-vs-AFTER.png")
        graph = "[0:v]scale=-2:%d,%s[a];[1:v]scale=-2:%d,%s[b];[a][b]hstack=inputs=2" % (height, label("BEFORE", "white"), height, label("AFTER", "yellow"))
        subprocess.run([FFMPEG, "-hide_banner", "-nostdin", "-v", "error", "-y", "-i", os.path.join(before, name), "-i", os.path.join(after, name),
                        "-filter_complex", graph, "-frames:v", "1", target], check=True)
        made += 1
    print("%d comparisons in %s" % (made, out))


if __name__ == "__main__":
    main()
