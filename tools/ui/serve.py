"""A small local server for UI design work: serves assets/ui, and lets a page in the browser save
what it renders (the icon atlas) back into assets/ui/build/.

    python tools/ui/serve.py [port]          (default 38921; http://127.0.0.1:38921/)

GET  /<path>                   a file under assets/ui
POST /save?path=build/<name>   the request body is written to assets/ui/build/<name>

Only listens on 127.0.0.1. Nothing outside assets/ui/build/ can be written.
"""
import http.server
import os
import sys
import urllib.parse

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "ui"))
BUILD = os.path.join(ROOT, "build")


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=ROOT, **kwargs)

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def do_POST(self):
        url = urllib.parse.urlparse(self.path)
        query = urllib.parse.parse_qs(url.query)
        rel = (query.get("path") or [""])[0]
        target = os.path.normpath(os.path.join(ROOT, rel))
        if url.path != "/save" or not target.startswith(BUILD + os.sep):
            self.send_error(403, "only build/ can be written")
            return
        length = int(self.headers.get("Content-Length") or 0)
        data = self.rfile.read(length)
        os.makedirs(os.path.dirname(target), exist_ok=True)
        with open(target, "wb") as f:
            f.write(data)
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b"saved")

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 38921
    http.server.ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()
