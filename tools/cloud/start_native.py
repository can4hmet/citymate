"""Stage CLI 3.6.0 native artifacts through Cloud's HTTPS proxy, only on cache misses."""

import http.server
import os
import shutil
import subprocess
import threading
from urllib.request import urlopen

# The CLI installer ignores HTTPS_PROXY. Pass only these release paths to
# urllib. The CLI checks both manifest and archive against supabase.lock.
releases = ("postgres-17.12.0.006-r0", "auth-v2.199.0-r0",
            "postgrest-v16.7-r0", "mailpit-v1.31.3-r0")
paths = {f"/{name}/{name}-linux-amd64.{ext}" for name in releases
         for ext in ("manifest.json", "tar.zst")}
origin = "https://github.com/supabase/slim-services/releases/download"


class Releases(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path not in paths:
            self.send_error(404)
            return
        with urlopen(origin + self.path, timeout=120) as stream:
            self.send_response(200)
            self.end_headers()
            shutil.copyfileobj(stream, self.wfile)


with http.server.ThreadingHTTPServer(("127.0.0.1", 0), Releases) as server:
    threading.Thread(target=server.serve_forever, daemon=True).start()
    env = dict(os.environ, SUPABASE_INTERNAL_SLIM_RELEASES_URL=
               f"http://127.0.0.1:{server.server_port}")
    subprocess.run(["supabase", "start", "--runtime", "native", "--eager",
                    "-x", "realtime,storage,functions,studio,analytics,pooler"],
                   env=env, stdout=subprocess.DEVNULL, check=True)
