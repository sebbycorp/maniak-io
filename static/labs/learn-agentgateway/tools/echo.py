#!/usr/bin/env python3
"""Tiny test backend for the course: replies with the request path and headers as JSON.

    python3 tools/echo.py            # listens on 127.0.0.1:8000
    python3 tools/echo.py 8001       # another port
"""
import http.server
import json
import sys


class Echo(http.server.BaseHTTPRequestHandler):
    def _reply(self):
        body = json.dumps(
            {"method": self.command, "path": self.path, "headers": dict(self.headers)},
            indent=2,
        ).encode()
        self.send_response(200)
        self.send_header("content-type", "application/json")
        self.send_header("content-length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    do_GET = do_POST = do_PUT = do_DELETE = _reply

    def log_message(self, fmt, *args):
        print(f"echo: {self.command} {self.path}")


port = int(sys.argv[1]) if len(sys.argv) > 1 else 8000
print(f"echo backend listening on http://127.0.0.1:{port}")
http.server.HTTPServer(("127.0.0.1", port), Echo).serve_forever()
