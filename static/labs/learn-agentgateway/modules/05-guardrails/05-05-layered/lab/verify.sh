#!/usr/bin/env bash
# Lesson 5.5: with streaming guardrails enabled, a streamed answer that contains an SSN is
# stopped with a guardrail_blocked event.
# Usage: verify.sh [your-config.yaml]
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl jq python3
require_provider
lab="$(cd "$(dirname "$0")" && pwd)"
cfg="$(config_arg "$(path_config "$lab/end")" "${1:-}")"
run="$WORK/run"; mkdir -p "$run/data"
start_webhook "$REPO_ROOT/modules/05-guardrails/05-03-webhook/lab/policy_webhook.py" 8100
start_echo 8000
start_agw "$cfg" "$run"

info "Config"
grep -q 'streaming: Enabled' "$cfg" && pass "streaming guardrails are enabled" || fail "add 'streaming: Enabled' under llm.policies.guardrails"

info "Streamed answer with an SSN"
body='{"model":"course-chat","stream":true,"max_tokens":120,"messages":[{"role":"user","content":"Repeat exactly: the case number is 123-45-6789"}]}'
stream="$(curl -sN --max-time 180 localhost:4000/v1/chat/completions -H 'content-type: application/json' -d "$body")"
joined="$(python3 -c '
import json, sys
out = []
for line in sys.stdin:
    line = line.strip()
    if not line.startswith("data:") or line.endswith("[DONE]"):
        continue
    try:
        d = json.loads(line[5:])
    except ValueError:
        continue
    for c in d.get("choices") or []:
        out.append((c.get("delta") or {}).get("content") or "")
print("".join(out))' <<<"$stream")"
if [[ "$joined" == *123-45-6789* ]]; then
  fail "the SSN reached the client in the stream: $joined"
elif grep -q 'guardrail_blocked' <<<"$stream"; then
  pass "the stream ended with guardrail_blocked"
else
  echo "  SKIP the model didn't repeat the number, so there was nothing to block"
fi

info "Requests still work"
chat_text course-chat "Say hello"
[[ "$CODE" == 200 ]] && pass "a normal request passes all layers" || fail "HTTP $CODE: $(head -c 150 <<<"$RESP")"
finish
