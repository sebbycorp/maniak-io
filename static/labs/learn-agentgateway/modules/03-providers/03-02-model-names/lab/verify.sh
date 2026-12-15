#!/usr/bin/env bash
# Lesson 3.2: prefix names, a custom name, /v1/models, and unknown models.
# Usage: verify.sh [your-config.yaml]
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl jq python3
require_provider
lab="$(cd "$(dirname "$0")" && pwd)"
cfg="$(config_arg "$(path_config "$lab/end")" "${1:-}")"
case "$COURSE_PROVIDER" in ollama) prefix=local ;; *) prefix="$COURSE_PROVIDER" ;; esac
run="$WORK/run"; mkdir -p "$run/data"
start_echo 8000
start_agw "$cfg" "$run"

info "Prefix: $prefix/$COURSE_MODEL"
llm_post /v1/chat/completions "$(chat_json "$prefix/$COURSE_MODEL")"
if [[ "$CODE" == 200 ]]; then
  got="$(jq -r .model <<<"$RESP")"
  [[ "$got" != "$prefix/"* ]] && pass "routed, and the prefix was stripped before going upstream (model: $got)" || fail "the upstream model still has the prefix: $got"
else
  fail "HTTP $CODE for $prefix/$COURSE_MODEL: $(head -c 200 <<<"$RESP")"
fi

info "Custom name: course-chat"
llm_post /v1/chat/completions "$(chat_json course-chat)"
[[ "$CODE" == 200 ]] && pass "course-chat answered, using $(jq -r .model <<<"$RESP")" || fail "HTTP $CODE for course-chat (is COURSE_MODEL set in .env?)"

info "/v1/models"
ids="$(curl -s localhost:4000/v1/models | jq -r '.data[].id' 2>/dev/null | tr '\n' ' ')"
[[ " $ids " == *" course-chat "* ]] && pass "lists: $ids" || fail "course-chat is not in /v1/models (got: $ids)"

info "Unknown model"
llm_post /v1/chat/completions "$(chat_json gpt-not-configured)"
[[ "$CODE" == 404 && "$(jq -r .error.code <<<"$RESP")" == model_not_found ]] && pass "404 model_not_found, and nothing was sent upstream" || fail "expected 404 model_not_found, got HTTP $CODE"
finish
