#!/usr/bin/env bash
# Lesson 6.2: fast and smart are virtual models over internal small and large.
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

info "/v1/models"
ids=" $(curl -s localhost:4000/v1/models | jq -r '.data[].id' | tr '\n' ' ') "
[[ "$ids" == *" fast "* && "$ids" == *" smart "* ]] && pass "fast and smart are listed" || fail "fast and smart should be listed (got:$ids)"
[[ "$ids" != *" small "* && "$ids" != *" large "* ]] && pass "small and large are hidden (internal)" || fail "small and large should be internal"

info "Routing"
ask fast;  got="$(db_last_model "$db")"; [[ "$CODE" == 200 && "$got" == "$COURSE_MODEL_SMALL" ]] && pass "fast -> $got" || fail "fast: HTTP $CODE, model $got (want $COURSE_MODEL_SMALL)"
ask smart; got="$(db_last_model "$db")"; [[ "$CODE" == 200 && "$got" == "$COURSE_MODEL" ]] && pass "smart -> $got" || fail "smart: HTTP $CODE, model $got (want $COURSE_MODEL)"
ask small; [[ "$CODE" == 404 ]] && pass "a direct request for small gets 404" || fail "small should not be callable directly (HTTP $CODE)"
finish
