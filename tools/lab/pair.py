"""Puts two clips side by side at full speed, each with a label, for a before-and-after review.

    python tools/lab/pair.py <left.mp4> <left label> <right.mp4> <right label> <out.mp4>

Needs ffmpeg (see cut.py). Uses a Windows system font for the labels if it finds one.
"""
import os
import subprocess
import sys

from cut import FFMPEG


def main():
    left, left_label, right, right_label, out = sys.argv[1:6]
    font = next((f for f in (r"C:\Windows\Fonts\arialbd.ttf", r"C:\Windows\Fonts\segoeuib.ttf") if os.path.exists(f)), None)

    def label(text):
        if not font:
            return "null"
        escaped = font.replace("\\", "/").replace(":", "\\:")
        return "drawtext=fontfile='%s':text='%s':x=18:y=14:fontsize=30:fontcolor=white:borderw=3:bordercolor=black" % (escaped, text)

    graph = "[0:v]scale=-2:600,%s[a];[1:v]scale=-2:600,%s[b];[a][b]hstack=inputs=2:shortest=1,pad=iw+0:ih:0:0" % (label(left_label), label(right_label))
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    subprocess.run([FFMPEG, "-hide_banner", "-nostdin", "-v", "error", "-y", "-i", left, "-i", right, "-filter_complex", graph, "-an",
                    "-c:v", "libx264", "-crf", "18", "-pix_fmt", "yuv420p", out], check=True)
    print(out)


if __name__ == "__main__":
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    main()
