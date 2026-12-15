#!/usr/bin/env bash
# Lesson 6.3: ab splits traffic 90/10 between large and small.
# Usage: verify.sh [your-config.yaml]
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl jq python3
require_provider
lab="$(cd "$(dirname "$0")" && pwd)"
cfg="$(config_arg "$(path_config "$lab/end")" "${1:-}")"
run="$WORK/run"; mkdir -p "$run/data"; db="$run/data/agw.db"
start_guardrail_webhook "$cfg"
start_echo 8000
start_agw "$cfg" "$run"
ask() { chat_text "$1" "${2:-Reply with one word: ready}"; }

info "60 requests to ab"
for _ in $(seq 60); do llm_post /v1/chat/completions '{"model":"ab","max_tokens":5,"messages":[{"role":"user","content":"hi"}]}'; done
counts="$(python3 - "$db" <<'PY'
import sqlite3, sys
c = sqlite3.connect(sys.argv[1])
q = "select gen_ai_request_model, count(*) from request_logs where json_extract(attributes_json, '$.\"agw.ai.original_model\"') = 'ab' and http_status = 200 group by 1"
print(" ".join(f"{m}={n}" for m, n in c.execute(q)))
PY
)"
large="$(sed -n "s/.*${COURSE_MODEL//\//\\/}=\([0-9]*\).*/\1/p" <<<"$counts")"
small="$(sed -n "s/.*${COURSE_MODEL_SMALL//\//\\/}=\([0-9]*\).*/\1/p" <<<"$counts")"
pass "split: $counts"
(( ${large:-0} > ${small:-0} )) && pass "large got most of the traffic" || fail "expected most requests on large"
(( ${small:-0} > 0 )) && pass "small got some traffic" || fail "small got none (possible by chance; run again)"
finish
