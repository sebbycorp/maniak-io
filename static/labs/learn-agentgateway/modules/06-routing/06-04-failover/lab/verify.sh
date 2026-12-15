#!/usr/bin/env bash
# Lesson 6.4: resilient fails over from broken to large.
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

info "Failover"
codes=""; for _ in 1 2 3; do ask resilient; codes+="$CODE "; done
[[ "$codes" == "503 200 200 " ]] && pass "503 then 200, 200: the first request finds the outage, the rest go to the backup" || fail "expected '503 200 200', got '$codes'"
got="$(db_last_model "$db")"; [[ "$got" == "$COURSE_MODEL" ]] && pass "the backup (large) answered: $got" || fail "expected large to answer, got $got"
grep -q 'name: broken' "$cfg" && grep -q 'consecutiveFailures: 1' "$cfg" && pass "broken has a health block that evicts after one failure" || fail "add the health.eviction block to broken"
finish
