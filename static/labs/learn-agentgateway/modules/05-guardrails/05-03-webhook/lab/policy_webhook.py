#!/usr/bin/env python3
"""Lesson 5.3: a guardrail webhook, your own policy service for agentgateway.

    python3 policy_webhook.py            # listens on 127.0.0.1:8100

agentgateway calls it before the model (POST /request) and after it (POST /response).
It sends {"body": {"messages": [...]}} or {"body": {"choices": [...]}} and reads back an
"action":

    {"action": {}}                                     pass: continue unchanged
    {"action": {"body": {...}, "reason": "..."}}       mask: use this content instead
    {"action": {"status_code": 451, "body": "..."}}    reject: return this to the client

The policies here are examples you'd replace with your own: block questions about a
competitor, hide an internal project name, and stop answers marked CONFIDENTIAL.
Standard library only.
"""
import http.server
import json
import re
import sys

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8100

BLOCKED_TOPICS = re.compile(r"(?i)\b(acme ?ai|globex)\b")          # competitors
CODENAME = re.compile(r"(?i)\bproject falcon\b")                   # internal project
CONFIDENTIAL = re.compile(r"\bCONFIDENTIAL\b")                     # marked answers


def text_of(content):
    """Message content is a string, or a list of parts with "text"."""
    if isinstance(content, str):
        return content
    return " ".join(p.get("text", "") for p in content or [] if isinstance(p, dict))


def check_request(body):
    messages = body.get("messages", [])
    for m in messages:
        if BLOCKED_TOPICS.search(text_of(m.get("content"))):
            return {"status_code": 451, "body": "This assistant can't discuss other vendors.",
                    "reason": "competitor mentioned"}
    if any(CODENAME.search(text_of(m.get("content"))) for m in messages):
        masked = [{"role": m.get("role"), "content": CODENAME.sub("[internal project]", text_of(m.get("content")))}
                  for m in messages]
        return {"body": {"messages": masked}, "reason": "internal codename masked"}
    return {}


def check_response(body):
    for c in body.get("choices", []):
        if CONFIDENTIAL.search(text_of(c.get("message", {}).get("content"))):
            return {"status_code": 403, "body": "The answer contained confidential material.",
                    "reason": "confidential answer"}
    return {}


class Webhook(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        payload = json.loads(self.rfile.read(int(self.headers.get("content-length", 0))) or b"{}")
        body = payload.get("body", {})
        if self.path == "/request":
            action = check_request(body)
        elif self.path == "/response":
            action = check_response(body)
        else:
            self.send_error(404)
            return
        verdict = "reject" if "status_code" in action else "mask" if "body" in action else "pass"
        print(f"{self.path:10} {verdict:7} {action.get('reason', '')}", flush=True)
        out = json.dumps({"action": action}).encode()
        self.send_response(200)
        self.send_header("content-type", "application/json")
        self.send_header("content-length", str(len(out)))
        self.end_headers()
        self.wfile.write(out)

    def log_message(self, *args):
        pass


print(f"policy webhook listening on http://127.0.0.1:{PORT}", flush=True)
http.server.HTTPServer(("127.0.0.1", PORT), Webhook).serve_forever()
