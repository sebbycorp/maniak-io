#!/usr/bin/env bash
# Lesson 6.1: course-chat caps max_tokens at 500.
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

info "Transformation"
grep -q 'min(llmRequest.max_tokens, 500)' "$cfg" && pass "course-chat has the max_tokens cap" || fail "add 'transformation: { max_tokens: \"min(llmRequest.max_tokens, 500)\" }' to course-chat"
llm_post /v1/chat/completions '{"model":"course-chat","max_tokens":10000,"messages":[{"role":"user","content":"Reply with one word: ready"}]}'
out="$(jq -r '.usage.completion_tokens // empty' <<<"$RESP")"
[[ "$CODE" == 200 && -n "$out" && "$out" -le 500 ]] && pass "asked for 10000 tokens, used $out (cap 500)" || fail "HTTP $CODE, completion_tokens=${out:-none}"
ask course-chat
[[ "$CODE" == 200 ]] && pass "a request without max_tokens still works (the field is left out)" || fail "HTTP $CODE without max_tokens"
finish
