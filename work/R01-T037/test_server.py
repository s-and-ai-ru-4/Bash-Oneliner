#!/usr/bin/env python3
"""Tiny local HTTP server for the conditional-download Bats tests."""

from datetime import datetime, timedelta, timezone
from email.utils import format_datetime, parsedate_to_datetime
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import sys

PORT_FILE = Path(sys.argv[1])
BODY = b"Task 4 fixture: verified download\n"
ETAG = '"task4-fixture-v1"'
LAST_MODIFIED = datetime.now(timezone.utc).replace(microsecond=0) - timedelta(
    seconds=60
)


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != "/LICENSE":
            self.send_error(404, "not found")
            return

        request_etag = self.headers.get("If-None-Match")
        since = self.headers.get("If-Modified-Since")
        if request_etag:
            unchanged = request_etag == ETAG
        elif since:
            try:
                unchanged = parsedate_to_datetime(since) >= LAST_MODIFIED
            except (TypeError, ValueError):
                unchanged = False
        else:
            unchanged = False
        if unchanged:
            self.send_response(304)
            self.send_header("ETag", ETAG)
            self.send_header("Last-Modified", format_datetime(LAST_MODIFIED, usegmt=True))
            self.end_headers()
            return

        self.send_response(200)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.send_header("Content-Length", str(len(BODY)))
        self.send_header("ETag", ETAG)
        self.send_header("Last-Modified", format_datetime(LAST_MODIFIED, usegmt=True))
        self.end_headers()
        self.wfile.write(BODY)

    def log_message(self, fmt, *args):
        pass


server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
PORT_FILE.write_text(str(server.server_address[1]), encoding="ascii")
server.serve_forever()
