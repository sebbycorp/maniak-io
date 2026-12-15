#!/usr/bin/env bash
# Lesson 3.3: one endpoint answers OpenAI chat, Anthropic Messages and OpenAI Responses
# requests, with streaming.
# Usage: verify.sh [your-config.yaml]   (default: the lesson 3.2 end config for your path)
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl jq python3
require_provider
lab="$(cd "$(dirname "$0")" && pwd)"
cfg="$(config_arg "$(path_config "$lab/start")" "${1:-}")"
run="$WORK/run"; mkdir -p "$run/data"
start_echo 8000
start_agw "$cfg" "$run"

info "OpenAI chat completions"
llm_post /v1/chat/completions "$(chat_json course-chat)"
[[ "$CODE" == 200 ]] && jq -e '.choices[0].message.content' <<<"$RESP" >/dev/null && pass "/v1/chat/completions answered in OpenAI format" || fail "HTTP $CODE: $(head -c 200 <<<"$RESP")"

info "Anthropic Messages"
llm_post /v1/messages '{"model":"course-chat","max_tokens":60,"messages":[{"role":"user","content":"Reply with one word: ready"}]}'
[[ "$CODE" == 200 && "$(jq -r .type <<<"$RESP")" == message ]] && pass "/v1/messages answered in Anthropic format (type: message)" || fail "HTTP $CODE: $(head -c 200 <<<"$RESP")"

info "OpenAI Responses"
llm_post /v1/responses '{"model":"course-chat","input":"Reply with one word: ready","max_output_tokens":60}'
if [[ "$COURSE_PROVIDER" == anthropic ]]; then
  # The Anthropic provider rejects Responses requests (400, unsupported conversion).
  [[ "$CODE" == 400 ]] && grep -q 'unsupported conversion' <<<"$RESP" && pass "/v1/responses is rejected for Anthropic, as expected: use /v1/messages or /v1/chat/completions" || fail "expected a 400 'unsupported conversion' for Responses on Anthropic, got HTTP $CODE"
else
  [[ "$CODE" == 200 ]] && jq -e '.output' <<<"$RESP" >/dev/null && pass "/v1/responses answered in Responses format" || fail "HTTP $CODE: $(head -c 200 <<<"$RESP")"
fi

info "Streaming"
stream="$(curl -sN --max-time 180 localhost:4000/v1/chat/completions -H 'content-type: application/json' -d "$(chat_json course-chat stream)")"
grep -q '^data: {' <<<"$stream" && grep -q '^data: \[DONE\]' <<<"$stream" && pass "SSE chunks, ending with data: [DONE]" || fail "expected SSE data: lines ending with [DONE]"

info "Logged"
db="$(find "$run" -name '*.db' | head -1)"
n="$(db_rows "$db" | awk -F'|' '$1==200 && $4>0' | wc -l)"
(( n >= 2 )) && pass "$n requests with token counts in request_logs" || fail "expected at least 2 logged requests with tokens, found $n"
finish
