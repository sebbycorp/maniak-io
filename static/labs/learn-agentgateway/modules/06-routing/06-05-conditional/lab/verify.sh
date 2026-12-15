#!/usr/bin/env bash
# Lesson 6.5: tiered sends x-tier: free to small and everything else to large.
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

info "Conditional routing"
llm_post_h() { local out; out="$(curl -s --max-time 180 -w '\n%{http_code}' localhost:4000/v1/chat/completions -H 'content-type: application/json' -H "$1" -d '{"model":"tiered","max_tokens":20,"messages":[{"role":"user","content":"hi"}]}')"; CODE="${out##*$'\n'}"; }
llm_post_h 'x-tier: free'; got="$(db_last_model "$db")"
[[ "$CODE" == 200 && "$got" == "$COURSE_MODEL_SMALL" ]] && pass "x-tier: free -> $got" || fail "x-tier: free: HTTP $CODE, model $got"
llm_post_h 'x-tier: premium'; got="$(db_last_model "$db")"
[[ "$CODE" == 200 && "$got" == "$COURSE_MODEL" ]] && pass "any other tier -> $got" || fail "other tier: HTTP $CODE, model $got"
finish
