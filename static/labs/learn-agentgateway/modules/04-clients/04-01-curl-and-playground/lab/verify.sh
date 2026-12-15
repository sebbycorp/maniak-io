#!/usr/bin/env bash
# Lesson 4.1: curl reaches your model, and the playground and Client Setup pages load.
# Usage: verify.sh [your-config.yaml]   (default: start/config.<your path>.yaml)
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl jq python3
require_provider
lab="$(cd "$(dirname "$0")" && pwd)"
cfg="$(config_arg "$(path_config "$lab/start")" "${1:-}")"
run="$WORK/run"; mkdir -p "$run/data"
start_echo 8000
start_agw "$cfg" "$run"

info "curl"
llm_post /v1/chat/completions "$(chat_json course-chat)"
[[ "$CODE" == 200 ]] && pass "course-chat answered: $(jq -r '.choices[0].message.content' <<<"$RESP" | head -c 60)" || fail "HTTP $CODE: $(head -c 200 <<<"$RESP")"

info "UI pages"
for page in llm/playground llm/client-setup llm/logs; do
  ctype="$(curl -s -o /dev/null -w '%{content_type}' --max-time 5 "http://localhost:4000/ui/$page")"
  [[ "$ctype" == text/html* ]] && pass "/ui/$page loads" || fail "/ui/$page did not load (is 'ui: { gateways: default }' in your config?)"
done
finish
