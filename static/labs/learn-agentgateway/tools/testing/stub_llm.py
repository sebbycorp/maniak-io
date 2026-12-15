#!/usr/bin/env python3
"""Stand-in model server for CI. Not course material.

CI runners have no GPU and no provider keys, so the lab verify scripts talk to this
stub instead of Ollama. It checks GATEWAY behavior (routing, translation between API
formats, streaming, token accounting, request logs), never model quality: every answer
is the fixed text "it works" with fixed token counts. One exception, for testing
response guardrails: if the last user message contains "Repeat exactly:", the answer
is the text after it, the way an obedient model would reply.

It answers on one port, the way Ollama does:
  POST .../chat/completions   OpenAI chat completions (JSON, or SSE when "stream": true)
  POST .../responses          OpenAI Responses (with full usage details)
  POST .../messages           Anthropic Messages (JSON, or Anthropic SSE when "stream": true)
  GET  .../models             OpenAI model list
  GET  /api/tags              Ollama model list
  GET  /api/version           Ollama health check (used by tools/lib.sh provider_ready)

Usage: python3 tools/testing/stub_llm.py [port=11434] [request-log.jsonl]
With a log file, every request (method, path, headers, body) is appended as one JSON line.
Standard library only.
"""
import http.server
import json
import os
import re
import sys
import time

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 11434
LOG = sys.argv[2] if len(sys.argv) > 2 else None
MODELS = ["llama3.2:3b", "llama3.2:1b"]
TEXT = "it works"
REPEAT = "Repeat exactly:"


def reply_text(body):
    """The answer for this request: TEXT, or the text after 'Repeat exactly:'."""
    texts = []
    for m in body.get("messages") or []:
        if m.get("role") == "user":
            c = m.get("content")
            texts.append(c if isinstance(c, str) else " ".join(p.get("text", "") for p in c or [] if isinstance(p, dict)))
    inp = body.get("input")
    if isinstance(inp, str):
        texts.append(inp)
    elif isinstance(inp, list):
        for item in inp:
            c = item.get("content") if isinstance(item, dict) else None
            texts.append(c if isinstance(c, str) else " ".join(p.get("text", "") for p in c or [] if isinstance(p, dict)))
    last = texts[-1] if texts else ""
    return last.split(REPEAT, 1)[1].strip() if REPEAT in last else TEXT
IN_TOKENS, OUT_TOKENS = 12, 3


def log(entry):
    if LOG:
        with open(LOG, "a") as f:
            f.write(json.dumps(entry) + "\n")


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.0"  # close after each response, so SSE needs no chunking

    def log_message(self, *args):
        pass

    def _json(self, code, obj):
        body = json.dumps(obj).encode()
        self.send_response(code)
        self.send_header("content-type", "application/json")
        self.send_header("content-length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _sse_start(self):
        self.send_response(200)
        self.send_header("content-type", "text/event-stream")
        self.send_header("cache-control", "no-cache")
        self.end_headers()

    def _sse(self, data, event=None):
        prefix = f"event: {event}\n" if event else ""
        payload = data if isinstance(data, str) else json.dumps(data)
        self.wfile.write(f"{prefix}data: {payload}\n\n".encode())
        self.wfile.flush()

    # ---- GET ------------------------------------------------------------------

    def do_GET(self):
        log({"method": "GET", "path": self.path, "headers": dict(self.headers)})
        path = self.path.split("?", 1)[0]
        if path == "/api/version":
            return self._json(200, {"version": "0.0.0-stub"})
        if path == "/api/tags":
            return self._json(200, {"models": [{"name": m, "model": m} for m in MODELS]})
        if path.endswith("/models"):
            return self._json(200, {"object": "list", "data": [{"id": m, "object": "model", "owned_by": "stub"} for m in MODELS]})
        if path == "/":
            return self._json(200, {"status": "stub llm is running"})
        self._json(404, {"error": "not found"})

    # ---- POST -----------------------------------------------------------------

    def do_POST(self):
        n = int(self.headers.get("content-length", 0) or 0)
        raw = self.rfile.read(n) if n else b""
        try:
            body = json.loads(raw or b"{}")
        except ValueError:
            return self._json(400, {"error": {"message": "invalid JSON", "type": "invalid_request_error"}})
        log({"method": "POST", "path": self.path, "headers": dict(self.headers), "body": body})
        path = self.path.split("?", 1)[0]
        model = body.get("model", "unknown")
        self._text = reply_text(body)
        stream = bool(body.get("stream"))
        if path.endswith("/messages/count_tokens"):
            return self._json(200, {"input_tokens": 12})
        if path.endswith("/messages"):
            return self._anthropic_stream(model) if stream else self._anthropic(model)
        if path.endswith("/responses"):
            return self._responses(model)
        if path.endswith("/chat/completions"):
            return self._chat_stream(model) if stream else self._chat(model)
        self._json(404, {"error": {"message": f"no handler for {path}", "type": "not_found"}})

    def _chat(self, model):
        self._json(200, {
            "id": "chatcmpl-stub", "object": "chat.completion", "created": int(time.time()), "model": model,
            "choices": [{"index": 0, "message": {"role": "assistant", "content": self._text}, "finish_reason": "stop"}],
            "usage": {"prompt_tokens": IN_TOKENS, "completion_tokens": OUT_TOKENS, "total_tokens": IN_TOKENS + OUT_TOKENS},
        })

    def _chat_stream(self, model):
        self._sse_start()
        base = {"id": "chatcmpl-stub", "object": "chat.completion.chunk", "created": int(time.time()), "model": model}
        for word in re.findall(r"\S+\s*", self._text):
            self._sse({**base, "choices": [{"index": 0, "delta": {"content": word}, "finish_reason": None}]})
            time.sleep(0.05)
        self._sse({**base, "choices": [{"index": 0, "delta": {}, "finish_reason": "stop"}],
                   "usage": {"prompt_tokens": IN_TOKENS, "completion_tokens": OUT_TOKENS, "total_tokens": IN_TOKENS + OUT_TOKENS}})
        self._sse("[DONE]")

    def _responses(self, model):
        # agentgateway expects the full usage object, including the *_details fields.
        self._json(200, {
            "id": "resp_stub", "object": "response", "created_at": int(time.time()), "status": "completed", "model": model,
            "output": [{"type": "message", "id": "msg_stub", "status": "completed", "role": "assistant",
                        "content": [{"type": "output_text", "text": self._text, "annotations": []}]}],
            "usage": {"input_tokens": IN_TOKENS, "input_tokens_details": {"cached_tokens": 0},
                      "output_tokens": OUT_TOKENS, "output_tokens_details": {"reasoning_tokens": 0},
                      "total_tokens": IN_TOKENS + OUT_TOKENS},
        })

    def _anthropic(self, model):
        self._json(200, {
            "id": "msg_stub", "type": "message", "role": "assistant", "model": model,
            "content": [{"type": "text", "text": self._text}], "stop_reason": "end_turn", "stop_sequence": None,
            "usage": {"input_tokens": IN_TOKENS, "output_tokens": OUT_TOKENS},
        })

    def _anthropic_stream(self, model):
        self._sse_start()
        events = [
            ("message_start", {"type": "message_start", "message": {
                "id": "msg_stub", "type": "message", "role": "assistant", "model": model, "content": [],
                "stop_reason": None, "stop_sequence": None, "usage": {"input_tokens": IN_TOKENS, "output_tokens": 1}}}),
            ("content_block_start", {"type": "content_block_start", "index": 0, "content_block": {"type": "text", "text": ""}}),
            ("content_block_delta", {"type": "content_block_delta", "index": 0, "delta": {"type": "text_delta", "text": self._text}}),
            ("content_block_stop", {"type": "content_block_stop", "index": 0}),
            ("message_delta", {"type": "message_delta", "delta": {"stop_reason": "end_turn", "stop_sequence": None},
                               "usage": {"output_tokens": OUT_TOKENS}}),
            ("message_stop", {"type": "message_stop"}),
        ]
        for name, ev in events:
            self._sse(ev, event=name)


if __name__ == "__main__":
    # 127.0.0.1 by default. STUB_LLM_HOST=0.0.0.0 lets a Kind node open a connection.
    host = os.environ.get("STUB_LLM_HOST", "127.0.0.1")
    server = http.server.ThreadingHTTPServer((host, PORT), Handler)
    print(f"stub llm listening on {host}:{PORT}", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
