#!/usr/bin/env bash
# Lesson 4.4: the requests OpenCode (chat completions) and Codex (Responses API) make.
# Usage: verify.sh [your-config.yaml]
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl jq python3
require_provider
lab="$(cd "$(dirname "$0")" && pwd)"
cfg="$(config_arg "$(path_config "$lab/start")" "${1:-}")"
run="$WORK/run"; mkdir -p "$run/data"
start_echo 8000
start_agw "$cfg" "$run"
export AGENTGATEWAY_API_KEY=agentgateway-local

info "OpenCode: chat completions"
llm_post /v1/chat/completions "$(chat_json course-chat)"
[[ "$CODE" == 200 ]] && pass "chat completions with course-chat answers" || fail "HTTP $CODE: $(head -c 200 <<<"$RESP")"

info "Codex: Responses API"
llm_post /v1/responses '{"model":"course-chat","input":[{"role":"user","content":[{"type":"input_text","text":"Reply with one word: ready"}]}],"max_output_tokens":60}'
if [[ "$COURSE_PROVIDER" == anthropic ]]; then
  [[ "$CODE" == 400 ]] && pass "path C: Responses is rejected, as expected. Use OpenCode on this path." || fail "expected 400 for Responses on Anthropic, got $CODE"
else
  [[ "$CODE" == 200 ]] && pass "Responses requests answer, so Codex can connect" || fail "HTTP $CODE: $(head -c 200 <<<"$RESP")"
fi

info "OpenCode (optional)"
if command -v opencode >/dev/null; then
  tmp="$WORK/opencode"; mkdir -p "$tmp"; cp "$lab/opencode.json" "$tmp/"
  reply="$(cd "$tmp" && timeout 180 opencode run "Reply with one word: ready" 2>&1)"
  [[ $? -eq 0 && -n "$reply" ]] && pass "opencode run answered through the gateway" || fail "opencode run failed: ${reply:0:200}"
else
  echo "  SKIP OpenCode isn't installed (https://opencode.ai/docs/)"
fi
finish
