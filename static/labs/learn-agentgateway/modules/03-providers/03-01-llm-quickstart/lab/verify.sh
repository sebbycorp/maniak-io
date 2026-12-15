#!/usr/bin/env bash
# Lesson 3.1: your model answers through the gateway, and the request is logged.
# Usage: verify.sh [your-config.yaml]   (default: end/config.<your path>.yaml)
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl jq python3
require_provider
lab="$(cd "$(dirname "$0")" && pwd)"
cfg="$(config_arg "$(path_config "$lab/end")" "${1:-}")"
run="$WORK/run"; mkdir -p "$run/data"

start_echo 8000
start_agw "$cfg" "$run"

info "Echo route is scoped to /echo"
[[ "$(http_code localhost:4000/echo/get)" == 200 ]] && pass "/echo/get still reaches the echo backend" || fail "/echo/get should reach the echo backend: add 'matches: - path: pathPrefix: /echo' to the echo route"

info "Chat completion on path $COURSE_PROVIDER ($COURSE_MODEL)"
llm_post /v1/chat/completions "$(chat_json "$COURSE_MODEL")"
if [[ "$CODE" == 200 ]] && jq -e '.choices[0].message' <<<"$RESP" >/dev/null 2>&1; then
  pass "the model answered (HTTP 200)"
  tokens="$(jq -r '.usage.total_tokens // 0' <<<"$RESP")"
  (( tokens > 0 )) && pass "usage reported: $tokens tokens" || fail "no token usage in the response"
elif jq -e '.path' <<<"$RESP" >/dev/null 2>&1; then
  fail "the echo backend answered: the catch-all route is swallowing LLM traffic"
else
  fail "HTTP $CODE: $(head -c 300 <<<"$RESP")"
fi

info "Logged"
grep -q 'protocol=llm' "$WORK/agw.log" && pass "the gateway logged it as LLM traffic (protocol=llm, gen_ai.* fields)" || fail "no LLM request line in the gateway log"
db="$(find "$run" -name '*.db' | head -1)"
row="$(db_rows "$db" | awk -F'|' '$1==200 && $4>0' | head -1)"
[[ -n "$row" ]] && pass "stored in request_logs: $(awk -F'|' '{print "provider=" $2 ", model=" $3 ", tokens in/out=" $4 "/" $5}' <<<"$row")" || fail "no request_logs row with tokens"
finish
