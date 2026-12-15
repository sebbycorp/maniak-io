#!/usr/bin/env python3
"""Lesson 6.6: a model router that agentgateway calls to pick a model for each request.

    python3 router.py            # listens on 127.0.0.1:8200

agentgateway POSTs the request's messages to /route and reads back
{"model": "<name of an llm.models entry>"}. This one is deliberately simple:

    short questions             -> "small"
    long prompts, or code       -> "large"

Swap the rules for anything you like: a classifier, a cost budget, the time of day.
Standard library only.
"""
import http.server
import json
import re
import sys

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8200
LONG = 400  # characters
CODE = re.compile(r"```|\bdef |\bclass |\bfunction\b|\bstack trace\b|\bTraceback\b|\bregex\b|\bSQL\b", re.I)


def text_of(content):
    if isinstance(content, str):
        return content
    return " ".join(p.get("text", "") for p in content or [] if isinstance(p, dict))


def choose(messages):
    prompt = " ".join(text_of(m.get("content")) for m in messages if m.get("role") == "user")
    if len(prompt) > LONG:
        return "large", f"long prompt ({len(prompt)} chars)"
    if CODE.search(prompt):
        return "large", "looks like code"
    return "small", "short question"


class Router(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        if self.path != "/route":
            self.send_error(404)
            return
        body = json.loads(self.rfile.read(int(self.headers.get("content-length", 0))) or b"{}")
        model, why = choose(body.get("messages", []))
        print(f"route -> {model:6} {why}", flush=True)
        out = json.dumps({"model": model}).encode()
        self.send_response(200)
        self.send_header("content-type", "application/json")
        self.send_header("content-length", str(len(out)))
        self.end_headers()
        self.wfile.write(out)

    def log_message(self, *args):
        pass


print(f"router listening on http://127.0.0.1:{PORT}", flush=True)
http.server.HTTPServer(("127.0.0.1", PORT), Router).serve_forever()
