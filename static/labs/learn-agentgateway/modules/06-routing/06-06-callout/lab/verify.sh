#!/usr/bin/env bash
# Lesson 6.6: auto asks router.py which model to use, with small as the fallback.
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

info "Callout"
python3 "$lab/router.py" 8200 >"$WORK/router.log" 2>&1 & ROUTER=$!; PIDS+=("$ROUTER")
for _ in $(seq 30); do grep -q listening "$WORK/router.log" && break; sleep 0.2; done
ask auto "What is the capital of France?"; got="$(db_last_model "$db")"
[[ "$CODE" == 200 && "$got" == "$COURSE_MODEL_SMALL" ]] && pass "short question -> $got" || fail "short question: HTTP $CODE, model $got"
ask auto "Explain this code: def add(a, b): return a + b"; got="$(db_last_model "$db")"
[[ "$CODE" == 200 && "$got" == "$COURSE_MODEL" ]] && pass "code question -> $got" || fail "code question: HTTP $CODE, model $got"
grep -q 'route -> large  looks like code' "$WORK/router.log" && pass "the router logged its decision" || fail "the router wasn't called"
kill "$ROUTER"; wait "$ROUTER" 2>/dev/null
ask auto "Explain this code: def add(a, b): return a + b"; got="$(db_last_model "$db")"
[[ "$CODE" == 200 && "$got" == "$COURSE_MODEL_SMALL" ]] && pass "router down -> fallback $got" || fail "router down: HTTP $CODE, model $got (want the fallback, small)"
finish
