#!/usr/bin/env bash
# Lesson 4.3: the requests Claude Code makes work through the gateway, and on paths A and
# B the client's credentials are removed before they reach the provider.
# Usage: verify.sh [your-config.yaml]
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl jq python3
require_provider
lab="$(cd "$(dirname "$0")" && pwd)"
cfg="$(config_arg "$(path_config "$lab/end")" "${1:-}")"
run="$WORK/run"; mkdir -p "$run/data"
start_echo 8000
start_agw "$cfg" "$run"
token=agentgateway-local

info "What Claude Code sends"
out="$(curl -s --max-time 120 -w '\n%{http_code}' localhost:4000/v1/messages -H "authorization: Bearer $token" \
  -H 'anthropic-version: 2023-06-01' -H 'content-type: application/json' \
  -d '{"model":"course-chat","max_tokens":20,"messages":[{"role":"user","content":"hi"}]}')"
[[ "${out##*$'\n'}" == 200 && "$(jq -r .type <<<"${out%$'\n'*}")" == message ]] && pass "/v1/messages with a bearer token answers (type: message)" || fail "/v1/messages failed: ${out:0:200}"
out="$(curl -s --max-time 60 -w '\n%{http_code}' localhost:4000/v1/messages/count_tokens -H "authorization: Bearer $token" \
  -H 'content-type: application/json' -d '{"model":"course-chat","messages":[{"role":"user","content":"hello there"}]}')"
[[ "${out##*$'\n'}" == 200 ]] && pass "/v1/messages/count_tokens answers: $(jq -c . <<<"${out%$'\n'*}")" || fail "count_tokens failed: ${out:0:200}"
ids="$(curl -s localhost:4000/v1/models | jq -r '.data[].id' | tr '\n' ' ')"
[[ " $ids " == *" course-chat "* ]] && pass "model discovery will find: $ids" || fail "course-chat missing from /v1/models"

info "Client credentials stop at the gateway"
if [[ "$COURSE_PROVIDER" == anthropic ]]; then
  pass "path C: the Anthropic provider replaces the client's credential itself"
else
  python3 - "$cfg" <<'PY' && pass "course-chat removes authorization and x-api-key (requestHeaders.remove)" || fail "add requestHeaders.remove: [authorization, x-api-key] to the course-chat model"
import re, sys
text = open(sys.argv[1]).read()
block = re.search(r"- name: course-chat\n(.*?)(?=\n  - name:|\Z)", text, re.S)
body = block.group(1) if block else ""
ok = "requestHeaders:" in body and re.search(r"-\s*authorization", body) and re.search(r"-\s*x-api-key", body)
sys.exit(0 if ok else 1)
PY
fi

info "Claude Code (optional)"
if command -v claude >/dev/null; then
  reply="$(ANTHROPIC_BASE_URL=http://localhost:4000 ANTHROPIC_AUTH_TOKEN=$token CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 \
    timeout 180 claude -p "Reply with one word: ready" --model course-chat 2>&1)"
  [[ $? -eq 0 && -n "$reply" ]] && pass "claude -p answered through the gateway: ${reply:0:60}" || fail "claude -p failed: ${reply:0:200}"
else
  echo "  SKIP Claude Code isn't installed (npm install -g @anthropic-ai/claude-code)"
fi
finish
