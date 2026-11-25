"""Mockup helper: render the collection art SVGs to transparent 512 px PNGs in review/ui2/art/png/."""
import os, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", "..", "..", ".."))
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
kind = sys.argv[1] if len(sys.argv) > 1 else "balls"
src = os.path.join(REPO, "assets", "ui", "art", kind)
out = os.path.join(HERE, "png")
for f in sorted(os.listdir(src)):
    if not f.endswith(".svg"):
        continue
    page = os.path.join(HERE, "one.html")
    with open(page, "w", encoding="utf-8") as h:
        h.write('<!doctype html><html><body style="margin:0;background:transparent"><img src="file:///%s/%s" width="512" height="512" style="display:block"></body></html>' % (src.replace("\\", "/"), f))
    png = os.path.join(out, f[:-4] + ".png")
    subprocess.run([EDGE, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1", "--default-background-color=00000000", "--window-size=512,512", "--virtual-time-budget=2500", "--screenshot=" + png, "file:///" + page.replace("\\", "/")], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=90)
    print(os.path.basename(png), os.path.getsize(png))
